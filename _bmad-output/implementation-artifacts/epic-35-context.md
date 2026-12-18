# Epic 35 Context: Linux guide specs

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Epic 19's guide specs merged on local (macOS) gates and had never run on a hosted Linux runner. Epic 32's hosted run (49128825016) then showed two reds on the feature head. The first is three Part 1 component specs that time out on Linux in the `static` job's gallery, after which `static` is cancelled at its 45-minute limit. The second is the guide-route specs, which miss the Approve result notice in `install-probes`. The release run needs both jobs green with no flake exceptions. This epic finds the measured cause of each red and fixes that cause, so that what the specs check is what a judge on Linux actually sees. It was split out of Epic 33 so the unknowns could start in parallel in lane E.

## Stories

- Story 35.1: Find why the guide's Part 1 specs time out in a Linux browser, and fix the cause
- Story 35.2: Find why the guide-route specs miss the Approve notice on a hosted runner, and fix the cause

## Requirements & Constraints

- **Cause first.** Measure before you change any timeout or bound. The fix goes in a spec, a helper or product code. Never raise Playwright's 30 s timeout or `static`'s 45-minute limit as the fix, and never raise an Approve bound beyond what the owner has set (below).
- **Escalation.** If a measurement shows a real step of 30 s or more in product code, report it to the Contest Planner at once, because a judge would see it. Do not wait for the story to finish.
- **Each story must state its finding.** 35.1 states whether the Part 1 steps really take over 30 s in a Linux browser, and where the time goes. 35.2 states whether the notice wait includes the Approve itself, and where the time goes.
- **Approve speed bounds (amended by owner decision U-245).**
  - Progress shows within 1 s of Approve.
  - Every decision except the largest: the decision has left the list and the figures are updated within 10 s, in 9 of 10 cases.
  - The largest Approve, stop buying all lines (`stop-buying__all`, 172 lines): its result within 20 s, timed from agreeing to the cancel to the result notice.
  - Basis for the 20 s: 10 runs at 0.33 CPU, max 15.436 s, median 13.70 s, times 1.25 and rounded up to the next 5 s (29.6% headroom). No product speed work is planned for this Approve; the miss against 10 s stays recorded (DW-707) with its numbers.
- **Known data (run 49128825016).** Part 1 component specs:
  - `web/components/guide-part1.spec.ts` lines 121, 184 and 200 hit 30 s on Linux. The gallery's other 522 tests passed.
  - On macOS the same file passes 9 of 9 in 3.1 s.
  - `static` was cancelled at 45.2 min.
- **Known data (same run).** Guide-route specs:
  - `guide-route-clean`, `-reset` and `-demo` `.spec.ts` fail at `guide-route.ts:415`. The result notice for `stop-buying__all` did not appear within 10 s.
  - The Approve press took 8,323 ms (`approve_press_ms`). Earlier hosted runs took 6,852 to 8,302 ms.
  - `install-probes` took 85.6 min.
- **Done when (35.1).** The three tests pass in the Linux container that `static` uses (no IRIS stack is needed) and on macOS, and `static`'s gallery fits within 45 minutes.
- **Done when (35.2).** The guide-route specs assert the size-aware bound: 20 s from agree to the result notice for `stop-buying__all`, 10 s for any other decision a route spec times. The bound is a named constant with its basis written beside it, and the wait still starts at agree. The three specs pass on an `install-probes` stack.
- **Route outcome the guide-route specs assert.** After Approve and agreeing to the cancel, the progress line shows within 1 s. The home view then shows its "Done." result notice within the bound above, with the count marked "Changed".
- **Merge gate.** The epic merges on local gates plus runs in the Linux container. The fix is then confirmed in Epic 33's hosted `ci-check` run (no separate hosted run for this epic).
- **Timing-fix rule (shared with Epic 33).** A timing fix either removes the wall-clock fragility or sets a budget from measured hosted data, with the basis written in the test. A bare limit raise is not a fix. Any further change to an FR or NFR limit goes to the Planner with data.
- **Measurements state their CPU setting.**

## Technical Decisions

- **Test tiers.** Component tests are tier 1: they need no instance and run in `static` through `ci/tests/web.test.sh` against the test-only gallery build (`npm run gallery`, served by `web/tools/serve-dist.mjs`, never in the release tree). Browser specs are the browser tier: Playwright 1.65.1 in Chromium, against a running stack.
- **Guide-route stack.** The guide-route specs run on a stack started by `ci/stack.sh` with build step 2a on. They start from a restore, at 1024 by 768.
- **Assertions.** Tests assert states, not sentences, except wording marked Fixed.
- **Hosted runners are slower.** Hosted runners are 2 vCPU x64 and slower than the development Mac. Locally, 0.33 to 0.6 CPU stands in for a slow runner; the 20 s bound was measured at 0.33 CPU.
- **Budget rule (Story 3.5's rule).** A time budget is the measured maximum times 1.25, rounded up to the next 5 s, with the arithmetic written beside the constant.
- **Hosted-run rule.** An epic whose new specs never ran hosted gets its hosted run before merge. This epic is the exception: its fix is confirmed in Epic 33's hosted run.

## Cross-Story Dependencies

- **Order.** Do 35.1 (DW-708) first; it needs no stack. 35.2 (DW-707) uses one stack at a time from lane E, under the stack rule (U-239).
- **Files under test.** Both stories exercise Epic 19's files: `guide-part1.spec.ts` and the guide-route helper `web/browser/guide-route.ts`, plus the guide step components. Keep edits narrow.
- **Story 19.3.** Its acceptance wording was amended for the 20 s bound (home view within 20 s of agreeing for the 172-line Approve); the guide-route specs are its tests.
- **Footprint check.** Check edits against Epics 33, 34, 26 and 21, which are building in parallel:
  - Epic 33.1 owns the wall-clock fixes in ExecutorTest and ApproveTest.
  - Epic 33.3 owns the install and browser flakes. `ci/install-tier/lib.sh` is at its 1000-line cap.
- **Downstream.** Epic 30 (release) waits for this epic. Epic 33's hosted run is where the fixes are named.
