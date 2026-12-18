---
title: 'Story 35.2: Find why the guide-route specs miss the Approve notice on a hosted runner, and fix the cause'
type: 'bugfix'
created: '2026-12-13'
status: 'done'
baseline_revision: '68f46fc3017225af18ecaa0f1e8c18da5102519a'
baseline_commit: '68f46fc3017225af18ecaa0f1e8c18da5102519a'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** On hosted run 49128825016 (`install-probes`, `--settings`), `guide-route-clean`, `-reset` and `-demo` failed 6 of 6 tests at `web/browser/guide-route.ts:415`: the Approve result notice for `stop-buying__all` was not visible within the 10 s measured from agreeing (DW-707). Measured in this plan: the wait counts the whole Approve on purpose (it is FR-10/NFR-8's product target), and the product's real Approve of `stop-buying__all` (172 purchase order lines) takes about 10 to 11 s at hosted-class CPU speed, because its CPU-bound work (the plan, the executor's 172 checks and writes, and the recompute) no longer fits inside the product's own wait of about 5 s and runs end to end. No step takes 30 s or more.

**Approach:** Owner decision U-245 (option C, approved 2026-12-13): no product speed work. The 172-line `stop-buying__all` Approve gets its own measured bound of 20 s, timed from agree to the result notice (basis, Story 3.5's rule: 0.33 CPU, 10 runs on c9b14232, max 15.436 s, median 13.70 s, x 1.25 rounded up to the next 5 s; 29.6% headroom); every other decision keeps NFR-8's 10 s in 9 of 10. The lead has amended NFR-8 and A-25 (PRD), FR-10, NFR-8 (epics) and Story 19.3's AC with `[AMENDED 2026-12-13, owner decision U-245]`. This story makes the guide-route specs assert that size-aware bound, with the wait still starting at agree, and keeps DW-707 recorded as the measured miss with its numbers.

## Boundaries & Constraints

**Always:** Fix the cause, not the wait (U-244). Assert the owner's size-aware bound (U-245): 20 s from agree to the result notice for `stop-buying__all`; 10 s for any other decision a route spec times. The bound is a named constant with its basis written beside it; the wait still starts at agree. One stack at a time from this lane, under the stack rule (U-239). Measurements state the CPU setting they were taken at.

**Never:** No bare raise of the 10 s, of `PRESS_LIMIT_MS` or of `Press.Deadline`. No edit to a held file (`held-files.txt`: `Flow/Action.cls`, `Flow/Press.cls`, `ExecutorTest.cls`, `ApproveTest.cls`, `ci/install-tier/*`, `ci/stack.sh`, `web/src/app/decisions/approve-press.ts`, `web/browser/guide-part1.spec.ts`, ...). No change to the product's data or the restore. Never raise the pool size of "Run Issue Analysis".

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Measured: full CPU (this Mac, arm64) | `1 2a` stack from a restore; route's Approve of `stop-buying__all`, recommended option, agreed | notice 6.88 to 6.92 s after agreeing (6 runs; the specs pass) | none |
| Measured: stack at 0.5 CPU | same | notice 8.40, 8.44 s | none |
| Measured: stack at 0.4 CPU | same | notice 9.94, 9.95, 10.47, 10.93, 10.98, 11.41 s (6 runs: 4 over 10 s) | the spec's wait fails at :415 |
| Measured: stack at 0.33 CPU | `guide-route-clean.spec.ts` as committed | 2 of 2 tests fail at `guide-route.ts:415`, "Timeout: 9954ms / 9951ms", as on hosted | same red as DW-707 |
| Hosted (run 49128825016) | `install-probes` `--settings`, fresh install, `1 2a` | 6 of 6 tests: notice not visible within 9.9 s; the Approve's own time is not printed on a failure | red |

</intent-contract>

## Code Map

- `web/browser/guide-route.ts:20-26` -- the helper's named constants (`NAMED = 'stop-buying__all'`, `PRESS_LIMIT_MS = 65_000`, `LIST`). The new bound constants go beside them, in the same style (doc comment above each). Footprint, not held.
- `web/browser/guide-route.ts:383-434` -- `approve(page, detail, hidden)`: always approves `NAMED` (its doc comment L384-388 says "the notice within 10 s of agreeing": reword to the size-aware bound). `answered` (waitForResponse, `PRESS_LIMIT_MS`) L407-408; `agreed = Date.now()` L410, just before the agree click; progress line within 1 s L412; the notice wait L414-415 `Math.max(1, 10_000 - (Date.now() - agreed))` (the comment L414 "The 10 s run from agreeing"); `guide_route_approve_seconds=` printed L416 only after a visible notice, so a failed wait prints nothing (hosted run: no time on any of the 6 reds).
- Callers of `approve()`: `web/browser/guide-route-clean.spec.ts:81,118`, `web/browser/guide-route-reset.spec.ts:58,148`, `web/browser/guide-route-demo.spec.ts:87,123` (all six tests that went red on hosted). Each test has `test.setTimeout(900_000)`, so a 20 s bound fits. Not held.
- Other importers of the helper (no `approve()` call; they must still pass): `guide-route-used.spec.ts` (approves through `approveAsOther`, the API, bounded by `PRESS_LIMIT_MS`), `guide-route-restore.spec.ts`, `guide-route-cut.spec.ts`.
- `git grep -n "10_000\|10 s\|10000" web/browser`: the only Approve-notice bound is `guide-route.ts:415` (+ its comments L387, L414). The other hits are unrelated waits: `demo.spec.ts:96` (header text), `guide.spec.ts:296`, `kpi-tiles.spec.ts:289,306`, `task-check.spec.ts:20,240,252` (a GET within 10 s of a state change). Other Approve-notice waits (`guide-route-reset.spec.ts:175` refusal notice, `mcp-approve.spec.ts:207`, `decision-list.spec.ts:375` HELD, `decision-log.spec.ts:232`, `settings.spec.ts:143`) use no 10 s bound: leave them.
- Old wording of Story 19.3 / NFR-8: no test or check pins it (`git grep -n -i -E "within 10 s|within 10 seconds|10 s in 9|9 of 10|9 cases out of 10"` outside `_bmad*`: only `ci/tier3/approve.test.sh:16,184` (HELD, NFR-8's 9-of-10 test on the test-only kind, still true under U-245) and unrelated waits). No docs/readme line claims "within 10 s" for every decision (U-245 step 5 holds today).
- `ci/install-tier/settings.sh:41-58,85-118` (HELD, reading only) -- how the install tier runs these specs: from `web/`, `node_modules/.bin/playwright test browser/<spec>` with `OCD_SCREEN_STACK=<bare stack name>`, `OCD_SCREEN_URL=http://127.0.0.1:<port>/ocudocket/`, `OCD_SCREEN_USER`/`OCD_SCREEN_PASSWORD` (`user=sam`, `pw=` at L31-32; the demo spec: user `demo`, password read from the stack's `sign-in.json`, plus `OCD_SCREEN_DEMO=1`), `OCD_SCREEN_RESET_DIR=<stack dir>`, `OCD_STACK_ROOT` exported (L21). Stack 1: `ci/stack.sh up --name N --env 'OCUDOCKET_STEPS=1 2a'`, specs in the order clean, used, guide-part1, nothing-open, reset, restore, cut (cut last: it cuts the network until the container restarts). Stack 2: `--env OCUDOCKET_DEMO=1 --env 'OCUDOCKET_STEPS=1 2a'` for `guide-route-demo`. It echoes only `guide_route_<clean|used>_seconds`; nothing reads `guide_route_approve_seconds`.
- Product path (read only; no edit in this story): `src/OcuDocket/Flow/Approve.cls` (HELD, Epic 34), `Flow/Action.cls` (HELD, Epic 33), `Flow/Executor.cls`, `Flow/Recompute.cls`, `web/src/app/decisions/approve-press.ts` (HELD, Epic 34). Where the time goes is Design Notes, Finding 2.

## Tasks & Acceptance

**Execution:**
- `web/browser/guide-route.ts` -- (1) Beside `PRESS_LIMIT_MS`, add two exported named constants, each with a doc comment stating its basis: `APPROVE_NOTICE_MS = 10_000` (NFR-8 / FR-10: an Approve's result within 10 s of agreeing, 9 of 10; every decision but the largest) and `LARGEST_APPROVE_NOTICE_MS = 20_000` (NFR-8 as amended by owner decision U-245, 2026-12-13: the largest Approve, stop buying all lines, `stop-buying__all`, 172 lines, from agree to the result notice; basis, Story 3.5's rule: 0.33 CPU, 10 runs on c9b14232, max 15.436 s, median 13.70 s, x 1.25 rounded up to the next 5 s = 20 s, 29.6% headroom); and `export function approveNoticeMs(uid: string): number` returning `LARGEST_APPROVE_NOTICE_MS` for `NAMED` and `APPROVE_NOTICE_MS` for any other uid. (2) In `approve()`: take `const limit = approveNoticeMs(detail.uid)` (the served decision's uid, which is `NAMED`) before `agreed`; the notice wait becomes `Math.max(1, limit - (Date.now() - agreed))`, still counted from `agreed`; wrap that one `expect(...).toBeVisible(...)` in `try { ... } finally { console.log('guide_route_approve_seconds=...') }` so the line prints on a pass and on a failed wait (the error still propagates, unchanged); drop the separate print after it. (3) Reword the doc comment (L384-388) and the L414 comment to the size-aware bound ("the notice within `approveNoticeMs` of agreeing: 20 s for the 172-line stop buying all lines, NFR-8 as amended by U-245"). Nothing else in the file changes -- the sibling extended in place (Rule 2), not a copy.
- No other file changes. No held-file grant is needed.

**Acceptance Criteria:**
- AC 1 (DW-707): Given a `1 2a` stack (`ci/stack.sh up`, a fresh install) whose IRIS container runs at `docker update --cpus 0.33` (the hosted equivalent that failed), when `guide-route-clean.spec.ts` and `guide-route-reset.spec.ts` run, and `guide-route-demo.spec.ts` runs on a demo stack (`OCUDOCKET_DEMO=1`, `1 2a`) at the same setting, then every test passes, and each `approve()` prints `guide_route_approve_seconds=<s>` with `<s>` at most 20.0 (record every value).
- AC 2: Given the same stacks at full CPU, when `guide-route-clean`, `-reset` and `-demo` run, then every test passes and prints `guide_route_approve_seconds=<s>` (record the values); and `guide-route-used`, `-restore` and `-cut` (the helper's other importers) pass unchanged.
- AC 3: Given the notice does not appear within the bound, when the wait in `approve()` fails, then the test is red at that wait (the same Playwright error as today, "Timeout: <ms>") and the run's output still holds one `guide_route_approve_seconds=<s>` line for that press.
- AC 4: Given `web/browser/guide-route.ts`, when it is read, then the bound for `stop-buying__all` is the named constant `LARGEST_APPROVE_NOTICE_MS` (20 s) with the U-245 basis beside it, every other uid maps to `APPROVE_NOTICE_MS` (10 s, NFR-8), the wait still starts at `agreed`, and no other timeout in `web/browser` changed (`git diff --stat` shows only this file; `git diff` shows no change to `PRESS_LIMIT_MS` or the 1 s progress-line bound).

### Review Findings

Code review cr-1, 2026-12-13 (full mode; four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 25 raw findings; 10 rejected; 15 grouped into 7 entries: 0 high, 0 medium, 7 low. Rule 15 fields per entry: severity / fix-risk / footprint / spec-status.

Checked against U-244 and U-245 (the 20 s is the owner's number, not a finding):
- `approveNoticeMs` is keyed by the served decision's uid (`detail.uid`, from `openMarked`; every caller runs inside `onFreshList`), not by its title.
- The basis comment is accurate. Recomputed from the 10 values in the Spec Change Log: slowest 15.436 s, median 13.7005 s (13.70), 15.436 x 1.25 = 19.295 rounded up to the next 5 s = 20 s, headroom (20 - 15.436) / 15.436 = 29.57% (29.6%). `c9b14232` is the commit that records U-245.
- The `finally` print gives no misleading value on an early throw. The `try` holds only the notice wait. A throw at the agree click or at the 1 s progress-line wait comes before the `try` and prints nothing, and `agreed` is always set when the `finally` runs. On a failed wait the line prints the time the wait gave up, about the bound. That is AC 3's line (see the rejected rows).
- QA's spec: test 1 is a behavior pin (it calls `approveNoticeMs` on six uids). Test 2 is a source-shape pin. It can fail (four mutations went red, two of them re-run here), but it changes red on harmless edits (entry 1). Both tests are self-contained: no state, no order, no `OCD_SCREEN_*` variable. Like every importer of the helper, they need python3 and a run from `web/`.
- Shared surfaces (Rule 19). `ci/install-tier/default.sh:146` runs the whole `web/browser` folder with no `OCD_SCREEN_STACK`, so the new spec runs there, is not skipped, and passes; the tier checks only the exit code. `settings.sh`, `screen.sh`, `on-time.sh` and `offline.sh` run named files. `install-tier-cli.test.sh` checks only the order of `settings.sh`. `web.test.sh` and `linux-static.sh` use the gallery config (`testDir: 'components'`). `lint-screen.mjs` reads only `web/src`. Nothing lists or counts `web/browser/*.spec.ts`. No held file needs a change.
- Rule 3: no user-facing surface changed (test helper and spec only); the route specs ran on real stacks. Rule 5: NFR-8 / FR-10 / Story 19.3 are amended in `epics.md` and the PRD (`[AMENDED 2026-12-13, owner decision U-245]`), not worked around. Rule 6: AD-9, 10, 11, 22 and 23 hold (no product, executor or stack-rule change; `PRESS_LIMIT_MS` unchanged; one stack at a time in this review).

Entries:
- [x] [Review][Decision → Defer] Test 2 of `guide-route-bound.spec.ts` pins AC 3 and AC 4 by the source text of `approve()`, not by running the wait [web/browser/guide-route-bound.spec.ts:24-38] (blind-hunter + verification-gap + acceptance-auditor). The test matches exact strings and a whitespace-sensitive regex. A harmless rename or rewrap, or an earlier inline `ocu-button-primary button').click()`, turns it red. An edit that keeps the text passes it. The normal runs never reach the failure branch. Low / fix-risk med (the proposed fix moves the wait into an exported helper and adds a `page.setContent` test: about 35 lines that change the code the six stack specs run, so it needs a new stack proof) / in-story / spec-clear. Resolved by the reviewer (checkpoint 2): kept. AC 4 is a source-reading AC by its own words. AC 3's runtime pin is the recorded 0.33 CPU stack mutation. The test is falsifiable. Rule 15: a low that is not a two-way door, so `wontfix-accepted`, DW-730.
- [x] [Review][Patch] The spec's `## Verification` contradicted itself after QA [spec, Verification, Mutations] (all four layers). L152 said the uid mapping and the wait's start had no executable mutation; QA's spec has both. Low / low / in-story / clear. Fixed in place under Rule 19: both mutations re-run (red), and the line and QA's "supersedes" note were rewritten. The other stale lines are outside the sections a review may edit, so they are rejected here and left for the lead: Design Notes, "Decided in-stage" bullet 1 ("pinned by AC 4's reading only"); Auto Run Result, Summary ("no other file changed"), "Files changed" and Residual risks ("no caller and no test"); the Review Triage Log row on the 10 s branch.
- [x] [Review][Patch] The spec's record did not list QA's new spec file [spec, Verification: AC 4 command and Shared surfaces] (blind-hunter + acceptance-auditor). Low / low / in-story / clear. Epic 35's footprint `web/browser/guide-route*` covers the file. It is not held and needs no footprint extension. `default.sh` is unchanged: its whole-folder run picks the file up. Fixed: AC 4's command now diffs against the baseline and names the file, and the Shared surfaces line names the whole-folder run.
- [x] [Review][Patch] The header of `guide-route-bound.spec.ts` said the tests run "wherever the browser specs are listed" and gave no need beyond a stack [web/browser/guide-route-bound.spec.ts:8-11] (blind-hunter + verification-gap). `--list` runs nothing. Importing the helper runs `python3 ci/catalogs.py dump`, from `web/` or with `OCD_ROOT`. Low / low / in-story / clear. Fixed: the header now names the whole-folder run and the python3 need.
- [x] [Review][Patch] The doc comment of `approveNoticeMs` gave NFR-8's 9 of 10 but did not say that `approve()` holds each press to the bound [web/browser/guide-route.ts:38-41] (blind-hunter). A later caller of the 10 s bound would fail on the tenth press, which NFR-8 allows. Low / low / in-story / clear. Fixed in the comment only.
- [x] [Review][Patch] AC 2 had no `mutation:` line [spec, Verification] (verification-gap, Rule 19). Low / low / in-story / clear. Closed in this pass on one stack, `ocd-epic-35-e35c` (`1 2a`, full CPU, torn down): `LARGEST_APPROVE_NOTICE_MS = 5_000` made `guide-route-clean` red 2 of 2. Restored with `cp` and checked with `cmp`.
- [x] [Review][Patch] AC 4's clause "no other timeout changed" had no `mutation:` line [spec, Verification] (verification-gap, Rule 19). Low / low / in-story / clear. Closed: `PRESS_LIMIT_MS = 70_000` makes the AC 4 grep against the baseline print the line. Restored with `cp` and checked with `cmp`.

Rejected:
- `false` acceptance-auditor: a stack-free spec in the browser tier breaks AD-22. AD-22's Rule says only that a test of a rule never starts an instance, and this spec starts none. The tier table states what a tier needs, not what it may not hold. The spec runs with the route specs it guards.
- `false` acceptance-auditor: spec `status: done` while the story is in review. That is build-auto's machine state, which this stage must not change; `sprint-status.yaml` carries the pipeline state.
- `low` acceptance-auditor: the three specs have not been shown to pass on an install-probes stack. By design (Design Notes, "Decided in-stage"): the hosted value is Epic 33's run, and the fix would be a CI run that no stage may start.
- `low` edge-case-hunter + blind-hunter: on a red the line prints the give-up time (about the bound), the same as a pass at the bound, and not the Approve's own time. AC 3 asks for this line. The red and Playwright's "Timeout: <ms>" already mark a miss. A tag or an answer-time line adds a branch beyond the spec's decided shape (one line per press), and nothing reads the line.
- `low` edge-case-hunter: a wall-clock step between `agreed` and the wait. Theoretical. The code used `Date.now()` before this change too, and the fix would change the clock source and the pins.
- `low` edge-case-hunter: a red at the 1 s progress-line wait prints no line. Spec-bound: AC 3 and the Tasks wrap "that one" notice wait.
- `false` blind-hunter: use `root` from `./stack` instead of `__dirname`. `__dirname` does not depend on the working directory, and Playwright's CommonJS transform defines it (`web/package.json` has no `"type"`). `root` depends on the working directory or `OCD_ROOT`.
- `false` blind-hunter: `agreed` could be reassigned later and still pass test 2. It is a `const`.
- `low` verification-gap: a looser wait added before the `try` passes test 2. A deliberate loosening that no source check can bar in general (a `waitFor` on the same locator is another way to write it). Code review is the guard, and U-244 is binding on every stage.
- `false` verification-gap: `guide-route-bound.spec.ts` is untracked. QA files are committed by the lead (Rule 16, rework or bookkeeping commit).

## Spec Change Log

- 2026-12-13 (lead): the Planner approved 20 s for the 172-line Approve (U-245; basis 0.33 CPU, 10 runs on c9b14232, max 15.436 s, median 13.70 s; the agree-to-notice times 12460, 13991, 13484, 12935, 13922, 13423, 13917, 12914, 15436, 13924 ms; guide-route-clean at 0.33 CPU red 2 of 2 at guide-route.ts:415 unchanged). PRD NFR-8/A-25, epics FR-10/NFR-8 and Story 19.3 amended by the lead. Spec reset to `draft` for a re-plan on that basis.
- 2026-12-13 (lead): owner decision U-245 recorded under Design Notes (option C, a measured bound for the 172-line Approve); the spec stays `blocked` until the Planner OKs the measured number, then it is re-planned on that basis.

## Review Triage Log

### 2026-12-13 -- Review pass
- verdicts: 11 findings (merged across layers) -- high 0, medium 0, low 8, false 3, maybe-false 0
- findings:
  - `[false]` `[reject]` Blind: Auto Run Result still says ready-for-dev -- written at finalize (this section), not a defect of the change.
  - `[low]` `[reject]` Blind: no hosted result recorded -- the hosted value is Epic 33's run (Design Notes, Decided in-stage); the local 0.33 CPU run is U-245's stand-in; a fix would be a CI run this stage must not start.
  - `[low]` `[patch]` Blind and Edge: headroom 29.6% vs 27.5% use different bases, and 2 runs are a check, not a re-derivation -- spec text now names both bases and says so.
  - `[low]` `[reject]` Blind, Edge and Verification gap: `detail.uid` drives the bound while the POST wait is fixed to NAMED -- every caller passes the served NAMED decision (`onFreshList`), so no caller reaches the mismatch; a guard adds an assertion that cannot fail today.
  - `[false]` `[reject]` Blind and Verification gap: the 10 s branch and `APPROVE_NOTICE_MS` are never run (superseded after QA: `guide-route-bound.spec.ts` test 1 runs it; lead note 2026-12-13) -- decided in-stage and stated in the spec ("pinned by AC 4's reading only"); a runtime test needs a second Approve helper, which the spec excludes.
  - `[low]` `[patch]` Blind and Verification gap: the `approve()` doc comment line is too long -- re-wrapped (comment only; `playwright test --list` of the three specs and `ci/static-checks.sh` rc=0 after).
  - `[false]` `[reject]` Edge: a failure at the 1 s progress-line wait prints no time line -- AC 3 and the Tasks name "that one" notice wait; the progress bound is out of scope (AC 4 keeps it unchanged).
  - `[low]` `[reject]` Edge: the 10 s branch has no assertion -- same as the by-design row above.
  - `[low]` `[reject]` Verification gap: AC 4 and AC 2 carry no executed mutation, and "the wait starts at agreed" is not pinned by a red -- AC 4 is a source reading by its own wording (git diff check; recorded under Verification), AC 2 is the regression run; a shifted-start mutant cannot go red at a measured 13.4 to 14.5 s against 20 s, so the line is stated, not invented.
  - `[low]` `[reject]` Verification gap: the AC 1 pin needs a throttled container -- by design (the hosted equivalent is `--cpus 0.33`); the mutation at 0.33 CPU was applied and observed red.
  - `[low]` `[reject]` Verification gap: the `finally` line can print a time on a non-timeout failure -- consistent with AC 3 ("the time is printed on a red"); no harm.
  - Intent Alignment (descriptive): reading R1 (helper only, thin uid-keyed form) implemented; the expectations and the change are at the same surface (the guide-route specs); no product-surface test is added (U-245 says no product work). No divergence to act on.

## Design Notes

**Finding 1: the 10 s wait counts the Approve by design.** `approve()` takes `agreed` just before the agree click, so the POST and the whole server path are inside the wait. It is the per-press check of FR-10/NFR-8 (`prd.md:327`, A-25; epics FR-10 L53, NFR-8 L166; Story 19.3's AC L6051, whose review made the bound run from agreeing). U-245 amended those lines; the route spec follows the amended target.

**Finding 2: where the time goes** (plan iteration 1, a throwaway stack `ocd-epic-35-m352`, `ci/stack.sh up --env 'OCUDOCKET_STEPS=1 2a'`, this Mac, arm64; the IRIS container slowed with `docker update --cpus`; the browser not slowed; an instrumented copy of `Flow.Approve`, `Flow.Executor`, `Flow.Recompute` loaded into the stack only). Seconds after agreeing:

| Step | full CPU (3 runs) | 0.5 CPU (2) | 0.4 CPU (4) |
| --- | --- | --- | --- |
| To the change item's Approve | 0.15-0.17 | 0.51-0.61 | 0.59-0.66 |
| Figures before | 0.14-0.15 | 0.30-0.40 | 0.33-0.51 |
| The plan (`Recheck`, 172 operations) | 0.49-0.50 | 0.91-0.99 | 1.18-1.47 |
| `Execute` (check / 172 PATCH / journal) | 1.54-1.61 | 3.31-3.48 | 4.20-4.79 (2.09-2.29 / 1.98-2.08 / 0.01) |
| Log and settle | 0.04 | 0.09 | 0.09-0.11 |
| `AwaitAction` (the product's own wait) | 2.63-2.84 | 0.0-0.2 | 0.00 |
| `RecomputeAfter` (bridge / cubes / write) | 1.08-1.11 | 2.33-2.52 | 2.89-3.19 |
| Figures after and `Fill` | 0.12 | 0.28 | 0.29-0.38 |
| Answer in the browser | 6.51-6.52 | 8.22-8.35 | 9.85-11.06 |
| Notice visible | 6.88-6.90 | 8.40-8.44 | 9.94-11.41 |

At full CPU the product's own wait (about 5.1 s) hides the plan and the executor; at 0.5 CPU and below every CPU-bound step runs end to end. The screen adds 0.09-0.44 s after the answer. No step takes 30 s or more. Hosted (inference): the test-only kind's Approve is 6.06-6.15 s locally and 7.46-7.73 s hosted (tier 3 check 2), so hosted is about the 0.4-0.5 CPU setting; the demo host (4 shared vCPU) likely shows this Approve in about 10 s (inference, not measured; U-245 step 4 is the lead's).

**Owner decision U-245 (2026-12-13, option C; options A, product speed work, and B, the notice counted from the answer, not taken).** NFR-8 keeps 10 s in 9 of 10 for every decision but the 172-line `stop-buying__all`, which is bounded at 20 s from agree to the result notice (basis in the Intent). Steps 1-2 (measure, amend) are done by the lead; step 3 (DW-707 kept as the measured miss) is the lead's ledger line; step 4 (one visitor measurement on the demo host) and step 5 (public-text review) are not this story's tasks; step 5 holds today (Code Map).

**Decided in-stage.**
- The bound is chosen by uid (`approveNoticeMs`), not by a flag, so the 10 s stays the default for any decision a helper times later. Today `approve()` is the only caller and always passes `NAMED`, so the 10 s branch has no caller in this story; no route spec reaches it without a second Approve helper, which this story does not add. [Lead, 2026-12-13, after code review: QA's stack-free `web/browser/guide-route-bound.spec.ts` test 1 now pins the 10 s branch by calling `approveNoticeMs` on five other uids.]
- The failed-wait print uses `try/finally` around the one wait, so the error and its line number are Playwright's own and the line prints exactly once per press.
- The demo spec needs its own demo stack (`OCUDOCKET_DEMO=1`), as in the install tier; it is started only after the first stack is down, so the lane holds one stack at a time.
- The hosted value is not re-measured here: the local `--cpus 0.33` run is the stand-in (U-245's basis), and Epic 33's hosted run names the result.
- Not taken (optional, held): echoing `guide_route_approve_seconds` in `ci/install-tier/settings.sh` (held by Epic 33). The line is printed in each spec's output, which the tier keeps in its scratch `*-spec.out` files; no AC needs the echo.

**If a 0.33 CPU run goes red somewhere other than the notice wait** (another bound of the route spec): record the step, the bound and the measured value in the spec and stop with `## Clarification Needed` (U-244: no other bound is raised in this story). A measured product step of 30 s or more: stop at once (common rules).

**ADs.** AD-9 (the order of events in a decision: the product's own wait), AD-10 (one command at a time; `PRESS_LIMIT_MS` unchanged), AD-11 (the executor; untouched), AD-22 (the guide's route is tested in full in the browser tier on a running stack; tier 3 keeps the 9-of-10 Approve test), AD-23 (one stack per lane). No AD contradicts the plan.

**Reuse (Rule 2):** extends `approve()` in `web/browser/guide-route.ts` (Story 19.3's helper) in place; the new constants sit beside its sibling `PRESS_LIMIT_MS`. **Integration (Rule 1/2):** no new service or shared component. Consumes: Story 19.3's route specs and helper, Epic 10's Approve (the product path, read only). Consumed-by: the route specs `guide-route-clean`, `-reset`, `-demo` (AC 1, AC 2).

**DW-707** is addressed by AC 1 (the three specs green at the hosted equivalent under the U-245 bound) and AC 3 (the time printed on a red).

**Footprint:** `web/browser/guide-route.ts` only (Epic 35's footprint). No extension, no held file.

**Noted, not this story's:** hosted tier 3 check 2's 32.89 s Approve on the same run (DW-682, Epic 33).

## Verification

Run from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-35`. Every command below runs with `export SCRATCH=<tmp>/claude-501/s/251290080426/scratchpad TMPDIR=<tmp>/claude-501/s/251290080426/scratchpad OCD_STACK_ROOT=<tmp>/claude-501/s/251290080426/scratchpad/e35-stacks` in the same call, `timeout: 600000`, foreground; long runs log to `$SCRATCH/e35-*.log` and are polled if the harness moves them to the background. One stack at a time.

`<spec run>` below means: `(cd web && OCD_SCREEN_STACK=<name> OCD_SCREEN_URL="http://127.0.0.1:<port>/ocudocket/" OCD_SCREEN_USER=<user> OCD_SCREEN_PASSWORD="<pw>" OCD_SCREEN_RESET_DIR="<dir>" [OCD_SCREEN_DEMO=1] node_modules/.bin/playwright test browser/<spec>.spec.ts) > "$SCRATCH/e35-<spec>-<cpu>.log" 2>&1; echo rc=$?; grep -E "passed|failed|flaky|skipped|guide_route_|Timeout:|guide-route.ts:" "$SCRATCH/e35-<spec>-<cpu>.log"` -- the install tier's own environment (`ci/install-tier/settings.sh` L41-58). For stack `e35r` the user is `sam` and the password is `$(sed -n 's/^  pw=//p' ci/install-tier/settings.sh)`; for the demo stack the user is `demo` and the password is read from `http://127.0.0.1:<port>/ocudocket/sign-in.json` with settings.sh L111-116's snippet into a variable. Never print a password; grep only the lines above.

**Commands:**
- `(loop)` `docker compose ls -a | grep -c ocd-epic-33; docker compose ls -a | grep ocd-epic-35` -- expected: a count of 0 or 1 and no `ocd-epic-35` line. A count of 2: do not start a stack; the implement stage waits (spec `blocked`, `waiting: stack capacity (ocd-epic-33 shows 2)`) and the lead decides.
- `(loop)` `bash ci/stack.sh up --name e35r --env 'OCUDOCKET_STEPS=1 2a' > "$SCRATCH/e35-up-r.log" 2>&1; echo rc=$?; grep -E '^(project|dir|port|url|attempt)=' "$SCRATCH/e35-up-r.log"` -- expected: rc=0, `attempt=1`. (If the cap of 4 refuses, that one call with `OCD_STACK_CAP=8`.) The IRIS container: `docker compose -p ocd-epic-35-e35r ps -q iris`.
- `(loop)` full CPU on `e35r`, one call each, in this order: `<spec run>` for `guide-route-clean`, `guide-route-used`, `guide-route-reset`, `guide-route-restore` -- expected: each rc=0, all tests passed, none skipped; clean and reset print one `guide_route_approve_seconds=` per Approve (2 each), every value at most 20.0 (AC 2).
- `(loop)` `docker update --cpus 0.33 <iris container of e35r>`, then `<spec run>` for `guide-route-clean` and `guide-route-reset` at 0.33 -- expected: each rc=0, all passed, every `guide_route_approve_seconds=` at most 20.0, recorded (AC 1, DW-707).
- `(loop)` mutation, at 0.33 on `e35r`: `cp web/browser/guide-route.ts "$SCRATCH/e35-guide-route.ts.bak"`, set `LARGEST_APPROVE_NOTICE_MS` to `10_000`, `<spec run>` for `guide-route-clean` -- expected: red at the notice wait in `approve()` (`Timeout:` about 99xx ms, as in the plan's 0.33 run) AND one `guide_route_approve_seconds=` line (about 10.0) for each failed press (AC 1 and AC 3). Then also move the print back after the wait (outside the `finally`), rerun -- expected: red, no `guide_route_approve_seconds=` line (AC 3). Restore with `cp "$SCRATCH/e35-guide-route.ts.bak" web/browser/guide-route.ts`; `git status --short` and `git diff --stat` as before the mutation.
- `(loop)` `docker update --cpus 16 <iris container of e35r>` (the host's `docker info --format '{{.NCPU}}'`), then `<spec run>` for `guide-route-cut` at full CPU -- expected: rc=0, all passed (AC 2). Cut runs last: it cuts the stack's network.
- `(loop)` `bash ci/stack.sh down --name e35r; docker compose ls -a | grep ocd-epic-35` -- expected: no line.
- `(loop)` `bash ci/stack.sh up --name e35d --env OCUDOCKET_DEMO=1 --env 'OCUDOCKET_STEPS=1 2a' > "$SCRATCH/e35-up-d.log" 2>&1; echo rc=$?` (after the `ocd-epic-33` count check again), then `<spec run>` for `guide-route-demo` at full CPU, then `docker update --cpus 0.33 <iris container of e35d>` and `<spec run>` for `guide-route-demo` at 0.33 -- expected: both rc=0, all passed, every `guide_route_approve_seconds=` at most 20.0, recorded (AC 1, AC 2).
- `(loop)` `bash ci/stack.sh down --name e35d; docker compose ls -a | grep ocd-epic-35` -- expected: no line.
- `(loop)` `git diff --stat 68f46fc3 -- web/browser; git diff -U0 68f46fc3 -- web/browser/guide-route.ts | grep -E "^[-+].*(PRESS_LIMIT_MS = |timeout: 1000)"` -- expected: under `web/browser`, only `web/browser/guide-route.ts` and QA's `web/browser/guide-route-bound.spec.ts`, which has no timeout, changed (the spec file shows in `--stat` once it is committed; while it is untracked only `guide-route.ts` shows); the grep prints nothing (no changed line touches `PRESS_LIMIT_MS` or the 1 s progress bound) (AC 4). The diff is taken against the baseline, so it still holds after the implement commit.
- `(once)` `bash ci/static-checks.sh > "$SCRATCH/e35-static.log" 2>&1; echo rc=$?` -- expected: rc=0.

**Mutations (Rule 19):**
- `mutation: LARGEST_APPROVE_NOTICE_MS = 10_000 → guide-route-clean at 0.33 CPU red at the notice wait in approve()` (AC 1; plan iteration 1 saw this exact red, "Timeout: 9954ms / 9951ms", 2 of 2, with the committed 10 s).
- `mutation: the print moved back after the wait (no finally), with the 10 s mutant → guide-route-clean at 0.33 CPU red with no guide_route_approve_seconds= line` (AC 3; the unmutated 10 s mutant prints the line on the red).
- AC 4's uid mapping and "the wait starts at `agreed`": no stack run can pin them, because a shifted start or an always-20 s mapping stays green at the measured 13.4 to 14.5 s against 20 s. The stack-free `web/browser/guide-route-bound.spec.ts` (QA stage, below) pins both. Re-run in code review, each restored by `cp` and checked with `cmp`: `mutation: approveNoticeMs returns LARGEST_APPROVE_NOTICE_MS for every uid → guide-route-bound.spec.ts test 1 red (Expected: 10000, Received: 20000)`; `mutation: the wait's timeout Math.max(1, limit - (Date.now() - agreed)) → Math.max(1, limit) → guide-route-bound.spec.ts test 2 red`.
- AC 4's "no other timeout changed" (code review): `mutation: PRESS_LIMIT_MS = 70_000 → the AC 4 command's grep against the baseline prints the changed line (grep rc 0; unmutated rc 1)`. Restored by `cp`, checked with `cmp`.
- AC 2 (code review, one stack `ocd-epic-35-e35c`, `ci/stack.sh up --name e35c --env 'OCUDOCKET_STEPS=1 2a'`, attempt=1, full CPU, torn down after): unmutated, `guide-route-clean` passed 2 of 2 with `guide_route_approve_seconds=6.9` and `6.9` (after the review's comment-only patches). `mutation: LARGEST_APPROVE_NOTICE_MS = 5_000 → guide-route-clean at full CPU red 2 of 2 at the notice wait in approve() ("Timeout: 4951ms / 4956ms", guide-route.ts:436), with guide_route_approve_seconds=5.0 printed per press`. Restored by `cp`, checked with `cmp`.

**QA stage (Rule 19, stack-free, no stack started).** (QA) `web/browser/guide-route-bound.spec.ts`, 2 tests, run as `cd web && node_modules/.bin/playwright test browser/guide-route-bound.spec.ts` (2 passed in 0.4 s; no `OCD_SCREEN_*` variable; found by the browser specs' default run, which the install tier's default tier runs whole). It pins what the stack runs could not: the uid mapping of `approveNoticeMs` (NAMED 20 s; five other uids, 10 s each, which closes the "10 s branch has no test" gap), the two constants' values, and, from the source of `approve()`, that the bound is taken from `detail.uid` before `agreed`, that `agreed` precedes the agree click, that the wait is `limit - (Date.now() - agreed)`, and that the one `guide_route_approve_seconds=` print sits inside the `finally` of that wait. Each mutation applied to `web/browser/guide-route.ts` (a copy kept in the scratchpad), observed red, restored by `cp` and checked byte-identical (`cmp`; `git status --short` shows only the new spec):
- `mutation: approveNoticeMs returns LARGEST_APPROVE_NOTICE_MS for every uid → guide-route-bound.spec.ts test 1 red (Expected 10000, Received 20000)` (AC 4, uid mapping).
- `mutation: LARGEST_APPROVE_NOTICE_MS = 10_000 → guide-route-bound.spec.ts test 1 red (Expected 20000, Received 10000)` (AC 4, the named constant; the stack-side red for the same mutant is AC 1's above).
- `mutation: the wait's timeout limit - (Date.now() - agreed) shortened to limit (the wait no longer counted from agreeing) → guide-route-bound.spec.ts test 2 red` (AC 4, "the wait still starts at agreed").
- `mutation: the print moved out of the finally, after the wait → guide-route-bound.spec.ts test 2 red` (AC 3 by source; the stack-side red, no `guide_route_approve_seconds=` line, is recorded above). A first version of that test's assertion let this mutant pass; it was tightened to match the `try`/`finally` shape and the mutant then went red.
`npm run lint` rc=0, `bash ci/static-checks.sh` rc=0 after. AC 1, 2 and 3's stack runs and their mutations (2 of the 3 ACs with a stack red) are the implement stage's, recorded above, not re-run by QA; AC 2's mutation is code review's (above). `docker compose ls -a | grep -c ocd-epic-35` = 0.

**Manual checks:**
- `web/browser/guide-route.ts`: both constants carry their basis comment (NFR-8; U-245 with its numbers and Story 3.5's rule); `approve()`'s doc comment names the size-aware bound; `agreed` is still taken just before the agree click.

Shared surfaces: the helper's exports gain `APPROVE_NOTICE_MS`, `LARGEST_APPROVE_NOTICE_MS` and `approveNoticeMs` (no existing export changes); the `guide_route_approve_seconds=` output line now also prints on a failed wait (read by nothing in `ci/`); QA's stack-free `web/browser/guide-route-bound.spec.ts` joins the install tier's whole-folder browser run (`ci/install-tier/default.sh:146`, which checks only the exit code) and passes there with no `OCD_SCREEN_*` variable. Nothing lists or counts `web/browser/*.spec.ts`. Every test added or changed passes on a fresh environment, in either order.

**Measured in the implement stage** (this Mac, arm64; throwaway stacks `ocd-epic-35-e35r` with `1 2a` and `ocd-epic-35-e35d` with the demo setting and `1 2a`, one at a time, both torn down; the IRIS container slowed with `docker update --cpus`; the browser not slowed). `guide_route_approve_seconds` per `approve()`, in run order:

| Spec | Full CPU | 0.33 CPU | Result |
| --- | --- | --- | --- |
| `guide-route-clean` | 6.9, 6.9 | 14.0, 13.5 | 2 passed at each setting |
| `guide-route-reset` | 6.9, 6.9 | 14.5, 13.5 | 3 passed at each setting |
| `guide-route-demo` (demo stack) | 6.9, 6.9 | 13.9, 13.4 | 2 passed at each setting |
| `guide-route-used`, `-restore`, `-cut` (full CPU) | -- | -- | 2, 1, 1 passed, none skipped |

Every 0.33 CPU value is under the 20 s bound (slowest 14.5 s, 5.5 s below the bound, 27.5% of the bound; U-245's 29.6% is the bound over its slowest run, 15.436 s, as (20 - 15.436) / 15.436) and in line with U-245's basis (max 15.436 s). These are 2 runs per spec per setting, a check that the spec passes at the hosted-class setting; they do not re-derive the bound (U-245's 10 runs do). No other wait of the route specs went red at 0.33 CPU. The first `guide-route-restore` red (`guide-route.ts:143`, a POST) came from two runs of the same spec started at once against one stack (an implement-stage slip); the single run alone passed.

Mutations, at 0.33 CPU on `e35r` (guide-route-clean, 2 of 2 red each):
- `LARGEST_APPROVE_NOTICE_MS = 10_000`: red at the notice wait in `approve()` ("Timeout: 9952ms / 9953ms"), and one `guide_route_approve_seconds=10.0` line per failed press (AC 1, AC 3).
- the same, with the print moved after the wait (no `finally`): red ("Timeout: 9953ms / 9947ms"), no `guide_route_approve_seconds=` line (AC 3).
Restored from a copy; `git diff --stat` unchanged afterwards. `bash ci/static-checks.sh`: rc=0. `git diff --stat`: only `web/browser/guide-route.ts` (plus this spec); no changed line touches `PRESS_LIMIT_MS` or the 1 s progress bound.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `web/browser/guide-route.ts` now asserts the size-aware bound of owner decision U-245: `approve()` waits for the Approve result notice up to `approveNoticeMs(detail.uid)` from agreeing, 20 s (`LARGEST_APPROVE_NOTICE_MS`, basis beside it) for `stop-buying__all` and 10 s (`APPROVE_NOTICE_MS`, NFR-8) for any other uid. The wait still starts at `agreed`. `guide_route_approve_seconds=` prints on a pass and on a failed wait. No product or held file changed; no footprint extension. QA added the stack-free `web/browser/guide-route-bound.spec.ts` (inside the footprint `web/browser/guide-route*`).

**Files changed.** `web/browser/guide-route.ts` (the three exports, the bound in `approve()`, `try/finally` print, comments); `web/browser/guide-route-bound.spec.ts` (QA, 2 stack-free tests); this spec (measurements, triage log).

**Measured `guide_route_approve_seconds`** (this Mac, arm64; the IRIS container only slowed): full CPU: clean 6.9, 6.9; reset 6.9, 6.9; demo 6.9, 6.9. 0.33 CPU: clean 14.0, 13.5; reset 14.5, 13.5; demo 13.9, 13.4. All under 20 s; all tests passed at both settings; `guide-route-used` (2), `-restore` (1) and `-cut` (1) passed at full CPU. Mutations (0.33 CPU): bound at 10 s -> red at the notice wait ("Timeout: 9952ms / 9953ms") with `guide_route_approve_seconds=10.0` printed per press; print outside `finally` -> red with no line. `bash ci/static-checks.sh` rc=0. Both stacks (`ocd-epic-35-e35r`, `ocd-epic-35-e35d`) torn down.

**Review.** 4 layers, 11 findings: 0 high, 0 medium; patches applied 2 (low: headroom wording, doc-comment wrap); deferred 0; rejected 9 with the reasons in the Review Triage Log. Follow-up review recommended: false.

**Residual risks.** The hosted value is not re-measured here (Epic 33's run names it); the 10 s branch of `approveNoticeMs` has no caller (decided in-stage); since QA it is pinned by `guide-route-bound.spec.ts` test 1. `guide-route-bound.spec.ts` test 2 reads `approve()`'s source text, so a harmless rewrap can turn it red (DW-730, wontfix-accepted). A first `guide-route-restore` red (`guide-route.ts:143`) came from two runs started against one stack at once; the single rerun passed.
