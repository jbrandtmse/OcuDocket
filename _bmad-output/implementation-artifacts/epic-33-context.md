# Epic 33 Context: Release readiness: test timing and CI

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

The release run (Story 30.5) needs one fully green hosted CI run with no flake exceptions, no reruns and no waivers. This epic fixes, at its cause, every timing fragility, flake, CI time-limit gap and install failure that the deferred-work ledger names. None is waived. Stories 33.1 to 33.11 are done. Story 33.12 is the one open story, a fix-forward story. The Planner ruled it under delegation and overrode the fix-forward limit once, for this cause only. Story 33.12's cause: a local tier 3 install (`short-today.test.sh`, head a3b48f33) stopped with "SC_Data.Carrier (carriers.csv) holds 0 rows after the load". Story 33.10's evidence showed what happened: LOAD DATA returned `sqlcode=-219` ("External Language Server required by this query could not be started") on several files, and the loader returned OK with 0 rows. Our row check caught it. A cause in the product install blocks the release (U-241). The epic ends with exactly one more hosted run, `ci-check/epic33-run-3`. Epic 30 plans only after that run is green.

## Stories

- Story 33.1: Take the wall-clock fragility out of the timed tests (done)
- Story 33.2: Close the unfinished-analysis and reconcile flakes in tier 2 (done)
- Story 33.3: Close the install and python-unit flakes (done; split into 33.7)
- Story 33.4: Split tier 2 and re-base the CI time limits (done)
- Story 33.5: Measure the pack list in the real log (done)
- Story 33.6: Find the queued Approve's late answer and make room in the deadline sum (done)
- Story 33.7: Close the python-unit dataset-cache flake and the web job's 500 (done)
- Story 33.8: Fix the delivered-shipment cube check that turned red with the calendar (done)
- Story 33.9: Epic 33 burn-down (done)
- Story 33.10: Fix the first-attempt install failures the epic's hosted run captured (done)
- Story 33.11: Fix the minimum-days cleanup that left an analysis on the hosted run (done)
- Story 33.12: Start the External Language Server before the install's loads, and fail loudly on -219 (open)

## Requirements & Constraints

- **Fixed, not waived (NFR-15).** Each failure is fixed at its cause. Raising a limit, a wait or a retry count on its own is not a fix. If a wait or retry really is the fix, measure its size, and write the basis beside the number by Story 3.5's rule: the CPU, the runs, the head, the max and median, the headroom factor and the rounding.
- **Red first, no weakened asserts (Rule 19).** Show the failure before changing anything. Pin every fix with a test that goes red under a named mutation. Never replace an assert with one that cannot fail.
- **Story 33.12's conditions:**
  1. Show the red first with the External Language Server forced down: -219, 0 rows and an OK status from the loader, and the row check catching it. Record the local conditions at the time (the stacks running, host memory, the server's start time). They are the basis for any wait.
  2. Search hosted run 49233777049's log for -219 if the log is still available. Record the answer either way.
  3. On both install paths, Docker and IPM, the External Language Server is started and answering before the first LOAD DATA.
  4. -219 is a named failure, with a bounded retry whose wait and count are measured and whose basis is written.
  5. 0 rows is never accepted silently. The row check stays.
  6. A failed load's attempt evidence prints the whole error block's count plus at least the first and the last errors. Today it prints only the newest 5.
  7. Nothing beyond this cause enters the story. Anything else becomes a DW entry.
- **Gates and the run-3 contract.** On the final head, local tier 2 (both parts) and tier 3 are green. Then exactly ONE `ci-check/epic33-run-3` runs, with no rerun. A red comes back as a clarification before anything else runs.
- **Settled outcomes: do not reopen.** `Action.OutsideWait` is 4 and `Press.Deadline` is 50 s. DW-682 stays escalated. DW-596, DW-722 and DW-737 belong to Story 30.5.
- **Line caps.** `ci/install-tier/lib.sh` and `ci/tests/package-files.test.sh` are near their 1000-line caps. Split or trim before adding to either.
- **Public text.** Every committed file is public. Use US spelling, include no InterSystems reference source, and write no attack details.

## Technical Decisions

- **One installer, two paths (AD-17).** `module.xml` is the one package. The Docker path loads the pinned IPM release offline, then loads the package in the container's after-start command. The IPM path loads the same package. Both run the same installer, and it is safe to repeat. The installer starts nothing in the production until IPM's own transaction has ended. A fix that runs on only one path is not a fix.
- **Install steps (AD-12).** The installer works in this order:
  1. It runs the declarations.
  2. It loads the dataset, the bill of materials and the recorded sample.
  3. It checks row counts against the dataset's manifest.
  4. It sets the context and the default settings, then compares the figures with `expected/`.
  5. It sends the first recompute and reconcile.
  6. It waits until every candidate is listed.

  A read-only gate counts each file's data rows against the manifest before any write. On a repeat run, the main tables must be either all empty (then the installer loads them) or all at the manifest's counts. Inside IPM, a refused install rolls back the LOAD DATA rows (E-90).
- **The product's loader.** Loading a dataset is one of the two allowed calls to the product that are not REST. It goes through `OcuDocket.Product` (`OcuDocket.Product.Dataset`) to the product's deployed `SC.Core.Util.DataLoader` (`LoadData`, `LoadBOM`). The loader can return status 1 and still leave a table at 0 rows (E-92). That is why our own row check exists. `DataLoader` is a deployed stub, so confirm its behavior on a running instance.
- **Stacks.** Only `ci/stack.sh` starts stacks, at most 4 per machine. `ci/tier.sh` prints disk and memory use before each script. Every `ci/tests/*.test.sh` runs in exactly one CI job.
- **Clock (AD-3).** `OcuDocket.Core.Clock.Now()` is the only read of an instant, and `Ticks()` the only read of a duration. Measure any retry wait through them. `ci/clock.py check` fails on any other read.

## Cross-Story Dependencies

- Story 33.12 builds on Story 33.10:
  - the install-attempt evidence, which 33.12 extends to print the error block's count and its first and last errors;
  - `DatasetZeroRowsTest`, the pin that a load the loader calls OK but that leaves 0 rows fails the install;
  - the disk and memory lines that `ci/tier.sh` prints before each install.
- Hosted run 49233777049's tier 3 failure (`stop-buying.test.sh`, carriers.csv at 0 rows with the disk 95.5% full) may be the same -219 cause. Story 33.12 records whether it is.
- Epic 30's Story 30.5 release run waits for run 3 to be green. That green run must include `demo-tier1`, `approve.test.sh` and the Epic 35 guide specs.
