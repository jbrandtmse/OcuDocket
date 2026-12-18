---
title: "Story 17.6: Split the two largest web specs and keep the status region from the first render"
type: 'refactor'
created: '2026-12-09'
status: 'done'
baseline_revision: '7ead81163ef98d3517fb59db9d56a41373ea1716'
baseline_commit: '7ead81163ef98d3517fb59db9d56a41373ea1716'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-17-context.md'
warnings: [multiple-goals, oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** `web/src/app/decisions/decision-detail.spec.ts` (2,029 lines, 122 tests) and `web/src/app/strip/strip.spec.ts` (1,519 lines, 90 tests) each hold two or three stories' suites over one TestBed setup, so later stories add tests to files of mixed concern (E11 A-3). The `ChangedFigures` provider factory sits in the shell's service file, which therefore imports the KPI area (E11 retro). And the in-place region and the todo strip's container create their `<ocu-status>` together with the failure notice when a failure follows a ready state, so that region was not in the page before (DW-476).

**Approach:** First, a pure move. Each file's top-level `describe` blocks go unchanged into concern-named spec files in the same folder, with one shared helper file per folder. The move is proven by comparing the test-name lists before and after. `provideChangedFigures` moves into `web/src/app/shell/app.config.ts`. Then, for DW-476, `<ocu-status>` moves out of the state branch to be the first child of `.region` and of `.rows`. Only the structure assertions that this move breaks are adjusted (they were measured), and two new tests pin the fix.

## Boundaries & Constraints

**Always:**
- **Phase 1 (the split) is a pure move.**
  - Every `describe` and `it` keeps its title, nesting and body. Top-level `describe` blocks move whole, and keep their original order within each new file.
  - Epic 16's three role assertions (old L1588, L1916-1917) move unchanged.
  - Only `import` lines and file header comments are new. Each header says what its file pins.
- **Shared code (Rule 2: one copy).**
  - A module-level declaration used by two or more of a folder's new specs moves into that folder's one helper file. A declaration used by a single spec stays in that spec.
  - The old top-level `beforeEach`/`afterEach` become one exported function per helper file, which each new spec calls once at its top level. They are never registered as a side effect of an import (inference: with the builder's default `isolate: false`, a helper module evaluated once would register its hooks for one file only).
  - Helper files end in `.spec-setup.ts`, so the default `**/*.spec.ts` include does not pick them up. Measured on a scratch copy: a non-spec file that imports `vitest` and `tools/contract-examples.mjs` passes `ng build` and `npm run lint`.
- **`provideChangedFigures`** moves, with the same body, into the existing `web/src/app/shell/app.config.ts` and is exported from there. Afterwards `changed-figures.ts` imports nothing from `../kpi/`.
- **Phase 2 (DW-476): the hoist.**
  - `<ocu-status>` is always present, as the first child of the in-place `.region` and of the strip's `.rows`.
  - It holds the failure notice when the state is failed, the progress line while loading, and nothing once loaded or ready.
  - The loaded content and the rows stand after it as siblings, only when loaded or ready.
  - The visible states, the `.state` class and the text stay the same.
- Every assertion changed for the hoist is in the measured list below. Each change only accounts for the always-present region, and its reason is recorded under Design Notes.

**Never:**
- In phase 1: add, drop, rename or edit a case, its hooks or its order inside a describe. Touch Epic 16's three role assertions in either phase.
- Wrap the strip's rows or the in-place content inside the `<ocu-status>`: each job row's and confirm notice's own region would silently lose its role. Never place the region after the rows, which breaks the `:last-child` divider rules in `todo-strip.component.css`.
- Edit `web/tools/status-hosts.test.mjs` (it stays green as is), `tsconfig*.json`, `angular.json`, catalog strings, `contract/**`, `src/**`, `python/**`, `release/steps`, `.github/**`.
- Edit a contended path: `demo/**`, `ci/install-tier.sh`, `ci/install-tier/lib.sh`, `ci/tests/install-tier-cli.test.sh`, any Epic 31 path.
- Create `web/src/app/app.config.ts`, or move the existing `app.config.ts`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Split, names | old file at `$BASE`; new files after phase 1 | Same sorted list of "describe path > title": decisions 122 = 122, strip 90 = 90, all passed. Full suite 902 → 902 | Any difference fails, listing the missing and extra names |
| In-place, first answer | expanded, `load` pending | `.region`'s first child is the one `[role=status]`, holding the progress line. After the answer it is the same node, empty, and the content follows it | none |
| In-place, refetch fails after loaded | `reloadOnVersion`, the version moves, `load` rejects | The failure notice is in the same node and the content is gone. "Try again" brings the progress line, then the content, in the same node | none |
| Strip, first render | `getStrip` pending | `.rows`'s first child is `ocu-status`, holding the progress line | none |
| Strip, ready | the answer is in | The same node, empty. The rows follow it, and the dividers are unchanged | none |
| Strip, refetch fails after ready | the version moves, `getStrip` rejects | The failure notice (class `state`) is in the same node and the rows are hidden, as today | none |

</intent-contract>

## Code Map

**Measured at `a1d57c5a` (the epic head at planning):**
- Full component suite (`npx ng test`): 902 tests in 33 files, all passing. The two files: 122 + 90, with no duplicate names.
- A scratch copy with only the hoist applied failed exactly 6 tests, every one a structure assertion (listed in Tasks). `status-hosts.test.mjs` stayed green.
- A gallery run on that copy timed out at `components/strip.spec.ts` L102. Playwright treats an empty `display: contents` `ocu-status` as hidden, so `.rows > *`.first().waitFor() never resolves.

**The decisions spec:**
- `web/src/app/decisions/decision-detail.spec.ts`:
  - L1-28: imports.
  - L29-35: header.
  - Module level, shared by the new files:
    - `answers` L37, `Name` L39, `served` L41.
    - The stubs `frame`/`api`/`guide` L43-57.
    - The top-level `beforeEach` L59-81 and `afterEach` L83-86.
    - `words`/`all`/`one`/`settle`/`deferred` L88-110.
    - `Opened`/`openAt`/`open` L112-133.
    - `blocks` L134, `radios` L136, `approveButtons` L137.
  - Module level, view only: `blockNames` L135, `optionIds` L138, `labelOf` L140.
  - Module level, rows only: `rowsFixtures` L38, `RowsName` L40.
  - QA comment L777-779 (stays with its two describes). Approve comment L1265-1267.
  - No module `let`, no counter, no `vi.mock`. No literal `ocu-in-place-N` id is asserted (L240 uses a regex).
  - Top-level describes and their counts: L142-565 (10 describes, 33), L567-763 (5, 19), L765-775 (1), L781-895 (2 QA, 5), L897-1263 rows (22), L1269-2029 Approve (42, with its own hooks and `let`s L1270-1330).
- `ChangedFigures` is used in Approve only: L17, through `TestBed.inject`.

**The strip spec:**
- `web/src/app/strip/strip.spec.ts`:
  - L1-32: imports, including L21 `ChangedFigures, provideChangedFigures` from `../shell/changed-figures`.
  - L33-37: header.
  - Module level, shared by the new files:
    - `strips`/`rows`/`lists`/`Served`/`served` L40-44, `JOB`/`LIST` L46-47.
    - The mutable `stubs` L51-72 (reset in the `beforeEach`).
    - The step fixtures L74-78 and the dialog patch L81-82.
    - The top-level `beforeEach` L84-127, whose TestBed holds `provideChangedFigures()` at L119, and the `afterEach` L129-134.
    - `words`/`all`/`one` L136-142, `settle`/`stripWith` L144-156, `deferred` L158-166.
    - `jobRow`/`rowByTitle`/`linkOf`/`confirmOf`/`tones` L168-180.
  - Module level, reading only: `RELATIVE`/`DATE_TIME` L48-49.
  - Confirm comment L699-701.
  - 'Confirm, the press' L703-1468 has its own scoped helpers and `beforeEach` L704-772. L1300-1304 navigates the router and stays inside that file, in order.

**ChangedFigures:**
- `web/src/app/shell/changed-figures.ts`: L3 imports `KPI_CHANGED`. L1 has `Provider` in its import. L109-112 is `provideChangedFigures`, which moves.
- `web/src/app/shell/app.config.ts`: L7 imports the factory, L10 uses it. The factory's body goes here.
- The other importers of `provideChangedFigures`, which change:
  - `web/src/app/shell/changed-figures.spec.ts` L10-11. Its case 'the real providers of the app' (L47-56) pins `appConfig` resolving `KPI_CHANGED`.
  - `web/src/app/decisions/gallery/decisions-harness.ts` L10, used at L59. The file already imports `withHome` from `shell/app.routes`.
  - The new strip helper, replacing `strip.spec.ts` L21.
  - `main.ts` and `guide.spec.ts` import `appConfig` only and are unchanged.

**The DW-476 hoist:**
- `web/src/app/shell/in-place.component.html` L4-18: `<ocu-status>` sits in the `@else` of `answer().kind === 'loaded'`. `run(keep)` (`in-place.component.ts` L117-126) keeps the answer `loaded` during a reload with `keep`, so no progress line shows then, and old L1194 relies on that.
- `web/src/app/strip/todo-strip.component.html` L3-37: `@if (state() !== 'ready') { <ocu-status> … } @else { rows }`. `versionedLoad` (`shell/versioned-load.ts`) moves from `ready` to `failed` when a refetch fails.
- The patterns to follow:
  - `decisions/decision-view.component.html` L3-11
  - `settings/settings-panel.component.html` L3-9
  - `log/decision-log.component.html` L6-12 (4bb661b8)
- `ocu-status` is `display: contents` (`shell/status.component.css`), so an empty one draws no box. `todo-strip.component.css` L23-31 holds the `:last-child` dividers.
- `web/src/app/shell/status-regions.spec.ts` L254-293: the in-place case, with `expectSame`/`regionsOf` L31-38.
- `web/src/app/shell/status-regions-views.spec.ts`:
  - The header L26-31 and L305 say the strip region goes away with the answer (DW-476). This becomes false after the hoist.
  - The strip case L275-310 and the helpers `settle`/`deferred`/`expectKept`/`served`/`walk` L37-130.
- Where the two regions sit: no in-place or strip is inside another `<ocu-status>`, and no loaded in-place content holds one (the investigation subagent checked every user).

## Tasks & Acceptance

**Execution, phase 1 (the split; before editing anything, run the baseline under Verification):**
- [ ] `web/src/app/decisions/decision-detail.spec-setup.ts` (new): export the shared declarations listed in the Code Map, plus `useDecisionDetailHooks()`, which registers the old top-level `beforeEach` and `afterEach` (L59-86) unchanged. -- E11 A-3, Rule 2.
- [ ] `web/src/app/decisions/decision-detail-view.spec.ts` (new): 'the route', 'opened from a row', 'the open decision', 'the assumption notes', 'the order of the options', 'the selection', 'the settled decision', 'the failed decision', 'changes stopped', 'changed elsewhere', 'the detail on its own', then the L777-779 comment, 'served texts (QA)' and 'several effects and several notes (QA)'. 39 tests. It keeps `blockNames`, `optionIds` and `labelOf`.
- [ ] `web/src/app/decisions/decision-detail-addresses.spec.ts` (new): 'a decision that has left the list', 'a failed load', 'the guide event', 'another address of the same view', 'an address that changes while the view stays'. 19 tests.
- [ ] `web/src/app/decisions/decision-detail-rows.spec.ts` (new): 'the rows behind the main number (Story 11.3)'. 22 tests. It keeps `rowsFixtures` and `RowsName`.
- [ ] `web/src/app/decisions/decision-detail-approve.spec.ts` (new): the L1265-1267 comment and 'Approve' whole, including its own hooks. 42 tests.
- [ ] `git rm web/src/app/decisions/decision-detail.spec.ts`.
- [ ] `web/src/app/strip/strip.spec-setup.ts` (new): the shared declarations listed in the Code Map, plus `useStripHooks()` (the old L84-134). `provideChangedFigures` comes from `../shell/app.config`.
- [ ] `web/src/app/strip/strip-reading.spec.ts` (new): 'the strip area', 'the home view with the strip slot', 'a fresh strip', 'a live warning', 'the soft goods block', 'a failed job and a failed warning', 'the Next step marker', 'Confirm', 'the load'. 27 tests. It keeps `RELATIVE` and `DATE_TIME`.
- [ ] `web/src/app/strip/strip-job-rows.spec.ts` (new): 'opening the rows of a job', 'the guide'. 10 tests.
- [ ] `web/src/app/strip/strip-confirm.spec.ts` (new): the L699-701 comment, 'Confirm, the press' whole, and 'a job row with a press'. 53 tests.
- [ ] `git rm web/src/app/strip/strip.spec.ts`.
- [ ] `web/src/app/shell/app.config.ts`: define and export `provideChangedFigures()` with the same body and doc comment. `web/src/app/shell/changed-figures.ts`: drop the function and its now unused imports (`KPI_CHANGED`, `Provider`). Re-point the three importers: `shell/changed-figures.spec.ts`, `decisions/gallery/decisions-harness.ts` and `strip/strip.spec-setup.ts`. -- E11 A-3.
- [ ] Compare the name lists and run the phase 1 gate (Verification) before starting phase 2.

**Execution, phase 2 (DW-476):**
- [ ] `web/src/app/shell/in-place.component.html`: in `.region`, `<ocu-status>` comes first. It holds `@if failed` the failure notice, `@else if loading` the progress line. Then `@if loaded` the content outlet. Adjust the doc comment of `in-place.component.ts` only if a sentence becomes false. -- DW-476.
- [ ] `web/src/app/strip/todo-strip.component.html`: in `.rows`, `<ocu-status>` comes first. It holds the failure notice (class `state`) when failed, and the `.state` progress div while loading. Then `@if (state() === 'ready')` the existing rows block, unchanged inside. -- DW-476.
- [ ] Adjust the structure assertions the hoist breaks, and only these (measured). The expected value names the always-present region: either prepend `'ocu-status'` to the tag list, or exclude the container's `ocu-status` from the children being counted or waited on.
  - `decision-detail-rows.spec.ts`, old L962: `region.firstElementChild` is `.as-of`. Make it the first element after the region's `ocu-status`.
  - `strip-reading.spec.ts`, old L234 (tag list) and old L335 ("exactly three rows").
  - `strip-job-rows.spec.ts`, old L431 (region children `['p','div']`).
  - `strip-confirm.spec.ts`, old L1056-1057 and L1073 (tag lists).
  - `web/components/strip.spec.ts`: L102 (ready wait: `'ocu-todo-strip .rows > :not(ocu-status)'`), L169-172 (count, tag list, dividers) and L352 (count).
  - `web/components/press-deadline.spec.ts`: L74/L125 (ready wait).
  - `web/browser/decision-list.spec.ts`: L273-274 (`> *` count 3).
  - Record each change under Design Notes ("Hoist adjustments") with its reason. -- DW-476.
- [ ] `web/src/app/shell/status-regions.spec.ts`: a new `it` under 'an in-place region': "keeps its status node from before the first answer through the content and a reload that fails". It uses `reloadOnVersion` with a `Frame` stub whose `version` is a signal. Expand the region and take the regions while `load` is pending. Then:
  - the answer: same node (`expectSame`), the content shown, and the node is the first child of `.region`;
  - the version moves and the load rejects: the failure notice is in the same node and the content is gone;
  - "Try again": the content again, same node. -- DW-476 (AC 3).
- [ ] `web/src/app/shell/status-regions-views.spec.ts`: a new `it` under 'the todo strip keeps its status node': "from before the first answer through the answer and a refetch that fails". It holds the first `getStrip`, takes the regions, then:
  - the answer: `expectKept`, with the rows after the region;
  - the version moves and the refetch fails: the failure notice in the same node, `expectKept`;
  - "Try again": `expectKept`.
  
  It may reuse `walk`/`served`. In the existing case, add `expectKept(root, firstRegions)` after the answer (L304-308), and correct the comments at L26-31 and L305. -- DW-476 (AC 3).

**Acceptance Criteria:**
- AC 1: Given the two old specs at `$BASE`, when phase 1 ends, then `decision-detail.spec.ts` and `strip.spec.ts` are gone. Their 122 and 90 test names (describe path > title) are exactly the names of `decision-detail-*.spec.ts` and `strip-*.spec.ts`, all passing in the default `npx ng test`, with the full total unchanged (902). Shared fixtures exist once per folder, in `*.spec-setup.ts`.
- AC 2: Given the app's providers, when `KPI_CHANGED` is injected, then it resolves to `ChangedFigures.kpis` through `provideChangedFigures` defined in `web/src/app/shell/app.config.ts`, and `web/src/app/shell/changed-figures.ts` imports nothing from `../kpi/`.
- AC 3: Given an in-place region or the todo strip whose first load has not answered, when the load answers and a later load fails, then the `[role=status]` node of the first render is the same node throughout, the failure notice stands in it, and only its content changed.
- AC 4: Given the hoist, when `node --test tools/status-hosts.test.mjs`, the gallery and the browser specs that read the strip container run, then they pass, with no other assertion changed than those listed.

### Review Findings

Code review 2026-12-10 (full-opus; layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 17 raw findings: 0 decision-needed, 3 patch, 2 defer (3 rows), 11 rejected.

- [x] [Review][Patch] The new DW-476 cases do not tie the first-render progress line to the region (matrix rows "In-place, first answer" and "Strip, first render") [web/src/app/shell/status-regions.spec.ts:317, web/src/app/shell/status-regions-views.spec.ts:331] — low | fix-risk low (one assertion each) | in-story | clear
- [x] [Review][Patch] The strip region's "empty once ready" is checked by child elements only, so text left in the region passes [web/src/app/shell/status-regions-views.spec.ts:339] — low | fix-risk low (one assertion) | in-story | clear
- [x] [Review][Patch] The seven new spec headers dropped the old headers' jsdom limit and pointer to the Chromium specs [web/src/app/decisions/decision-detail-{view,addresses,rows,approve}.spec.ts, web/src/app/strip/strip-{reading,job-rows,confirm}.spec.ts, headers] — low | fix-risk low (comments only) | in-story | clear
- [x] [Review][Defer] The strip's orphan Confirm notice (`ocu-confirm-notice.alone`) is created with its own live region, so a Confirm result for a job that left the strip lands in a region that was not in the page before (DW-476's 16-3 occurrence; this story fixed the in-place region and the container only) [web/src/app/strip/todo-strip.component.html:16,29] — deferred: DW-547, med | fix-risk high (where a left job's notice is announced is a UX call; the strip's DOM shape is pinned by about ten assertions) | in-story | escalated owner=burndown
- [x] [Review][Defer] The web gates recognize test code only by `.spec.ts`, so the `*.spec-setup.ts` helpers get the app-source rules [web/tools/lint-screen.mjs:156, web/tools/shell-gates.test.mjs:187, web/tools/status-hosts.test.mjs:114] — deferred: DW-548, low | fix-risk low | out-of-footprint (`status-hosts.test.mjs` is a Never-edit file of this story) | wontfix-accepted reopen_if=a `*.spec-setup.ts` helper fails one of these gates for test-only content

**Rejected:**
- `low` (Acceptance, Blind) `components/strip.spec.ts` L472 and L679 changed outside the measured list, and the Spec Change Log is empty: accepted by this review. Both are the same `.rows > *` accounting for the always-present region (L472 equivalent, L679 stronger), the QA mutations turn both red, and Design Notes record them. The fix would edit the spec.
- `low` (Acceptance, Blind) the moved dialog comment in `strip.spec-setup.ts` was reworded: forced by `tools/shell-gates.test.mjs` 'gallery separation', recorded in Design Notes, no test effect.
- `low` (Acceptance) Verification's `grep -n "kpi" web/src/app/shell/changed-figures.ts` is not empty (it matches the `kpis` property and a comment): AC 2 holds, since no `from '../kpi` import remains (checked). The fix would edit the spec.
- `low` (Acceptance) the new cases repeat their file's per-case setup: the file arranges each case over the shared `stubFrame`/`configure`/`expectSame`/`expectKept`; a parameterized mount helper adds complexity for no named divergence.
- `false` (Edge) `components/strip.spec.ts` L102 waits forever on a strip with no rows: no caller serves one (all ten contract strip examples hold at least one job and one warning), and a test that did would fail loudly on the wait.
- `low` (Blind) all Tasks are unticked while the status is done: cosmetic; the fix would edit the spec.
- `low` (Blind) the shared stub signals the hooks do not reset (`guideOn`, `demo`; `guidePresent`, `demo`, `asOfText`) are now shared across files under `isolate: false`: no test writes them (grepped), and the intent moves the hooks unchanged. Real only when a test writes one without restoring it.
- `false` (Blind) no solo run of each new spec: run in this review, each of the seven passes alone (39, 19, 22, 42, 27, 10, 53).
- `low` (Blind) "one copy per folder" overstated, since other specs in the two folders keep their own `words`/`one`/`all`/`settle`/`deferred` and the two helpers repeat four small helpers: pre-existing copies moved, not added; the split's shared declarations are one copy per folder; unifying the web tree's test helpers is more than a direct correction.
- `false` (Verification) `components/strip.spec.ts` L173 compares the last row's border color with itself: the pinned property is the 0px width, and the color of a zero-width border draws nothing (pre-existing, re-indexed only).

## Spec Change Log

## Review Triage Log

### 2026-12-09 — Review pass
- verdicts: 16 findings — high 0, medium 1, low 12, false 3, maybe-false 0
- findings:
  - `[low]` `reject` Blind: `*.spec-setup.ts` not excluded from `tsconfig.app.json` — measured: `ng build` and `npm run lint` pass with them, and `tsconfig*.json` is a Never-edit file of the intent.
  - `[false]` `reject` Blind: first-render `Loading` line may not be announced (region created with the line) — the intent's matrix specifies exactly this (first child holding the progress line at first render); `tryAgain`/answer/failure steps are what DW-476 closes.
  - `[low]` `reject` Blind: AC 3 mutation run reverted both templates together — the recorded line names a different red test per template (the in-place case and the strip case), so each template's pin is shown to fail.
  - `[false]` `reject` Blind: hoist list incomplete and no Playwright run recorded — the two extra edits are recorded under Hoist adjustments, and the gallery run (202 passed) and `--screen` run are in the Auto Run Result.
  - `[low]` `reject` Blind: refetch failure in the real in-place callers (figure rows, next-expiring check) not covered — their regions are the same component and template; the new case pins the template, and the spec does not ask per caller.
  - `[low]` `patch` Blind: `status-regions.spec.ts` header does not mention the DW-476 case — one sentence added to the header.
  - `[low]` `reject` Blind: `decision-detail-view` header drops a pointer, `-addresses` name understates contents, two files stay large — headers are free text, names are set by the spec (Design Notes 2), and splitting 'Approve' or 'Confirm' would not be a pure move.
  - `[low]` `reject` Edge: L472 and L679 are not in the measured list — recorded in the spec under Hoist adjustments, with the reason; the gallery run measured them.
  - `[medium]` `patch` Edge and Verification-gap: the new in-place case does not assert the progress line after "Try again" (matrix row 3) — added `expect(before[0].querySelector('ocu-progress-line')).not.toBeNull()` while the third load is pending; `status-regions*.spec.ts` 17 pass.
  - `[false]` `reject` Edge: first line of the region created in the same pass as the region — same as the second finding above; the matrix fixes the behavior.
  - `[low]` `reject` Verification-gap: the strip case never observes the progress line after "Try again" (the third `getStrip` resolves at once) — the existing walk case in `status-regions-views.spec.ts` pins the progress line for the strip's reload; the matrix strip rows do not require it.
  - `[low]` `reject` Verification-gap: the "`changed-figures.ts` imports nothing from `../kpi/`" half of AC 2 has no test — checked by the grep in Verification; a source-text test is out of the story's kind.
  - `[low]` `reject` Verification-gap: the name-compare script is not committed — a one-time proof of a one-time move, as the spec states.
  - `[low]` `reject` Intent: the new pinning tests are jsdom tests, rendered dividers are covered by the Playwright specs — descriptive; AC 4 names those specs and they pass.
  - `[low]` `reject` Intent: no test of the screen-reader announcement — descriptive; the intent pins node identity and place, which are asserted.
  - `[low]` `reject` Intent: hoist-adjusted bodies inside moved files make them not byte-identical — the intent allows exactly the listed adjustments.

## Design Notes

**ADs:**
- AD-18: the screen is Angular with hash routes; the gallery checks every component in light and dark.
- AD-22: component tests are tier 1. The browser specs run on a stack through `ci/install-tier.sh`.
- AD-23: one owner per screen area. `shell`, `decisions` and `strip` were Epic 11's, and Epics 11, 12 and 16 are merged; the lead's prompt states that no running epic holds these files.
- Conventions row "Shared screen components" (the shell owns `ocu-status` and in-place).
- AD-15 (no new text).

No AC contradicts an AD.

**F-13:** no owner answer becomes an AC here (U-155 only moved the story). No task touches a contended path. `ci/install-tier.sh` is only run.

**Decided in-stage:**
1. **Where the factory goes.** The lead's prompt names `web/src/app/app.config.ts`. The epics AC says "lives in `app.config.ts`, not the shell". The app's one `app.config.ts` is `web/src/app/shell/app.config.ts` (bootstrapped by `main.ts`, and already the place that imports area providers such as `provideGuide` and `provideHumidityTile`). E11's retro asks to "move the provider factory into `app.config.ts`" because `changed-figures.ts`, a shell service, imported the KPI area. The factory therefore moves into the existing file, and no file moves. This is a Rule 5 apply-and-report correction of a cited path; the lead lists it under `amendments:`.
2. **File names and groups.**
   - Decisions: view (39), addresses (19), rows (22), approve (42).
   - Strip: reading (27), job-rows (10), confirm (53).
   - 'Approve' and 'Confirm, the press' stay whole. Splitting either would move their describe-scoped hooks and `let`s, which is not a pure move.
3. **Where the region goes.** The region is the first child, never wrapping. First keeps `:last-child` and the visual order: the notice stands where the content was. Wrapping would mute the rows' own regions.
4. **The proof.** The proof is the sorted list compare (duplicates kept), not a set, so that a dropped duplicate cannot hide. No duplicate names exist today.
5. **The new tests.** The new DW-476 tests sit in the status-region specs (DW-371's home), not in the split files. So the split files differ from the old ones only by the measured hoist adjustments.

**Hoist adjustments** (each: file, old line at `$BASE` where it has one, old -> new; reason for all: the always-present `ocu-status` is now the first child of the container/region):
- `decision-detail-rows.spec.ts` (old L962): `region.firstElementChild` is `.as-of` -> `:scope > ocu-status`'s next sibling is `.as-of`.
- `strip-reading.spec.ts` (old L234): container tag list `['ocu-job-row', 'ocu-job-row', 'ocu-warning-row']` -> the same with `'ocu-status'` first.
- `strip-reading.spec.ts` (old L335): `.rows` `children` length 3 -> `querySelectorAll(':scope > :not(ocu-status)')` length 3.
- `strip-job-rows.spec.ts` (old L431): region children `['p','div']` -> `['ocu-status','p','div']`.
- `strip-confirm.spec.ts` (old L1056-1057, L1073): the two `.rows` tag lists gain `'ocu-status'` first.
- `components/strip.spec.ts` L102: ready wait `.rows > *` -> `.rows > :not(ocu-status)` (an empty `display: contents` region is hidden for Playwright, so the wait never resolves).
- `components/strip.spec.ts` L169-172: count 3 -> 4, tag list gains `'ocu-status'` first, dividers read from `dividers.slice(1)` with the last row at `dividers[3]`.
- `components/strip.spec.ts` L352: `.rows > *` count 4 -> `.rows > :not(ocu-status)` count 4.
- `components/press-deadline.spec.ts` L125: ready selector `.rows > *` -> `.rows > :not(ocu-status)` (L74 only reads the selector it is given).
- `browser/decision-list.spec.ts` L274: `container.locator('> *')` count 3 -> `'> :not(ocu-status)'` count 3.
- Not in the measured list, found when the gallery ran (each is the same kind of structure read of `.rows > *`): `components/strip.spec.ts` L472 (rows replace the progress line: count 3 -> `:not(ocu-status)` count 3) and L679 (tag list of the alone confirm notice gains `'ocu-status'` first). L468 (count 1, the region holding the progress line) is unchanged.
- Beyond the assertions: the `.spec-setup.ts` dialog stand-in comment says "checked in Chromium" where it said "the gallery's check", because `tools/shell-gates.test.mjs` ('gallery separation') fails on any non-spec source that names the gallery.

**Integration ACs (Rule 1/2):** no new service or module. The factory moves, and its consumers are `appConfig` (`main.ts`), the decisions gallery harness and the strip specs.
- Integration AC: `KpiGridComponent` (the consumer) reads `KPI_CHANGED` through `appConfig.providers` and marks a moved tile (`changed-figures.spec.ts`, unchanged).
- Consumes: `ChangedFigures`, `KPI_CHANGED`, `versionedLoad`, `StatusComponent`.
- Consumed-by: later stories that add decision or strip tests (Epics 22 and 23).

**Rule 2:** the helper files are the one copy of each folder's fixtures. The new tests extend `status-regions*.spec.ts` helpers (`expectSame`, `expectKept`, `walk`).

**Ledger:** DW-476 is addressed by phase 2, AC 3 and AC 4.

**Footprint (report):** all of these are outside `web/src/**/log/**`, not contended, and not shared code (the lead's prompt states that no epic holds them):
- `web/src/app/{decisions,strip,shell}/**` as listed
- `web/src/app/decisions/gallery/decisions-harness.ts`
- `web/components/strip.spec.ts`, `web/components/press-deadline.spec.ts`
- `web/browser/decision-list.spec.ts`

## Verification

**Setup:**
- `$S` is the implementing session's scratchpad, and `$BASE` is the `baseline_revision`. `TMPDIR=$S` is exported.
- Each command is its own foreground call with `timeout: 600000`, and long output goes to `$S/<name>.log; echo rc=$?`. When the harness moves a call to the background, wait for its notification and start nothing stateful meanwhile.
- No `rm` of computed paths. Restore files with `cp` or `git checkout --`.

**Baseline (first, before any edit):**

```
cd web && npx ng test --watch=false --reporters json --output-file $S/before.json > $S/before.log 2>&1; echo rc=$?
```

Expect rc=0 and 902 tests. In a later session, rebuild it from `$BASE` instead: `git archive "$BASE" web contract expected _bmad-output/planning-artifacts | tar -x -C $S/base`, symlink `$S/base/web/node_modules` to `web/node_modules`, then run the same command in `$S/base/web`.

**Name compare** (run as `python3 -I - $S/before.json $S/after.json <<'EOF' … EOF`). It reads both JSON reports and builds, per group, the sorted list of `' > '.join(ancestorTitles + [title])` with status `passed`:
- decisions: before `src/app/decisions/decision-detail.spec.ts`, after `src/app/decisions/decision-detail-*.spec.ts`;
- strip: before `src/app/strip/strip.spec.ts`, after `src/app/strip/strip-*.spec.ts`.

It prints both counts per group and every name missing or extra, and exits 1 on any difference. Expect 122 = 122, 90 = 90, and `numTotalTests` 902 after phase 1. After phase 2, the two groups are the same and the total is 904.

**Commands:**
- (loop) `cd web && npx ng test --watch=false --include='src/app/decisions/**/*.spec.ts' > $S/u-dec.log 2>&1; echo rc=$?` -- rc=0.
- (loop) `cd web && npx ng test --watch=false --include='src/app/strip/**/*.spec.ts' > $S/u-strip.log 2>&1; echo rc=$?` -- rc=0.
- (loop) `cd web && npx ng test --watch=false --include='src/app/shell/**/*.spec.ts' > $S/u-shell.log 2>&1; echo rc=$?` -- rc=0, including `changed-figures.spec.ts` and `status-regions*.spec.ts`.
- (loop) `cd web && node --test tools/status-hosts.test.mjs` -- 3 pass.
- (loop) `cd web && npm run lint && npx ng build > $S/build.log 2>&1; echo rc=$?` -- clean, rc=0 (the `.spec-setup.ts` files are in the app's TS program).
- (loop) `cd web && npx ng build --configuration gallery > $S/gb.log 2>&1 && npx playwright test --config playwright.gallery.config.ts components/strip.spec.ts components/press-deadline.spec.ts components/decision-detail.spec.ts > $S/g.log 2>&1; echo rc=$?` -- rc=0.
- (once) After each phase: the full `cd web && npx ng test --watch=false --reporters json --output-file $S/after.json > $S/after.log 2>&1; echo rc=$?`, then the name compare. Phase 1 total 902, phase 2 total 904.
- (once) `cd web && node --test tools/ > $S/tools.log 2>&1; echo rc=$?` -- rc=0.
- (once) `bash ci/tests/web.test.sh > $S/web-test.log 2>&1; echo rc=$?` -- rc=0 (the full `npm test` and `npm run gallery`).
- (once) The release tree with the working tree:
  1. `GIT_INDEX_FILE=$S/idx git read-tree HEAD && GIT_INDEX_FILE=$S/idx git add -A web && T=$(GIT_INDEX_FILE=$S/idx git write-tree)`
  2. `TMPDIR=$S bash ci/release-tree.sh $S/t176 --ref "$T" > $S/tree.log 2>&1; echo rc=$?`
  3. Each its own call: `TMPDIR=$S bash ci/install-tier.sh --tree $S/t176 --screen > $S/screen.log 2>&1; echo rc=$?` (runs `browser/decision-list.spec.ts` on the gallery build), then `... --decisions > $S/dec.log 2>&1` (runs `browser/decisions-api.spec.ts`, which reads the in-place rows region).
  
  Expect 0 FAIL in each.
- (once) `bash ci/static-checks.sh > $S/sc.log 2>&1; echo rc=$?` -- rc=0.
- (once) Diff checks:
  - `git diff --name-only "$BASE"` lists only this story's files: the two `git rm`s, the nine new files, and the paths in Tasks.
  - `grep -n "kpi" web/src/app/shell/changed-figures.ts` -- empty.
  - Block compare: each top-level describe block of the old files (from `git show "$BASE":<old path>`) appears byte-identical in its new file. The only exceptions are the listed hoist adjustment lines.
  - `docker compose ls -a | grep ocd-epic-17` -- empty.

**Shared surfaces:**
- The web component spec total: 902 → 904, with the per-file list changing (two files out, seven in).
- `web/tools/status-hosts.test.mjs` (unchanged, green).
- The structure assertions of the strip container and the in-place region in `components/strip.spec.ts`, `components/press-deadline.spec.ts` and `browser/decision-list.spec.ts` (`--screen`).
- `browser/decisions-api.spec.ts` (`--decisions`).
- `ci/tests/web.test.sh` (`npm test`, gallery, the test-only-area copy).
- `changed-figures.spec.ts`'s real-providers case.
- The decisions gallery harness.

No `expected/`, contract, menu, catalog or install-tier mode list changes. Every test added or changed passes on a fresh environment, in either order: each new spec registers its own hooks, the stubs are reset in them, and the new tests hold their own deferred loads.

**Mutations (Rule 19; back up to `$S`, restore with `cp`, then `git status --short` and `git diff --stat` unchanged):**
- AC 1: delete one `it` from a new strip spec → the name compare exits 1 naming it (missing). Duplicate one `it` → it exits 1 (extra).
  - mutation: deleted 'the guide > marks the job-rows-open step done ...' from `strip-job-rows.spec.ts` -> strip 90 vs 89, MISSING that name, exit 1; duplicated it -> strip 90 vs 91, EXTRA that name, exit 1. Restored by `cp`; status unchanged.
- AC 2: drop `provideChangedFigures()` from `appConfig.providers` → `changed-figures.spec.ts` 'the real providers of the app' is red.
  - mutation: `provideChangedFigures()` dropped from `appConfig.providers` -> `changed-figures.spec.ts` 'resolve KPI_CHANGED to the set of the record of changed figures ...' red (1 failed, 2 passed). Restored.
- AC 3: put `<ocu-status>` back inside the not-loaded branch of `in-place.component.html` → the new in-place case is red. Put it back inside `@if (state() !== 'ready')` of `todo-strip.component.html` → the new strip case is red.
  - mutation: both templates put back to `HEAD` at once -> the new in-place case, the new strip case and the old strip case 'through loading, a failed load and a reload while it stands' red (3 failed, 14 passed in `status-regions*.spec.ts`). Restored.
- AC 4: move the strip's region to the end of `.rows` → `components/strip.spec.ts` is red (the adjusted tag list at L169-172, and the last row's divider).
  - mutation: the strip's `<ocu-status>` moved to the end of `.rows` -> `components/strip.spec.ts` 'the strip stands below the list ...' red in light and dark (2 failed). Restored.

**QA stage (independent proof; no test file added, product and test code untouched):**
- (QA) Pure move, by body: a TypeScript-AST compare of `7ead8116` against the seven new specs: every top-level `describe` block is identical after whitespace normalization except 5 blocks that hold exactly the 6 hoist adjustments listed above (1 in `decision-detail-rows.spec.ts`, 5 in the strip specs); the old top-level `beforeEach`/`afterEach` bodies equal the bodies in `useDecisionDetailHooks()` and `useStripHooks()`; every other module-level declaration is found in the helper files or the specs.
- (QA) Pure move, by runtime name: `ng test` JSON from a `git archive` of `7ead8116` (902 passed) against HEAD (904 passed): decisions 122 = 122, strip 90 = 90, identical sorted lists; the only other difference is the two new `status-regions*.spec.ts` cases.
- (QA) mutation: `in-place.component.html` put back to the `7ead8116` form (region inside the state branch) -> `status-regions.spec.ts` 'an in-place region > keeps its status node from before the first answer through the content and a reload that fails' red (1 failed, 267 passed in `shell/`). Restored by `cp`; byte-identical.
- (QA) mutation: `todo-strip.component.html` put back to the `7ead8116` form -> `status-regions-views.spec.ts` 'from before the first answer through the answer and a refetch that fails' and 'through loading, a failed load and a reload while it stands' red, plus 3 strip structure specs (5 failed, 355 passed in `shell/` and `strip/`). Restored by `cp`; byte-identical.
- (QA) mutation: the `@for` over `answer.warnings` removed from `todo-strip.component.html` -> `components/strip.spec.ts` L472 (`'while the strip is held ...'`, count 3) red in light and dark (Expected 3, Received 2). Restored; gallery rebuilt; `components/strip.spec.ts` 88 passed.
- (QA) mutation: the strip's `<ocu-status>` moved to the end of `.rows` -> `components/strip.spec.ts` L679 (`'a job that left the strip ...'`, tag list) red in light and dark. Restored; byte-identical.

**Code review (assertions added to the AC 3 pinning cases):**
- (CR) mutation: the in-place progress line moved out of `<ocu-status>` (after it, under `@if loading`) -> `status-regions.spec.ts` 'an in-place region > keeps its status node from before the first answer through the content and a reload that fails' red at the new first-render line L317 (1 failed, 7 passed). Restored by `cp`; template identical to HEAD.
- (CR) mutation: the strip's `.state` progress div moved out of `<ocu-status>` (after it, under `@if loading`) -> `status-regions-views.spec.ts` 'from before the first answer through the answer and a refetch that fails' red at the new first-render line L331 (1 failed, 8 passed; the older strip case stayed green). Restored; identical.
- (CR) mutation: an `@else` branch printing the loading catalog text inside the strip's `<ocu-status>` once ready -> the same case red at the new text check L339 (the loading text against ''), with the `.children` check before it green. Restored; identical; `git status --short` and `git diff --stat` unchanged.
- (CR) Each of the seven new specs alone (`--include` one file): 39, 19, 22, 42, 27, 10 and 53 passed.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Phase 1: `decision-detail.spec.ts` (122 tests) and `strip.spec.ts` (90) are split into seven concern-named specs (`decision-detail-{view,addresses,rows,approve}`, `strip-{reading,job-rows,confirm}`) with one `*.spec-setup.ts` per folder; `provideChangedFigures` moved to `shell/app.config.ts` and `changed-figures.ts` no longer imports the KPI area. Phase 2 (DW-476): `<ocu-status>` is the first child of the in-place `.region` and of the strip's `.rows`; two new tests pin the same node from the first render through the answer and a failed refetch.

**Files changed.**
- New: the seven specs and two setup files above. Removed (`git rm`): the two old specs.
- `web/src/app/shell/{app.config.ts,changed-figures.ts,changed-figures.spec.ts,in-place.component.html,status-regions.spec.ts,status-regions-views.spec.ts}`, `web/src/app/strip/todo-strip.component.html`, `web/src/app/decisions/gallery/decisions-harness.ts`.
- `web/components/{strip,press-deadline}.spec.ts`, `web/browser/decision-list.spec.ts`: structure reads of the region adjusted (Hoist adjustments).

**Review.** 16 findings: 2 patched (the DW-476 header sentence; the progress-line assertion after "Try again"), 0 deferred, 14 rejected with the reasons in the triage log. `followup_review_recommended: false` (patched: 1 medium).

**Verification.**
- Baseline 902; after phase 2 904 passed, 0 failed (`ng test`). Name compare: decisions 122 = 122, strip 90 = 90, identical sorted lists.
- `npm run lint`, `ng build`, `node --test tools/` rc=0; `ci/static-checks.sh` rc=0; `ci/tests/web.test.sh` rc=0 (30 PASS).
- Gallery: `components/strip`, `press-deadline`, `decision-detail` 202 passed. `install-tier.sh --screen` 0 FAIL and `--decisions` all checks passed (the first `--decisions` attempt failed at Docker network creation, address pool exhausted, and passed on a later run). `docker compose ls -a | grep ocd-epic-17` empty.
- Mutations: the four Rule 19 lines in Verification.

**Footprint extensions (outside `web/src/**/log/**`, not contended, not shared code):** `web/src/app/{decisions,strip,shell}/**`, `web/components/{strip,press-deadline}.spec.ts`, `web/browser/decision-list.spec.ts`. **Amendment (Rule 5, apply and report):** the factory moved into `web/src/app/shell/app.config.ts`, the app's one `app.config.ts`, not a new `web/src/app/app.config.ts`.

**Residual risks.** Two assertions beyond the measured list were adjusted (`components/strip.spec.ts` L472, L679). The rendered dividers rest on the existing Playwright gallery specs. `.spec-setup.ts` files are in the app's TS program (build and lint pass).
