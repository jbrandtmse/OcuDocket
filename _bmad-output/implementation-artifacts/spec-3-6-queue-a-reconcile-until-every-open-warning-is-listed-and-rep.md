---
title: 'Story 3.6: Queue a reconcile until every open warning is listed, and report the install ready only once the test warning is listed'
type: 'feature'
created: '2026-12-04'
status: 'done'
baseline_revision: 'bf04620269031012261c3e4f8a938ffba41cae57'
baseline_commit: 'bf04620269031012261c3e4f8a938ffba41cae57'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** Story 3.2's reconcile lists a warning only when it runs after the product has ended the warning's analysis, and nothing queues it then. The item `OcuDocket Reconciler` is added disabled and its input does nothing. So a raised warning stays unlisted, and an install that writes a warning waits its 600 s and stops.

**Approach:** Give `OcuDocket Reconciler` a 5-second timer (the product's own `Ens.InboundAdapter`). On each tick it queues one `Reconcile` to the change item while any loaded head object holds an open record with no `listedAt`, and queues nothing otherwise. The installer starts the item beside the analysis item. A tier 2 test pins the timer. A tier 3 script installs a uniquely named copy of the release tree in which the test warning is switched on, and pins that the install reports ready only after the warning is listed.

## Boundaries & Constraints

**Always:**
- **The timer** (`OcuDocket.Flow.Reconciler`, `Ens.BusinessService` with `Parameter ADAPTER = "Ens.InboundAdapter"`):
  - `ClassMethod Pending() As %Boolean`: 1 when any object of `AfterInstall.HeadObjects()` has a row counted by `AfterInstall.CountRows(object, "state = 'open' AND (listedAt IS NULL OR listedAt = '')")` above 0. Every row counts (no `since`), of any kind. A table that cannot be read (-1) counts as none. No head object loaded: 0.
  - `OnProcessInput`: when `Pending()` is 1, `..SendRequestAsync(<ChangesItem's ItemName>, ##class(OcuDocket.Flow.Reconcile).%New())` and return its status. Otherwise it returns `$$$OK` and sends nothing. The reconciler sends the command itself, so each timer header has the source `OcuDocket Reconciler`.
  - It reads no clock, writes no head field, calls no product class or REST path, and builds no cube. Its only effect is the queued command (AD-7, AD-10, AD-27).
- **The item** (`OcuDocket.Ops.ReconcilerItem`, step 0): `PoolSize` 1, `Enabled` 0, and `XData Settings` `[{"target":"Adapter","name":"CallInterval","value":"5"}]`.
- **The install** (`OcuDocket.Ops.AfterInstall`):
  - `StartReconciler(ByRef report)` (label `reconciler`, through the private `StartItem`).
  - A new `ReconcilerMessage` = `OcuDocket was not installed: the reconciler item {item} did not start.`.
  - `Run` calls it after `StartAnalysis` and before `UpdateProduction`, so the timer runs before the install-time commands are sent and while `WaitListed` waits.
  - Nothing else in `Run` changes: `WaitListed` already waits for every open or confirmed row written since the install started.
- **The install wait.** `install.sh`'s default `OCUDOCKET_INSTALL_WAIT` becomes 2460 s: 300 + 60 x 4 item starts + 600 x 2 install-time commands + 600 (`ListedWait`) + 120. `ci/tests/install-sh.test.sh` counts the `..StartItem(` calls and must pass.
- **The test warning is switched on only in a throwaway copy.** `ci/tier3/listed-install.test.sh` writes, into a copy of the tier stack's assembled tree, at run time:
  - step `1` in the copy's `release/steps`;
  - the plug-in `python/ocudocket/warnings/zz_test_warning.py`;
  - the issue KPI declaration and its catalog.
  Nothing of it is committed under `python/` or `src/`, and the repository's `release/steps` keeps `0` (DW-115 untouched). The copy goes in a folder made by `mktemp -d "${TMPDIR:-/tmp}/ocd-listed.XXXXXX"`, with the tree at `<that>/e3tree`, and the stack gets a unique name, `listed$$` (DW-165).
- **Tests pause the timer where it would race them.** A test class that writes an open head record with no `listedAt`, and asserts on reconciles, the candidate cubes, product issues or the change item's queue, stops `OcuDocket Reconciler` for the class. It waits until no timer header (source `OcuDocket Reconciler`) is created, queued or delivered (statuses 1, 2, 3). At the end it starts the item again, only when it ran before. `IssueKpiFixture.Load`/`Unload` do this for every class that uses the fixture.
- Every issue-KPI description is 128 characters or fewer. Any test that deletes product issues deletes their analyses first (the fixture's order). The tier 3 script deletes nothing: its whole stack and volume go.
- Destructive checks and installs run only on throwaway stacks from `ci/stack.sh`. No test runs on slot A.

**Never:**
- No change to `Flow/Reconcile.cls`'s steps, no `closeissue`, no 120 s failure and no withdrawal: those are Story 3.3's.
- No skipping of a tick while an earlier reconcile waits. The AC and AD-7 say every 5 seconds.
- No committed test plug-in, declaration or catalog of the test warning that the package would load. No edit of `release/steps`, `contract/`, `ci/seams.txt`, `src/OcuDocket/BI/**` or any other contended path. No edit of a product class or of the production class: items change only through the configuration.
- No clock read in `Reconciler` or in a test under `src/` (the clock rule). Test windows are counted with `Hang`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Ticks | step 1 on; one `OcuHumidPeriod` record of kind `zz-test-timer`, open, no `listedAt`; no issue KPI loaded | `Pending()` = 1. From the first timer header on, 30 s hold at least 4 and at most 7 `OcuDocket.Flow.Reconcile` headers with source `OcuDocket Reconciler`, and each of them reaches status completed (9) within 20 s. | none |
| Stops | that record then gets a `listedAt` | `Pending()` = 0. After one in-flight tick has settled, 15 s hold no new timer header. | none |
| Not open | records of the kind in the states confirmed, withdrawn, failed and settled, none listed | `Pending()` = 0 and 15 s hold no timer header. | none |
| Nothing loaded | steps `0` only (no head object) | `Pending()` = 0. No header, no error. | none |
| Default install | `ci/install-tier.sh --down` (step 0) | The STEP lines read `changes started`, `analysis started`, `reconciler started`, `production settled`, Recompute applied, Reconcile applied, `listed none declared`. | as today |
| Already running | `AfterInstall.StartReconciler` while the item runs | OK, with `STEP reconciler already running`. | none |
| Install with the test warning | the copy, with steps `0 1` and the test warning switched on | `ci/stack.sh up` exits 0, and `afterInstall` is `passed`. The STEP lines read `changes started`, `analysis started`, `reconciler started`, `production settled`, Recompute applied, Reconcile applied, `listed every candidate is listed`. The record `zz-test-warning__zz-install` is open, with `issueUid` and an instant `listedAt` at or before `/durable/ocudocket/capture-time`, at most 120 s after its `recordCreatedTime`. It has exactly one `SC_Data.Issue` (trigger `OcuZzTestWarning`, uid = `issueUid`, not closed, description of 128 characters or fewer). That issue has exactly one analysis: `completed`, process `OcuDocket Analysis`, empty `workflowId`. The product holds no `ActionScenario` row. | the stack always goes down |
| Record unreadable (DW-176) | an issue of the test KPI whose `impactedObjectId` names no record, then `runissueanalysis` | `OcuDocket Analysis` refuses it: an error entry holds `The record <id> of OcuHumidPeriod cannot be read.`, and the one analysis holds no root-cause text. | refusal logged |

</intent-contract>

## Code Map

- `src/OcuDocket/Flow/Reconciler.cls`: Story 3.2's adapterless stub (L1-12). It becomes the timer.
- `src/OcuDocket/Ops/ReconcilerItem.cls`: `PoolSize` 0, `Enabled` 0, no settings. `Ops/QueueIssueAnalysisItem.cls` is the sibling with an `XData Settings` adapter setting. `Ops/ProductionItemDeclaration.cls` L31-50: `Apply`/`Settings()`. `Product/Production.cls` L12-22 `EnsureItem` puts settings only on a new item. No release holds the 3.2 item, because Epic 3 is not merged.
- `src/OcuDocket/Ops/AfterInstall.cls`:
  - L55-81 `Run`;
  - L114-129 `StartChanges`/`StartKpiReader`/`StartAnalysis` (the siblings of `StartReconciler`);
  - L149-167 the private `StartItem`;
  - L218-227 `HeadObjects()`;
  - L236-270 `WaitListed` (it polls every 5 s: open or confirmed with no `listedAt`, `since` = `InstallStarted()`);
  - L274-288 `CountRows` (-1 when the table cannot be read).
  `Flow/CandidateWriter.cls` L38 already calls `AfterInstall.HeadObjects()`, so Flow → Ops is an existing direction.
- `src/OcuDocket/Flow/Gate.cls` L37-45: the change item's name is `$Parameter("OcuDocket.Ops.ChangesItem","ItemName")`, and Gate sends with `SendRequestAsync`. `Flow/Changes.cls` L18-23 `Admits`: `Reconcile` (`InstallOrder` 2) is admitted before ready.
- `src/OcuDocket/Flow/Reconcile.cls`: unchanged. A reconcile with no issue KPI loaded only builds the candidate cubes.
- `src/OcuDocket/Product/Production.cls` L119-140 `RestartItem`: its first half (disable, wait until no job) becomes `StopItem`. `StartItem` L106-112, `IsItemRunning` L143-148.
- `src/OcuDocket/Product/Analysis.cls` L64-67: the `NoRecordMessage` refusal (DW-176).
- Tests:
  - `src/OcuDocket/Test/Product/IssueKpiFixture.cls`: `Load` L53-65, `Unload` L69-85, `SetImpactedType` L111-116, `PurgeRecords` (it deletes `zz-test-%` uids), and `Record(uid, kind, state)`.
  - `src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls` L282-312: the refusal test to copy for DW-176. Its `ErrorsLogged`, and `RecomputeTest.LogMark()`.
  - `src/OcuDocket/Test/Flow/RecomputeTest.cls`: `OnBeforeAllTests`/`OnAfterAllTests`; `Settle` L254 and `Queued` L330 count every `Reconcile` header after a mark.
  - `src/OcuDocket/Test/Flow/IssueKpiTest.cls` L139-141: asserts the reconciler is disabled (wrong once the install starts it).
  - `src/OcuDocket/Test/Ops/AfterInstallTest.cls` L204-211: the `StartAnalysis` "already running" test to copy.
- `install.sh` L11-17, L28 and L48 (2400). `ci/tests/install-sh.test.sh` L337-362: the sum.
- `ci/install-tier/default.sh` L34 (doc), L72 (the awk alternation `changes|analysis|production|install-commands|listed`) and L73 (the expected STEP string). `ci/install-tier/changes.sh` L244 greps only `changes|install-commands|listed|after-install`, so it needs no change.
- `ci/tier.sh`: it runs every `ci/tier3/*.test.sh` with `OCD_TIER_STACK`, `OCD_TIER_URL` and `OCD_TIER_ROOT`, from the tree's folder, and exports `OCD_STACK_LANE`. `ci/tier2/kpis.test.sh` L1-30 is the script pattern to follow. `ci/stack.sh`: `info` prints `dir=`; `up --from` takes an assembled tree (with no `.env`); a failed install is tried once more. `ci/install-tier/changes.sh` L33-112 writes probes into a tree copy.
- The container: `/durable/ocudocket/log` (STEP lines, read as in `default.sh` L72) and `/durable/ocudocket/capture-time` (ISO 8601 UTC; `docker/before-start.sh` L4-11).
- `RecomputeTest` XData `WarningPlugin` L37-55: the plug-in shape (`STEP`, `KIND`, `detect(tables, context, readings)`, the period's fields). `IssueKpiFixture` XData `CatalogSource`/`DeclarationSource` L24-49: the shape of the catalog and the declaration.
- `.github/workflows/ci.yml` L93 (tier3 `timeout-minutes: 20`). `ci/tests/package-files.test.sh` L277-278 pins tier2 and tier3 at 20. The cap rule is Story 3.5's, in its spec's Design Notes.

## Tasks & Acceptance

**Execution:**
1. `src/OcuDocket/Flow/Reconciler.cls`:
   - Add `Parameter ADAPTER = "Ens.InboundAdapter";`, then `Pending()` and `OnProcessInput`, as the Boundaries say.
   - The class doc states the contract: every `CallInterval` (5 s) it queues one `Reconcile` while an open head record has no `listedAt`.
2. `src/OcuDocket/Ops/ReconcilerItem.cls`: `PoolSize` 1, the `XData Settings` above, `Enabled` 0, and a doc saying that the installer starts it.
3. `src/OcuDocket/Ops/AfterInstall.cls`:
   - Add `ReconcilerMessage` and `StartReconciler`.
   - Call it in `Run` between `StartAnalysis` and `UpdateProduction`.
   - Update the class and `Run` docs (the reconciler item).
4. `src/OcuDocket/Product/Production.cls`:
   - Add `StopItem(name, wait = 30) As %Status`: it disables the item (`EnableConfigItem(name,0,1)`) and waits until it has no job. It refuses an item the configuration does not hold.
   - `RestartItem` calls `StopItem`, then starts the item as now. Its behavior is unchanged.
5. `install.sh`: the default and the header become 2460, and the header names the reconciler item among the four starts (60 x 4).
6. `ci/install-tier/default.sh`: in L34, L72 and L73, add `reconciler` to the alternation, and `STEP reconciler started` after `STEP analysis started`.
7. `src/OcuDocket/Test/Product/IssueKpiFixture.cls`:
   - `LoadHeads()`: the first part of `Load` (save `^OcuDocket.Config`, steps `0 1`, `Installer.RunDeclarations()`). `Load` calls it, and `Unload` undoes both.
   - `PauseReconciler()` and `ResumeReconciler()`, as the Boundaries say. The "was running" flag goes in a process-private global. `Load` pauses and `Unload` resumes.
   - `SetImpactedRecord(issueUid, recordId)`. It shares one private column-update helper with `SetImpactedType`.
8. `src/OcuDocket/Test/Flow/ReconcilerTest.cls` (new, tier 2, stack only; it stops where no install has ended):
   - `OnBeforeAllTests`: `LoadHeads()`, then `AfterInstall.StartReconciler` so the item runs.
   - `OnAfterAllTests`: purge the `zz-test-timer` records, restore the config, and leave the item running.
   - Tests:
     - `TestTheReconcilerItemHasAFiveSecondTimer`: class, `PoolSize` 1, configuration `CallInterval` 5, enabled, running.
     - `TestPendingSeesOnlyAnOpenRecordWithNoListedAt`: the Ticks, Stops and Not open rows, through `Pending()`.
     - `TestTheTimerQueuesAReconcileEveryFiveSecondsUntilTheRecordIsListed`: Ticks, then Stops. Headers are counted by `ID` mark and source. The record is written with `IssueKpiFixture.Record(uid,"zz-test-timer")` and listed with `DataApi.Update`.
     - `TestNoReconcileIsQueuedForARecordThatIsNotOpen`.
   - The Nothing loaded row is a `Pending()` assertion made with `steps` set to `0` inside the test, and restored after.
9. `src/OcuDocket/Test/Flow/IssueKpiTest.cls`: drop "and disabled". Keep the reconciler's presence (once) and its class. Its configuration is `ReconcilerTest`'s.
10. `src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls` (DW-176): add `TestAnIssueWhoseRecordCannotBeReadIsRefusedByTheAnalysis`, a copy of the not-a-head-object test using `SetImpactedRecord(issueUid, "zz-test-warning__zz-missing")`. It matches the exact `NoRecordMessage` text. The fixture already pauses the timer.
11. `src/OcuDocket/Test/Flow/RecomputeTest.cls`: `PauseReconciler()` in `OnBeforeAllTests` (before any record is written), and `ResumeReconciler()` in `OnAfterAllTests`. Then search `src/OcuDocket/Test` and `ci/tier2` for every other class or script that writes head records (`OcuHumidPeriod`, `DataApi.Create`, `IssueKpiFixture.Record`) and apply the pause rule. List each one under Design Notes, with the reason it needed the pause or did not.
12. `src/OcuDocket/Test/Ops/AfterInstallTest.cls`: add `TestAReconcilerThatRunsAlreadyIsNotStartedAgain`, a copy of the analysis sibling.
13. `ci/tier3/listed-install.test.sh` (new; a header like `ci/tier2/kpis.test.sh`'s; `set -u`; pass/fail lines; exits non-zero on a failure; a trap that always runs `ci/stack.sh down --name "$sname"`):
    - Take `dir=` from `ci/stack.sh info --name "$OCD_TIER_STACK"`. Copy it to the unique folder and remove the copy's `.env`.
    - Write the probes:
      - the plug-in: `STEP = "1"`, `KIND = "zz-test-warning"`, and `detect` returns exactly one candidate, `{"subject":"zz-install","source":"zz-test","start":"2026-12-11T09:00:00Z","hours":12,"highest":93,"dataTime":"2026-12-11T05:30:00Z"}`;
      - `src/OcuDocket/Test/Flow/ZzListedKpi.cls`, the issue KPI declaration (step `1`, `zz-test-warning`, `OcuDocket.Ops.OcuHumidPeriodObject`);
      - `src/OcuDocket/Test/Flow/ZzListedCatalog.cls`, prefix `zz-test-warning`, step `1`. Its `.issue.name` and `.issue.counted` are each 128 characters or fewer, and `.issue.text` uses `{subject}` and `{start}`;
      - the line `1` in `release/steps`.
    - Run `ci/stack.sh up --name "$sname" --from <copy>`, and time it.
    - Check every value of the matrix row "Install with the test warning", reading the log, `capture-time` and the tables through `ci/stack.sh session --name "$sname" SC` (or `docker compose exec` in the stack's `dir=`).
    - Print `listed_install_seconds=` and `listed_seconds=` (from `recordCreatedTime` to `listedAt`).
14. `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh`:
    - From the measured local tier 3 minutes (the stack up, the tier 3 classes and the script), work out Story 3.5's cap: `slow` = the measured minutes + 8.25, and the cap = ceil(max(`slow` x 35/24.5, `slow` + 10.5)).
    - Only when the cap is above 20: set tier3's `timeout-minutes` to it, pin it apart from tier2 (which stays at 20), and add the mutant "tier3 back at 20".
    - Record the minutes and the result under Design Notes.

**Fix pack (review pass, apply and verify; no other change):**
- Record `mutation:` lines in `## Verification`, each applied on a throwaway stack or tree copy, observed red, restored byte-identical:
  - `RecomputeTest.OnBeforeAllTests` without `PauseReconciler` -> `RecomputeTest`;
  - `Reconciler.OnProcessInput` without the `Pending()` gate -> `ReconcilerTest` (Not open or Stops);
  - `IssueKpiFixture.ResumeReconciler` without `StartItem` -> `ReconcilerTest` (`TestThePauseNestsAndTheLastResumeStartsTheTimerAgain`);
  - `AfterInstall.StartReconciler` with the label `analysis` -> `AfterInstallTest` (`TestAReconcilerThatRunsAlreadyIsNotStartedAgain`).

**Acceptance Criteria:**
- **The timer.** Given an open head record with no `listedAt` on a stack whose install has ended, when time passes, then `OcuDocket Reconciler` queues a `Reconcile` every 5 seconds (4 to 7 headers in 30 s, each completed by the change item), and it queues none once no open record lacks `listedAt`, nor for a record that is not open (`ReconcilerTest`, tier 2).
- **The install.** Given a copy of the release tree with the test warning switched on, when its install sends the first recompute and reconcile, then the install reports ready only after the warning is listed. The test finds exactly one product issue for the record, one `completed` analysis with no task, and `listedAt` set within 120 s of the record's creation and no later than the capture (`ci/tier3/listed-install.test.sh`, tier 3).
- **Any install.** Given a default install, when the step after the install runs, then the STEP lines show `reconciler started` after `analysis started` (`default.sh`). `ci/tests/install-sh.test.sh` passes with the default 2460, and `AfterInstallTest`'s already-running test passes.
- **DW-176.** Given an issue of the test KPI whose record cannot be read, when the product runs its analysis, then `OcuDocket Analysis` refuses it with the record's message and writes no root cause (`ReconcileTest`, tier 3).
- **Hermetic with the timer on.** Given a stack whose reconciler runs, when `ReconcileTest`, `IssueKpiTest`, `RecomputeTest` and `ReconcilerTest` run, in either order, then each passes, and the reconciler runs again after each class.

### Review Findings

Code review 2026-12-04 (full tier: blind-hunter, edge-case-hunter, verification-gap and acceptance-auditor, plus the reviewer's own pass). 42 raw findings, 12 entries after grouping (high 0, medium 5, low 7), 23 rejected. Each entry: severity; fix-risk; footprint; spec-status.

- [x] [Review][Patch] (medium; fix-risk low, test only; in-story; clear) The DW-176 test and its impacted-type sibling count every analysis of the KPI. Once an issue is moved off its record, the product's minute task raises a second issue for the record, so "the issue has its one analysis" can read 2 [src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls:346] (blind-hunter+edge-case-hunter). Measured on a throwaway stack: within 75 s of `SetImpactedRecord`, the minute task closed the moved issue, raised a new one for the record and started its analysis. Fix: `Analyses(issueUid)` counts only the test's own issue.
- [x] [Review][Patch] (medium; fix-risk low; in-story; clear) Nothing checks that the install left the timer running. `ReconcilerTest` and `AfterInstallTest` start the item before they look, and `IssueKpiTest` dropped its only item-state assertion [src/OcuDocket/Test/Flow/ReconcilerTest.cls:32] (blind-hunter). Fix: `OnBeforeAllTests` records whether the item ran before the class started it, and `TestTheReconcilerItemHasAFiveSecondTimer` asserts it.
- [x] [Review][Patch] (medium; fix-risk low; in-story; clear) AC "Hermetic": "the reconciler runs again after each class" has no automated pin at its call sites. Deleting the resume in `IssueKpiFixture.Unload` or in `RecomputeTest.OnAfterAllTests` leaves every tier green, because `ReconcilerTest` starts the item unconditionally [src/OcuDocket/Test/Product/IssueKpiFixture.cls:163] (verification-gap). Fix: the same assertion. `IssueKpiTest` and `RecomputeTest` sort before `ReconcilerTest` in tier 2, so a missing resume turns it red. Mutation line added.
- [x] [Review][Patch] (low; fix-risk low; in-story; clear) `TestAnItemTheConfigurationDoesNotHoldIsNeitherStoppedNorRestarted` asserts `Count() = 0`, but `Count()` counts `OcuDocket ZzProbe`, not the probed `OcuDocket ZzNoSuchItem`, so the assertion cannot fail [src/OcuDocket/Test/Product/ProductionTest.cls:173] (blind-hunter+edge-case-hunter+verification-gap+acceptance-auditor). Fix: assert that `HasItem("OcuDocket ZzNoSuchItem")` is 0.
- [x] [Review][Patch] (low; fix-risk low; in-story; clear) The install script never shows that the timer queued the reconcile that listed the warning (the Integration AC). It also never measures a timer reconcile with an issue KPI loaded: the "no skipped tick" decision rests on 46 to 169 ms measured with none loaded [ci/tier3/listed-install.test.sh:209] (blind-hunter+acceptance-auditor). Fix: count the timer's Reconcile headers on the install's stack, assert that at least one completed, and print `listed_timer_reconciles=` and `listed_timer_longest_ms=`.
- [x] [Review][Patch] (low; fix-risk low; in-story; clear) Matrix row "Ticks" says each timer reconcile completes within 20 s. The test logs `LongestMilliseconds` but asserts only that all of them completed within 20 s after a 31 s hold [src/OcuDocket/Test/Flow/ReconcilerTest.cls:259] (acceptance-auditor). Fix: assert that the longest creation-to-processed time is at most 20000 ms.
- [x] [Review][Patch] (low; fix-risk low; in-story; clear) The 15 s quiet of `TestNoReconcileIsQueuedForARecordThatIsNotOpen` also passes with a stopped timer, because the test has no control [src/OcuDocket/Test/Flow/ReconcilerTest.cls:275] (verification-gap). Fix: assert that the item runs after the hold.
- [x] [Review][Patch] (low; fix-risk low; in-story; clear) Rule 2: the query for the timer's in-flight headers is written twice, in `IssueKpiFixture.PauseReconciler` (L86) and in `ReconcilerTest.InFlight` (L110) [src/OcuDocket/Test/Product/IssueKpiFixture.cls:86] (reviewer). Fix: one `IssueKpiFixture.TimerInFlight()`, used by both.
- [x] [Review][Defer] (medium; fix-risk med, a shared CI tool that has its own tests and whose output every lane parses; out-of-footprint; clear) `ci/stack.sh up` runs a failed install once more on a new volume and prints nothing when the second attempt passes. So `listed-install.test.sh`, and every tier stack, passes an install whose first attempt failed, and an intermittent failure from the race of the timer, the install-time reconcile and the minute task would ship green [ci/stack.sh:458] (blind-hunter+edge-case-hunter+verification-gap) — deferred: DW-192, routed owner=burndown. A time bound in the script was considered and dropped: `up` may wait up to `OCD_STACK_WAIT` (300 s) for a place under the cap, so no bound tells one install from two without luck. The fix belongs in `ci/stack.sh`: `up` prints `attempt=`, and the script asserts 1.
- [x] [Review][Defer] (low; fix-risk low; in-story; spec-bound) The tier3 cap of 22 is computed from the Mac's `ci/tier.sh 3 --from` time (2.7 min), as Task 14 prescribes. Story 3.5's rule uses the hosted job's minutes, which also count job setup, `npm ci`, the image pull and the release-tree build. tier2's hosted job runs about 1.4 min over its `tier_seconds`; that overhead alone gives 23 by the rule, and tier2's hosted-to-Mac ratio gives about 26 to 27 (inference) [.github/workflows/ci.yml:96] (blind-hunter+reviewer) — deferred: DW-193, wontfix-accepted, reopen_if the first hosted tier3 job with the listed-install script runs over 11.5 min (22 - 10.5) or a tier3 job is cancelled by its cap.
- [x] [Review][Defer] (low; fix-risk low; in-story; weak reason) Rule 2: the STEP-line awk program of `ci/install-tier/default.sh:72` is copied into the install script, and the only reason given is the spec's pointer "read as in default.sh L72" [ci/tier3/listed-install.test.sh:138] (reviewer) — deferred: DW-194, wontfix-accepted, reopen_if a STEP label is in one of the two alternations and not the other.

Rejected (23):
- (low) blind-hunter+edge-case-hunter: the script's failure path outlasts the 22 min cap and prints no FAIL line. The job ends red either way, and only a shorter `ListedWait` would change it.
- (low) blind-hunter: the "only when it ran before" branch of `ResumeReconciler` has no test. No stack reaches a pause with the item stopped after the install, so the test would build a fixture state for a branch nothing exercises.
- (low, spec-bound) edge-case-hunter: a confirmed record with no `listedAt` never ticks. The contract says open only (Design Notes, DW-174).
- (low, spec-bound) edge-case-hunter: a kind with no issue KPI, or an analysis that never ends, ticks forever. "Any kind" is the contract, and the 120 s failure is Story 3.3's.
- (low, spec-bound) edge-case-hunter: the timer has no in-flight guard. The Never list forbids skipping a tick, and this review measured 46 ms again.
- (low) edge-case-hunter: a disabled change item logs an error every 5 s. Only a test restarts the change item, and `RecomputeTest` pauses the timer first.
- (low, spec-bound) edge-case-hunter: a volume that holds Story 3.2's item with pool 0 stops the install. Design Notes: no release holds that item.
- (low) edge-case-hunter: a pause right after an enable sees the item not yet running. Start and Resume wait for the job before they return, and no caller pauses in that window.
- (low) edge-case-hunter+verification-gap: a header left in flight by a crashed run fails every pause after 60 s. It gives a false red, and only on a throwaway stack.
- (false) edge-case-hunter: a tick that sends after the total is counted fails the completion loop. The `Hang 1` after the listing outlasts a tick's millisecond send.
- (low) edge-case-hunter+verification-gap: `ReconcilerTest` assumes no other open unlisted row exists. Only `OcuHumidPeriod` carries the head and every class deletes its own records; a leftover gives a false red, not a false green.
- (low) edge-case-hunter: the script leaves its scratch tree behind. The spec prescribes the folder, and Rule 22 forbids the removal.
- (low) edge-case-hunter: `tar` runs without pipefail. A partial copy fails the install, so the run is red anyway.
- (false) edge-case-hunter: `StepOneDeclarationsTest` writes open records without pausing the timer. Design Notes give its reason: it asserts nothing that a timer reconcile changes.
- (low) verification-gap: `ReconcilerMessage` is untested, as its siblings are. The code passes the right parameter, and a test would need an item that cannot start.
- (low) verification-gap: the probe-length check reads the script's own literals. It is a guard on the test data; the product's 128-character cut is checked on the issue.
- (low) verification-gap: `Completed()` does not filter on the target. The timer has one target, and the AC has its recorded mutations.
- (low) verification-gap: the install's issue and scenario checks have no mutation of their own. One mutation per AC is the rule, and the `WaitListed` mutation stands for the install AC.
- (false) verification-gap: `TestThePauseNests...` relies on the item already running. Its own class's `OnBeforeAllTests` starts it.
- (low, spec-bound) acceptance-auditor: status 9 does not prove the reconcile was applied. The matrix asks for status completed (9).
- (low) acceptance-auditor: the window is counted on header instants, not with `Hang`. Stored instants are data, not a clock read, so AD-3 holds, and the fix would edit the spec.
- (low) acceptance-auditor: the Auto Run Result's counts are stale (5 tests, 2 of 4 runs). The fix would edit the spec's run record; the QA section holds the current counts.
- (low) acceptance-auditor: an install case in tier 3 runs against AD-22's table. The table lists what each tier covers and forbids nothing; the AC and the Design Notes place the case in tier 3.

## Spec Change Log

## Review Triage Log

### 2026-12-04 - Review pass
- verdicts: 32 findings - high 0, medium 5, low 24, false 3, maybe-false 0
- findings:
  - `[low]` `[patch]` Blind: ResumeReconciler drops the result of the 30 s wait and answers OK with the item down - it now returns an error when the item does not run (patched in `IssueKpiFixture`).
  - `[low]` `[reject]` Blind: Unload can resume a pause it does not own - only on a failed Pause inside Load, and no class holds the fixture pause and another pause at once; unlikely, fix adds ownership state.
  - `[low]` `[reject]` Blind: a killed test process leaves the item disabled - the next class that needs the timer starts it (`ReconcilerTest` starts it first, `AfterInstallTest` now too); a fresh stack per tier run.
  - `[medium]` `[reject]` Blind: no in-flight guard on the timer - the contract's Never list forbids skipping a tick, and the measured reconcile is 46 to 169 ms (Design Notes, Implementation record); spec-bound.
  - `[low]` `[reject]` Blind: `IssueKpiTest` no longer asserts the item's shape - the spec's Task 9 moves the configuration to `ReconcilerTest`, which asserts class, pool, `CallInterval` and enabled.
  - `[low]` `[reject]` Blind: the script leaks its scratch tree - the spec prescribes `mktemp -d` under `TMPDIR`, and Rule 22 forbids the removal.
  - `[low]` `[patch]` Blind: a negative listed-seconds value passes - verified: the case pattern let `-` through; the pattern is now digits only (patched in the script).
  - `[false]` `[reject]` Blind: Flow depends on Ops and the doc claims no product class - `Flow/CandidateWriter` already calls `AfterInstall.HeadObjects` (the spec's Code Map); `AfterInstall` is not a product class.
  - `[medium]` `[reject]` Edge: `Pending()` counts every open row of any kind forever - the contract states "any kind, every row" and the Design Notes decide it (AD-6 gives each kind an issue KPI).
  - `[medium]` `[reject]` Edge: no in-flight guard (duplicate of the Blind finding above).
  - `[low]` `[reject]` Edge: a confirmed record with no `listedAt` never ticks - the contract says open only; Design Notes: the lifecycle confirms only listed records.
  - `[low]` `[reject]` Edge: the change item stopped when a tick sends - no path stops it outside tests (`RecomputeTest` pauses the timer first); theoretical.
  - `[low]` `[patch]` Edge: ResumeReconciler status OK with the item down (duplicate of the first row; same patch).
  - `[low]` `[reject]` Edge: a stuck header of the timer fails every later Pause after 60 s - only after a crashed run on a throwaway stack, which the next install replaces.
  - `[false]` `[reject]` Edge: `LoadHeads` runs the declarations twice in `Load` - the spec's Task 7 prescribes `Load` calling `LoadHeads`; the second run adds the fixture's declaration and is idempotent.
  - `[low]` `[reject]` Edge: `Settle` returns without a check after 30 polls - `TestTheTimerQueues...` asserts `InFlight() = 0` after it.
  - `[false]` `[reject]` Edge: a saved record already set when `ReconcilerTest` starts - process-private globals; each class runs in its own session (tier runner and Verification), the same as `Load` before this story.
  - `[low]` `[reject]` Edge: the scratch tree leaks (duplicate; as above).
  - `[low]` `[patch]` Edge: the "stack is gone" check matches by substring and passes when `ls` fails - the script now requires `ls` to succeed and matches the name as a word.
  - `[low]` `[patch]` Edge: negative listed-seconds (duplicate of the Blind row; same patch). The unreadable `recordCreatedTime` format half is `false`: the measured run read it (`listed_seconds=13`).
  - `[low]` `[reject]` Edge: `listedAt` and the capture in the same second - the capture follows the wait and the restart by seconds; theoretical.
  - `[low]` `[reject]` Edge: an early `exit 1` with no `listed_fails=` line - the exit is non-zero, so the tier fails; cosmetic.
  - `[medium]` `[patch]` Gap: nothing asserts that the timer runs again after a Pause and Resume - added `ReconcilerTest.TestThePauseNestsAndTheLastResumeStartsTheTimerAgain` with a mutation line.
  - `[low]` `[patch]` Gap: `RecomputeTest`'s pause has no `mutation:` line - Rule 19 closes it in the pass (Verification, Fix pack).
  - `[medium]` `[patch]` Gap: `TestAReconcilerThatRunsAlreadyIsNotStartedAgain` relies on the item running from earlier state - it now starts the reconciler first; mutation line added.
  - `[low]` `[patch]` Gap: the `Timers(...) = 0` assertions were never shown red against a timer that sends without the gate - mutation line added (Fix pack).
  - `[low]` `[patch]` Gap: the script's down check and the negative seconds (duplicates of the rows above; same patches). The own-literal length check stays: the product's 128 cut is pinned by the install's own `len` check.
  - `[low]` `[reject]` Gap: `TestPendingSees...`'s first assertion depends on other open rows - the class runs on a stack the install left with every row listed, and its fixture purges its own kind.
  - `[low]` `[reject]` Gap: `PauseReconciler` counts a stuck header (duplicate of the Edge row).
  - `[low]` `[reject]` Gap: `OnAfterAllTests` discards the restart status - a failed start fails the next class's own guard.
  - `[low]` `[reject]` Intent: the unreadable-table case (-1) is not exercised by a test - descriptive; `CountRows` returns -1 and the Pending doc states it counts as none; no reachable failure shown.
  - `[low]` `[reject]` Intent: tier 3 sees the timer only through the install reaching `listed every candidate is listed` - the AC pins exactly that; the timer's own headers are pinned in tier 2.

## Design Notes

**Governing ADs:**
- AD-7: a timer queues the reconciler every 5 s while an open candidate has no `listedAt`; the install waits for every candidate to be listed; the saved copy is taken after the wait.
- AD-10: the reconcile is a command to the one change item, with no press.
- AD-8: the items change through the configuration only. `Ens.InboundAdapter` is IRIS's, not a product class.
- AD-12 and AD-17: the installer's steps, items started after the package manager's transaction, the capture after the wait, and `install.sh` holding no logic.
- AD-27: the reconciler writes no head field.
- AD-3: the timer reads no clock.
- AD-6 and AD-19: one issue KPI per kind; a warning's analysis has no task.
- AD-22: tier 2 has no issue flow (the timer test loads no issue KPI); tier 3 has the issue flow (the install case and DW-176).
- Spine Structural Seed L708: `OcuDocket Reconciler` is "the timer that queues the reconcile command".

No AC contradicts an AD.

**Integration ACs (Rule 1/2):**
- The change item `OcuDocket Changes` runs each timer-queued `Reconcile`: its headers reach completed (`ReconcilerTest`).
- In the tier 3 install, the record is listed by a timer reconcile, and `AfterInstall.WaitListed` then reports `listed every candidate is listed`.

**Consumed-by:**
- Story 3.3: a failed or withdrawn record stops the ticks, because they count open records only.
- Epic 7: the storm warning is listed by the timer.
- Epic 9: `OcuCandidate` is a head object, so the timer covers decisions and jobs. A decision's "waiting" is read by `AnalysisEnded`, not by the timer.

**Consumes:**
- Story 3.2: `Reconcile`, `ReconcilerItem`, `IssueKpiFixture`, `AfterInstall.StartItem` and `UpdateProduction`.
- Stories 3.0 and 1.17: `WaitListed`, `ListedWait`, `InstallStarted`, `HeadObjects`, `CountRows`.
- Story 1.12: the gate, the change item and `Admits`.
- Story 1.3: `ci/stack.sh` and `ci/tier.sh`.

**Extend, don't copy (Rule 2):**
- `Pending()` reuses `AfterInstall.HeadObjects` and `CountRows`.
- `StartReconciler` uses the shared private `StartItem`.
- `StopItem` is `RestartItem`'s first half, factored out.
- `LoadHeads` is `Load`'s first half.
- `SetImpactedRecord` shares `SetImpactedType`'s helper.
- The DW-176 test and the already-running test copy their siblings' shape. That is test structure, kept per method as the siblings do.
- The script's catalog, declaration and plug-in are a justified copy of the shapes in `IssueKpiFixture` and `RecomputeTest`. The install needs files on disk before it starts, while those helpers compile at run time inside an installed instance. The copy also keeps the texts at 128 characters or fewer, where the fixture's deliberately exceed it.

**Decided in-stage:**
- **The test warning is switched on in a uniquely named copy of the tier stack's assembled tree**, not by any configuration of what ships. This answers the lead's question. The shipped `release/steps` stays `0`, so DW-115's step 0 checks are untouched. The copy reuses the tier stack's built screen, so there is no second release-tree build.
- **Tier 3 script, not an install-tier case.** The AC says tier 3, and `ci/tier.sh 3` runs every `ci/tier3/*.test.sh` on merge with no workflow edit. The script starts its own stack, because the case is an install.
- **"Ready only after listed" is checked against the capture**: `listedAt` is at or before `capture-time`. The capture follows `WaitListed`, and `ci/stack.sh up` returns only when the install is healthy. A `listedAt` read live could be written by the timer after the restart, so it would not go red without the wait.
- **"Within 2 minutes"** is measured from the record's `recordCreatedTime` (product UTC, as `CountRows`' `since` already treats it) to `listedAt`.
- **Open only, any kind**, as AC 1 and AD-7 word it.
  - A confirmed record with no `listedAt` does not tick. The lifecycle confirms only listed records, and DW-174 is accepted.
  - A record of a kind with no issue KPI ticks without end. AD-6 gives every kind an issue KPI. In the changes tier, the probe head `OcuZzHead` is listed by its own `ZzList` within the install.
- **No skip while a reconcile waits** (literal "every 5 seconds"). The implement stage records the measured duration of a timer reconcile. If it is near 5 s, it raises that as a finding, not a silent change.
- **The reconciler sends to the change item itself** (`SendRequestAsync`), not through `Gate.Queue`. It runs inside the production, the Gate doc names Gate as the sender for code outside it, and the source name lets tests count timer reconciles apart.
- **Start order**: after the analysis item and before `UpdateProduction`, as its siblings are. On a fresh install the timer has nothing to do until the recompute writes a record.
- **The stop message** `ReconcilerMessage` joins the existing family (`AnalysisMessage`, `KpiReaderMessage`) word for word apart from the item.
- **No migration of an item made by Story 3.2.** `EnsureItem` leaves an existing item alone, and no release holds the 3.2 item, because Epic 3 is unmerged. A throwaway stack reloaded from a 3.2 tree stops with `ReconcilerMessage` and is started again on a new volume.
- **A restore** brings back a saved copy in which every open record is listed, because the capture follows the wait. So the timer is idle until the first command after the restore, and AD-17's "no command before the installer's first recompute" holds on a reload.

**Implementation record (2026-12-04):**
- **Measured.** Timer reconcile (no issue KPI loaded): 46 ms and 169 ms from creation to the end of processing, far under the 5 s tick, so no finding on skipping ticks. A 30 s window held 7 headers on the first run and 6 on the second (the range 4 to 7 holds, 7 being its edge: ticks at 0, 5, ... 30 s). The install with the test warning: `listed_install_seconds=75` (59 s in the mutant run and about the same under `ci/tier.sh 3`), `listed_seconds=13` (the record created 18:31:03, listed 18:31:16, captured 18:31:24). `ci/tier.sh 3 --from`: 156 s (`tier_seconds`), 163 s wall, so 2.7 min.
- **Race with the product's minute task (the lead's note).** `OcuDocket Changes` has `PoolSize` 1, so one job runs the change item's queue in order: two reconciles (a timer one and an install-time or Gate one) can never overlap. A tick that finds an earlier reconcile still queued adds one more header, so the queue grows by one header per 5 s only while a reconcile takes longer than 5 s. At 46 to 169 ms it does not. The 3.2 guard still holds: `Reconcile.StartAnalyses` accepts a refused start when `AnalyzedNow` shows the product's minute task started the analysis meanwhile, and that path now runs every 5 s. In the install run the timer, the install-time reconcile and the minute task raced on the same issue and the install ended with exactly one issue and one analysis.
- **Tests that pause the timer (Task 11).** Paused: `RecomputeTest` (writes open `zz-test-%` candidates and counts `Reconcile` headers in `Settle`/`Queued`), `IssueKpiTest` and `Tier3.Flow.ReconcileTest` (through `IssueKpiFixture.Load`/`Unload`: they write open records and assert on issues, analyses and the queue). Not paused, with the reason: `ReconcilerTest` (needs the timer; it counts only its own headers by `ID` mark); `StepOneDeclarationsTest` (writes open `OcuHumidPeriod` records, but asserts only on table rows and `WaitListed`; with no issue KPI loaded a timer reconcile builds cubes and writes no head field); `StepOneShapesTest`, `ConfigTest`, `ContextTest`, `InstallerTest` (no head record: `Config.Record()` is the install record); `DataModelTest` and `DataApiTest` (write a `zz` custom object that is no head object, so `Pending()` never sees it); `ReconcileNothingDeclaredTest` (declares nothing); `ci/tier2/*.test.sh` (no head record); `ci/install-tier/changes.sh` (the probe head `OcuZzHead` is listed by `ZzList` inside the install, and the later `WaitListed` rows assert only on its own result; the case ran green with the timer on); `adapter.sh`, `ipm.sh`, `lib.sh` (no head record written).
- **Fixture pauses nest.** `PauseReconciler` counts pauses in a process-private global and remembers whether the item ran at the first one; only the last `ResumeReconciler` starts it. `Load` resumes if its own pause fails, and `Unload` resumes even when `LoadHeads` never ran.
- **Task 14.** Measured 2.7 min; slow = 2.7 + 8.25 = 10.95; cap = ceil(max(10.95 x 35/24.5, 10.95 + 10.5)) = ceil(max(15.64, 21.45)) = 22. Above 20, so `tier3` is at 22 in `ci.yml`, pinned apart from `tier2` (20) in `package-files.test.sh`, with the mutant "tier3 back at 20 minutes" (red).
- **Fixture description lengths.** `IssueKpiFixture`'s catalog keeps its deliberately long name and title (they exercise the 128 cut); the script's catalog copy keeps both under 128 (59 and 78).
- **Statement for the lead.** Nothing is left incomplete. The DW-176 issue-unreadable half stays declined as above.

**Ledger inbox:**
- DW-176, the record-unreadable half: Task 10 and AC "DW-176".
- Declined DW-176, the issue-unreadable half (wontfix-theoretical). The product builds `IssueAnalysisRequest` from the issue row it has just read. To make that row unreadable, a test would have to delete or re-key a product issue while its analysis is in flight. That orphans the analysis and blocks every later analysis on the instance (platform lead, 2026-12-04). It becomes real only if something other than the product sends `IssueAnalysisRequest` to the item.

**DW-115:** not in this story's inbox, and not affected: no committed file switches step 1 on.

**Platform leads:**
- Analyses are deleted before issues (the fixture).
- Descriptions are 128 characters or fewer (the script asserts it).
- ERROR #20005 is retried by `BuildCubes` (timer reconciles build the head cube).
- `GetKpiValue` is not used.

**Footprint extensions (none contended):**
- `src/OcuDocket/Ops/` (`AfterInstall`, `ReconcilerItem`);
- `src/OcuDocket/Product/Production.cls`;
- `src/OcuDocket/Test/` (`Product`, `Flow`, `Ops`, `Tier3`);
- `install.sh`;
- `ci/install-tier/default.sh`;
- `ci/tier3/` (new);
- `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh` (only if Task 14 raises the cap).

**Residual risk (inference):** a Docker-path install with step 1 on has run only as `--ipm loaded`. The tier 3 script is the first Docker install with step 1 and a warning. If it stops for a reason that is not this story's, the implement stage records it and escalates.

## Verification

Export `TMPDIR` as the session scratchpad. Make folders only with `mktemp -d "$TMPDIR/ocd.XXXXXX"`, and never remove them (Rule 22).

Build each after-tree from the working tree as in Story 3.2: a scratchpad `GIT_INDEX_FILE`, `git add -A`, `git write-tree`, then `bash ci/release-tree.sh "$(mktemp -d "$TMPDIR/ocd-e3-36.XXXXXX")/e3tree" --ref <tree>`. Give each run its own uniquely named folder (DW-165).

Make one stateful call per foreground tool call, with `timeout: 600000`, and send its output to a log in the scratchpad. A run the harness moves to the background is waited for, never restarted.

A stack session runs one class: `Set ^UnitTestRoot="/tmp/ocd-unit"`, `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")`.

**Commands:**
- (loop) Tier 1: `bash ci/tests/install-sh.test.sh`, `bash ci/tests/issue-calls.test.sh`, `bash ci/static-checks.sh`, `python3 -I ci/signature.py print | diff - ci/seams.txt`, `bash ci/tests/tier.test.sh`, `bash ci/tests/steps.test.sh`, `bash -n ci/tier3/listed-install.test.sh ci/install-tier/default.sh` and `bash ci/tier.sh 3 --list` (it lists `ReconcileTest` and `ci/tier3/listed-install.test.sh`, `count=2`). Each exits 0, and the diff prints nothing. Add `bash ci/tests/package-files.test.sh` when Task 14 edits the workflow.
- (loop) Slot A: first `iris_server_info` (`server: "ocudocket-slot-a"`), which must report 2026.1 on port 1960. Then `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of every new or changed class: each compiles clean. No test runs on slot A.
- (loop) Bring up the stack with `bash ci/stack.sh up --name s36 --from "$D" > "$TMPDIR/s36.log" 2>&1; echo rc=$?`. Then run one `ci/stack.sh session --name s36 SC` per class, in this order: `ReconcilerTest` (all pass; record a timer reconcile's duration), `Tier3.Flow.ReconcileTest` (5/5), `IssueKpiTest`, `RecomputeTest`, `AfterInstallTest`, `ProductionTest`, `ReconcileNothingDeclaredTest` (all pass). Then `ReconcileTest`, `IssueKpiTest` and `ReconcilerTest` again, in reverse order (all pass). After each class, `IsItemRunning("OcuDocket Reconciler")` is 1.
- (loop) The script, as `ci/tier.sh` runs it: `(cd "$D" && OCD_STACK_LANE=<lane from s36's project= line> OCD_TIER_STACK=s36 OCD_TIER_URL=<url=> OCD_TIER_ROOT="$D" bash ci/tier3/listed-install.test.sh) > "$TMPDIR/listed.log" 2>&1; echo rc=$?`. It exits 0 with no FAIL, and `ci/stack.sh ls` then lists no `listed*` stack. Record `listed_install_seconds` and `listed_seconds` under Design Notes.
- (loop) Then `bash ci/stack.sh down --name s36`; `ci/stack.sh ls` must list no `s36`.
- (once) `bash ci/tier.sh 2 --from "$D2" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?`: PASS, with methods = the baseline + `ReconcilerTest`'s + 1 (`AfterInstallTest`), and no stack left.
- (once) Install tier, each on its own unique tree, with `rc 0` and `FAIL 0`: `bash ci/install-tier.sh --tree "$D4" --down` (the STEP line with `reconciler started`), `--changes --down` (`$D5`; the timer runs while `OcuZzHead` is unlisted) and `--ipm loaded --down` (`$D6`).
- (once) `bash ci/tests/python-unit.test.sh`, `bash ci/tests/catalogs.test.sh`, `bash ci/tests/layers.test.sh`, `bash ci/tests/tier-checks.test.sh` and `bash ci/tests/install-tier-cli.test.sh`: each passes.

**Shared surfaces:**
- the install STEP lines (`default.sh` and the new script gain `STEP reconciler started`);
- `install.sh`'s default wait (2460);
- the reconciler item's configuration (pool 1, `CallInterval` 5, enabled after the install) and `IssueKpiTest`'s item assertions;
- the change item's queue (timer reconciles with the source `OcuDocket Reconciler`), which `RecomputeTest`'s `Queued`/`Settle` and every reconcile-counting test see;
- `Production.RestartItem` (refactored);
- `IssueKpiFixture.Load`/`Unload` (they now pause and resume the reconciler);
- the tier totals: tier 2 + `ReconcilerTest` + 1; tier 3 + 1 method + 1 script;
- the tier3 job's cap (Task 14).

Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; to be applied on a throwaway stack or a tree copy, observed red, restored byte-identical, and recorded here as `mutation: ... -> red: ...`):**
- AC timer:
  - `ReconcilerItem` `CallInterval` 30 -> `ReconcilerTest` (the count);
  - `Pending` without the `listedAt` condition -> `ReconcilerTest` (Stops);
  - `Pending` with `state IN ('open','confirmed')` -> `ReconcilerTest` (Not open).
- AC install: `AfterInstall.Run` without its `WaitListed` call -> `listed-install.test.sh` (the STEP lines, and `listedAt` after `capture-time`).
- AC any install:
  - `Run` without `StartReconciler` -> `default.sh`;
  - `install.sh` default 2400 -> `install-sh.test.sh`.
- AC DW-176: `Analysis.KindOf` never refuses an unreadable record -> `ReconcileTest` (the new test).
- AC hermetic: `IssueKpiFixture.Load` without `PauseReconciler` -> `ReconcileTest` red (the timer lists or analyzes first). Restore it, then run once more to confirm green.

**Mutation results (Rule 19; each applied on the throwaway stack or a tree copy, observed red, restored byte-identical with `cp` and `cmp`, then the test run green again):**
- mutation: `ReconcilerItem` CallInterval 30 (set on the running item of a throwaway stack, then updated; the shipped source only seeds a new item) -> red: `ReconcilerTest` (interval 5 and the 4-to-7 count: 2 headers).
- mutation: `Pending` without the `listedAt` condition -> red: `ReconcilerTest` (Pending after listing, the Stops rows).
- mutation: `Pending` with `state IN ('open','confirmed')` -> red: `ReconcilerTest` (Not open rows, both tests).
- mutation: `AfterInstall.Run` without its `WaitListed` call -> red: `listed-install.test.sh` (STEP lines without `listed every candidate is listed`, no `listedAt`, no completed analysis, `listed_fails=5`).
- mutation: `AfterInstall.Run` without `StartReconciler` -> red: `ci/install-tier.sh --down` (default.sh's STEP line check).
- mutation: `install.sh` default 2460 -> 2400 -> red: `install-sh.test.sh` ("wait ceiling").
- mutation: `Analysis.KindOf` that never refuses an unreadable record -> red: `Tier3.Flow.ReconcileTest` (`TestAnIssueWhoseRecordCannotBeReadIsRefusedByTheAnalysis`: no refusal logged, no analysis).
- mutation: `IssueKpiFixture.Load` without `PauseReconciler` -> red: `Tier3.Flow.ReconcileTest` (the new test: the issue has no single analysis); restored, then green.
- mutation: `tier3` back at 20 minutes -> red: `package-files.test.sh` ("tier3 timeout: 20").
- mutation: `RecomputeTest.OnBeforeAllTests` without its `PauseReconciler` call (a tree copy loaded into a throwaway stack's `SC`) -> red: `RecomputeTest` (`TestACandidateIsWrittenOpenUpdatedWithdrawnAndNotWrittenAgain`: "one reconcile was queued" failed). It was a race with the 5 s tick, red in 2 of 4 runs (green in the other 2), and is replaced by the state pin of the QA mutation below, red on every run; restored by reloading the working-tree file (never edited; `cmp` against a backup), then green.
- mutation: `Reconciler.OnProcessInput` without the `Pending()` gate (a send on every tick; the item restarted to load it) -> red: `ReconcilerTest` (2 of 5 failed: "15 seconds hold no reconcile of the timer for records that are not open" and "15 seconds after the record is listed, the timer queued no reconcile"); restored byte-identical, then 5/5.
- mutation: `IssueKpiFixture.ResumeReconciler` without its `StartItem` -> red: `ReconcilerTest` (`TestThePauseNestsAndTheLastResumeStartsTheTimerAgain`: "the last resume passes" got "did not run again within 30 seconds", and "the last resume starts the timer again"); restored byte-identical, then 5/5.
- mutation: `AfterInstall.StartReconciler` with the label `analysis` -> red: `AfterInstallTest` (`TestAReconcilerThatRunsAlreadyIsNotStartedAgain`: "and says that it runs already"); restored byte-identical, then 12/12.

**QA pass (2026-12-04, re-run): tightened pins and mutations.** Each mutation was applied on a throwaway stack (`qa36c`, built from a tree of the working tree) or a scratch tree copy, never in the repository's tree (except `install.sh`, restored with `cp` and `cmp`, `git status --short` unchanged), observed red, restored from the working-tree file, and the test run green again. Every test below was written into the tree and run by this pass; nothing of the earlier, discarded pass counts as evidence.

Changed pins (QA):
- `src/OcuDocket/Test/Flow/ReconcilerTest.cls`:
  - The 4-to-7 count no longer depends on when the test reads. It counts the headers whose own `TimeCreated` lies within 30000 ms of the first header's (a hold of 31 s after the first is seen covers the whole window), and adds a gap bound: no two headers less than 4500 ms or more than 9000 ms apart. Measured: gaps 5001 to 5017 ms (first run), 5002 to 5004 ms (second run), 6 headers in the window each time. A slow or fast runner moves only when the test reads, not a header's own instant, and the 4 to 7 range holds a late first read.
  - New `TestNothingLoadedQueuesNothingAndLogsNoError` (matrix row "Nothing loaded"): step 0 alone, an open record with no `listedAt`, `Pending()` 0, no timer header in 12 s and no error, assert, warning or alert of the item in the event log; then a control that the same record ticks once step 1 is on again (the quiet was the missing head object, not a stopped timer).
- `src/OcuDocket/Test/Product/IssueKpiFixture.cls`: new `Paused()` (the number of pauses open in the process).
- `src/OcuDocket/Test/Flow/RecomputeTest.cls`, `src/OcuDocket/Test/Flow/IssueKpiTest.cls`, `src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls`: a `TestTheTimerIsPaused...` method each. It asserts that a pause is open (`Paused() >= 1`) and that the item does not run. The pause is pinned by state, so the mutant goes red on every run and no longer races the 5 s tick.
- `src/OcuDocket/Test/Product/ProductionTest.cls`: `TestAnItemTheConfigurationDoesNotHoldIsNeitherStoppedNorRestarted` (Task 4: `StopItem` refuses an item the configuration does not hold).

Files changed by QA, none new: `Test/Flow/ReconcilerTest.cls`, `Test/Flow/RecomputeTest.cls`, `Test/Flow/IssueKpiTest.cls`, `Test/Tier3/Flow/ReconcileTest.cls`, `Test/Product/IssueKpiFixture.cls`, `Test/Product/ProductionTest.cls` (QA).

- mutation: the item's `CallInterval` 5 -> 10 on the running item (`SetItemSettings` and `UpdateProduction`) -> red: `ReconcilerTest` (`TestTheTimerQueuesAReconcileEveryFiveSecondsUntilTheRecordIsListed`: 3 headers in the window, gaps of 10002 to 10008 ms over the 9000 bound; and `TestTheReconcilerItemHasAFiveSecondTimer`: interval 5 read 10); restored to 5, then 6/6. [AC timer]
- mutation: `Reconciler.Pending` reads the fixed list `["OcuHumidPeriod"]` instead of `HeadObjects()` (class loaded on `qa36c`, item restarted) -> red: `ReconcilerTest` (`TestNothingLoadedQueuesNothingAndLogsNoError`: "not pending" and "12 seconds hold no reconcile" failed; and `TestPendingSeesOnlyAnOpenRecordWithNoListedAt`); restored from the working-tree file, then 6/6. [matrix row Nothing loaded]
- mutation: `Reconciler.OnProcessInput` sends to an item that does not exist when nothing is pending (an error every tick) -> red: `ReconcilerTest` (`TestNothingLoadedQueuesNothingAndLogsNoError`: "the item wrote no error, warning or alert to the event log"; the other five stay green); restored, then 6/6. [the same row, the no-error half]
- mutation: `RecomputeTest.OnBeforeAllTests` without its `PauseReconciler` call -> red in 2 of 2 runs: `RecomputeTest` (`TestTheTimerIsPausedWhileTheClassRuns`: no pause is open and the timer runs; in run 2 the race-based "one reconcile was queued" of `TestACandidateIsWrittenOpenUpdatedWithdrawnAndNotWrittenAgain` failed too). The state pin replaces the race (red in 2 of 4 runs); restored from the working-tree file, then 9/9. [AC hermetic]
- mutation: `IssueKpiFixture.Load` without `PauseReconciler` -> red: `Tier3.Flow.ReconcileTest` (`TestTheTimerIsPausedWhileTheFixtureIsLoaded`, and "the issue has its one analysis" of the DW-176 test) and `IssueKpiTest` (`TestTheTimerIsPausedWhileTheFixtureIsLoaded`); restored, then both green. [AC hermetic, fixture side]
- mutation: the record guard of `Analysis` (`If (result.%SQLCODE < 0) || 'result.%Next()` before the `NoRecordMessage` refusal) replaced by `If 0` (the analysis item restarted to load it) -> red: `Tier3.Flow.ReconcileTest` (`TestAnIssueWhoseRecordCannotBeReadIsRefusedByTheAnalysis`: no refusal in the event log, no single analysis; the open-warning test fails too, because the analysis never ends); restored, item restarted, then 6/6. [AC DW-176]
- mutation: `AfterInstall.Run` without its `WaitListed` call (in the stack's tree copy, which `listed-install.test.sh` copies) -> red: `ci/tier3/listed-install.test.sh` (the STEP lines end without `listed every candidate is listed`, `listedAt` empty, the analysis `running custom bp`; `listed_fails=5`); restored with `cp` and `cmp` against the working-tree file, then rc 0, `listed_fails=0`, `listed_install_seconds=81`, `listed_seconds=24`. [AC install]
- mutation: `AfterInstall.Run` without its `StartReconciler` call (a tree copy `qa36mutc`) -> red: `ci/install-tier.sh --tree <copy> --down` (rc 1, one FAIL: the STEP lines read `changes started|analysis started|production settled|...` with no `reconciler started`); the unmodified tree copy then passes (rc 0, 98 PASS, 0 FAIL). [AC any install]
- mutation: `install.sh` default 2460 -> 2400 -> red: `ci/tests/install-sh.test.sh` ("wait ceiling", rc 1); restored with `cp` and `cmp`, `git status --short` shows no `install.sh`, then rc 0. [AC any install]
- mutation: `AfterInstall.StartReconciler` with the label `analysis` -> red: `AfterInstallTest` (`TestAReconcilerThatRunsAlreadyIsNotStartedAgain`: "and says that it runs already"); restored, then 12/12. [matrix row Already running]
- mutation: `Production.StopItem` answers OK for an item the configuration does not hold -> red: `ProductionTest` (`TestAnItemTheConfigurationDoesNotHoldIsNeitherStoppedNorRestarted`); restored, then 4/4. [Task 4]

QA runs on `qa36c`: `ReconcilerTest` 6/6 (twice, the window held 6 headers with gaps of 5001 to 5017 and 5002 to 5004 ms), `Tier3.Flow.ReconcileTest` 6/6, `IssueKpiTest` 9/9, `RecomputeTest` 9/9, `AfterInstallTest` 12/12, `ProductionTest` 4/4, each with the reconciler running after the class; `listed-install.test.sh` rc 0 (`listed_fails=0`); `ci/install-tier.sh --down` rc 0 (98 PASS); tier 1 (`install-sh`, `issue-calls`, `static-checks`, `signature` diff, `tier`, `steps`, `package-files`, `layers`, `tier-checks`, `bash -n`) rc 0 and `ci/tier.sh 3 --list`: 1 class, 6 methods, 1 script. `mutations_demonstrated=11`.

**Code review pass (2026-12-04).** Patched in review (see Review Findings): `ReconcilerTest` (`RanAtStart`, the 20 s bound, the not-open control, `InFlight` through the fixture), `IssueKpiFixture.TimerInFlight`, `Tier3.Flow.ReconcileTest.Analyses(issueUid)` in both refusal tests, the item check of `ProductionTest`, and the timer-header check of `listed-install.test.sh`. Every run was on a throwaway stack `cr36` (`ci/stack.sh up`, then `reload` from a tree of the patched working tree), which was taken down at the end.
- mutation: `IssueKpiFixture.Unload` without its final `ResumeReconciler` (a scratch copy loaded into `cr36` only; the repository file was never edited, `cmp` equal to the tree's copy) -> red: `ReconcilerTest` run after `IssueKpiTest` (`TestTheReconcilerItemHasAFiveSecondTimer`: "the item ran when the class started, before the class started it", while the other 5 stayed green). `IssueKpiTest` left the item stopped (`IsItemRunning` 0). Restored by loading the working-tree file, then `IssueKpiTest` 9/9 and `ReconcilerTest` 6/6. [AC hermetic, the resume half]
- Runs after the patches: `ProductionTest` 4/4; `ReconcilerTest` 6/6 three times (6 headers in the window, gaps 5001 to 5015, 5002 to 5008 and 5005 to 5011 ms; longest timer reconcile 46, 157 and 44 ms); `IssueKpiTest` 9/9; `Tier3.Flow.ReconcileTest` 6/6; the reconciler running after each class. `listed-install.test.sh` (as `ci/tier.sh` runs it, `cr36` as the tier stack): rc 0, `listed_fails=0`, `listed_install_seconds=80`, `listed_seconds=18`, `listed_timer_reconciles=4`, `listed_timer_longest_ms=65`. A timer reconcile with an issue KPI loaded therefore took at most 65 ms, far under the 5 s tick. Tier 1: `install-sh`, `package-files`, `static-checks`, the `signature` diff, `tier`, `bash -n` rc 0; `ci/tier.sh 3 --list` count=2.
- Measured (DW-176 test flake): on `cr36`, 75 s after `SetImpactedRecord` the product's minute task had closed the moved issue, raised a new issue for the record and started its analysis (`running custom bp`).


## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `OcuDocket Reconciler` is a 5-second timer (`Ens.InboundAdapter`): each tick queues one `Reconcile` to the change item while a loaded head object holds an open record with no `listedAt`, and nothing otherwise. The installer starts it after the analysis item (`StartReconciler`, `ReconcilerMessage`), and `install.sh` waits 2460 s by default. A tier 2 class pins the timer. A tier 3 script installs a throwaway copy with the test warning switched on and pins that the install reports ready only after it is listed. DW-176 (record unreadable) is pinned in tier 3. Tier 3's cap in the workflow is 22 minutes.

**Files changed.**
- `src/OcuDocket/Flow/Reconciler.cls`: the timer (`Pending`, `OnProcessInput`).
- `src/OcuDocket/Ops/ReconcilerItem.cls`: pool 1, `CallInterval` 5.
- `src/OcuDocket/Ops/AfterInstall.cls`: `ReconcilerMessage`, `StartReconciler`, called in `Run`.
- `src/OcuDocket/Product/Production.cls`: `StopItem`, factored out of `RestartItem`.
- `install.sh`, `ci/install-tier/default.sh`: the 2460 s default and the `reconciler started` STEP line.
- `src/OcuDocket/Test/Product/IssueKpiFixture.cls`: `LoadHeads`, `UnloadHeads`, nesting `PauseReconciler`/`ResumeReconciler`, `SetImpactedRecord`.
- `src/OcuDocket/Test/Flow/ReconcilerTest.cls` (new, 5 tests), `IssueKpiTest.cls`, `RecomputeTest.cls`, `Ops/AfterInstallTest.cls`, `Tier3/Flow/ReconcileTest.cls`: the tests.
- `ci/tier3/listed-install.test.sh` (new): the install case.
- `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh`: tier 3 cap 22 and its mutant.

**Review.** 32 findings from four layers (high 0, medium 5, low 24, false 3). Patches applied (10 rows, 6 root causes: 2 medium, 4 low):
- `ResumeReconciler` returns an error when the item does not run again.
- A test that the pause nests and the last resume starts the timer (medium).
- `TestAReconcilerThatRunsAlreadyIsNotStartedAgain` starts the item first (medium).
- The script's listed-seconds pattern is digits only (low), and its stack-gone check anchors the name and requires `ls` to succeed (low).
- Four mutation lines recorded (RecomputeTest pause, the Pending gate, ResumeReconciler, StartReconciler label) (low).

Deferred: none. Rejected (22 rows): spec-bound (no tick skipping, any kind, open only, the Task 9 move of the item's assertions, the double `RunDeclarations` in `Load`), theoretical (a killed process, a stuck header, a stopped change item, a same-second capture), a scratch-folder removal that Rule 22 forbids, and three `false` claims; each reason is in the Review Triage Log.

**Follow-up review recommended: true.** Two medium entries were patched. The unverified risk: the timer tests count 4 to 7 headers in 30 s (7 was measured at the edge) and `RecomputeTest`'s pause mutation is red in only 2 of 4 runs (a race with the tick), so a slow hosted runner could flake either.

**Verification.** After the patches: tier 1 (install-sh, issue-calls, static-checks, seams diff, tier, steps, package-files, `bash -n`, `tier.sh 3 --list` count=2) all rc 0. Slot A: the changed classes compile clean. On a throwaway stack: `ReconcilerTest` 5, `ReconcileTest` 5, `IssueKpiTest` 8, `RecomputeTest` 8, `AfterInstallTest` 12, `ProductionTest` 3 and `ReconcileNothingDeclaredTest` 1 all pass, and again in reverse order; the reconciler runs after each class. `listed-install.test.sh`: rc 0, `listed_fails=0`, `listed_install_seconds=70`, `listed_seconds=10`. `ci/tier.sh 2`: PASS (45 classes, 372 methods, 3 scripts). Install tier `--down` (98 PASS), `--changes --down` (34 PASS) and `--ipm loaded --down` (21 PASS), and the five tier-1 scripts (python-unit, catalogs, layers, tier-checks, install-tier-cli): all rc 0, no FAIL. No stack is left.

**Residual risks.** The flake risks above; the 22-minute cap rests on local timings; a Story 3.2 item would need a new volume. A verification agent removed one empty scratchpad file with a `$` in the path (a Rule 22 slip, no other effect).
