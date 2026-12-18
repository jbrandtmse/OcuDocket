---
title: 'Story 5.0: Epic 4 deferred cleanup: the guide-file seam and the CI time limits'
type: 'chore'
created: '2026-12-04'
status: 'done'
baseline_revision: '6c9f8735a9141ee7ebfd4645fbc2ee18a399dc6f'
baseline_commit: '6c9f8735a9141ee7ebfd4645fbc2ee18a399dc6f'
review_loop_iteration: 0
followup_review_recommended: true
context: []
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** A lane's guide step is judged by two different silent filters: the four ways use `taskSteps`/`isStep`, while the strip, `guidePresent` (the header switch) and the finish count use `stripSteps`/`isStripStep`. A step that passes the first and fails the second shows contest words as a way with no switch to hide them, and nothing checks a guide file when the screen is built (retro F-3, A-3). Separately, the hosted CI jobs `static`, `install-probes` and `install-refusals` sit close to their time limits (install-probes 18.8 of 20 minutes on Epic 4's last green run), and a slow Chromium package mirror adds about 7.7 minutes (retro F-1, A-2, DW-121).

**Approach:** Build the ways from the strip's one well-formed list, and turn the strip's own rule into a fault finder that names the first bad field. The generator carries each guide step's area folder, and a Vitest spec over the generated `guideSteps` fails `npm test` (the command whose `pretest` runs the generators) naming the folder and the field. Raise the three jobs' `timeout-minutes` with the measurements recorded, pinned by the existing workflow check.

## Boundaries & Constraints

**Always:**
- "Well formed" keeps exactly today's `isStripStep` conditions (`web/src/app/guide/steps.ts` L75-L85): `id` a non-empty string; `number` an integer from 1 to 8; `label` and `next` keys of the generated `strings`; `event` a non-empty string or a non-empty array of non-empty strings; `opens` absent or a non-empty string. Fields are checked in that order and the first failing one is named. The strip predicate is built from the fault finder, so there is one rule.
- A way is a step of `stripSteps(steps, features)` whose `task` is a number and whose `opens` is set, in the strip's order (number, then id).
- The runtime filters stay (the absence rule from Story 4.4 is unchanged): a malformed step is still absent at run time; the build check is what stops it shipping.
- The check's failure line is `web/src/app/<folder>/guide.ts: <field>`, one line per malformed step, ordered by folder. It is test output, not product text.
- Comments state the contract, never the history (Rule 14); ASCII only in source.
- In `.github/workflows/ci.yml` only the `timeout-minutes` of `static`, `install-probes` and `install-refusals` change, each with a short basis comment in the style of the `install` job's (L148-L151).

**Never:**
- Change what a well-formed step means: no range check on `task`, no list of known event names (`events.ts` says a guide file may name any string), no duplicate-number or duplicate-id rule.
- Load guide files in a `web/tools` script through a hand-made TypeScript loader (see Design Notes).
- Move `--screen` into its own job, or change any other job (`tier2`, `tier3`, `release-tree`, `install`, `ipm-install`), the triggers or the steps.
- Edit a contended path (common.md), `README.md`, `contract/**`, or add a dependency.
- `git commit`, `git push`, `git reset`, `git rebase`, or anything that mutates a remote or triggers CI.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Well-formed lane step | A lane's area folder, step `{id, number: 5, label, next, event: taskCheckLoaded(1), opens, task: 1}`, feature listed, guide on | One way under "The four tasks", one strip step, switch present, counted by the finish | No error expected |
| Old way filter accepted, strip filter dropped (AC1) | `{id, number: 5, label, opens, task: 1}` with no `next` and no `event` | Run time: no way, no heading, no strip step, no switch. Build check: `web/src/app/<folder>/guide.ts: next` | `npm test` exits non-zero |
| Missing or unusable `event` | `event` absent, `''`, `[]`, `['']` or `7` | `<folder>/guide.ts: event` | `npm test` exits non-zero |
| Step number outside 1 to 8 | `number` 0, 9, 5.5 or `'5'` | `<folder>/guide.ts: number` | `npm test` exits non-zero |
| No `id`, no `next`, bad `label`, empty `opens` | `id` absent or `''`; `next` absent or not a key; `label` not a key; `opens: ''` | Names `id`, `next`, `label`, `opens` respectively | `npm test` exits non-zero |
| Two guide files, one malformed | Folders `a-area` (well formed) and `b-area` (no `event`) | Exactly one line: `web/src/app/b-area/guide.ts: event` | `npm test` exits non-zero |
| Task without `opens` | Well-formed step with `task: 2`, no `opens` | A strip step, not a way; no fault (unchanged meaning) | No error expected |
| No guide file (production today) | `guideSteps` is `[]` | Check passes; no ways, no strip, no switch | No error expected |
| Integration: consumers of the one list | `ocu-task-ways` (home), `Guide.steps` -> strip, `Frame.guidePresent` -> header switch, finish count | All four read `stripSteps`; every way is a strip step, so a way never shows without the switch | No error expected |
| CI caps (DW-121) | `.github/workflows/ci.yml` | `static` 30, `install-probes` 40, `install-refusals` 30 minutes; every other job as before; `ci/tests/package-files.test.sh` pins all three | Workflow check fails on any other value |

</intent-contract>

## Code Map

