---
title: 'Story 4.3: Open a task check from the four ways into the tasks, and find Other views'
type: 'feature'
created: '2026-12-04'
status: 'done'
baseline_revision: 'a93d89461155652ccc4b2c1b3358906dc9021bb1'
baseline_commit: 'a93d89461155652ccc4b2c1b3358906dc9021bb1'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** The KPI and task-check calls answer (Stories 4.1 and 4.2), but the home view has no ways into the tasks, no task-check view and no "Other views". Task areas (Epics 5 to 8) and the view areas (Epics 8, 16, 17, 20) have nothing to plug into, so each would write its own.

**Approach:** Add two home areas and the parts that task areas reuse:
- `web/src/app/task-check/` fills the `taskWays` slot (guide only). Its ways come from the guide files that declare a `task`. It also exports the task-check view, its table, the guide-only route helper and the KPI check reader.
- `web/src/app/other-views/` fills the `otherViews` slot from a new `entry` field that areas declare in `area.ts`. The areas generator collects the entries.
- The mark words come from the `checks` catalog.
- Proof:
  - Vitest;
  - a gallery Chromium spec on a test-only task harness with stubbed answers in every mark state;
  - a Playwright spec on a throwaway stack that drives the same harness against the real API.

## Boundaries & Constraints

**Always:**
- The screen compares nothing and works no mark. Each row shows the API's `checked`, `expected` and `now`, and its words come from the API's `mark` through the catalog. A figure is shown as its `.text`. An `Instant` is shown through the shell's `formatInstant(value, 'date-time')` (`clock-time.ts`, the one formatter). The screen formats, parses and adds no number (AD-4, AD-15).
- Every string comes from the API or the generated catalog strings (`ocuText`). New fixed strings go in catalogs (Tasks list them). Non-ASCII is written as escapes (`…`).
- The guide state is read only from `Frame.guideOn()`, and nothing here writes it, apart from the test harness. With the guide hidden, these parts leave no element and no space: the four ways with their label, and any task-check address. Such an address falls to the shell's `**` route: home with banner 3.
- A way, a task check and an entry each show only while the status lists their area's feature. When nothing is present, nothing renders, not even a heading.
- The task-check view loads when `Frame.version()` moves, and only then. A refetch keeps the rows in place. Only the first load shows the progress line, and a failed load shows `ocu-failure-notice`, whose "Try again" reloads this check only.
- Views compose the shell's components (`ocu-view`, `ocu-status-pill`, `ocu-progress-line`, `ocu-failure-notice`, `ocu-icon`). A variant is added only by extending the shell, never by copying a component (Rule 2).
- Colors come only from `--color-*` tokens, with their dark twins. Sizes are in rem or tokens. Links are native `<a>` with the focus ring, at least 44 px. The layout is designed for 1024 px. `npm run lint` passes.
- Browser tests on a stack run on a throwaway `ci/stack.sh` stack, never on slot C. They make the state they assert on and put it back, also after a failure.

**Never:**
- No edit to `contract/**` or any other contended path (`web/src/**/guide/part1*` included), and no API change.
- No guide strip, switch, step state or event (Story 4.4). No real task area, contest name, contest line or view entry: those belong to Epics 5 to 8, 16, 17 and 20.
- No edit to `ci/seams.txt`, and no import of `web/src/generated/` from `web/browser/`. No test-only code reaches `web/dist/`.
- No disabled control, placeholder or empty cell for an absent task or entry.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Ways present | Guide on. The guide files with `task` whose features are listed. | The label "The four tasks" (`h2`, `type-label`, muted), `{spacing.section-gap}` below the content above it. Then a `nav` (labelled by the h2) with one native `<a [routerLink]="opens">` per step, ordered by `number`, in two equal columns 12 apart. Each way: surface fill, a `control-border` line-strong border, `rounded.md`, min-height `entry-height` (56), padding 20 left and 16 right, its `label` in body-strong, and a `chevron-right` (icon-lg) in action-ink. Hover: action-soft. | none |
| No way present | No such step, or none of their features listed | The slot renders nothing: no label, no box | none |
| Guide hidden | `guideOn() === false` | The slot is dropped (`guideOnly`). A task-check address opens home with banner 3, "That page is not available now. This is the decision list." | none |
| Check loads | A way pressed | `ocu-view` with the back link "Decision list" and the title (display-lg; focus moves to it). Then the `asks` line. Then `ocu-progress-line` "Loading the check…" in the table's place until the answer. | none |
| Compared | `compared: true`, rows with `mark` | A container (surface, line border, `rounded.lg`) with a canvas head row: the `heading` key, "README" and "Now" (label, muted). The grid is `1fr · 264 · 264`, padding 20 by 16. Each check takes two lines. Line one: `checked`, then `expected` and `now` in body-strong. Line two, across the row: the pill, then the mark's sentence in body, 8 apart. | none |
| Marks | `mark` is `matches`, `changed` or `differs` | `matches`: a success pill with a check, "Matches the README", and its sentence. `changed`: a neutral pill with no icon, "Changed since the last reset", and its sentence. `differs`: a warning pill with the triangle, "Differs from the README", and its sentence. The words are verbatim from the AC, through `checks.mark.*`. | none |
| Other data | `compared: false`, with `notCompared` | One muted body line, the API's `notCompared`, above the table. No pill and no sentence in any row. The README cells are empty, and `now` is shown. | none |
| Instant value | `now` or `expected` is an ISO UTC string | `formatInstant(value, 'date-time')` | none |
| Fails | The loader rejects (a KPI check with no row for the task included) | `ocu-failure-notice` in the table's place. "Try again" calls the loader once and nothing else. | the notice only |
| Version moves | `Frame.version()` changes | One more load. The rows update in place. A stale answer is dropped. | a failed refetch shows the notice |
| Entries | Areas with `entry`, feature listed, guide on or hidden | The label "Other views" (`h2`, label, muted) `{spacing.section-gap}` (36) below the content above it. Under it, `{spacing.12}` lower, entries in two equal columns, ordered by `VIEW_ENTRY_ORDER`, in the `task-way` look. An absent entry leaves no cell. | none |
| New-tab entry | `entry.opens = {newTab: href}` | `<a href target="_blank" rel="noopener noreferrer">`. The name, then the muted body "Opens in a new tab.". `external-link` stands in the chevron's place. An optional `under` component renders one muted line under the link in the same cell. | none |
| No entry | None present | The slot renders nothing | none |

