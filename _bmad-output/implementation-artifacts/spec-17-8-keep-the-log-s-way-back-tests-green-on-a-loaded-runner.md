---
title: "Story 17.8: Keep the log's way-back tests green on a loaded runner"
type: 'bugfix'
created: '2026-12-10'
status: 'done'
baseline_revision: '2cb732fdfebca2420117564113b1475f20e3a415'
baseline_commit: '2cb732fdfebca2420117564113b1475f20e3a415'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-17-context.md'
warnings: [oversized]
deferred:
  - summary: >-
      One shared-components test leaves jsdom's animation frames dead for every later spec file in the same vitest worker, so any future test that waits on a real jsdom frame (or on jsdom's focus fixup) can time out on a one-worker runner.
    evidence: |-
      Measured in plan (docker --cpus=1): `ng test --include shared-components.spec.ts --include settled-decision.spec.ts --filter "takes no focus when it renders|WAY BACK"` reproduces the four 5000 ms timeouts; that test fakes setInterval, and jsdom keeps the fake interval handle for its rendering loop. Out of Story 17.8's footprint (web/src/app/log/**), so it is not edited here.
    location: >-
      web/src/app/shell/shared-components.spec.ts:497
    severity: low
  - summary: >-
      No test in settled-decision.spec.ts asserts that ScrollKeeper.place() asks for its frame before it calls scrollTo, so a keeper that dropped the frame wait would still pass all 24 tests.
    evidence: |-
      Pre-existing: the file never asserted the frame (the real frame was equally unobserved before the story), and M1-M4 target the position logic. The new spy in the WAY BACK beforeEach could be kept as a const and checked with mock.invocationCallOrder against the scrollTo spy; changed-figures replay frames in the same describe would be answered by the same spy, so the assertion needs a keeper-only filter.
    location: >-
      web/src/app/log/settled-decision.spec.ts:283
    severity: low
---

<intent-contract>

## Intent

**Problem:** On a one-CPU runner (hosted run 48681773968, job `static`; local repro `docker run --cpus=1 node:26.13.1-bookworm-slim`), the four WAY BACK tests of `web/src/app/log/settled-decision.spec.ts` (lines 305, 325, 341, 355) time out at 5000 ms (DW-589). **Cause (measured in plan):** `ScrollKeeper.place()` waits for one `requestAnimationFrame`, and in that run jsdom never calls the frame back. Angular's vitest runner sets `isolate: false`, and with one CPU every spec file shares one worker and one jsdom window. jsdom runs its frames on a Node `setInterval` that it creates once and keeps. The shared-components test "takes no focus when it renders and is still shown after ten minutes, with no timer" (`shell/shared-components.spec.ts:497`) fakes `setInterval`, and jsdom then keeps a fake interval that never fires on real time, so every later frame in that worker waits forever. `frame.whenAnswered()` (a stub) and `app.whenStable()` do settle.

**Approach:** The WAY BACK tests answer the frame themselves: a `requestAnimationFrame` spy in the describe's `beforeEach` that calls back on a microtask. No timeout is raised, and `scroll-keeper.ts` is unchanged because its waits are correct in a browser.

## Boundaries & Constraints

**Always:**
- Edit only `web/src/app/log/settled-decision.spec.ts`.
- The scroll keeper under test stays the real one. Its order is unchanged: first answer, then stable render, then one frame, then `scrollTo`.
- The stub is a `vi.spyOn`, restored by the file's existing `afterEach` (`vi.restoreAllMocks()`).
- Every test in the file passes on a fresh environment, in either order.

**Never:**
- No change to any test timeout, `vi.waitFor` interval or vitest/Angular test option. Do not use `isolate: true` or `--max-workers` as the fix.
- No edit to `web/src/app/shell/shared-components.spec.ts` or any other file outside the footprint. If one becomes necessary, HALT with an `intent gap` that names the file.
- Do not touch any contended path: `ci/install-tier.sh`, `ci/tests/install-tier-cli.test.sh`, `install.sh`, `ci/install-tier/lib.sh`, `ci/tests/addendum.test.sh`, `demo/**` or `.github/workflows/ci.yml`.
- No production change to `scroll-keeper.ts`. Its frame wait is where the position is applied over a painted page.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Loaded runner (DW-589) | Full `ng test` in docker with `--cpus=1`. `shared-components.spec.ts` runs earlier in the same worker. | All 24 tests of `settled-decision.spec.ts` pass, each WAY BACK test in well under 1 s. | Before the fix, the four tests time out at 5000 ms. |
| Poisoned pair | The `--include` pair plus `--filter "takes no focus when it renders\|WAY BACK"`, with `--cpus=1`. | 7 pass. | Before the fix, the four tests time out. |
| File alone / unloaded host | `--include src/app/log/settled-decision.spec.ts` on macOS. | 24 pass. | none |
| Behavior broken | Each mutation M1-M4 is applied to `scroll-keeper.ts`. | Its named test goes red with an `AssertionError` on `lastScroll()`, not with a timeout. | Revert with `git checkout -- web/src/app/shell/scroll-keeper.ts`. |

