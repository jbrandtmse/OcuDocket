---
title: 'Story 30.23: Make the after-install production update try again when the production refuses it'
type: 'bugfix'
created: '2026-12-17'
status: 'done'
baseline_revision: 'd927e13f5c6fd18422fc63ad73f8defa1372fecc'
baseline_commit: 'd927e13f5c6fd18422fc63ad73f8defa1372fecc'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** `AfterInstall.UpdateProduction` makes one production update with the director's default 10 s stop wait. When a job is busy past it, the director answers `<Ens>ErrJobNotStopped`, and the install step fails with no second try. This happened on three hosted runs (DW-341): 49059595246, 49128825016 and release run 50121572341 (`AfterInstallTest:TestTheProductionIsUpdatedWhenAnItemSettingChangedAndNotOtherwise`, the third call, "Job '4467' failed to stop within 10 seconds"). The director withdraws its stop request when the wait runs out (`Ens.Job.Stop`), so each try is a fresh chance.

**Approach:** The Contest Planner's ruling A (2026-12-17T18:40Z), as written. `UpdateProduction` waits 20 s per try (`ProductionUpdateTimeout`). It tries again only on `<Ens>ErrJobNotStopped`, at most 2 times (`ProductionUpdateRetries`), one second apart. Each retry writes one report line. The bound is stated with its basis. install.sh's term for Run's update and every pin that names it follow. A test-made stand-in forces the refusal.

## Boundaries & Constraints

**Always:**
- Retry only when EVERY error in the status has the code `<Ens>ErrJobNotStopped`. A status that holds any other error (alone or together with it) returns at once. Checked on slot C (2026-12-17): `$System.Status.Equals(sc, "<Ens>ErrJobNotStopped")` answers 1 for a status that combines it with a 5001 error, so `Equals` alone is not enough; `DecomposeStatus` gives each error's `code`.
- The bound (stated in AfterInstall's doc, install.sh's header and `docs/architecture.md`) has 1 + 2 = 3 tries, one second apart. With no director lock contended, the stop waits are at most 3 x 20 s, so the call ends within 62 s ("about 60 s in all"). With every lock contended on every try (inference, read from the code), each try waits up to 30 s for the configuration lock of the needs-update check, 30 s for the runtime lock, 20 s for the active production's lock and 20 s for the stop. The call then ends within 3 x (30 + 30 + 20 + 20) + 2 = 302 s, which install.sh counts.
- Each retry adds exactly one report line: `STEP production-update tried again (<k> of 2): <cause>`. `<cause>` is `..Cause(<the refused try's status>)`. A passing update still ends with `STEP production updated` or `STEP production up to date`, depending on the try that passed. When the tries run out, the result is `UpdateMessage _ " " _ ..Cause(last)` as today, and the retry lines stay in the report, which Run shows and records.
- The retry lives in `AfterInstall.UpdateProduction`, not in `Production.UpdateIfNeeded`. `Production` stays the one class that calls the director: `UpdateIfNeeded` gains an optional `timeout` (empty keeps today's call).
- `Run` keeps exactly one `..UpdateProduction(.report)` line, because `install-sh.test.sh` counts `..UpdateProduction(` and InstallerTest finds that text. No doc comment holds that text.
- Red first (Rule 19), without a hosted run. Per class edit, one throwaway stack `e30-23` at a time; `docker compose ls -a | grep ocd-epic-30` is empty before `up` and when the stage returns. Stacks come down with `ci/stack.sh down --name e30-23`. No `rm` on a computed path (Rule 22). Every script under `ci/` stays at 1,000 lines or fewer (`install-sh.test.sh` is at 999).

**Never:**
- No retry of any other error, no retry in `StartItem`'s loop or `UpdateIfNeeded`, no `pForce` (no killed jobs), no clock-only bound, and no longer timeout without the retries.
- No change to ChangesWait, UpdateWait, CommandWait, ListedWait or WeatherStopWait, and no change to item starts or restarts.
- Never raise the pool size of "Run Issue Analysis"; no Docker CPU or memory limit; no hosted run, rerun or cancel; no push.
- No edit to `docker-compose.yml`, `.env.example`, `README.md` or `docs/readme/`, and no new figure in a README part.
- Never paste `irislib/` source. Cite `Ens.Director.UpdateProduction`, `Ens.Job.Stop` and `EnsErrors.inc` by name.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Refused once, setting changed (DW-341) | Queue Issue Analysis CallInterval set to 2 in the configuration; the stand-in answers ErrJobNotStopped on try 1 | OK. Report: `STEP production-update tried again (1 of 2): ERROR <Ens>ErrJobNotStopped: Job '4467' failed to stop within 20 seconds`, then `STEP production updated`. 2 tries. No update needed after it, and the running interval is 2. If the real try 2 is also refused, one more `(2 of 2)` line comes before the last line: the test accepts that and logs it | none |
| Refused once, nothing changed | Production settled; the stand-in refuses try 1 | OK. Report line 1 is the `(1 of 2)` retry line, and the last line is `STEP production up to date`. At least 2 tries | none |
| Refused on every try | The stand-in refuses tries 1-3 | Error `UpdateMessage` + the stop cause. Report: lines `(1 of 2)` and `(2 of 2)` only. 3 tries. The call ends in under 10 s | returned after try 3 |
| Another error | The stand-in answers a 5001 error on try 1 | Error `UpdateMessage` + that cause. 1 try, no report line | returned at once |
| Stop error together with another | The stand-in answers ErrJobNotStopped appended with a 5001 error | As "another error": 1 try | returned at once |
| A real job busy past 10 s | Busy fixture: its job is in a 15 s call while its interval changes | OK with `STEP production updated` as the only line (try 1 passes within 20 s). The current code fails with ErrJobNotStopped "within 10 seconds" | none |
| The install's own Run | `ci/stack.sh up` / `reload` of `e30-23` | `^OcuDocket.Config("afterInstall")` = `passed` | stack up fails otherwise |

</intent-contract>

## Code Map

- `src/OcuDocket/Ops/AfterInstall.cls:195-206` -- `UpdateProduction(ByRef report)`: one `Production.UpdateIfNeeded(.updated)`; on error `$$$ERROR($$$GeneralError, ..#UpdateMessage _ " " _ ..Cause(sc))`. This is where the retry goes.
- `AfterInstall.cls:14-30` -- the ChangesWait and UpdateWait docs. UpdateWait `:22-29` ends "counts one UpdateWait more for the production update of Run": reword that clause to the new count. `:110` is Run's single `..UpdateProduction(.report)` (unchanged). `:208-214` `Cause()` strips only `ERROR #n: `, so an Ens cause keeps `ERROR <Ens>ErrJobNotStopped: …` (StartItem's waited line reads the same). `:134` `Say()`.
- `AfterInstall.cls:225-265` -- `StartItem`: the sibling refused-update retry (any error, inside a clock wait of ChangesWait while it polls for a job, one summary line). Rule 2: see Design Notes. Not changed.
- `src/OcuDocket/Product/Production.cls:73-81` -- `UpdateIfNeeded(Output updated)` calls `Ens.Director.ProductionNeedsUpdate()`, then `Ens.Director.UpdateProduction()` (timeout 10 s by default). Add `timeout As %Integer = ""`: empty gives today's call, a number gives `UpdateProduction(timeout)`. Update the doc. Other callers pass no timeout: AfterInstall `:257`, IssueKpiFixture `:78`, IssueKpiTest `:143`, WeatherTest `:805` and AfterInstallTest.
- `irislib/Ens/Director.cls` `UpdateProduction(pTimeout=10, pForce=0, …)` (reference only). It takes the runtime lock for 30 s, passes the timeout to the differences check and the stop, and on error bumps the production's modification counter, so `ProductionNeedsUpdate` answers 1 again. `ProductionNeedsUpdate` takes the configuration lock for 30 s. `irislib/Ens/Job.cls` `Stop` sets the stop request, waits `pTimeout` for the job's lock, then kills the request; without force it gives `$$$EnsErrJobNotStopped` (`EnsErrors.inc:77`, `"<Ens>ErrJobNotStopped"`). Its job-list stop uses `$$$ADDSC`, so statuses can be composite.
- `src/OcuDocket/Test/Ops/AfterInstallTest.cls` -- `ProbeSource` `:61-73` is the pattern for a test-made subclass of AfterInstall (`ClassFixture.Source/Create/Remove`, made in `OnBeforeAllTests` `:99-115` and removed in `OnAfterAllTests` `:117-131`). `Busy(stopChanges)`/`Unbusy()` `:415-470` give a real job in a 15 s call whose next update must stop it. `TestTheProductionIsUpdatedWhenAnItemSettingChangedAndNotOtherwise` `:679-704` is the hosted red: it reads `report(1)`, which becomes a retry line when a retry happens. `OnBeforeOneTest` `:133-139` kills `^OcuDocket.Test("sent")`. The header `:1-16` lists what the class pins.
- `src/OcuDocket/Test/Ops/InstallerTest.cls:261` `TestAfterInstallRunsItsPartsInOrder` -- finds `..UpdateProduction(.report)` in Run's source. Unchanged; it must keep passing.
- `ci/tests/install-sh.test.sh` -- the header model `:47-53`. `:704` gives `update_wait` and `run_updates` (`grep -c '\.\.UpdateProduction('`), `:714` the number checks, `:720` `needed=…+ update_wait * run_updates +…`, `:722/:724` the pass/fail texts, `:751` `hdr_terms` (its formula string has `$((update_wait * run_updates))`). The file has 999 lines.
- `install.sh:12,14,20-22,71,91` -- 4180 (exit sentence, "The 4180 s are", override line, `max_wait` default). `:20-21` "80 s for AfterInstall's own production update after the reconciler start (AfterInstall UpdateWait)". `:22` formula `300 + 2 x (60 + 80) x 5 + 2 x 240 + 80 + 2 x 600 + 600 + 120.`
- `ci/tests/tested-on.test.sh:298-305` -- reads install.sh's nine-number formula (`r` = Run's term) and requires default = sum. `:352` row label `own production update` and bound `terms[3]`. `:489` mutant `OCUDOCKET_INSTALL_WAIT 4180` → `4181`.
- `docs/architecture.md:109,113,115` -- the row "The installer's own production update | 80 s", "All the installer's waits | 4,180 s", and "The installer's whole wait is 4,180 s."
- `ci/install-tier/default.sh:88`, `ci/tier3/listed-install.test.sh:158` -- strict STEP-sequence checks that match `STEP (…|production|…) .*`. A `STEP production-update …` line does not match (hyphen), so a recovered install still passes them. Read only.
- `ci/tier.sh` -- prints a `$$$LogMessage` that holds `_seconds=` as `RES timing` (used for the new timing line). Read only.