- `web/src/app/guide/steps.ts` -- L37-L57 `GuideFile` (doc names `task` as "one of the four ways"), `TaskStep`, `StripStep`; L60 `GUIDE_STEPS` token (factory = generated `guideSteps`); L62-L65 `isKey`, `isEvent`; L67-L72 `isStep` (the way filter, to remove); L75-L85 `isStripStep` (the rule to keep); L88-L90 `taskSteps`; L93-L97 `stripSteps`.
- `web/src/app/shell/area.ts` -- L54-L57 `GuideStep`; L71 `AreaGuideStep = GuideStep & {feature}`; L86-L88 `guideOf(areaInfo, step)`. Siblings that already carry the folder: `slotsOf(folder, areaInfo)` L77, `entriesOf(folder, areaInfo)` L82. L101 `invalidRoutePaths` is the precedent for a rule on what the area folders supply.
- `web/tools/gen-areas.mjs` -- L51-L54 emits `guideOf(area${index}, guide${index})`; L27-L31 existing "guide.ts but no area.ts" failure.
- `web/tools/generators.test.mjs` -- L191-L207 asserts the generated `guideOf(area1, guide1)` line (regex L202).
- `web/src/app/shell/shell.spec.ts` -- L320-L330 the route rule run over the real generated `areaRoutes`: the pattern the new guide check copies.
- `web/src/app/guide/guide-state.ts` -- L92-L93 `steps = stripSteps(...)`, `present`; L133 `frame.guidePresent.set(present)`; finish via `checksLine(steps, done)`. Unchanged; already on the one list.
- `web/src/app/task-check/task-ways.component.ts` -- L25 `ways = taskSteps(...)`; template renders nothing when empty.
- `web/src/app/shell/app-header.component.html` L12 and `root.component.html` L15 -- switch and strip gated on `guidePresent`; `home.component.ts` L34 gates guide-only slots on `guideOn` alone (why a way without a strip step had no switch).
- `web/src/app/guide/guide.spec.ts` -- L42-L44 `step()` fixture (AreaGuideStep); L106-L144 `stripSteps` tests, L141-L144 "leaves taskSteps as it was" (replace).
- `web/src/app/task-check/task-check.spec.ts` -- L71-L73 `step()`/`way()` fixtures (no `next`/`event`: they stop being ways); L82-L108 `taskSteps` tests; L166-L200 `ocu-task-ways` component tests.
- `web/src/app/task-check/gallery/task-harness.ts` L51-L60 `testTaskSteps`, `web/src/app/guide/gallery/guide-harness.ts` L30-L75 `partOne` -- test steps that need the new `folder` field; both are already well formed.
- `web/src/app/guide/events.ts` -- `GUIDE_EVENT`, `taskCheckLoaded(task)`; "a guide file may name any string".
- `ci/tests/web.test.sh` -- L110-L139 test-only area copy whose `guide.ts` is malformed today (`{ id: 'zz-guide-step' }`); L170-L178 greps `guideOf(area$zn, guide$zn),`; L286-L305 the route-rule case (`npm test` on the copy, log names the path): the precedent for the guide case.
- `.github/workflows/ci.yml` -- `static` L15-L17 (15), `install-probes` L185-L189 (20), `install-refusals` L228-L232 (20); `install` L148-L152 basis comment to mirror.
- `ci/tests/package-files.test.sh` -- L246-L298 `workflow_check`: L272-L276 pins install 35 and install-probes/install-refusals 20; L428-L429 mutant "an install job over the cap" (anchored on install-refusals' header, `20` -> `45`); L430-L431 mutant on `timeout-minutes: 35` (asserts it occurs once).

## Tasks & Acceptance

**Execution:**
- `web/src/app/shell/area.ts` -- `AreaGuideStep` gains `readonly folder: string`; `guideOf(folder, areaInfo, step)` returns `{ ...step, feature, folder }`, like `slotsOf`/`entriesOf` -- the check can name the folder.
- `web/src/app/guide/steps.ts` -- Add `GuideField` (`'id' | 'number' | 'label' | 'next' | 'event' | 'opens'`) and `guideStepFault(step: GuideStep): GuideField | null` holding today's `isStripStep` conditions in that order; make `isStripStep` `guideStepFault(step) === null`; remove `isStep`; make `taskSteps` `stripSteps(steps, features).filter(...)` keeping steps with a numeric `task` and a set `opens`; make `TaskStep` `StripStep & { readonly opens: string; readonly task: number }`; add `malformedGuideSteps(steps: readonly AreaGuideStep[]): string[]` giving `web/src/app/<folder>/guide.ts: <field>` per malformed step, by folder; update the `GuideFile` doc for `task` (a well-formed step with `task` and `opens` is a way) -- A-3: one rule, one list.
- `web/tools/gen-areas.mjs` -- emit `guideOf('<folder>', area<i>, guide<i>),`; update its header comment.
- `web/tools/generators.test.mjs` -- the L202 regex expects `guideOf\('b-area', area1, guide1\)` (the node test that the generator carries the folder).
- `web/src/app/guide/guide-files.spec.ts` (new) -- (1) over the real generated `guideSteps`: `expect(malformedGuideSteps(guideSteps), <the lines joined>).toEqual([])`, the guide-file check `npm test` runs after the generators; (2) unit tests of `guideStepFault`/`malformedGuideSteps` for every matrix row, including one malformed and one well-formed file in two folders (only the malformed one is named) and a well-formed task step without `opens` (no fault).
- `web/src/app/guide/guide.spec.ts` -- `step()` adds `folder: 'zz'`; replace "leaves taskSteps as it was" with the AC1 pin: a step with number, task, opens and label but no `next`/`event` is not a way, and every way is a strip step.
- `web/src/app/task-check/task-check.spec.ts` -- `step()`/`way()` fixtures add `folder`, `next` and `event` so a way is a well-formed step; keep the existing exclusion cases and add the AC1 case to "leaves out ..."; in `ocu-task-ways` add "renders nothing for a step the strip drops" (no `next`/`event`: no heading, no link).
- `web/src/app/task-check/gallery/task-harness.ts`, `web/src/app/guide/gallery/guide-harness.ts` -- add `folder` to the test steps (and to any other fixture the compiler names); no other change.
- `ci/tests/web.test.sh` -- the base test area's `guide.ts` becomes a well-formed `GuideFile` (number 5, label and next `shell.failure.try-again`, event `zz-guide-done`); the generated-line grep expects `guideOf('zz-test-area', area$zn, guide$zn),`; new case: the copy's `guide.ts` without `event` -> `npm test` exits non-zero and its log holds `web/src/app/zz-test-area/guide.ts: event`; then the well-formed file back -> `npx ng test --watch=false --include src/app/guide/guide-files.spec.ts` exits 0 (if the builder refuses `--include`, the full `npm test` on the copy); both before the route-rule case; header comment updated -- A-3's pin on real guide files.
- `.github/workflows/ci.yml` -- DW-121: `static` 15 -> 30, `install-probes` 20 -> 40, `install-refusals` 20 -> 30, each with a two-to-four-line basis comment (longest hosted time, the slow-mirror delta, the margin), from the table in Design Notes.
- `ci/tests/package-files.test.sh` -- `workflow_check` pins `static` 30, `install` 35, `install-probes` 40, `install-refusals` 30 (tier2/tier3 stay 20); the "an install job over the cap" mutant anchors on install-refusals' header with `30`; add the mutant "the static job back at 15 minutes" expecting `static timeout: 15`.

**Acceptance Criteria:**
- AC1: Given the guide steps the area folders supply, when the four ways, the strip, the header switch's presence and the finish count are worked, then all four come from `stripSteps` (ways = its steps with a numeric `task` and `opens`), and a step the old way filter accepted and the strip filter dropped (no `next`, no `event`) renders no way and no heading in `ocu-task-ways`.
- AC2: Given the test-only area copy in `ci/tests/web.test.sh` whose `guide.ts` has no `event`, when `npm test` runs (generators, then Vitest), then it exits non-zero and the log names `web/src/app/zz-test-area/guide.ts: event`; and with a well-formed `guide.ts` the guide-file check passes and the copy builds.
- AC3: Given `.github/workflows/ci.yml`, when `ci/tests/package-files.test.sh` runs, then `static` is 30, `install-probes` 40 and `install-refusals` 30 minutes, every other job is as before, and the measurements behind the values are in this spec's Design Notes and in the jobs' comments (DW-121).
- AC4: Given the changes, when Vitest, the node tool tests, the screen lint, the gallery and the browser specs `guide.spec.ts`, `task-check.spec.ts` and `kpi-tiles.spec.ts` run on a throwaway `ci/stack.sh` stack, then all pass with none skipped.

### Review Findings

Code review 2026-12-04 (full-opus tier; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, plus the reviewer's Rule 2, 3 and 6 checks). Every entry is low, fix-risk low (comment, test or tracking-line edits that the suite re-checks), in-story, spec-clear unless stated. All patches applied; after them `npm test` (358 Vitest, 209 node), `npm run lint`, `ci/static-checks.sh`, `ci/tests/package-files.test.sh` (21 PASS) and `ci/tests/web.test.sh` (30 PASS, 132 s) are green. Rule 3: the ways render through the new `taskSteps` in the gallery's Chromium specs (`web/components/task-check.spec.ts`, the four ways) and the browser specs on stack `s50`, and the guide-file check is invoked for real on an area copy by `web.test.sh`; nothing user-visible changes for production, which has no guide file. Rule 6: AD-2, AD-15, AD-18, AD-22, AD-23 hold (the generator finds guide files, labels are catalog keys, the check is a tier 1 component test, stacks only through `ci/stack.sh`).

- [x] [Review][Patch] MED (Rule 19, found while re-running the `it.skip` mutation): the area copy holds only `web/`, so `shared-components.spec.ts` (it reads the EXPERIENCE file under `_bmad-output/`) fails there and every `npm test` on the copy exits non-zero; AC2's "exits non-zero" could not fail, and a check that only printed its lines would have passed. Fixed: the copy links the repository's `_bmad-output`; the route-rule case on the same copy gains the same discrimination [ci/tests/web.test.sh:116]
- [x] [Review][Patch] The base guide file's comment says the malformed case comes after the route rule; it runs before it [ci/tests/web.test.sh:137]
- [x] [Review][Patch] `guideStepFault`'s doc calls the check "the build check"; only `npm test` runs it, not `ng build` [web/src/app/guide/steps.ts:73]
- [x] [Review][Patch] The `static` timeout comment calls the 8.25 min the install job's setup (it was its Chromium step) and gives the other jobs 0.6 (the same step took 0.6 to 0.9) [.github/workflows/ci.yml:17]
- [x] [Review][Patch] The `install-probes` timeout comment's "about 1 min for the next browser spec" is an estimate not marked as an inference, unlike the `install` job's [.github/workflows/ci.yml:192]
- [x] [Review][Patch] The QA one-list tests read the finish count through `checksLine(guide.steps())`, not `Guide.finish()`, so a finish that read another list would pass [web/src/app/guide/guide.spec.ts:303]
- [x] [Review][Patch] "does not check ... whether ids repeat" passes one step to a per-step function; nothing pins the Never list's no-duplicate rule on a list [web/src/app/guide/guide-files.spec.ts:76]
- [x] [Review][Patch] The generator header says slots and entries carry the folder so a check can name a bad one; they carry it for their order [web/tools/gen-areas.mjs:2]
- [x] [Review][Patch] Comment wrapping: a 161-character line in the `GuideFile` doc; a stub line and a 191-character line in the `package-files.test.sh` header, which also puts the static job's 30 inside the install jobs' sentence [web/src/app/guide/steps.ts:38, ci/tests/package-files.test.sh:21]
- [x] [Review][Patch] The ways' contract docs still say a way is any guide step that declares a task (footprint extension: both files are in the task-1 area, not contended) [web/src/app/task-check/task-ways.component.ts:10, web/src/app/task-check/area.ts:4]
- [x] [Review][Patch] The well-formed guide case's FAIL line tails only the `ng test` log, which does not exist when `npm run generate` failed [ci/tests/web.test.sh:326]
- [x] [Review][Patch] Rule 2 (weak reason, LOW): the three timeout mutants are near-copies of one script (find the job's header, then its timeout line); one helper, `cut_timeout`, beside `cut_job`, writes all three [ci/tests/package-files.test.sh:429-436]
- [x] [Review][Patch] Rule 19: AC2's second half (a well-formed file passes the check) has no `mutation:` line [spec ## Verification]
- [x] [Review][Patch] Rule 19: the recorded `it.skip` mutation line names a red line that `web.test.sh` prints only when `npm test` fails, while saying it exited 0; re-run and corrected [spec ## Verification]
- [x] [Review][Defer] A well-formed step with a `task` and no `opens` counts in the finish's checks line but is not a way [web/src/app/guide/progress.ts:86] — deferred: by-design (the matrix row "Task without opens" and the Never list keep its meaning; `checksLine` counts present task steps since Story 4.4); ledger by-design

**Rejected:**
- edge-case-hunter: no range or type check on `task` -- by-design, the Never list forbids it.
- edge-case-hunter: two files with one id, or one number -- by-design, the Never list excludes a duplicate rule.
- edge-case-hunter: `ng build` and the release tree do not run the check -- by-design, the lead's ruling (the check is a Vitest spec under `npm test`, CI's static job); the runtime filter still drops the step.
- edge-case-hunter: a timeout mutant's search is not bounded to its job -- theoretical: it edits another job only when the job's own timeout is already wrong, which the base pin reports first.
- verification-gap: the real-list check is vacuous in the repo's Vitest run -- false as a defect: the `web.test.sh` case on a real area copy discriminates, with its recorded mutation.
- verification-gap: `guidePresent()` true matches the signal's first value -- false: the twin test's `false` pins that the guide writes it.
- verification-gap: no `mutation:` line for `install-refusals` at 30 or for AC4 -- false: Rule 19 asks one per AC; AC3 has two, and the in-suite mutant "an install job over the cap" runs every pass; AC4 is run-everything.
- acceptance-auditor: the two-file case is not pinned on real files -- by-design, the Design Notes decided the Vitest two-folder case plus the real malformed copy.
- acceptance-auditor: other lanes' hand-written `AreaGuideStep` fixtures would stop compiling -- false today: no other epic branch has changed a `web/` file since its merge base, and a missing `folder` fails the compiler loudly at that lane's tier 1.

## Spec Change Log

## Review Triage Log

### 2026-12-04 - Review pass
- verdicts: 20 findings - high 0, medium 4, low 13, false 3, maybe-false 0
- findings:
  - `[medium]` `[patch]` Blind: `guide-files.spec.ts` header says the check keeps a malformed file from reaching a build - `ng build` runs only `prebuild` (the generators), not Vitest, so the claim is wrong. Patched: the header now says the check runs under `npm test`, the command CI's static job runs.
  - `[low]` `[reject]` Blind: `task` of the wrong type or outside 1 to 4 is not reported - the intent's Never list forbids a range check on `task` and any change to what well formed means; by design.
  - `[low]` `[patch]` Blind: the `web.test.sh` guide-case comment narrates "passes the old way filter" (history, Rule 14). Patched to state the contract.
  - `[medium]` `[patch]` Blind: no mutant pins `install-probes` at 40. Same root cause as the verification-gap finding below. Patched: new workflow mutant "install-probes back at 20 minutes" in `package-files.test.sh`.
  - `[false]` `[reject]` Blind: the 0.2 min figure rests on a local measurement - the Design Notes and the `ci.yml` comment both say "measured locally", and 30 leaves a 45 percent margin; nothing is misstated.
  - `[low]` `[reject]` Blind: the failure line gives no reason or value - the line format is fixed by the intent; the field name is the specified output.
  - `[low]` `[reject]` Intent audit: no new test shows the header switch and finish count agree with the ways - both already read `stripSteps` unchanged (`guide-state.ts`), and "every way is a strip step" is asserted in `guide.spec.ts` and `task-check.spec.ts`; a new consumer test would add no discrimination.
  - `[low]` `[reject]` Intent audit: the real-list check runs on an empty `guideSteps` in the Vitest run - by design (production has no guide file today); the `web.test.sh` case on the area copy is the discriminating test, with its recorded mutation.
  - `[false]` `[reject]` Intent audit: the `opens` guard in `taskSteps` is redundant - `guideStepFault` allows `opens` absent, so the guard is needed for "opens is set".
  - `[medium]` `[patch]` Verification gap: no mutant for `install-probes` at 40 (AC3 names three values). Patched with the mutant above; its `mutation:` line is recorded.
  - `[low]` `[reject]` Verification gap: `static` is exempt from the `needs` check and nothing asserts it has none - the `static` job had no `needs` and no test of it before this story; no weakening.
  - `[low]` `[reject]` Verification gap: the empty real list proves nothing in Vitest alone - same as the audit finding above.
  - `[low]` `[patch]` Verification gap: the `--include` case in `web.test.sh` relies on `areas.ts` left by an earlier case. Patched: it runs `npm run generate` first.
  - `[low]` `[patch]` Verification gap, other: the `package-files.test.sh` header still said a 20 minute timeout. Patched to list 40, 30, 35 and the static 30, and the two new mutants.
  - `[low]` `[patch]` Edge case: the same stale header (same root cause, same patch).
  - `[medium]` `[patch]` Edge case: `guide-files.spec.ts` claim that the check stops a build (same root cause as the first finding, same patch).
  - `[low]` `[reject]` Edge case: `task` range or type (same as the second finding; by design).
  - `[low]` `[reject]` Edge case: duplicate ids or numbers pass - the intent's Never list excludes a duplicate-number or duplicate-id rule.
  - `[false]` `[reject]` Edge case: a step with no `folder` prints `undefined` - `AreaGuideStep.folder` is required by type and `guideOf` always sets it; no caller reaches this.
  - `[low]` `[reject]` Edge case: equal-numbered ways now order by id - the intent says a way follows the strip's order (number, then id); by design.

## Design Notes

**Architecture decisions.** AD-2 (a guide step is a `guide` file in the area folder, collected by the generator; no shared list is edited), AD-15 (`label`/`next` are catalog keys), AD-18 (generators run before every build; Node for build and CI only), AD-22 (tier 1: generators and component tests; browser tier on a stack), AD-23 (`ci/stack.sh` is the only way to start a stack; lanes add guide files in parallel). No AC contradicts an AD.

**Ledger.** DW-121 is addressed by the `ci.yml` and `package-files.test.sh` tasks and AC3.

**Integration ACs (Rules 1, 2).** The matrix row "Integration: consumers of the one list" and AC1 cover the consumers in this story.
- Consumed-by: Story 5.2 (the first lane guide file, step 5, must pass the check and show as way, strip step and switch); Story 6.2 (task 2's guide file); Story 7.5 (task 3); Story 8.4 (task 4); the Epic 3 Part 1 guide files and Epic 19's. Each lands in its own worktree and meets the same check at its tier 1.
- Consumes: the generated `guideSteps` (Story 1.4's generator), `stripSteps` (Story 4.4), the generated `strings` keys.
- Extend, don't copy: `guideStepFault` replaces the body of `isStripStep` (one rule; `isStep` is removed); `guideOf(folder, ...)` follows `slotsOf`/`entriesOf`; the guide check follows the route rule's check over `areaRoutes` in `shell.spec.ts` and its pin in `web.test.sh`.

**Decided in-stage.**
- "A node check run by the same test command" is a Vitest spec over the generated `guideSteps`, run under Node by `npm test`, whose `pretest` runs the generators; CI's `static` job runs it through `ci/tests/web.test.sh`. A guide file is a TypeScript module that may import Angular code (a `live` hook injects services, which carry decorators and parameter properties). Node's own type stripping refuses those, so a `web/tools` script that imported guide files would fail well-formed files. Only the Angular toolchain evaluates them faithfully. The route rule is checked the same way.
- "The node test pins the failure with one malformed and one well-formed guide file": on real files in `ci/tests/web.test.sh`'s area copy (AC2), plus the Vitest two-folder case. `generators.test.mjs` pins that the generator carries the folder.
- "Unknown `event`" means a value the guide cannot listen for (not a non-empty name or a non-empty list of names). Any event name stays allowed, as `events.ts` says.
- A well-formed step with a `task` and no `opens` stays a strip step and is not a way. It cannot be opened, and the AC says not to change what well formed means.
- `--screen` stays in `install-probes`: raising three limits is the smaller change and adds no job, runner start or image pull.
- CI caps are implementation details (decide). Basis: (longest hosted time + slow-mirror delta + Epic 5's added time) with at least 30 percent margin. That gives 30, 40 and 30 minutes. If the measured local time of this story's new `web.test.sh` cases takes `static`'s slow case above 23 minutes, `static` goes to 35 instead, and the `timeout-minutes: 35` mutant anchors on the `install` job's header.

**Measurements (hosted, `ubuntu-24.04`, from `gh run view --json jobs`).**

| Run | static | install-probes | install-refusals | Chromium step | `--screen` |
| --- | --- | --- | --- | --- | --- |
| 47193208895 (Epic 2 run 2) | 10.2 | 14.4 | 14.0 | 8.25 in `install`; 0.6-0.9 elsewhere | -- |
| 47199467924 (Epic 2 run 3) | 10.7 | 17.7 | 12.8 | normal | -- |
| 47256506112 (Epic 2 run 4) | -- | 17.7 (17m40s) | -- | normal | -- |
| 47330594327 (Epic 4 run 1) | 12.7 (red, ran to the end) | 16.0 | 13.5 | 0.5-0.7 | 3.8 |
| 47339143178 (Epic 4 run 2, green) | 11.4 | 18.8 (18m47s) | 13.1 | 0.4-0.5 | 3.7 |

Slow-mirror delta: 8.25 - 0.6 = about 7.7 min. Slow cases: static 12.7 + 7.7 + 0.2 (this story's two guide-file cases on the area copy, measured locally: 10 s for the failing `npm test` and 2 s for the passing `ng test --include`; the whole `ci/tests/web.test.sh` took 130 s) = about 20.6, so 30 (the 23-minute test for 35 is not met). install-probes 18.8 + 7.7 + 1 (Story 5.2's browser spec in `--screen`, inference; Epic 4's KPI spec took 12.8 s locally) = 27.5, so 40. install-refusals 14.0 + 7.7 = 21.7, so 30. Common.md: a later story that adds browser or install-tier cases raises its job's limit in that story.

**Footprint extensions (outside Epic 5's footprint, none contended):** `web/src/app/guide/steps.ts`, `web/src/app/guide/guide-files.spec.ts`, `web/src/app/guide/guide.spec.ts`, `web/src/app/guide/gallery/guide-harness.ts`, `web/src/app/shell/area.ts`, `web/src/app/task-check/task-check.spec.ts`, `web/src/app/task-check/gallery/task-harness.ts`, `web/tools/gen-areas.mjs`, `web/tools/generators.test.mjs`, `ci/tests/web.test.sh`, `ci/tests/package-files.test.sh`, `.github/workflows/ci.yml`.

**Story X.0 triage table** (lead, 2026-12-04; covers Epic 4's retrospective `epic-4-retro-2026-12-04.md`, the ledger at Epic 5's start, and the open `action_items`. Epic 1 and Epic 2 items belong to Epic 3's Story 3.0 triage, which owned that retro review.)

| Item | Source | Disposition |
|---|---|---|
| A-1 (item 29): CI run on Epic 4's final head before its merge | retro | terminal: past (Epic 4 merged at the orchestrator's gate); not Story 5.0 work |
| A-2 (item 30) with DW-121: raise the static, install-probes and install-refusals caps | retro, ledger | own:5-0-epic-4-deferred-cleanup |
| A-3 (item 31): guide-file seam fails loudly, one list for ways, strip, switch and finish | retro | own:5-0-epic-4-deferred-cleanup |
| A-4 (item 32): events.ts states that every task-step completing event carries a CheckSummary | retro | excluded: owned by the Epic 6 runner, whose Story 6.2 (the consumer) is in flight in its own worktree; editing events.ts here would race it |
| A-5 (item 33): one failing KPI declaration fails the whole kpis answer or only its tile | retro | excluded: an orchestrator decision; a story that meets it escalates |
| A-6 (item 34): stack browser test on the production build with real task numbers | retro | own:5-2-check-task-1-against-the-readme-from-guide-step-5 (plan input) |
| A-7 (item 35): four guide-frame edges for Epic 19's plan | retro | excluded: Epic 19's plan input |
| A-8 (item 36): file F-6, F-7, F-9, F-10, F-11, F-12 in the ledger | retro | resolved by the lead at the retro review: DW-153 to DW-157 (wontfix-accepted with reopen_if), DW-158 routed to 5-1 |
| A-9 (item 37): ledger entry for every wontfix-accepted review disposition | retro | excluded: Contest Planner's skill-rule change |
| DW-153 to DW-157 (F-6, F-7, F-9, F-10, F-11) | ledger (filed by x0) | terminal:wontfix-accepted |
| DW-158 (F-12) | ledger (filed by x0) | own:5-1-count-each-supplier-s-on-time-deliveries-in-a-kpi-over-ocudo |

## Verification

Run every command from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-5` with `export TMPDIR=<session scratchpad>`. Each command is its own foreground call with `timeout: 600000`; a call the harness moves to the background is waited for, never started twice. Temporary folders are made under `TMPDIR` and never deleted (Rule 22). Slot B is not used. Browser checks run on the throwaway stack `s50`, which this session starts and takes down. Build the release tree `D` as in Story 4.4 (a temporary `GIT_INDEX_FILE` under `TMPDIR`, `git add -A`, `write-tree`, then `bash ci/release-tree.sh --ref "$t" "$D"`). The account and password for the browser specs are the ones spec-4-4's Verification uses; never print the password.

Shared surfaces: the generated `areas.ts` `guideOf(...)` line (`generators.test.mjs`, `web.test.sh`); the `AreaGuideStep` type (new `folder`; fixtures in `guide.spec.ts`, `task-check.spec.ts`, both gallery harnesses); the set `taskSteps` returns (`task-check.spec.ts`, `guide.spec.ts`, the gallery's task-check and guide specs); the three `timeout-minutes` values (`package-files.test.sh` `workflow_check` and its timeout mutants). Every test added or changed passes on a fresh environment, in either order.

**Commands:**
- (loop) `cd web && [ -d node_modules ] || npm ci --ignore-scripts --no-audit --no-fund` -- expected: packages present.
- (loop) `cd web && npm test > "$TMPDIR/web-unit.log" 2>&1; echo rc=$?` -- expected: rc=0; `guide-files.spec.ts`, `guide.spec.ts`, `task-check.spec.ts` and `shell.spec.ts` pass; `generators.test.mjs` green.
- (loop) `cd web && npm run lint && cd .. && bash ci/static-checks.sh` -- expected: green.
- (loop) `bash ci/tests/package-files.test.sh > "$TMPDIR/package-files.log" 2>&1; echo rc=$?` -- expected: rc=0, the new static mutant PASS.
- (loop) `ruby -ryaml -e 'YAML.load_file(".github/workflows/ci.yml")' && git diff -U0 .github/workflows/ci.yml` -- expected: parses; hunks only in `static`, `install-probes` and `install-refusals`, only `timeout-minutes` and comment lines.
- (loop) `time bash ci/tests/web.test.sh > "$TMPDIR/web-tier1.log" 2>&1; echo rc=$?` -- expected: rc=0; the two new guide PASS lines. Record the added seconds of the two new cases in Design Notes (the `static` basis).
- (loop) `cd web && npm run gallery > "$TMPDIR/gallery.log" 2>&1; echo rc=$?` -- expected: rc=0; `task-check`, `guide`, `kpi-tiles`, `frame`, `shared-components` green in light and dark.
- (loop) Build `D`, then `bash ci/stack.sh up --name s50 --from "$D" > "$TMPDIR/s50.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) With `OCD_SCREEN_STACK=s50` and `OCD_SCREEN_URL` from `ci/stack.sh info --name s50`, as in spec-4-4: `cd web && node_modules/.bin/playwright test browser/guide.spec.ts > "$TMPDIR/s50-guide.log" 2>&1; echo rc=$?` -- expected: rc=0, all passed, none skipped.
- (loop) The same with `browser/task-check.spec.ts` -- expected: rc=0, 3 of 3.
- (loop) The same with `browser/kpi-tiles.spec.ts` -- expected: rc=0, none skipped.
- (loop) `bash ci/stack.sh down --name s50` -- expected: `ci/stack.sh ls` no longer lists it.
- (once) The other `ci/tests/*.test.sh` files, in two halves, one call each -- expected: green.

**Planned mutations (Rule 19).** Apply, observe red, revert, check the tree byte-identical; record a `mutation:` line when the test is written.
- `taskSteps` back to the old `isStep` filter -> AC1 Vitest (`guide.spec.ts` pin and `ocu-task-ways` "renders nothing for a step the strip drops").
- `guideStepFault` stops checking `event` -> `guide-files.spec.ts` event rows; `web.test.sh` guide case.
- The real-list `expect` in `guide-files.spec.ts` is skipped -> `web.test.sh` guide case ("npm test passes with a malformed guide file").
- `gen-areas.mjs` drops the folder argument -> `generators.test.mjs`.
- `static` back to 15 -> `package-files.test.sh` "the static job back at 15 minutes".

**Mutations run (Rule 19), each applied, observed red, reverted, tree byte-identical.**
- mutation: `taskSteps` back to a filter of the old `isStep` kind (number, task, opens, label, feature; no strip rule) -> red: guide.spec.ts "does not make a way of a step the strip drops, so a way is always a strip step"; task-check.spec.ts "leaves out a step with no task, a step that is not well formed, ..." (its no-next and no-event rows), "leaves out a step the strip drops, so that a way is always a strip step" and "ocu-task-ways renders nothing for a step the strip drops: no heading and no link".
- mutation: `guideStepFault` with the `event` line removed -> red: guide-files.spec.ts (the five event rows, the field-order case, the two-folder case) and guide.spec.ts "leaves out a step that is not well formed" and two more strip cases (10 failed).
- mutation: `it.skip` on the real-list check in guide-files.spec.ts -> red: `web.test.sh` "a guide file with no event passes the component tests" (the malformed copy's `npm test` exits 0; re-run at code review, after the copy gained its link to `_bmad-output`).
- mutation: `gen-areas.mjs` emits `guideOf(area<i>, guide<i>)` without the folder -> red: `generators.test.mjs` "areas: routes, slots, view entries and guide steps of every folder ...".
- mutation: `install-probes` back at 20 in the workflow copy -> red: `package-files.test.sh` "workflow mutant install-probes back at 20 minutes" expects `install-probes timeout: 20` (PASS, so the pin on 40 held).
- mutation: `static` back to 15 -> red: `package-files.test.sh` "workflow mutant the static job back at 15 minutes" expects `static timeout: 15` and the pin on 30 names it (PASS, so the pin held).

**QA stage (Rule 19; each mutation applied, observed red, reverted, tree byte-identical by `git diff` comparison).**
- Tests added (QA), both in files the implement stage created or changed: `web/src/app/guide/guide.spec.ts` (two cases in `describe('Guide')`: a lane step is a way, a strip step, the switch and a finish count from the one list; a task step the strip drops is none of the four) and `web/src/app/guide/guide-files.spec.ts` (`describe('guideOf')`: the folder and feature are carried, and the check names the malformed file's own folder). They close the matrix rows "Well-formed lane step" and "Integration: consumers of the one list" at the `Guide`/`Frame` level and pin `guideOf`'s runtime folder, which only the generated-line regex pinned before. `npm test` in `web/`: 358 Vitest tests (354 plus 4) and the node tests green.
- mutation: `taskSteps` filters the given steps instead of `stripSteps(...)` (AC1) -> red: guide.spec.ts "does not make a way of a step the strip drops, so a way is always a strip step" and "gives no way, no strip step, no switch and no finish count for a task step the strip drops (QA)".
- mutation: `guideOf` returns a fixed folder `'x'` instead of its argument (AC2, the folder in the failure line) -> red: guide-files.spec.ts "carries the area folder and feature on the step, so the check can name the folder (QA)" and "gives the folder of the file that is malformed, not the folder of another file (QA)".
- AC2 (event row), AC3 (`static` at 15, `install-probes` at 20) and the generator's folder argument keep the implement stage's demonstrated mutations above; AC4 is a run-everything criterion with no single mutation.

**Code review stage (Rule 19; each mutation applied, observed red, reverted, tree byte-identical by `git status --short` and a `git diff` checksum).**
- mutation: `guideStepFault` returns `'opens'` for a step with no `opens`, so a well formed file fails (AC2, second half) -> red: `web.test.sh` "the guide-file check fails on a well formed guide file" (also its `npm test` and gallery cases).
- mutation: `it.skip` on the real-list check, before the copy's `_bmad-output` link -> red only by the missing named line: the copy's `npm test` exited 1 on `shared-components.spec.ts`, which reads the EXPERIENCE file beside `web/`, so its exit code proved nothing. With the link the same mutation reds the exit-code branch (line above).
- mutation: `Guide.finish` leaves out the checks line -> red: guide.spec.ts "reads the ways, the strip, the switch and the finish count from one list: a lane step is all four (QA)" (and four finish cases).
- mutation: `malformedGuideSteps` names a repeated id as `id` -> red: guide-files.spec.ts "does not check the task, the event names or whether ids or numbers repeat".
- The three timeout mutant scripts written by the new `cut_timeout` helper are byte-identical to the scripts the three removed `printf` lines wrote; `package-files.test.sh` rc=0, all four timeout mutants PASS.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** One rule now judges a guide step: `guideStepFault` (steps.ts) names the first bad field, `isStripStep` is built from it, and `taskSteps` is `stripSteps` filtered to steps with a numeric `task` and an `opens`, so a way is always a strip step and never shows without the header switch. `guideOf` carries the area folder (generator and `AreaGuideStep`), `malformedGuideSteps` gives `web/src/app/<folder>/guide.ts: <field>` lines, and the new `guide-files.spec.ts` fails `npm test` on a malformed guide file. `static`, `install-probes` and `install-refusals` are raised to 30, 40 and 30 minutes with their basis in comments and Design Notes (DW-121).

**Files changed.** `web/src/app/guide/steps.ts` (fault finder, `taskSteps`, `malformedGuideSteps`); `web/src/app/shell/area.ts` (`folder`); `web/tools/gen-areas.mjs` and `web/tools/generators.test.mjs` (folder argument); `web/src/app/guide/guide-files.spec.ts` (new check and unit rows); `web/src/app/guide/guide.spec.ts`, `web/src/app/task-check/task-check.spec.ts` and both gallery harnesses (folder fixtures, AC1 pins); `ci/tests/web.test.sh` (well-formed base guide file, two new guide cases); `.github/workflows/ci.yml` (three timeouts and comments); `ci/tests/package-files.test.sh` (pins, static and install-probes mutants, header).

**Review.** 20 findings: 0 high, 4 medium, 13 low, 3 false. Patched: the check's header overclaim (medium), the missing `install-probes` mutant (medium), the `web.test.sh` comment history, the `--include` case's reliance on an earlier generate, and the stale `package-files.test.sh` header (low). Deferred: none. Rejected with reasons in the Review Triage Log (by design: `task` range or type, duplicate ids or numbers, tie order, failure-line reason; the rest false or not worth the added code).

**Follow-up review recommended: true.** Patched entries by verdict: medium 2, low 3. Unverified risk: the edited `web.test.sh` guide cases and the new `install-probes` mutant have run green on this machine only, not on a hosted runner.

**Verification (after the last patch, this machine).** `npm test` in `web/`: 354 Vitest tests and 209 node tests passed; `npm run lint` and `ci/static-checks.sh` green; `ci/tests/package-files.test.sh` rc=0 with both timeout mutants PASS; `ci/tests/web.test.sh` rc=0 (30 PASS, both guide cases among them, about 2 min 13 s). Before the review patches (no later source change touched them): the gallery (174 passed), the browser specs `guide.spec.ts` 3 of 3, `task-check.spec.ts` 3 of 3, `kpi-tiles.spec.ts` 7 of 7 on stack `s50` (taken down), and the other `ci/tests/*.test.sh` files in two halves, all green; the five planned mutations each red then reverted.

**Residual risks.** `static`'s slow-case margin rests on a local 12 s measurement added to hosted figures (30 minutes leaves about 45 percent). The check stops a malformed guide file where `npm test` runs (CI's static job and developers), not in `ng build` alone. The real-list check is vacuous until the first lane guide file (Story 5.2) lands.

**Footprint extensions.** As listed under Design Notes (all outside `src/OcuDocket/BI`, none contended).