</intent-contract>

## Code Map

- `web/src/app/shell/scroll-keeper.ts:112-122` -- `place()`: `frame.whenAnswered()` → `app.whenStable()` → `this.window.requestAnimationFrame` → `scrollTo`. `this.window` is `document.defaultView`. Under vitest it carries the bound global `requestAnimationFrame`, so a spy on `window.requestAnimationFrame` reaches it (measured). Read-only in this story.
- `web/src/app/shell/scroll-keeper.ts:125-128` -- `whenPlaced()`: `app.whenStable()`, then the latest `place()`. This is what `placed()` in the spec awaits.
- `web/src/app/log/settled-decision.spec.ts:271-298` -- WAY BACK `describe`, whose `beforeEach` stubs `scrollY` and spies on `scrollTo`. The new frame spy goes beside the `scrollTo` spy.
- `web/src/app/log/settled-decision.spec.ts:20-24` -- file header that lists what is real and what is stubbed. Add the frame stub to it.
- `web/src/app/log/settled-decision.spec.ts:71-74` -- the file's `afterEach` `vi.restoreAllMocks()` restores the spy.
- `web/node_modules/jsdom/lib/jsdom/browser/Window.js:612-700` -- `scheduleRenderingUpdate` creates `renderingUpdateNodejsInterval` with the global `setInterval` only while the handle is null. A fake handle never fires, and its callbacks never drain, so the handle is never reset. Read-only evidence.
- `web/node_modules/@angular/build/src/builders/unit-test/runners/vitest/plugins.js:~202` -- the project default `isolate: false`. Read-only evidence.
- `web/src/app/shell/shared-components.spec.ts:497` -- the test that poisons the frames: `vi.useFakeTimers({ toFake: [... 'setInterval', 'clearInterval'] })` with a focused element in `document.body`. The exact jsdom call inside it (the focus fixup or a frame) is inference. Out of footprint, read-only.
- `web/src/app/shell/changed-figures.spec.ts:98` -- sibling that fakes frames with `vi.useFakeTimers({ toFake: ['requestAnimationFrame', ...] })` and `advanceTimersToNextFrame`. It is not reused; see Design Notes.

## Tasks & Acceptance

**Execution:**
- `web/src/app/log/settled-decision.spec.ts` -- In the WAY BACK `beforeEach`, add `vi.spyOn(window, 'requestAnimationFrame').mockImplementation((callback) => { queueMicrotask(() => callback(0)); return <a counter>; })`. Add a one-line comment saying what it needs: jsdom's own frames run on a Node interval that another spec file in the same worker can leave dead, so the test answers the frame itself. Add "`requestAnimationFrame` answered on a microtask" to the file header's list of stubs. -- This settles the one wait that never ended (DW-589).
- No other file changes.

**Acceptance Criteria:**
- Given the full `npx ng test --watch=false` of `web/` in `node:26.13.1-bookworm-slim` with `--cpus=1` (Verification 4), when it runs, then every test of `settled-decision.spec.ts` passes, and the only failure allowed is the copy-only `shared-components.spec.ts` "the shell entries of the shared components use the wording EXPERIENCE gives, quoted there". (DW-589)
- Given the poisoned pair (Verification 3), when it runs before and after the edit, then before the edit the four WAY BACK tests time out, and after it all 7 selected tests pass. This shows that the frame was the wait that never ended.
- Given each mutation M1-M4 (Verification, Mutations), when the file runs alone, then the named test fails on its `lastScroll()` assertion, and the working tree is unchanged after the revert.
- Given the full local `npx ng test --watch=false` and `bash ci/tests/web.test.sh`, when they run, then both are green.