</intent-contract>

## Code Map

**Shell seams (read; extend only where Tasks say):**
- `web/src/app/shell/area.ts`:
  - `HOME_SLOT_ORDER.taskWays = 50` and `otherViews = 60`. The `AreaInfo {feature, slot?}`.
  - `GuideStep {id, [field]: unknown}`, whose further fields are the guide's (Epic 4).
  - `slotsOf`, `guideOf` and `sortSlots`. Seam lines are pinned by `ci/signature.py` `area-folders`, which pins the first match only, so added lines are fine.
- `web/tools/gen-areas.mjs` -- Writes `areaRoutes`, `homeSlots` and `guideSteps` into the gitignored `web/src/generated/areas.ts`.
  - Every folder under `src/app/` except `shell` is an area only if it has `area.ts`. A folder that holds `guide.ts` or `routes.ts` without `area.ts` fails the build, so `web/src/app/guide/` gets no file of those names.
  - It is pinned by `web/tools/generators.test.mjs:191-205` and by `ci/tests/web.test.sh:116-170` (the test area `zz-test-area`, alias read from `areas.ts`).
- `web/src/app/shell/app.routes.ts` -- `withHome(areas)`. An area route gets `data.feature` and the `featureListed` canMatch, appended after the route's own `canMatch`. The `**` route calls `Frame.notAvailable()` and opens home, which is banner 3.
- `web/src/app/shell/home.component.ts` -- Renders a slot only while its feature is listed and, for `guideOnly`, while `frame.guideOn()` holds. A dropped slot leaves no element. Tests inject `HOME_SLOTS`.
- `web/src/app/shell/frame.ts:58-68` -- `version`, `features` and `guideOn = signal(true)` ("true until the guide's story switches it"). That is the seam Story 4.4 drives. The status lists `status` at step 0, always (`Api/Status.cls` Prefix `status`, Step 0).
- `web/src/app/shell/view.component.ts/.html` -- `ocu-view`: the back link `shell.view.home` ("Decision list") to `/`, an h1 `type-display-lg` projected with `[ocu-title]` that takes focus after first render, and the blocks `view-gap` apart.
- `web/src/app/shell/status-pill.component.ts` -- `tone` ('neutral' | 'success' | 'warning' …) and `check`. Warning always shows the triangle.
- `progress-line.component.ts` (`text`), `failure-notice.component.ts` (`read`), `icon.component.ts` (`chevron-right`, `external-link`), `clock-time.ts` (`formatInstant`), `text.pipe.ts` (`ocuText`).
- `web/src/app/kpi/kpi-grid.component.ts:36-63` -- The version-driven load with a request counter and the `reload` for the notice. The task check needs the same logic, so the logic is extracted (see Tasks).
- `web/src/app/shell/shell-api.ts` + generated `api.ts`:
  - `listKpiTaskChecks()` gives `{data: TaskCheck[]}`, `getNextExpiringTaskCheck()` gives `{data: TaskCheck}`, and `getHumidityTaskCheck()` gives `{data: {check: TaskCheck, live, rule}}`.
  - The types: `TaskCheck {task, compared, notCompared?, rows}`, `TaskCheckRow {checked, expected?, now, mark?}` and `TaskValue = Figure | Instant(string)`.

**Server (read only, except the catalogs):**
- `src/OcuDocket/Text/Checks.cls` -- Catalog `checks`, Step 1. It holds `checks.task.other-data`, which the API renders into `notCompared`.
- `src/OcuDocket/Text/Shell.cls:19,24,29` -- `shell.banner.not-available`, `shell.view.home` and `shell.in-place.loading`.
- `src/OcuDocket/Api/Kpi.cls` `TaskChecks` -- One check per task, ascending, marked by `Api.Marks`.
- `src/OcuDocket/Test/Product/KpiFixture.cls` -- `Load()` and `Unload()`. Task 901 (`ShareTask`) has rows that match. Task 902 (`LotsTask`) has one row that differs.
- `src/OcuDocket/Store/State.cls:54-60` -- `RecordActionApplied()` sets `^OcuDocket.State("actionApplied")`, which turns `differs` into `changed`. `Moved()` moves the version. Tests may call both; put the flag back by recording `$Data` and killing it if it was absent (the `KpiAreaTest` precedent).

