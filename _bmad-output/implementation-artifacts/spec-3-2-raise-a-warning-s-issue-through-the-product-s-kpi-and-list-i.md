---
title: "Story 3.2: Raise a warning's issue through the product's KPI and list it"
type: 'feature'
created: '2026-12-04'
status: 'done'
baseline_revision: '296e7b18987dda9c1839c08eab73b8a3a37b629b'
baseline_commit: '296e7b18987dda9c1839c08eab73b8a3a37b629b'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['multiple-goals', 'oversized']
deferred:
  - summary: >-
      A record confirmed before its issueUid is recorded gets an issue from the KPI but never gets issueUid or listedAt, because step 3 of the reconcile reads open records only.
    evidence: |-
      The contract says open for step 3 (spec-bound). The stated lifecycle confirms only listed records, so this needs a confirm before the first reconcile or a failed issueUid write. Story 3.3 or 3.6 may widen step 3 to open and confirmed.
    location: >-
      src/OcuDocket/Flow/Reconcile.cls (StartAnalyses)
    severity: low
  - summary: >-
      An analysis that ends in a status other than completed leaves its record unlisted and never analyzed again, and an issue closed by the product can be bound again to a reopened record by IssueOf.
    evidence: |-
      AnalysisEnded accepts only completed and IssueOf takes the newest issue whatever its status. The failure path with the 120 s count and closeissue belong to Story 3.3 (Out of scope in the contract).
    location: >-
      src/OcuDocket/Product/Issues.cls (IssueOf, AnalysisEnded)
    severity: low
  - summary: >-
      The installer's UpdateProduction call has no test that goes red when it is dropped, and the analysis item's refusals (not a head object, issue or record unreadable) have no test.
    evidence: |-
      A fresh install's item start already updates the production, so only a repeat install where the interval changed after the items ran would show the call. The refusals are hard to reach through the product's flow. Story 3.6's install case is the place for the first.
    location: >-
      src/OcuDocket/Ops/AfterInstall.cls (UpdateProduction); src/OcuDocket/Product/Analysis.cls
    severity: low
---

<intent-contract>

## Intent

**Problem:** Story 3.1 writes open candidate records and queues a `Reconcile` that does nothing. No KPI raises a product issue for a candidate, no production item analyzes that issue, and nothing sets `listedAt`. So no warning can become a product issue or be listed.

**Approach:** Add an abstract issue-KPI declaration, `OcuDocket.Ops.IssueKpiDeclaration`, that extends Epic 4's `KpiDeclaration`. A kind subclasses it and sets only its kind id and its head object. The pattern defines a raw issue-raising KPI `Ocu<Name>` over a cube of that head object's records. The cube is generated at install from a cube declaration that names the head object. Give the reconcile its 3.2 steps, in AD-7 order: build the candidate cubes, call `kpiissues`, call `runissueanalysis` for each new issue, and have the writer record `issueUid`. A later reconcile then has the writer set `listedAt` once the issue's analysis has ended. Add the analysis item `OcuDocket Analysis`, which ends a warning's analysis with no options and no task. Add the disabled `OcuDocket Reconciler` item. Set `Queue Issue Analysis` to poll every 1 s. Mark the reconcile so the installer sends it second.

## Boundaries & Constraints

**Always:**
- **What a kind sets.** A kind's declaration sets `Step`, `KindId` and `HeadObject` (the class of a custom object declaration) and nothing else. The pattern fixes the rest:
  - the KPI name: `Ocu`, then each hyphen-separated part of the kind id with a capital first letter (`zz-test-warning` gives `OcuZzTestWarning`);
  - the cube: the one loaded cube declaration whose `HeadObject` is the kind's head object;
  - the measure: the head cube's count measure, `Records`;
  - the conditions: `[Kind].[H1].[Kind].&[<kind id>]` and `[Counted].[H1].[Counted].&[yes]` (counted means open or confirmed);
  - the catalog keys: `<kind id>.issue`, holding `.name`, `.counted` and `.text`;
  - the issue fields: `issueKpi` true, `defaultIssueSeverity` 3, `analysisService` set to the name of the analysis item, `baseObject` set to the object name, and `status` `Active`.
- The definition's `label` and `description` are rendered in the record form and cut to 128 characters. The description is the title of every issue of the KPI. The KPI is created through `Product.Kpis.Define` (Epic 4's one writer), never through a copy of it.
- The issue KPI declaration leaves its `KpiName` parameter empty. So the KPIs area serves no tile and no task-check row for it.
- **The head cube.** It is generated at the cube rank (5), before the KPI rank (6). The generator lives in `Product`, and its class goes in `OcuDocket.BI`, with no source file under `src/OcuDocket/BI/`. A repeat run whose source is unchanged does not compile it again. The service account gets SELECT on its listing table through `Product.Cubes.GrantListing`. Its declaration has `OverCandidates` 1, so only the reconcile builds it.
- **The reconcile** (`InstallOrder` 2, no press, no log entry). In this order:
  1. It builds every loaded cube declaration with `OverCandidates` 1, through the same builder the recompute uses.
  2. For each loaded issue KPI declaration, it calls `kpiissues`.
  3. For each `open` record of that kind that has no `issueUid`, it finds the record's issue by SQL (the KPI, the object name and the record's uid). It calls `runissueanalysis` only when that issue has no analysis yet. Then it has the writer record `issueUid`.
  4. For each `open` or `confirmed` record of that kind that has an `issueUid` and no `listedAt`, when `Product.Issues.AnalysisEnded` answers 1, it has the writer set `listedAt` to `Clock.Now()`.
- **When the reconcile counts as changed.** `changed` is 1 only when a `listedAt` was written. Recording `issueUid` does not move the state version. The first error stops the run and fails the command. Writes made before the error stay.
- **The analysis item** (`OcuDocket.Product.Analysis`):
  - It opens the analysis record by `issueAnalysisId`.
  - It reads the issue and the impacted record by SQL. It refuses an impacted type that is not a loaded head object.
  - It writes `rootCauseAnalysis` as `<kind>.issue.text`, rendered in the record form with the record's attributes and cut to 512 characters (an instant reads as a date and time in UTC, and says so). It copies the issue's own severity onto the analysis.
  - It saves the analysis and returns. It adds no option, calls no workflow, never calls `IssueContext`, `getImpactedObject`, `uidIndexOpen` or `syncLatestAnalysisToIssue`, and calls no product task or service.
- **Production items and settings** are changed only through the production's configuration (`Product.Production`), at step 0 (any install):
  - `Queue Issue Analysis`: setting `Adapter`/`CallInterval` = `1`.
  - `OcuDocket Analysis`: added disabled. The installer starts it after the transaction ends.
  - `OcuDocket Reconciler`: added disabled, with a class whose input does nothing. Story 3.6 gives it its timer.
- **Who calls what.** Only `Product.Issues` names the `kpiissues`, `runissueanalysis` and `closeissue` paths. Only `Flow/Reconcile.cls` calls `Issues.Raise`, `Issues.Analyze` and `Recompute.BuildCubes(1)`. Only `CandidateWriter` writes `issueUid` and `listedAt`.
- **Deleting issues.** Any test that removes issues first removes the issue KPI definition, then the analyses, then the issues, and only then the records (platform lead, 2026-12-04).
- Destructive checks run only on throwaway stacks from `ci/stack.sh`.

**Never:**
- No issue created through the data API. No edit of the product's production class or core package. No call of a product task class or service.
- No source file under `src/OcuDocket/BI/` or any other contended path. No edit of `contract/` or `ci/seams.txt`.
- Out of scope: `closeissue`, the 120 s failure and withdrawal (Story 3.3), and the reconciler's timer and the tier 3 install case (Story 3.6).
- No test plug-in committed under `python/`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Raise | test kind `zz-test-warning` declared; record `zz-test-warning__zz-test_20261211T0900Z` open, no `issueUid` | One reconcile: exactly one `SC_Data.Issue` with `triggerObjectId` `OcuZzTestWarning`, `impactedObjectType` `OcuHumidPeriod`, `impactedObjectId` = the record's uid, and `description` = the catalog title cut to 128 (it ends in U+2026). Exactly one analysis, with `processName` `OcuDocket Analysis`. The record's `issueUid` is the issue's uid and its `listedAt` is empty. The outcome is applied with `changed` 0, and the state version does not move. | none |
| Analysis runs | the product dispatches that analysis | The bound record has `rootCauseAnalysis` = the rendered text cut to 512, which holds `UTC`. It has no `ActionScenario` row and an empty `workflowId`. After the product's minute task its status is `completed`, and the issue is still `open`. | none |
| Listed | the next reconcile after `completed` | `listedAt` is set to an instant `YYYY-MM-DDTHH:MM:SSZ`, and the state version goes up by 1. | none |
| Again | a third reconcile | Nothing is written: no new issue, no new analysis, the same `listedAt`, and the version does not move. | none |
| Not ended yet | the analysis is still `created` or `running custom bp` | `listedAt` stays empty and the version does not move. | none |
| Analyzed already | the record's `issueUid` is cleared, while its issue has an analysis | No second `runissueanalysis` is made (the issue keeps one analysis), and `issueUid` is recorded again. | none |
| Other kind | an open `OcuHumidPeriod` record of kind `zz-test-other`, which has no issue KPI, and a `withdrawn` record of kind `zz-test-warning` | No issue is raised for either, and neither record is written. | none |
| Product error | the listing grant is revoked, so `kpiissues` answers 500 | The outcome is failed and the error goes to the event log. `issueUid` stays empty and the version does not move. | as left |
| Nothing declared | default install, step 0 | No cube is built and no issue call is made. The outcome is applied. | none |
| Consumer: install | the step after the install | The installer sends `OcuDocket.Flow.Recompute` and then `OcuDocket.Flow.Reconcile`, and both end applied. The STEP line `analysis started` appears. | as today |