### Review Findings

Code review 2026-12-10 (full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; diff `2cb732fd` to the working tree, `_bmad-output/` excluded). 7 entries (1 med, 6 low) from 19 raw findings (blind-hunter 4, edge-case-hunter 5, verification-gap 5, acceptance-auditor 5); 5 rejected.

- [x] [Review][Patch] The leak check is not self-contained (MED, in-story, fix-risk low: a test-only move, Rule 19 hermeticity). The FRAME STUB test passes without having seen a spy when WAY BACK has not run before it (`--filter`, `.only`, shuffle). It takes its baseline when the module loads, which another file in an `isolate: false` worker can set. It checks only once, after CARRIED PRESS. Fix: every WAY BACK test checks its own restore with `onTestFinished` (which vitest runs after every `afterEach`) against the frame function the window held just before its spy. [web/src/app/log/settled-decision.spec.ts:27-28,461-466] (blind-hunter+edge-case-hunter+verification-gap)
- [x] [Review][Patch] QA's describe makes the spec's counts false (LOW, fix-risk low). Its title contains "WAY BACK", so command 3's filter selects 8 tests, not 7, and the file has 25 tests, not the 24 that the I/O matrix, command 1 and Shared surfaces state. The first patch removes the describe. [web/src/app/log/settled-decision.spec.ts:461] (acceptance-auditor)
- [x] [Review][Patch] "FRAME STUB" and `loadedFrame` read as being about the `Frame` service stub (`frame`, line 37) (LOW, fix-risk low). The first patch removes both names. [web/src/app/log/settled-decision.spec.ts:28,461] (blind-hunter)
- [x] [Review][Patch] The comment says the test answers "the frame", but the spy answers every frame asked for in the describe, including Angular's zoneless scheduler (`scheduleCallbackWithRafRace` calls the global `requestAnimationFrame` on every tick) (LOW, fix-risk low, comment only). [web/src/app/log/settled-decision.spec.ts:285] (blind-hunter+edge-case-hunter+verification-gap+acceptance-auditor)
- [x] [Review][Patch] The evidence for AC 1 and AC 4 predates QA's change (LOW, fix-risk low). Re-run on the final patched tree on 2026-12-10. Command 4 (docker `--cpus=1`, `ocd-epic-17-cr178`, `--rm`): 906 passed and 1 failed, the allowed copy-only `shared-components.spec.ts` test; `settled-decision.spec.ts` 24 of 24 in 361 ms. Command 5: rc 0, 38 files, 907 tests. Command 6: rc 0, 30 PASS, no FAIL. F-14: `ci/tests/python-unit.test.sh` rc 0 (1255 tests) and `ci/static-checks.sh` rc 0 (45 PASS). No container is left. (acceptance-auditor)
- [x] [Review][Patch] AC 1 has no `mutation:` line of its own (LOW, Rule 19; closed in this pass under `## Verification`). (verification-gap)
- [x] [Review][Defer] No test shows that the frame the spy answers is the keeper's, or that the frame comes before `scrollTo`. Removing the spy goes red only on a loaded runner. The `invocationCallOrder` idea in this spec's `deferred` list would also be met by the frames Angular's scheduler asks for, so the check needs a test that holds the frames and then releases them. [web/src/app/log/settled-decision.spec.ts:283] — deferred: pre-existing (Story 17.2's keeper was equally unobserved); occurrence on DW-591 (verification-gap)

Rejected:
- `false` (blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor): the spy's ids reach jsdom's real `cancelAnimationFrame` through Angular's cleanup, which is said to drop a live frame or reset jsdom's interval for later files. Neither happens. jsdom's handles in a worker are far past the spy's per-test 1..N by the time WAY BACK runs, and every frame in a WAY BACK test goes through the spy. A real frame that is still pending exists only in a poisoned worker, where it never fires anyway. `stopRenderingUpdatesIfIdle` clears the interval only when nothing is pending and no focus fixup is pending, which is jsdom's own idle stop; in a poisoned worker the fixup is pending, so it clears nothing. The remaining part, that a frame the spy has queued cannot be cancelled, is `low` and unlikely: a cancel would have to come in the same synchronous job as the request, and Angular's cleanup cancels only after the callback has run, having set it to a no-op. The fix would add a guard.
- `low` (edge-case-hunter): every Angular tick in WAY BACK runs on a microtask, not on a macrotask race. This is spec-bound (Design Notes, decided in-stage 2). No assertion depends on macrotask pacing, and M1-M4 still go red.
- `low` (blind-hunter): the comment does not name the poisoning file or DW-590. Rule 14 says comments state the contract, not the history. DW-590 carries the link and its `reopen_if`.
- `false` (acceptance-auditor): `vi.waitFor` at lines 186, 391 and 404 is said to depend on the wall clock. Each one polls the state it asserts, which is the epic's prescribed pattern. None of them is a DW-589 test. They passed at `--cpus=1` in the implement full run and in this review's pair run (71 ms and 64 ms). The spec's Never list keeps their limits.
- `false` (verification-gap): AC 4 has no `mutation:` line. AC 4 is a no-regression run: the suite itself pins it, and there is nothing to mutate.

