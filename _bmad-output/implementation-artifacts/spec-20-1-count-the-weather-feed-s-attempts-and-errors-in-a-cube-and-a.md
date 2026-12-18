---
title: "Story 20.1: Count the weather feed's attempts and errors in a cube and a KPI"
type: 'feature'
created: '2026-12-06'
status: 'done'
baseline_revision: '8bd3d551cc9094c67d66a1e8630b514ad89089dc'
baseline_commit: '8bd3d551cc9094c67d66a1e8630b514ad89089dc'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md'
warnings: ['oversized']
deferred:
  - summary: >-
      The prune error path (a failed prune answered after the recompute, in Flow/Feed.cls Run) has no test.
    evidence: |-
      No test makes FeedRetention.Prune return an error; a stack gives no seam to provoke one without a test subclass of the product class.
    location: >-
      src/OcuDocket/Flow/Feed.cls Run; src/OcuDocket/Product/FeedRetention.cls Prune
    severity: medium
  - summary: >-
      FeedRetention's batch cap (500) and its other-class message filter have no pinning test.
    evidence: |-
      Dropping TOP ? or the MessageBodyClassName condition leaves every test green; a test needs more than 500 old rows or a completed old header of another class.
    location: >-
      src/OcuDocket/Product/FeedRetention.cls PruneReadings, PruneMessages
    severity: low
  - summary: >-
      The failure paths of HumidityFigures.Hold and of Cubes.Build (a failed lookup answers the error and builds nothing; a thrown build still releases) have no test.
    evidence: |-
      A failing SQL lookup cannot be provoked without a seam; swallowing the lookup's status leaves every test green.
    location: >-
      src/OcuDocket/Product/HumidityFigures.cls Hold; src/OcuDocket/Product/Cubes.cls Build
    severity: medium
  - summary: >-
      WeatherTest.TestTheDeclarationsLeaveTheWeatherItemInTheProductionDisabled fails when the whole class runs (pre-existing).
    evidence: |-
      "the item has no job before the test" fails the same way on a fresh stack of the story base; it passes alone; an earlier test of the class leaves the item with a job.
    location: >-
      src/OcuDocket/Test/Flow/WeatherTest.cls:789
    severity: low
---

<intent-contract>

## Intent

**Problem:** Nothing counts the weather feed's attempts and errors: Epic 7 writes one `OcuFeedEvent` per attempt, but no cube or KPI reads them, so Story 20.2 has nothing to serve and idea DPI-I-772 is not met. Separately (DW-259, owner ruling U-107), feed events, feed messages and live humidity readings grow without bound, and the humidity cube's newest-reading lookup is an unindexed query per fact (build time grows with the square of the rows); nobody has measured a feed command's cube build time (DW-378).