## Tasks & Acceptance

**Execution (in this order; red first):**
1. `src/OcuDocket/Ops/AfterInstall.cls` -- add the seam `ClassMethod TryUpdate(Output updated As %Boolean) As %Status [ Private ]`, which calls `##class(OcuDocket.Product.Production).UpdateIfNeeded(.updated)`. `UpdateProduction` calls `..TryUpdate(.updated)` in place of the direct call. Behavior is unchanged: this is the seam the stand-in overrides.
2. `src/OcuDocket/Test/Ops/AfterInstallTest.cls` -- add XData `UpdateProbeSource`: a subclass of AfterInstall (`Parameter UpdateProbe = "OcuDocket.Test.Ops.ZzUpdateProbe"`), made and removed like ProbeSource. It overrides `TryUpdate`: it counts tries in `^OcuDocket.Test("tries")`. While the count is at most `^OcuDocket.Test("refuse")`, it answers per `^OcuDocket.Test("answer")`: `stop` = `##class(Ens.Util.Error).EnsError($ClassName(), "TryUpdate", "<Ens>ErrJobNotStopped", 4467, 20)`; `other` = a 5001 error "ZZ-UPDATE-OTHER"; `both` = the stop error with the other appended. Otherwise it returns `##super(.updated)`. `OnBeforeOneTest` also kills `tries`, `refuse` and `answer`. Add tests, each self-contained, that end with the Queue Issue Analysis CallInterval back at 1 and the production settled: (a) `TestAStopRefusedOnceIsTriedAgainAndTheChangedSettingIsApplied`; (b) `TestAStopRefusedOnceIsTriedAgainAndNothingIsUpdatedWhenNothingChanged`; (c) `TestAStopRefusedOnEveryTryFailsAfterTwoTriesAgain`; (d) `TestAnotherErrorOrAStopWithAnotherErrorIsNotTriedAgain`; (e) `TestAJobBusyPastTenSecondsDoesNotFailTheUpdate` (Busy(0) then the real `AfterInstall.UpdateProduction`, then Unbusy; it logs `production_update_seconds=<n>` through `$$$LogMessage`). Change `TestTheProductionIsUpdatedWhenAnItemSettingChangedAndNotOtherwise` to assert the LAST report line (`report(+$Get(report))`), to assert that every earlier line begins `STEP production-update tried again (`, and to `$$$LogMessage` those lines. Update the header doc `:1-16` (contract only).
3. Red run -- stack `e30-23` up with Tasks 1-2. Per Verification, (a), (c) and (e) FAIL with `OcuDocket was not installed: the production could not be updated. ERROR <Ens>ErrJobNotStopped …`. In (e) the stop wait is "within 10 seconds". Record each FAIL line under Verification.
4. `src/OcuDocket/Product/Production.cls` -- `UpdateIfNeeded(Output updated As %Boolean, timeout As %Integer = "")` as in the Code Map, with its doc.
5. `src/OcuDocket/Ops/AfterInstall.cls` -- `Parameter ProductionUpdateTimeout = 20;` and `Parameter ProductionUpdateRetries = 2;`, each with its doc and basis. `TryUpdate` passes `..#ProductionUpdateTimeout`. Add `ClassMethod JobNotStopped(sc As %Status) As %Boolean`: 1 only when sc is an error and every error code from `DecomposeStatus` is `<Ens>ErrJobNotStopped`. `UpdateProduction` tries, and while a try's status is `JobNotStopped` and retries remain, writes the retry line, waits `Hang 1` and tries again. Then it reports as today. Rewrite the docs of UpdateProduction, the class header and UpdateWait (`:29`) to state the bound (Boundaries) and the count install.sh uses.
6. `ci/tests/install-sh.test.sh` -- read `ProductionUpdateTimeout` and `ProductionUpdateRetries` and add them to the number checks. Set `run_update_wait=$(( (retries + 1) * (60 + 2 * timeout) + retries ))` (302) and use `run_update_wait * run_updates` in `needed`, the pass/fail texts and `hdr_terms` in place of `update_wait * run_updates`. Reword the header model `:47-53` in place. Keep at most 1,000 lines. Run it red ("need 4402 s", header terms) before Task 7.
7. `install.sh` -- 4180 → 4402 at `:12,14,71,91`. `:20-21` becomes "302 s for AfterInstall's own production update after the reconciler start, which is tried up to three times, one second apart (AfterInstall ProductionUpdateRetries and ProductionUpdateTimeout: 3 x (30 + 30 + 20 + 20) + 2 with every director lock contended; 62 s when none is)". Formula: `300 + 2 x (60 + 80) x 5 + 2 x 240 + 302 + 2 x 600 + 600 + 120.` Nothing else changes.
8. `docs/architecture.md:109,113,115` -- the row becomes `| The installer's own production update, up to three tries | 302 s | (above) | (above) |`, the total `4,402 s`, and "The installer's whole wait is 4,402 s."
9. `ci/tests/tested-on.test.sh:489` -- mutant `OCUDOCKET_INSTALL_WAIT 4402` → `4403`. No other change: its formula regex and row checks read `r` generically.