## Spec Change Log

## Review Triage Log

### 2026-12-10 - Review pass
- verdicts: 8 findings - high 0, medium 0, low 5, false 3, maybe-false 0
- findings:
  - `[false]` `[reject]` Blind: the new frame spy is never restored - the file's top-level `afterEach` calls `vi.restoreAllMocks()` (settled-decision.spec.ts:72-73), which restores every `vi.spyOn` of every describe, and the file's later describes then see the real frame.
  - `[false]` `[reject]` Blind: the CARRIED PRESS describe depends on the real keeper and the dead frame - it never starts the keeper (`ScrollKeeper.start()` is called only in the WAY BACK `beforeEach`), so no placement waits for a frame there.
  - `[low]` `[reject]` Blind: the stub passes timestamp 0 and `cancelAnimationFrame` is not stubbed - `scroll-keeper.ts` calls `requestAnimationFrame` once (line 120), ignores the timestamp, and never cancels; a guard for a call it does not make is not worth adding.
  - `[low]` `[reject]` Blind: no regression guard names the poisoning spec - Never-list forbids editing other files; the comment states what the test needs, and the poisoning test is already in the spec's `deferred` list.
  - `[low]` `[defer]` Edge: the spy answers every caller, and a keeper that skipped the frame still passes - same root cause as the verification-gap finding below (the frame is not asserted); pre-existing, deferred as one item.
  - `[low]` `[defer]` Verification-gap: nothing asserts the frame is requested before `scrollTo`; M1-M4 all target position logic - pre-existing (the frame was equally unobserved with the real frame), recorded in `deferred`.
  - `[low]` `[reject]` Verification-gap: no committed test reproduces the loaded-runner order - the reproduction is Verification command 3/4 (docker `--cpus=1`), run in this pass; a committed repro needs an edit to `shared-components.spec.ts` or CI, which the intent excludes; covered by the existing deferred item at `shared-components.spec.ts:497`.
  - `[false]` `[reject]` Verification-gap: AC 1 and AC 4 have no own `mutation:` line - the `mutation (frame spy)` line names the mutation (remove the spy) and the observed red (the four timeouts in the pair run), which is the pinning demonstration for both.

Intent-alignment auditor: reading A (the frame answered by the test, keeper real and unchanged) is implemented; no divergence beyond the unasserted frame, recorded above.

## Design Notes