</intent-contract>

## Code Map

- `src/OcuDocket/Ops/KpiDeclaration.cls` (Epic 4, merged, not contended):
  - `Apply` (L80-87), `Check` (L90-101) and `Definition` (L111-125) read `..#KpiName`, `..#CubeName` and `..#Conditions`.
  - `Say` and `Reads`/`Answer`/`CheckRows`/`Figure`/`Members` read `..#KpiName` and `..#CatalogKeys`.
  - `Definition(name, conditions, descriptionKey)` builds `{name, label, description, type, deepseeKpiSpec}`.
- `src/OcuDocket/Product/Kpis.cls` L28-39 `Define`: creates the KPI or replaces it (PUT/POST). It passes extra fields through unchanged.
- `src/OcuDocket/Api/Kpi.cls` L83-109 `Declarations`: keeps only classes whose `$Parameter(class,"KpiName")` is not empty. This is the tile exclusion. Not edited.
- `src/OcuDocket/Ops/CubeDeclaration.cls`: `CubeClass`, `OverCandidates`, and an `Apply` that calls `GrantListing`. `src/OcuDocket/Product/Cubes.cls`: `GrantListing` and `Build`.
- `src/OcuDocket/Flow/Recompute.cls` L84-99 `BuildOwnCubes`: the build loop with the ERROR #20005 retry. It becomes `BuildCubes(over)`.
- `src/OcuDocket/Flow/CandidateWriter.cls`: the one writer (AD-27). `Apply` (L170) writes through `DataApi.Update(path, uid, values)`.
- `src/OcuDocket/Flow/Reconcile.cls`: the stub from Story 3.1 (`InstallOrder` 0, `Run` returns `changed` 0). `Flow/Gate.cls` `Send`/`Queue`. `Flow/Changes.cls` `Admits`: an install-time command is admitted before ready.
- `src/OcuDocket/Ops/ProductionItemDeclaration.cls` (`Apply` calls `EnsureItem`; `Settings()` reads the XData). `src/OcuDocket/Product/Production.cls` L12-29 `EnsureItem` (its settings loop is shared), `HasItem`, `StartItem` (`EnableConfigItem(..,1,1)` runs `UpdateProduction`), `IsItemRunning`.
- `src/OcuDocket/Ops/AfterInstall.cls`:
  - L48-72 `Run`;
  - L105-137 `StartChanges`, `StartKpiReader` and the private `StartItem` (the siblings of `StartAnalysis`);
  - L141-163 `InstallCommands`;
  - L188-197 `HeadObjects`.