**Approach:** Declare a feed-health cube over `OcuFeedEvent` (generated in `OcuDocket.BI` from a template, as the humidity cube is) and a raw KPI over it, both of step `health-view`, so the existing `Recompute.BuildCubes(0)` builds it in every recompute and the one KPI reader reads it. Add the 14-day prune of DW-259 and (lead ruling Q3 (B), AD-8) a once-per-build newest-reading lookup in place of an index in the shape the orchestrator ruled (2026-12-06): [Q1] option (a), one minimal edit to `src/OcuDocket/Flow/Feed.cls` (granted): `Run` calls `OcuDocket.Product.FeedRetention.Prune(..AttemptedAt)` after its writes and before `Recompute.Apply`, and reports a prune error after the recompute, with all prune logic in the new non-Flow class; [Q2] option (A), owner ruling U-107 as narrowed by veto item U-113: every feed event is KEPT (AD-20, FR-31 and Story 20.2's "counting since the latest restore" stand), and the feed messages and the weather-source readings are pruned at 14 days, with the index, and measure the feed command's cube build before and after (DW-378).

## Boundaries & Constraints

**Always:**
- The cube counts every stored feed event, has no as-of level, and calls no rules core (AD-5). Its declaration has `OverCandidates 0`, so the recompute of every command (a feed command included) builds it through `Recompute.BuildCubes(0)` and `BI.BuildCubes.Build` (the status-code lock retry of Story 20.0).
- The KPI is raw, every figure is a count (attempts, errors, each error type); no percentage, no share (AD-4). It is read only through `OcuDocket.Product.Kpis` behind the `KpiReaderItem` hop (`OcuDocket.Product.KpiGate`).
- Every declaration of this story names `Step = "health-view"`; with that step off none is loaded (`Subclasses.Loaded`).
- The KPI is not a tile and not a task-check row: its declaration leaves `KpiName` empty and answers its name from `KpiNameOf()`, as `IssueKpiDeclaration` does, so `/v1/kpis` and `/v1/kpis/task-checks` are unchanged.
- [Q2] The prune keeps the 14 days exact: a row strictly older than 14 x 86400 s before the instant of the feed attempt is pruned; a row exactly 14 days old stays. Recorded-sample readings (`source = 'recorded-sample'`) and every `OcuHumidPeriod` record are never pruned, whatever their age.
- The prune and the 15-day tests run only on a throwaway `ci/stack.sh` stack, never on slot A. Weather tests use the stand-in or an empty source, never the live service.
- No clock read outside `OcuDocket.Core.Clock.Now()` (`ci/clock.py`); the prune's cutoff comes from the feed command's own `AttemptedAt`.

**Never:**
- Edit `src/OcuDocket/Flow/**` without the grant asked for in Q1; edit `release/steps`, `contract/**` or another worktree.
- Change the shape of `OcuFeedEvent`, `OcuHumidityReading` or the feed attempt (`weather_feed.py`, `Flow/Weather.cls`).
- Delete a message that is not completed, a message of any class other than the feed command and its reply, or an event-log entry.
- Add a tile, a grid place, a task-check row, an API area or screen text (Stories 20.2 and 20.3).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| COUNTS_MATCH_SQL | Steps `1 health-view`, no weather source; feed commands through the gate: 2 good, 2 no-answer, 1 refused-connection, 1 unreadable-answer | After the last command, the KPI read through `KpiGate.Read` gives attempts = SQL `COUNT(*)` of `SC_Data.OcuFeedEvent`, each type's count = SQL count `WHERE %EXACT(outcome) = <type>`, errors = the sum of the three types | No error expected |
| BUILT_BY_THE_FEED | One more feed command, no other build | The cube's fact count and the KPI's attempts each rise by 1 | No error expected |
| ALL_STATIONS_FAILED | A good attempt whose observations all failed (an event `good`, R2-9) | Counted as an attempt, not as an error | No error expected |
| FRESH_OR_RESTORED | Stack up with `OCUDOCKET_WEATHER_SOURCE=` (no fetch), after `ci/stack.sh restore` | No `OcuFeedEvent` row; the KPI reads attempts 0, errors 0, no type | No error expected |
| STEP_OFF | Steps `0 1` (health-view off) | `Subclasses.Loaded` holds neither declaration; `Recompute.BuildCubes(0)` builds no feed-health cube; `/v1/kpis` unchanged | No error expected |
| PRUNE_15_DAYS (DW-259) [Q1, Q2] | Rows aged 15 days, 14 days + 1 s, exactly 14 days and 13 days before a feed command's instant: weather-source readings, feed messages [Q2: and feed events]; recorded-sample readings and the storm warning older than 14 days | After the command: the 15-day and 14-day + 1 s rows are gone, the 14-day and 13-day rows stay, every recorded-sample reading and the storm warning stay, and task check 3 still marks its rows as matching | Prune error: the command's error after its recompute, as a failed write is |
| PRUNE_MESSAGE_IN_FLIGHT [Q1] | The feed command's own message (not completed), with a cutoff after its creation time | Not deleted | No error expected |
| NEWEST_ONCE (DW-259, [Q3] lead ruling (B)) | Humidity cube build over 14 days of readings | The newest-reading lookup runs once per source and type per cube build (`HumidityFigures` works each source's newest rows once, not once per fact); no index is added (AD-8); the build time is measured against the planning probe's 2.51 s unindexed and 0.16 s indexed figures and recorded | A build that cannot work the newest rows reports the error, never a wrong figure |
| BUILD_TIME (DW-378) | Throwaway stack, supplied dataset, stand-in source; 144 feed commands before and after this story | Per-command cube build seconds at command 1 and 144, and at 14 days of rows, recorded under Design Notes "Measurements" | Recorded, not asserted |

</intent-contract>

## Code Map

- `src/OcuDocket/Ops/OcuHumidityReadingCube.cls` -- the sibling to extend: a cube declaration over a head object, generated from a template (`HeadObject`, `Template`, `OverCandidates 0`, `CubeClass` in `OcuDocket.BI`).
- `src/OcuDocket/Ops/CubeDeclaration.cls` -- rank 5; `Apply` makes the cube (`Product.Cubes.MakeCube`) and grants its listing table (`GrantListing`, which needs the template to declare a listing).
- `src/OcuDocket/Product/Cubes.cls` -- `HumidityCubeSource` XData (the template to follow), `MakeCube` (compiles only when the text changed), `Build` (lines 134-137, `%BuildCube(name, 0, 0)`: synchronous, in the calling process, so a process-private hold set around it is seen by every fact's `FigureOf`; the one funnel of `BI.BuildCubes.Build`). A cube class over `SC.Data.OcuFeedEvent` cannot be a source file: that class exists only after the install's custom-object step.
- `src/OcuDocket/Flow/Recompute.cls:87-98` -- `BuildCubes(over)`: every loaded `CubeDeclaration` with that `OverCandidates`, class order, via `BI.BuildCubes.Build`. Read only. It calls `%GetCubeName` on the cube class, so with `health-view` on and step 1 off the install must stop (MakeCube cannot compile) before any recompute.
- `src/OcuDocket/Ops/OcuFeedEventObject.cls` -- `OcuFeedEvent` (`attemptedAt` text instant, `outcome` of `Flow.Feed.Outcomes`). Step 1.
- `src/OcuDocket/Ops/HumidityKpi.cls` -- the sibling KPI over a generated cube: `Applied()` guard, `Reads`, `Values` (drops the product's one unlabeled entry of an empty cube). `src/OcuDocket/Ops/KpiDeclaration.cls` -- base `Reads` (the plain read plus the dimension read), `One` (the plain value; `gone` when no value), `Definition`, `Members`. `src/OcuDocket/Ops/IssueKpiDeclaration.cls:15-17` -- "KpiName stays empty on purpose"; `src/OcuDocket/Api/Kpi.cls:83-110` filters tiles on that parameter.
- `src/OcuDocket/Product/Kpis.cls` (`Read`) and `src/OcuDocket/Product/KpiGate.cls` -- the one reader and its production hop.
- `src/OcuDocket/Text/Humidity.cls` -- a catalog class (`Prefix`) to copy the shape of for `Text/Feeds.cls`.
- `src/OcuDocket/Flow/Feed.cls:48-64` -- `Run`: `Check`, `WriteEvent`, `WriteReadings` (its failure branch recomputes and answers the write error), then `Recompute.Apply`. Granted edit (Q1): see Tasks.
- `src/OcuDocket/Flow/Weather.cls:123` -- sends `Feed` with `SendRequestAsync` from the business service `OcuDocket Weather`: measured on a stack, that request header ends `Status` 9 (Completed) and has NO reply header; a feed sent through `Flow.Gate.Send` (the tests) has an `OcuDocket.Flow.Outcome` reply header (`CorrespondingMessageId` = the request's ID).
- `irislib/Ens/MessageHeader.cls` -- read only: `TimeCreated` is UTC `YYYY-MM-DD HH:MM:SS.fff`; `Purge` (about line 477) purges every class, so the feed prune deletes by ID instead.
- `src/OcuDocket/Product/DataApi.cls:27-31` -- `Delete(path, uid)`, the writer path for custom data (AD-13).
- `src/OcuDocket/Ops/OcuHumidityReadingObject.cls` -- `dataTime` and `readingHour` are text `YYYY-MM-DDTHH:MM:SSZ` (fixed width, so a string comparison orders them; the TIMESTAMP lead does not apply). Sources: `weather-source`, `recorded-sample`.
- `src/OcuDocket/Product/HumidityFigures.cls` -- `FigureOf` (46-60) is the humidity cube's Figure source expression (`Cubes.cls:66`) and calls `Newest` (94-102, one `SELECT TOP 1 ... ORDER BY dataTime DESC, readingHour DESC`) once per fact: measured unindexed cost below. `Newest` answers 0 both for no row and for a negative SQLCODE. `Reading` (104-123, the KPI value's row) also calls `Newest`; it stays as it is. The class doc says FigureOf "holds no state".
- `src/OcuDocket/Test/Product/HumidityFiguresTest.cls` -- the sibling test to extend for NEWEST_ONCE: STACK ONLY, `Prefix "zz74-fig-"`, marks in `OnBeforeAllTests`, `Seeded()`, `TestAFeedRecomputeBuildsTheCubeWithOneFactForEachRow` (261).
- `src/OcuDocket/Ops/HumidityKpi.cls:16` and `src/OcuDocket/Ops/OcuHumidityReadingCube.cls:8` -- the humidity cube's logical name `OcuDocketHumidity`.
- `src/OcuDocket/Api/Humidity.cls` -- task check 3 (the recorded storm warning, an `OcuHumidPeriod` of `recorded-sample`).
- `src/OcuDocket/Test/Flow/WeatherTest.cls` -- `Feed(attemptedAt, outcome, rows)`, `Humid`, `Shift`, `CleanSince`, guard on `Config.InstallEnded()`, `Gate.Send(command, .outcome, 120)`; `src/OcuDocket/Test/Product/ReadingsFixture.cls` -- `Mark`, `DeleteSince`; `src/OcuDocket/Test/Flow/RecomputeTest.cls` -- `Settle`.
- `src/OcuDocket/Core/Config.cls:153-158` -- `Steps()`: the record `^OcuDocket.Config("steps")`, else `release/steps` plus `OCUDOCKET_STEPS`; `StepNames` already holds `health-view`, so no contended path changes for the step.

## Tasks & Acceptance

**Execution:**
- [x] This spec, Design Notes "Measurements" (DW-378) -- before any edit, on a throwaway stack built from the story base (`ci/stack.sh up --name e201m --ref <story_base> --env OCUDOCKET_STEPS=1 --env OCUDOCKET_WEATHER_SOURCE=`): send 144 feed commands through `Flow.Gate.Send` (good and failed, 10 minutes apart in `AttemptedAt`, 48 per session call) and record the seconds of `Recompute.BuildCubes(0)` at commands 1 and 144, then once more over 14 days of rows (2,380 weather-source readings and 2,016 events), and the seconds of `Cubes.Build("OcuDocketHumidity")` alone over those rows; `down`; repeat after the story with steps `1 health-view` (the humidity build compared with the planning probe's 2.51 s unindexed and 0.16 s indexed).
- [x] `src/OcuDocket/Product/HumidityFigures.cls` (DW-259, Q3 (B)) -- add `Parameter Cube = "OcuDocketHumidity"`; `Hold() As %Status`: the newest lookup once for each source (`LiveSource`, `RecordedSource`) and type (`CurrentType`, `ForecastType`), the four answers (found, dataTime, readingHour) kept in `^||OcuDocket.HumidityNewest(source, type)`; on a negative SQLCODE it holds nothing and answers an error naming the lookup. `Release()`: kills that global. `FigureOf`: uses the held answer when `$Data(^||OcuDocket.HumidityNewest(source, type))`, else `Newest` as today. `Newest` gains a trailing `Output sc As %Status` (error on SQLCODE < 0), read by `Hold`; existing callers are unchanged. Class doc: FigureOf reads only what `Hold` kept for the build in progress, else the table.
- [x] `src/OcuDocket/Product/Cubes.cls` -- (1) add XData `FeedHealthCubeSource`: cube over `SC.Data.@OBJECT@`, `countMeasureName="Attempts"`, dimension `Outcome` (level from `outcome`), listing `Events` (`uid,attemptedAt,outcome`); doc comment as `HumidityCubeSource`'s. (2) `Build`: when `cubeName = ##class(OcuDocket.Product.HumidityFigures).#Cube`, `Hold()` first (its error is the answer, no build), then `%BuildCube(cubeName, 0, 0)`, then `Release()` on every path (Try/Catch); every other cube builds as now.
- [x] `src/OcuDocket/Ops/FeedHealthCube.cls` -- new cube declaration: `Step "health-view"`, `CubeClass "OcuDocket.BI.OcuDocketFeedHealth"`, `OverCandidates 0`, `HeadObject "OcuDocket.Ops.OcuFeedEventObject"`, `Template "FeedHealthCubeSource"`.
- [x] `src/OcuDocket/Ops/FeedHealthKpi.cls` -- new KPI declaration: `Step "health-view"`, `KpiName` empty, `KpiNameOf()` = `OcuFeedHealth`, cube `OcuDocketFeedHealth`, measure `Attempts`, dimension `Outcome` / `[Outcome].[H1].[Outcome]`, `CatalogKeys "feeds.kpi"`; `Applied()` guard as `HumidityKpi`; `Counts(values)` answers `{attempts, errors, types:{<type>: count}}` as count strings: attempts = `One` (0 when gone), each failed type that has a member, errors their sum.
- [x] `src/OcuDocket/Text/Feeds.cls` -- new catalog, prefix `feeds`: `feeds.kpi.name`, `.units`, `.counted`, `.against`, `.left-out` (each at most 128 characters, US spelling, no banned word).
- [x] `src/OcuDocket/Product/FeedRetention.cls` (new, DW-259, U-107 as narrowed by U-113) -- `Prune(instant)`: cutoff = instant minus 1,209,600 s (`Cutoff`, same form; message form `YYYY-MM-DD HH:MM:SS`). (1) Readings: `SELECT TOP <Batch> uid FROM SC_Data.OcuHumidityReading WHERE source = 'weather-source' AND dataTime < ?`, each deleted through `DataApi.Delete`. (2) Messages: `Ens.MessageHeader` rows with `MessageBodyClassName = 'OcuDocket.Flow.Feed'`, `Status` Completed and `TimeCreated < ?` (at most `<Batch>`): delete each reply header (`CorrespondingMessageId` = its ID) and reply body, the `Feed` body (with its `Rows` stream) and the header. `Batch` = 500. Never an event, a recorded-sample reading, an `OcuHumidPeriod`, a message of another class, an in-flight header or an event-log entry. Stops at and answers the first error. Reads no clock.
- [x] `src/OcuDocket/Flow/Feed.cls` (granted, Q1 (a)) -- in `Run`, replace the final `Quit ##class(OcuDocket.Flow.Recompute).Apply(context, .recomputed)` with: `Set pruned = ##class(OcuDocket.Product.FeedRetention).Prune(..AttemptedAt)`, `Set sc = ##class(OcuDocket.Flow.Recompute).Apply(context, .recomputed)`, `If $$$ISERR(sc) Quit sc`, `Quit pruned`; add one line to the class doc's step list ("then prunes, see FeedRetention"). Nothing else in the file.
- [x] `src/OcuDocket/Test/Product/HumidityFiguresTest.cls` (NEWEST_ONCE) -- add `TestAHeldBuildReadsTheNewestRowsOnce`: store a current row of the weather source, `Hold()` (OK), store a newer current row: `FigureOf` gives the held row `live-now` and the newer row `other`; `Release()`: the newer row is `live-now`. Add `TestTheHumidityBuildReleasesWhatItHeld`: after `Cubes.Build(HumidityFigures.#Cube)` (OK) nothing is held, and each stored row's Figure member in the cube equals its `FigureOf`. Each test removes its rows by marks and calls `Release()` in every path.
- [x] `src/OcuDocket/Test/BI/FeedHealthTest.cls` -- new tier 2 class, STACK ONLY (guard `Config.InstallEnded()` as `WeatherTest`); events, readings and messages it makes removed by marks and IDs after each test, then `Recompute.BuildCubes(0)`: COUNTS_MATCH_SQL, BUILT_BY_THE_FEED, ALL_STATIONS_FAILED, FRESH_OR_RESTORED (asserts no stored event first), STEP_OFF (`^OcuDocket.Config("steps")` set to `0 1`, put back in every path), PRUNE_15_DAYS (instant T = the later of the clock and the recorded sample's newest `dataTime`, plus 15 days; rows at T-15d, T-14d-1s, T-14d, T-13d; message headers of this class back-dated by SQL on the throwaway stack; then task check 3 through `Api.Humidity.TaskCheck` still matches), PRUNE_MESSAGE_IN_FLIGHT (a `no-answer` feed at T: its own header stays).

**Acceptance Criteria:**
- Given idea DPI-I-772, when the story starts, then its status is checked and recorded under Design Notes, and the story continues only while it is a Community Opportunity (re-checked 2026-12-06, see Design Notes).
- Given feed commands of every outcome, when the KPI is read through the one reader, then attempts, errors and each type equal the SQL counts of `OcuFeedEvent`, and the counts moved with each command's own recompute.
- Given `health-view` off, when the installer and the recompute run, then nothing of this story is loaded or built and the `/v1/kpis` tile list (`Api.Kpi` declarations) is the same as with it on.
- Given a fresh install or a restore with no fetch, when the KPI is read, then it reads 0 attempts and 0 errors.
- Given rows aged 15 days and the recorded sample, when a feed command runs, then the prune removes the old weather-source readings and completed feed messages, keeps every feed event, the recorded sample and the storm warning, and task check 3 still matches (DW-259, U-107, U-113).
- Given a humidity cube build, when it builds the Figure dimension, then the newest rows of each source and type are looked up once for the build, the members equal `FigureOf` of each row, and nothing stays held after it (DW-259, Q3 (B)).
- Given the measurement runs, when the story ends, then Design Notes holds each feed command's cube build time before and after, at command 1, 144 and over 14 days of rows, and the humidity build over 14 days of rows (DW-378).

### Review Findings

Code review 2026-12-07 (stage cr, tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, none failed): 48 raw findings, 17 entries (high 0, med 5, low 12): 12 patched, 5 deferred to the ledger, 20 rejected (appendix below).

- [x] [Review][Patch] [med] A feed command's prune removes the fixed-date weather-source rows of `HumidityFiguresTest.TestAFeedRecomputeBuildsTheCubeWithOneFactForEachRow` from 2026-12-25 on, so the test goes red then [src/OcuDocket/Test/Product/HumidityFiguresTest.cls:267] -- the weather-source rows are now an hour before the clock; with the clock 20 days ahead the old rows were red and the new ones green.
- [x] [Review][Patch] [med] The direct-prune tests counted every old row on the stack (green only with at most 500) and deleted rows they had not stored [src/OcuDocket/Test/BI/FeedHealthTest.cls:31] -- their instant is now 2000-01-15 and their rows are in 1999, so they act on their own rows only.
- [x] [Review][Patch] [med] No assertion pinned that the prune deletes the bodies of the messages it removes [src/OcuDocket/Test/BI/FeedHealthTest.cls, TestAFeedCommandPrunesWhatIsOlderThan14DaysAndKeepsTheRest] -- the test records each request's and reply's body and asserts them gone or kept.
- [x] [Review][Patch] [med] No assertion pinned that a feed command prunes before its recompute (Q1 (a)) [same test] -- after the pruning command the humidity cube holds one fact for each reading left.
- [x] [Review][Patch] [med] `FeedRetention.DeleteMessage`'s "a body that is already gone is not an error" never applied: on the shared body extent a missing body answers ERROR #5825 (not an instance), not #5810, so one such header failed every later prune [src/OcuDocket/Product/FeedRetention.cls:122] -- it now tolerates both, as the platform's own purge (`Ens.MessageHeader.Purge`) does; new test `TestAnOldFeedMessageWhoseBodyIsGoneIsPrunedWithNoError` (red before the fix).
- [x] [Review][Patch] [low] "and its reply" of the 16dnoreply row could not fail: the test had deleted that reply itself [FeedHealthTest.cls, the prune test] -- asserted for the rows with a reply only.
- [x] [Review][Patch] [low] Three seam classes named a test class that does not exist, `OcuDocket.Test.Product.FeedRetentionTest` [src/OcuDocket/Test/Product/SeamNoReadingsRetention.cls:2, SeamSmallBatchRetention.cls:2, SeamNoTableFigures.cls:2]
- [x] [Review][Patch] [low] `FeedHealthTest`'s class doc named only "the two prune tests" as removing the stack's rows [src/OcuDocket/Test/BI/FeedHealthTest.cls:1]
- [x] [Review][Patch] [low] `HumidityFigures.Newest` missed a lookup that fails at fetch time, so `Hold` could hold "no row" and answer OK (a wrong figure, against NEWEST_ONCE's error rule) [src/OcuDocket/Product/HumidityFigures.cls:147]
- [x] [Review][Patch] [low] The prune test left its sixth header queued, so every run's clean-up waited the full 20 s of `RecomputeTest.Settle` [FeedHealthTest.cls, the prune test] -- the header is completed again after the prune (class run 1:33 before, 1:09 to 1:24 after).
- [x] [Review][Patch] [low] `FeedRetention`'s class doc said the data stops growing and that the prune follows every command's writes [src/OcuDocket/Product/FeedRetention.cls:3]
- [x] [Review][Patch] [low] The step-off test did not check that the feeds catalog is unloaded (AC "nothing of this story is loaded") [FeedHealthTest.cls, TestWithTheStepOffNothingIsLoadedOrBuiltAndTheTilesAreTheSame]
- [x] [Review][Defer] [low] `Flow/Feed.cls` doc step 4 says the command "prunes what is older than 14 days"; it prunes only after successful writes, and keeps events [src/OcuDocket/Flow/Feed.cls:11] -- deferred: DW-406 escalated (the fix is a Flow edit outside Q1 (a)).
- [x] [Review][Defer] [low] The feed-level prune-error test relies on `Flow.Feed.Check` accepting 2026-02-30 [src/OcuDocket/Test/BI/FeedHealthTest.cls, TestAFeedCommandAnswersTheErrorOfItsPruneAfterItsRecompute] -- deferred: DW-407 wontfix-accepted (a seam in Feed needs a Flow edit).
- [x] [Review][Defer] [low] Every recompute rebuilds the feed-health cube over every kept event: linear growth with time since restore [src/OcuDocket/Ops/FeedHealthCube.cls] -- deferred: DW-408 by-design (U-113, AD-5); about 0.19 s at 2,016 events (inference).
- [x] [Review][Defer] [low] No test pins `Hold` clearing a partial hold when a later lookup fails [src/OcuDocket/Product/HumidityFigures.cls, Hold] -- deferred: DW-409 wontfix-theoretical.
- [x] [Review][Defer] [low] `FeedHealthKpi` repeats `HumidityKpi`'s generated-cube guard (Apply, Applied, the empty Reads) [src/OcuDocket/Ops/FeedHealthKpi.cls; src/OcuDocket/Ops/HumidityKpi.cls:36-52] -- deferred: DW-410 wontfix-accepted (Rule 2; the spec's task says "as HumidityKpi").

**The lead's review items:**
- Q1 (a): `Run` changes only by the `Prune` call before `Recompute.Apply` and the prune's error answered after it; the class doc adds the step line, renumbers the next step and says when a prune error is answered. Within the grant; its wording is DW-406.
- Retention (U-107, U-113): `FeedRetention` removes, for each header, what the platform's purge removes for one: the body through its class's `%DeleteId` (the `Rows` stream with it), then the header through `Ens.MessageHeader.%DeleteId`, whose delete callback clears the header's message-bank and FIFO-group entries. No search-table entry exists to remove, because no OcuDocket class declares or uses a search table. The reply goes first, then the request; a body already gone is tolerated (patched). `Changes` is a business operation, so no business-process instance is left. `Ens.MessageHeader.Purge` cannot select one class, hence deletion by ID. AD-8 binds writes to the product's data, KPIs and issue flow through its REST calls. The messages of OcuDocket's own items in the interoperability store are none of those (nor one of AD-13's three homes), so U-113 covers them, not AD-8. Every feed event, recorded-sample reading and humid period stays (tests and mutations above).
- Q3 (B): `Hold` makes four lookups (two sources, two types) per humidity build; DW-378 recorded the humidity build over 14 days falling from 1.74 s to 0.10 s, with no index.
- U-56: the three `%ExecDirectNoPriv` reads of `FeedRetention` have constant SQL text (the table from a class parameter) and bind every value, `TOP ?` included; the allow-list count 3 matches (python unit tests pass).
- Public text (`Text/Feeds.cls`): `ci/catalogs.py check` passes (no banned word, no British spelling); each sentence states what the KPI does (counts of stored attempts, no share, an all-stations-failed attempt recorded good).
- DW-400: not caused by this story. WeatherTest whole passes 30 of 30 on a fresh stack of this tree in the CI configuration (steps `0`, the `.invalid` pin), alone and after FeedHealthTest. With step 1 on at install and an empty source, it fails the same one method on this tree and on the story base 8bd3d551. Routed to burndown.
- `Parameter Figures` (QA seam): its default is `OcuDocket.Product.HumidityFigures`, so `Build` makes the same calls (`Cube`, `Hold`, `Release`) as before; product behavior is unchanged.

**Rejected:**
- (acceptance) The spec's deferred list, file list and counts lag the QA stage -- the fix edits the spec under review; the lead's harvest and adjudication own them (DW-397, DW-398, DW-399 have tests in this diff).
- (acceptance) `Parameter Figures` puts the cube build outside `OcuDocket.Product` (AD-5) -- false: the one build method is still `Cubes.Build`; the seams are test subclasses that inherit it.
- (acceptance) Reply headers are deleted whatever their status -- maybe-false, at most low: `Changes` answers at once, so no reply is in flight 14 days after its completed request; a final reply that is not Completed (Discarded) would be orphaned if kept.
- (acceptance) The prune and the hold run with health-view off -- spec-bound: the Tasks and rulings Q1 (a), Q3 (B) make them step-1 behavior (DW-259); the catalog part is patched.
- (acceptance) The message prune keys on header ID and TimeCreated, against AD-13 -- false: AD-13's homes are the product's business and custom data and `OcuDocket.Store`; U-113 rules the messages pruned by age.
- (edge) A prune error is lost when the recompute also fails -- spec-bound (Design Note 6) and a Flow edit; the next attempt prunes again and answers it.
- (edge, blind) A reading delete that answers not-found, or always fails, stops the prune -- theoretical: the feed command is the only deleter of weather-source readings and commands are serial; a guard adds a branch.
- (edge) Feed messages that end Error, Aborted or Discarded are never pruned -- `Changes.Handle` always answers an Outcome with an OK status, so feed requests end Completed; the Never list keeps the rest.
- (edge) A far-future instant prunes everything -- the instant is `Core.Clock`'s; a guard adds a branch for an unreachable state.
- (edge) A 14-day outage prunes every weather-source reading -- spec-bound (U-107, U-113: 14 days exact).
- (edge) A catch-up of 500 loopback deletes could pass the gate's 120 s -- false at the measured rate: pruning 79 readings added about 0.3 s to a command (DW-378 row).
- (edge) health-view without step 1 fails the cube's compile -- the install stops and names the class (Design Note 5).
- (edge) A failed feed-health build stops the humidity build in the same recompute (first error stops `BuildCubes`, class order) -- low and unlikely (lock errors retried 5 times; the next command builds); the fix is in `Flow/Recompute.cls` (contended).
- (edge) A cube name in another case skips the hold -- false: the only caller passes the declared class's `%GetCubeName`.
- (edge) A cube that is not compiled reads as zero attempts -- low and unreachable: with health-view on the install compiles the cube or stops.
- (verification-gap) `$Parameter(seam, "Batch") = 2` checks a constant -- a precondition of the test, not a pin.
- (verification-gap) AC1 and AC7 have no mutation line -- recorded checks (the idea's status, the measurements), not code.
- (verification-gap) The zero-event test needs a restored stack -- spec-bound (FRESH_OR_RESTORED).
- (verification-gap) The spec contradicts itself on what is untested -- a spec edit; the lead's.
- (blind) `FeedRetention` repeats `Feed`'s source and object names -- low: the spine fixes both names (Structural Seed); reading a Flow parameter from Product adds a cross-package dependency.

## Spec Change Log

- 2026-12-06 (plan round 3): Q3 (B) planned: `HumidityFigures.Hold`/`Release` around the humidity build in `Cubes.Build`, two `HumidityFiguresTest` methods, one AC; the index task, the Q3 (A) paths and the Q3 veto item removed; DPI-I-772 re-checked; status ready-for-dev.

- 2026-12-06 (lead, re-dispatch round 3): the re-plan halted on Q3 (the index has no documented call under AD-8); the lead ruled (B), a once-per-build newest lookup and no index. The intent row NEWEST_INDEXED became NEWEST_ONCE; status reset to draft.

- 2026-12-06 (lead, re-dispatch round 2): the plan halted on two intent gaps; the orchestrator ruled Q1 (a) (Feed.cls edit granted) and Q2 (A) (keep feed events; veto item U-113 with U-107). The rulings are written into the Approach and under "Orchestrator rulings"; status reset to draft for a re-plan.

## Review Triage Log

### 2026-12-07 -- Review pass
- verdicts: 28 findings -- high 0, medium 6, low 18, false 2, maybe-false 2
- findings:
  - `[low]` `[reject]` (blind) a feed outage over 14 days prunes the newest weather readings -- the rows are older than the 14-day retention the owner ruled (U-107, U-113); the figures fall back to "other" because the data is that old; keeping the newest row would change the ruling.
  - `[low]` `[reject]` (blind) a failed reading delete stalls the message prune and the comments omit the skipped paths -- the Tasks say "stops at and answers the first error"; the class and `Feed` docs state the order.
  - `[low]` `[reject]` (blind) no ORDER BY in the batch reads, and replies of another class stay -- every old row is reached over the attempts, and the reply class is the spec's `OcuDocket.Flow.Outcome`.
  - `[medium]` `[patch]` `[defer]` (blind) the retention rules are partly unpinned (batch cap, other class, not-completed, prune failure, Hold failure, month and leap-day cutoffs) -- patched: the not-completed row (`17dqueued`) and the reply-less row (`16dnoreply`) in the prune test; deferred: the prune error path, the batch cap, the other-class filter, the Hold failure (the deferred list).
  - `[low]` `[patch]` (blind) the prune tests wipe the stack's earlier feed history and the header did not say so -- the class doc now says so (a restore brings the rows back).
  - `[false]` `[reject]` (blind) the `Cubes.Build` hold is out of scope and its name compare is case-sensitive -- the hold is the Q3 (B) ruling's task; the only caller passes the declaration's own literal.
  - `[low]` `[reject]` (blind) no test reads the rendered `feeds.kpi.*` sentences -- `ci/catalogs.py check` passes and the Step mutation run showed the install failing with "no catalog for feeds.kpi.name"; the sentences are rendered by Story 20.2.
  - `[low]` `[reject]` (edge) a prune error is lost when the recompute also fails -- the spec fixes the order: write error, recompute error, prune error (Design Note 6).
  - `[low]` `[reject]` (edge) one failing reading delete stops the message prune -- the same as the second blind finding.
  - `[low]` `[reject]` (edge) a concurrent delete of a selected reading aborts the prune -- the feed command is the only deleter and commands are serial; a race is not reachable.
  - `[low]` `[reject]` (edge) a far-future `AttemptedAt` prunes everything -- the instant is the business service's clock reading (`Core.Clock`); a guard adds a branch for a state nobody reaches.
  - `[low]` `[reject]` (edge) an impossible date in `AttemptedAt` makes every prune error -- `Check` and the feed's source give a real instant; the Try/Catch answers a status.
  - `[low]` `[patch]` (edge) `DeleteReplies` reads replies by `CorrespondingMessageId`, which has no index -- patched: the read adds the request's `SessionId` (indexed); the prune test's reply assertions pass.
  - `[low]` `[patch]` (edge) `DeleteReplies` checks the SQLCODE only before the fetch loop -- patched: the check after the loop, as in `PruneMessages`.
  - `[maybe-false]` `[reject]` (edge) a first catch-up batch of 500 deletes could outlast a gate timeout -- the feed runs from the service asynchronously, so no gate waits; it would be low.
  - `[false]` `[reject]` (edge) the humidity compare is case-sensitive -- the same as the blind finding, which is false.
  - `[low]` `[reject]` (edge) health-view without step 1 fails the cube compile -- Design Note 5: the install stops at the cube declaration and names the class, as the spec decided.
  - `[maybe-false]` `[reject]` (edge) a reply header that is not completed is deleted with its completed request -- a reply of a completed request is delivered before the request completes; it would be low.
  - `[medium]` `[patch]` (verification-gap) a build that never calls `Hold` passes every test -- patched: `TestTheHumidityBuildReleasesWhatItHeld` plants a stale held answer that only a holding build replaces; mutation recorded.
  - `[medium]` `[defer]` (verification-gap) the prune error path and its order after the recompute are unpinned -- a prune error is not provokable on a stack without a seam in the product classes; deferred.
  - `[medium]` `[patch]` (verification-gap) a message with no reply header (the production shape) is never pruned in a test -- patched: `16dnoreply`; mutation recorded.
  - `[medium]` `[patch]` `[defer]` (verification-gap) the batch cap and the message filters are not pinned -- patched: the not-completed row; deferred: the batch cap and the other-class filter.
  - `[medium]` `[defer]` (verification-gap) the Hold and Build error paths have no test -- a failing lookup needs a seam; deferred.
  - `[low]` `[patch]` (verification-gap) ACs without a mutation line, and weaker mutations -- patched: six mutation lines (Verification).
  - `[low]` `[reject]` (verification-gap) the zero-event test and the prune tests depend on a restored stack -- the FRESH_OR_RESTORED row asks for exactly that assertion; the spec's Shared surfaces and the Verification commands restore first.
  - `[low]` `[reject]` (verification-gap) `Text.Feeds` and the uncompiled-cube branch have no executed test host -- the Step mutation run executed the catalog; the branch is `HumidityKpi`'s pattern.
  - `[low]` `[reject]` (verification-gap) the prune stops at the first error -- by design (see above).
  - `[low]` `[reject]` (verification-gap) `Counts` has a redundant `If gone` -- harmless.
  - (intent-alignment) no findings: the auditor reported the readings only; the divergences it names (a class-level surface rather than the HTTP area, which is Story 20.2's; the measurements as a recorded artifact) are the spec's scope.

## Design Notes

**DPI-I-772 (first AC):** checked 2026-12-06 (plan round 1) and re-checked 2026-12-06 (plan rounds 2 and 3; round 3 the same text) from the public page `https://ideas.intersystems.com/ideas/DPI-I-772` (curl): title "Add an "error stats" visualizer (graph, dashboard or KPI) to production interface"; Status **Community Opportunity**; category InterSystems IRIS for Health; created Jul 3, 2025; 1 vote, 1 comment; admin response Nov 25, 2026: "The status has been changed to "Community Opportunity"." The story continues.

**Governing ADs:** AD-2, AD-3 (cutoff from the attempt's instant), AD-4 (raw counts; one reader), AD-5 (own cube, no as-of level, built by every recompute through the one build method), AD-8 (documented calls only: no index, Q3 (B)), AD-10 (the prune runs inside the feed command), AD-12 (saved copy holds no feed event), AD-13 (custom data deleted through the data API, by uid), AD-20 (feeds; counts since the latest restore), AD-22, AD-23 (step `health-view`, `ci/stack.sh` only).

**Orchestrator rulings applied:** Q1 (a): one edit to `Flow/Feed.cls` (footprint extension). Q2 (A), U-113 with U-107: every feed event is kept; the intent's bracketed "[Q2: and feed events]" clauses do not apply.

**Decided in-stage (each reversible inside this story):**
1. *Cube from a template* (extend `HumidityCubeSource`/`MakeCube`): a source cube class over `SC.Data.OcuFeedEvent` cannot compile before the install creates the object.
2. *Not a tile:* `KpiName` empty, `KpiNameOf()` overridden (the `IssueKpiDeclaration` convention): grid places 1 to 8, task checks and `Api/Kpi.cls` unchanged.
3. *Errors* = the sum of the three failed types' raw counts (a sum, not a share).
4. *All stations failed (R2-9):* such an attempt is recorded `good` with an empty detail, so it counts as an attempt and not as an error; a lasting station outage shows only in the feed messages and the event log. The counts are exactly what `OcuFeedEvent` records.
5. *Step 1 needed:* with `health-view` on and `1` off the install stops at the cube declaration, which names the class.
6. *Prune placement:* after the writes on the success path only; a failed write answers its error as today and the next attempt (10 minutes) prunes. Error order: write error, then recompute error, then prune error.
7. *Messages:* deleted by ID from the interoperability message store (OcuDocket's own message classes; `Ens.MessageHeader.Purge` would delete every class). Read as outside AD-8's "data, KPIs and the issue flow" (the product's data); listed for veto below.
8. *Batch 500 per class per command:* steady state deletes about one attempt's rows; an instance that ran long before this story catches up over a few attempts.
9. *Q3 (B) "with the index":* the Approach's and Q2's "with the index" is superseded by the lead's Q3 ruling (B): no index; NEWEST_ONCE governs.
10. *Hold by the cube's name:* `Cubes.Build` holds the newest rows only for the humidity cube (`HumidityFigures.Cube`), so a failed lookup never fails another cube's build and a step without the readings table builds as now. The name repeats `HumidityKpi.CubeName` because Product code does not read an Ops declaration.
11. *A process-private hold:* `%BuildCube(name, 0, 0)` processes facts in the calling process (pAsync 0, inference until `TestTheHumidityBuildReleasesWhatItHeld` and the measurement confirm it). `Release` runs on every path, so no later call in the process reads an old answer. A build that does not go through `Cubes.Build` (none known) falls back to the per-fact lookup: the same figures, only slower.

12. *Reads of the prune are `%ExecDirectNoPriv` (decided in-stage, veto item U-56):* `FeedRetention` has three reads of constant SQL text (the old readings, the old completed feed commands, a command's replies); they are listed in `python/tests/test_lots_source.py` (`ALLOWED`, 3) because the change item's user does not hold SELECT on the product's tables (the feed's own reads are `%ExecDirectNoPriv` for the same reason). `TOP ?` binds the batch size so no read takes a numeric parameter in its SQL text.
13. *Test messages:* `FeedHealthTest` back-dates the request headers it makes by SQL (`UPDATE Ens.MessageHeader SET TimeCreated`), stack only, and removes every feed command and reply header after its mark with their bodies after each test.
14. *Readings of the prune test* use the fetch's form: `readingHour` cut to the hour and `dataTime` the instant (an hour that is not on the hour made the recompute fail, measured).
15. *Reply headers* are deleted only when their body class is `OcuDocket.Flow.Outcome` (`ReplyClass`); the request only when its body class is `OcuDocket.Flow.Feed`.

**Measurements (planning probes, throwaway stack `ocd-epic-20-e201p`, steps `1`, torn down):** `CREATE INDEX ... ON SC_Data.OcuHumidityReading` answers SQLCODE -300 "DDL not enabled for class 'SC.Data.OcuHumidityReading'" (the product's generated class has `DdlAllowed` 0); the data model API documents no index. An index added through the class dictionary compiled, built, left the data API's create and the data model's definition working, and was chosen by the plan of `Newest`'s query at 80 rows as a covering index `(source, readingType, dataTime, readingHour)`. Over 2,460 readings (14 days of weather-source rows plus the recorded sample): 2,460 `Newest` calls 1.69 s unindexed vs 0.048 s indexed; the humidity cube build (`Cubes.Build("OcuDocketHumidity")`) 2.51 s unindexed vs 0.16 s indexed. DW-378's full before/after runs are the first task.

**Measurements (DW-378, implement stage, throwaway stack `ocd-epic-20-e201`, dataset supplied, stand-in source, torn down):** each figure is the seconds of one call in a session on the stack. Commands go through `Flow.Gate.Send`, 10 minutes apart in `AttemptedAt` (from 2026-12-05T00:00:00Z), in the cycle good, good, no-answer, unreadable-answer; a good command carries one current row and 24 forecast hours. `BuildCubes(0)` is `Recompute.BuildCubes(0)` (every loaded cube of a recompute); `Humidity` is `Cubes.Build("OcuDocketHumidity")` alone. The 14-day state is 2,380 weather-source readings (plus the sample's 80) and 2,016 events, written through the data API after the 144 commands.

| State | Before (story base 8bd3d551, steps `1`) | After (this story, steps `1 health-view`) |
|-------|------------------------------------------|-------------------------------------------|
| after command 1: BuildCubes(0) / Humidity / the command | 0.467 / 0.039 / 0.97 | 0.479 / 0.028 / 1.61 (cold first call) |
| after command 144 (199 readings, 144 events): BuildCubes(0) / Humidity / the command | 0.478 / 0.059 / 0.67 | 0.516 / 0.031 / 0.68 |
| 14 days of rows: BuildCubes(0) (two runs) | 2.13, 2.12 | 0.68, 0.70 |
| 14 days of rows: Humidity (two runs) | 1.74, 1.71 | 0.101, 0.100 |
| 14 days of rows: one feed command (no-answer) | 2.35 | 1.32 (it pruned 79 readings older than 14 days), then 1.06 |
| after the prune (2,301 readings): BuildCubes(0) | not measured | 0.63 |

The humidity build over 14 days fell from 1.7 s to 0.10 s (the planning probe: 2.51 s unindexed, 0.16 s indexed), about as fast as the index, with none added; the build no longer grows with the square of the readings. The after runs include the feed health cube's build in BuildCubes(0). The 389 forecast rows of the 14-day seeding were 16 days old at the last command, so the prune removed the 79 of them past 14 days (the two runs seeded the same rows).

**Feed events and `Rows` streams (measured):** deleting a completed feed command by `FeedRetention` also removes its `Rows` stream (the stream's `^Ens.MessageBodyS` entry is gone after the prune). A feed command sent through the gate has a reply header of `OcuDocket.Flow.Outcome`; the prune removes it with its body.

**Pre-existing failure (measured, not caused by this story):** `OcuDocket.Test.Flow.WeatherTest.TestTheDeclarationsLeaveTheWeatherItemInTheProductionDisabled` fails ("the item has no job before the test") when the whole class runs, on a fresh stack of the story base as well as on this story's tree, and passes alone; 29 of the class's 30 methods pass in both. An earlier test of the class leaves the item with a job.

**Ledger inbox:** DW-259 -- the FeedRetention, Feed.cls, HumidityFigures and Cubes.Build tasks, the PRUNE and NEWEST_ONCE rows (the index of the original wording is replaced by Q3 (B)). DW-378 -- the measurement task and the BUILD_TIME row.

**Integration ACs:** consumer `Recompute.BuildCubes(0)` (every feed command) builds the cube, and the KPI read through `KpiGate` changes with it (BUILT_BY_THE_FEED). Consumes: Epic 7 (`OcuFeedEvent`, `Flow.Feed`, weather test helpers), Epic 8 (`Recompute.BuildCubes`, `BI.BuildCubes`), Story 20.0 (status-code lock retry). Consumed-by: Story 20.2 (`OcuDocket.Api.Feeds` reads `FeedHealthKpi.Reads` through `KpiGate` and answers from `Counts`; it adds its sentences to `Text/Feeds.cls`).

**Extend, don't copy (Rule 2):** `HumidityCubeSource`/`MakeCube`, `OcuHumidityReadingCube`, `HumidityKpi.Applied`, `KpiDeclaration.One`, `IssueKpiDeclaration`'s empty `KpiName`, `WeatherTest.Feed`/`Humid`/`CleanSince`, `ReadingsFixture`, `HumidityFigures.Newest` (Hold reuses it), `HumidityFiguresTest` (extended), Story 20.0's `RecomputeTest.Settle`. `FeedRetention.Cutoff` repeats the arithmetic of `WeatherTest.Shift` because product code does not call a test class.

**Veto items (for the lead):** the KPI's catalog texts (new product KPI label and description); the prune (retention, U-107/U-113); deleting feed messages by ID outside AD-8's named calls (decision 7, covered by U-113 per the lead's Q3 note). The three new `%ExecDirectNoPriv` reads of `FeedRetention` (owner condition U-56; decision 12), listed in the allow-list test. Public text added: `feeds.kpi.name` "Weather feed attempts", `.units` "attempts", `.counted`, `.against`, `.left-out` in `Text/Feeds.cls`.

**Footprint extensions:** `src/OcuDocket/Product/{Cubes,FeedRetention,HumidityFigures}.cls`, `src/OcuDocket/Ops/{FeedHealthCube,FeedHealthKpi}.cls`, `src/OcuDocket/Text/Feeds.cls`, `src/OcuDocket/Test/BI/FeedHealthTest.cls`, `src/OcuDocket/Test/Product/HumidityFiguresTest.cls`; contended and granted: `src/OcuDocket/Flow/Feed.cls` (Q1 (a)); also outside the footprint and not contended (implement stage): `python/tests/test_lots_source.py` (the `%ExecDirectNoPriv` allow-list gains `Product/FeedRetention.cls`: 3). No other path changed: `contract/**`, `release/steps`, `ci/` and every other Flow class are untouched.

**Rule 3:** not user-facing in this story (cube, KPI, retention); the API and screen are Stories 20.2 and 20.3.

## Orchestrator rulings (2026-12-06, answers to the plan's intent gaps)

- **Q1 -- option (a), granted (decide):** one minimal edit to `src/OcuDocket/Flow/Feed.cls`: `Run` calls `OcuDocket.Product.FeedRetention.Prune(..AttemptedAt)` after its writes and before `Recompute.Apply`, and reports a prune error after the recompute. Epic 10 owns `Flow/**` but does not touch `Feed.cls`: keep the edit to those few lines so a merge with Epic 10 stays plain. No other Flow file is granted. Footprint extension.
- **Q2 -- option (A), veto item U-113 (cite it next to U-107):** keep every feed event, so AD-20, FR-31 and Story 20.2's "counting since the latest restore" stand. Prune the feed messages and the weather-source readings at 14 days, with the index. U-107's condition stands: the recorded sample's readings and task check 3's storm warning are never pruned, and a test with 15-day-old rows shows the prune and the check passing. The events clause in U-107's wording was the orchestrator's overreach in the veto text, not the owner's intent.

## Verification

All stack commands run with `TMPDIR=<session scratchpad>` exported; one stack at a time; `S` = `e201`.

**Commands:**
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`: IRIS 2026.1, web 52860), then `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of each new or changed class -- expected: clean compile.
- (loop) `python3 -I ci/clock.py check && python3 -I ci/catalogs.py check` -- expected: PASS.
- (loop) `bash ci/stack.sh up --name e201 --env 'OCUDOCKET_STEPS=1 health-view' --env OCUDOCKET_WEATHER_SOURCE= > "$TMPDIR/e201.log" 2>&1; echo rc=$?` (after edits: `bash ci/stack.sh reload --name e201`) -- expected: rc=0, attempt=1.
- (loop) `bash ci/stack.sh restore --name e201`, then one `bash ci/stack.sh session --name e201 SC` running `##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test", "OcuDocket.Test.BI.FeedHealthTest", "/nodelete")` -- expected: all pass, methods run equal the Test methods; then the same class again -- expected: all pass.
- (loop) `bash ci/stack.sh restore --name e201`, then one session running `DebugRunTestCase("OcuDocket/Test", "OcuDocket.Test.Product.HumidityFiguresTest", "/nodelete")` -- expected: all pass (the two NEWEST_ONCE methods included), methods run equal the Test methods.
- (once) One session per class, each in its own tool call: `OcuDocket.Test.Flow.WeatherTest`, `OcuDocket.Test.Flow.RecomputeTest`, `OcuDocket.Test.Product.CubesTest`, `OcuDocket.Test.Ops.StepOneDeclarationsTest`, `OcuDocket.Test.Core.SubclassesTest` -- expected: all pass.
- (once) `bash ci/static-checks.sh`, `bash ci/tests/python-unit.test.sh`, `bash ci/tests/signature.test.sh` -- expected: each passes. Then `bash ci/stack.sh down --name e201` and `docker compose ls -a` shows none of ours.

**Mutations (Rule 19, one per AC):** cube declaration `OverCandidates 1` -> BUILT_BY_THE_FEED red; `Counts` errors counting `good` -> COUNTS_MATCH_SQL red; `FeedHealthKpi` `Step "1"` -> STEP_OFF red; cutoff `<=` instead of `<` -> PRUNE_15_DAYS red on the exactly-14-days row; prune without `source = 'weather-source'` -> PRUNE_15_DAYS red (recorded sample, task check 3); prune without the Completed filter -> PRUNE_MESSAGE_IN_FLIGHT red; `FigureOf` ignoring the hold (always `Newest`) -> `TestAHeldBuildReadsTheNewestRowsOnce` red; `Cubes.Build` without `Release` -> `TestTheHumidityBuildReleasesWhatItHeld` red.

**Mutation results (Rule 19, implement stage; each applied to the class on the stack, the test class run, the class put back, then a reload):**
- mutation: `FeedHealthCube.OverCandidates` 0 -> 1: `FeedHealthTest` red (5 of 7 methods; "one more feed command: one more fact", "the attempts are the SQL count of the events").
- mutation: `FeedHealthKpi.Failed` counting `good` as a failed type: `FeedHealthTest` red ("the errors are the sum of the three failed types", "a good attempt is not a failed type", "it is not an error").
- mutation: `FeedHealthKpi` and `Text.Feeds` `Step "health-view"` -> `"1"`: `TestWithTheStepOffNothingIsLoadedOrBuiltAndTheTilesAreTheSame` red ("and no KPI declaration"). (The KPI alone at `"1"` fails the install of the declarations, "no catalog for feeds.kpi.name", so the class cannot start: red as well.)
- mutation: `FeedRetention.PruneReadings` `dataTime <` -> `dataTime <=`: `TestAFeedCommandPrunesWhatIsOlderThan14DaysAndKeepsTheRest` red ("the reading of 14d stays").
- mutation: `PruneReadings` without `source = 'weather-source'`: the same test red ("every reading of the recorded sample stays", "the recorded storm warning stays listed", "task check 3 holds its rows").
- mutation: `PruneMessages` without `Status = completed`: `TestAFeedCommandsOwnMessageIsNotPrunedWhileItRuns` and the prune test red ("the change item applies the no-answer feed command").
- mutation: `HumidityFigures.Lookup` ignoring the hold: `HumidityFiguresTest.TestAHeldBuildReadsTheNewestRowsOnce` red.
- mutation: `Cubes.Build` without `Release`: `HumidityFiguresTest.TestTheHumidityBuildReleasesWhatItHeld` red ("nothing stays held after the build").
- mutation (review pass): `Cubes.Build` taking no hold (`Set sc = $$$OK` for the `Hold` call): `TestTheHumidityBuildReleasesWhatItHeld` red ("each fact's Figure member is FigureOf of its row, 86 rows compared"; the test plants a stale held answer that only a build that holds replaces).
- mutation (review pass): `FeedRetention.DeleteReplies` answering an error when the request has no reply: `TestAFeedCommandPrunesWhatIsOlderThan14DaysAndKeepsTheRest` red ("the message of 16dnoreply is gone").
- mutation (review pass): `PruneMessages` selecting queued headers too (`Status IN (?, 2)`): the same test red ("a message that is not completed stays, however old").
- mutation (review pass): `PruneMessages` `TimeCreated <` -> `<=`: the same test red ("the message of 14d stays").
- mutation (review pass): `Flow/Feed.cls` `Run` without the `Prune` call: the same test red (the 15d, 14d1s, 16dnoreply and 17dqueued rows are not pruned).
- mutation (review pass): `FeedHealthKpi.Counts` adding 1 to the attempts: `TestAnInstanceWithNoEventReadsZeroAttemptsAndZeroErrors` red ("0 attempts"), with `TestTheKpiCountsEveryAttemptAndEachFailedType` and `TestAFeedCommandsOwnMessageIsNotPrunedWhileItRuns`.

**QA stage (Rule 19; each mutation applied to a scratchpad copy loaded into the throwaway stack `e20q` only, the test class run, the stack restored; the working tree was never mutated):**
- Test files (QA): `src/OcuDocket/Test/BI/FeedHealthTest.cls` (six methods added: the batch cap, another class's message, the prune that cannot read, an instant that is not a date, a feed command whose prune fails, the cutoff arithmetic; 13 methods), `src/OcuDocket/Test/Product/HumidityFiguresTest.cls` (three methods added: a failed lookup, a build whose hold fails, a build that fails; 14 methods). Seam classes (test support, not tests): `src/OcuDocket/Test/Product/SeamSmallBatchRetention.cls`, `SeamNoReadingsRetention.cls`, `SeamNoTableFigures.cls`, `SeamUnbuildableFigures.cls`, `SeamHoldFailsCubes.cls`, `SeamBuildFailsCubes.cls`. The seam in product code is `Parameter Figures` on `OcuDocket.Product.Cubes` (the class `Build` holds and releases through; default `OcuDocket.Product.HumidityFigures`).
- DW-397 closed (prune error path): a feed command at an instant that passes `Check` and is not a date stores its event and answers the prune's error after its recompute; `FeedRetention.Prune` answers a failed read and a failed cutoff, and stops at the first error.
- DW-398 closed (batch cap, other-class filter); DW-399 closed (Hold failure, Build with a failing hold, Build that fails and still releases). Not closable: the `Catch` branch of `Cubes.Build` (`%BuildCube` answered a status for every cube name tried, none threw) and the order "recompute error before prune error" (no seam makes the recompute fail).
- mutation: `FeedRetention.Prune` also deleting events older than the cutoff (U-107/U-113) -> `FeedHealthTest.TestAFeedCommandPrunesWhatIsOlderThan14DaysAndKeepsTheRest` red ("every feed event stays").
- mutation: `PruneReadings` ignoring `Batch` (`TOP 1000000`) -> `TestAPruneRemovesAtMostOneBatchOfEachKind` red ("it removed two old readings, no more"); the same for `PruneMessages` ("and two old feed messages, no more").
- mutation: `PruneMessages` without the class condition (`OR 1 = 1`) -> `TestAMessageOfAnotherClassStaysHoweverOld` red (with three other methods).
- mutation: `Prune` not stopping at the first error -> `TestAPruneThatCannotReadTheReadingsStopsAndAnswersTheError` red ("it stopped at the first error: the messages were not touched").
- mutation: `Prune` swallowing an exception (`Set sc = $$$OK` in the `Catch`) -> `TestAnInstantThatIsNotADateRemovesNothingAndAnswersTheError` and `TestAFeedCommandAnswersTheErrorOfItsPruneAfterItsRecompute` red.
- mutation: `Flow/Feed.cls` `Quit pruned` -> `Quit $$$OK` -> `TestAFeedCommandAnswersTheErrorOfItsPruneAfterItsRecompute` red ("the prune's error is the command's answer"); with the prune error answered before the recompute (`If $$$ISERR(pruned) Quit pruned` after the `Prune` call) the same test red ("and its recompute built the cube before the error was answered").
- mutation: `KeepSeconds` 1209600 -> 1209601 -> `TestAFeedCommandPrunesWhatIsOlderThan14DaysAndKeepsTheRest` red ("the reading of 14d1s is gone") and `TestTheCutoffIs14DaysBeforeTheInstantAcrossMonthsYearsAndALeapDay` red.
- mutation: `HumidityFigures.Hold` swallowing the lookup status (`If 0 {`) -> `HumidityFiguresTest.TestAFailedLookupHoldsNothingAndAnswersTheError` and `TestABuildWhoseLookupFailsAnswersTheErrorAndBuildsNothing` red.
- mutation: `Cubes.Build` ignoring a failed hold -> `TestABuildWhoseLookupFailsAnswersTheErrorAndBuildsNothing` red ("the cube was not built").
- mutation: `Cubes.Build` not releasing when the build fails -> `TestABuildThatFailsStillReleasesWhatItHeld` red ("Release ran once").
- results on `e20q` (torn down): `FeedHealthTest` 13 of 13 twice, `HumidityFiguresTest` 14 of 14, `CubesTest` 2, `RecomputeTest` 12, `StepOneDeclarationsTest` 9, `SubclassesTest` 5; `ci/static-checks.sh`, `ci/tests/signature.test.sh`, `ci/clock.py`, `ci/catalogs.py` pass.

**Code review (Rule 19; throwaway stack `e20r` of this tree in the CI configuration: steps `0`, the `.invalid` weather pin. Each mutant is a scratchpad copy loaded into the stack only, then the test method run, then the original loaded back; the working tree was never mutated):**
- mutation: `FeedRetention.DeleteMessage` without the body's `%DeleteId` -> `FeedHealthTest.TestAFeedCommandPrunesWhatIsOlderThan14DaysAndKeepsTheRest` red ("with the body of its feed command", "with the reply's body").
- mutation: `Flow/Feed.cls` `Run` calling `Prune` after `Recompute.Apply` -> the same test red ("the command pruned before its recompute: the humidity cube holds one fact for each reading left").
- mutation: `Text.Feeds` `Step "health-view"` -> `"1"` -> `TestWithTheStepOffNothingIsLoadedOrBuiltAndTheTilesAreTheSame` red ("and no catalog of the feed").
- mutation: `DeleteMessage` tolerating only #5810 (the code before this review) -> `TestAnOldFeedMessageWhoseBodyIsGoneIsPrunedWithNoError` red ("the prune answers OK => ERROR #5825: Not an instance of OcuDocket.Flow.Feed").
- mutation (clock): `HumidityFiguresTest.TestAFeedRecomputeBuildsTheCubeWithOneFactForEachRow` with its weather-source rows at the earlier fixed 2026-12-11 dates and `^OcuDocket.Clock("testOffset")` 20 days (clock 2026-12-27) -> red ("and the table holds the 4 rows of the test and the seeded sample's"); the patched method with the same offset passes.
- results on `e20r` (torn down): after the patches, `FeedHealthTest` 14 of 14 twice after a restore, then `HumidityFiguresTest` 14 of 14; before them, `WeatherTest` 30 of 30 whole on the fresh stack and again after `FeedHealthTest` (13 of 13). `WeatherTest` with steps `1 health-view` at install and an empty source: 29 of 30, the same one method failing on this tree and on the story base 8bd3d551 (DW-400). `ci/static-checks.sh`, `ci/tests/signature.test.sh`, `ci/tests/python-unit.test.sh` (820), `ci/clock.py`, `ci/catalogs.py` pass.

**Shared surfaces:** the loaded cube and KPI declarations (any test that turns on `health-view` sees one more of each, e.g. `SubclassesTest`); completed `OcuDocket.Flow.Feed` messages and weather-source readings older than 14 days before a feed's instant (PRUNE tests prune every such row on the stack); the process-private `^||OcuDocket.HumidityNewest` (released after every humidity build and by each test). Every test added or changed passes on a fresh environment, in either order.

## Lead ruling Q3 (2026-12-06, re-dispatch round 3)

- **Q3 -- option (B) (decide; doctrine U7 step 1, comply with the AD):** keep AD-8. No index is added: no documented call makes one, and a class-dictionary change to the product-generated `SC.Data.OcuHumidityReading` is outside AD-8's named exceptions. `HumidityFigures` works each source's newest rows once per cube build instead of once per fact, so the build stops growing with the square of the rows, which is what DW-259's index was for. The intent row is now NEWEST_ONCE; the epics.md DW-259 bullet is amended to match. Measure the build time after the change on the throwaway stack and record it with DW-378's numbers. (A) was rejected because an AD amendment is the orchestrator's, and a regenerated product class would drop the index. (C) was rejected because the build would still grow within the 14 days.
- Decision 7 (feed messages deleted by ID) falls under veto item U-113, which covers pruning the feed messages; it needs no new item.

## Auto Run Result

Status: done
Blocking condition: none

**Implemented:** the feed-health cube (`FeedHealthCube`, generated from `FeedHealthCubeSource`) and the raw KPI `FeedHealthKpi` (attempts, errors, each failed type) of step `health-view`, read only through the KPI gate and not a tile; the 14-day prune `FeedRetention` (weather-source readings and completed feed messages with their replies; every feed event, the recorded sample and the humid periods stay), hooked by the granted few lines in `Flow/Feed.cls` `Run`; the once-per-build newest-reading lookup (`HumidityFigures.Hold`/`Release`, held around the humidity cube build in `Cubes.Build`, no index); the measurements of DW-378 in Design Notes "Measurements".

**Files changed:** `src/OcuDocket/Ops/FeedHealthCube.cls`, `src/OcuDocket/Ops/FeedHealthKpi.cls`, `src/OcuDocket/Text/Feeds.cls`, `src/OcuDocket/Product/FeedRetention.cls` (new); `src/OcuDocket/Product/Cubes.cls`, `src/OcuDocket/Product/HumidityFigures.cls`, `src/OcuDocket/Flow/Feed.cls` (granted, Q1 (a)); tests `src/OcuDocket/Test/BI/FeedHealthTest.cls` (new), `src/OcuDocket/Test/Product/HumidityFiguresTest.cls`; `python/tests/test_lots_source.py` (allow-list entry for the three reads of `FeedRetention`, owner condition U-56; footprint extension and veto item).

**Review:** 28 findings from four layers: patches applied 8 (2 of them medium findings patched together with deferred remainders: the reply-less and not-completed prune rows, the stale-hold test; the SessionId read and the SQLCODE check in `DeleteReplies`; six mutation lines; the test header), deferred 4 items (prune error path, batch cap and other-class filter, Hold and Build failure paths, the pre-existing `WeatherTest` order dependency), the rest rejected with the reasons in the Review Triage Log. Follow-up review: not recommended (every patch ran green and its mutation red on the stack).

**Verification:** slot A load and compile of the changed classes clean (`Flow/Feed.cls` is refused on slot A for its storage definition and compiled on the stack); `ci/clock.py`, `ci/catalogs.py`, `ci/static-checks.sh`, `ci/tests/signature.test.sh`, `ci/tests/python-unit.test.sh` (820) pass; on stack `e201` (torn down): `FeedHealthTest` 7 of 7 twice, `HumidityFiguresTest` 11 of 11, `RecomputeTest` 12, `CubesTest` 2, `StepOneDeclarationsTest` 9, `SubclassesTest` 5 pass; `WeatherTest` 29 of 30 (the one failure is pre-existing, see deferred).

**Residual risks:** the prune error ordering and the Hold failure paths are unpinned (deferred); veto items for the lead: the five KPI sentences, the 14-day prune, the three `%ExecDirectNoPriv` reads.
