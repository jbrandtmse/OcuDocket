# Epic 3 Context: Warnings raised and withdrawn as the product's own issues

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Epic 3 builds the issue seam for a warning. A warning that OcuDocket detects becomes a product issue, raised by the product's own KPI and analyzed by the product. It is listed once that analysis ends, and withdrawn through the documented close call when its condition passes, leaving nothing behind. A candidate is raised only once between restores. The epic owns the one recompute, the candidate writer, the issue-raising KPI pattern, the reconciler and its timer, the analysis item with no task, the queue's poll interval, and the one class that turns a head record into the shared warning shape. Epic 7 (the storm warning) and Epic 9 (decisions and jobs on `OcuCandidate`) build directly on it, so every part must work for any object that carries the head.

## Stories

- Story 3.0: Epic 2 deferred cleanup
- Story 3.4: Epic 2 deferred cleanup, part 2: a stale Python process is refused, and a repeat in the same process is not
- Story 3.1: Recompute every loaded warning in the change item and write its candidates
- Story 3.2: Raise a warning's issue through the product's KPI and list it
- Story 3.6: Queue a reconcile until every open warning is listed, and report the install ready only once the test warning is listed
- Story 3.3: Withdraw or fail a warning's issue cleanly
- Story 3.7: Serve a warning's head record in the shared shape
- Story 3.5: Epic 2 deferred cleanup, part 3: small engine fixes, the CI time limits and the records of the hosted runs

## Requirements & Constraints

- **Raised once between restores:** a candidate whose condition no longer holds leaves nothing waiting in the product (no open issue, analysis, workflow task or waiting process). A settled, withdrawn or failed candidate is never written or raised again before a restore, even if `detect` returns its subject again.
- **Failure:** an open candidate whose issue the product has not made ready 120 s after `runissueanalysis`, or whose issue the product failed or closed, becomes failed with cause `product`, through the writer, and is not raised again. A failed record stays visible until a restore, and is served as it stood when it failed (state, cause, no rows).
- **Install readiness (built):** the install reports ready only after the test warning is listed, and stops, naming the check, when a candidate of this install is failed; the after-install wait judges only rows written since this install started.
- **Documented calls only:** the issue flow uses `kpiissues`, `runissueanalysis` and `closeissue` and nothing else. No issue is created through the data API; no product task or service class is called; the product's production class and core package are never edited, and items and settings change only through the production's configuration.
- **Text limits:** issue and analysis text come from catalogs through the renderer, cut to 128, 64 and 512 characters; clock times are UTC and say so. An issue KPI description over 128 characters makes `kpiissues` silently create no issue, so a test must fail on a longer one.
- **Tests:** tier 1 for pure rules; tier 2 for writer and shape behavior (the shape validated against the warning part of `contract/humidity.json`); tier 3 on merge for the issue chain and the clean withdrawal. The test warning plug-in is never committed where the package would load it; only test configuration or a throwaway copy switches it on, and `release/steps` stays `0`. Destructive and install-level cases run only on throwaway stacks from `ci/stack.sh`, never slot A. Tests that remove issues remove the issue KPI definition first, then analyses, then issues, then records. No clock read in tests under `src/`; count windows with `Hang`.

## Technical Decisions