**Acceptance Criteria:**
- Given the stand-in answers `<Ens>ErrJobNotStopped` once, when `UpdateProduction` runs with Queue Issue Analysis's interval changed, then it passes with one retry line and `STEP production updated`, and the running production takes the setting. With nothing changed, it passes with `STEP production up to date` (Planner requirement 3; DW-341).
- Given any error other than ErrJobNotStopped, alone or combined with it, when `UpdateProduction` runs, then it returns at once after one try with no retry line (requirement 1).
- Given every try refused, when `UpdateProduction` runs, then it makes exactly 3 tries and writes 2 retry lines (`1 of 2`, `2 of 2`), one per retry, and fails with `UpdateMessage` and the stop cause (requirements 2 and 4).
- Given a real job busy past 10 s, when `UpdateProduction` runs, then the first try passes within the 20 s timeout (the current code fails with the hosted error).
- Given AfterInstall's parameters, when `install-sh.test.sh` and `tested-on.test.sh` run, then both pass with the default at 4402 and fail with it at 4180. The header formula, the AfterInstall doc, the table row, the total and "4,402 s" agree.
- Given the stack's install (consumer `AfterInstall.Run`), when `ci/stack.sh up`/`reload` of `e30-23` ends, then `^OcuDocket.Config("afterInstall")` is `passed`. `AfterInstallTest` (all methods), `InstallerTest:TestAfterInstallRunsItsPartsInOrder` and `ProductionTest` pass.

### Review Findings

Code review 2026-12-17 (code-review spawn 1, full-opus; layers Blind Hunter, Edge Case Hunter, Verification Gap, Acceptance Auditor). 30 raw findings, 8 entries after grouping: high 0, medium 2, low 6, all patched in this pass. 0 decision-needed, 0 deferred, 18 rejected rows (appendix). Job count (epic-30-per-job-bound) verified independently: 1.

- [x] [Review][Patch] (medium, fix-risk low, in-story) The new tests settled and cleaned up the production with the director's unretried 10 s update. That is the call refused on three hosted runs, and (a)'s cleanup (the interval back to 1) was not asserted, so a refusal there left an unsettled production to the next test. Fix: `Settle()`, the step's own retrying update, asserted, before and after each production-update test and at both ends of `TestTheProductionIsUpdatedWhenAnItemSettingChangedAndNotOtherwise` [src/OcuDocket/Test/Ops/AfterInstallTest.cls] (blind-hunter+verification-gap)
- [x] [Review][Patch] (medium, fix-risk low, in-story) No standing test sent a real refusal of the director through `Production.UpdateIfNeeded` to `JobNotStopped` and the retry: (a) to (d) use the stand-in, and (e) passes on its first try. Fix: `TestTheDirectorsOwnStopRefusalIsTriedAgain`. The start probe, now with `ProductionUpdateTimeout = 2`, runs against the busy job (15 s): three real refusals "within 2 seconds", two retry lines and the update message [src/OcuDocket/Test/Ops/AfterInstallTest.cls] (verification-gap)
- [x] [Review][Patch] (low) A refusal that names two jobs put CR/LF inside the retry line (slot C, 2026-12-17: `GetErrorText` joins a combined status with `$C(13,10)`), so the log showed two lines for one retry. Fix: the retry line joins them with "; ", and (c)'s `multi` leg asserts that each line is one line [src/OcuDocket/Ops/AfterInstall.cls:229] (edge-case-hunter+blind-hunter+acceptance-auditor)
- [x] [Review][Patch] (low) "The cause of the last try" was not pinned, because the stand-in answered the same job on every try. Fix: the stand-in numbers its job 4466 + the try (5466 + the try for `multi`'s second job); (c) asserts job 4469 in the stop and job 4468 in line 2 [src/OcuDocket/Test/Ops/AfterInstallTest.cls] (blind-hunter+verification-gap)
- [x] [Review][Patch] (low) (a)'s "and runs with the interval 2" read the configuration (`GetAdapterSettingValue` reads `Ens_Config.Item`), not the running production. It is relabeled "and the configured interval is 2"; the `ProductionNeedsUpdate` assertion is the running-state pin [src/OcuDocket/Test/Ops/AfterInstallTest.cls] (verification-gap)
- [x] [Review][Patch] (low) A hosted run could not show that a retry happened, because `ci/tier.sh` prints only log messages that hold `_seconds=`. Fix: `TimedUpdate()` logs `production_update_seconds=<s> tried_again=<n>` (with the first retry line) for each update of `TestTheProductionIsUpdatedWhenAnItemSettingChangedAndNotOtherwise`, so 30.5's release run prints it as `RES timing` [src/OcuDocket/Test/Ops/AfterInstallTest.cls] (blind-hunter)
- [x] [Review][Patch] (low) The per-job stop wait was stated only for Run's update. The UpdateWait doc gave a restart's updates "50 seconds each at most", but the KPI reader item (pool size 2) takes 60. The ProductionUpdateTimeout doc said "the stop of a busy job". install.sh said each restart leaves "about 60 s" unused, but the KPI reader item leaves 50. All three are now per job ("10 more for each further job", "each busy job, one after the other", "50 s or more"). The 80 s term, the 280 s per start and the 4,402 s sum hold [src/OcuDocket/Ops/AfterInstall.cls:29,39; install.sh:29] (acceptance-auditor+blind-hunter)
- [x] [Review][Patch] (low) The two texts that state the bound for "one job to stop" (UpdateProduction's doc, install.sh's header) did not say whether the install meets that condition. Both now say that Run's update has at most one job to stop: the one running item whose settings the install changes is Queue Issue Analysis, which has one job [src/OcuDocket/Ops/AfterInstall.cls:219-220; install.sh:23-24] (blind-hunter; the Planner's per-job ruling)

