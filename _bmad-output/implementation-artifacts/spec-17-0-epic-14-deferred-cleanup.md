---
title: 'Story 17.0: Epic 14 deferred cleanup: the two hosted flakes (DW-311, DW-469)'
type: 'bugfix'
created: '2026-12-08'
status: 'done'
baseline_revision: '6a22359fb404a2a59e338aa17d350af111e01cf1'
baseline_commit: '6a22359fb404a2a59e338aa17d350af111e01cf1'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-14-retro-2026-12-08.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Two checks failed hosted CI runs on the runner's timing, not on the product's behavior. `web/browser/next-expiring.spec.ts` (the run test) did not find the guide strip's "Done" pill within 5 s (runs 47603023325 attempt 1 and 48119192669, job install-probes; DW-311). `ci/install-tier/ipm.sh` clean case required the after-install job to have polled at least once while IPM's transaction was open, and failed with `RES after passed|0` (run 48101797741, job ipm-install; DW-469). The release needs one hosted run that is fully green, with no known-flake exceptions.

**Approach:** Fix each check at its cause, which was diagnosed from the hosted logs first (Design Notes). DW-311: the helpers that complete steps 5, 7 and 8 wait on the state they need: the home view's ways rendered before a way's presence is judged, and the step reading done in the strip before they go home. DW-469: on the real IPM install, the check asserts the outcome the product guarantees and does not count polls. A second check holds a transaction of its own for 5 s around the product's `ScheduleAfterInstall()` and there it requires polls of at least 1. No product code changes.

## Boundaries & Constraints

**Always:**
- Diagnose before fixing, and say what the logs settle and what is (inference). No rerun stands in for a fix.
- The run test still fails when step 6 is never marked done: its pill assertion and its checks-line assertion stay as they are.
- The DW-469 checks still fail when the job runs the step after the install while the installer's process is in a transaction.
- Every test added or changed passes on a fresh environment, in either order.
- Browser runs use one throwaway stack, `e170`, started with `ci/stack.sh` and removed by the session that started it. The IPM cases run through `ci/install-tier.sh --ipm clean` (bare stacks it starts and removes itself). Never use a `c50-slot-*` container or another worktree's stack. Run `ci/` scripts with `TMPDIR` set to the session scratchpad.
- The screen account is the one at `ci/install-tier/screen.sh:30-31`. Never print it.

**Never:**
- Product code changes. This means anything under `src/OcuDocket/` that is not under `Test/`, and anything under `web/src/`. A product mutation (Verification) is applied from a scratchpad backup, then restored with `cp` and confirmed with `git status --short`.
- Raising a timeout in place of waiting on a state. Using `test.retry`, `retries`, or a rerun loop.
- Editing `web/src/app/strip/**`, `web/src/app/strip/strip.spec.ts`, `ci/install-tier/lib.sh` or any held or contended path (common.md).
- New public text.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Ways render late | A step helper returns to `#/`. `ocu-home` exists, but its slots (`ocu-task-ways`) are not rendered yet. | The helper waits until a way link is visible and only then judges whether its own way exists. The step is not skipped. | The wait has its own bound (`toBeVisible` default). A home view with no way fails the wait and names it. |
| Step really absent | The area's feature is not listed, so there is no way, but the ways list has rendered. | The helper returns `null`, as it does today. | None |
| Step completes | The check's table is visible. | The helper waits until the strip shows that step done, or shows its finish, and only then goes home. | The wait fails with the step's label if the event never reached the guide. |
| Run test finish | Steps 5, 7 and 8 are each confirmed done, then the run answers. | The pill reads "Done" and the checks line counts as today. | Mutation: no `taskTwoAnswered` report, so the pill assertion goes red. |
| Slowed browser | `OCD_SCREEN_CPU_RATE=6` (CDP CPU throttling) | The whole spec passes after the fix. Before the fix the run test can go red at the pill (the reproduction). | None |
| IPM fast runner | IPM's transaction ended before the job's first check, so `polls` is 0. | The clean check passes: outcome passed for the install that ended last, `polls` recorded (it is written only by `AfterInstallJob`), one job. | None |
| Held transaction | A session does `TSTART`, one write, `ScheduleAfterInstall()`, holds 5 s, then `TROLLBACK`. | While held, a job was started (`$ZChild` > 0) and nothing is recorded. After the release, the step is recorded passed with `polls` ≥ 1, and there is still one job. | Mutation: a job that does not wait records `polls` 0, so the check goes red. |

</intent-contract>

## Code Map

