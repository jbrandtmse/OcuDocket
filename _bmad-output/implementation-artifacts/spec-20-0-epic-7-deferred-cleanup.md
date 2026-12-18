---
title: 'Story 20.0: Epic 7 Deferred Cleanup'
type: 'bugfix'
created: '2026-12-06'
status: 'done'
baseline_revision: '87cd71e1591a13483481bf795313bd34b3d44f92'
baseline_commit: '87cd71e1591a13483481bf795313bd34b3d44f92'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md'
warnings: ['multiple-goals', 'oversized']
deferred:
  - summary: >-
      DW-254 residual: a kind step that raises (the Issues reads raise on an unreadable table) still skips every later kind and
      step 7, because OcuDocket.Flow.Reconcile.Run has no Try around each ReconcileKind.
    evidence: >-
      Product/Issues.cls StatusOf, Held, Spent, Settled, AnalysisReady, AnalysisStarted and WaitsOnWorkflow return a %Boolean or
      %String that Flow/Reconcile.cls uses inline (lines 148, 187, 223-225, 251, 275-276, 308-312); a returned error needs a
      %Status or an Output argument, so every one of those Flow callers changes. Answering a default instead would answer "none"
      for an unreadable table, which the class contract and IssuesTest forbid.
    location: 'src/OcuDocket/Flow/Reconcile.cls (Run, ReconcileKind)'
    severity: low
    footprint: out-of-footprint (src/OcuDocket/Flow/** is contended, no Epic 20 grant)
    recommendation: 're-own to a story that holds a Flow grant (Epic 10), the fix being a Try around each ReconcileKind that logs and goes on to the next kind and step 7'
---

<intent-contract>

## Intent

**Problem:** Epic 7 left fixes that can be undone with every check green or that miss their target: nothing keeps the shipped install's `OCUDOCKET_WEATHER_SOURCE` absent (DW-372); the cube build retries a lock by matching error text and no test holds a real lock under `Recompute.BuildCubes` (DW-373); the after-install restart of a running weather item stops it within the production's 10 s update and a 60 s poll, while one attempt can run about 225 s, and `install-sh.test.sh` budgets no restart (DW-373); plus small findings (DW-254, DW-374 to DW-377).

**Approach:** Add a tier 1 guard with in-test mutants for the weather variable; match the lock by its status code (`$$$NoCubeLock`, 20005) and prove the retry with a real lock held by another process; give the weather item's stop its own wait (240 s) in the production update and budget the restart path in the install ceiling; then the fix pack, each item with its own test.

## Boundaries & Constraints

**Always:**
- Edit no file under `src/OcuDocket/Flow/**`; tests call Flow methods only. Read `irislib/` only, never paste it.
- Every other caller of `Production.StopItem` / `RestartItem` keeps today's behavior (the production's own update timeout, the same polls).
- No clock read in any test (`ci/clock.py`): wait with `Hang` polls and global flags.
- Tier 2 tests and measurements run only on one throwaway `ci/stack.sh` stack this stage starts and takes down; never slot A or another lane's stack. Weather tests use `OcuDocket.Test.Flow.WeatherStandIn` on 127.0.0.1, never the live service.
- Run `ci/` scripts with `TMPDIR` set to the session scratchpad. Never `git commit`/`push`/`reset`/`rebase`; never `rm` on a target holding `$`, a backtick or a wildcard (Rule 22).
- Comments state the contract, never the history (Rule 14).

**Never:**
- Serialize after-install runs or re-enable an item whose update timed out (DW-341, Story 30.3).
- Change the weather feed's attempt (`weather_feed.py`, `Flow/Weather.cls`), its timeouts or its retries.
- Change the screen labels "Weather data from" / "Recorded" (only the catalog's header comment).
- Edit `release/steps`, `contract/**` or another worktree.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| LOCK_RETRY (DW-373) | Another process holds the build lock (`^DeepSee.Build(<index>)`) of RecomputeTest's own fixture cube for 4 polls of 1 s; only step 0 on, so it is the only own cube | `Recompute.BuildCubes(0)` returns OK, ends after the holder released, the fixture cube holds its 2 facts | No error expected |
| LOCK_EXHAUSTED (DW-373) | The holder keeps the lock past all `Tries` | `BuildCubes(0)` returns an error for which `$SYSTEM.Status.Equals(sc, 20005)` is 1; the codes measured are recorded under Design Notes | Error status, no raise |
| CODE_NOT_TEXT (DW-373) | `LockedBuild` answers a status with code `$$$NoCubeLock` twice; then a general error whose text holds "20005" | First: OK on the third call; second: fails at the first call (1 call) | Not a lock: no retry |
| WEATHER_SLOW_RESTART (DW-373) | Weather item running; stand-in serves forecast and stations, holds every observation request, so the attempt in flight lasts about 135 s | `AfterInstall.StartWeather` answers OK, reports `STEP weather restarted`, a new job runs | Over `WeatherStopWait`: the weather message, as today |
| OTHER_RESTART | Change, KPI reader, analysis, reconciler items running | Restarted as today (existing AfterInstallTest cases stay green) | Unchanged |
| WEATHER_ENV_GUARD (DW-372) | Copies with: iris `environment` naming the variable (map with `${OCUDOCKET_WEATHER_SOURCE:-}`, list entry, empty value); Dockerfile `ENV OCUDOCKET_WEATHER_SOURCE=` and with a placeholder; a `docker/after-start.sh` line exporting it | Each copy FAILs `package-files.test.sh` naming the variable and the file; the shipped files PASS | FAIL line |
| CEILING (DW-373) | `install.sh` default below 300 + 2 x ChangesWait x item starts + WeatherStopWait + CommandWait x commands + ListedWait + 120 | `install-sh.test.sh` FAILs naming the sum | FAIL line |
| ISSUES_WAITS (DW-254) | `WaitsOnWorkflow` on the probe whose issue table does not exist, and on the fetch probe of the issue table | Raises naming the table and the SQLCODE; a uid no row holds answers 0 | Raise, as its siblings |
| BRITISH (DW-375) | Catalog entry with optimised, customising, authorisation, finalised, recognised, prioritise, summarised or greyed | `ci/catalogs.py` finding names the word; the US forms (optimized, customized, authorized, finalized, grayed) are clean | Finding |
| PYTHON_MESSAGE (DW-376) | Presence read fails, value empty | `Record()` fails; the message names embedded Python and `OCUDOCKET_WEATHER_SOURCE`; nothing recorded | Error status |
| BELOW_ONE (DW-377) | A current reading of humidity 0.5; `Reading("live-now", ".5")` | Finds the row (hour, data time, source) | `"-.5"` matches the pattern too |

</intent-contract>

## Code Map

- `src/OcuDocket/BI/BuildCubes.cls:17-25` -- `Build`: the one lock-retry loop; line 21 matches `GetErrorText(sc) [ "20005"`. Change to `$SYSTEM.Status.Equals(sc, $$$NoCubeLock)` (macro in `irislib/%occErrors.inc`, 20005; `%SYSTEM.Status.Equals` matches any error in the status). Update its doc comments.
- `irislib/%DeepSee/Utils.cls` `%BuildCube` (about line 419) -- read only: takes `Lock +^DeepSee.Build(<cube index>):1` and answers `$$$ERROR($$$NoCubeLock, ...)` when it cannot; the index is `$$$DeepSeeIndex(name)` (`irislib/%DeepSee.inc:56`, the upper-case name unless the cube metadata names another).
- `src/OcuDocket/Flow/Recompute.cls:87-98` -- `BuildCubes(over)`: every loaded `CubeDeclaration` with that `OverCandidates`, in class order, each through `BI.BuildCubes.Build`. Read only.
- `src/OcuDocket/Test/Flow/RecomputeTest.cls` -- owns a step-0 own fixture cube (`OwnCube`, name `OcuZzRecomputeOwn`, 2 facts, `Fixtures`, `MakeCube`, `KillCubes`, `Facts`, `Guard`, line 438 `TestTheRecomputeBuildsOnlyTheOwnCubes`); `OnBeforeAllTests` sets steps "0 1". Home of the held-lock tests. `Subclasses.Loaded` reads the steps at call time, so a test sets `^OcuDocket.Config("steps") = "0"` around its call and puts "0 1" back.
- `src/OcuDocket/Test/Product/DataApiTest.cls:166` -- `Job ..Hold(...)`: the pattern for a jobbed holder process.
- `src/OcuDocket/Test/BI/LockedBuild.cls:28` and `src/OcuDocket/Test/BI/InventoryTest.cls:202-214` -- stand-in answers a general error with the text "ERROR #20005"; make it answer `$$$ERROR($$$NoCubeLock, cubeName, "LockedBuild")`, and add the text-not-code case.
- `python/tests/test_cube_build_source.py` -- tier 1 source pins of the recompute; add one for `BuildCubes.cls`.
- `python/ocudocket_io/weather_feed.py:40,113-123,172-186` and `src/OcuDocket/Flow/Weather.cls:19,22` -- read only. Worst case: forecast, station list, then `STATIONS_TRIED` 3 observations, each request 20 s + 5 s pause + 20 s = 45 s: 5 x 45 = 225 s. `requests`' timeout bounds the connect and each read, so a slowly sent body can run longer (inference).
- `src/OcuDocket/Ops/AfterInstall.cls:13,148-161,178-201` -- `ChangesWait` 60; `StartWeather`; private `StartItem` calls `Production.RestartItem(item, ..#ChangesWait)` for a running item. `ci/tests/install-sh.test.sh:661-662` counts `..StartItem(` calls (5).
- `src/OcuDocket/Product/Production.cls:116-149` -- `StopItem(name, wait=30)`: `Ens.Director.EnableConfigItem(name, 0, 1)`, which updates with `GetRunningProductionUpdateTimeout()` (the production's UpdateTimeout setting, default 10 s; `irislib/Ens/Director.cls` 1562-1645, 2016-2019; the product's production sets none), then polls `wait` s; `RestartItem(name, wait=30)`: stop, enable, poll `wait` s.
- `install.sh:11-18,39,59` -- ceiling 2520 = 300 + 60 x 5 + 600 x 2 + 600 + 120, and its header text. `ci/tests/install-sh.test.sh:40-43,655-697` -- the ceiling case and its header.
- `src/OcuDocket/Test/Ops/AfterInstallTest.cls:205-293` -- `Jobs`, `AssertNewJob`, the restart cases and `TestTheWeatherItemIsStartedOnceItsDeclarationIsLoadedAndReportsItsStep` (StepOne, `SetWeather`, Restore, PutWeatherBack).
- `src/OcuDocket/Test/Flow/WeatherStandIn.cls` (`Start`, `Address`, `SetMode`, `SetPathMode`, modes good/hold, `Count`, `Stop`) and `WeatherTest.Serve`, `StationsBody` -- the stand-in and its bodies.
- `ci/tests/package-files.test.sh:1-30,148-217,423-435` -- `compose_check`, `dockerfile_check`, `workflow_mutant` (the in-test mutant pattern); `docker-compose.yml` iris has `env_file` only; `Dockerfile:17` one ENV; `docker/` holds no mention today.
- `src/OcuDocket/Product/Issues.cls:1-7,185-191` and `src/OcuDocket/Test/Product/IssuesTest.cls:1-7,90-134` -- header lists, the unreadable-table loops (`Probe`, `FetchProbe`), the uid-none case.
- `src/OcuDocket/Text/Humidity.cls:1-8` -- header says the data-time label is the same in all three states; the check uses `humidity.tile.recorded-at` "Recorded" (`web/src/app/humidity/humidity-check.component.html:1,6`), the tile `humidity.tile.data-from`.
- `ci/catalogs.py:44-82` -- `BRITISH`; has recognise, summarise, prioritise; lacks optimise, customise, authorise, finalise; `grey` matches the whole word only. `ci/tests/catalogs.test.sh:88-174` -- `mutant`, `clean`, `add_entry`. `python/tests/test_readme_humidity.py:150-156` imports the list.
- `src/OcuDocket/Core/Config.cls:46-73` -- `IsSet` (Python `os.environ`), `WeatherSourceFromEnvironment`'s message; `src/OcuDocket/Test/Core/ConfigEnv.cls:13-16` (`isSetFails` throws), `ConfigTest.cls:174-184`.
- `src/OcuDocket/Product/HumidityFigures.cls:112` -- pattern `-?\d+(\.\d+)?`; `src/OcuDocket/Test/Product/HumidityFiguresTest.cls:191-209` `TestReadingFindsTheRowOfAMembersValue` and its `Put`.

## Tasks & Acceptance

**Execution:**
- [ ] `ci/tests/package-files.test.sh` -- DW-372: a case that fails when `docker compose config` of the iris service holds an `environment` key `OCUDOCKET_WEATHER_SOURCE` or the raw iris service block names it in any form, when any Dockerfile line (comments aside) names it, and when any line of a file under `docker/` names it; then in-test mutants (copies, never the repo files): compose map with `${OCUDOCKET_WEATHER_SOURCE:-}`, compose list entry with an empty value, `ENV OCUDOCKET_WEATHER_SOURCE=`, `ENV OCUDOCKET_WEATHER_SOURCE=<address>`, `export OCUDOCKET_WEATHER_SOURCE=` in `docker/after-start.sh`; each must FAIL with the variable named. Update the header's pin list.
- [ ] `src/OcuDocket/BI/BuildCubes.cls` -- DW-373: retry only when `$SYSTEM.Status.Equals(sc, $$$NoCubeLock)`; doc comments say so.
- [ ] `src/OcuDocket/Test/BI/LockedBuild.cls`, `src/OcuDocket/Test/BI/InventoryTest.cls` -- the stand-in's lock answer carries code `$$$NoCubeLock`; add to `TestABuildLockedByTheProductIsTriedAgain` a failure whose text holds "20005" with code 5001: one call, ends failed.
- [ ] `src/OcuDocket/Test/Flow/RecomputeTest.cls` -- DW-373: a holder class method run by `Job` that locks the fixture own cube's `^DeepSee.Build(<index>)`, sets a flag in a global when held, holds for N polls of `Hang 1` (N an argument), sets a released flag, unlocks; tests (a) LOCK_RETRY (N = 4) and (b) LOCK_EXHAUSTED (N = 20, past the 5 tries of about 1 s + 2 s each): each waits for the held flag, sets steps "0", calls `##class(OcuDocket.Flow.Recompute).BuildCubes(0)`, puts the steps back, waits for the holder to end, and cleans its globals; (b) logs `$SYSTEM.Status.GetErrorCodes(sc)`.
- [ ] `python/tests/test_cube_build_source.py` -- pin that `BI/BuildCubes.cls` compares with `$SYSTEM.Status.Equals(` and `$$$NoCubeLock` and holds no `GetErrorText`.
- [ ] `src/OcuDocket/Product/Production.cls` -- `StopItem(name, wait = 30, update As %Integer = "")` and `RestartItem(name, wait = 30, update As %Integer = "")`: with `update` empty, exactly today's calls; with a number, `EnableConfigItem(name, 0, 0)` then `Ens.Director.UpdateProduction(update)`, then the same poll. `RestartItem` passes `update` to `StopItem`. Doc comments say what `update` bounds.
- [ ] `src/OcuDocket/Ops/AfterInstall.cls` -- DW-373: `Parameter WeatherStopWait = 240;` (doc: the seconds the production update waits for the weather item's job to go down on a restart; at least one attempt's worst case, about 225 s); private `StartItem` takes an optional stop-update argument passed to `RestartItem`; `StartWeather` passes `..#WeatherStopWait`. The other four starts pass nothing. Update the `StartItem` doc comment (the restart's waits).
- [ ] `src/OcuDocket/Test/Ops/AfterInstallTest.cls` -- DW-373: `TestAWeatherItemOnASlowAttemptIsRestarted`: StepOne, stand-in started with `WeatherTest.Serve` bodies and each observation path in mode hold, `SetWeather(<stand-in address>, 10)`, `StartWeather`, wait (polls) until the first observation request is counted, set the weather address empty (the new job then makes no attempt), call `StartWeather(.report)`: OK, `STEP weather restarted`, a new job; teardown stops the stand-in first, then the item, Restore, PutWeatherBack. Red first on the baseline (record which wait fails: the 10 s update or the 60 s poll).
- [ ] `install.sh` -- default `OCUDOCKET_INSTALL_WAIT` 3060; header text gives the restart-path sum (300 + 2 x 60 x 5 + 240 + 600 x 2 + 600 + 120) and names WeatherStopWait.
- [ ] `ci/tests/install-sh.test.sh` -- DW-373: the ceiling case reads `WeatherStopWait` and requires the default to cover the restart path: 300 + 2 x ChangesWait x item starts + WeatherStopWait + CommandWait x commands + ListedWait + 120 (which also covers the fresh path); header updated.
- [ ] `src/OcuDocket/Product/Issues.cls`, `src/OcuDocket/Test/Product/IssuesTest.cls` -- DW-254: add `WaitsOnWorkflow` to both header lists, to the `Probe` loop of `TestAnUnreadableIssueTableRaisesItsErrorFromEveryReadOfIt`, to the `FetchProbe` reads of `TestAReadWhoseRowCannotBeFetchedRaisesItsError`, and to `TestAUidNoRowHoldsIsAnsweredEmptyWithNoError` (answers 0).
- [ ] `src/OcuDocket/Text/Humidity.cls` -- DW-374: header states the split: the tile labels the data time "Weather data from" (`humidity.tile.data-from`), task check 3 labels the same time "Recorded" (`humidity.tile.recorded-at`). Comment only.
- [ ] `ci/catalogs.py`, `ci/tests/catalogs.test.sh` -- DW-375: entries for optimise, customise, authorise, finalise (with `-s`, `-d`, `-ing`, `-ation(s)` forms, as `organise`), `grey` widened to `grey|greys|greyed|greying`; mutants for each of the seven words named by the AC and for "greyed", and the US forms added to the clean case. Run `python3 -I ci/catalogs.py check` and the README test so no shipped text is newly flagged.
- [ ] `src/OcuDocket/Core/Config.cls`, `src/OcuDocket/Test/Core/ConfigTest.cls` -- DW-376: the message reads "The environment cannot be asked whether OCUDOCKET_WEATHER_SOURCE is set: embedded Python could not be used (<cause>). It is not known whether the weather source is the default or empty.", `<cause>` the caught exception's text; `IsSet`'s doc names embedded Python. The test asserts the text holds "Python" and the variable.
- [ ] `src/OcuDocket/Product/HumidityFigures.cls`, `src/OcuDocket/Test/Product/HumidityFiguresTest.cls` -- DW-377: pattern `-?(\d+(\.\d+)?|\.\d+)`; in `TestReadingFindsTheRowOfAMembersValue` (or a new test) a current reading of 0.5 is found by `Reading("live-now", ".5")`.
- [ ] This spec -- record under Design Notes "Measurements": the lock error's codes, the baseline red of each new test, the slow restart's duration.

**Acceptance Criteria:**
- Given a copy of the install files with the weather variable in the iris `environment`, a Dockerfile `ENV` or a `docker/` line (empty or placeholder value included), when `bash ci/tests/package-files.test.sh` runs, then it FAILs naming the variable, and on the shipped files it PASSes (DW-372).
- Given the fixture own cube's build lock held by another process, when `Recompute.BuildCubes(0)` runs, then it retries and builds once the lock is released, and a lock held past every try ends in an error carrying code 20005; a failure whose text holds "20005" but whose code differs is not retried (DW-373).
- Given a running weather item in an attempt that outlasts 60 s, when the after-install restarts it, then it reports `STEP weather restarted` with no weather message, and `install-sh.test.sh` fails unless install.sh's default covers the restart path with `WeatherStopWait` (DW-373).
- Given an unreadable issue table, when `WaitsOnWorkflow` reads it, then it raises naming the table and SQLCODE, as its listed siblings (DW-254).
- Given the fix pack, when the story ends, then DW-374 to DW-377 hold as the matrix states, each with its test (the header comment needs none).

### Review Findings

Code review 2026-12-06 (cr-1; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 20 rows into 20 entries: 10 patch (3 medium, 7 low), 3 defer, 7 rejected.

- [x] [Review][Patch] (medium; fix-risk low: the check moves to a copy, as `compose_check` does) The shipped-files weather check runs `docker compose config` in the checkout, so a local `.env` holding `OCUDOCKET_WEATHER_SOURCE` (as `.env.example` documents) reaches the iris `environment` through `env_file` and fails the shipped case (Rule 19: state the test did not create) [ci/tests/package-files.test.sh:334]
- [x] [Review][Patch] (low; fix-risk low) `weather_guard` parses `docker compose config ... 2>&1`: a warning on stderr turns the shipped case into a parse failure [ci/tests/package-files.test.sh:282]
- [x] [Review][Patch] (low; fix-risk low) A weather mutant passes on the guard's own error lines ("could not be read as JSON ... not known to be absent", "config failed"), which name the variable and the file, so a broken mutant can pass for the wrong reason [ci/tests/package-files.test.sh:361]
- [x] [Review][Patch] (low; fix-risk low) The iris-block branch of `weather_guard` has no mutant only it catches: deleting it keeps every case green; a build argument naming the variable is absent from the resolved environment [ci/tests/package-files.test.sh:303]
- [x] [Review][Patch] (medium; fix-risk low: only inputs refused today change) DW-377 end to end: `Formatter.Scaled` refuses the canonical ".5", so with `Reading` now finding the row, `Api/Humidity.Payload` (ReadingOf -> HumidityKpi.Humidity -> Formatter.Humidity) throws for a reading below one where it served null and "never fails the call" [src/OcuDocket/Text/Formatter.cls:110]
- [x] [Review][Patch] (medium; fix-risk low) No recorded tier 2 run of the changed `WeatherTest` and of `ProductionTest` (the spec's "(once)" line for the other `StopItem`/`RestartItem` callers), and no totals for `InventoryTest`, `IssuesTest`, `ConfigTest`, `HumidityFiguresTest`, while the Auto Run Result says they are in the Measurements [spec ## Verification]
- [x] [Review][Patch] (low; fix-risk low) Nothing checks that `WeatherStopWait` covers one attempt's worst case ((2 + STATIONS_TRIED) x (2 x Timeout + Pause) = 225 s): a longer `Flow.Weather` timeout keeps every test green [ci/tests/install-sh.test.sh:663]
- [x] [Review][Patch] (low; fix-risk low) Comments left behind by the restart change: `StartWeather`'s doc says it waits as `StartChanges` does; install.sh's header says "2 x 60 s each (... once for each item ...)" [src/OcuDocket/Ops/AfterInstall.cls:152, install.sh:426]
- [x] [Review][Patch] (low; fix-risk low) The `-s` forms of optimise, customise, authorise and finalise are pinned by no mutant and no `BRITISH_FORMS` entry: `e[sd]?` narrowed to `ed?` stays green [python/tests/test_catalog_spelling.py:25]
- [x] [Review][Patch] (low; fix-risk low) "a point alone is not a number" cannot fail: with a pattern that took ".", `Reading` would look for humidity 0 +/- 0.005 and the test stores none (Rule 19) [src/OcuDocket/Test/Product/HumidityFiguresTest.cls:220]
- [x] [Review][Defer] (low) The tier 2 job grows by about 3 minutes locally (slow restart 139 to 167 s, held-lock tests 24 s) against the `tier2` cap of 20 minutes that has no stated basis [.github/workflows/ci.yml:54] -- deferred: DW-250 occurrence appended (wontfix-accepted, reopen_if any hosted job above 90% of its timeout)
- [x] [Review][Defer] (medium, partly unverified) After-install production updates can still time out on a busy weather job: a response sent slowly can outlast 240 s (`requests`' timeout bounds the connect and each read, not the total; inference, as the spec says), and `UpdateProduction` (Production.UpdateIfNeeded, 10 s) runs before `StartWeather` when the weather item's settings change [src/OcuDocket/Ops/AfterInstall.cls:85] -- deferred: DW-341 occurrence appended (routed to Story 30.3); settle the second part on an instance: change a WeatherItem setting while an attempt is held and run the after-install
- [x] [Review][Defer] (medium; fix-risk med) Pre-existing: `InventoryTest.TestUnreadyRemovesOnlyTheDefinitionsThatReadyCreated` fails when it runs before any step 1 class after a restore: `Declaration.Run(5, 6)` stops at `OcuHumidPeriodCube`, whose class `SC.Data.OcuHumidPeriod` no step 1 setup has made yet (measured on e20r: first after the reload 15 of 16, after `HumidityFiguresTest` and `WeatherTest` 16 of 16) [src/OcuDocket/Test/BI/InventoryTest.cls:221] -- deferred: DW-392, routed owner=burndown (the method is unchanged by this story; the fix belongs to the step 1 fixture)

Rejected:
- (low) The ceiling adds `WeatherStopWait` once, so a second start with a stop-update would pass unnoticed (blind, edge) -- no such call exists; counting stop-update calls adds parsing for a change nobody has made.
- (false as a code finding) DW-254's residual names no owner key (blind) -- the fix edits this spec; the lead's ledger adjudication dispositions DW-254 (the residual matches DW-217, "One kind's reconcile error stops every later kind").
- (low) The lock-retry test does not assert that the build ended after the holder released (auditor) -- the exhausted-lock test proves the lock is the one the build waits on, and `Tries` 5 -> 1 turned the retry test red.
- (low) "-.5" is not asserted (auditor, verification-gap) -- a negative humidity is not a reading any source gives; the "." case is patched above.
- (low) The DW-376 message can carry a doubled "ERROR #" prefix (auditor) -- only for a `%Exception.StatusException`, which the embedded Python import does not raise; the fix adds a branch for an unshown path.
- (low) `WaitsOnWorkflow`'s analysis-table read is not reached by a test (auditor, edge, verification-gap) -- it calls the private `Latest`, whose raise is pinned through `Settled`, `AnalysisReady` and `AnalysisStarted`; the AC names the issue table.
- (low) `CleanSince` with a mark of -1 deletes every row, and a failed 240 s restart leaves teardown mid-attempt (edge) -- `Mark` answers -1 only for an unreadable table, read after `StepOne` passed; both happen only on a throwaway stack after a failure the test already reports.

## Spec Change Log

## Review Triage Log

### 2026-12-06 -- Review pass
- verdicts: 25 findings (the same claim from several layers is one row) -- high 0, medium 1, low 22, false 2, maybe-false 0
- findings:
  - `[low]` `[patch]` StopItem's numeric-update path returns the update error with the item disabled, while the doc comment says it is enabled again (blind, edge, verification-gap) -- the spec forbids re-enabling an item whose update timed out (DW-341); the doc comment now says the update error leaves it disabled.
  - `[low]` `[reject]` WeatherStopWait is not derived from the retry timing (blind) -- a comment states the 225 s basis; a derived constant would couple the Ops class to the weather feed's timings, which this story must not touch.
  - `[low]` `[patch]` the slow-restart test asserts "started" with no check that the item is not running first (blind, edge, verification-gap) -- the test now empties the weather address and asserts the item does not run before, as its sibling does.
  - `[low]` `[reject]` the slow-restart test does not assert the attempt ends good, and its 135 s attempt is below 240 (blind) -- a `WeatherStopWait` of 60 or less leaves the 135 s attempt running at the update and fails the test (the mutation line records the no-update case); the end of the attempt is cleaned by CleanSince.
  - `[low]` `[patch]` BuildUnderLock puts an undefined steps node back as an empty one (blind, edge, verification-gap) -- it now keeps what `$Data` found and kills the node when it was undefined.
  - `[low]` `[reject]` British agent nouns, prefixed forms and `greyer` are not matched (blind, edge) -- the spec names the -s, -d, -ing, -ation(s) forms as `organise` has them; more forms add patterns for words no catalog uses.
  - `[low]` `[patch]` the finalise entries share a line with the analyse entries in `test_catalog_spelling.py` (blind, verification-gap) -- split onto their own line.
  - `[low]` `[reject]` the guard treats a comment differently in the Dockerfile than in the iris block and docker/ (blind, edge) -- Design Note 3 decides it: a Dockerfile comment sets nothing, anything else under those places is a mention nothing shipped needs.
  - `[low]` `[reject]` the guard needs `docker compose` and has no skip (blind, edge) -- the file's other checks already run `docker compose config`; a machine without it fails the whole file.
  - `[low]` `[reject]` the Python message hard-codes "embedded Python" (blind) -- the AC asks for exactly that wording; IsSet's only failure is the Python call.
  - `[low]` `[reject]` long run-on doc comments (blind) -- cosmetic.
  - `[low]` `[reject]` StopItem accepts non-numeric or negative update (edge) -- the only callers pass constants.
  - `[low]` `[reject]` a process that dies in BuildUnderLock leaves steps at "0" (edge) -- the call is inside Try/Catch; a killed test process is not a case the other tier 2 tests guard either.
  - `[low]` `[reject]` the guard passes if the iris service is renamed or docker/ is missing (edge) -- the file's compose and Dockerfile checks fail first on a renamed service or a missing tree.
  - `[low]` `[reject]` the compose mutants replace the first `restart: unless-stopped` (edge) -- a mutant that lands elsewhere fails loudly ("the guard still passes"), never silently.
  - `[low]` `[reject]` the held observation never reaching the stand-in leaves teardown mid-attempt (edge) -- the "in flight" assertion fails first; teardown stops the stand-in, the item and cleans by marks.
  - `[false]` `[reject]` Recompute.BuildCubes' doc still says ERROR #20005 (edge) -- it names the lock error by its number, which is the code the retry now matches; the file is a contended Flow class.
  - `[low]` `[reject]` the ceiling omits the 10 s updates of the four other restarts (edge, intent) -- Design Note 2 decides it, "not counted, as before"; 120 s of slack remains in the sum.
  - `[false]` `[reject]` the spec records no measurements (edge, claim) -- the Measurements block in Design Notes holds the lock codes, the baseline reds and the slow restart's durations.
  - `[medium]` `[patch]` the resolved-environment branch of weather_guard has no mutant only it catches, and a JSON parse failure reads as "absent" (verification-gap) -- the python step now exits 2 on a parse failure, which fails the guard, and a mutant reaches the variable through a YAML alias only; mutation recorded.
  - `[low]` `[patch]` the DW-372 mutation line had no `mutation:` form and the exhausted-lock clause had none (verification-gap) -- both lines written, the exhausted mutation applied and observed red on e200, then reverted.
  - `[low]` `[reject]` the held-lock tests depend on wall-clock margins (verification-gap) -- the spec fixes N = 4 and 20 against 5 tries; measured 4.1 s and 20.2 s.
  - `[low]` `[reject]` no test of a wrapped lock status, and `-.5` is not asserted (verification-gap) -- no row exists for -0.5 so an assertion cannot tell the patterns apart; a wrapped status is Equals' own contract.
  - `[low]` `[reject]` the Python source pin is satisfied by comments (verification-gap) -- the spec asks for it; the tier 2 tests are the real pin.
  - `[low]` `[reject]` the numeric-update path has no direct test (verification-gap) -- covered by the slow-restart test; a ProductionTest case belongs to Story 30.3, its stated consumer.
  - intent-alignment layer: descriptive only, no defect claimed; it notes the tier 2 behavior is by reading and the failure-over-WeatherStopWait row has no test, which the spec leaves to DW-341 / Story 30.3.

## Design Notes

**Governing ADs:** AD-5 (one build method in `OcuDocket.Product`, the lock retry in `BI.BuildCubes`; only the change item calls it in the product, a test may call the Flow method as RecomputeTest does); AD-7 (the reconcile and the Issues reads, DW-254); AD-17 (`install.sh` holds no install logic, only a ceiling; the after-install restart); AD-20 (the weather attempt retries and never raises; its worst case); AD-22 (tier 1 guard, tier 2 lock and restart tests); AD-23 (`ci/stack.sh` only, one stack); AD-3 (no clock read in tests).

**Decided in-stage:**
1. *Weather stop:* the restart's real bound for a busy job is the production update inside `EnableConfigItem` (the production's UpdateTimeout, 10 s by default), not only the 60 s poll (read from `Ens.Director`; the test measures which one fails today). So the weather item's restart passes an update timeout of `WeatherStopWait` = 240 s (225 s worst case + 15 s). An optional argument with an empty default keeps every other caller's behavior. A timeout past 240 s keeps today's failure (DW-341, Story 30.3).
2. *Ceiling:* the restart path is the longer one: 300 + 2 x 60 x 5 + 240 + 1200 + 600 + 120 = 3060 s, the new default. The 10 s production updates of the other items are not counted, as before.
3. *Guard scope:* any mention of the variable in the iris service, the Dockerfile (outside comments) or any line under `docker/`: nothing shipped needs to name it there, so no parser of "sets it" is needed. `ci/hermetic.py`'s allowance for other compose files is unchanged.
4. *Lock test home:* RecomputeTest's own fixture cube (extend, don't copy), with only step 0 on for the call so no product cube builds first and outlasts the hold. The lock name is `%DeepSee.Utils.%BuildCube`'s own (read from `irislib`), the one way to hold a real lock.
5. *Status code:* `$SYSTEM.Status.Equals(sc, $$$NoCubeLock)`, so a wrapped status still matches.
6. *Python message and pattern wording:* as in the tasks; the pattern keeps `-?` and adds the leading-point form.

**Declined DW-254 (the returned-error part):** every Issues read returns a `%Boolean` or `%String` that `Flow/Reconcile.cls` uses inline (lines 148, 187, 223-225, 251, 275-276, 308-312); returning an error changes those Flow callers, and answering a default would answer "none" for an unreadable table, which the class contract forbids. The residual is in frontmatter `deferred:` for the lead. The header and test parts are addressed.

**Ledger inbox:** DW-254 (partly addressed, rest declined above), DW-372, DW-373, DW-374, DW-375, DW-376, DW-377: each a task above.

**Integration ACs:** no new service or shared component. No consumers in this story; the first consumer of the code-matched retry is Story 20.1 (its feed-health cube built by every feed command). Consumes: Epic 7 (weather item, `Config`, catalogs), Epic 8 (`BI.BuildCubes`). Consumed-by: Story 20.1 (BuildCubes), Story 30.3 (the `update` argument of `StopItem`/`RestartItem` for DW-341).

**Extend, don't copy (Rule 2):** the holder follows `DataApiTest.Hold`; the weather restart test extends AfterInstallTest's restart cases and reuses `WeatherStandIn` and `WeatherTest.Serve`; the British entries follow `organise`; the guard mutants follow `workflow_mutant`.

**Veto window (for the lead):** the install failure message of DW-376 is new wording of an existing message (the AC asks that it name Python).

**Footprint extensions (none contended):** `src/OcuDocket/BI/BuildCubes.cls`, `src/OcuDocket/Product/Production.cls`, `src/OcuDocket/Product/Issues.cls`, `src/OcuDocket/Product/HumidityFigures.cls`, `src/OcuDocket/Ops/AfterInstall.cls`, `src/OcuDocket/Core/Config.cls`, `src/OcuDocket/Text/Humidity.cls`, `src/OcuDocket/Test/**` (the seven test classes above), `install.sh`, `ci/catalogs.py`, `ci/tests/package-files.test.sh`, `ci/tests/install-sh.test.sh`, `ci/tests/catalogs.test.sh`, `python/tests/test_cube_build_source.py`. No Flow class is touched.

**Rule 3:** not user-facing (install internals, lint, tests); exempt.

**Measurements** (throwaway stack e200, IRIS 2026.1):
- Lock error codes: a build that stays locked past the 5 tries ends with `$SYSTEM.Status.GetErrorCodes` = `20005` (one code); the text is "ERROR #20005: Unable to obtain the lock on cube 'OCUZZRECOMPUTEOWN' required by '%BuildOneCube'". The lock-retry test (holder 4 polls) takes 4.1 s; the exhausted test (holder 20 polls) 20.2 s.
- Baseline red, slow restart (`StartWeather` passing no update): `TestAWeatherItemOnASlowAttemptIsRestarted` fails with the weather message "the weather item OcuDocket Weather did not start", the same job before and after. Measured by calling `Production.StopItem(item, 60)` on the running item in the middle of the attempt: `ERROR <Ens>ErrJobNotStopped: Job '1562' failed to stop within 10 seconds` after 10.01 s. So the 10 s production update fails first, never the 60 s poll.
- Slow restart with `WeatherStopWait` 240: green; the whole test (start, wait for the first observation request, restart, clean-up) took 139 s and 167 s on two runs. The attempt in flight ends good (an observation of no station is a forecast alone) and writes its rows, so the test removes them with `WeatherTest.CleanSince` (the body of `WeatherTest.Clean`, now a class method).
- Baseline red of the other new tests: code-not-text case of `InventoryTest` red on the text match ("at the first try: the text is not a lock"); the two held-lock tests of `RecomputeTest` pass on the text match too (the product's lock text holds 20005), they pin the real lock and the retry; `Tries` 1 turns the retry test red (ERROR #20005 returned). The package-files guard, the ceiling, the British words, `WaitsOnWorkflow`, the Python message and the pattern are red on their mutations below.
- Pre-existing order dependency, not changed here: `InventoryTest.TestUnreadyRemovesOnlyTheDefinitionsThatReadyCreated` fails on a stack where no class has yet loaded step 1's head classes (it needs `RecomputeTest`, or any step 1 class, to run first, as the forward order does).

**Footprint notes:** beyond the listed files, `python/tests/test_catalog_spelling.py` (its label-per-word test needs the four new labels and the widened `grey`) and `src/OcuDocket/Test/Flow/WeatherTest.cls` (`Clean` split into `CleanSince`) changed; neither is contended. `OcuDocket.BI.BuildCubes`, `OcuDocket.Test.BI.LockedBuild` and `OcuDocket.Test.Flow.RecomputeTest` name `Include %occErrors` for `$$$NoCubeLock`, which no default include holds.

## Verification

All stack commands run with `TMPDIR=<session scratchpad>` exported; `S` = stack name `e200`.

**Commands:**
- (loop) `bash ci/tests/package-files.test.sh` -- expected: every line PASS, the new mutants included.
- (loop) `bash ci/tests/install-sh.test.sh` -- expected: PASS, the ceiling line shows 3060 s with WeatherStopWait.
- (loop) `python3 -I ci/catalogs.py check && bash ci/tests/catalogs.test.sh` -- expected: PASS.
- (loop) `cd python && python3.12 -I -B -m unittest discover -s tests -t . -p 'test_cube_build_source.py' && python3.12 -I -B -m unittest discover -s tests -t . -p 'test_readme_humidity.py' && python3.12 -I -B -m unittest discover -s tests -t . -p 'test_catalog_spelling.py'` (the top folder `-t .`, as `ci/tests/python-unit.test.sh` runs them; without it the import of `tests` fails) -- expected: OK.
- (loop) `python3 -I ci/clock.py check` -- expected: PASS (no clock read in the new tests).
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`, IRIS 2026.1, web 52860), then `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of each changed class -- expected: clean compile.
- (loop) `bash ci/stack.sh up --name e200 > "$TMPDIR/e200.log" 2>&1; echo rc=$?` (after edits: `bash ci/stack.sh reload --name e200`) -- expected: rc=0, attempt=1.
- (loop) One `bash ci/stack.sh session --name e200 SC` per class, each in its own tool call, running `##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test", "<class>", "/nodelete")`: `OcuDocket.Test.Flow.RecomputeTest`, `OcuDocket.Test.BI.InventoryTest`, `OcuDocket.Test.Ops.AfterInstallTest`, `OcuDocket.Test.Product.IssuesTest`, `OcuDocket.Test.Core.ConfigTest`, `OcuDocket.Test.Product.HumidityFiguresTest` -- expected: all pass, methods run equal the Test methods; then the same classes in reverse order -- expected: all pass.
- (once) Same session form for every other caller of `StopItem`/`RestartItem`: `OcuDocket.Test.Product.ProductionTest`, `OcuDocket.Test.Flow.WeatherTest` -- expected: all pass. Then `bash ci/stack.sh down --name e200` and `docker compose ls -a` shows no `ocd-epic-20-e200`.
- (once) `bash ci/static-checks.sh`, `bash ci/tests/python-unit.test.sh`, `bash ci/tests/hermetic.test.sh` -- expected: each passes.

**Mutations (Rule 19, one per AC, write `mutation: ... -> ...` here):** DW-372 the in-test mutants; DW-373 lock: `Tries` set to 1 -> LOCK_RETRY red; code vs text: line 21 back to the text match -> InventoryTest's text case red; restart: `StartWeather` passes no update -> the slow-restart test red; ceiling: install.sh default 3059 -> install-sh red; DW-254: `WaitsOnWorkflow` answering 0 when `StatusOf` raises -> IssuesTest red; DW-375: drop `optimis` -> catalogs mutant red; DW-376: message without "Python" -> ConfigTest red; DW-377: old pattern -> HumidityFiguresTest red.

**Mutation results (Rule 19):**
- mutation: `Tries` 5 -> 1 in BuildCubes -> `RecomputeTest.TestABuildLockedByAnotherProcessIsTriedAgainUntilItIsReleased` red.
- mutation: line 21 back to the text match -> `InventoryTest.TestABuildLockedByTheProductIsTriedAgain` red ("at the first try: the text is not a lock").
- mutation: `StartWeather` passes no update -> `AfterInstallTest.TestAWeatherItemOnASlowAttemptIsRestarted` red.
- mutation: install.sh default 3060 -> 3059 -> `install-sh.test.sh` FAIL naming 3060 s and WeatherStopWait.
- mutation: `WaitsOnWorkflow` answers 0 when `StatusOf` raises -> `IssuesTest` red (both loops).
- mutation: the `optimise` entry dropped -> `catalogs.test.sh` FAIL on the mutant "optimised".
- mutation: message without "Python" -> `ConfigTest.TestWhenThePresenceCannotBeReadRecordFailsAndNothingIsGuessed` red.
- mutation: old pattern `-?\d+(\.\d+)?` -> `HumidityFiguresTest.TestReadingFindsTheRowOfAValueBelowOneWrittenWithNoLeadingDigit` red.
- mutation: the `Quit sc` after the retry loop of `BuildCubes.Build` -> `Quit $$$OK` -> `RecomputeTest.TestABuildLockedPastEveryTryEndsInTheLockError` red (and `TestAFailedCubeBuildStillWritesTheCandidateAndAnswersTheBuildError`).
- mutation: the python step of `weather_guard` always exits 1 (the resolved environment never found) -> `package-files.test.sh` FAIL on the mutant "compose environment through an alias", which only the resolved environment shows.
- mutation: DW-372 each of the seven in-test mutants (copies of the install files, never the repo files) -> `package-files.test.sh` FAIL naming the variable and the file when the guard is weakened to not see it; a Dockerfile comment that names the variable passes.
- mutation (QA): `BuildCubes.cls` line 21 back to the `GetErrorText ... "20005"` text match -> `python/tests/test_cube_build_source.py` `test_the_lock_retry_matches_the_status_code_and_never_its_text` red (tier 1 source pin); reverted with `git checkout`, tree unchanged.
- mutation (QA): `grey` pattern back to `grey` in `ci/catalogs.py` -> `catalogs.test.sh` FAIL on the mutant "greyed" and `python/tests/test_catalog_spelling.py` red (3 failures); reverted.
- mutation (QA): the `customise`, `authorise` and `finalise` entries each dropped in turn from `ci/catalogs.py` -> `catalogs.test.sh` FAIL on its own mutant (one FAIL each); reverted.
- QA (no test files created): every AC already has a pinning test with a demonstrated mutation above; the tier 2 mutations are not repeated. `package-files.test.sh` (33 PASS, 0 FAIL) and `install-sh.test.sh` (0 FAIL, ceiling 3060 s) re-run green in QA.
- mutation (CR): `Formatter.Scaled` back to `-?\d+(\.\d+)?` -> `FormatterTest.TestHumidityIsWholePercent` red ("not a decimal string" at `Humidity(.5)`), on stack e20r; reverted.
- mutation (CR): `HumidityFigures.Reading` pattern `-?(\d+(\.\d*)?|\.\d*)` (takes a point alone) -> `HumidityFiguresTest.TestReadingFindsTheRowOfAValueBelowOneWrittenWithNoLeadingDigit` red on "a point alone is not a number, though a row of 0 is there", its only red; reverted.
- mutation (CR): the iris-block anchor of `weather_guard` `/^  iris:/` -> `/^ iris:/` -> `package-files.test.sh` FAIL "weather mutant compose build argument: the guard still passes", the only FAIL; reverted.
- mutation (CR): the python step of `weather_guard` always exits 2 (JSON not readable) -> the alias mutant FAILs ("wanted ... named") instead of passing on the guard's error line; reverted.
- mutation (CR): with a `.env` holding `OCUDOCKET_WEATHER_SOURCE=` in the checkout the shipped case PASSes; `weather_shipped` back to `weather_guard "$root"` -> FAIL "the iris service's environment holds OCUDOCKET_WEATHER_SOURCE"; reverted, `.env` removed.
- mutation (CR): `WeatherStopWait` 240 -> 224 -> `install-sh.test.sh` FAIL "weather stop wait: ... below one weather attempt's worst case of 225 s" (the ceiling still passes at 3044 s); reverted.
- mutation (CR): the `optimise` pattern `e[sd]?` -> `ed?` -> `test_catalog_spelling.py` red on `optimises`; reverted.
- Review runs (CR, throwaway stack e20r after `reload` with the patched tree, one class per session, in this order): `BI.InventoryTest` 15 of 16 (the pre-existing order dependency, DW-392), `Product.IssuesTest` 5 of 5, `Core.ConfigTest` 33 of 33, `Product.HumidityFiguresTest` 9 of 9, `Text.FormatterTest` 13 of 13, `Product.ProductionTest` 4 of 4, `Flow.WeatherTest` 30 of 30 (149 s), `BI.InventoryTest` again 16 of 16, `Api.HumidityTest` 14 of 14. Tier 1 after the patches: package-files 34 PASS, install-sh 52 PASS, catalogs 61 PASS and `catalogs.py check`, hermetic 44 PASS, python-unit (820 tests), static checks, `clock.py check`: all pass. Stack e20r torn down; `docker compose ls -a` shows none of ours.

**Shared surfaces:** install.sh's default ceiling (`install-sh.test.sh`); `Production.StopItem`/`RestartItem` signatures (IssueKpiFixture, ProductionTest, AfterInstallTest, Tier3 FailTest, RecomputeTest, WeatherTest; defaults unchanged); `LockedBuild`'s answer (InventoryTest only); `BRITISH` (catalogs.test.sh, test_readme_humidity.py, every catalog and README part it scans); package-files PASS lines; tier 2 method totals. Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary:** the Epic 7 cleanup items are in. DW-372: `package-files.test.sh` fails a copy of the install files that names `OCUDOCKET_WEATHER_SOURCE` in the iris service's resolved environment, the iris service block, a Dockerfile line (comments aside) or a file under `docker/`; seven in-test mutants, the shipped files pass. DW-373: `BI.BuildCubes.Build` retries on the status code `$$$NoCubeLock` (never the text), a real lock held from another process is tested at `Recompute.BuildCubes(0)` (retry and exhausted), the weather item's restart passes `WeatherStopWait` (240 s) as the production update's wait, and the install ceiling is 3060 s with a case that covers the restart path. DW-254: `WaitsOnWorkflow` is pinned with its siblings (the returned-error residual stays in `deferred:`). DW-374 to DW-377: header comment, four British words and `grey` forms, the Python message, and `.5`.

**Files changed:** `src/OcuDocket/BI/BuildCubes.cls`, `Product/Production.cls` (`update` argument), `Ops/AfterInstall.cls` (`WeatherStopWait`), `Core/Config.cls`, `Product/HumidityFigures.cls`, `Product/Issues.cls` (header), `Text/Humidity.cls` (header); tests `Test/BI/{LockedBuild,InventoryTest}.cls`, `Test/Flow/{RecomputeTest,WeatherTest}.cls`, `Test/Ops/AfterInstallTest.cls`, `Test/Core/ConfigTest.cls`, `Test/Product/{IssuesTest,HumidityFiguresTest}.cls`; `install.sh`, `ci/catalogs.py`, `ci/tests/{package-files,install-sh,catalogs}.test.sh`, `python/tests/{test_cube_build_source,test_catalog_spelling}.py`. No `src/OcuDocket/Flow/**` file is edited.

**Footprint extensions (none contended):** the paths above outside `src/OcuDocket/Api/Feeds*` and `web/src/**/feeds/**`: `src/OcuDocket/{BI,Core,Ops,Product,Text}/`, `src/OcuDocket/Test/**`, `install.sh`, `ci/`, `python/tests/`.

**Review:** 25 findings (high 0, medium 1, low 22, false 2). Patched 6 (the medium: the resolved-environment guard branch now fails on unreadable JSON and has an alias-only mutant; lows: StopItem doc, slow-restart precondition, steps restore, catalog test line, mutation lines). Deferred 0 new (the one `deferred:` item is the DW-254 residual from planning). The rest were rejected with the reasons in the Review Triage Log.

**Follow-up review recommended:** false (no high patched; one medium patched).

**Verification:** package-files (33 PASS incl. 7 weather mutants), install-sh (ceiling 3060 s), catalogs check and test, test_cube_build_source and test_readme_humidity, clock.py, static-checks, python-unit, hermetic: all pass after the last patch. Tier 2 on stack e200 after the patches: RecomputeTest 12 of 12, AfterInstallTest 15 of 15 (the earlier pass of the other classes, in both orders, is in the Measurements). The exhausted-lock mutation was red (2 tests) and reverted. Stack e200 torn down; `docker compose ls -a` shows none of ours.

**Residual risks:** the exhausted-lock test relies on a 20 s hold against about 13 s of tries; `InventoryTest.TestUnreadyRemovesOnlyTheDefinitionsThatReadyCreated` keeps its existing order dependency; a stop that outlasts `WeatherStopWait` leaves the item disabled, as DW-341 (Story 30.3) owns.