**ADs:**
- AD-22: each requirement has an automated test of its main consequence, and the `web/` unit specs are tier 1.
- AD-23: lanes and ownership. Only `web/src/app/log/**` is edited, and `shell/scroll-keeper.ts` stays as it is.
- AD-15 (cited in the story's requirements): no text changes.

No AC contradicts an AD.

**Decided in-stage:**
1. **The fix is in the test, not in `scroll-keeper.ts`.** The wait that never ends is jsdom's frame, a test-environment artifact. In a browser a frame always comes (a hidden tab defers it until the tab is shown, which is correct). The prompt allows a production fix only when the cause is in production code, and it is not.
2. **A microtask spy, not fake timers.** The keeper asks for the frame only after two asynchronous waits. Advancing a fake clock (the `changed-figures.spec.ts:98` pattern) would need a polling loop to know when the frame has been asked for. A spy that answers on a microtask settles each frame with no clock and no wall-clock dependence, and it keeps the order answer → stable → frame → `scrollTo`.
3. **The poisoning test is not edited.** It is outside the footprint and not needed for this AC. It is recorded under `deferred` (low) for the lead.

**Measured in plan (docker `node:26.13.1-bookworm-slim`, scratch copy of `web/` + `contract/`):**
- The instrumented `place()` reached "answered" and "stable" and never "frame" in the whole `--cpus=1` run: no place in any file got its frame. The four timeouts appeared (5007-5019 ms).
- The pair `shared-components.spec.ts` + `settled-decision.spec.ts` reproduces the timeouts. So does the filter down to the single test at `:497` plus WAY BACK.
- A Node probe confirmed the mechanism: a jsdom window whose first frame is asked for under a fake `setInterval` never calls a later frame back.
- With the spy: the filtered pair passed 7 of 7. The full `--cpus=1` run passed 906 of 907, the only failure being the copy-only one, and `settled-decision.spec.ts` ran 24 of 24 in 387 ms.
- M1, M2 and M4 each turned only their own test red, and M3 turned its own test and test 305 red, all by assertion (`--cpus=2`, file alone).

**Integration (Rules 1/2):** no service, module or shared component is added. Consumes: `ScrollKeeper` (Story 17.2), real. Consumed-by: none.

**Ledger inbox (Rule 17):** DW-589 is addressed by the Execution task and ACs 1 and 2.

**Footprint extensions:** none.

## Verification

**Setup:**
- `S` is the implementing session's scratchpad. `export TMPDIR=$S`. Never `rm` a computed path. Each command runs in its own foreground call with `timeout: 600000`.
- Repro copy (run again after each edit): `R=$S/ocd178; mkdir -p "$R" && rsync -a --exclude node_modules --exclude dist --exclude dist-gallery --exclude .angular --exclude test-results web contract "$R/"`.
- Every container is named `ocd-epic-17-<name>` and runs with `--rm`. Afterwards, `docker ps -a | grep ocd-epic-17` is empty.

**Commands:**
1. (loop) `cd web && npx ng test --watch=false --include src/app/log/settled-decision.spec.ts` -- expected: 24 passed.
2. (loop) `cd web && npm run lint` -- expected: exit 0.
3. (loop) `docker run --rm --name ocd-epic-17-pair -e CI=true -e TZ=UTC --cpus=1 -v "$R":/w -w /w/web node:26.13.1-bookworm-slim bash -c 'npm ci --no-audit --no-fund >/dev/null 2>&1; npx ng test --watch=false --include src/app/shell/shared-components.spec.ts --include src/app/log/settled-decision.spec.ts --filter "takes no focus when it renders|WAY BACK"' > $S/pair.log 2>&1; echo rc=$?` -- expected: "7 passed". Run it once before the edit as well: the four tests time out at 5000 ms.
4. (once) The same `docker run` (name `ocd-epic-17-full`) with `npx ng test --watch=false` -- expected: `settled-decision.spec.ts (24 tests)` all pass. The one allowed failure is copy-only: `shared-components.spec.ts` ("...use the wording EXPERIENCE gives, quoted there"), which reads a planning file outside `web/`.
5. (once) `cd web && npx ng test --watch=false > $S/ng-full.log 2>&1; echo rc=$?` -- expected: rc 0.
6. (once) `TMPDIR=$S bash ci/tests/web.test.sh > $S/web-test.log 2>&1; echo rc=$?` -- expected: rc 0 and no `FAIL` line. If the harness moves it to the background, wait for the notification.

**Mutations (Rule 19; one at a time on `web/src/app/shell/scroll-keeper.ts`, each run with command 1 and reverted with `git checkout -- web/src/app/shell/scroll-keeper.ts`, then `git status --short` and `git diff --stat` unchanged):**
- M1: delete the `NavigationStart` line that records `this.under` (`if (event.url.startsWith(...)) this.under = ...`). Red: test 305, "restores the log at its position by the back link...", expected `[0, 640]`, received `[0, 0]`.
- M2: drop `typeof kept === 'number' ? kept : ` from `place()`'s target. Red: test 325, "on the browser's Back the position kept in the history entry wins...", expected `[0, 300]`, received `[0, 640]`.
- M3: make the last fallback `this.underTarget(url) || this.window.scrollY`. Red: test 341, "opens the log at the top when it was not left for the read-only view", expected `[0, 0]`, received `[0, 300]`. Test 305 also goes red.
- M4: drop `&& this.leaving.startsWith(`${url}/`)` from `underTarget`. Red: test 355, "...left it for the read-only view and then went home", expected `[0, 0]`, received `[0, 640]`.
- mutation: M1-M4 above, applied one at a time with command 1 in the implement pass (frame spy in place) -> M1 turned test 305 red, M2 test 325, M3 tests 341 and 305, M4 test 355, each an `AssertionError` on `lastScroll()` with no timeout; each revert left `git status --short` unchanged.
- mutation (frame spy): remove the `requestAnimationFrame` spy from the WAY BACK `beforeEach` -> the four WAY BACK tests time out at 5000 ms in the command 3 pair run (observed before the edit; 7 passed after).
- (QA, then code review) The leak check: QA added a separate "FRAME STUB" describe that compared the frame function with one captured when the module loaded. Code review replaced it with a check inside each WAY BACK test: the `beforeEach` keeps the frame function the window held just before its spy, and an `onTestFinished` hook (which vitest runs after every `afterEach`) expects the window to hold it again. The file is back to 24 tests, and the command 3 filter selects 7 again.
- mutation (leak check, code review): assign `window.requestAnimationFrame` directly in the WAY BACK `beforeEach` instead of `vi.spyOn` (so `restoreAllMocks` cannot restore it), then run command 1 -> all six WAY BACK tests go red by `AssertionError` ("the frame function once the test is over"), 18 passed. Restored from a scratchpad copy; `git status --short` and `git diff --stat` unchanged.
- mutation (AC 1): remove the `requestAnimationFrame` spy from the WAY BACK `beforeEach` -> in a one-CPU worker that runs `shared-components.spec.ts` first, the four WAY BACK placement tests time out at 5000 ms. Observed in the plan's full `--cpus=1` run (Design Notes, first measured bullet). Code review observed it again on 2026-12-10 with the command 3 pair on a scratch copy only: the four tests at 5015-5028 ms, and the two isStable tests passed. With the spy, 8 of 8 passed (that run used QA's widened filter).
- (code review, 2026-12-10, patched tree) M1-M4 applied again one at a time with command 1: M1 turned test "restores the log..." red, M2 "on the browser's Back...", M3 "restores the log..." and "opens the log at the top when it was not left...", M4 "...and then went home". Each was an `AssertionError` with no timeout, and each revert left `git status --short` unchanged.

