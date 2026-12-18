# Epic 30 Context: Release: the README, the rehearsal and the listing

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Ship the entry on time from a tested tree: a README that installs as written, a release run that is fully green on its own merits (no waivers), the IPM package published, and a release procedure that walks the owner through every step only the owner may take. Story 30.5 Part A is done and reviewed, but its one hosted release run went red: a production update in the after-install test was refused because a job did not stop within the update's 10 s (DW-341, the third hosted occurrence). A flake that failed two or more hosted runs is fixed, never waived, so Story 30.23 makes the install's production update wait out a busy job. 30.5 then resumes with a new release run and Part B. The jury needs the entry to work on the first try, including on a loaded machine.

## Stories

- Story 30.23: Make the after-install production update try again when the production refuses it (next)
- Story 30.5: Release: freeze, publish the IPM package, write the release notes and go public (Part A done; Part B after a green release run; Part C after the owner's acts)
- Stories 30.1-30.4 and 30.6-30.22: README parts and checks, rehearsals, newcomer timing, wording and screen fixes, the tested-on part, the two-minute README, the install waits' basis, the minimum-days cleanup, the Planner's last rulings (done)

## Requirements & Constraints

**Story 30.23 (DW-341):**
- When the production refuses an update with `ErrJobNotStopped` (`$$$EnsErrJobNotStopped`: a job did not stop within the update's own timeout), `AfterInstall.UpdateProduction` tries it again, one second apart, inside a bounded wait whose bound is `UpdateWait`, and passes as soon as an update passes. This is the same pattern `StartItem` already uses for refused updates inside `ChangesWait`.
- If no update passes within the bound, it fails with the existing `UpdateMessage`, naming the production's last answer and how many updates were refused, and the report says it waited (in the form of StartItem's "waited <s> s: the production refused <n> update(s)" line).
- A refusal of any other kind is not tried again: it fails at once, as it does today.
- Red first: a test forces a refusal (a busy job that does not stop within the update's timeout; the busy-service fixture `Busy`/`Unbusy` in `AfterInstallTest` already does this for StartItem) and fails on the current code, then passes. `TestTheProductionIsUpdatedWhenAnItemSettingChangedAndNotOtherwise` and every caller of `UpdateProduction` (`AfterInstall.Run` included, and `InstallerTest`'s order check) keep passing.
- **Install ceiling:** install.sh's 4,402 s (since Story 30.23, U-287; was 4,180 s) is an exact sum whose term for Run's production update is 302 s ((ProductionUpdateRetries + 1) x (60 + 2 x ProductionUpdateTimeout) + ProductionUpdateRetries; was one `UpdateWait`, 80 s), and `ci/tests/install-sh.test.sh` recomputes it from the parameters and the count of `..UpdateProduction(` calls. A retry loop bounded by the clock can overrun its bound by the update in flight when the bound ends (StartItem's doc works this out for its own wait). The terms must still hold, or the sum, install.sh's header, the `UpdateWait` and `ChangesWait` doc comments and the budget table in `docs/architecture.md` follow together, with their basis. The `UpdateWait` doc's "no method reads it" stops being true.
- Its hosted proof is 30.5's next release run. The fix must not be a longer timeout alone.

**Story 30.5, what is left:**
- **A new hosted release run.** Run 50121572341 is spent and red. Green before the red: release-tree, static-checks, install, install-readme (x64 and arm64), install-refusals, ipm-install, demo-tier1. Disk peaked at 93%. There is no hosted run until the orchestrator and Planner answer (cost gate: about 418 x64 minutes plus 8 arm minutes per run). The run is on a new `ci-check/` branch, with all 13 jobs fully green and no waivers. Report a disk reading of 96% or more. Any red stops the run and goes to the orchestrator with a diagnosis, with no rerun.
- **What to watch on that run:** DW-341 (tier 2 and install-probes `--repeat`), DW-774 (it reopens on any recurrence), DW-775, DW-776, DW-799, DW-800, DW-596, DW-722, DW-773, DW-826. Also record the Epic 33 retro's A-10 items.
- **Part B (after green):** commit the run's two `install-readme` records under `docs/rehearsal/<id>/`, with their sha256 pinned. Add the release-run sentence to `docs/details/41-tested-on.md`, pinned in `ci/tests/tested-on.test.sh`, which refuses an id without its folder. Name x64 and arm64 together only once both are green. In `docs/release/procedure.md` step 3, record the run id, its date, the 13 job results and the disk reading.
- **Part C (after the owner's acts; the lead re-plans it or splits it out):** the published-package IPM test on a clean container (DW-751-753, DW-765-767 and DW-783 on one install; IPM has no reset), the absolute main-branch link checks (`30-api.md`'s link to the bundle included), and DW-788's IPM and Online Demo bonus rows, placed word for word and removed from `NOT_YET_PLACED`.
- **Owner steps** are prepared only: push to main, tag `v1.0.0`, GitHub release, IPM and Open Exchange publication, the demo gate, the listing, the contest application, the visibility flip. No script pushes, tags, publishes or changes a remote.
- **Dates:** feature freeze Thursday, December 17, 2026, 8 PM Pacific (04:00Z). Steps not complete at the freeze are cut. The public release is the owner's call. Code freeze is Sunday, December 20, 11:59 PM Eastern.
- **Public text:** US English; no other entry named; never "only" or "first"; no Undo; no model; no ledger ids or story numbers in public documents; no machine paths, secrets or reference source. Every figure sits behind an `expected/` marker.

## Technical Decisions

- **Main is the release tree.** `ci/release-commit.sh` builds main's commit from it, force-adding the bundle and `web/dist/` (DW-36 chose `git add -f`), and writes only `refs/release/candidate`. The build branch keeps both ignored, and `release/steps` stays `0` there (AD-23). The release list `0 1 2a health-view 3 soft-goods back-test` reaches only the release tree. `ci.yml` runs on `ci-check/**` and on demand, not on main. Main shows release commits only; `--onto` against `--orphan` is the owner's choice (U-285).
- **Release run shape:** 13 jobs, among them `install-readme` on `ubuntu-24.04` and on `ubuntu-24.04-arm`, both installing the release list. `--tableau` is off the hosted run (DW-851, U-286; DW-528 is post-contest). The step-0 install-tier gap is accepted (U-284).
- **Before publishing:** `ci/public-check.sh` checks the tree and the history. The history finding (25 machine-path lines in `docs/handoff/` already on main) is the owner's decision at procedure step 12 (DW-575). The terms scan holds hits for the Planner to rule on (U-283).
- **Install waits:** a container wait of 4,402 s (Story 30.23, U-287), a Superset wait of 600 s, and 280 s for each item start. Every wait has a measured basis. Never cap tests on Docker.

## Cross-Story Dependencies

- 30.23 runs first. 30.5 cannot take its next hosted run until 30.23 is merged to the feature head and the orchestrator gives a GO. That run is the hosted proof for 30.23 (DW-341), 30.21 (DW-774) and 30.22.
- 30.5 Part B depends on the green run. Part C depends on the owner publishing the IPM package, pushing main and lifting the gate.

**Story 30.23, amended after this compile (lead, 2026-12-17):** the Contest Planner's ruling A sets four requirements that supersede "bounded by UpdateWait": retry only `<Ens>ErrJobNotStopped` (any other error returns at once); a stated bound with its basis (for example a longer UpdateProduction timeout plus at most 2 retries, about 60 s in all), checked against every pin naming these waits; a red-first test that forces the stop error through a stand-in, then the item still updates when its setting changed and not otherwise; one log line per retry. Then ONE new full hosted run (approved), on a new branch; no reruns.