**Test machinery to reuse:**
- `web/src/app/kpi/gallery/kpi-harness.ts` and `web/src/app/shell/gallery/main.ts` -- The harness pattern. The `ocudocket.harness` tab key remembers `frame` or `kpi`.
- `web/components/stub.ts` -- `stubInstance`, `watchProblems`, `box`, `cells`, `style`, `contrastOf` and `designTokens`. `web/tools/serve-dist.mjs` serves a built folder under `/ocudocket/`; the gallery's `baseHref` is `/ocudocket/`.
- `web/browser/kpi-tiles.spec.ts:40-110` -- `session`, `readSteps`, `quote`, `acknowledged`, `writeSteps`, `fixturePresent`, the fixture load and `signIn`, which this story moves to a shared module.
- `ci/install-tier/screen.sh:212-230` -- Runs `browser/kpi-tiles.spec.ts` on its stack and passes on rc 0 with no "skipped". `default.sh` runs every browser spec with no stack named, so they skip there.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Text/Checks.cls` -- Add the following keys, with the AC's and UX's words verbatim, and update the class doc:
  - `checks.ways.heading` "The four tasks";
  - `checks.view.loading` "Loading the check…";
  - `checks.table.readme` "README";
  - `checks.table.now` "Now";
  - `checks.mark.matches` "Matches the README" and `checks.mark.matches-line` "This figure is the README's.";
  - `checks.mark.changed` "Changed since the last reset" and `checks.mark.changed-line` "A decision, a job or a change in Settings has changed the data since the list was last fresh. The README's answer is for a fresh list.";
  - `checks.mark.differs` "Differs from the README" and `checks.mark.differs-line` "Nothing has changed the data, and this figure is not the README's.".
  - -- AD-15; UX-DR93, UX-DR94.
- `src/OcuDocket/Text/Views.cls` (new) -- Catalog `views`, Step `0`: `views.list.heading` "Other views" and `views.entry.new-tab` "Opens in a new tab.". -- The other-views area's own catalog (AD-2: one catalog per area).
- `web/src/app/shell/area.ts`:
  - `VIEW_ENTRY_ORDER = {decisionLog: 10, settings: 20, dashboards: 30, feedHealth: 40} as const`.
  - `ViewEntry {order: number; label: StringKey; opens: {route: string} | {newTab: string}; under?: Type<unknown>}`.
  - Optional `AreaInfo.entry?: ViewEntry`, `AreaViewEntry = ViewEntry & {folder, feature}`, `entriesOf(folder, areaInfo)` and `sortEntries` (by order, then folder).
  - -- UX-DR83: an entry comes from its area folder, at its build step.
- `web/tools/gen-areas.mjs` -- Emit `export const viewEntries: AreaViewEntry[] = sortEntries([...entriesOf('<folder>', areaN), ...]);` for every area, and import the two names. Pinned lines stay as they are. -- One more collected list, no shared list edited.
- `web/tools/generators.test.mjs` -- Assert the `viewEntries` line for the fixture areas.
- `ci/tests/web.test.sh`:
  - The test area's `area.ts` gains an `entry`, and the "in areas.ts" row also requires `...entriesOf('zz-test-area', area$zn),`.
  - The "Harness stays out" grep adds `ocu-task-harness` and the test task component's selector.
- `web/src/app/shell/versioned-load.ts` (new) -- A small helper used from a component's injection context: `versionedLoad<T>(load: () => Promise<T>)`.
  - It gives `state` ('loading' | 'failed' | 'ready'), `value` and `reload`.
  - An `effect` on `Frame.version()` runs the load in `untracked`, and a request counter drops an overtaken answer or failure.
  - `kpi-grid.component.ts` uses it with no behavior change, and `kpi.spec.ts` stays green. -- Rule 2: one implementation of the refetch-in-place loader.
- `web/src/app/guide/steps.ts` (new; no `area.ts`, `guide.ts` or `routes.ts` in that folder):
  - `GuideFile extends GuideStep {number: number; label: StringKey; opens: string; task?: number}`.
  - `GUIDE_STEPS` InjectionToken defaulting to the generated `guideSteps`.
  - `taskSteps(steps, features)`: the well-formed steps with a numeric `task` whose feature is listed, sorted by `number`.
  - -- The guide-file shape that Story 4.4 extends (Design Notes).
- `web/src/app/task-check/area.ts` (new) -- `{feature: 'status', slot: {order: HOME_SLOT_ORDER.taskWays, guideOnly: true, component: () => import('./task-ways.component')…}}`.
- `web/src/app/task-check/task-ways.component.ts/.html/.css` (new; `ocu-task-ways`, OnPush) -- The ways from `taskSteps(inject(GUIDE_STEPS), frame.features())`, as in the matrix. Nothing renders when the list is empty, and the host has no box of its own.
- `web/src/app/task-check/task-check-route.ts` (new):
  - `guideShown: CanMatchFn` gives `inject(Frame).guideOn()`.
  - `taskCheckRoute(route: Route): Route` appends `guideShown` to the route's `canMatch`.
  - -- UX-DR115. Task areas wrap their routes with it.
- `web/src/app/task-check/kpi-task-check.ts` (new) -- `kpiTaskCheck(api: ShellApi, task: number): Promise<TaskCheck>` takes the entry of `listKpiTaskChecks().data` whose `task` equals the given task, and rejects when there is none. -- The reader for tasks 1 and 4, and the Integration AC's path.
- `web/src/app/task-check/task-check-table.component.ts/.html/.css` (new; `ocu-task-check-table`) -- Inputs: `check: TaskCheck` (required) and `heading: StringKey` (required). It renders the other-data line, the container, the head row and the rows with their marks, as the matrix and the DESIGN `task-check` tokens give.
- `web/src/app/task-check/task-check.component.ts/.html/.css` (new; `ocu-task-check`) -- Inputs: `title`, `asks` and `heading` (StringKeys) and `load: () => Promise<TaskCheck>`.
  - It renders `ocu-view` with the title, then the `asks` body line, then the projected `[ocu-task-above]` content.
  - Then it shows the progress line, the failure notice or `ocu-task-check-table`, through `versionedLoad`. The projected default content goes last.
- `web/src/app/other-views/area.ts`, `entries.ts`, `view-entries.component.ts/.html/.css` (new; `ocu-view-entries`):
  - `area = {feature: 'status', slot: {order: HOME_SLOT_ORDER.otherViews, component…}}`.
  - `VIEW_ENTRIES` InjectionToken defaulting to the generated `viewEntries`.
  - The component renders the listed entries as in the matrix, with the same way look (Rule 2: one shared CSS rule set, copied only if no shared file can hold it, with the reason in the spec).
- `web/src/app/task-check/task-check.spec.ts` and `web/src/app/other-views/view-entries.spec.ts` (new; Vitest, TestBed, stubbed `ShellApi`, `Frame` with writable `version`, `features` and `guideOn`) -- Cover:
  - every matrix row;
  - the `taskSteps` filter and order (a malformed step and a step with no `task` are left out);
  - the `guideShown` guard;
  - `kpiTaskCheck`, found and missing;
  - the area exports (feature `status`, orders, `guideOnly` only on the ways);
  - the texts compared with `strings[...]` (AD-22);
  - one retry call;
  - the stale answer dropped;
  - row element identity kept across a version move.
  - Add `entriesOf` and `sortEntries` cases to `shell.spec.ts`.
- `web/src/app/task-check/gallery/task-harness.ts` + `zz-task.component.ts` (test-only) -- Boot the real `RootComponent` in the following setup:
  - `HOME_SLOTS`: a plain test block at the `kpis` order, plus the slots of both new areas;
  - `GUIDE_STEPS`: four test steps (numbers 5 to 8, existing catalog keys as labels):
    - task 901 (`kpis`) and task 902 (`kpis`), both through `kpiTaskCheck`;
    - one task through `getNextExpiringTaskCheck` (`lots/next-expiring`);
    - one through `getHumidityTaskCheck().data.check` (`humidity`);
  - routes made with `taskCheckRoute`: one test component reads its keys and loader name from route `data`;
  - `VIEW_ENTRIES`: a route entry (`status`), a new-tab entry with an `under` test part (`status`) and an entry whose feature is never listed.
  - Expose `window.ocuGuide(on)` (sets `guideOn`) and `window.ocuPlaced`.
  - `web/src/app/shell/gallery/main.ts` adds `?task`.
- `web/components/task-check.spec.ts` (new; gallery, Chromium, 1024 by 768, light and dark; `page.route` answers with fixture rows in every mark state, an `Instant` value and a `compared: false` answer) -- Check:
  - the ways' look (computed colors and sizes from DESIGN), two equal columns and order;
  - one press opens the check, with focus on the title, the back link, and the grid columns `1fr · 264 · 264` from boxes;
  - each mark's words, pill tone and icon and sentence;
  - the other-data line with no pill;
  - "Loading the check…" on a delayed answer, the failure notice, and "Try again" sending one call;
  - Tab alone reaches every way, and Enter opens it;
  - `ocuGuide(false)`: no label or way, no space (the next block moves up), a check address gives home with the banner text, and the page text holds none of "README", "Task", "contest" or the test labels;
  - Other views 36 px below the content above it with the guide on and hidden, two columns, order, the absent entry leaving no cell, and the new-tab icon, words, `target` and `rel` plus the under line;
  - AA contrast of every text, every link at least 44 by 44, and no console error.
- `web/browser/stack.ts` (new) -- Move the stack helpers out of `kpi-tiles.spec.ts`: `session`, `quote`, `acknowledged`, `readSteps`, `writeSteps`, `fixturePresent`, a fixture load and `signIn`. Use them from both specs, with no behavior change. -- Rule 2.
- `web/browser/task-check.spec.ts` (new; Chromium; skipped unless `OCD_SCREEN_STACK` is set; reads `OCD_SCREEN_URL`, `OCD_SCREEN_USER`, `OCD_SCREEN_PASSWORD`; strings through `runCi catalogs.py dump`):
  - Requires `dist-gallery/index.html`; with a stack named, a missing build is a failure.
  - Serves it with `serveDist` and forwards every `/ocudocket/api/**` and `/ocudocket/sign-in.json` request to the stack (`route.fetch` to the stack's origin, then `route.fulfill`).
  - `beforeAll` records the steps, the fixture's presence and `$Data(^OcuDocket.State("actionApplied"))`. Then it sets steps "0 1" and loads the fixture. `afterAll` puts all three back and reads them back.
  - Tests:
    1. Sign in through the real form on `?task`. "The four tasks" shows the test ways. Pressing the 901 way shows rows equal to task 901 of the page's own `GET /v1/kpis/task-checks` answer, text for text, each with the words and tone of its `mark`.
    2. The 902 way shows exactly the served marks, one `differs` with the warning pill and its sentence.
    3. With 902 open, `RecordActionApplied()` and `Moved()` in a session lead to one more task-checks call within 10 s, and that row now reads "Changed since the last reset" in a neutral pill, in place.
  - No page error. -- The Integration AC.
- `ci/install-tier/screen.sh` -- After the KPI spec, in `$checkout_web`:
  - `node tools/generate.mjs && node_modules/.bin/ng build --configuration gallery`;
  - then `playwright test browser/task-check.spec.ts` with the same environment;
  - pass only on rc 0, the file named, and no "skipped". Scrub the password and update the header.

**Acceptance Criteria:**
- Given the test-only task area on a throwaway stack with the KPI fixture loaded, when a juror presses its way, then the task check shows the rows of the page's own `GET /v1/kpis/task-checks` answer for that task, text for text, each with its mark's words and pill. When an action is then recorded, the differing row turns to "Changed since the last reset" in place. (`web/browser/task-check.spec.ts`; the Integration AC.)
- Given the guide on and task areas present, when the home view loads, then "The four tasks" and one way per present task show in two equal columns, generated from guide files, in the specified look. One press opens the check, and keyboard alone reaches and opens each way. (gallery spec, Vitest)
- Given a task check, when it loads, then it shows the back link, the focused title, the line and the table on `1fr · 264 · 264`. Each mark reads its words with its tone and icon and its sentence. Other data shows the one muted line and no mark. Loading shows "Loading the check…", and a failure shows the failure notice. (gallery spec, Vitest)
- Given the guide hidden, when the home view shows or a check address is opened, then no label, way or space remains, the address opens home with banner 3, and no contest wording from these components shows. (gallery spec, Vitest)
- Given entries declared by areas, when the home view loads with the guide on or hidden, then "Other views" stands 36 px below the content above it with the present entries in order in two columns. An absent one leaves no cell. A new-tab entry shows the icon, the muted words and the under line. (gallery spec, Vitest, `web.test.sh`)

### Review Findings

Code review 2026-12-04 (full-opus; blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, plus the reviewer's own Rule 2, 6, 14 and 19 checks). 28 rows, 14 entries after grouping: high 0, medium 5, low 9. 13 patch, 1 defer, 8 rows rejected.

- AD-22 (Story 4.2's HIGH): no assertion in this story's tests pins catalog wording; every check reads `strings[...]` or `catalogs.py dump`. Two test names quoted sentences; they now name the state (below).
- Area folders: nothing in these tests or the generator change depends on the current set of area folders (`web.test.sh` reads the test area's alias from `areas.ts`, `generators.test.mjs` builds its own folders, the Vitest checks of the generated lists compare identity only, and the gallery harness provides its own slots, steps, entries and routes).
- After the patches: `npm test` 250 Vitest and 208 node tests; lint, catalogs, signature and static checks green; `npm run gallery` 130 passed; `web.test.sh` rc 0; stack spec on `k43cr` forward and in reverse order 3 of 3, `kpi-tiles.spec.ts` 7 of 7 before the patches (its helpers unchanged); `k43cr` taken down.

- [x] [Review][Patch] (medium; fix-risk low: test-only, one hook) Stack spec test 2 holds only when test 3 has not run before it: test 3 leaves `^OcuDocket.State("actionApplied")` set until `afterAll` (Rule 19 hermeticity) [web/browser/task-check.spec.ts:98,244]
- [x] [Review][Patch] (medium; fix-risk low: same call the sibling spec makes) Stack spec loads the test KPIs only when they are absent, so it asserts on a fixture it did not load (Rule 19) [web/browser/task-check.spec.ts:96]
- [x] [Review][Patch] (medium; fix-risk low: one wait per test) Gallery "Other views stands 36 below" and the contrast test measure right after `ocuGuide(...)`, before the page has re-rendered; the hidden pass of the contrast test can measure the guide-on page (Rule 19) [web/components/task-check.spec.ts:402-411,456-467]
- [x] [Review][Patch] (medium; fix-risk low: CSS moved into the stylesheet both components already load) The section and heading rules of the ways and of "Other views" are copied, not shared, though the Tasks ask one shared rule set (Rule 2; both locations: task-ways.component.css, view-entries.component.css) [web/src/app/task-check/task-ways.component.css:6-13, web/src/app/other-views/view-entries.component.css:6-13]
- [x] [Review][Patch] (low; fix-risk low) `afterAll` puts the flag and the change number back in one `try`, so a failed flag put-back skips the change number [web/browser/task-check.spec.ts:109-114]
- [x] [Review][Patch] (low; fix-risk low) Stack spec test 1 passes when the served rows of task 901 carry no mark [web/browser/task-check.spec.ts:198-212]
- [x] [Review][Patch] (low; fix-risk low) The Vitest header still says the three marks' words are an AC-fixed exception to AD-22; no test pins them (Rule 14) [web/src/app/task-check/task-check.spec.ts:24-25]
- [x] [Review][Patch] (low; fix-risk low) Two doc comments leave out the view entries: the areas generator's header and `AreaInfo.feature` (Rule 14) [web/tools/gen-areas.mjs:1-2, web/src/app/shell/area.ts:40]
- [x] [Review][Patch] (low; fix-risk low) The stack spec's "not built" message leaves out the generator step [web/browser/task-check.spec.ts:88]
- [x] [Review][Patch] (low; fix-risk low) Broken comment wraps: the `screen.sh` header, the gallery entry's harness sentence, and the stack spec's header [ci/install-tier/screen.sh:17-20, web/src/app/shell/gallery/main.ts:12-14, web/browser/task-check.spec.ts:17]
- [x] [Review][Patch] (low; fix-risk low) The `screen.sh` comment says the stack spec puts "all three" back; it puts four back [ci/install-tier/screen.sh:232]
- [x] [Review][Patch] (low; fix-risk low) Two test names quote catalog sentences (AD-22: a test names a state), one with a literal `…` byte (Rule 14) [web/components/task-check.spec.ts:287, web/browser/task-check.spec.ts:233]
- [x] [Review][Patch] (low; fix-risk low) The 44 px check skips the open check (its back link), and the contrast check skips the other-data line [web/components/task-check.spec.ts:454-474]
- [x] [Review][Defer] (medium) A check view that is open when the guide turns off stays open [web/src/app/task-check/task-check-route.ts:7] — deferred: already routed as DW-146 to Story 4.4 (owner `4-4-follow-part-2-of-the-guide-hide-it-with-one-switch-and-reach`); occurrence appended.

**Rejected:**
- `false` Reload when the `load` input is rebound (edge-case) — the spec loads the check "when `Frame.version()` moves, and only then"; no consumer rebinds the reader.
- `false` Hide the mark of a compared row with no README answer (edge-case) — `Api.Marks.Check` works the mark, and AD-4 and the spec's "works no mark" forbid the screen from second-guessing it.
- `false` A `mutation:` line for each clause of ACs 2 to 5 (verification-gap) — Rule 19 asks one demonstrated mutation per AC, and every AC has one.
- `low` An empty `newTab` or `route` leaves a link with no href (edge-case) — no area declares one; a guard adds a branch for a state not shown reachable.
- `low` Two guide steps with the same task make two ways (edge-case) — guide files are written once per task area; a dedupe guard is complexity for an unreachable state.
- `low` A check whose `rows` is empty shows only its head row (edge-case) — `Api.Kpi` builds a check only for a task that has rows; the fix needs new catalog wording.
- `low` The mark is a fourth `cell` under three column headers, and the table has no name (blind) — the spec's Design Notes decide "one cell that spans the row"; ARIA has no form for it short of new markup, and screen readers still read the pill and sentence in row order.
- `low` Putting the change number back lets a later `Moved()` reuse a version the run handed out (blind) — only a reader kept open across the run on a throwaway stack could meet it; the put-back is the spec's recorded choice (Design Notes, QA).

## Spec Change Log

## Review Triage Log

### 2026-12-04 — Review pass
- verdicts: 33 findings (edge-case 16, blind 11, verification-gap 6, intent-alignment 0) — high 0, medium 3, low 14, false 16, maybe-false 0; the rows below group findings that share a cause
- findings:
  - `[medium]` `[patch]` Stack spec reads `seen.answers` before the response handler has pushed it (edge-case, verification-gap) — polled `seen.answers.length` before each `served()` and polled the final mark in test 3.
  - `[medium]` `[patch]` Vitest pinned the three mark words as literals (verification-gap noted the other keys as unpinned; the pinned test is the opposite risk): EXPERIENCE does not mark them **Fixed**, so AD-22 forbids the pin — the test is replaced; wording is compared through the generated strings elsewhere.
  - `[medium]` `[patch]` No test for a value that formats to no instant (verification-gap) — added Vitest case with a `mutation:` line.
  - `[low]` `[patch]` Gallery guide-hidden test measured before the ways had rendered (verification-gap) — waits for the ways and entries headings first.
  - `[low]` `[patch]` Duplicate `quoted` helper in the stack spec (blind) — uses `quote` from `stack.ts`.
  - `[low]` `[patch]` `stack.ts` `restoreSteps` doc claimed a read-back — reworded.
  - `[low]` `[reject]` Catalog keys not pinned in `CatalogTest` (verification-gap) — AD-22 and the lead's rule forbid pinning wording EXPERIENCE does not mark Fixed.
  - `[low]` `[reject]` State version not restored (edge-case, blind) — the spec's Design Notes state it; moving it is harmless and the header names only the three restored items.
  - `[low]` `[reject]` Guide turned off while a check is open keeps the view (edge-case, blind) — Story 4.4 owns closing an open check (Consumed-by 4.4).
  - `[low]` `[reject]` Empty route or newTab, unknown mark, empty `notCompared`, a changed `load` input, taskSteps range and uniqueness (edge-case, blind) — values the typed API and the guide files do not produce; each fix adds guards for a state not shown reachable.
  - `[low]` `[reject]` `versionedLoad` doc versus the failure notice replacing the table (edge-case) — the matrix row says a failed refetch shows the notice; the comment describes the signal.
  - `[low]` `[reject]` `nav` landmark for "Other views", `aria-describedby` for the under line, table roles (blind) — the spec fixes the markup; no AC asks for them.
  - `[false]` `[reject]` Harness-stays-out grep misses `ocu-task-harness-block` and `-under` (edge-case) — the pattern `ocu-task-harness` is a substring of both.
  - `[false]` `[reject]` `versionedLoad` untested for an overtaken failure (blind) — `kpi.spec.ts` pins both through `ocu-kpi-grid` on the shared helper.
  - `[false]` `[reject]` `\u2026` in the catalog (edge-case) — the catalog loader decodes JSON; the gallery test reads the generated string.
  - `[false]` `[reject]` Mutation lines missing for parts of ACs 2 to 5 (verification-gap) — Rule 19 asks one demonstrated mutation per AC, and each AC has one.
  - `[false]` `[reject]` screen.sh scrub, pass test and generator step (edge-case, blind) — copied from the KPI block's precedent; the account password is a fixed token without sed metacharacters.
  - Intent-alignment: descriptive report only; it names the harness-fed reading (R1 and R3) as the one implemented, which the spec's Design Notes state. No finding.

## Design Notes

**Governing ADs:**
- AD-2: area folders and guide files, found by the generator.
- AD-4: the server works the mark.
- AD-14: the contract as written, the generated client, refetch in place, an absent feature is absent.
- AD-15: the server writes every sentence, and the screen uses one clock helper.
- AD-18: Angular, native links, the focus ring, 1024 px.
- AD-21: the API says when nothing is compared.
- AD-22: the tiers, and a test names a state, not its sentence.
- AD-23: owners, `ci/stack.sh`, the contended paths.
- Conventions: "Screen", "Screen look", "Shared screen components", "App frame" (banner 3), "Catalogs", "Stacks", "Step 1 calls".
- No AC contradicts an AD, and no contract change is needed.

**Decided in-stage:**
- **The guide-state seam:** read `Frame.guideOn()` only. Story 4.4 drives it from `localStorage` and the switch. The guide-file shape is `GuideFile` in `web/src/app/guide/steps.ts` (`number`, `label`, `opens`, optional `task`) with the `GUIDE_STEPS` token. Story 4.4 extends it with the "Next" line, the event and the finish lines.
- **A way is a guide step that declares `task`** (Part 2), ordered by `number`.
- **Each task area owns its route and view.** Stories 5.2 and 6.2 give each task area a routes file and extras. Epic 4 exports `ocu-task-check` (with two projection points), `ocu-task-check-table` (for task 2's own flow), `taskCheckRoute` and `kpiTaskCheck`.
- **Both home areas use the feature `status`,** which is always listed (step 0). Their own ways and entries carry the real features, and the slot renders nothing when none is present.
- **View entries:** an optional `entry` in `AreaInfo`, collected by `gen-areas.mjs` as `viewEntries`. The fixed order is `VIEW_ENTRY_ORDER`. `under` is the room for Epic 8's account line.
- **A missing KPI check** for a task rejects, and the view shows the failure notice.
- **Other data:** the README cells stay empty, and the grid keeps its three columns.
- **Label spacing:** `{spacing.section-gap}` above and `{spacing.12}` below, as DESIGN's section-title rule says. The mockup draws 8 below.
- **The browser test against the real API** uses the gallery harness, with `page.route` forwarding to the stack. The production build holds no task area today, so this is the one way a real instance can feed a task-check view.

- **The shared way look** is `web/src/app/task-check/way.css`, taken by `ocu-task-ways` and `ocu-view-entries` through `styleUrls` (the precedent is `shell/button.css`). It sits in the task-check folder, not in `shell/`, so that no file outside the footprint is added; `other-views` reads one stylesheet of its neighbor and no code.
- **A way is well formed** when its step has a numeric `number` and `task`, a non-empty `opens`, and a `label` that is a key of the generated strings; a step that is not is left out (no error, no way).
- **An instant that does not format** (the API sent text that is not an ISO UTC instant) shows as the API's text; the screen never hides a value.
- **The table is a `role="table"`** with `row`, `columnheader` and `cell` roles on its grid elements, so that a reader of the page hears a table. A mark's pill and sentence are one `cell` that spans the row.
- **A 1.5 px border** is drawn as 1 px by Chromium at a device pixel ratio of 1, so the gallery spec checks the rule's own `var(--spacing-control-border)` text for the way's border, as `shared-components.spec.ts` does for the buttons, and the computed width only as at least 1 px.
- **The task harness** has four test tasks: 901 and 902 (feature `kpis`, read through `kpiTaskCheck`), one through `getNextExpiringTaskCheck` (feature `lots/next-expiring`) and one through `getHumidityTaskCheck` (feature `humidity`). They take catalog keys of other areas as their labels, so that no test wording is added to a catalog. The entries are a route entry and a new-tab entry with the status feature, and one entry whose feature is never listed. `ocu-zz-task-view` and the `ocu-task-harness-*` selectors are the names that `ci/tests/web.test.sh` refuses in the production build.
- **The stack spec's state** is the step list, the test KPIs and the flag `^OcuDocket.State("actionApplied")`: it records all three, kills the flag and moves the version so that "Differs" is the served mark, and puts all three back and reads them back. (QA) The change number `^OcuDocket.State("changeNumber")` is also recorded, put back and read back, so the state version is as the run found it.
- **`web/browser/stack.ts`** also holds `restoreSteps`, `loadFixture` and `unloadFixture`, so that the two stack specs share one set of the fixture and step-list calls.

**For the lead (veto window):** "README" and "Now", the head row's last two column headings, come from the mockup (`key-task-checks.html`), not from EXPERIENCE or the PRD. Every other new string is UX or AC wording verbatim.

**Extend, don't copy:**
- `versioned-load.ts` is extracted from `kpi-grid` and used by both.
- `web/browser/stack.ts` is extracted from `kpi-tiles.spec.ts`.
- The harness follows `kpi-harness.ts`.
- The way look is shared by `task-way` and `view-entry`.
- `entriesOf` follows `slotsOf`.

**Consumes:**
- `GET /v1/kpis/task-checks`, `/lots/next-expiring/task-check` and `/humidity/task-check` (4.1, 2.4).
- `Frame` (`version`, `features`, `guideOn`, `notAvailable` via `**`), `HomeComponent` slots, `ocu-view` and the shared components.
- `KpiFixture` and `Store.State` (tests only).

**Consumed-by:**
- 4.4: `GUIDE_STEPS`, `GuideFile`, `guideOn`. It adds the task-check-loaded event to `ocu-task-check` and closes an open check when the guide turns off.
- 5.2 and 8.4: a task area with a `guide` file (`task` 1 or 4), `taskCheckRoute`, `ocu-task-check`, `kpiTaskCheck`.
- 6.2: `ocu-task-check-table` and `taskCheckRoute`.
- 7.5: `ocu-task-check` with the humidity loader.
- 8.3: `entry` with `newTab` and `under`.
- Epics 16, 17 and 20: `entry` for Settings, Decision log and Data feed health.
- 19.x: guide files.

**Integration AC:** the first AC. The consumer, the test task area through `kpiTaskCheck` and `ocu-task-check`, reads a real stack's `/v1/kpis/task-checks`.

**Ledger inbox:** none.

**Footprint extensions** (none contended):
- `src/OcuDocket/Text/Checks.cls`, `src/OcuDocket/Text/Views.cls`;
- `web/src/app/shell/area.ts`, `web/src/app/shell/versioned-load.ts`, `web/src/app/shell/gallery/main.ts`, `web/src/app/shell/shell.spec.ts`;
- `web/src/app/other-views/**`;
- `web/tools/gen-areas.mjs`, `web/tools/generators.test.mjs`;
- `web/components/task-check.spec.ts`;
- `web/browser/stack.ts`, `web/browser/task-check.spec.ts`, `web/browser/kpi-tiles.spec.ts`;
- `ci/install-tier/screen.sh`, `ci/tests/web.test.sh`.

## Verification

Run every command from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-4` with `export TMPDIR=<session scratchpad>`.
- Temporary folders: make them with `mktemp` under it and never delete them (Rule 22).
- Each command is its own foreground call with `timeout: 600000`. A call moved to the background is waited for, never started twice.
- Slot C is not used. Runtime checks run on the throwaway stack `k43`, which this session starts and takes down.
- Build the release tree `D` as in Story 4.2: a temporary `GIT_INDEX_FILE` under `TMPDIR`, `git add -A`, `write-tree`, then `bash ci/release-tree.sh --ref "$t" "$D"`.

**Commands:**
- (loop) `cd web && npm test > "$TMPDIR/web-unit.log" 2>&1; echo rc=$?` -- expected: rc=0. The new specs run all their tests, and `kpi.spec.ts`, `shell.spec.ts` and `generators.test.mjs` stay green.
- (loop) `cd web && npm run lint && cd .. && python3 -I ci/catalogs.py check && python3 -I ci/signature.py check && bash ci/static-checks.sh` -- expected: green.
- (loop) `cd web && npm run gallery > "$TMPDIR/gallery.log" 2>&1; echo rc=$?` -- expected: rc=0. `task-check.spec.ts` passes in light and dark, and `frame`, `kpi-tiles` and `shared-components` stay green. This also builds `dist-gallery/`.
- (loop) Build `D`, then `bash ci/stack.sh up --name k43 --from "$D" > "$TMPDIR/k43.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `port=$(bash ci/stack.sh info --name k43 | sed -n 's/^port=//p'); cd web && OCD_SCREEN_STACK=k43 OCD_SCREEN_URL="http://127.0.0.1:$port/ocudocket/" OCD_SCREEN_USER=sam OCD_SCREEN_PASSWORD=ocudocket node_modules/.bin/playwright test browser/task-check.spec.ts > "$TMPDIR/k43-task.log" 2>&1; echo rc=$?` -- expected: rc=0, all passed, none skipped.
- (loop) The same with `browser/kpi-tiles.spec.ts` -- expected: rc=0, 7 of 7 passed, after the helper move.
- (loop) One call per class, `OcuDocket.Test.Text.CatalogTest` then `OcuDocket.Test.Api.KpiAreaTest`, on `k43` through `ci/stack.sh session` with `%UnitTest.Manager.DebugRunTestCase`, as in Story 4.2 -- expected: all pass, with a count equal to the class's `Test` methods.
- (loop) `bash ci/stack.sh down --name k43` -- expected: `ci/stack.sh ls` no longer lists it.
- (once) `cd web && node_modules/.bin/playwright test browser/task-check.spec.ts browser/kpi-tiles.spec.ts; echo rc=$?` with no `OCD_SCREEN_STACK` -- expected: rc=0, all skipped.
- (once) `bash ci/tests/web.test.sh > "$TMPDIR/web-tier1.log" 2>&1; echo rc=$?` -- expected: rc=0, including the entry row and "Harness stays out".
- (once) A fresh `D2`, then `bash ci/install-tier.sh --tree "$D2" --screen > "$TMPDIR/it-screen.log" 2>&1; echo rc=$?` -- expected: rc=0. The log holds both browser rows passing, not skipped.
- (once) The other `ci/tests/*.test.sh` files, in two halves, one call each -- expected: green.

**Planned mutations (Rule 19).** Each is applied, observed red, reverted, and the tree checked byte-identical. Record a `mutation:` line here when its test is written.
- `kpiTaskCheck` ignores `task` (returns the first entry) -> stack spec test 2, and Vitest.
- The mark tone map swaps `changed` and `differs` -> the gallery marks test, and stack spec test 3.
- The table ignores `compared` (shows pills on other data) -> the gallery and Vitest other-data rows.
- `guideShown` returns true -> the guide-hidden banner test.
- `taskSteps` drops its feature filter -> the Vitest absent-way row.
- The way grid as one column -> the gallery two-columns check.
- The `versionedLoad` effect not reading `version()` -> the refetch tests and stack spec test 3.
- `sortEntries` reversed -> the order tests.
- The `views.list.heading` margin removed -> the 36 px check.
- The generator without the `viewEntries` line -> `generators.test.mjs` and `web.test.sh`.

**Recorded mutations (Rule 19).** Each was applied, observed red, and reverted with the tree byte-identical to its backup.
- mutation: `kpiTaskCheck` returns `data[0]` instead of the entry of the task -> red: Vitest `kpiTaskCheck` (found and missing) and stack spec test 2 (the 902 way shows 901's rows).
- mutation: the mark map gives `changed` the warning tone and `differs` the neutral one -> red: gallery "each mark reads its words, tone..." and stack spec test 2 (stack test 3 follows it in the serial run, and did not run).
- mutation: the table shows a mark whatever `compared` says -> red: Vitest "shows one muted line, no pill..." and gallery "a check that compares nothing..." (its test answer carries a stray `expected` and `mark` on one row, so the README cell and the pill are both asserted empty).
- mutation: `guideShown` returns true -> red: Vitest `guideShown and taskCheckRoute`, and gallery "with the guide hidden..." (the address opens the check, no banner 3).
- mutation: `taskSteps` drops its feature filter -> red: Vitest `taskSteps` (three tests) and four `ocu-task-ways` tests.
- mutation: the way grid is `minmax(0, 1fr)` (one column) -> red: gallery "the four ways: ... two equal columns".
- mutation: `versionedLoad` does not read `frame.version()` -> red: Vitest (`ocu-task-check` refetch, overtaken and failed-refetch tests, and four `ocu-kpi-grid` tests) and stack spec test 3 (no second call).
- mutation: `sortEntries` sorts by descending order -> red: Vitest `ocu-view-entries` order and new-tab tests, and `shell.spec.ts` "sort entries".
- mutation: `.section` in `way.css` (the section of both the ways and "Other views", since code review) loses `margin-top: var(--spacing-section-gap)` -> red: gallery "the four ways: ... and the section gaps", "with the guide hidden..." (the 36 px check) and "Other views stands 36 below...", light and dark (6 of 24).
- mutation: `gen-areas.mjs` without the `entryLines.push` line -> red: `generators.test.mjs` "areas: routes, slots, view entries and guide steps...". `web.test.sh` also requires the `entriesOf` line in its test-area row; it is a (once) command, run by the parent.
- mutation: `shown` returns an empty text instead of the API's text when the value formats to no instant -> red: Vitest `ocu-task-check-table` "shows the API's own text for a value that is no instant".

**QA additions (Rule 19).** Files added or changed by QA: `web/components/task-check.spec.ts` (QA: keyboard test), `web/src/app/other-views/view-entries.spec.ts` (QA: four-entry order test), `web/browser/task-check.spec.ts` (QA: change number put back).
- mutation: the ways' links get `tabindex="-1"` -> red: gallery "keyboard alone opens each of the four ways in turn..." and "Tab alone reaches every way..." (light and dark).
- mutation: `sortEntries` sorts by folder name alone -> red: Vitest "puts all four views of the UX in their order..." and "shows the heading and one link for each present entry...".
- mutation: the stack spec's `afterAll` does not put the change number back -> red: its read-back of `changeNumber` (the run's `afterAll`).

**Code review additions (Rule 19).** Files changed by code review: `web/browser/task-check.spec.ts` (each test starts with no action applied; the test KPIs loaded afresh; each put-back in its own `finally`; test 1 requires a mark on every row), `web/components/task-check.spec.ts` (waits for the guide's slot before measuring; the 44 px check also on an open check and the contrast check on other data). Run on stack `k43cr` (started and taken down by the review): forward 3 of 3, and with the three tests in reverse order 3 of 3.
- mutation: the stack spec's `beforeEach` does not kill `^OcuDocket.State("actionApplied")`, with the three tests in reverse order -> red: stack spec "the way of task 902 shows exactly the marks..." (no `differs` mark served).

**Shared surfaces:**
- the generated `areas.ts`: the new `viewEntries` export and two new area folders, which shift the aliases (`web.test.sh` reads its alias);
- the production `homeSlots`: two new slots that render nothing today;
- `AreaInfo` (new optional `entry`);
- the `checks` keys and the new `views` catalog;
- the harness choices in `main.ts`;
- the `web/browser/` spec set run by `default.sh` (the new spec skips there), and the helpers moved out of `kpi-tiles.spec.ts`;
- `screen.sh`'s checks;
- the stack's steps, the KPI fixture and `^OcuDocket.State("actionApplied")`, put back by the spec;
- `kpi-grid` on the shared loader.

Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary:** The home view now has "The four tasks" (ways from guide files that declare a `task`, guide only) and "Other views" (entries from a new `entry` field in `area.ts`, collected by the areas generator). Task areas reuse `ocu-task-check`, `ocu-task-check-table`, `taskCheckRoute` and `kpiTaskCheck`. The mark words come from the `checks` catalog. The refetch-in-place loader is extracted as `versionedLoad` and `ocu-kpi-grid` uses it.

**Files changed:**
- `src/OcuDocket/Text/Checks.cls`, `src/OcuDocket/Text/Views.cls` (new): the new catalog keys and the `views` catalog.
- `web/src/app/shell/area.ts`, `versioned-load.ts` (new), `gallery/main.ts`, `shell.spec.ts`; `web/src/app/kpi/kpi-grid.component.ts`: the entry seam, the shared loader, `?task` harness choice.
- `web/src/app/guide/steps.ts` (new): `GuideFile`, `GUIDE_STEPS`, `taskSteps`.
- `web/src/app/task-check/**` (new): the ways, the view, the table, the route helper, the KPI reader, the shared way look, the test-only harness and its Vitest spec.
- `web/src/app/other-views/**` (new): the area, `VIEW_ENTRIES`, `ocu-view-entries` and its Vitest spec.
- `web/tools/gen-areas.mjs`, `web/tools/generators.test.mjs`, `ci/tests/web.test.sh`: the `viewEntries` list and its checks.
- `web/components/task-check.spec.ts` (new): gallery spec, light and dark.
- `web/browser/stack.ts` (new), `web/browser/kpi-tiles.spec.ts`, `web/browser/task-check.spec.ts` (new), `ci/install-tier/screen.sh`: the shared stack helpers and the stack spec on the install tier.

**Review:** 33 findings from four layers. Patches applied: 3 medium (stack spec polls the answer list before reading it; the Vitest literal pin of the mark words, which AD-22 forbids, is replaced; a test and mutation line for a value that is no instant) and 3 low (gallery readiness waits, duplicate quote helper, a helper's doc). Deferred: none. Rejected rows and their reasons are in the Review Triage Log.

**Verification:** `npm test` (249 Vitest, 208 node tests) green; lint, catalogs, signature and static checks green; `npm run gallery` 128 passed; on stack `k43`: `task-check.spec.ts` 3 of 3, `kpi-tiles.spec.ts` 7 of 7, `CatalogTest` 3 of 3, `KpiAreaTest` 18 of 18; `k43` taken down. (once) with no stack: all 10 skipped. `web.test.sh` rc 0; `install-tier.sh --screen` rc 0 with both browser rows passing; the other 27 `ci/tests/*.test.sh` rc 0.

**Footprint extensions (none contended):** the paths under Design Notes "Footprint extensions"; no other path outside Epic 4's footprint was touched.

**Follow-up review recommended (true):** three medium findings were patched on a first pass. The unverified risk is the new readiness waits and polls in the gallery and stack specs: each passed on one run after the patch, and their flake rate over repeated runs is not measured. Patched counts: high 0, medium 3, low 3.

**Residual risks:** (the stack spec's change number is put back in QA.) A check view that is open when the guide turns off stays until Story 4.4 closes it.
