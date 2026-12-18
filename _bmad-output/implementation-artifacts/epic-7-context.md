# Epic 7 Context: Task 3, humidity alerts and the storm warning

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Contest task 3 asks OcuDocket to take in humidity data from a weather source and raise an issue when humidity is high. OcuDocket reads the US National Weather Service in Embedded Python inside a service of the product's production. A storm warning module finds each humid period by one stated rule, and the product's own KPI raises one issue per period, served as the storm warning with its source and time. A recorded sample, loaded at install and back after every reset, makes task 3 work with no network. Every feature story (7.0 to 7.8) is done: the recorded warning is raised and listed at install, live humidity arrives, the tile shows it, and task check 3 and its README part match `expected/`. What remains is the burn-down (7.9): two texts on the demo's screens that break the epic's own rules, and four unverified defects in the warning pipeline, each measured and then fixed or closed.

## Stories

- Story 7.0: Epic 3 deferred cleanup: the reconcile's edge paths (done)
- Story 7.6: The storm warning module, and the rule for a humid period under way (done)
- Story 7.7: Gap-fill: install-tier lanes, a second-attempt install, and the tier 3 cap (done)
- Story 7.8: The weather service reader, the recording tool and the sample's seed declaration (done)
- Story 7.1: Record the weather sample, and fix its values and the rule for a humid period under way (done)
- Story 7.2: Raise the recorded storm warning as the product's issue (done)
- Story 7.3: Take in live humidity through the weather service, without ever breaking the screen (done)
- Story 7.4: Show humidity on its tile with its source and time, live, stale or recorded (done)
- Story 7.5: Check task 3 from guide step 7, and describe it in the README (done)
- Story 7.9: Epic 7 burn-down

## Requirements & Constraints

- **Issue text (DW-316).** The storm warning's analysis text in the product shows the source's display name ("Recorded sample" or "Weather source") and a formatted date and time, never the raw source id or an ISO instant. Text written to product records gives a clock time in UTC and says so, and is cut to the product's field sizes (128, 64, 512 characters).
- **No "now" over recorded data (DW-327).** Task check 3's compared column must not be headed "Now" over the recorded sample's figures; the other task checks keep their heading. Recorded data is never read as live, and no text calls recorded data "today", "tomorrow" or "now".
- **Measure before fixing.** DW-315 (two open product issues for the recorded warning after the tier baseline on a restored stack), DW-277 (a humidity KPI read during a recompute's full cube build may answer no value, so the tile says the source has not answered), DW-218 (a repeat install stopped by an earlier-life warning the reconciler failed during the wait) and DW-219 (an IPM upgrade with changed Python files leaves the instance not ready) are each measured on a throwaway stack. A real one gets a red-first test and a fix; one that does not reproduce is closed in the ledger with the measurement and a `reopen_if` probe.
- **Recorded versus live.** The recorded warning is never withdrawn and is listed again at once after a reset; live readings never replace it. With the network cut, every part of the screen loads.
- **Privacy and sources.** User-Agents stay generic; no automated test or CI job calls the real weather service.
- **Public text.** Plain words, US spelling, no product source quoted (cite a product class by name). `README.md` is never edited.

## Technical Decisions

- **Text.** Every sentence and displayed figure or date comes from a catalog under `OcuDocket.Text` through the one renderer and formatter; storm warning text is in `OcuDocket.Text.StormWarning` (prefix `storm-warning`). The screen's fixed strings are generated from the same catalogs; the screen never formats or parses, and has no string outside the catalog. Tests pin word for word only Fixed strings.
- **Reconciler.** The only code calling `kpiissues`, `runissueanalysis` or `closeissue`, and the only builder of candidate cubes. It sets `listedAt` once, gives the product 120 seconds, and marks a candidate failed (cause `product`) without raising it again. The install's wait stops on any candidate written since the earliest install not yet followed by a passing step that is failed.
- **Candidate life.** The candidate writer is the only writer of candidate records; failed, settled and withdrawn records are never rewritten before a restore.
- **Ready and Python.** `SavedCopy.IsReady()` is the one ready check (the marker on Docker; the passing after-install record on IPM). `Rules.Bridge` refuses a stale Python process by digest; `ci/stack.sh reload` is the only way new code reaches an instance with a saved copy.
- **Cubes and KPI reads.** `Cubes.Build` is one full cube build in every recompute; KPI reads go through the read-only production item to `Product.Kpis`, using only documented KPI calls. A fix for DW-277 goes in the read or the build.
- **Clock.** `OcuDocket.Core.Clock.Now()` is the one clock read (`ci/clock.py check`).
- **Tier stacks.** Only `ci/stack.sh` starts instances (cap 4). Tests never delete the sample, the recorded record or its issue, never store a `recorded-sample` forecast row, and purge only `weather-source` issues and records, analyses first. Tier 2 is `OcuDocket.Test.<Layer>.<Name>Test`; tier 3 covers the issue flow and resets; `ci/storm-checks.sh` holds the shared record, listing and issue checks.

## UX & Interaction Patterns

- Task checks share one table (head row, then each check with the README's answer and the figure beside it, then its mark). DW-327's fix is a per-check column label for task check 3, with the "recorded" pill and the sample's source line kept above the rows; tasks 1, 2 and 4 keep "Now".
- Clock times show through the screen's one helper as an absolute date and time; nothing shows a length of time counted from now.

## Cross-Story Dependencies

- Story 7.9 changes code built by 7.2 (issue text), 7.5 and Epic 4's shared task-check table (column heading), 7.4 (the humidity KPI read), and Epic 3's reconcile and install wait plus Story 3.4's bridge digest (DW-218, DW-219).
- Not in 7.9: DW-291 (the tile says live, stale or recorded in words with its time, a test for each; the weather install stop message follows the public-text rules) stays routed to Story 7.4, pending the next integrate-forward. DW-259 (no retention for feed events and live readings) is with the owner.
- Later epics: Epic 11 shows the warning in the strip, Epic 18's demo host never runs the recording fetch, Epic 20 counts the feed's outcomes, and Epic 27 adds the soft goods figure without editing step 1 files.