- `src/OcuDocket/Ops/ChangesItem.cls`, `KpiReaderItem.cls`: the disabled-item declarations to copy. `Ops/OcuHumidPeriodObject.cls`: the head object of warnings (Step 1).
- `src/OcuDocket/Text/Renderer.cls` L16-20 `RenderForRecord(key, params, size)`: the record form (an instant reads `... UTC`), cut to 64, 128 or 512.
- `src/OcuDocket/Core/Clock.cls` `Now()`: the reconciler may read it (AD-3).
- Product, read-only (irislib):
  - `SC.Core.Analytics.KPI.KpiDefinition` has `baseObject` (64), `status`, `issueKpi`, `defaultIssueSeverity` and `analysisService` (64).
  - `scbiAPI.spec`: `POST /kpiissues {kpi}`, `POST /runissueanalysis/{issue uid}` (body optional), `POST /closeissue/{uid}`.
  - `SC.Core.BP.Message.IssueAnalysisRequest` has `issueId` (the uid), `issueAnalysisId` and `targetProcess`.
  - Tables `SC_Data.Issue` and `SC_Core_Data_Internal.IssueAnalysis` (`issueId` = the issue's row ID, `runSequence`, `status`, `rootCauseAnalysis` (512), `severity`, `workflowId`). `SC_Core_Data_Internal.ActionScenario`.
- Spike evidence, outside the repo and read-only:
  - `~/git/contests/contest-50/sco-test/spike-architecture-2026-11-29/spike-a/`: `rest/kpi-warnings.json` (the working definition shape, with `baseObject` and `status`); `src/ArchSpike.BP.Warn.cls` (the no-task process); `logs/50-T5-warning.log` (the reply shapes of `kpiissues` and `runissueanalysis`); `logs/76-T7-minimal-grants.log` (a listing grant is enough); `logs/90-followup-poll-interval-2026-11-29.md` (`Adapter`/`CallInterval`).
- `src/OcuDocket/Test/Product/KpiFixture.cls`, `Test/Core/ClassFixture.cls`: the run-time class pattern. `Test/Flow/RecomputeTest.cls`:
  - L367-373 asserts the reconcile's `InstallOrder` 0;
  - L381 and L402 assert "candidate cube not built", which races with the now-working queued reconcile.
- `src/OcuDocket/Test/Product/CubesTest.cls` L69-75 (`$SYSTEM.SQL.Security.CheckPrivilege`). `Test/Product/ProductionTest.cls` ("the production class is not changed"). `Test/Api/Capture.cls` (calls an area in-process). `Test/Ops/AfterInstallTest.cls` L184-200 (the "already running" tests).
- `install.sh` L11-13, L27 and L47 (the default 1740). `ci/tests/install-sh.test.sh` L337-362 works out the need: 300, plus 60 times the count of `..StartItem(` calls, plus 600 times the install-time commands outside `Test/`, plus 600 and 120.
- `ci/install-tier/default.sh` L34 and L73, and `ci/install-tier/changes.sh` L242-249: the exact STEP-line strings. In the changes tier, `ZzWrite` has order 1 and `ZzList` order 2, so the reconcile sorts between them.
- `ci/tests/kpi-one-reader.test.sh`: the sibling of the new source-pin test. `ci/layers.py` rule (c): product use and writes are allowed only in `Product/` and `Test/Product/`.

## Tasks & Acceptance

**Execution:**
1. `src/OcuDocket/Ops/KpiDeclaration.cls`:
   - Add `KpiNameOf()`, `CubeNameOf()`, `ConditionsOf()` and `CatalogKeysOf()`. Each returns its parameter, and a subclass may override it.
   - Every read of those four parameters in the class goes through them.
   - Nothing else changes. This is the extension point of the issue pattern.
2. `src/OcuDocket/Product/Cubes.cls`:
   - Add `Parameter HeadCount = "Records"`, and an `XData HeadCubeSource` holding the cube class with `@CLASS@`, `@CUBE@` and `@OBJECT@` placeholders. The cube's `sourceClass` is `SC.Data.@OBJECT@`, its count measure is `Records`, and its dimensions are `Kind` (`kind`), `State` (`state`) and `Counted` (a source expression: `yes` for an open or confirmed state, else `no`), each hierarchy `H1`. It has a listing with `uid,kind,subject,state,issueUid,listedAt`.
   - Add `MakeHeadCube(cubeClass, objectName) As %Status`. The logical name is the class name's last piece. It leaves an existing class whose text is equal alone. Otherwise it writes the text (`%Compiler.UDL.TextServices`) and compiles it (`ck-d`).
3. `src/OcuDocket/Ops/CubeDeclaration.cls`:
   - Add `Parameter HeadObject` (a custom object declaration class). When it is set, `Apply` first calls `Cubes.MakeHeadCube(..#CubeClass, $Parameter(..#HeadObject,"ObjectName"))` and then grants the listing as now.
   - Doc: a head cube declaration sets `OverCandidates` 1.
4. `src/OcuDocket/Ops/OcuHumidPeriodCube.cls` (new): `Step` `"1"`, `CubeClass` `"OcuDocket.BI.OcuHumidPeriodHeads"`, `OverCandidates` 1, `HeadObject` `"OcuDocket.Ops.OcuHumidPeriodObject"`.
5. `src/OcuDocket/Ops/IssueKpiDeclaration.cls` (new, abstract, extends `KpiDeclaration`):
   - Parameters: `KindId`, `HeadObject`, `Measure = "Records"`, `IssueSeverity = 3`.
   - Overrides of the four `...Of()` methods, as the Boundaries set them. `CubeNameOf()` answers `%GetCubeName` of the one loaded cube declaration with this `HeadObject`, and empty when there is none or two.
   - A `Check` override that refuses an empty cube name, with a message that names the class and the head object, then calls `##super()`.
   - A `Definition` override: `##super(...)`, then `label` and `description` as `RenderForRecord(...,128)` of `.name` and `.counted`, plus the issue fields.
   - `ClassMethod Text(kind, params) As %String`: `RenderForRecord(kind _ ".issue.text", params, 512)`.
   - Doc: the catalog keys, and why `KpiName` stays empty.
6. `src/OcuDocket/Product/Production.cls`:
   - Factor the settings loop of `EnsureItem` into a private `PutSettings(item, settings) As %Boolean` (changed or not).
   - Add `SetItemSettings(name, settings) As %Status`. It refuses an item the configuration does not hold. It updates or inserts each `{target,name,value}`, and saves only when something changed. It makes no director call.
   - Add `UpdateIfNeeded(Output updated) As %Status`, which calls `Ens.Director.UpdateProduction()` only when `ProductionNeedsUpdate()` is true.
7. `src/OcuDocket/Ops/ProductionItemDeclaration.cls`: add `Parameter Shipped As BOOLEAN = 0`. With 1, `Apply` only calls `SetItemSettings(..#ItemName, ..Settings())`. Doc: a shipped item keeps its own name.
8. New declarations, each `Step` `"0"`:
   - `Ops/QueueIssueAnalysisItem.cls`: `Shipped` 1, `ItemName` `"Queue Issue Analysis"`, `XData Settings` `[{"target":"Adapter","name":"CallInterval","value":"1"}]`.
   - `Ops/AnalysisItem.cls`: `"OcuDocket Analysis"`, `OcuDocket.Product.Analysis`, pool 1, `Enabled` 0.
   - `Ops/ReconcilerItem.cls`: `"OcuDocket Reconciler"`, `OcuDocket.Flow.Reconciler`, pool 0, `Enabled` 0.
9. `src/OcuDocket/Flow/Reconciler.cls` (new): an adapterless `Ens.BusinessService` whose `OnProcessInput` returns `$$$OK`. Doc: the item is declared disabled and queues nothing.
10. `src/OcuDocket/Product/Issues.cls` (new): the product's issue calls, through `Client`, with root `scbi/v1/`.
    - `Raise(kpiName) As %Status`: POST `kpiissues` `{kpi}`.
    - `Analyze(issueUid) As %Status`: POST `runissueanalysis/<uid>` `{}`.
    - `IssueOf(kpiName, objectName, recordUid, Output issueUid, Output analyzed) As %Status`: SQL. It takes the newest issue by ID with that `triggerObjectId`, `impactedObjectType` and `impactedObjectId`. `analyzed` = the issue has any `IssueAnalysis` row.
    - `AnalysisEnded(issueUid) As %Boolean`: SQL. The issue's analysis with the highest `runSequence` has the status `completed`.
    - The doc says the reconcile is the only caller.
11. `src/OcuDocket/Product/Analysis.cls` (new, `Ens.BusinessProcess`, `ClassType = persistent`): `OnRequest(request As SC.Core.BP.Message.IssueAnalysisRequest, Output response As Ens.Response)` does what the Boundaries say. Params: each declared attribute of the record, as text. The rendering goes through `IssueKpiDeclaration.Text`.
12. `src/OcuDocket/Flow/Recompute.cls`: `BuildCubes(over As %Boolean) As %Status` takes over the loop body of `BuildOwnCubes`. It builds the declarations whose `OverCandidates` equals `over`. `BuildOwnCubes` becomes `Quit ..BuildCubes(0)`.
13. `src/OcuDocket/Flow/CandidateWriter.cls`:
    - `RecordIssue(objectName, uid, issueUid) As %Status`.
    - `RecordListed(objectName, uid, listedAt) As %Status`. It is a no-op when the row's `listedAt` is already set (read by SQL).
    - Both PATCH through `DataApi.Update`.
    - The class doc names them as the reconciler's only way to write the head.
14. `src/OcuDocket/Flow/Reconcile.cls`: `InstallOrder` 2 and `Run` as the Boundaries say. The candidate rows are read by SQL from `SC_Data.<object>`. Doc: what it does now. Closing and failing are not in it.
15. `src/OcuDocket/Ops/AfterInstall.cls`:
    - Add `StartAnalysis(ByRef report)` (label `analysis`, plus a new `AnalysisMessage`, through the private `StartItem`).
    - `Run` calls it after `StartKpiReader`, then calls `Production.UpdateIfNeeded`, which adds `STEP production updated` or `STEP production up to date`, and only then sends the commands.
16. `install.sh`: raise the default and the header from 1740 to 2400 (300 + 60 x 3 + 600 x 2 + 600 + 120).
17. `ci/install-tier/default.sh` (L34, L73) and `ci/install-tier/changes.sh` (L7, L242-245): add `STEP install-commands sent OcuDocket.Flow.Reconcile applied`, after the Recompute line (default) or after `ZzWrite` (changes). Search `ci/` and `src/OcuDocket/Test/` for other `install-commands` strings and fix each one.
18. `ci/tests/issue-calls.test.sh` (new, tier 1, modeled on `kpi-one-reader.test.sh`). It checks the tracked and untracked files under `src/` and `python/`, outside `src/OcuDocket/Test/`, for four rules:
    - (a) only `Product/Issues.cls` names `kpiissues`, `runissueanalysis` or `closeissue`;
    - (b) only `Flow/Reconcile.cls` calls `Issues).Raise(`, `Issues).Analyze(` or `BuildCubes(1)`;
    - (c) no file names the data API's issues path (`scdata/v1/issues` or `PathOf("Issue")`);
    - (d) only `Flow/CandidateWriter.cls` puts `issueUid` or `listedAt` into a write.

    One mutant for each rule, on a temporary copy, goes red.
19. `src/OcuDocket/Test/Product/IssueKpiFixture.cls` (new helper, not a test):
    - `Load()` saves `^OcuDocket.Config` and sets the steps to `0 1`. It compiles a catalog with the prefix `zz-test-warning` and step 1: `.issue.name`; `.issue.counted`, over 128 characters; and `.issue.text`, over 512 characters, with `{subject}` and `{start}`. It compiles the declaration `OcuDocket.Test.Product.ZzWarningKpi` (step 1, `KindId` `zz-test-warning`, `HeadObject` OcuHumidPeriodObject). Then it runs `Installer.RunDeclarations()`.
    - `Unload()`, in this order: `Kpis.Remove("OcuZzTestWarning")`; delete the `IssueAnalysis` rows of that KPI's issues; delete those `SC_Data.Issue` rows; delete the `zz-test-%` `OcuHumidPeriod` records through `DataApi`; remove the classes; restore `^OcuDocket.Config`.
    - `Record(uid, kind)` writes an open record through `DataApi`.
20. `src/OcuDocket/Test/Flow/IssueKpiTest.cls` (new, tier 2, stack only; stops where no install has ended). Its tests:
    - `TestTheKindsKpiIsDefinedOverTheHeadCube`: the fields of `Kpis.Get`, including the description cut to 128 and ending in U+2026; the cube class and its source; and `Cubes.#HeadCount` = `IssueKpiDeclaration.#Measure`.
    - `TestTheServiceAccountMaySelectTheHeadCubesListing`.
    - `TestTheIssueKpiIsNoTileAndNoTaskCheckRow`: `Capture` of GET `/v1/kpis` and `/v1/kpis/task-checks`.
    - `TestTheQueueIntervalIsOneSecondAndTheItemsAreAddedOnce`:
      - the configuration value, and `Ens.Director.GetHostSettingValue("Queue Issue Analysis","CallInterval")` = 1 after `UpdateIfNeeded`;
      - each item once;
      - the analysis item running and the reconciler disabled;
      - the production class unchanged, as `ProductionTest` checks it.
    - `TestTheReconcileIsSentAfterTheRecomputeAtInstall`: `InstallCommands()` lists Recompute, then Reconcile; `InstallOrder` 2.
    - `TestARepeatChangesNothing`: the KPI, the cube class's compile time and the setting are unchanged.
21. `src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls` (new, tier 3, stack only). It uses `IssueKpiFixture`, and sends `Reconcile` through `Gate.Send`. Its tests:
    - `TestAnOpenWarningIsRaisedAnalyzedWithNoTaskAndListedOnce`: the matrix rows Raise, Not ended yet, Analysis runs, Listed and Again, plus Other kind. It polls the analysis status every 2 s for up to 150 s.
    - `TestAnIssueAnalyzedAlreadyIsNotAnalyzedAgain`.
    - `TestAProductErrorFailsTheReconcileAndRecordsNothing`: revoke SELECT on the listing table, then grant it again in a cleanup that always runs.
22. `src/OcuDocket/Test/Flow/RecomputeTest.cls`:
    - L367-373: the reconcile's `InstallOrder` is 2 and it is the second install command.
    - Add a helper `Settle(mark)` that waits up to 20 s until every `Reconcile` header after the mark is processed. Call it in `OnAfterOneTest`, and before every assertion about the candidate cube.
    - L402: after settling, "the reconcile built the candidate cube" (2 facts).
    - Add `TestTheRecomputeBuildsOnlyTheOwnCubes`: `KillCubes`, then `BuildOwnCubes()`; the own cube has 2 facts and the candidate cube 0.
23. `src/OcuDocket/Test/Product/ProductionTest.cls`: add a test of `SetItemSettings` on its probe item (a value changes, a repeat saves nothing, an unknown item is refused). `src/OcuDocket/Test/Ops/AfterInstallTest.cls`: add `TestAnAnalysisItemThatRunsAlreadyIsNotStartedAgain`.

**Acceptance Criteria:**
- **The issue KPI.** Given the issue KPI fixture loaded on a stack with steps `0 1`, when the declarations run, then:
  - the product holds `OcuZzTestWarning` with `issueKpi` true, `analysisService` `OcuDocket Analysis`, `defaultIssueSeverity` 3 and `baseObject` `OcuHumidPeriod`, over `OcuHumidPeriodHeads` (class `OcuDocket.BI.OcuHumidPeriodHeads`, source `SC.Data.OcuHumidPeriod`), filtered by its kind and counted;
  - its description is the title cut to 128;
  - the service account may select the cube's listing;
  - GET `/v1/kpis` and `/v1/kpis/task-checks` hold no entry for it (`IssueKpiTest`).
- **Production items.** Given any install, when the declarations and the step after the install have run, then:
  - `Queue Issue Analysis` has `CallInterval` 1 in its configuration and on the running host;
  - `OcuDocket Analysis` runs and `OcuDocket Reconciler` is present and disabled, each exactly once;
  - the product's production class is unchanged (`IssueKpiTest`; `default.sh` shows `STEP analysis started`).
- **Raise and list.** Given an open test warning with no `issueUid`, when reconciles run through the gate, then the matrix rows Raise, Not ended yet, Analysis runs, Listed, Again, Analyzed already, Other kind and Product error hold, observed in the product's tables, on the record and in the state version (`ReconcileTest`, tier 3).
- **Who calls what.** Given the source tree, when `ci/tests/issue-calls.test.sh` runs, then the four pins hold and each mutant goes red. `ci/static-checks.sh` passes (layers, clock, steps, catalogs, signature).
- **The install.** Given any install, when the step after the install runs, then `Recompute` and then `Reconcile` are sent and end applied (`default.sh`, `changes.sh`, `RecomputeTest`, `IssueKpiTest`), and `ci/tests/install-sh.test.sh` passes with the default of 2400.

### Review Findings

Code review 2026-12-04 (bmad-code-review, full tier, all four layers on the session model: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, plus the reviewer's own check of the lead's points). 56 raw findings, 43 root-cause entries: 13 patched, 4 deferred to the ledger, 26 rejected. No high.

- [x] [Review][Patch] [med] The reconcile races the product's minute task: `AnalyzeAllNewIssues` can start an issue's analysis between `IssueOf` (not analyzed) and `Analyze`, the product refuses the second start, and the reconcile fails (at install, the install stops). This is the cause of QA's one-off `TestAnIssueAnalyzedAlreadyIsNotAnalyzedAgain` failure: in that run the first reconcile was not applied and recorded no `issueUid`, yet the issue already had one analysis. Fixed: a refused start of an issue that had no analysis when it was read and has one now (`AnalyzedNow`, a second `IssueOf`) is no error [src/OcuDocket/Flow/Reconcile.cls StartAnalyses]
- [x] [Review][Patch] [med] Rule 19 hermeticity: `IssueKpiFixture.Reset` and `Unload` removed the records but left the head cube built over them, and the product's minute task (`UpdateKPIIssue`, then `AnalyzeAllNewIssues`) raises and analyzes the KPI's issues from the cube, so it could act on an earlier test's record before the next test wrote it. Fixed: both build the candidate cubes again after the records are purged, before the KPI is applied again [src/OcuDocket/Test/Product/IssueKpiFixture.cls Reset, Unload]
- [x] [Review][Patch] [med] Rule 19: step 4's `open` branch had no test, because the listing check confirms the warning first; a step 4 that read confirmed records only stayed green. Fixed: after "Again", the warning is made open and unlisted (`IssueKpiFixture.Unlist`), and the next reconcile lists it (changed 1, version +2, still one analysis) [src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls TestAnOpenWarningIsRaisedAnalyzedWithNoTaskAndListedOnce]
- [x] [Review][Patch] [med] Rule 19 hermeticity: `ReconcileNothingDeclaredTest` relied on the stack's steps and on earlier classes having restored them, and failed on any stack with step 1 on. Fixed: only step 0 is on while the class runs, and the recorded steps are put back [src/OcuDocket/Test/Flow/ReconcileNothingDeclaredTest.cls]
- [x] [Review][Patch] [med] Rule 19: `ReconcileNothingDeclaredTest` passed with every result assertion skipped when the gate answered no outcome within 120 s. Fixed: it asserts that an outcome came [src/OcuDocket/Test/Flow/ReconcileNothingDeclaredTest.cls]
- [x] [Review][Patch] [med] Rule 19: the "production class unchanged" pin could not fail. `IssueKpiTest` brackets only reads, and no test bracketed a `SetItemSettings` write. Fixed: `ProductionTest`'s settings test compares `ClassState` before its first write and after its last [src/OcuDocket/Test/Product/ProductionTest.cls]
- [x] [Review][Patch] [low] `IssueKpiTest.Item` returned the production's last item for a name it does not hold (`For` leaves `i` at the count; checked on slot A) [src/OcuDocket/Test/Flow/IssueKpiTest.cls Item]
- [x] [Review][Patch] [low] The analysis text's cut to 512 was not asserted: a cut to 128 or 256 passed. Fixed: the text is longer than 480 characters and ends in U+2026 [src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls]
- [x] [Review][Patch] [low] Two messages said `GetAdapterSettingValue` reads the running value, but it reads `Ens_Config.Item`, the configuration. The messages are reworded [src/OcuDocket/Test/Flow/IssueKpiTest.cls, src/OcuDocket/Test/Ops/AfterInstallTest.cls]
- [x] [Review][Patch] [low] `ci/steps.py` did not list `IssueKpiDeclaration` as a type base, so a kind declaration with no `Step` passed the check and was never loaded. Fixed, with a mutant in `steps.test.sh` [ci/steps.py, ci/tests/steps.test.sh]
- [x] [Review][Patch] [low] Rule (b)'s `Analyze` branch in `issue-calls.test.sh` had no mutant. One is added [ci/tests/issue-calls.test.sh]
- [x] [Review][Patch] [low] Stale doc comments: `ProductionItemDeclaration`'s class doc and `ItemName` (shipped items), and `AfterInstall.Run` (the KPI reader, the analysis item, the production update) [src/OcuDocket/Ops/ProductionItemDeclaration.cls, src/OcuDocket/Ops/AfterInstall.cls]
- [x] [Review][Patch] [low] The count measure's name was written in `HeadCubeSource` and in `HeadCount`, which no code read. The generator now fills `@COUNT@` from `HeadCount` and makes the same text as before (checked on slot A), so `IssueKpiTest`'s `kpiMeasure = HeadCount` now pins the KPI against the generator [src/OcuDocket/Product/Cubes.cls]
- [x] [Review][Defer] [med] A reconcile that fails after it wrote a `listedAt` never moves the state version for that listing: `Changes.Handle` zeroes `changed` on any outcome other than applied, and the next reconcile skips the listed record [src/OcuDocket/Flow/Changes.cls Handle; src/OcuDocket/Flow/Reconcile.cls] — deferred: DW-181, routed to 3-3 (fix-risk med: version semantics of every command, in a file this story did not touch)
- [x] [Review][Defer] [low] The spine names no exception in AD-8 for the analysis process's write of its own analysis record, and its package table puts the analysis process in `Flow` while AD-1 needs `Product`. The code follows the spec and the spike [src/OcuDocket/Product/Analysis.cls] — deferred: DW-182, decision-pending (spine amendment, veto window)
- [x] [Review][Defer] [low] The not-a-head-object test can still race the minute task in the ~0.1 s between its `Raise` and `Analyze` [src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls] — deferred: DW-183 wontfix-accepted, reopen_if the test fails at "which has no analysis" or "the product starts the analysis"
- [x] [Review][Defer] [low] `IssueOf` picks the newest issue with `ORDER BY %ID`, while AD-13 bars a row-ID dependence. Task 10 requires it, and it only breaks a tie AD-6 rules out (one issue per record between restores) [src/OcuDocket/Product/Issues.cls IssueOf] — deferred: occurrence on DW-175 (owner 3-3, which chooses among issues by status)

Rejected:
- false: the reconcile-only calls in `ReconcileTest`. Task 18 scopes "Who calls what" to source outside `src/OcuDocket/Test/`, and task 22 itself has `RecomputeTest` call the builder.
- false: a recompute-queued reconcile admitted before ready (`InstallOrder` 2). Before ready, only the install-time recompute queues one, and it does what the installer's own reconcile does next.
- false: tier 3 skipped on pull requests. AD-22 runs tier 3 on merge.
- false: an issue uid longer than 64. The product's uids are 36-character GUIDs (spike log 43).
- false: `OverCandidates` holding 2. It is a BOOLEAN parameter.
- false: a `listedAt` holding `$Char(0)`. Only the writer writes `listedAt`, always an instant.
- spec-bound: with step 1 on at install, nothing queues the reconcile that lists. The timer is Story 3.6's (contract, Out of scope), and `release/steps` holds 0 until 30-5.
- spec-bound: the KPIs area excludes issue KPIs by `$Parameter(class,"KpiName")` (Code Map: `Api/Kpi.cls`, not edited).
- duplicate: an analysis that ends other than completed (DW-175); a record confirmed before its `issueUid` (DW-174).
- low: `AnalysisEnded` answers 0 on an SQL error. The Boolean signature is task 10's, and the query on fixed product tables does not fail in use.
- low: a product 404 makes the reconcile "refused" with no log entry. It needs the KPI or the issue deleted in mid-run.
- low: `MakeHeadCube` after a failed compile and then a repeat. A guard (`IsUpToDate`) risks recompiling, and so emptying, the cube on a repeat.
- low: a head cube declaration that leaves `OverCandidates` 0. This is an author error the doc rules out, and the fix would add a refusal.
- low: `UpdateProduction`'s 10 s is not in install.sh's sum. Each summed wait ends the install at its limit.
- low: `RecomputeTest.Settle` returns silently (rejected before), and its L399 assertion has no `Settle`. No reconcile can be queued in that test, and `Settle(..Mark)` would wait for nothing.
- low: an exception in `AfterInstallTest`'s update test leaves the interval at 2. This needs an exception, and the restore to the declared 1 is right.
- low: rule (d) flags an ObjectScript comparison (loudly), and misses an SQL write (`layers.py` rule (c) bars product-table writes outside `Product/`). Rule (b) misses `$ClassMethod`. These are textual pins by design.
- low: no catalog check of `.issue.text` at install. The class doc names the three keys, and the fix adds a refusal and a trial render.
- low: "Not ended yet" can fall back to a log line. The branch runs in nearly every run (the second reconcile follows within about 1 s, while completion takes 6 to 58 s). Setting an analysis's status by SQL would compete with the product's minute task.
- low: AC clauses with no mutation line. Rule 19 asks one demonstrated mutation per AC, and each of the five has one.
- low: `IssueKpiTest`'s "straight after the install" wording holds while `AfterInstallTest` settles the production at its end.
- low: analyses still in flight at `Reset`. Their late errors do not match the tests' search strings.
- rejected (the fix edits the spec): the Verification table's expected totals predate QA. The final counts: `IssueKpiTest` 8/8, `ReconcileTest` 4/4, `ReconcileNothingDeclaredTest` 1/1, `ProductionTest` 3/3, `AfterInstallTest` 11/11.

## Spec Change Log

- 2026-12-04 (lead, re-dispatch after Epic 4 merged): Epic 4 is merged into `feature/OCD_OcuDocket_Build` and integrated forward into `OCD-epic3` (merge ded9acb), so Story 4.1's `OcuDocket.Ops.KpiDeclaration` and `OcuDocket.Product.Kpis` are on this branch; the blocking dependency above is gone. The lead split the story (unattended ruling, decide, product default 4): the reconciler's timer (every 5 seconds until no open candidate lacks `listedAt`) and the tier 3 install case moved, unchanged, to Story 3.6, planned next. Story 3.2 keeps the KPI pattern, `Queue Issue Analysis` at 1 second, the `OcuDocket Analysis` and `OcuDocket Reconciler` items, the reconcile command up to `issueUid` with its install-time mark, and the analysis item that ends with no task plus the `listedAt` write at the next reconcile. Status reset from `blocked` to `draft` for a re-plan; the investigation under Design Notes is kept as input.
- 2026-12-04 (plan, re-plan): planned in full on top of the merged Epic 4. The blocking-dependency text and the old recommended ruling were removed from Design Notes, because the lead has ruled.

## Review Triage Log

### 2026-12-04 - Review pass
- verdicts: 44 findings reported by the four layers (blind 11, edge 17, verification-gap 16, intent-alignment 0 findings), grouped by root cause into the rows below: high 0, medium 2 (both patched), the rest low, false or maybe-false
- findings:
  - `[low]` `defer` blind 1 / edge 1: StartAnalyses reads only `open` records, so a record confirmed before its `issueUid` is recorded gets an issue but never `issueUid` or `listedAt` - the contract says `open` (spec-bound); the stated lifecycle confirms only listed records, so it is rare. Deferred with the question for Story 3.3 / 3.6.
  - `[low]` `defer` blind 2 / edge 2: an analysis that ends in a status other than `completed` leaves the record unlisted and never re-analyzed - the failure path and its 120 s count are Story 3.3 (out of scope by the contract).
  - `[low]` `defer` blind 3: `IssueOf` takes the newest issue whatever its status, so a reopened record can bind to a closed issue - closing is Story 3.3.
  - `[low]` `patch` blind 4 / edge 6: `AfterInstall.UpdateProduction` dropped the cause of a failed update - patched: the stop message now carries the error text without its `ERROR #` prefix.
  - `[maybe-false]` `reject` edge 5: `UpdateProduction` runs with the director's 10 s default - the install tier passed four times with it; what would settle it is a slow production stop; not worth guard code now.
  - `[low]` `reject` blind 5: a shipped item whose Settings XData fails to parse applies nothing quietly - the base `Settings()` behavior is Story 1.x's and a shipped item with no settings has no caller.
  - `[low]` `reject` blind 6: the reconciler item and class are inert scaffolding - the contract adds them disabled on purpose (Story 3.6 gives the timer).
  - `[low]` `reject` blind 7: the measure name `Records` is written in the XData, `HeadCount` and `Measure` - `TestTheKindsKpiIsDefinedOverTheHeadCube` pins `HeadCount` = `Measure` and the cube reads the same name in the KPI; a drift goes red at the first KPI.
  - `[low]` `reject` blind 8 / edge 11 / gap (Settle): `RecomputeTest.Settle` returns silently after 20 s - a test helper; the next assertion reports the unsettled state.
  - `[low]` `reject` blind 9 / gap (skippable): "not ended" is skipped when the minute task ended the analysis first - the Raise step asserts `listedAt` empty right after the first reconcile, and the `RecordListed` no-ended-check mutant went red there; the skip is logged.
  - `[low]` `reject` blind 10 / edge 13 / edge 14 / gap (source-text pin): `issue-calls.test.sh` is a textual pin by design (spec task 18); a `$ClassMethod` bypass is not the failure it guards.
  - `[low]` `reject` blind 11: per-run cost and "the first error stops the run" - the contract states the stop at the first error.
  - `[low]` `reject` edge 3: nothing queues a later reconcile while the reconciler item is disabled - the timer is Story 3.6 (contract, Out of scope).
  - `[maybe-false]` `reject` edge 4: a duplicate analysis when `issueUid` is cleared before the product's analysis row exists - needs a failure between `Analyze` and `RecordIssue`; the Analyzed already row passes.
  - `[false]` `reject` edge 8: `request.issueId` could be the numeric ID - the request holds the issue's uid (spec Code Map) and `ReconcileTest` ran the analysis to `completed` on a real stack.
  - `[low]` `reject` edge 9 / edge 10 / edge 15: a missing head object class or a malformed `KindId` throws instead of a status - declarations are developer-written and the first run shows the throw.
  - `[low]` `reject` edge 7: an empty kind in `Analysis.KindOf` - the head object always has `kind` (the cube reads it).
  - `[false]` `reject` edge 12: `IssueKpiTest.Item` with 0 items - `For i=1:1:0` leaves `i` set to 1, so the Select answers empty.
  - `[low]` `reject` edge 16 / gap other 2: the spec text names `GetHostSettingValue` while the test reads `GetAdapterSettingValue` - recorded under Design Notes "Decided in-stage" (the setting is an adapter setting).
  - `[medium]` `patch` gap 3: no test stored a `confirmed` warning, so the head cube's `confirmed` branch and step 4's `confirmed` state were unpinned - patched: `ReconcileTest` confirms the warning before the listing reconcile and asserts the issue stays open and the record is listed. Mutants observed red: step 4 without `confirmed` (listed, changed, version), the cube's Counted without `confirmed` (issue closed).
  - `[medium]` `patch` gap 1: the installer's `UpdateProduction` call is unpinned (the test applied the update itself before reading the host) - patched in part: `IssueKpiTest` reads the running host's interval before it applies any update. The call itself has no mutant that goes red (a fresh install's item start already updates the production); deferred as a residual below.
  - `[low]` `patch` gap 5: `MakeHeadCube`'s no-recompile guarantee had no mutation line - the mutant (always rewrite) was applied on a stack: `TestARepeatChangesNothing` went red ("the head cube class was not written or compiled again"). Line written in Verification.
  - `[low]` `patch` gap 7: the no-tile check had no positive control - patched: each body must parse as a JSON document.
  - `[low]` `patch` gap (sum): `TestARepeatChangesNothing` summed three item counts - patched: three assertions.
  - `[low]` `defer` gap 1 (residual): no test drives a repeat install where the interval changed after the items ran, so `UpdateProduction` has no red mutant; Story 3.6's install case is the place.
  - `[low]` `reject` gap 2: `RecordListed`'s own already-listed guard has no direct test - `ListRecords` filters the same rows; redundant defense.
  - `[low]` `defer` gap 4: the analysis item's refusals (`NotHeadMessage`, `NoIssueMessage`, `NoRecordMessage`) have no test - they are hard to reach through the product's flow.
  - `[low]` `reject` gap 6: `SetItemSettings` "saves only when something changed" is not observed - a spurious save is idempotent and the production has no change stamp to read.
  - `[low]` `reject` gap (install state): two tests rely on the install having started the analysis item - the same guarded pattern as the KPI reader tests.
  - `[low]` `reject` gap (AC mutation coverage): sub-bullets with no own mutation line (grant, reconciler disabled, product error, other kind, again, `changes.sh` line) - each is asserted by a test that ran; the AC-level mutants cover the pins.
  - `[low]` `reject` gap other 1: no test of `IssueKpiDeclaration.Check`'s missing-cube refusal - a developer error shown at the first declarations run.
  - `[false]` `reject` gap other 3: `changes.sh` does not check the analysis item's job - `default.sh` checks `STEP analysis started`, and `IssueKpiTest` checks `IsItemRunning`.
  - `[false]` `reject` intent-alignment items 1-7 (descriptive): the diff implements reading A1/B1/C1/F2; the production update at install is recorded under Design Notes "Decided in-stage"; no divergence from the contract.
  - `[false]` `reject` gap hermeticity (sum, Settle repeated rows): covered by the rows above.

## Design Notes

**Governing ADs:**
- AD-1: product calls and writes happen only in `Product`. That is where the analysis process and the cube generator live, because their text names `SC.`.
- AD-2: kinds and cubes are found by convention.
- AD-3: the reconciler reads `Clock.Now()` for `listedAt`.
- AD-5: own cubes live in `OcuDocket.BI`, built in the change item through one method. Only the reconcile builds candidate cubes.
- AD-6: one issue KPI per kind, counting open and confirmed records, with nothing chosen by the kind. Every issue of a KPI shares its description.
- AD-7: the reconcile's order, the one status method, and `listedAt` moving the version.
- AD-8: documented calls only. `CallInterval` 1 is set through the configuration, and the production class is not edited.
- AD-10: the reconcile is a command with no press.
- AD-13 and AD-27: the writer is the one writer of the head.
- AD-15: record-form text cut to 128 and 512.
- AD-19: a warning's analysis has no options and no task.
- AD-22: the tiers.

No AC contradicts an AD. AD-8 names "the step 1 contract story" for the interval. The AC says "any install", so the setting is declared at step 0, which covers every install.

**Integration ACs (Rule 1/2):**
- `AfterInstall.SendInstallCommands` reads `InstallOrder` and sends `Reconcile` second (the STEP lines).
- The product's `Run Issue Analysis` sends `IssueAnalysisRequest` to `OcuDocket Analysis`, and the analysis ends `completed` with no task (`ReconcileTest`).
- The KPIs area serves no tile for an issue KPI (`IssueKpiTest`).

**Consumed-by:**
- Story 3.6: `Reconcile`, the analysis item, the `OcuDocket Reconciler` item and its class (the timer), and `IssueKpiFixture` for the install case.
- Story 3.3: `Reconcile` gains `closeissue` before the cube build; `Product.Issues` gains `Close`; the writer gains the failed state. The 120 s count from the analysis's creation.
- Epic 7: the storm warning's declaration extends `IssueKpiDeclaration` (`storm-warning`, `OcuHumidPeriodObject`), and its catalog has `.issue.name`, `.issue.counted` and `.issue.text`.
- Epic 9: `OcuCandidate`'s head cube declaration, the decision and job issue KPIs, and `AnalysisEnded` extended to "waiting".

**Consumes:**
- Story 3.1: `Recompute`, `CandidateWriter`, the `Reconcile` stub, `OverCandidates`.
- Story 4.1: `KpiDeclaration`, `Product.Kpis`.
- Stories 1.11, 1.12 and 1.17: `Client`, `DataApi`, `Cubes`, the command base, the install-time mark, the gate, `AfterInstall`.
- Story 2.3: `OcuHumidPeriod`.

**Extend, don't copy (Rule 2):**
- `IssueKpiDeclaration` extends `KpiDeclaration`, through four overridable name methods and `Definition` with `##super`. It is not a copy of `Apply` or `Define`.
- A head cube is a `CubeDeclaration` with `HeadObject`. It is not a new type base.
- `BuildCubes(over)` is the one builder for both commands.
- `SetItemSettings` sits beside `EnsureItem` and shares `PutSettings`. The shipped-item setting is a `ProductionItemDeclaration` with `Shipped` 1.
- `StartAnalysis` uses `AfterInstall.StartItem`. The item declarations copy `ChangesItem`'s shape.
- `IssueKpiFixture` follows `KpiFixture` and `ClassFixture`. `issue-calls.test.sh` follows `kpi-one-reader.test.sh`.
- One justified copy: `MakeHeadCube` repeats `ClassFixture.Create`'s two calls (write the text, then compile), because product code must not depend on a test class.

**Decided in-stage:**
- **The chain test is tier 3** (`src/OcuDocket/Test/Tier3/`). AD-22 gives tier 2 "no issue flow", and the epic context puts the issue chain in tier 3. The KPI, items, setting and order checks stay in tier 2. The lead's "tier 2 on a throwaway stack" is honored by the stack: both tiers run in this story's verification.
- **One head cube per head object**, filtered by kind, not one cube per kind. It is declared by a step 1 cube declaration beside `OcuHumidPeriodObject`, so a kind adds no cube.
- **The `Counted` level comes from a source expression.** The product's KPI conditions all apply together, so "open or confirmed" cannot be two conditions.
- **The definition shape** follows the spike-proven one. It adds `baseObject` (it sets the issue's `impactedObjectType`) and `status` `Active` (inference: needed, untested without). Severity 3 is reversible.
- **No doubled analysis.** `runissueanalysis` runs only for an issue with no analysis, because the product's minute task (`AnalyzeAllNewIssues`) may have made one.
- **"Ended"** means the issue's latest analysis is `completed`. The product's minute task stamps that (E-43, E-47), so listing takes up to about 60 s plus a reconcile.
- **The analysis writes `rootCauseAnalysis` only** (512), and copies the issue's severity so that a product sync leaves it as raised. A warning writes no 64-character field; option names are Epic 9's.
- **The install-time wait.** `AfterInstall` starts the analysis item: the item must run, and it is declared disabled like the others. It then updates the production when its configuration needs it, so the interval also applies on a repeat install. The wait becomes 2400 s, not the lead's 2340, because of this third item start.
- **Test records are written directly through `DataApi`.** No plug-in is planted and the change item is not restarted. Story 3.1 already pins recompute → queued reconcile, and Story 3.6 covers the whole path.
- **`RecomputeTest` change.** Its "candidate cube not built" check now races with the working reconcile. It settles the queue and pins `BuildOwnCubes` directly instead.

- **Measured while implementing (stack, 2026-12-04):**
  - `Ens.Director.GetHostSettingValue` answers empty for `CallInterval`: it is an adapter setting. The test reads the running value with `GetAdapterSettingValue("Queue Issue Analysis","CallInterval")` (1 after the update). The configuration read is unchanged.
  - A Reconcile message header gets its `TimeProcessed` when the change item picks the message up, not when it ends. `Settle` therefore waits until the header's status leaves created, queued and delivered (1, 2, 3).
  - The seconds from the reconcile that started the analysis to `completed`, counted in 2 s polls (the clock rule bars a clock read): 40 and 34 (two runs, the product's minute task ended it).
  - `kpiissues`, `runissueanalysis` and the product's issue and analysis tables answer as the spec says; the SQL uses `%ID` for the row ID.
- **`RecordListed` has a trailing `Output written`** (1 when the record was written), so `changed` is 1 only when a `listedAt` was written, also when a racing write set it first.
- **The head cube text is compared without whitespace**: the stored text of a compiled class is its UDL form, which differs from the generator's layout only in whitespace. An equal text that is compiled is left alone, which `TestARepeatChangesNothing` pins by the class's `TimeChanged` (definition and compiled class).
- **Reconcile's private steps are `StartAnalyses` and `ListRecords`**, and `Records` answers `{uid, issue}`, so no file but `CandidateWriter` has an `issueUid` or `listedAt` key (the `issue-calls.test.sh` rule (d)).
- **The install tier counts follow the two new items**: `changes.sh` wants 13 items, 6 of them ours, and `ipm.sh` wants 6 OcuDocket items after the refused run. The install tier's own scripts are the only place those numbers were pinned.
- **`ReconcileTest` resets between tests** with `IssueKpiFixture.Reset` (the KPI definition, the analyses, the issues and the records, in that order, then the declaration applies again).

**Residual risk (inference):** `MakeHeadCube` compiles a class inside the installer's IPM transaction once step 1 is in `release/steps`. Today that file holds `0`, so no install tier exercises it. The story that turns step 1 on in the release must run `--ipm loaded` with step 1. Measured: the `--ipm loaded` case (step 1 on) passes with the head cube generated inside the package manager's load, so the risk did not show there; the `--ipm clean` case runs with step 1 off.

**Platform leads:**
- The listing grant: confirmed by the spike (E-21, log 76), and pinned by the Product error row.
- Orphaned analyses: avoided by the order in `IssueKpiFixture.Unload`.
- `GetKpiValue`: not used.
- ERROR #20005: the retry is shared through `BuildCubes`.

**Footprint extensions (none contended):** `src/OcuDocket/Ops/` (`KpiDeclaration`, `CubeDeclaration`, `ProductionItemDeclaration`, `AfterInstall`, and new: `IssueKpiDeclaration`, `OcuHumidPeriodCube`, `QueueIssueAnalysisItem`, `AnalysisItem`, `ReconcilerItem`); `src/OcuDocket/Product/` (`Cubes`, `Production`, and new: `Issues`, `Analysis`); `src/OcuDocket/Test/` (`Product`, `Flow`, `Ops`, `Tier3`); `install.sh`; `ci/install-tier/default.sh` and `changes.sh`; `ci/tests/issue-calls.test.sh`.

**Split:** not proposed. One chain, pinned by one tier 3 class, of about the size of Story 3.1. If the implement pass runs long, the cut is:
- 3.2: tasks 1-10, 12-20 and 22-23 (raise up to `issueUid`, with the analysis item present);
- a new story: task 11's text writing, `AnalysisEnded`, `RecordListed` and the tier 3 class.

**Ledger inbox:** none.

## Verification

Export `TMPDIR` as the session scratchpad. Make folders only with `mktemp -d "$TMPDIR/ocd.XXXXXX"`, and never remove them (Rule 22). Build each after-tree from the working tree as in Story 3.1: a scratchpad `GIT_INDEX_FILE`, `git add -A`, `git write-tree`, then `bash ci/release-tree.sh <new uniquely named folder> --ref <tree>`. Give each run its own copy.

Make one stateful call per foreground tool call, with `timeout: 600000`, and send its output to a log in the scratchpad. A run the harness moves to the background is waited for, never restarted.

A stack session runs one class: `Set ^UnitTestRoot="/tmp/ocd-unit"`, `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")`.

**Commands:**
- (loop) `bash ci/tests/issue-calls.test.sh`, `bash ci/static-checks.sh`, `python3 -I ci/signature.py print | diff - ci/seams.txt`, `bash ci/tests/install-sh.test.sh`, `bash ci/tests/kpi-one-reader.test.sh` and `bash -n ci/install-tier/*.sh`: each exits 0, and the diff prints nothing.
- (loop) Slot A: first `iris_server_info` (`server: "ocudocket-slot-a"`), which must report 2026.1 on port 1960. Then `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of every new or changed class: each compiles clean. No test runs on slot A.
- (loop) Bring up the stack with `bash ci/stack.sh up --name s32 --from "$D" > "$TMPDIR/s32.log" 2>&1; echo rc=$?`. Then run one `ci/stack.sh session --name s32 SC` per class:

  | Class | Expected |
  |---|---|
  | `OcuDocket.Test.Flow.IssueKpiTest` | 6/6 |
  | `OcuDocket.Test.Tier3.Flow.ReconcileTest` | 3/3; record the seconds from `runissueanalysis` to `completed` under Design Notes |
  | `OcuDocket.Test.Flow.RecomputeTest` | 8/8 |
  | `OcuDocket.Test.Product.ProductionTest`, `OcuDocket.Test.Ops.AfterInstallTest`, `OcuDocket.Test.Product.KpisTest`, `OcuDocket.Test.Api.KpiAreaTest`, `OcuDocket.Test.Product.CubesTest`, `OcuDocket.Test.Ops.StepOneDeclarationsTest` | all pass |
  | `ReconcileTest`, then `IssueKpiTest`, run again in reverse order | all pass |

  Then `bash ci/stack.sh down --name s32`; `ci/stack.sh ls` must list no `s32`.
- (once) `bash ci/tier.sh 2 --from "$D2" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?`: PASS, with methods = the baseline + 6 (IssueKpiTest) + 1 (RecomputeTest) + 1 (ProductionTest) + 1 (AfterInstallTest), and no stack left.
- (once) `bash ci/tier.sh 3 --from "$D3" > "$TMPDIR/tier3.log" 2>&1; echo rc=$?`: PASS, 1 class, 3 methods.
- (once) Install tier, each with `rc 0` and `FAIL 0`:
  - `bash ci/install-tier.sh --tree "$D4" --down`: the STEP lines include Recompute, then Reconcile, and `analysis started`;
  - `--changes --down` (`$D5`);
  - `--ipm loaded --down` (`$D6`);
  - `--ipm clean --down` (`$D7`).
- (once) `bash ci/tests/python-unit.test.sh`, `bash ci/tests/steps.test.sh`, `bash ci/tests/catalogs.test.sh`, `bash ci/tests/layers.test.sh`, `bash ci/tests/tier-checks.test.sh`, `bash ci/tests/install-tier-cli.test.sh`: each passes.

**Shared surfaces:**
- the install STEP lines (`default.sh` and `changes.sh` gain the Reconcile line; the log gains `analysis started` and `production up to date`);
- `install.sh`'s default wait;
- `AfterInstall.InstallCommands()` (Reconcile second);
- `RecomputeTest`'s candidate-cube checks (the reconcile now builds that cube);
- the production configuration (two items and one shipped setting);
- `KpiDeclaration`'s internals, used by `KpisTest` and `KpiAreaTest`;
- the generated class `OcuDocket.BI.OcuHumidPeriodHeads`, left on a stack after step 1 is turned on;
- `SC_Data.Issue` and `IssueAnalysis` rows, which the fixture removes in the safe order;
- the tier totals: tier 2 + 9 methods, tier 3 + 3.

Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; each was applied on a throwaway stack, observed red, and restored with a byte-identical copy, `cmp` clean):**
- AC 1:
  - mutation: `KpiNameOf` without the capital letters -> red: `IssueKpiTest` (the name assertion of `TestTheKindsKpiIsDefinedOverTheHeadCube`).
  - mutation: `Definition` without the cut (the plain `Render`) -> red: `IssueKpiTest` (description at most 128, the ellipsis, the cut text).
  - mutation: `ConditionsOf` without the `Counted` condition -> red: `ReconcileTest` (the KPI then has an issue for the withdrawn record: "the KPI has exactly one issue").
  - mutation: `IssueKpiDeclaration` with a `KpiName` -> red: `IssueKpiTest` (`TestTheIssueKpiIsNoTileAndNoTaskCheckRow`: the parameter and the 500 of the KPIs area).
  - mutation: `MakeHeadCube` always rewrites and compiles (`&& 0` in place of the equal-text test) -> red: `IssueKpiTest` (`TestARepeatChangesNothing`: "the head cube class was not written or compiled again").
  - mutation: the head cube's `Counted` expression without `confirmed` -> red: `ReconcileTest` ("listed: the issue of the confirmed warning is still open").
- AC 2:
  - mutation: `QueueIssueAnalysisItem` value `30` -> red: `IssueKpiTest` (the configuration and the running host both hold 30).
  - mutation: `AfterInstall.Run` without `StartAnalysis` -> red: `ci/install-tier/default.sh` (observed together with the `InstallOrder` 0 mutant on one tree: the STEP line check read `STEP changes started|STEP install-commands sent OcuDocket.Flow.Recompute applied|STEP listed none declared|`, so both the `analysis started` line and the Reconcile line were missing).
- AC 3:
  - mutation: `Reconcile` without `BuildCubes(1)` -> red: `ReconcileTest` (no issue is raised).
  - mutation: `Analyze` called for an analyzed issue -> red: `ReconcileTest` (`TestAnIssueAnalyzedAlreadyIsNotAnalyzedAgain`: the second call is refused by the product, so the reconcile is not applied).
  - mutation: `RecordListed` with no ended-check -> red: `ReconcileTest` ("not ended" and "raise: not listed").
  - mutation: `changed` = 1 on `issueUid` -> red: `ReconcileTest` ("raise: with changed 0" and the version checks).
  - mutation: `Analysis` adding an `ActionScenario` -> red: `ReconcileTest` ("analysis runs: and no action scenario was made").
  - mutation: step 4 of the reconcile reading `state IN ('open')` only -> red: `ReconcileTest` ("listed: with changed 1", the instant and the version).
- AC 4: each `issue-calls.test.sh` rule's built-in mutant goes red (nine mutants, all PASS).
- AC 5:
  - mutation: `Reconcile` `InstallOrder` 0 -> red: `RecomputeTest` ("the reconcile is the second", "its install order is 2") and `default.sh` (the same run as the line above).
  - mutation: `install.sh` default 2340 -> red: `ci/tests/install-sh.test.sh` ("wait ceiling").

**QA stage (2026-12-04).** Files added or changed by QA, each marked (QA):
- `src/OcuDocket/Test/Flow/ReconcileNothingDeclaredTest.cls` (QA, new, tier 2, stack only): the matrix row "Nothing declared" (applied, changed 0, no issue or analysis made, the state version does not move).
- `src/OcuDocket/Test/Flow/IssueKpiTest.cls` (QA, changed): `TestEveryIssueKpiLabelAndDescriptionFitAProductField` (the 128-character rule over every loaded issue KPI declaration, in the definition it makes and in the one the product holds, with a control that the catalog text is longer than 128 before the cut), `TestTheWriterRecordsTheIssueAndListsARecordOnce` (`RecordIssue`, and the no-op guard of `RecordListed`), the analysis item's class, pool and enabled flag, and a truthful "running production matches its configuration" check in place of `GetAdapterSettingValue`, which reads the configuration and not the running host.
- `src/OcuDocket/Test/Product/IssueKpiFixture.cls` (QA, changed): the test kind's `.issue.name` is longer than 128 characters (the label cut), and `SetImpactedType`.
- `src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls` (QA, changed): the product-error test asserts the error reached the event log; `TestAnIssueOfAnImpactedTypeThatIsNoHeadObjectIsRefusedByTheAnalysis` (the analysis item refuses a type that is no head object).
- `src/OcuDocket/Test/Ops/AfterInstallTest.cls` (QA, changed): `TestTheProductionIsUpdatedWhenAnItemSettingChangedAndNotOtherwise` (`AfterInstall.UpdateProduction`).
- `ci/install-tier/default.sh` (QA, changed): the install STEP check also reads `STEP production updated` or `STEP production up to date` (read as `settled`), so the installer's production update call has a red mutant.

Totals on the final tree (stack runs): `IssueKpiTest` 8/8, `ReconcileTest` 4/4, `ReconcileNothingDeclaredTest` 1/1, `AfterInstallTest` 11/11, `ProductionTest` 3/3, `RecomputeTest` 8/8; tier 2 gains 1 class and 4 methods over the implement stage's count (2 in `IssueKpiTest`, 1 in `AfterInstallTest`, 1 new class), tier 3 gains 1 method (4 in all); `ci/install-tier.sh --tree ... --down` PASS with 0 FAIL. Hot-loaded recompiles do not reach a running host job: a mutation of a class the change item runs (`Flow/Changes`, `Flow/Reconcile`) restarts that item (`EnableConfigItem` 0 then 1) before the run.

**QA mutations (Rule 19; each applied on a throwaway stack, observed red, restored from a byte-identical copy, `cmp` clean):**
- AC 1 (the description rule; the lead's check):
  - mutation: `IssueKpiDeclaration.Definition` sets the description with the plain `Render` (no cut to 128) -> red: `IssueKpiTest` (`TestEveryIssueKpiLabelAndDescriptionFitAProductField`: "the description it makes is at most 128 characters: 210", and the same for the product's copy; `TestTheKindsKpiIsDefinedOverTheHeadCube`: at most 128, the ellipsis and "cut to 128").
  - mutation: the same for the label -> red: the class does not start, because the product refuses a label of more than 128 characters (`OnBeforeAllTests`: "the declaration ... failed"); a description is accepted silently, which is why the description's pin is the one that matters.
- AC 2 (production items):
  - mutation: `AfterInstall.UpdateProduction` makes no `UpdateIfNeeded` call (`Set sc = $$$OK, updated = 0`) -> red: `AfterInstallTest` (`TestTheProductionIsUpdatedWhenAnItemSettingChangedAndNotOtherwise`: "says that it updated the production", "matches its configuration again").
- AC 3 (raise and list):
  - mutation: `Analysis.KindOf` never refuses (`If 0 {` in place of `If class = "" {`) -> red: `ReconcileTest` (`TestAnIssueOfAnImpactedTypeThatIsNoHeadObjectIsRefusedByTheAnalysis`: "the analysis item refused the issue").
  - mutation: `Analysis.OnRequest` does not copy the issue's severity -> red: `ReconcileTest` ("analysis runs: the analysis has the issue's severity").
  - mutation: `Changes.Handle` does not log a failed command's error -> red: `ReconcileTest` ("and its error went to the event log"); this needs the item restarted.
  - mutation: `CandidateWriter.RecordListed` without its listed-already guard -> red: `IssueKpiTest` (`TestTheWriterRecordsTheIssueAndListsARecordOnce`: "the writer says that it wrote nothing", "listedAt is the first instant").
  - mutation: `Reconcile.Run` raises the issues of a KPI that no declaration names (nothing declared) -> red: `ReconcileNothingDeclaredTest` ("the reconcile is applied").
- AC 4 (who calls what): mutation: a line naming `closeissue` appended to `Flow/Recompute.cls` in the working tree -> red: `ci/tests/issue-calls.test.sh` ("only Issues.cls names a product issue call: src/OcuDocket/Flow/Recompute.cls"); the file was put back with `git checkout`, and `git status --short` shows no change to it.
- AC 5 (the install): mutation: `AfterInstall.Run` without its `UpdateProduction` call -> red: `ci/install-tier/default.sh` (the STEP lines read `... STEP analysis started|STEP install-commands sent ...`, with no production line).

**Code review mutations (Rule 19; 2026-12-04, on the throwaway stack `ocd-epic-3-cr32`, built from the reviewed working tree and torn down after).** Each mutant was a scratchpad copy loaded into the stack's container, with the change item restarted for a class it runs. The original was loaded back. The working tree was never edited (`cmp` clean against the pre-mutation copies). The patched tree passed first: `ReconcileTest` 4/4 twice (before and after `IssueKpiTest`, so in both orders), `IssueKpiTest` 8/8, `ReconcileNothingDeclaredTest` 1/1 (also with steps `0 1` left on beforehand, which it puts back), `ProductionTest` 3/3 and `AfterInstallTest` 11/11. Tier 1 passed: `issue-calls.test.sh`, `steps.test.sh`, `static-checks.sh`, and `signature.py` against `ci/seams.txt`.
- AC 3 (listed while open):
  - mutation: `Reconcile.ListRecords` reads `state IN ('confirmed')` -> red: `ReconcileTest` ("open: with changed 1", "open: the open warning is listed", "open: the state version moved once more").
- AC 3 (analyzed already, with the race tolerance in place):
  - mutation: the `If 'analyzed` guard dropped, so `Analyze` is called for an analyzed issue -> red: `ReconcileTest.TestAnIssueAnalyzedAlreadyIsNotAnalyzedAgain` ("the next reconcile is applied", "the issue is recorded again"). The tolerance does not absorb it, because the issue was analyzed when it was read. The implement stage's line above still holds.
  - race demonstration: `analyzed` forced to 0 after `IssueOf`, which simulates the minute task starting the analysis inside the window. With the tolerance: green. With the tolerance line removed as well: red at the same two assertions. That is the shape of QA's one-off failure.
- AC 2 (production class unchanged):
  - mutation: `Production.SetItemSettings` also calls `production.SaveToClass()` -> red: `ProductionTest.TestItemSettingsAreSetOnAnItemTheConfigurationHoldsAndNotOtherwise` ("the product's production class is unchanged by the settings written").
- Tier 1: `steps.test.sh`'s new mutant (a concrete issue KPI declaration with no `Step`) and `issue-calls.test.sh`'s new mutant (the recompute calls `Issues).Analyze(`) each go red as built.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The issue KPI pattern (`IssueKpiDeclaration`, with four overridable name methods in `KpiDeclaration`), the generated head cube (`Cubes.MakeHeadCube`, `CubeDeclaration.HeadObject`, `OcuHumidPeriodCube`), the production items (`Queue Issue Analysis` at 1 s through a shipped declaration, `OcuDocket Analysis`, the disabled `OcuDocket Reconciler`), the analysis item (`Product.Analysis`), the product's issue calls (`Product.Issues`), the writer's `RecordIssue` and `RecordListed`, the four-step reconcile (install order 2) and the installer's analysis start and production update are in. The install wait is 2400 s and the install-tier STEP strings carry the new lines.

**Files changed.**
- `src/OcuDocket/Ops/`: `KpiDeclaration`, `CubeDeclaration`, `ProductionItemDeclaration`, `AfterInstall` (changed); `IssueKpiDeclaration`, `OcuHumidPeriodCube`, `QueueIssueAnalysisItem`, `AnalysisItem`, `ReconcilerItem` (new).
- `src/OcuDocket/Product/`: `Cubes`, `Production` (changed); `Issues`, `Analysis` (new).
- `src/OcuDocket/Flow/`: `Recompute` (`BuildCubes`), `CandidateWriter`, `Reconcile` (changed); `Reconciler` (new).
- Tests: `Test/Flow/IssueKpiTest`, `Test/Product/IssueKpiFixture`, `Test/Tier3/Flow/ReconcileTest`, `ci/tests/issue-calls.test.sh` (new); `RecomputeTest`, `ProductionTest`, `AfterInstallTest` (changed).
- `install.sh`, `ci/install-tier/default.sh`, `changes.sh`, `ipm.sh` (STEP lines, item counts, wait).

**Review.** Four layers, 44 findings, grouped by root cause: no high. Patched: the stop message of a failed production update carries its cause; the confirmed-state path of the head cube and of listing is pinned in `ReconcileTest` (two mutants observed red); the running host's interval is read before any update in `IssueKpiTest`; a JSON positive control for the no-tile test; three separate item-count assertions in place of a sum; a mutation line for `MakeHeadCube`'s no-recompile guarantee (observed red). Deferred: the three items in the frontmatter list. Rejected, each with its reason in the Review Triage Log: the rest.

**Follow-up review recommended: true.** Two medium findings were patched in this pass. The unverified risk: the installer's `UpdateProduction` call has no red mutant, and `changes.sh` and `ipm.sh` were not run again after the error-message patch to `AfterInstall` (the patch is on the failure path only).

**Verification.**
- Tier 1 (`issue-calls`, `install-sh`, `kpi-one-reader`, `steps`, `catalogs`, `layers`, `tier-checks`, `install-tier-cli`, `static-checks.sh`, `signature.py` against `ci/seams.txt`, `bash -n ci/install-tier/*.sh`): pass on the final tree.
- Slot A (2026.1): changed classes compile clean; no test ran on it.
- Stack runs on the final tree: `ReconcileTest` 3/3 (the analysis ended `completed` after about 58 s of polling in this run, 34 to 40 s in the implement pass), `IssueKpiTest` 6/6, `AfterInstallTest` all pass; tier 3: 1 class, 3 methods; tier 2: 43 classes, 362 methods; default install tier: 98 PASS, 0 FAIL. The implement pass also ran the other classes of the Verification table and the `--changes`, `--ipm loaded` and `--ipm clean` install tiers before the review patches (all pass).
- Mutations: every line in `## Verification` was observed red.

**Residual risks.** `MakeHeadCube` compiles inside the installer's transaction once step 1 is in `release/steps` (see Design Notes); `ReconcileTest` can take up to its 150 s poll limit because the product's minute task ends the analysis.