- `web/browser/next-expiring.spec.ts` -- L73-84 `completeStepFive` (local; returns home after the table, with no step-done wait). L212-249 the run test: L216-218 completes steps 5, 7 and 8, and L237 is the pill assertion that failed (it was L255 at 027c223). Add the CPU knob here.
- `web/browser/task-steps.ts` -- L25-38 `complete()`, shared by steps 7 and 8. L27 is `if ((await way.count()) === 0) return null;`, a check that does not wait, run right after the previous helper's `expect(ocu-home).toHaveCount(1)`. That is the race.
- `web/browser/warehouse-task.spec.ts` L107-118 and `web/browser/humidity-task.spec.ts` L137-148 -- the same `other.count()` loop after going home (same cause, not seen failing yet). Run by `ci/install-tier.sh --dashboards` (dashboards.sh:89) and `--offline` (offline.sh:210).
- `web/src/app/shell/home.component.ts` L27-46 (read-only) -- the home view renders its slots only after `Promise.all(slots.map(slot => slot.component()))` resolves, so `ocu-home` exists before `ocu-task-ways` does.
- `web/src/app/guide/guide-strip.component.html` L2-9, `guide-state.ts` `finished` (L113), `progress.ts` `isFinished` L59-61 (read-only) -- the pill exists only while every present step is done (or waiting). That is in-memory state: no fetch is involved.
- `web/src/app/lots/next-expiring-check.component.ts` L92-107 (read-only; mutation site) -- `answered.set(...)` and then, in the same tick, `guide.report(taskTwoAnswered, ...)`.
- `web/src/app/task-check/task-check.component.ts` L46-51 (read-only) -- the component effect that reports `taskCheckLoaded(task)` when the check is ready. It is the event that steps 5, 7 and 8 need.
- `web/src/app/{on-time,lots,humidity,warehouse}/guide.ts` (read-only) -- the only four guide steps (5-8). Labels: `ontime.guide.label`, `lots.guide.label`, `humidity.guide.label`, `warehouse.guide.label`.
- `ci/install-tier/ipm.sh` -- L256-272 the clean check to rewrite (L267 is the `-ge 1` condition). L22-25 is the header text that says "polled at least once" (update it). L128-138 `run_os_block`/`outcome_line`. L273-286 the ready checks that follow (keep them after the new checks).
- `src/OcuDocket/Ops/Installer.cls` (read-only; mutation sites) -- L102-103 `ScheduleAfterInstall()` and then `RecordInstallEnded()`, inside IPM's transaction. L451-458 `ScheduleAfterInstall`: jobs `AfterInstallJob($Job)` only when `Folder()` is empty and `$TLevel` > 0. L465-480 `AfterInstallJob`: the first check is immediate, `polls` counts only the checks that found the installer in a transaction, and it records `^OcuDocket.Config("afterInstall","polls")` after `AfterInstall()`.
- `module.xml` L39 (read-only) -- `Install` runs at `Phase="Activate" When="After"`, the last call before IPM ends its transaction.
- `src/OcuDocket/Test/Ops/AfterInstallTest.cls` L104-124 (read-only sibling) -- the held-transaction pattern (`TSTART`, one write, `Job`, `TROLLBACK`) that the new ipm.sh check mirrors.
- `ci/install-tier/screen.sh` L30-31 (account), L231 (how next-expiring.spec.ts is run).

## Tasks & Acceptance

**Execution:**
- `web/browser/task-steps.ts` -- export two small helpers and use them in `complete()`. `waysShown(page)` waits until `ocu-task-ways a` (first) is visible. `stepDone(page, label)` waits until `ocu-guide-strip li.step` with the label's text has the class `done`, or until the strip shows its finish pill (`.or()`). `complete()` calls `waysShown` before its `count()`, and `stepDone` after the table is visible and before going home. Update the header comment to state the waits. -- DW-311 cause: the helper judged absence before the ways rendered.
- `web/browser/next-expiring.spec.ts` -- `completeStepFive` calls `stepDone(page, 'ontime.guide.label')` before going home. Add an opt-in `test.beforeEach` that, when `OCD_SCREEN_CPU_RATE` is a number > 1, applies `Emulation.setCPUThrottlingRate` through `page.context().newCDPSession(page)`. Default off. Document it in the file's header comment. Leave the L237 pill and checks-line assertions unchanged. -- DW-311 fix and the slowed condition.
- `web/browser/warehouse-task.spec.ts`, `web/browser/humidity-task.spec.ts` -- in the on-time/lots loop, call `waysShown(page)` before `other.count()` and `stepDone(page, label)` after the table row is visible. -- The same root cause in the sibling loops (Decided in-stage).
- `ci/install-tier/ipm.sh` -- (a) Extract the 120-try `RES after` wait into a function and reuse it. (b) Rewrite the real-install check: pass when `after_line` matches `RES after passed|<integer>` and `ipm_jobs` = 1, with no condition on the number. Keep printing `ipm_after_install_polls=`. (c) Add the held check right after it, on the same stack. In one SC session: `Kill ^OcuDocket.Config("afterInstall")`, `TSTART`, `Set ^OcuDocket.Test("held")=1`, `Set sc=##class(OcuDocket.Ops.Installer).ScheduleAfterInstall()`, `Set child=$ZChild`, `Hang 5`, write `RES held <(sc=1)>|<child>|<$Data(^OcuDocket.Config("afterInstall"))>`, `TROLLBACK`. Then the wait, and the job count again. It passes when `RES held 1|<child>|0` with child > 0, then `RES after passed|<n>` with n ≥ 1, and one job. Print `ipm_held_polls=`. (d) Update header L22-25 to state the two checks. -- DW-469.

