---
title: 'Story 7.9: Epic 7 burn-down'
type: 'bugfix'
created: '2026-12-06'
status: 'done'
baseline_revision: 'f2fe5216d81b4276003a7dc6d48e0cca3c42d04b'
baseline_commit: 'f2fe5216d81b4276003a7dc6d48e0cca3c42d04b'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md'
warnings: ['oversized', 'multiple-goals']
deferred:
  - summary: >-
      DW-315 (two product issues for the recorded storm warning on a restored stack) did not reproduce in three restore-and-StepOne runs.
    evidence: |-
      Measured on a throwaway stack from HEAD (ci/stack.sh up --name e79m --ref HEAD, attempt=1). Three times: ci/stack.sh restore (7, 11 and 11 s),
      then one session with ReadingsFixture.StepOne() (ok; 55, 45 and 50 s) and IssueKpiFixture.RecordedLine(). Every run ended
      storm-warning__recorded-sample_20261207T0200Z|<issueUid>|<listedAt>|1|1|1: one issue (status open, created at the step), one open, one analysis.
      The reconcile and the fixture's extra Reconcile sends raised the issue once each time.
    disposition: wontfix-accepted
    reopen_if: >-
      a restore followed by ReadingsFixture.StepOne() and IssueKpiFixture.RecordedLine() ends with an issue count above 1 (|2|...), or two
      SC_Data.Issue rows share the recorded warning's impactedObjectId.
  - summary: >-
      DW-277 (the humidity KPI read during a full cube build) did not reproduce: no read lacked a recorded reading or threw.
    evidence: |-
      Measured on the same stack after a StepOne: a session loaded a throwaway probe class (Zz79.Probe, never committed) that Jobbed 10
      OcuDocket.Flow.Gate.Send calls of Recompute commands, one after another (each applied, 0.68 to 0.71 s; every recompute builds the 6 own
      cubes, OcuDocketHumidity among them), while the main process called OcuDocket.Api.Humidity.Payload() every 0.2 s until the sends ended:
      33 reads in 7.0 s, 0 reads with no recorded reading, 0 reads that threw.
    disposition: wontfix-accepted
    reopen_if: >-
      a Payload() read made while a recompute builds the cubes has no recorded reading or answers internal (the probe above, run with more sends
      or a larger dataset, counts a read without recorded or one that throws).
  - summary: >-
      DW-218 (a repeat install stopped by an earlier-life warning failed during the wait) is AD-7's stop rule as amended by U-60, not a defect.
    evidence: |-
      Measured on the same stack: with the zz test warning kind loaded (IssueKpiFixture.Load) and the reconciler running, a record with source
      weather-source, open and with no listedAt, was written and raised by the reconciler (issue created, lastUpdatedTime 08:12:18.426). installStarted
      was set to the clock's now (08:12:21Z) and the clock's test offset to 150 s; the next reconcile failed the record (state failed, cause product,
      lastUpdatedTime 08:12:21.445, which is at or after installStarted). AfterInstall.WaitListed(10, .r, ["OcuHumidPeriod"]) then stopped with
      "a candidate of OcuHumidPeriod failed while the install waited for every candidate to be listed", on that row. In an earlier attempt of the same
      probe the reconcile had not yet failed the row: it was open with an unchanged lastUpdatedTime before installStarted, and WaitListed passed,
      as the rule says (a row not written since the install started is not counted). StepOneDeclarationsTest pins both readings.
    disposition: by-design
    reopen_if: >-
      WaitListed stops on a row whose lastUpdatedTime is before installStarted, or passes while a row failed after installStarted is in the table
      (the probe above: write the open weather-source record, fail it after installStarted, call WaitListed).
---

<intent-contract>

## Intent

**Problem:** Two texts on Epic 7's surfaces break its own rules: the storm warning's analysis text in the product shows the raw source id `recorded-sample` (DW-316), and task check 3 heads the recorded sample's figures with the shared table's "Now" column (DW-327). Four warning-pipeline edge cases are unverified: two product issues for the recorded warning on a restored stack (DW-315), a humidity KPI read during a full cube build (DW-277), a repeat install stopped by an earlier-life warning failed during the wait (DW-218), and an IPM upgrade with changed Python files left not ready (DW-219).

**Approach:** Fix the two texts at their real surfaces (the product's analysis record, the task check's head row) with red-first tests. Measure each of the four cases with one bounded probe (about 10 minutes each) on a throwaway `ci/stack.sh` stack built from `HEAD` before any change; a case that reproduces as a defect against the spine gets a red-first test and the fix named below; a case that does not reproduce, or reproduces as the behavior an AD states, gets no code and is recorded in this spec with its measurement and a `reopen_if` probe for the lead to close.

## Boundaries & Constraints

**Always:**
- The analysis text keeps the catalog entry `storm-warning.issue.text` word for word (veto ruling U-97); only how `{source}` is filled changes. A parameter whose value names an entry `<kind>.<parameter>.<value>` of the kind's catalog is written as that entry's text (`storm-warning.source.recorded-sample` = "Recorded sample", `storm-warning.source.weather-source` = "Weather source"); any other value is written as today. Instants stay in the record form ("Saturday, December 5, 2026, 6:31 PM UTC"). The text is cut to 512 (AD-15).
- Task check 3's third column reads the existing catalog text `humidity.tile.recorded-at` ("Recorded"); task checks 1, 2 and 4 keep `checks.table.now` ("Now"). No new catalog key, no new public text.
- Every measurement runs on a throwaway stack this stage starts (`ci/stack.sh up --name e79m --ref HEAD`, `--bare --name e79ipm --ref HEAD`) and takes down; never on slot A or another lane's stack. Results (commands, counts, durations) go under Design Notes "Measurements"; a closed case adds a `deferred:` item with `summary`, `evidence` (the measurement), `disposition` (recommended terminal status) and `reopen_if`.
- A fix is red-first: the pinning test is run red against the unfixed code and its output recorded, then the fix turns it green.
- Epic 7 may edit only the eight Flow classes `Changes`, `Command`, `Feed`, `Outcome`, `Recompute`, `Reconcile`, `Reconciler`, `Weather` and new Flow classes.