- **Head and states:** head objects (`OcuHumidPeriod` now, `OcuCandidate` from Epic 9) start with `uid`, `kind`, `subject`, `state`, `issueUid`, `listedAt`. States: open, settled, confirmed, withdrawn, failed; a failed record carries `cause` (`action` or `product`). `OcuDocket.Flow.CandidateWriter` is the only writer of state, `issueUid` and `listedAt`, always through the data API in `OcuDocket.Product`. The reconciler asks the writer; it never writes a head field itself.
- **Reconcile as built:** `OcuDocket.Flow.Reconcile` is a command with no press record or log entry, sent at install after the recompute. It builds the candidate cubes, calls `kpiissues` per issue KPI, calls `runissueanalysis` only for an issue with no analysis yet, records `issueUid`, and sets `listedAt` when `Product.Issues.AnalysisEnded` says the latest analysis is `completed`. `changed` is 1 only when a `listedAt` was written; the first error fails the command and earlier writes stay. It is the only caller of the three issue calls and the only builder of the candidate cubes.
- **Withdrawal order (Story 3.3):** `closeissue` for each withdrawn candidate, in parallel, first in the reconcile, before the cube build. If the cube is rebuilt first, the product closes a waiting issue itself and leaves the analysis, task and waiting process behind; `closeissue` on a waiting issue cleans all three (about 5 s). `Product.Issues` gains `Close`; the writer gains the failed state. Choosing among a record's issues goes by status, not row ID.
- **120 s count (ruled, open to owner veto):** counted from the product analysis record's creation time against `Clock.Now`, read only through `OcuDocket.Core.Clock`. The rejected alternative (storing OcuDocket's own analysis-start time) is the reversal if vetoed.
- **Timer (built):** `OcuDocket.Flow.Reconciler` (item `OcuDocket Reconciler`, `CallInterval` 5) queues one `Reconcile` per tick while any head object holds an open row with no `listedAt`, and nothing otherwise; it reads no clock, writes nothing, calls no product. `OcuDocket.Ops.AfterInstall` starts it after the analysis item. A test class that writes an open unlisted record and asserts on reconciles, cubes, issues or the change queue must pause the reconciler for the class (`IssueKpiFixture` does this).
- **Analysis item:** `OcuDocket.Product.Analysis` binds to the analysis record the product created, reads issue and record by SQL, writes only the 512-character root cause, copies the issue's severity, and ends with no options and no workflow task. Epic 9 adds the decision half and extends `AnalysisEnded` to "waiting".
- **Issue KPI pattern:** a kind's declaration extends `OcuDocket.Ops.IssueKpiDeclaration` and sets only `Step`, `KindId` and `HeadObject`; the pattern fixes the KPI name, the head cube in `OcuDocket.BI`, the count of open and confirmed records, and the catalog keys `<kind>.issue.name`, `.counted`, `.text`. It has no tile.
- **Shape class (Story 3.7):** one class turns any head record into the warning part of the shared shape: the head; facts as figures with display text and raw value, with their notes; source and data time as clock-time fields; the assumption note; the optional soft goods block, absent when nothing provides it. All text from catalogs through the renderer. No other class builds this shape; the Humidity area, the strip and a settled decision's copy all use it. It has no consumer inside Epic 3 (the first is Story 7.2).
- **Layers:** commands extend `OcuDocket.Flow.Command` and run in `OcuDocket Changes`; product calls live only in `OcuDocket.Product`; only `Product.Issues` names the issue REST paths; Python only behind `OcuDocket.Rules`. Text naming `SC.Data.*` is allowed only under `BI/`, `Product/` and `Test/Product/`. Epic 3 adds nothing to `contract/`, and no source file goes under `src/OcuDocket/BI/`.

## Cross-Story Dependencies

- Done: 3.0, 3.4, 3.1, 3.2, 3.6 and 3.5. Next: 3.3 (needs a listed warning to withdraw, and the running timer), then 3.7 (needs 3.3's failed state to serve a failed record as it stood).
- Story 3.3 owns DW-175 (an analysis ending other than `completed` leaves its record unlisted; `IssueOf` takes the newest issue by row ID and can bind a product-closed issue) and DW-181 (a reconcile that fails after writing a `listedAt` never moves the state version; decide whether a failed command that wrote what a reader sees moves the version). DW-174 (issue recording covers open records only, not confirmed) stays accepted for now.
- Built on Epic 4 (merged): `KpiDeclaration`, `Product.Kpis`, the KPI gate and reader items. Built on Epics 1 and 2: the change item, the command base's install-time mark, the state version, `SavedCopy.IsReady()`, the after-install wait, the bridge, the product adapter, `OcuHumidPeriod` and the warning part in `humidity.json`.
- Downstream: Epic 7 writes real humid periods through this seam with a storm-warning issue KPI and is the shape class's first consumer (its text still names the shape class as Story 3.3's; it is now 3.7's). Epic 9 reuses the writer, reconciler and issue KPI pattern for `OcuCandidate` and extends the shape class. Two withdrawals in one reconcile are confirmed in a later epic on a running instance.