New public words (code comments, for the lead's veto list), each checked against the code: install.sh header, "and this update has at most one: the one running item whose settings the install changes is the product's Queue Issue Analysis, which has one job", and "leaves 50 s or more of its 280 s unused". AfterInstall's UpdateProduction doc says the same of Run's update, and also "on one line (the stop errors of several jobs are joined by "; ")". The UpdateWait doc says "and 10 more for each further job of the item"; the ProductionUpdateTimeout doc says "each busy job, one after the other". Evidence: `QueueIssueAnalysisItem` (the only `Shipped = 1`), `SCDefaultProduction` (Queue Issue Analysis `PoolSize="1"`), `KpiReaderItem` (`PoolSize = 2`), `Ens.Job.StopJobs` (one wait per job, in turn), and `UpdateProduction`'s `$Replace`.

Rejected (appendix):
- Edge 1, `run_update_wait` unset under `set -u` when a number is unreadable: low. The script first fails with the named "a number could not be read" line, so it fails loudly. Same as the earlier Blind 5 row.
- Edge 2 / Blind 2, a retry's `ProductionNeedsUpdate` answering 0 after a 30 s configuration-lock timeout reports "up to date": low, theoretical. It needs a second updater to hold that lock 30 s between tries; the unserialized AfterInstall runs are DW-341's residual with 30.5. The guard would add a branch.
- Edge 3 / Blind 10, `errors(i,"code")` read without `$Get`: low, theoretical. `DecomposeStatus` gives every error a code (slot C: both entries of a combined status).
- Edge 4, (e) is a weaker pin when more than 5 s pass before the stop request: low. `Busy()` returns within about 0.2 s of the call's start, and asserting 10 s or more would make (e) flaky. The new real-refusal test pins the timeout by its text.
- Edge 5 / Blind 5 / Auditor 1 / Verification-gap "AC5 doc", the prose figures (62, 3 x (30 + 30 + 20 + 20), "302 seconds") are not checked: low. They agree with the parameters, and harm needs a parameter change before the release. The check would add lines to a script at its 1,000-line cap.
- Blind 6's 2 s job-request lock for each further job: part of the earlier rejected Edge 2 row (the uncounted 10 s and 2 s lock waits).
- Blind 7, no basis outside the spec and no "(inference)": false. install.sh's "The sum covers every timed wait of the code, with time to spare (inference, read from the code)" and its "Measured basis of the per-start bound" paragraph cover this update.
- Blind 9 / Auditor 5, Auditor 6, the spec's Verification lacks static-checks.test.sh's result, and the spec still calls U-287 open: spec edits outside the review's tracking sections (for the lead: the cycle log has `static-checks.test=rc0`; U-287 is applied=keep).
- Auditor 3, the job-count formula leaves out the item-class checksum, and the quoted grep also finds credentials: low, spec text. The count stays 1 for this release: there is no earlier OcuDocket version to upgrade from, and a reinstall of the same version leaves every checksum as it was.
- Auditor 7, `epic-30-context.md`'s superseded lines: bookkeeping, not under review.
- Auditor 8, the install's gain is small: informational.
- Verification-gap 5, no mutation line for (b) or AC6: AC1's pinning test is (a), whose mutation is the removed `Say`. AC6 is as the earlier Verification-gap 4 row.

## Spec Change Log

- 2026-12-17 (lead, after code review): U-287 KEEP applied (ceiling 4,402 s; no stale 4,180 in public text, grepped by QA, code review and the lead); the job count (Planner ruling `epic-30-per-job-bound`) is 1, so nothing changes. `static-checks.test.sh`: implement rc 0 (cycle log `dev_complete`), code review rc 0, 105 PASS (after its patches).

## Review Triage Log

### 2026-12-17 — Review pass
- verdicts: 26 findings reported (Blind Hunter 8, Edge Case Hunter 8, Verification Gap 9, Intent Alignment 1), grouped by shared cause into 18 rows — high 0, medium 2, low 10, false 6, maybe-false 0
- findings:
  - `[medium]` `[patch]` Blind 1, Edge 1, Edge 8: the 62 s / 302 s bound counts one stop wait; `Ens.Job.StopJobs` waits per job — verified in the reference class, a refusal naming several jobs takes one wait each. Action: the UpdateProduction doc and install.sh header now state "one job to stop" and the 20 s each further job adds; figures kept (Planner's ruling), the open question is under Design Notes for the Planner.
  - `[low]` `[reject]` Edge 2: lock waits of 10 s (production status) and 2 s (job request) not counted in 302 s — theoretical worst case of every lock contended at once, labeled inference, and the ceiling has about 60 s unused per restart (install.sh header); the fix is a new figure in a veto item.
  - `[false]` `[reject]` Blind 2: the 15 s busy test does not prove the timeout reaches the director — the recorded mutation (timeout 20 to 10) turns (e) red on the line count, so the pass-through is pinned.
  - `[false]` `[reject]` Blind 3: `tries >= 2` is loose — the matrix says "at least 2 tries" because the real second try can also be refused; (c) holds the exact 3.
  - `[false]` `[reject]` Blind 4, Edge 4, Verification-gap 3: the literal code or the hand-built status may differ from the real director's — the stand-in builds its error with the `Ens.Util.Error.EnsError` call the director's macro expands to, and the timeout-10 mutation run retried on a real status (line count); a macro would only add an Include.
  - `[low]` `[reject]` Blind 5: `run_update_wait` is used outside the block that sets it — an unreadable number already fails the ceiling check, and the header check then reads 0; the file is at the 1,000-line cap.
  - `[low]` `[reject]` Blind 6: no mutant for the architecture row; stale 4180 in planning files; long header line — the row's 302 is read by tested-on's `terms[3]`; planning files are the lead's; the long line is rewrapped (done with the patch above).
  - `[false]` `[reject]` Blind 7: the other updates (StartItem restart, StopItem) get no retry — the spec's Never lists them and the Declined/residual DW-341 note names them.
  - `[false]` `[reject]` Blind 8, Edge 5: a retry reports "up to date" after a partial first try — Decided in-stage (2) by design; the retry line stays in the report.
  - `[false]` `[reject]` Edge 3: lock-contention codes should be retried too — the spec's Never: no retry of any other error.
  - `[low]` `[reject]` Edge 6: (e) asserts exactly one line — the matrix row says "as the only line"; the job's call of 15 s cannot outlast the 20 s wait.
  - `[low]` `[reject]` Edge 7: `grep -c '..UpdateProduction('` counts a comment — the pre-existing count; no doc holds that text by the spec's rule.
  - `[low]` `[patch]` Verification-gap 1: the one second between tries is unpinned — fixed: (c) asserts at least 2 s; mutation line added.
  - `[medium]` `[patch]` Verification-gap 2: `JobNotStopped` is tested only on single-error statuses — fixed: the `multi` answer, run in (c); mutation line added.
  - `[low]` `[reject]` Verification-gap 4: no mutation line for the stack-install AC and the install-tier hyphen decision — the install AC is the stack's `up`/`reload` itself (no code of its own to mutate), the label's hyphen is spec-decided.
  - `[low]` `[reject]` Verification-gap 5: the cleanup `UpdateIfNeeded` is unasserted — the same shape as the existing tests of this class, and the next test asserts a settled production first.
  - `[low]` `[patch]` Verification-gap 6: `^OcuDocket.Test("tries")` left after the last test — `ProbeUpdate` now kills it.
  - `[low]` `[reject]` Intent-alignment: notes that the retry tests run through the stand-in and only (e) touches the real director — descriptive; matches the spec's I/O matrix (stand-in rows, one real-job row).

## Design Notes

**Governing ADs:** AD-17 (the installer is safe to repeat and starts nothing before the package manager's transaction ends; install.sh holds no install logic, only waits). AD-8 (the production's class is never edited: the stand-in subclasses AfterInstall, not the production). AD-22 (tier 2 on a stack). AD-23 (throwaway stacks, `ci/stack.sh`). No AC contradicts an AD.

**Where the retry lives (decided in-stage):** in `AfterInstall.UpdateProduction`. Putting it in `Production.UpdateIfNeeded` would reach every caller. `StartItem`'s loop calls it once a second inside ChangesWait, and install.sh counts "the update in flight" there as UpdateWait (80 s). A 3 x 20 s retry inside it would break the per-start terms (2 x (60 + 80) x 5) and the ChangesWait doc. `Production.UpdateIfNeeded` only takes the timeout, so Production stays the one class that calls the director.

**Rule 2 (no near-copy):** `StartItem`'s refused-update retry is the sibling. Not shared, because the two loops differ in all three parts. StartItem retries any error, until a job appears or a clock wait ends, and writes one summary line. UpdateProduction retries one error code a counted number of times and writes one line per retry. A shared helper would need the stop condition, the bound and the error policy as arguments, and it would be longer than either loop. Shared instead: `Cause()`, `Say()`, `Production.UpdateIfNeeded`. The new `JobNotStopped(sc)` is the one new helper and has no sibling.

**The bound and its basis (Story 3.5's rule: measured where possible, inference labeled):**
- Measured: the director's 10 s stop wait was too short on three hosted runs (49059595246, 49128825016, 50121572341). The same test passed in local tier 2 on the same trees (DW-341 trailers). How long the busy job's call lasted was not measured on any runner (inference: over 10 s on a loaded 2-vCPU runner).
- Chosen (implementation details: timeouts and retry counts are "decide"): 20 s a try, twice the default, and at most 2 retries. Each try sets a new stop request (Ens.Job.Stop withdraws a request whose wait ran out), so a call of up to 20 s always passes. A longer call passes when one of the three 20 s windows catches its end.
- Stated: 62 s with no lock contended; 302 s with every lock contended on every try (inference, read from the code). Test (e) logs `production_update_seconds=` on the stack, and on 30.5's release run through `RES timing`. Implement records the local figure under Verification (uncapped, one stack).
- Checked against every pin: the 62 s case fits install.sh's old 80 s term, but the 302 s case does not. So the term follows: Run's term becomes 302 s and the ceiling 4,180 - 80 + 302 = 4,402 s (73 min 22 s). This changes install.sh's default and header, install-sh.test.sh's model, tested-on.test.sh's mutant, `docs/architecture.md`'s row, total and sentence, and AfterInstall's UpdateWait doc. ChangesWait's doc and the per-start terms are unchanged. Measured install waits are unchanged (126 s / 130 s on 49778391326).

**Decided in-stage (small, reversible):** (1) The line label is `production-update`, hyphenated like `install-commands` and `kpi-reader`. The strict sequence checks (`default.sh:88`, `listed-install.test.sh:158`) therefore ignore a retry line, so an install that recovers still passes them. A refusal that does not recover still fails them through afterInstall `failed`. (2) A retry re-runs the needs-update check (`UpdateIfNeeded`), so a production that someone else updated between tries reports `up to date`. (3) The stand-in's error carries the job number 4467 and 20 s, the shape `Ens.Job.Stop` gives. (4) The architecture row's label gains ", up to three tries" (tested-on checks only `own production update`).

**Implement (in-stage choices):** (1) `TryUpdate` and its stand-in override are `Private`; `JobNotStopped` is public (a class method with no sibling, pinned through (d)). It loops over `DecomposeStatus` and answers 1 only for a non-empty list whose every `code` is `<Ens>ErrJobNotStopped`. (2) `UpdateProduction` takes `Quit` out of the loop on the first OK, on a non-stop error or when the retries are used up, so a refused last try returns `UpdateMessage` + `Cause` of that last try. (3) `install-sh.test.sh` is at exactly 1,000 lines: the new parameter reads share the `update_wait` line and `run_update_wait` shares the `needed=` line. (4) The spec's `RUN` form fails with `ERROR #5007` on a stack that has no `^UnitTestRoot`; the runs set `^UnitTestRoot = "/tmp/ocd-unit"` and create `/tmp/ocd-unit/OcuDocket/Test` first, as `ci/tier.sh` does. (5) Test (e) asserts the update's report is exactly one line, because with the timeout at 10 the update still passes after one retry and only the line count tells.

**Review pass (in-stage choices):** (1) The director's stop wait is per job that has to stop (`Ens.Job.StopJobs` waits the timeout for each job in turn, and its job-request lock wait is 2 s a job), so the 62 s and 302 s figures hold when one job has to stop. The three docs that state them (AfterInstall's `UpdateProduction` doc, install.sh's header) now say so, with the 20 s each further job adds to a try. The figures and the 4,402 s ceiling are unchanged: Needs Planner decision (veto item U-287): whether the ceiling should count more than one job to stop (inference: a stop update that changes one item stops that item's pool, whose size this story does not read). [Settled 2026-12-17 by the lead: U-287 KEEP (answer 2026-12-17T19:03:19Z#885, the Contest Planner under the owner's delegation), and the Planner's ruling `epic-30-per-job-bound` answered by the job count below: 1, verified by QA and code review.] (2) The stand-in answers a fourth shape, `multi` (the stop error of two jobs), because the real director composes one error per job; (c) runs it beside `stop` and asserts at least 2 s elapsed, which pins the one second between tries.

**Declined/residual DW-341:** this story closes the mode the ledger traced on 2026-12-17, the refused UpdateProduction. The entry's other two modes are not in ruling A's charter: `Production.StopItem` leaves an item saved disabled when its update errors, and two AfterInstall jobs are not serialized. The 2026-12-17T00:44Z adjudication left them to 30.5's release run (install-probes, install tier `--repeat`). The lead re-owns that residual at adjudication.

**Job count (epic-30-per-job-bound):** 1 job. Formula: items whose settings the installer changes on an item that was already running x that item's pool size = 1 x 1. Nothing changes: the 62 s and 302 s figures hold as stated, and so does the 4,402 s ceiling. Sources (read in QA, 2026-12-17):
- Only one declaration changes an EXISTING item: `src/OcuDocket/Ops/QueueIssueAnalysisItem.cls:10` is the only `Shipped = 1` under `src/OcuDocket/Ops` (grep `Shipped`); its setting is `CallInterval` 30 to 1 (`:16`), on the product's item "Queue Issue Analysis" (`:12`).
- `src/OcuDocket/Ops/ProductionItemDeclaration.cls:31-35` (`Apply()`): a shipped item goes to `Production.SetItemSettings` (`:33`); every other declaration goes to `Production.EnsureItem` (`:34`). `Shipped` defaults to 0 (`:22`).
- `src/OcuDocket/Product/Production.cls:16`: `EnsureItem` returns OK without touching an item whose name the configuration holds, so the XData settings and `PoolSize` of the other declarations (`ReconcilerItem`, `WeatherItem`, `WorkflowItem`, `KpiReaderItem`, `ChangesItem`, `AnalysisItem`, `GateItem`, `KpiGateItem`) reach only a NEW item, which an update starts and does not stop. `:58-71` `SetItemSettings` replaces a value only on a named item and saves it; it never changes `PoolSize` or `Enabled`. `:26-53` `PutSettings` edits settings only.
- Pool size of the one item: `irislib/SC/Core/BP/SCDefaultProduction.cls:29` (reference only: the item "Queue Issue Analysis" has `PoolSize="1"`, and `:30` its `CallInterval` 30). The declaration does not set a pool size for a shipped item.
- Nothing else edits the configuration before Run's update: `grep -rnE 'SetItemSettings|Ens.Config|PoolSize|Enabled|EnsureItem|PutSettings|EnableConfigItem' src/OcuDocket` (tests excluded) finds, for the production, only `Production.cls` and the declarations above (it also matches classes that touch no production, such as credential and account code: lead note after code review); `Installer.cls:263,403` are the DeepSee flag and a user account, not the production. `Declaration.cls:73` is the one caller of `Apply`, in the install's transaction, before Run.
- The four `StartItem` calls before Run's update (`src/OcuDocket/Ops/AfterInstall.cls:119-122`) apply their own updates: an enabled item that runs is restarted (`:289` to `Production.RestartItem`, `Production.cls:152-154`, `StopItem` `:126` with `EnableConfigItem(name, 0, 1)`); a stopped one is enabled (`Production.cls:113`) or updated (`:112`). Each such update applies every pending difference of the configuration, so Queue Issue Analysis's change is normally applied by the first of them, and Run's update (`AfterInstall.cls:123`, the one `..UpdateProduction(.report)`) then finds nothing to stop. Run's update is bounded above by 1 job (Queue Issue Analysis, pool size 1) with the install's own configuration; the Run term stays 302 s.

**Integration ACs:** no service, module or shared component is introduced. Consumes: `Production.UpdateIfNeeded` (new timeout argument) and `Ens.Director.UpdateProduction`. Consumed-by: `AfterInstall.Run` (every install: the stack's `up`/`reload`, and the AC above) and Story 30.5's release run (the hosted proof of DW-341: tier 2 AfterInstallTest, the install jobs at the new 4402 s default).

**New public words (veto-window items, for the lead):**
- The report/log line `STEP production-update tried again (<k> of 2): <cause>`. Evidence: Task 5, `UpdateProduction`.
- install.sh's header clause and formula (Task 7). Evidence: the parameters, `Ens.Director.UpdateProduction`'s lock and stop waits (Code Map), and Run `:110`.
- `docs/architecture.md`: the row label ", up to three tries", "302 s", "4,402 s" (twice). Evidence: the same.
- The AfterInstall and Production doc comments (public repository): contract only.

**Footprint extensions (for the lead):** `install.sh` is on common.md's shared-file list. The story's AC ("install.sh's container ceiling (4,180 s) and its terms still hold, or follow with their basis") names this edit, and no file is held for Epic 30, so it is edited here and reported, as Stories 30.20 and 30.22 did. The other files outside the story's code: `src/OcuDocket/Product/Production.cls`, `ci/tests/install-sh.test.sh`, `ci/tests/tested-on.test.sh` and `docs/architecture.md`. Also changed: `src/OcuDocket/Ops/AfterInstall.cls` and `src/OcuDocket/Test/Ops/AfterInstallTest.cls`.

**ETA:** implement about 2.5 h (stack up and reload, the red and green runs; AfterInstallTest takes several minutes per run; static-checks.test.sh 15-30 min last). Review about 1 h.

## Verification

Throwaway environment: `SCR=<tmp>/claude-501/s/521833193175/scratchpad; export TMPDIR=$SCR OCD_STACK_ROOT=$SCR/e30-23-stacks`. Before `up`, `docker compose ls -a | grep ocd-epic-30` prints nothing. Only one stack, `e30-23`, exists for the whole stage. A call over about 180 s moves to the background: wait for its notice and start nothing else stateful. `RUN(<class>[, <method>])` means `printf '%s\n' 'Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test", "<class>", "/nodelete"[, "<method>"])' 'Halt' | bash ci/stack.sh session --name e30-23 SC > $SCR/e30-23-<short>.log 2>&1; echo rc=$?`. Use one RUN per tool call (timeout 600000), then compare the methods that ran with the methods expected.

**Commands:**
- `bash ci/stack.sh up --name e30-23 > $SCR/e30-23-up.log 2>&1; echo rc=$?` (once, after Tasks 1-2) -- rc 0, `attempt=1`.
- Red (once): `RUN(OcuDocket.Test.Ops.AfterInstallTest, <a>)`, `<c>` and `<e>` -- each FAILs with the ErrJobNotStopped stop text ((e): "within 10 seconds"). (b) and (d) may pass: (d) is a guard, and its mutation is below.
- `bash ci/stack.sh reload --name e30-23 > $SCR/e30-23-reload.log 2>&1; echo rc=$?` after Tasks 4-5 (and after each later class change) -- rc 0. Then `printf '%s\n' 'Write ^OcuDocket.Config("afterInstall"),!' 'Halt' | bash ci/stack.sh session --name e30-23 SC` prints `passed`.
- `RUN(OcuDocket.Test.Ops.AfterInstallTest)` (loop) -- every method passes, including the 5 new ones. Record `production_update_seconds=`.
- `RUN(OcuDocket.Test.Product.ProductionTest)` (loop) -- all pass.
- `RUN(OcuDocket.Test.Ops.InstallerTest, TestAfterInstallRunsItsPartsInOrder)` (once) -- passes.
- `bash ci/tests/install-sh.test.sh` (once; red after Task 6, green after Task 7) -- every line PASS. `wc -l ci/tests/install-sh.test.sh` ≤ 1000.
- `bash ci/tests/tested-on.test.sh` (once, after Tasks 7-9) -- every line PASS.
- `bash ci/tests/python-unit.test.sh > $SCR/e30-23-unit.log 2>&1; grep -E 'FAIL:|ERROR:' $SCR/e30-23-unit.log` (once) -- no match.
- `bash ci/static-checks.sh` (once) -- exit 0.
- `bash ci/stack.sh down --name e30-23` (once, when stack work is done), then `docker compose ls -a | grep ocd-epic-30` prints nothing.
- `bash ci/tests/static-checks.test.sh > $SCR/e30-23-sct.log 2>&1; echo rc=$?` (once, LAST) -- rc 0.

**Mutations (Rule 19; apply, see red, restore by `cp`, `git status --short` as before):**
- Retry any error (drop the `JobNotStopped` test) → (d) red.
- `JobNotStopped` by `$System.Status.Equals` alone → (d)'s combined case red.
- `ProductionUpdateRetries` 2 → 3 → (c) red (4 tries); and install-sh.test.sh red.
- `ProductionUpdateTimeout` 20 → 10 (or the timeout not passed through `UpdateIfNeeded`) → (e) red.
- The retry line's `Say` removed → (a) and (c) red.
- install.sh default 4402 → 4180 → install-sh.test.sh and tested-on.test.sh red.

**Shared surfaces:** the AfterInstall report and log lines: the new `STEP production-update …` line, which the install-tier sequence checks ignore by design (Design Notes (1)). AfterInstallTest's method count (+5; `ci/tier.sh` compares the instance's count with the source's). install.sh's default and header formula (`install-sh.test.sh`, `tested-on.test.sh`). The Install time table's bound cells (`tested-on.test.sh`). `Production.UpdateIfNeeded`'s signature (backward compatible). Every test added or changed passes on a fresh environment, in either order.

**Results (implement, stack `e30-23`, one stack, torn down at the end):**
- `ci/stack.sh up` rc 0, `attempt=1`. `reload` rc 0 after Tasks 4-5, and after the mutation runs; `^OcuDocket.Config("afterInstall")` = `passed` (report: restarts of the four items, `STEP production up to date`, the two install commands, `STEP listed none declared`).
- `production_update_seconds=15.015` (test (e): the busy job's call is 15 s; the update passed on try 1 with the single line `STEP production updated`).
- `AfterInstallTest` (all 25 methods) passed. `ProductionTest` (4 of 4) passed. `InstallerTest:TestAfterInstallRunsItsPartsInOrder` passed. `install-sh.test.sh` red before Task 7 ("need 4402 s", header terms), then green, 1,000 lines. `tested-on.test.sh` green (44 PASS, failed=0). `python-unit.test.sh` 2123 tests, no match for `FAIL:|ERROR:`. `static-checks.sh` exit 0.
- red-first (Tasks 1-2 only, current behavior):
  - red-first: (a) `AssertStatusOK:the update passes after the stop was refused once => ERROR #5001: OcuDocket was not installed: the production could not be updated. ERROR <Ens>ErrJobNotStopped: Job '4467' failed to stop within 20 seconds (failed)`, with `it tried at least twice (1)` and the line checks failing.
  - red-first: (b) the same `ERROR <Ens>ErrJobNotStopped: Job '4467' failed to stop within 20 seconds` on the first assertion, `it tried at least twice (1)`.
  - red-first: (c) `FAIL it made 3 tries`, `FAIL and wrote 2 lines`, `FAIL the first is the try again 1 of 2`, `FAIL the second is the try again 2 of 2` (the stand-in's refusal was a single try with no retry line).
  - red-first: (e) `AssertStatusOK:the update passes while a job is busy past 10 seconds => ERROR #5001: OcuDocket was not installed: the production could not be updated. ERROR <Ens>ErrJobNotStopped: Job '1244' failed to stop within 10 seconds (failed)`.
  - (d) passed on the current code, as the spec says (a guard).
- mutation: retry any error (the `JobNotStopped` test dropped from `UpdateProduction`'s loop condition) -> (d) red: `other: after one try`, `other: with no line`, `both: after one try`, `both: with no line` failed; restored from `e30-AfterInstall.cls.bak` by `cp`, `cmp` identical.
- mutation: `JobNotStopped` answers `$System.Status.Equals(sc, "<Ens>ErrJobNotStopped")` alone -> (d) red on the combined case only (`both: after one try`, `both: with no line`); restored by `cp`, `cmp` identical.
- mutation: `ProductionUpdateRetries` 2 -> 3 -> (c) red (`it made 3 tries`, `and wrote 2 lines` and the line checks failed: 4 tries), and `install-sh.test.sh` red ("need 4503 s", header terms); restored by `cp`, `cmp` identical.
- mutation: `ProductionUpdateTimeout` 20 -> 10 -> (e) red: `with one line` and `that says the production was updated` failed (the update still passes on a retry, so the line count is what pins it); restored by `cp`, `cmp` identical.
- mutation: the retry line's `Say` removed -> (a) red (`the first line says that it tried again, and why`) and (c) red (`and wrote 2 lines`, `the first is the try again 1 of 2`, `the second is the try again 2 of 2`); restored by `cp`, `cmp` identical.
- mutation: `install.sh` default 4402 -> 4180 -> `install-sh.test.sh` red (ceiling and header) and `tested-on.test.sh` red (`default wait 4180 is not the sum of its terms 4402`, `the change found nothing`); restored by `cp`, `cmp` identical.
- mutation: the `Hang 1` between tries removed from `UpdateProduction` -> (c) red: both legs' `the tries were a second apart, so it took 2 seconds or more (0)` failed (the stand-in costs no time, so the two waits are the whole elapsed time); restored by `cp`, `cmp` identical.
- mutation: `JobNotStopped` answers 1 only for a status with exactly one error (`Set only = (+$Get(errors) = 1)`) -> (c) red on the `multi` leg (`multi: it made 3 tries`, `and wrote 2 lines`, the two retry-line checks and the seconds check failed); restored by `cp`, `cmp` identical.
- (QA, 2026-12-17) AC coverage check: every AC has a pinning test with an observed red. Stop refused once (a), (b): red-first lines and the Say-removed mutation; another error or a combined error (d): the retry-any-error and `Equals`-alone mutations; every try refused (c): the retries 2 to 3, `Hang 1` removed and single-error mutations; busy job (e): red-first and the timeout 20 to 10 mutation; the 4,402 s pins: the install.sh 4402 to 4180 mutation on both scripts; the stack install `passed` is the stack's own `up`/`reload` and has no code of its own. No new test and no new mutation needed (`mutations_demonstrated=0`, none repeated). The job count is in Design Notes. No stale 4,180 or minutes form in any tracked text outside `_bmad-output/`.
- (code review, 2026-12-17, one stack `e30-23r`) mutation: `Production.UpdateIfNeeded` wraps the director's error (`$$$ADDSC` with a 5001 "ZZ-WRAP") -> `TestTheDirectorsOwnStopRefusalIsTriedAgain` red: `it tried again twice, with a line each`, `line 1 is the try again number 1, for the director's stop error` and `line 2 ...` failed (one try, no line); restored by `cp`, `cmp` identical, `git status --short` as before.
- (code review) mutation: the retry line's "; " join removed, and the stop built from the first refused try's status -> (c) red: `stop: of the last try (job 4469)`, `multi: of the last try (job 4469)` and `multi: each is one line` failed; restored by `cp`, `cmp` identical.
- (code review) Results: `ci/stack.sh up` rc 0, `attempt=1`; `afterInstall` = `passed` after `up` and after each `reload`. `AfterInstallTest` 26 of 26 passed (`production_update_seconds=15.010` for (e); the three timed updates of `TestTheProductionIsUpdatedWhenAnItemSettingChangedAndNotOtherwise` took 0.000, 0.017 and 0.012 s with `tried_again=0`; the `multi` lines are one line each, joined by "; "). `ProductionTest` 4 of 4. `InstallerTest:TestAfterInstallRunsItsPartsInOrder` passed. The seven added or changed methods passed again one by one in reverse order. Stack down; `docker compose ls -a | grep ocd-epic-30` empty. `python-unit.test.sh` 2123 tests, no `FAIL:`/`ERROR:`; `static-checks.sh` exit 0; `install-sh.test.sh` 72 PASS, 0 FAIL, 1,000 lines; `tested-on.test.sh` 44 PASS, failed=0; `static-checks.test.sh` (last, once) rc 0, 105 PASS, 0 FAIL.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `AfterInstall.UpdateProduction` waits 20 s a try (`ProductionUpdateTimeout`) and tries again, at most twice (`ProductionUpdateRetries`), one second apart, only when every error of the refused status is `<Ens>ErrJobNotStopped`; each retry adds one `STEP production-update tried again (<k> of 2): <cause>` line. `Production.UpdateIfNeeded` gained an optional timeout. install.sh's default is 4402 s (Run's update term 302 s, was 80 s) with its pins and the architecture table.

**Files.** `src/OcuDocket/Ops/AfterInstall.cls` (parameters, `TryUpdate` seam, `JobNotStopped`, the retry loop, docs); `src/OcuDocket/Product/Production.cls` (timeout argument); `src/OcuDocket/Test/Ops/AfterInstallTest.cls` (update stand-in, five new tests, the changed test); `install.sh` (ceiling 4402, header); `ci/tests/install-sh.test.sh` (reads the two parameters, `run_update_wait`); `ci/tests/tested-on.test.sh` (mutant 4402 to 4403); `docs/architecture.md` (row, total, sentence). The ceiling change sits in install.sh, its two test pins and the architecture table, so a veto can be applied cleanly (U-287).

**Review.** 26 findings from four layers: patches applied 4 (the per-job stop wait stated in the two docs, the `multi` stand-in answer, the one-second lower bound, the leftover global); deferred 0; rejected 14 rows with their reasons in the Review Triage Log. Follow-up review: not recommended (no high; two medium patched).

**Verification.** Loop lines on the final tree: AfterInstallTest 25 of 25 passed (`production_update_seconds=14.985`), ProductionTest 4 of 4, InstallerTest:TestAfterInstallRunsItsPartsInOrder passed. Once lines: install-sh.test.sh all PASS (1,000 lines), tested-on.test.sh failed=0, python-unit 2123 tests no FAIL/ERROR, static-checks.sh exit 0, stack `e30-23` down, `docker compose ls -a | grep ocd-epic-30` empty; static-checks.test.sh last (see the closing result below).

**Residual risks.** The 62 s and 302 s figures hold for one job to stop (Design Notes, review pass (1)), and the install's update has at most one (job count 1); the 4,402 s ceiling was kept by the Contest Planner (U-287 KEEP). The real-refusal retry is pinned through the stand-in; the hosted proof is Story 30.5's release run.