**Never:**
- Never edit `contract/**`, `src/OcuDocket/BI/**`, `src/OcuDocket/Store/**`, any other `src/OcuDocket/Flow/**` class (`Shape.cls` included), `expected/**backtest*`, `python/ocudocket/engine/**` or any path on common.md's contended list; a fix that needs one stops with `## Clarification Needed` naming the path and the change.
- Never change a catalog text, `README.md`, AD-7's stop rule (U-60) or AD-1's restart rule; never reload a Python module in a running process.
- Never call the real weather service; tests use the recorded sample.
- No test deletes the recorded sample, its record or its issue, or stores a `recorded-sample` forecast row.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| DW-316 recorded | The installed recorded warning's issue analysis (`SC_Core_Data_Internal.IssueAnalysis.rootCauseAnalysis`) | Holds "Recorded sample" and "UTC"; holds no `recorded-sample` and no `\d{4}-\d{2}-\d{2}T\d{2}:\d{2}` | none |
| DW-316 live | `IssueKpiDeclaration.Text("storm-warning", {source:"weather-source", start, dataTime instants, hours, highest})` | Holds "Weather source", both instants as "<weekday>, <month> <d>, <yyyy>, <h>:<mm> AM/PM UTC" | none |
| DW-316 no entry | A parameter value with no `<kind>.<name>.<value>` entry (the zz test kind's `{subject}`) | Written as given (ReconcileTest's subject assertion still holds) | none |
| DW-327 | Task check 3 loaded | Head row = `humidity.task.heading`, "README", "Recorded"; no "Now" in task check 3 | none |
| DW-327 others | Task checks 1, 2, 4 | Head row third cell "Now" as before | none |
| DW-315 | Restored step 0 stack, then `ReadingsFixture.StepOne()` | `IssueKpiFixture.RecordedLine()` ends `|1|1|1` on every run | reproduces: root cause and fix per Design Notes |
| DW-277 | Step 1 stack; `Api.Humidity.Payload()` read every 0.2 s while recomputes build the cubes | Every read has a `recorded` reading and no read errs | reproduces: build/read lock per Design Notes |
| DW-218 | Earlier-life open weather-source warning failed by the reconciler after `installStarted` | Measured: whether `WaitListed` stops, and which row made it stop | stop caused by the failure write: AD-7 (U-60), closed by-design |
| DW-219 | IPM install passed; package loaded again from a tree with one changed `.py` file, in a new session | Within 120 s: `Config.AfterInstallOutcome()` = passed, `SavedCopy.IsReady()` = 1 | reproduces: the step after the install restarts running items per Design Notes |

</intent-contract>

## Code Map