**Acceptance Criteria:**
- Given hosted runs 47603023325 and 48119192669, when the spec is read, then Design Notes name DW-311's cause, with the log lines that settle it and the parts marked (inference), and the implement stage records the measured result of its reproduction (before and after) under Design Notes (DW-311).
- Given stack `e170`, when `next-expiring.spec.ts` runs forward, test by test in reverse order, with `OCD_SCREEN_CPU_RATE=6`, and with the stack's container capped by `docker update --cpus 1`, then every run passes with none skipped (DW-311).
- Given the product mutation that removes `this.guide.report(GUIDE_EVENT.taskTwoAnswered, ...)` (stack reloaded), when the run test runs, then it fails at the strip pill assertion. Restored and reloaded, it passes (DW-311).
- Given hosted run 48101797741, when `ci/install-tier.sh --ipm clean` runs locally, then every check passes, including the real-install check (polls not counted) and the held check (polls ≥ 1), and it prints `ipm_after_install_polls=` and `ipm_held_polls=` (DW-469).
- Given the product mutation in `AfterInstallJob` that stops waiting on the transaction (the loop's first statement becomes `Set left = 1 Quit`), when `--ipm clean` runs, then the held check fails. Given the mutation that drops `Do ..AfterInstall()`, then the real-install check fails. Both are restored byte-identical (DW-469).
- Given the Epic 14 triage, when this story is planned, then the triage table below is under Design Notes and no product code changes.

### Review Findings

Code review 1 (2026-12-08, full: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 25 rows, 9 entries: high 1, med 2, low 6.

- [x] [Review][Patch] (high, fix-risk low) A helper test's title says "not skipped", and `screen.sh` fails `next-expiring.spec.ts` whenever its output contains "skipped", so the hosted `--screen` case goes red on every run [web/browser/next-expiring.spec.ts:359; ci/install-tier/screen.sh:237]
- [x] [Review][Patch] (med, fix-risk low) The held check kills the real install's `^OcuDocket.Config("afterInstall")` record and never puts it back: the ready checks read the held job's record, and a held failure also fails them [ci/install-tier/ipm.sh:285-305]
- [x] [Review][Patch] (med, fix-risk med) `completeStepFive` is a hand copy of `complete()`, and no deterministic test reaches its new step-done wait: deleting it stays green at normal speed [web/browser/next-expiring.spec.ts:75-87]
- [x] [Review][Patch] (low, fix-risk low) The spec file's header says the file runs only with a stack and that the CPU knob slows every test; the helper describe runs without a stack and is never throttled [web/browser/next-expiring.spec.ts:9-10,28-31]
- [x] [Review][Patch] (low, fix-risk low) The finish-ordering helper test reads `stamps.home` without waiting for the page's `hashchange` to have stamped it [web/browser/next-expiring.spec.ts:366-368]
- [x] [Review][Patch] (low, fix-risk low) `after_wait` keeps polling for 120 tries after the job has written a final outcome that is not passed, and it now runs twice [ci/install-tier/ipm.sh:268]
- [x] [Review][Patch] (low, fix-risk low) `after_wait` returns only through undocumented globals, and both callers match its success pattern again [ci/install-tier/ipm.sh:264-281,299]
- [x] [Review][Patch] (low, fix-risk low) The "gives null at once" half of the absent-way helper test has no recorded mutation, and it passes with the pre-fix helper too [web/browser/next-expiring.spec.ts:374-377]
- [x] [Review][Defer] (low, fix-risk med) The step 5 and 6 loops in the humidity and warehouse specs are a pre-existing copy of the step sequence, and no deterministic test reaches their `stepDone` calls [web/browser/humidity-task.spec.ts:139-152; web/browser/warehouse-task.spec.ts:107-120]. Deferred: pre-existing copy; it calls the shared waits, so the fix itself lives once. Unifying it means changing two specs that need `--offline` and `--dashboards` runs (DW-482, wontfix-accepted).

Rejected:
- low: a late write by a real-install job still running after a timed-out first wait counts as the held job's: only on a run whose real-install check already failed (the case is red). edge-case-hunter, verification-gap.
- false: the 5 s default bound of `waysShown`/`stepDone` is too short on a slow runner. Every `waysShown` follows an earlier wait that saw the ways, or a return home with the slot imports cached. The done state is set in the same render as the table. Both held at `OCD_SCREEN_CPU_RATE=6`, and the matrix names the default bound. edge-case-hunter.
- low: `stepDone` with a label missing from the catalog matches any done step: every caller passes a literal key the catalog holds, and the fix adds a guard. edge-case-hunter, blind-hunter.
- low: a regression confined to `Install()` that starts a job that does not wait would pass both checks: this is the spec's accepted limit (Design Notes, DW-469; Residual risks), so the fix changes the spec. acceptance-auditor.
- low: the helper tests assert wall-clock bounds (3, 9, 15 s): the bounds are the property they pin (no wait, or a bounded wait), with margins of 4 s or more; loosening them weakens the pins. acceptance-auditor.
- low: a mistyped `OCD_SCREEN_CPU_RATE` is silently off: it is an opt-in manual knob, and the fix adds validation branches. blind-hunter.
- low: the held check holds 5 s instead of waiting for a signal that the job has polled: the 5 s hold is the spec's matrix row (spec-bound); the job's first check is immediate on start, and no start above 1 s was measured (inference). verification-gap.
- false: AC2's `--cpus 1` and reverse legs have no mutation line: Rule 19 asks for one demonstrated mutation per AC, and the rate-6 reproduction is recorded. The helper tests' reverse run is recorded below (Code review stage). verification-gap.
- false: `(sc = 1)` in the held line cannot fail: it is a check on the method's %Status contract, and the held verdict rests on child > 0 and `$Data` 0, which the mutations turned red. verification-gap.
- low: the Verification text still expects "8 passed": editing that text means editing the spec under review; this review's runs are recorded under Code review stage. verification-gap.
- false: the helper tests run only in `--screen`: `default.sh`'s whole-folder run (the `install` job) runs them too. Both jobs run on push only, like every browser spec (AD-22: the browser tier runs on merge). verification-gap.
- false: the CPU throttle never runs in CI: by design, since lead constraint (4) requires that no CI job sets it. verification-gap.
- false: the helper tests depend on `foundCase()` and belong in their own file: `expected/` is in every checkout that runs the file, and the stack tests need it too. Here they run in both `screen.sh` and `default.sh`; the header claims are fixed above. Also low: `screen.sh`'s header and pass text do not name the helper tests (cosmetic, no harm named). blind-hunter, acceptance-auditor.

## Spec Change Log

## Review Triage Log

### 2026-12-08 — Review pass
- verdicts: 23 findings — high 0, medium 0, low 19, false 4, maybe-false 0
- findings:
  - `[low]` `[patch]` blind: waysShown makes complete() throw, not return null, when the home view has no way — the matrix row says a home view with no way fails the wait; only the doc comment on `complete()` said "null with no way": reworded to "null when the rendered ways do not include it".
  - `[low]` `[reject]` blind: stepDone accepts the finish pill and uses the 5 s default — the finish fallback and the default bound are in the matrix (the strip lists no steps once finished); the wait is on state, not a raised timeout, and the table wait before it is 30 s.
  - `[low]` `[reject]` blind: the held check shows only `$ZChild` > 0 and polls >= 1 — the 5 s hold is the spec's stated margin and the job's first check is immediate; a job that never started cannot record polls, so the check fails; stricter floors would be flakier.
  - `[low]` `[reject]` blind: the held check kills the install's passed record before the ready checks — the held job records passed again (observed in four green runs) and a held failure fails the ready checks as well as itself, which only adds noise on an already failed run.
  - `[low]` `[patch]` blind: `after_polls` prints the whole unmatched line on failure — set only when the line matches, so `ipm_after_install_polls=?` prints `?`.
  - `[low]` `[reject]` blind: OCD_SCREEN_CPU_RATE is wired only in next-expiring.spec.ts — the spec asks for it there only, as an opt-in reproduction knob; the siblings use the same helpers.
  - `[low]` `[patch]` edge: same claim as the first row (no way throws a timeout) — the same doc comment fix.
  - `[low]` `[reject]` edge: both waits use the 5 s default — same as the second row.
  - `[false]` `[reject]` edge: stepDone times out when the guide is off — every caller runs with the guide on (the specs set the steps list first), and a guide that is off has no strip to wait for.
  - `[false]` `[reject]` edge: hasText substring match lets another done step satisfy the wait — the four step labels (Supplier performance KPI, Next-expiring lot API, Humidity alerts, Warehouse dashboard) share no substring.
  - `[low]` `[reject]` edge: a job that starts over 5 s late records polls 0 on a slow runner — the first check is immediate on start and the spec records the 5 s hold as the margin (inference); no measured start above 1 s.
  - `[low]` `[reject]` edge: `$ZChild` is not checked for liveness — a job that dies at once records nothing and the check fails on the missing record.
  - `[low]` `[reject]` edge: a timed-out real-install wait followed by the Kill — only on a path where the real-install check has already failed.
  - `[low]` `[patch]` edge: `after_polls` garbage on failure — same fix as the fifth row.
  - `[low]` `[reject]` edge: the Kill replaces the install's own record — the ready checks read "passed for the install that ended last", which the held run records again; they pass.
  - `[low]` `[reject]` edge: `$Data` is sampled once at the end of the hold — the mutation that stops the wait went red on it (`RES held 1|child|11`), so one sample at the end is enough to pin the claim.
  - `[false]` `[reject]` edge: the mutation is caught by the recorded-nothing pattern, not by polls — the AC says the held check fails under that mutation, and it does.
  - `[low]` `[patch]` verification-gap: the real-install pass text claims an ordering it does not assert — reworded to the outcome it asserts; that nothing observes IPM's real transaction is the spec's accepted limit (Design Notes, DW-469 diagnosis), by-design.
  - `[low]` `[reject]` verification-gap: no mutation line for the warehouse and humidity loops — no acceptance criterion pins them (Decided in-stage, same helpers); they ran green under `--dashboards` and `--offline`; a throttle there would need install-tier changes outside the spec.
  - `[low]` `[reject]` verification-gap: the held check has no precondition or readiness signal — a missing install record makes it fail with its own message, and the margin is the spec's.
  - `[low]` `[patch]` verification-gap: `after_polls` garbage on failure — same fix as the fifth row.
  - `[low]` `[reject]` verification-gap: the run test does not assert steps 7 and 8 returned non-null — pre-existing, and the pill assertion fails when a step is skipped, which is the failure this story waits on.
  - `[false]` `[reject]` verification-gap: Auto Run Result reads ready-for-dev — the finalize step writes it.
- patched after triage: `ci/install-tier/ipm.sh` (poll count set only on a match; the real-install pass text), `web/browser/task-steps.ts` (doc comment). `--ipm clean` run again (rc=0, 41 PASS, polls 1 and held polls 5), static checks and python unit tests green.

## Design Notes

**ADs:** AD-17 (the installer starts nothing in the production until the package manager's own transaction has ended: the guarantee that DW-469's checks assert), AD-22 (tests name a state, in tiers; browser and install tiers), AD-23 (`ci/stack.sh` is the only way to start a stack), AD-18 (the screen is an Angular app; read-only here).

**DW-311 diagnosis (from the hosted logs).**
- Evidence: in both runs the run test passed the row's mark (`rows.first().locator('ocu-status-pill')` reads "Matches the README", L234; L252 at 027c223). It then failed at `locator('ocu-guide-strip ocu-status-pill')`, `Expected: "Done"`, `Timeout: 5000ms`, `Error: element(s) not found`. Times: 2026-12-06T03:40:44Z (027c223, L255) and 2026-12-08T17:54:30Z (3c32814, L237). Summaries: "1 failed, 3 did not run, 4 passed (14.4s)" and "(16.0s)". On 027c223 the unchanged rerun (attempt 2) passed. The runs kept no trace (only a `release-tree` artifact). The `error-context.md` the log names was not uploaded.
- What the logs settle: the run completed, the mark rendered, and the strip was not at its finish for 5 s. `guide.report(taskTwoAnswered)` runs in the same tick as `answered.set` (`next-expiring-check.component.ts` L101-102), so step 6's event was reported. The pill exists only inside `@if (finished())`, which is in-memory state (no fetch, no state-version refetch, no frame poll). So a present step other than 6 (5, 7 or 8) was not done.
- Cause (inference, from the code): `complete()` in `task-steps.ts` (L27), and on 027c223 the spec's own `completeStepEight`, decides whether its way exists with `way.count()`, which does not wait. It runs right after the previous helper's `expect(ocu-home).toHaveCount(1)`. `HomeComponent` creates `ocu-home` first and renders its slots, the ways among them, only after the async `slot.component()` imports resolve and a later change detection runs. A slow runner can read the count in that gap, get 0, skip the step silently (it returns `null`), and leave the strip unfinished. Both failing versions had the pattern for a step after step 5 (step 8 on 027c223, steps 7 and 8 on 3c32814). Other leads ruled out: the strip does not refetch, the task check's reload reports the same event again (a first record is kept), and features come from compiled area classes (stable).
- The window is in the browser, so the slowed condition is CDP CPU throttling (`OCD_SCREEN_CPU_RATE`), not only a server CPU cap. The epic AC's server CPU cap run is kept as well.
- Reproduction (implement stage; record the counts here): with the knob added and the old helpers, run the run test (`file:line`) 3 times at rate 6, then again with the fix. Expected: at least one red at the pill before the fix, 3 green after. If the old helpers never go red, write that down: the cause stays (inference). The waits still make each test wait on the state it asserts, so it is not a HALT.
- Reproduction result (implement stage, stack `e170`, run test only, `OCD_SCREEN_CPU_RATE=6`, old helpers): 3 of 3 runs red, each at the strip pill (`Expected: "Done"`, 5000 ms, `element(s) not found`; 9.6 s in run 1). Control, old helpers and no throttling: 1 of 1 green (2.6 s). With the fix at rate 6: 3 of 3 green (3.1 s to 3.6 s). The measured result shows the old helpers fail under a slowed browser and the waits cure it; it does not show which of the two helpers' reads lost the race (that stays (inference)).
- Bound: after the fix, every other step is confirmed done before the run, and the finish follows from step 6's report in the same render, so the default 5 s at L237 follows the product's promise. Strip readiness is in-memory.

**DW-469 diagnosis (from the hosted log).** `FAIL clean: the step after the install: 'RES after passed|0', jobs '1'` then `ipm_after_install_polls=0` (2026-12-08T16:11:08Z, run 48101797741, job ipm-install, head c4877035). Every other clean check passed, including the ready checks and the upgrade. The same case passed locally with polls 1 (ledger evidence), and ipm-install passed on run 48119192669. `AfterInstallJob` checks immediately on start and counts only the checks that found the installer in its transaction. `Install()` schedules the job as its second-to-last step and runs at `Activate`/`After`, so the remaining transaction is IPM's short end-of-load work. polls 0 means the transaction ended before the job's first check. That is correct behavior: the old check asserted the outcome of a race, and the guarantee (AD-17) is intact. The real transaction's length cannot be seen from outside without reading the journal, so the check does not count polls on the real install. It counts them on a transaction the test holds for 5 poll intervals through the same `ScheduleAfterInstall()`, with the same `InTransaction` condition the job reads.

**Decided in-stage:**
- DW-469 measures with a held transaction (5 s, mirroring `AfterInstallTest` L104-124) instead of journal timestamps. This is smaller and deterministic.
- `Job` without a timeout returns once the child has started (inference). The 5 s hold is the margin for the job's first check.
- DW-311's fix also covers `warehouse-task.spec.ts` and `humidity-task.spec.ts` (the same root cause, 2 lines each, test-only). One canonical fix per root cause.
- `OCD_SCREEN_CPU_RATE` is a permanent opt-in knob (default off), so the slowed run can be repeated.
- `waysShown` waits on the first way link only (`ocu-task-ways a`, first): the ways component renders all its links in one pass, so one visible link means the list has rendered. `stepDone` judges the strip through `li.step.done` with the step's label, or the finish pill, whichever comes first.
- The held check's session sets `Kill ^OcuDocket.Config("afterInstall")` before `TSTART`, so the record it reads back during the hold (`$Data` 0) can come only from a job that ran inside the hold. The wait function (`after_wait`) sets `after_line`, `after_polls` and `ipm_jobs`; both checks use it.
- `ci/release-tree.sh` archives HEAD unless `--ref` names a tree. A product mutation is built into a tree with a throwaway index (`GIT_INDEX_FILE` in the scratchpad: `git read-tree HEAD`, `git add -A`, `git write-tree`, as `ci/stack.sh up` does) passed as `--ref`; a tree built at HEAD does not hold the mutation (a first DW-469 race run on such a tree stayed green and was discarded). `browser/task-check.spec.ts` and `browser/guide.spec.ts` serve `web/dist-gallery`: it was built once with `node tools/generate.mjs && ng build --configuration gallery` (ignored by git).
- The mutation for "step 6 never done" is a product edit plus `ci/stack.sh reload --name e170` (2 reloads). This is the only way to change the bundle the stack serves.

**Integration ACs (Rule 1):** No new service, module or shared component. No consumers in this story. **Consumes:** the served screen (`e170`) and the IPM install on bare stacks. **Extend, don't copy (Rule 2):** `waysShown` and `stepDone` extend `task-steps.ts`'s `complete()` and are reused by the three specs. The ipm.sh wait loop becomes one function used by both checks. The held check mirrors the `AfterInstallTest` sibling and does not copy it, because it runs on the IPM install.

**Footprint extensions (report):** `web/browser/task-steps.ts`, `web/browser/next-expiring.spec.ts`, `web/browser/warehouse-task.spec.ts`, `web/browser/humidity-task.spec.ts`, `ci/install-tier/ipm.sh`. None is held or contended, and `lib.sh` is untouched. `ci/tests/addendum.test.sh` L205 pins E-115's recorded "poll count was 1" text. That is a past measurement and stays.

**Triage (Epic 14 retro triage, 2026-12-08):**

| Item | Source | Disposition |
|---|---|---|
| DW-311 next-expiring step 6 flake | ledger, Planner ruling | own:17-0 |
| DW-469 ipm.sh step-after-install poll race | ledger, Planner ruling | own:17-0 |
| DW-216 CloseDue only for open issues | ledger (9-2) | terminal:wontfix-accepted (reopen_if a kind moves an issue to a workflow status) |
| DW-479 hosted tier2 ChangesTest / humidity-task | ledger (burndown) | kept for Epic 12 Story 12.4 (merge gate routing; needs Core.Clock.Ticks) |
| DW-230, DW-264 | ledger | skipped: waiting on owner items U-99, U-94 |
| Epic 14 retro A-1, A-2 | retro action items | orchestrator and other runners (process); A-1's lessons carried into this epic's stage rules |
| Epic 14 retro A-3 / DW-449 | retro, ledger | terminal: decided at the merge gate (wontfix-accepted, AD-27 kept) |
| DW-450 tier 3 helper duplication | retro finding 9 | terminal: wontfix-accepted |

## Verification

`$S` is the session scratchpad. Every command is its own foreground call with `timeout: 600000`. Calls over about 180 s are moved to the background: wait for the completion notification, and write the output to `$S/<name>.log`. Browser commands run from `web/` with `OCD_SCREEN_STACK=e170 OCD_SCREEN_URL="<url= from up>/ocudocket/" OCD_SCREEN_USER=… OCD_SCREEN_PASSWORD=…` (the account is at screen.sh:30-31 and is never echoed).

**Commands:**
- (loop) `TMPDIR=$S bash ci/stack.sh up --name e170` -- expected: rc=0, url= printed. Run it once per session, and `TMPDIR=$S bash ci/stack.sh down --name e170` when the work is done.
- (loop) `node_modules/.bin/playwright test browser/next-expiring.spec.ts` -- expected: 8 passed, none skipped (forward).
- (loop) reverse: one call that runs `browser/next-expiring.spec.ts:<line>` for each test, from the last (L304 after this story) to the first (L127), in sequence -- expected: each 1 passed.
- (loop) `OCD_SCREEN_CPU_RATE=6 node_modules/.bin/playwright test browser/next-expiring.spec.ts` -- expected: 8 passed.
- (once) `docker update --cpus 1 <e170 project>-iris-1`, then the forward run, then `docker update --cpus 0 <same container>` -- expected: 8 passed. Use only the container `up` named.
- (once) on `e170`: `browser/task-check.spec.ts`, then `browser/guide.spec.ts` -- expected: passed (shared surfaces).
- (once) `TMPDIR=$S bash ci/release-tree.sh $S/t170`, then `TMPDIR=$S bash ci/install-tier.sh --tree $S/t170 --dashboards`, and `... --offline` in its own call -- expected: `warehouse-task.spec.ts` and `humidity-task.spec.ts` PASS lines, 0 FAIL.
- (loop) `TMPDIR=$S bash ci/release-tree.sh $S/t170` (after each source change), then `TMPDIR=$S bash ci/install-tier.sh --tree $S/t170 --ipm clean > $S/ipm-clean.log 2>&1; echo rc=$?` -- expected: rc=0, 0 FAIL, `ipm_after_install_polls=` and `ipm_held_polls=` with a value ≥ 1.
- (once) `bash ci/static-checks.sh` and `bash ci/tests/python-unit.test.sh` -- expected: pass. Also run the web lint/typecheck that static-checks runs on `web/browser/**`.

**Mutations (Rule 19; each backed up in `$S`, restored with `cp`, and `git status --short` and `git diff --stat` unchanged afterwards):**
- DW-311 race: the reproduction above (old `complete()` and `completeStepFive` with no waits, at `OCD_SCREEN_CPU_RATE=6`) → the run test is red at L237, or is recorded as not reproduced.
- DW-311 state: delete `this.guide.report(GUIDE_EVENT.taskTwoAnswered, checkSummary(check.data));` in `web/src/app/lots/next-expiring-check.component.ts`, run `TMPDIR=$S bash ci/stack.sh reload --name e170`, run the run test → red at the strip pill. Restore and reload → green.
- DW-469 race: in `Installer.cls` `AfterInstallJob`, make the loop's first statement `Set left = 1 Quit`, then rebuild the tree and run `--ipm clean` → `FAIL` on the held check (polls 0).
- DW-469 state: in `AfterInstallJob`, delete `Do ..AfterInstall()`, rebuild, run `--ipm clean` → `FAIL` on the real-install check.

**Mutation results (Rule 19, applied and observed in the implement stage; each file backed up in the scratchpad and restored with `cp`, `git status --short` unchanged):**
- mutation: old `complete()` and `completeStepFive` without the waits, `OCD_SCREEN_CPU_RATE=6` -> the run test (`next-expiring.spec.ts`, "the run shows the call's own sentence...") went red at the strip pill assertion, 3 of 3 runs.
- mutation: delete `this.guide.report(GUIDE_EVENT.taskTwoAnswered, ...)` in `web/src/app/lots/next-expiring-check.component.ts`, `ci/stack.sh reload --name e170` -> the run test went red at the strip pill assertion (`next-expiring.spec.ts:247`, `Expected: "Done"`); restored, reloaded, the whole spec 8 passed.
- mutation: `AfterInstallJob` loop's first statement `Set left = 1 Quit` (tree built from the working tree with `--ref`), `--ipm clean` -> the held check went red (`RES held 1|<child>|11`: the step was recorded inside the hold; `polls` 0); the real-install check went red too (the job quit before the install ended and recorded nothing).
- mutation: delete `Do ..AfterInstall()` in `AfterInstallJob`, `--ipm clean` -> the real-install check went red (`RES after |`, 0 jobs), with the held check and the checks that depend on the recorded step.

**QA stage (Rule 19; each file backed up in the scratchpad and restored with `cp`, `git status --short` and `git diff --stat` unchanged afterwards):**
- (QA) `web/browser/next-expiring.spec.ts`, describe "the step helpers wait on the state they need" (4 tests, no stack: a synthetic home view and strip on a routed page; they run with the spec in `screen.sh`). They pin the helper contracts the stack runs could not show.
- mutation: delete `await waysShown(page);` from `complete()` -> "a way that renders late is found..." (got null, expected true) and "a way that is not among the rendered ways..." (no-way page resolved instead of failing) went red.
- mutation: delete `await stepDone(page, label);` from `complete()` -> "home waits until the strip shows the step done..." (home stamp before done stamp) and "a step that never reads done..." went red.
- mutation: `stepDone` without `.or(finished)` -> "home waits ..., and a finish with no step listed counts" went red (`the strip shows "Humidity alerts" done`, 5 s).
- mutation: `stepDone`'s done locator without the label -> "a step that never reads done fails with its label, even when another step reads done" went red (resolved instead of rejected).
- mutation: `waysShown` with `{ timeout: 0 }` -> the no-way test went red (test timeout 60 s): the wait is bounded by the default, and a rendered list without the way gives null at once.
- mutation: remove the `guide.report(taskCheckLoaded(...))` call in `web/src/app/task-check/task-check.component.ts` (product mutation, `ci/stack.sh reload --name e170q`) -> the run test went red at `completeStepFive` (`next-expiring.spec.ts:80`, `the strip shows "Supplier performance KPI" done`, 5 s), not later at the pill: the finish pill cannot let a never-done step through, because no step of the guide has a `waiting` hook (only `progress.ts` and `guide.spec.ts` use one), so the pill exists only when every present step is done. Restored, reloaded, 12 passed.
- mutation: `Set polls = polls + 1` -> `Set polls = polls + 0` in `AfterInstallJob` (tree from a throwaway index with `--ref`), `--ipm clean` -> only the held check went red (`RES held 1|<child>|0`, then `RES after passed|0`, `ipm_held_polls=0`); the real-install check passed with `ipm_after_install_polls=0`. This pins the held check's polls-at-least-1 clause, which the earlier mutations did not reach (they went red on the recorded-nothing pattern).
- Not added: a tier 1 test of `ipm.sh`'s output parsing. The parsing is inside `after_wait`, which reads a live stack session; the held and real-install mutations above exercise it on the real path.

**Code review stage (Rule 19; the file backed up in the scratchpad and restored with `cp`; `git status --short` and `git diff --stat` unchanged afterwards):**
- mutation: `await expect(way).toBeVisible();` before `count()` in `complete()` -> "a way that is not among the rendered ways gives null at once..." went red (`toBeVisible` on the absent way, 5 s). This pins the null-at-once half, which the earlier `waysShown` mutations did not reach.
- mutation: delete `await stepDone(page, label);` from `complete()`. Step 5 now runs through it too (`completeStepFive` is exported from `task-steps.ts`, built on `complete()`), so this deletion removes step 5's wait as well -> "home waits until the strip shows the step done..." went red (`stamps.done` undefined when home was reached).
- run (no stack): the four helper tests, forward 4 passed and one by one in reverse 4 of 4 passed. `screen.sh`'s check (rc 0, the file named, no "skipped") passes on their output.
- run (stack `e170r`, `OCD_STACK_CAP=8`; removed after): `next-expiring.spec.ts` forward 12 passed, and `screen.sh`'s check passes. At `OCD_SCREEN_CPU_RATE=6`, 12 passed. Reverse, one test per call from L369 to L109: 12 of 12 passed.
- run: `ci/install-tier.sh --tree <HEAD release tree> --ipm clean` gave rc=0, 42 PASS, 0 FAIL, `ipm_after_install_polls=1`, `ipm_held_polls=5`, and the new check "the real install's record of the step after the install is back (passed|1)". `ci/tests/python-unit.test.sh` (901 tests), `ci/static-checks.sh` and `ci/tests/install-tier-cli.test.sh` are green.

**Shared surfaces:** `web/browser/task-steps.ts` (used by `next-expiring.spec.ts` and `warehouse-task.spec.ts`), the guide strip's step states and finish (read by `guide.spec.ts` and `task-check.spec.ts`), and the `RES after`/`ipm_after_install_polls=` lines of `ipm.sh` (no other test reads them). No list, menu, roster, schema or count changes. Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** DW-311: the step helpers wait on the state they need (`waysShown` before a way's presence is judged, `stepDone` before going home), in `task-steps.ts`, `next-expiring.spec.ts`, `warehouse-task.spec.ts` and `humidity-task.spec.ts`; an opt-in `OCD_SCREEN_CPU_RATE` knob slows the browser. Reproduction at rate 6: old helpers 3 of 3 red at the pill, fixed helpers 3 of 3 green. DW-469: `ipm.sh` judges the real install by its outcome (polls recorded, one job) and adds a held-transaction check that requires polls of at least 1. No product code changed.

**Files changed.** `web/browser/task-steps.ts` (two exported waits, used by `complete()`), `web/browser/next-expiring.spec.ts` (step 5 wait, CPU knob), `web/browser/warehouse-task.spec.ts` and `web/browser/humidity-task.spec.ts` (waits in the on-time/lots loops), `ci/install-tier/ipm.sh` (wait function, real-install check, held check), this spec (Design Notes, Verification mutation results, triage log).

**Footprint extensions (outside Epic 17's footprint, none held or contended):** `web/browser/task-steps.ts`, `web/browser/next-expiring.spec.ts`, `web/browser/warehouse-task.spec.ts`, `web/browser/humidity-task.spec.ts`, `ci/install-tier/ipm.sh`.

**Review.** 23 findings from four layers (the intent audit gave a description, no findings): patches applied 3 entries (6 rows, all low): doc comment, poll count printed only on a match, real-install pass text; items deferred 0; rejected 17 rows with reasons in the triage log (13 low, 4 false). Follow-up review recommended: false (no high or medium patched).

**Verification.** On stack `e170`: `next-expiring.spec.ts` forward 8 passed, reverse (L304 to L127, one test per call) 8 of 8 passed, at `OCD_SCREEN_CPU_RATE=6` 8 passed, with `docker update --cpus 1` 8 passed (cap lifted after); `task-check.spec.ts` 3 passed and `guide.spec.ts` 3 passed. `--ipm clean` rc=0, 41 PASS, 0 FAIL, polls 1, held polls 5 (twice: before and after the patches; the second call used `OCD_STACK_CAP=8` because other worktrees hold four stacks). `--dashboards` and `--offline` all checks passed (`warehouse-task.spec.ts` and `humidity-task.spec.ts` PASS lines). `ci/static-checks.sh`, `ci/tests/python-unit.test.sh` (901 tests) and `ci/tests/install-tier-cli.test.sh` green. The four mutations were applied and observed red by the implement stage (Verification, Mutation results). `e170` and every install-tier project were removed (`docker compose ls -a | grep ocd-epic-17` is empty).

**Residual risks.** The real-install check no longer observes IPM's own transaction (the spec's accepted limit). Hosted run results are not in this story; the lead starts CI. `ExecutorTest`'s known-red timing method was not run here.