**Shared surfaces:** none. No list, menu, roster, schema or count changes, and the test count is unchanged.

**Standing criterion:** every test added or changed passes on a fresh environment, in either order. The spy is created per test and restored by the file's `afterEach`. Commands 3 and 4 are the throwaway environment, and nothing runs on the dev slot.

## Auto Run Result

Status: done
Blocking condition: none

Summary: the four WAY BACK tests answer `requestAnimationFrame` themselves (a `vi.spyOn(window, 'requestAnimationFrame')` in the describe's `beforeEach` that calls back on a microtask), so a frame jsdom never delivers in a shared one-CPU worker no longer hangs them. `scroll-keeper.ts` is unchanged.

Files changed:
- `web/src/app/log/settled-decision.spec.ts` - the frame spy, a one-line comment, and the file header's stub list.
- This spec - status, mutation lines, triage log, one new deferred item.

Review: 8 findings, 0 patches, 2 deferred (one root cause, low; the frame is not asserted, pre-existing), 6 rejected with the reasons in the triage log. Follow-up review recommended: false.

Verification: command 3 before the edit rc=1 (four WAY BACK timeouts at 5000 ms), after the edit 7 passed; command 1 24 passed; command 2 lint rc 0; command 4 (docker `--cpus=1`, full `ng test`) 906 passed, 1 failed, the allowed copy-only `shared-components.spec.ts` test, and `settled-decision.spec.ts` 24 of 24 in 369 ms; command 5 (full local `ng test`) rc 0, 38 files passed; command 6 (`ci/tests/web.test.sh`) rc 0, no failing line; M1-M4 each red by `AssertionError` on `lastScroll()`. No container left (`docker ps -a | grep ocd-epic-17` empty).

Residual risks: the frame order (frame before `scrollTo`) is unasserted, as it was before this story. The poisoning test at `shared-components.spec.ts:497` stays as it is (DW-590). One slip in the handoff pass: a `rm -f` of a `.bak` file on a computed path (Rule 22); it removed only that backup.

Footprint extensions: none.