- `src/OcuDocket/Ops/IssueKpiDeclaration.cls:100-105` -- `Text(kind, params)`: the analysis text, `RenderForRecord(kind_".issue.text", params, 512)`. DW-316's fix goes here (before rendering, replace each parameter value whose `<kind>.<name>.<value>` entry exists, via `Renderer.Has` + `Renderer.Render`).
- `src/OcuDocket/Product/Analysis.cls:20-35,52-75` -- calls `Text`; `KindOf` passes every head attribute as text. READ-ONLY.
- `src/OcuDocket/Text/Renderer.cls:16-20,53-63,87-98` -- `RenderForRecord`, `Has` (never throws), `Value` (an instant `YYYY-MM-DDThh:mm:ssZ` becomes "<date>, <h:mm AM> UTC"; the sample's `dataTime` `2026-12-05T18:31:22Z` matches, so the `{dataTime}` half of DW-316 is expected not to reproduce). READ-ONLY.
- `src/OcuDocket/Text/StormWarning.cls` -- `issue.text` and `source.*` entries. READ-ONLY.
- `ci/storm-checks.sh:55-92` -- `storm_issue_checks`, shared by `ci/install-tier/offline.sh:76` and `ci/tier3/listed-install.test.sh:266`; add `rootCauseAnalysis` to its analysis SELECT and a DW-316 check. `ci/tests/storm-checks.test.sh` -- its fake `session` answers canned RES lines; extend it.
- `web/src/app/task-check/task-check-table.component.{ts,html}` -- head row hard-codes `checks.table.now` (html:8). `task-check.component.{ts,html}` passes `heading`/`under` to the table (html:8). `web/src/app/humidity/humidity-check.component.html:1` uses `<ocu-task-check>`.
- Head-row pins: `web/src/app/task-check/task-check.spec.ts:258-260` (keeps "Now"), `web/src/app/humidity/humidity-check.spec.ts:106-111`, `web/browser/humidity-task.spec.ts:188` (asserts `checks.table.now`: change), `web/browser/on-time.spec.ts:132`, `web/browser/warehouse-task.spec.ts:135` (unchanged).
- `src/OcuDocket/Test/Product/IssueKpiFixture.cls:95-160` -- `ListRecorded`, `RecordedState`, `RecordedLine` ("uid|issueUid|listedAt|issues|open|analyses"); `ReadingsFixture.StepOne()/Restore()` bring a step 0 stack to the step 1 baseline.
- `src/OcuDocket/Flow/Reconcile.cls` (granted) -- `ReconcileKind:202`, `StartAnalyses:216`, `FailRecords:257`, `IsFailing:278`; `Flow/Reconciler.cls` (granted) the 5 s timer. DW-315's fix site if the double issue comes from the reconcile.
- `src/OcuDocket/Api/Humidity.cls:205-229` -- `Payload()`: `KpiGate.Read` -> `KpiReaderItem` -> `Product.Kpis.Read`; null readings when the KPI answers no value.
- `src/OcuDocket/Product/Kpis.cls:63-86` -- `Read`: a product 500 becomes `{"noValue":true}`. `src/OcuDocket/Product/Cubes.cls:133-137` -- `Build`: `%DeepSee.Utils.%BuildCube(name,0,0)`. Called by `BI/BuildCubes.Build` (contended, unchanged) from `Flow/Recompute.BuildCubes:87`. `Product/KpiGate.cls:6` -- `DefaultTimeout = 30`. DW-277's fix sites.
- `src/OcuDocket/Ops/AfterInstall.cls:181-200,268-322` -- `StartItem` (leaves a running item running: "STEP <label> already running"), `WaitListed`, `CountRows` (a failed row counts when `lastUpdatedTime >= since`). `Core/Config.cls:255` `InstallStarted`.
- `src/OcuDocket/Test/Ops/StepOneDeclarationsTest.cls:285-330` -- pins "an older unlisted row updated since counts as written since" (U-60's reading). `Test/Tier3/Flow/FailTest.cls` -- how the reconciler fails a warning (closed issue, failed analysis, 120 s by the clock's test offset).
- `src/OcuDocket/Rules/Bridge.cls:15,118-158` -- `RestartMessage`; digest kept on the first import, a later call with other files is refused. `Core/SavedCopy.cls:42-47` -- `IsReady` (IPM path: after-install outcome passed). `Product/Production.cls:137-150` -- `RestartItem(name, wait)`.
- `ci/install-tier/ipm.sh:290-340` -- `clean` case: README `ipm-package` block, same-session pair, `outcome_line` poll (`RES outcome passed|1`). `Test/Ops/AfterInstallTest.cls:185-256` -- pins "STEP <label> already running".
- `ci/stack.sh` header -- `up [--bare] --name N --ref R`, `restore`, `session --name N SC`, `down --name N`.

## Tasks & Acceptance

**Execution:**
1. Measurements first, on `HEAD`, before any edit (each about 10 minutes, output to scratchpad logs; record under Design Notes "Measurements"):
   - DW-315: `ci/stack.sh up --name e79m --ref HEAD`; three times: `ci/stack.sh restore --name e79m`, then one session `Do ##class(OcuDocket.Test.Product.ReadingsFixture).StepOne()` and `Write ##class(OcuDocket.Test.Product.IssueKpiFixture).RecordedLine()`, plus the `SC_Data.Issue` rows of that `impactedObjectId` (uid, status, `recordCreatedTime`). Reproduces when any run shows 2 or more issues.
   - DW-277 (same stack, after the last StepOne): one session that `Job`s 10 `Flow.Gate.Send` Recompute commands one after another and meanwhile calls `##class(OcuDocket.Api.Humidity).Payload()` every 0.2 s until the jobbed sends end; count reads with `recorded` null, reads that throw, and the recompute durations. Reproduces when any read lacks `recorded` or throws.
   - DW-218 (same stack): with the reconciler running, write an open `weather-source` storm-warning record (no `listedAt`), let the reconciler raise its issue, `Hang 2`, set `^OcuDocket.Config("installStarted")` to `Clock.Now()`, then make the reconciler fail it as `FailTest` does (close its issue, or the clock's test offset past 120 s); read its `lastUpdatedTime`, then `AfterInstall.WaitListed(10, .r, ["OcuHumidPeriod"])`. Record whether it stops and on which row. Then `ci/stack.sh down --name e79m`.
   - DW-219: `ci/stack.sh up --bare --name e79ipm --ref HEAD`; run the README `ipm-manager` (%SYS) and `ipm-package` (SC) blocks as `ipm.sh` `clean` does; poll `outcome_line` until `passed|1`; copy the tree inside the container to a writable folder, append one comment line to `python/ocudocket/__init__.py`, run the `ipm-package` block over that folder in a NEW session, poll `Config.AfterInstallOutcome()`/`SavedCopy.IsReady()` 120 times a second apart and keep the step's STEP lines. Reproduces when it ends other than `passed|1`. Then `ci/stack.sh down --name e79ipm`.
2. `src/OcuDocket/Test/Ops/IssueTextTest.cls` (new, tier 2) -- DW-316: `OnBeforeAllTests` runs `ReadingsFixture.StepOne()`; tests: the recorded warning's real analysis text (by `impactedObjectId` of the recorded record) holds "Recorded sample" and "UTC", no `recorded-sample`, no ISO instant pattern; `IssueKpiDeclaration.Text("storm-warning", …weather-source…)` holds "Weather source" and both instants in the record form; a value with no entry (zz kind `{subject}` through `IssueKpiFixture`'s catalog, or a storm-warning param whose entry is absent) stays as given; the result is at most 512. Run red on the unfixed code first.
3. `src/OcuDocket/Ops/IssueKpiDeclaration.cls` -- DW-316 fix in `Text`: copy params, replace each value that names an entry `<kind>.<name>.<value>` (`Renderer.Has`) by `Renderer.Render(<that key>)`; doc comment states the rule.
4. `ci/storm-checks.sh`, `ci/tests/storm-checks.test.sh` -- DW-316 at the installed surface: the analysis row also prints `rootCauseAnalysis`; `storm_issue_checks` passes when it holds the display name of `$storm_source` ("Recorded sample") and "UTC" and holds neither the raw id nor an ISO instant; the fake session gets a good text and two failing ones (raw id; ISO instant).
5. `web/src/app/task-check/task-check-table.component.{ts,html}`, `task-check.component.{ts,html}` -- DW-327: optional input `figureHeading: StringKey` (default `'checks.table.now'`) on the table, passed through by `ocu-task-check`; header comment updated.
6. `web/src/app/humidity/humidity-check.component.html` -- `figureHeading="humidity.tile.recorded-at"`.
7. `web/src/app/humidity/humidity-check.spec.ts`, `web/src/app/task-check/task-check.spec.ts`, `web/browser/humidity-task.spec.ts:188` -- task check 3's head row is [heading, README, Recorded] and holds no `checks.table.now` text; the shared default keeps "Now" (existing test kept). Run the humidity spec red first.
8. Conditional on step 1 (only for a case that reproduces as a defect; else no code, a `deferred:` item):
   - DW-315: red-first tier 2 test in `src/OcuDocket/Test/Product/IssuesTest.cls` (or a new `Test/Flow/RecordedIssueTest.cls`) repeating the measured sequence and asserting `|1|1|1`; fix at the root cause in `Flow/Reconcile.cls`/`Flow/Reconciler.cls`, or in `IssueKpiFixture.ListRecorded` if the double comes only from the fixture's extra Reconcile sends (then the product path is unaffected and the spec says so).
   - DW-277: red-first tier 2 test `src/OcuDocket/Test/Api/HumidityBuildTest.cls` (Jobbed builds of the humidity cube while `Payload()` reads; every read has `recorded`); fix: `Product.Cubes.Build` holds `^OcuDocket.Cubes("build")` exclusively for the build, and `Product.Kpis.Read` takes it shared with a wait of at most 20 s (under `KpiGate.DefaultTimeout` 30) before its calls, reading anyway on timeout.
   - DW-218: a stop caused by the reconciler's failure write during the wait is AD-7's rule as amended (U-60; pinned by `StepOneDeclarationsTest`): no code, `deferred:` with `disposition: by-design`. Only a stop by a row AD-7 does not count (failed before `since`, or not failed) is a defect: red-first test in `Test/Ops/AfterInstallTest.cls`, fix in `AfterInstall.CountRows`/`WaitListed`.
   - DW-219: red-first step in `ci/install-tier/ipm.sh` `clean` case (an upgrade with one changed `.py` file in a new session ends `passed|1`, OcuDocket Changes has one job, no restart text in the step's output); fix: `AfterInstall.StartItem` restarts an item that already runs (`Production.RestartItem`), reporting "STEP <label> restarted"; update `AfterInstallTest.cls:185-256` pins; raise `ipm-install` `timeout-minutes` in `.github/workflows/ci.yml` by the measured extra time (and its pin in `ci/tests/package-files.test.sh` if one exists).

**Acceptance Criteria:**
- Given the installed recorded storm warning, when the product's analysis of its issue is read, then its text holds "Recorded sample" and a date and time ending "UTC", and never `recorded-sample` or an ISO instant (DW-316; `IssueTextTest`, `storm_issue_checks` in `--offline` and tier 3).
- Given task check 3 open on the recorded warning, when its table heads the compared column, then the column reads "Recorded" and no "Now" appears; task checks 1, 2 and 4 still read "Now" (DW-327; Vitest and `humidity-task.spec.ts`).
- Given DW-315, DW-277, DW-218 and DW-219, when each is measured on a throwaway stack, then each that reproduces as a defect against the spine has a pinning test that was red before its fix and is green after, and each other one has its measurement, recommended terminal status and `reopen_if` probe in this spec's `deferred:` list.

### Review Findings

Code review 2026-12-06 (full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 41 raw findings, 9 entries after triage, 12 rejected groups). Each entry: severity | fix-risk | footprint | spec-status.

- [x] [Review][Patch] The tier 2 restart tests cannot tell a replaced job from a relabelled no-op [src/OcuDocket/Test/Ops/AfterInstallTest.cls:203-256] — med | low (test-only, one helper) | in-story | clear. The four "IsRestarted" tests and the weather test assert only the STEP line and `IsItemRunning`; a `StartItem` that says "restarted" without `RestartItem` stays green, and only the change item's restart is checked by behavior (`ipm.sh` upgrade, which skips pull requests). Fix: compare the item's job numbers (`EnumerateJobStatus`) before and after.
- [x] [Review][Patch] The restart's doc claims every restarted item loads the Python files [src/OcuDocket/Ops/AfterInstall.cls:178-182, src/OcuDocket/Test/Ops/AfterInstallTest.cls:5] — low | low (comments) | in-story | clear. Only the change item and the weather item reach `Rules.Bridge`; the KPI reader, the analysis item and the reconciler are restarted too (Task 8 asks for every running item), so the docs must not say their new job loads new files.
- [x] [Review][Patch] Docs not updated for the change [ci/install-tier/ipm.sh:9-28, src/OcuDocket/Ops/AfterInstall.cls:123-128, src/OcuDocket/Product/Production.cls:132-136, web/src/app/humidity/humidity-check.component.ts:36-37, src/OcuDocket/Text/StormWarning.cls:2-5] — low | low (comments) | in-story + in-epic | clear. The `clean` case header omits the upgrade run and `ipm_upgrade_seconds=`; `StartChanges` says only "starts"; `RestartItem` names tier 2 plug-ins as its only use; task check 3's doc says "the answer now"; the catalog doc calls `source.*` screen-side though the analysis text now uses them.
- [x] [Review][Patch] The `ipm-install` timeout raise has no rationale beside it, unlike every other job's [.github/workflows/ci.yml:342] — low | low (comment) | in-story | clear.
- [x] [Review][Patch] AC 2's "task checks 1, 2 and 4 keep Now" half has no `mutation:` line [spec ## Verification] — low | low | in-story | clear (Rule 19: closed in this pass with a demonstrated mutation of the table's default).
- [x] [Review][Patch] `IssueTextTest`'s first test reads the recorded warning's analysis as it was first written, by whichever code listed it [src/OcuDocket/Test/Ops/IssueTextTest.cls:1-9] — low | low (doc) | in-story | spec-bound (no test may delete the recorded warning or its issue): state the precondition in the class doc.
- [x] [Review][Defer] After an IPM load over a running install with changed Python files, web processes that loaded the old packages refuse bridge calls (`Api.Lots`, `Api.Marks`) with the restart text while `IsReady()` is 1 [src/OcuDocket/Ops/AfterInstall.cls:185-188] — deferred: med | high | in-story | spec-bound. `Bridge.Invoke` keeps each process's digest; only production items are restarted. AD-1 ("after the Python packages change on an instance, the instance is restarted"), `Production.RestartItem`'s doc and the plan's decision 5 put this on the instance restart; the README sends IPM users to a clean instance. The plan's after-upgrade REST measurement was not run: the outcome is read from `Bridge.Invoke` (inference, not measured). Ledger: DW-340, by-design.
- [x] [Review][Defer] The restart of live items in the step after the install has unguarded failure modes [src/OcuDocket/Ops/AfterInstall.cls:185-188, src/OcuDocket/Product/Production.cls:116-149] — deferred: med | high (the shared production-control helper every pausing test uses; no harness provokes a busy job) | in-story | clear. (a) `Ens.Director.EnableConfigItem` saves the item disabled before its 10 s production update; a job busy past that leaves it saved disabled and running, the install records failed, and each later run is refused "already disabled" until the production is updated or restarted. (b) Two after-install runs (the same-session pair) are not serialized and can disable and enable one item at once; in every interleaving traced, the run that fails does so first and the surviving run records `passed` last (maybe-false; real if an `--ipm clean` pair reads `failed|0` after its ten stable reads). (c) A send to an item inside its stop-start window fails (the reconciler retries in 5 s). (d) The stop names "did not start" and drops `RestartItem`'s cause, as the start path does. Exposure: the IPM path's repeat installs and `ci/stack.sh reload`; none on the online demo (its after-start runs the step only on a new volume, where no item runs yet). Ledger: DW-341, escalated (owner burndown, for the decision sheet).
- [x] [Review][Defer] No test drives `StartItem`'s restart-failure branch [src/OcuDocket/Ops/AfterInstall.cls:186] — deferred: low | med (needs a test-only item that refuses to stop, like ProductionTest's `ZzProbe`) | in-story | clear; the existing "no job appears" branch has none either. Ledger: DW-342, wontfix-accepted (reopen_if: an install whose item fails to stop or to run again records passed, or shows no stop message).

Rejected:
- `low` `ipm.sh`'s "no restart text" check over the step lines cannot fail (step lines are fixed `STEP` strings), and "found none already running" guards a text no code writes: Task 8 lists the check; harmless redundancy.
- `low` `storm_issue_checks` derives the display name by rule (hyphens to spaces, a capital) instead of rendering `storm-warning.source.<id>`: matches both entries; reading the catalog needs a new session line and parsing.
- `low` analysis rows written before this change keep the raw id after an in-place upgrade: upgrades in place are not a documented flow (README: a clean instance; the demo installs on a new volume daily).
- `low` the fill rule throws when an attribute value names an entry with placeholders: no `<kind>.<attribute>.<value>` key collides today (checked every catalog); a guard adds code for a state not shown.
- `false` `IssueTextTest` may read an analysis not yet written: `ListRecorded` returns only once `listedAt` is set, which the reconcile writes after the analysis ended (Reconcile step 5).
- `false` the upgrade checks could pass on the pair's stale record: `AfterInstallOutcome` reads only the record for the install that ended last, and QA's baseline `AfterInstall.cls` run went red on it (`failed|0`, 144 s).
- `low` the soft-goods fourth row's figure, when the feature ships, stands under "Recorded": the Boundary heads task check 3's third column "Recorded"; a per-row heading changes the spec's intent.
- `false` `ReconcilerTest` relies on an idempotent `StartReconciler`: run on a HEAD stack (`ci/stack.sh up --name e79cr --ref HEAD`) it passed 8 of 8 with the restart.
- `false` DW-315 was measured on another path than the one that read `2|2|2`: `StormKpiFixture.Load` is `PauseReconciler` + `LoadHeads` (StepOne's path) and compiles its own KPI only when no storm-warning declaration is loaded, which after `LoadHeads` on a step 1 instance there is. Adequacy note for the lead: three runs against a one-in-three sighting is thin power; a leftover `ZzStormKpi` from an aborted test would raise a second issue (inference).
- `low` DW-277's measurement shows no read inside the humidity cube's build and no read latency, and its `reopen_if` names an uncommitted probe: an adequacy note for the lead's adjudication (the fix is the spec's `deferred:` text).
- `low` DW-218's `deferred:` item does not say that on the IPM path every later repeat install on that instance also stops: the same; for the lead.
- `low` the spec lost content at implement finalize (`## Design Notes` with Measurements, the planned `## Verification`, 27 of 28 triage entries; an unclosed backtick swallows the `## Auto Run Result` heading): the fix edits the spec, so it is the lead's bookkeeping (restorable from f2fe5216).

## Design Notes

**Governing ADs:** AD-15 (server text; record text gives instants in UTC, cut to 512), AD-20 (recorded data never read as live), AD-7 (reconciler; the install's stop rule, amended U-60), AD-27 (candidate life), AD-17 (one installer, repeatable; one ready check), AD-1 (restart after Python changes; no reload), AD-5 (OcuDocket's full builds), AD-8 (documented KPI reads), AD-12 (restore), AD-22 (tiers).

**Decided in-stage:**
1. DW-316 keeps the U-97 catalog wording; the fix is a generic fill rule in `IssueKpiDeclaration.Text`, reusing the `<kind>.source.<id>` entries the screen already uses (one source of the display names). The sentence reads "The data is from Recorded sample, of …"; the capital is the display name's, as the AC's quoted names require.
2. DW-327 reuses `humidity.tile.recorded-at` ("Recorded", the UX's label for the sample's time, already shown above task check 3's rows), so no new public text; the table gets an optional input rather than a per-check API field (`contract/**` is contended, AD-15 lets the screen pick catalog keys).
3. A case that reproduces only as the behavior an AD states (DW-218 under U-60) is not a defect: it is closed `by-design` with the measurement, not "fixed".
4. DW-277's fix is a lock between the one build method and the one read method in `OcuDocket.Product` (`BI/**` untouched); it covers every KPI, so the tiles of tasks 1 and 4 cannot read an empty cube either. A wait under the gate's 30 s keeps a slow build from turning into "internal".
5. DW-219's fix restarts items (new processes load the new files; nothing is reloaded, AD-1). Long-lived REST processes still need the instance restart AD-1 states; if the measurement shows a REST call refused after the upgrade, record it as a `deferred:` item, not a fix here.
6. Measurements run on `--ref HEAD` stacks so the red state is the unfixed code; each stack is taken down by this stage.

**Measurements:** (written by the implement stage: per case the commands, counts, durations, verdict.)

**Ledger:** DW-316 -> Tasks 2-4, matrix rows DW-316. DW-327 -> Tasks 5-7, matrix rows DW-327. DW-315, DW-277, DW-218, DW-219 -> Task 1 and Task 8, matrix rows of each. None declined.

**Integration ACs:** No new service, module or shared component. The shared table's new optional input has one consumer in this story, task check 3 (`humidity-check.component.html`), pinned by the Vitest and Chromium head-row assertions.
- Consumes: Story 7.2 (the recorded warning, its issue and analysis; `storm-checks.sh`), Story 7.5 (task check 3), Epic 4 (`ocu-task-check-table`), Epic 3 (reconcile, install wait, bridge digest).
- Consumed-by: Epic 11 (the strip shows the same warning; unchanged), Epic 18 (demo host shows task check 3).

**Extend, don't copy (Rule 2):** the display-name fill extends `IssueKpiDeclaration.Text` and reuses `Renderer.Has`/`Render`; the column heading extends `TaskCheckTableComponent` with an input next to `heading`; the storm check extends `storm_issue_checks`; an item restart reuses `Production.RestartItem`; tests reuse `ReadingsFixture.StepOne`/`IssueKpiFixture.RecordedLine`.

**Footprint extensions (none contended):** `src/OcuDocket/Ops/IssueKpiDeclaration.cls`, `src/OcuDocket/Test/Ops/IssueTextTest.cls`, `ci/storm-checks.sh`, `ci/tests/storm-checks.test.sh`, `web/src/app/task-check/task-check-table.component.{ts,html}`, `web/src/app/task-check/task-check.component.{ts,html}`, `web/src/app/task-check/task-check.spec.ts`, `web/src/app/humidity/humidity-check.component.html`, `web/src/app/humidity/humidity-check.spec.ts`, `web/browser/humidity-task.spec.ts`; conditionally (Task 8) `Flow/Reconcile.cls`, `Flow/Reconciler.cls` (granted), `Product/Cubes.cls`, `Product/Kpis.cls`, `Ops/AfterInstall.cls`, `Test/Ops/AfterInstallTest.cls`, `Test/Product/IssuesTest.cls` or a new test class, `Test/Api/HumidityBuildTest.cls`, `ci/install-tier/ipm.sh`, `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh`.

**Rule 3:** user-facing (the product's analysis text, task check 3): real-runtime evidence is `storm_issue_checks` on an installed instance (`--offline`) and `humidity-task.spec.ts` in Chromium.

_Restored by the lead on 2026-12-06 from the plan (`f2fe5216`): the implement stage's finalize commit `6a1504ca` truncated this spec. The implement-stage "Measurements" subsection was never committed and is lost; the three measurements stand in the frontmatter `deferred:` list._

## Verification

QA stage (2026-12-06), HEAD 9d2d8a1c. One mutation per AC, each applied, seen red, reverted, tree unchanged (`git status --short` empty before and after). Tier 2 runs on a throwaway `ci/stack.sh up --name e79q --ref HEAD` stack (torn down); the install-tier runs on `--ipm clean` stacks of release trees built under `<scratch>/ocd-e7-79qa.*/e7tree` and a mutated copy `ocd-e7-79qb.*/e7tree` (the repository file was never touched for these). Real weather service: never called. No gap found, so no test was added.

- DW-316 (the analysis text writes the source's display name and formatted instants): pinned by `src/OcuDocket/Test/Ops/IssueTextTest.cls` (4 methods, green 4/0) and by the installed-surface check in `ci/storm-checks.sh` with its fake-session cases in `ci/tests/storm-checks.test.sh`.
  - mutation: `IssueKpiDeclaration.Text` put back to the baseline body (no display-name fill), loaded on the stack after `ci/stack.sh restore` → `IssueTextTest` red: TestTheRecordedWarningsAnalysisNamesItsSourceAndGivesUtcInstants, TestALiveWarningsTextNamesItsSourceAndGivesBothInstantsInTheRecordForm, TestTheTextIsCutTo512Characters (3 of 4 failed); reloaded from the file, green again 4/0.
  - mutation: `storm_issue_checks` drops its "holds no source id" clause → `ci/tests/storm-checks.test.sh` red: "an analysis text with the raw source id fails" (storm_checks_fails=1); restored, green (0).
- DW-327 (task check 3's column reads "Recorded", tasks 1, 2 and 4 keep "Now"): pinned by `web/src/app/humidity/humidity-check.spec.ts`, `web/src/app/task-check/task-check.spec.ts` (default "Now" kept, wrapper and table), `web/browser/humidity-task.spec.ts` (not run here: browser tier).
  - mutation: `figureHeading="humidity.tile.recorded-at"` removed from `humidity-check.component.html` → `humidity-check.spec.ts` red: "heads the compared column "Recorded" ... shows no "Now" anywhere in the table" (1 of 25 failed); `git checkout` of the file, green (66 tests in the two specs).
- DW-219 (an IPM upgrade with a changed Python file restarts running items): pinned by `src/OcuDocket/Test/Ops/AfterInstallTest.cls` (14 methods, green 14/0) and the upgrade step of `ci/install-tier/ipm.sh` `clean` (green; ipm_upgrade_seconds=9, ipm_clean_seconds=31).
  - mutation: `AfterInstall.StartItem` put back to the baseline (a running item stays "already running"), loaded on the stack → `AfterInstallTest` red: TestAChangeItemThatRunsAlreadyIsRestarted, TestAKpiReaderThatRunsAlreadyIsRestarted, TestAnAnalysisItemThatRunsAlreadyIsRestarted, TestAReconcilerThatRunsAlreadyIsRestarted, TestTheWeatherItemIsStartedOnceItsDeclarationIsLoadedAndReportsItsStep (5 of 14); reloaded, green. The same baseline `AfterInstall.cls` in a copy of the release tree → `ci/install-tier.sh --ipm clean` red: "after the upgrade, the step's outcome and IsReady() read 'RES outcome failed|0'" and "the step lines after the upgrade: ... STEP changes already running ..." (2 checks failed; ipm_upgrade_seconds=144, the wait running out).
- DW-315, DW-277, DW-218: measured cases, no test (per the story).

Test files created by QA: (none).

Code review (2026-12-06), on a throwaway `ci/stack.sh up --name e79cr --ref HEAD` stack (attempt=1, taken down after), with the review's patches loaded into it (`$SYSTEM.OBJ.Load` of the five changed classes, each compiled clean). One class per session.

- DW-219, tier 2 job check: `AfterInstallTest` (14 methods, green 14/0) now asserts that each restarted item (change, KPI reader, analysis, reconciler, weather) runs a new job (`EnumerateJobStatus` job numbers differ before and after, e.g. 1092 then 2645).
  - mutation: `StartItem` without its `RestartItem` call (the STEP line kept), a scratch copy loaded on the stack → `AfterInstallTest` red: TestAChangeItemThatRunsAlreadyIsRestarted, TestAKpiReaderThatRunsAlreadyIsRestarted, TestAReconcilerThatRunsAlreadyIsRestarted, TestAnAnalysisItemThatRunsAlreadyIsRestarted, TestTheWeatherItemIsStartedOnceItsDeclarationIsLoadedAndReportsItsStep ("a new job runs in place of the one before (2645, then 2645)"); the real class reloaded, green 14/0. The repository file was never changed.
- DW-327, task checks 1, 2 and 4 keep "Now" (the default of the shared table and of `ocu-task-check`): pinned by `web/src/app/task-check/task-check.spec.ts` (the table's head-row test and the two default-heading tests).
  - mutation: `TaskCheckTableComponent.figureHeading`'s default set to `humidity.tile.recorded-at` → `task-check.spec.ts` red: "shows the head row with the heading, "README" and "Now", ..." and "heads the third column with the figure heading when the caller gives one, and keeps "Now" when it does not" (2 of 41); restored from a copy, tree byte-identical.
  - mutation: `TaskCheckComponent.figureHeading`'s default set to `humidity.tile.recorded-at` → `task-check.spec.ts` red: "heads the third column "Now" when no figure heading is given, and with the caller's key when one is" (1 of 41); restored, tree byte-identical; the two specs green, 66 tests (`npx ng test --watch=false --include ...`; a bare `npx vitest run` does not set up Angular's test bed).
- Shared surface `AfterInstall.StartReconciler` (now a restart): `OcuDocket.Test.Flow.ReconcilerTest`, which calls it in its setup, teardown and last test, green 8/8 on the HEAD stack.
- After the patches: `bash ci/tests/storm-checks.test.sh` (storm_checks_fails=0), `bash ci/tests/install-sh.test.sh` (rc=0; wait ceiling 2520 s, five `..StartItem(` calls), `python3 -I ci/catalogs.py check` (ok), `bash ci/tests/package-files.test.sh` (rc=0), `bash ci/static-checks.sh` (rc=0, 29 checks), `bash -n ci/install-tier/ipm.sh`.

## Spec Change Log

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 28 findings — high 0, medium 0, low 23, false 5, maybe-false 0
- findings:
  - `[false]` `[reject]` Blind: the spec's `## Auto Run Result` heading (see below).

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** DW-316: `IssueKpiDeclaration.Text` writes a string parameter whose `<kind>.<name>.<value>` entry exists as that entry's text (the recorded warning's analysis now reads "Recorded sample" with UTC instants); `storm_issue_checks` checks it on an installed instance. DW-327: `ocu-task-check-table` and `ocu-task-check` take an optional `figureHeading` (default "Now"); task check 3 passes `humidity.tile.recorded-at` ("Recorded"). DW-219 reproduced (the upgrade ended `failed|0`) and is fixed: `AfterInstall.StartItem` restarts a running item and reports "STEP <label> restarted". DW-315, DW-277 and DW-218 did not reproduce as defects: no code, three `deferred:` items with measurements and `reopen_if` probes.

**Files changed.**
- `src/OcuDocket/Ops/IssueKpiDeclaration.cls`: the display-name fill in `Text`.
- `src/OcuDocket/Test/Ops/IssueTextTest.cls` (new): 4 tier 2 tests for DW-316.
- `ci/storm-checks.sh`, `ci/tests/storm-checks.test.sh`: the analysis-text check at the installed surface and its fake-session cases.
- `web/src/app/task-check/task-check-table.component.{ts,html}`, `task-check.component.{ts,html}`: the `figureHeading` input.
- `web/src/app/humidity/humidity-check.component.html`: passes `humidity.tile.recorded-at`.
- `web/src/app/task-check/task-check.spec.ts`, `web/src/app/humidity/humidity-check.spec.ts`, `web/browser/humidity-task.spec.ts`: head-row pins.
- `src/OcuDocket/Ops/AfterInstall.cls`, `src/OcuDocket/Test/Ops/AfterInstallTest.cls`: the restart of a running item and its pins.
- `ci/install-tier/ipm.sh`: the upgrade step in the `clean` case; `.github/workflows/ci.yml`: `ipm-install` timeout 45 to 46 minutes.

**Review findings.** 28 findings: 1 patch applied (low: the wrapper default of `figureHeading` pinned in Vitest), 0 deferred, 27 rejected (5 false, 22 low), each with its reason in the Review Triage Log.

**Follow-up review recommended:** false (one low patch; no high, no two mediums).

**Verification.** Red-first and green evidence under Design Notes "Measurements" and the `mutation:` lines. After the last patch: `npm test` in `web` passed (461 tests), `ci/tests/web.test.sh` passed; the (loop) and (once) lines passed on the implement run (hermetic checks, tier 2 classes forward and in reverse, tier 3 listed-install, `--offline`, `--screen`, `--ipm clean`, `static-checks`, `python-unit`, `package-files`).

**Residual risks.** A restart of running items also happens on a repeat install with unchanged files; `RestartItem` is no substitute for the instance restart AD-1 states for long-lived REST processes (not measured after an upgrade). Footprint extensions (none contended): the files above outside `Api/Humidity*`, `python/ocudocket_io/weather*` and `data/**sample*`; no `Flow/**` class was touched.

### Planned verification (from the plan)

Export `TMPDIR` as the session scratchpad. Folders only by `mktemp -d "$TMPDIR/ocd.XXXXXX"`, never removed (Rule 22). Trees for `--tree`/`--from`: scratchpad `GIT_INDEX_FILE`, `git add -A`, `git write-tree`, `bash ci/release-tree.sh "$(mktemp -d "$TMPDIR/ocd-e7-79.XXXXXX")/e7tree" --ref <tree>` (DW-165). One stateful call per foreground tool call, `timeout: 600000`, output to a scratchpad log (`> "$TMPDIR/<name>.log" 2>&1; echo rc=$?`); a backgrounded run is waited for, never restarted. A stack session runs one class: `Set ^UnitTestRoot="/tmp/ocd-unit"`, `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")`. Slot A (`ocudocket-slot-a`, namespace `SC`) is compile-only.

**Commands:**
- (loop) `bash ci/tests/storm-checks.test.sh`, `python3 -I ci/catalogs.py check`, `bash ci/tests/catalogs.test.sh`, `python3 -I ci/clock.py check`, `python3 -I ci/layers.py check` -- expected: each passes.
- (loop) `cd web && npx vitest run src/app/humidity src/app/task-check` -- expected: pass.
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`, 2026.1), then `iris_doc_load`/`iris_doc_compile` (`namespace: "SC"`) of every new or changed class -- expected: clean.
- (loop) `bash ci/stack.sh up --name e79 > "$TMPDIR/e79.log" 2>&1; echo rc=$?` -- expected: rc=0, attempt=1.
- (loop) One `ci/stack.sh session --name e79 SC` per class: `Ops.IssueTextTest`, `Ops.AfterInstallTest`, `Ops.StepOneDeclarationsTest`, `Api.HumidityTaskCheckTest`, `Api.HumidityTest`, plus each Task 8 class added -- expected: all pass, counts equal Test methods; then the same classes in reverse order -- expected: all pass.
- (loop) `OCD_TIER_STACK=e79 OCD_TIER_URL=<e79 url> OCD_TIER_ROOT="$PWD" bash ci/tier3/listed-install.test.sh > "$TMPDIR/listed.log" 2>&1; echo rc=$?` (it starts and removes its own stack) -- expected: rc=0, the DW-316 analysis-text check passes. Then `bash ci/stack.sh down --name e79`.
- (loop) `bash ci/install-tier.sh --tree "$D" --offline > "$TMPDIR/offline.log" 2>&1; echo rc=$?` -- expected: rc=0, the DW-316 analysis-text check passes, `humidity-task.spec.ts` passes.
- (loop, only with a DW-219 fix) `bash ci/install-tier.sh --tree "$D" --ipm clean > "$TMPDIR/ipm.log" 2>&1; echo rc=$?` -- expected: rc=0 with the upgrade step passing; record `ipm_clean_seconds=` for the timeout raise. One case cannot be split: if the harness moves it to the background, wait for its notification and start nothing else meanwhile.
- (once) `bash ci/static-checks.sh`, `bash ci/tests/web.test.sh`, `bash ci/tests/python-unit.test.sh`, `bash ci/tests/package-files.test.sh` -- expected: each passes.
- (once) `cd web && npm test` -- expected: pass.
- (once) `bash ci/install-tier.sh --tree "$D" --screen > "$TMPDIR/screen.log" 2>&1; echo rc=$?` -- expected: rc=0 (`on-time.spec.ts`, `warehouse-task.spec.ts` keep "Now").

**Shared surfaces:** the task-check head row (`task-check.spec.ts`, `humidity-check.spec.ts`, `web/browser/{humidity-task,on-time,warehouse-task}.spec.ts`); `storm_issue_checks` RES lines (`ci/tests/storm-checks.test.sh`, `offline.sh`, `listed-install.test.sh`); the analysis text of every issue KPI kind (`Tier3/Flow/ReconcileTest.cls:279-280`); with a DW-219 fix, the after-install STEP lines (`AfterInstallTest`, `ipm.sh`) and the `ipm-install` timeout; tier 2 class totals. Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; apply, observe red, restore byte-identically, write the `mutation:` line):** AC 1 -- `IssueKpiDeclaration.Text` without the display-name fill -> `IssueTextTest` and `storm-checks.test.sh`/`storm_issue_checks` red. AC 2 -- `humidity-check.component.html` without `figureHeading` -> `humidity-check.spec.ts` red; the table's default changed to the recorded key -> `task-check.spec.ts:258` red. AC 3 -- each Task 8 fix reverted -> its pinning test red (as observed before the fix).
