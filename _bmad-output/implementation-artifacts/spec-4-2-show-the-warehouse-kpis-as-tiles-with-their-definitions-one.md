---
title: 'Story 4.2: Show the warehouse KPIs as tiles with their definitions one step away'
type: 'feature'
created: '2026-12-03'
status: 'done'
baseline_revision: '92e27f9ab44f20660f06fbaf4b89874ebd7d279e'
baseline_commit: '92e27f9ab44f20660f06fbaf4b89874ebd7d279e'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** `GET /v1/kpis` now serves every loaded KPI (Story 4.1), but Sam's screen shows none of them. The home view has an empty KPI slot, and no KPI definition can be reached.

**Approach:** Add the screen area `web/src/app/kpi/`. It fills the home view's `kpis` slot with the "Warehouse KPIs" heading and one grid of `kpi-tile`s, built from the `listKpis` answer alone. Each tile opens its `kpi-definition` in place under "Definition". Prove it with Vitest component tests, a Chromium check on the gallery build with a stubbed API, and a Playwright browser test on a throwaway stack that loads 4.1's test-only KPIs.

## Boundaries & Constraints

**Always:**
- The tiles are exactly the KPIs that `listKpis` answers, in the order it answers them. The screen adds, drops and reorders none.
- Every string comes from the API or the generated catalog strings (`ocuText`). Every figure is the API's `figure.text`, `value.text` or `counts.*.text`, shown as given. The screen formats, parses, rounds and adds no number, and compares no figures.
- The area's feature is `kpis`, the Kpi area's path prefix that the status call lists. Without it the slot leaves no element (the shell's `HomeComponent` already does this). The slot is not guide-only.
- The area composes the shell's shared components: `ocu-progress-line`, `ocu-failure-notice`, `ocu-in-place` (with `ocu-figure-link`), `ocu-status-pill` and `ocu-clock-time`. Where a shared component lacks a variant this story needs, extend it in `web/src/app/shell/`. Never copy one (Rule 2; spine Conventions "Shared screen components").
- Only the shell triggers a refetch: the grid loads again when `Frame.version()` moves. Refetches keep the tiles (`track` by `id`), any open definition and the reader's scroll position. Nothing else polls.
- Colors come only from `--color-*` tokens, with their dark twins. Sizes are in rem or tokens. `npm run lint` passes (spine Conventions "Screen look").
- The layout is designed for windows 1024 px wide and wider. Every "Definition" control is at least 44 by 44 px. Text contrast meets WCAG 2.1 AA in light and in dark.
- Browser tests run on a throwaway stack from `ci/stack.sh`, never on the slot. They create the state they assert on (the step list and the fixture) and put it back as it was, also on a failure.

**Never:**
- No edit to `contract/**` or to any other contended path. No change to the API, to `Api/Kpi.cls`, `Ops/KpiDeclaration.cls` or the KPI read path.
- No chart, gauge or trend mark. No disabled tile, placeholder or empty space for a KPI that is not loaded.
- No screen-wide record of changed figures. `changed` is an input, and Epic 11 owns the record. The tile keeps no memory of what moved.
- No import of `web/src/generated/` from `web/browser/` (gate test). No test-only code reaches `web/dist/`.
- No real KPI, no new catalog wording beyond the keys listed in Tasks, and no `ci/seams.txt` edit.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Loading | First `listKpis` still pending | The heading "Warehouse KPIs", then one `ocu-progress-line` (`shell.in-place.loading`) where the grid will be. No tile. | none |
| Loaded | `data` holds N KPIs | The heading, then one grid container with N tiles in API order | none |
| No KPI | `data: []` | The slot renders nothing: no heading, no container, no space | none |
| Feature absent | The status features do not include `kpis` (step 1 off) | No KPI slot element at all | none |
| Fails | `listKpis` rejects | The heading, then `ocu-failure-notice` in place of the grid. "Try again" calls `listKpis` once and nothing else, then shows the grid. | the notice only, no raw error |
| Plain tile | KPI without `rows` | Muted name. `figure.text` in `type-figure` with `units` in `type-body` on the same line. Then muted `setting` when present. Then "Definition" at label size. | none |
| No-value figure | `figure.value === ""` (4.1's share with a total of 0) | `figure.text` alone in `type-body`, with no unit words | none |
| Multi-value tile | KPI with `rows` (a declared dimension) | The rows stand in place of the figure line. Each row: `name`, `value.text` (figure style), and, with `counts`, `kpis.tile.counts` filled with `count.text` and `total.text`. The tile spans two columns. | none |
| Grid spans | Tiles in order, each wide (has `rows`) or not | Three equal columns. A wide tile spans 2. When the next tile does not fit, the last tile of the row widens to the row's end, and so does the grid's last tile. A row is as tall as its tallest tile. | none |
| Changed | Input `changed = true` on a tile | The figure (each row value on a multi-value tile) gets the highlight, fading over about 2 s. A neutral `ocu-status-pill` reads `kpis.tile.changed` after the units, wrapping to the next line when needed. Reduced motion: the pill only. With `false`, none of it. | none |
| Definition | Press "Definition" | An `ocu-kpi-definition` opens in place under the link, inside the tile, and grows the row. It holds the KPI name (body-strong) and three term labels with the API's `counted`, `against` and `leftOut`. Terms are beside their text in a wide tile and stacked in a one-column tile. A second press of the same control closes it. None is open on arrival. | in-place loading and failure notice (`ocu-in-place`) |
| Version moves | `Frame.version()` changes | One more `listKpis`. The tiles update in place, and open definitions and `window.scrollY` stay. | a failed refetch shows the failure notice |

</intent-contract>

## Code Map

**Shell seams this area plugs into (read, extend only where Tasks say):**
- `web/src/app/shell/area.ts:5-12` -- `HOME_SLOT_ORDER.kpis = 40`, below `decisionList` (20) and `todo` (30). `AreaInfo {feature, slot{order, component, guideOnly?}}`. An area is a folder with `area.ts`, collected by `web/tools/gen-areas.mjs` into the gitignored `web/src/generated/areas.ts`.
- `web/src/app/shell/home.component.ts` -- Renders a slot only while `frame.features()` includes its feature (and, for a guide-only slot, while `guideOn()`). Tests inject their own list through `HOME_SLOTS`.
- `web/src/app/shell/frame.ts:58,62,68` -- `version` (the applied state version; the refetch signal), `features`, and `guideOn` (true until 4.4).
  - The refetch pattern to copy is `web/src/app/shell/gallery/frame/test-view.component.ts`: an `effect` reads `frame.version()` and loads in `untracked`.
- `web/src/app/shell/shell-api.ts` -- `ShellApi` (injectable, extends the generated `ApiClient`). The area calls `inject(ShellApi).listKpis()`, which returns `Envelope & {data: Kpi[]}`.
  - The types are in the generated `api.ts`: `Kpi {id, name, figure, units, setting?, rows?, definition}`, `KpiRow {name, value, counts?}`, `TwoCounts {share, count, total}`, `KpiDefinition {counted, against, leftOut}`, and `Figure {text, value}`.
- `web/src/app/shell/text.pipe.ts` -- `ocuText` pipe and `fill(text, params)`. Use them for `kpis.tile.counts` with `{count, total}`.
- `web/src/app/shell/in-place.component.ts/.html` -- Inputs `closed`, `open`, `icon`, `load`. It holds the open state, the loading line and the failure notice with a retry. It uses `ocu-figure-link` (`aria-expanded`, `aria-controls`).
- `web/src/app/shell/figure-link.component.html` -- The button has the classes `link link-standalone type-body-strong`. `.link-standalone` sets `min-height: var(--spacing-touch-min)` (`web/src/styles/base.css:44-49`). It has no label-size variant yet.
- `web/src/app/shell/progress-line.component.ts` (`text` StringKey), `failure-notice.component.ts` (`read: () => unknown`), `status-pill.component.ts` (`tone`, default neutral), `clock-time.component.ts` (`label`, `instant`).
- `web/src/app/shell/gallery/main.ts` -- The test-only gallery entry. `?frame` boots `frame/frame-harness.ts`: the real `RootComponent` with test `HOME_SLOTS`, and the API stubbed by the spec through `page.route`. Any other address shows the component gallery. `web/components/frame.spec.ts` is the sibling spec: `serveDist`, a session in `sessionStorage`, stubs and colors from the DESIGN front matter.
- `web/browser/reset.spec.ts` -- The pattern for a browser spec that is skipped unless its environment names a stack resource. It runs a shell command (`execFile`) and reads strings through `runCi(root, 'catalogs.py', ['dump', root])`, never through `src/generated`.
- `web/playwright.config.ts` (`testDir: 'browser'`, Chromium) and `web/playwright.gallery.config.ts` (`testDir: 'components'`). `npm run gallery` builds `dist-gallery/` and runs `components/`.

**Server side (read only):**
- `src/OcuDocket/Text/Kpis.cls` -- Catalog `kpis`, Step `1`. Today it holds only `kpis.share.no-value`. The screen strings are generated from every catalog (`ci/catalogs.py dump`). Keys are `<prefix>.<area>.<name>`, and the banned words are in `ci/catalogs.py:25-38`.
- `src/OcuDocket/Ops/KpiDeclaration.cls:142-162` -- `Answer`: `rows` is present exactly when the declaration has a `DimensionName`. A share row carries `counts`. `setting` is the rendered `.line`. A share with no value gets the `kpis.share.no-value` text and `value: ""`.
- `src/OcuDocket/Test/Product/KpiFixture.cls` -- `Load(step="1")` and `Unload()`. It serves three test KPIs, in grid order:
  - `OcuZzKpiShare`: place 10, rows, `setting` "The test minimum is 21 days.";
  - `OcuZzKpiLots`: place 20, rows, no setting;
  - `OcuZzKpiNone`: place 30, no rows, the no-value figure.
  - By the span rule they lay out as spans 3, 2 and 1.
- `ci/tier2/kpis.test.sh:30-90` -- How a script sets `^OcuDocket.Config("steps")="0 1"`, loads the fixture in an `SC` session through `ci/stack.sh session`, and puts the steps back. `Status.Features()` reads the area prefixes live (`src/OcuDocket/Core/Config.cls:122` reads the global), so a step change shows at the next status poll.
- `OcuDocket.Store.State.Moved()` -- Moves the change number, and so the state version. Tests may call it (spine Conventions "State version"). Read only: call it, never edit it.

**Tests and scripts that pin shapes this story changes:**
- `ci/tests/web.test.sh:168-169` -- The test-only area `zz-test-area` is asserted as `area0`. With `kpi/` present it becomes `area1` (folders sort `kpi` < `zz-test-area`).
- `ci/tests/web.test.sh:193-194` -- "Harness stays out" greps `web/dist` for the frame harness's names.
- `ci/install-tier/screen.sh` -- The on-merge case with Chromium (CI job `install-probes`). It builds its stack `screen$$` with `ci/stack.sh` under `OCD_STACK_ROOT="$scratch/stacks"` and takes it down at the end (:212). `$surl`, `$user` and `$pw` are set there, and lib.sh gives `$checkout_web` (see `default.sh:96`).
- `ci/install-tier/default.sh:97` -- Runs every `web/browser/*.spec.ts` on the README install, with no `OCD_SCREEN_STACK`. The new spec must skip there and leave the run green.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Text/Kpis.cls` -- Add the screen's fixed strings, in UX wording:
  - `kpis.grid.heading` "Warehouse KPIs";
  - `kpis.tile.definition` "Definition";
  - `kpis.tile.changed` "Changed";
  - `kpis.tile.counts` "({count} of {total})";
  - `kpis.definition.counted` "What is counted";
  - `kpis.definition.against` "Against which date";
  - `kpis.definition.left-out` "What is left out".
  - Update the class doc to say what the catalog now holds. -- AD-15: the screen's strings come from the catalogs.
- `web/src/app/shell/figure-link.component.ts/.html` -- Add `type = input<'body-strong' | 'label'>('body-strong')`. The button takes `type-label` instead of `type-body-strong` when it is `label`, and keeps `link link-standalone`, so the touch height stays. -- "Definition" at label size, as an extension of the shared link.
- `web/src/app/shell/in-place.component.ts/.html` -- Add the same `linkType` input with default `body-strong`, passed to `ocu-figure-link`. Every existing use renders as before. -- The same extension.
- `web/src/app/kpi/area.ts` (new) -- `export const area: AreaInfo = {feature: 'kpis', slot: {order: HOME_SLOT_ORDER.kpis, component: () => import('./kpi-grid.component').then((m) => m.KpiGridComponent)}}`. -- AD-2: one folder; no shared file edited.
- `web/src/app/kpi/grid-spans.ts` (new) -- `gridSpans(wide: readonly boolean[]): number[]`, a pure function over 3 columns. Wide means 2 cells, otherwise 1.
  - A tile that does not fit the cells left in its row starts a new row, and the previous tile widens to fill its row.
  - The last tile widens to fill the last row.
  - Expected results:
    - the 8-tile plan `[F,F,F,F,F,T,F,F]` gives `[1,1,1,1,2,2,1,3]`;
    - the 7-tile plan `[F,F,F,F,T,F,F]` gives `[1,1,1,1,2,1,2]`;
    - the fixture `[T,T,F]` gives `[3,2,1]`;
    - `[F]` gives `[3]`.
  - -- UX-DR76, as one testable rule.
- `web/src/app/kpi/kpi-hooks.ts` (new) -- Two `InjectionToken`s with empty defaults (`providedIn` root factories):
  - `KPI_CHANGED: Signal<ReadonlySet<string>>`: the KPI ids whose figure a person's own action moved; the default never changes;
  - `KPI_TILE_PARTS: ReadonlyMap<string, Type<unknown>>`: a component per KPI id, rendered in the tile under the muted line with input `kpi`.
  - -- The seams Epic 11 (the changed record) and Story 7.4 (the humidity fields) provide, with no edit to this folder (see Design Notes).
- `web/src/app/kpi/kpi-grid.component.ts/.html/.css` (new; `ocu-kpi-grid`, OnPush) -- The slot.
  - An `effect` on `frame.version()` loads `listKpis()`. A counter drops answers that a later load has overtaken.
  - States as in the matrix. The heading is an `h2` in `type-display`, `{spacing.section-gap}` below the preceding content and `{spacing.12}` above the grid. `reload` is passed to the failure notice.
  - The grid: one container with three equal columns, `line` between cells, a `line` border and `{rounded.lg}` corners. Each tile gets `grid-column: span <gridSpans(...)>`, where wide = `kpi.rows !== undefined`. Rows stretch.
  - `@for (kpi of kpis; track kpi.id)` renders `ocu-kpi-tile` with `[kpi]`, `[span]` and `[changed]="changedIds().has(kpi.id)"` from `KPI_CHANGED`, and `[part]` from `KPI_TILE_PARTS`.
- `web/src/app/kpi/kpi-tile.component.ts/.html/.css` (new; `ocu-kpi-tile`, OnPush) -- Inputs: `kpi` (required), `span` (1, 2 or 3; default 1), `changed` (default false) and `part` (optional `Type`). It holds no state of its own beyond the in-place's open state.
  - It renders the plain, no-value and multi-value forms of the matrix: the setting line, then the part (`*ngComponentOutlet` with inputs `{kpi}`), then `ocu-in-place` with `closed` and `open` = `kpis.tile.definition`, `linkType="label"` and `load = () => Promise.resolve(kpi.definition)`, its template holding `ocu-kpi-definition`.
  - It renders the changed look of the matrix. `kpi-tile-changed`: `highlight` fill, `{rounded.sm}`, spread 6 by 2 without moving the text, fading over 2 s ease-out, pill gap 8. Under `prefers-reduced-motion: reduce` the fill is none.
  - Tokens are DESIGN `kpi-tile`: surface, padding 16, 20 and 4, the name in `ink-muted`, the value gap 2. Clock-time fields and long text wrap. No `nowrap`, no fixed heights and no overflow rules.
- `web/src/app/kpi/kpi-definition.component.ts/.html/.css` (new; `ocu-kpi-definition`) -- Inputs: `name`, `definition` (`KpiDefinition`) and `stacked` (boolean).
  - A `canvas` box with a `line` border, `{rounded.sm}`, padding 16 by 20 and no `line-strong` edge.
  - The name in `type-body-strong`, then three rows, each a `type-label` term (`kpis.definition.*`) and its text in `type-body`.
  - The term is beside its text, or above it when `stacked`. The tile passes `stacked = span === 1`. -- UX-DR81.
- `web/src/app/kpi/kpi.spec.ts` (new; Vitest, jsdom, TestBed) -- Stub `ShellApi.listKpis` and a `Frame` with writable `version` and `features` signals. Cover:
  - every matrix row;
  - `gridSpans` with the four expected results, plus all-wide `[T,T,T]` → `[3,3,3]` and wide-first `[T,F]` → `[2,1]`;
  - `area` (feature `kpis`, order `HOME_SLOT_ORDER.kpis`, not `guideOnly`);
  - the tile's rendered text equals the API's strings verbatim (for example "1,234", "52.6%" and "$5,298.00") plus the catalog strings;
  - the "Definition" button has the classes `type-label` and `link-standalone`;
  - `changed` toggled true, then false: the look appears, then is fully gone;
  - a version change keeps the same tile element (identity) and an open definition;
  - a stale answer is dropped.
- `web/src/app/kpi/gallery/kpi-harness.ts` (+ a test part component in the same folder) (new, test-only) -- Boots the real `RootComponent` with `HOME_SLOTS` = `slotsOf('kpi', area)`.
  - It provides `KPI_TILE_PARTS` with one test part for the id `OcuZzClock`: an `ocu-clock-time` with an existing catalog key as its label (test-only) and the fixed instant `2026-12-21T16:00:00Z`. The spec's stubbed lists place a KPI with that id in a one-column position.
  - It provides `KPI_CHANGED` from a signal that the spec sets through `window.ocuKpiChanged(ids: string[])`.
  - It exposes `window.ocuPlaced` like the frame harness. It holds no `sessionStorage` code (lint).
- `web/src/app/shell/gallery/main.ts` -- Replace `harnessRequested()` with a choice of harness: `?frame` boots the frame harness, `?kpi` boots the kpi harness, and either is remembered in the tab as today. -- One entry for the test-only builds.
- `web/components/kpi-tiles.spec.ts` (new; gallery, Chromium, light and dark, viewport 1024 by 768) -- On `?kpi`, with status (`features: ['kpis']`) and `listKpis` stubbed through `page.route`. Check:
  - the 8-tile and 7-tile plans: column starts and spans from bounding boxes match `gridSpans`, no empty cell, and the tiles of each row have equal heights;
  - a definition opened in a one-column tile grows its row (its neighbors grow too) and stacks its terms; in a wide tile the terms stand beside their texts;
  - the clock part (`OcuZzClock` in a one-column tile) wraps to more than one line and the row is as tall as that tile;
  - the changed look: the fill is `highlight` at once and transparent after 2.5 s, and the pill is neutral with its text; under reduced motion there is no fill, only the pill;
  - computed colors equal the tokens: tile `surface`, grid lines `line`, name `ink-muted`, figure and units `ink`, link `action-ink`, definition box `canvas` with a `line` border;
  - every text node in the grid has contrast of 4.5 or more against its painted background (3 for large text), computed in the page with `tools/contrast.mjs`'s formula;
  - every "Definition" box is at least 44 by 44;
  - no page error and no console error.
  - Reuse `frame.spec.ts`'s stub helpers. If more than about 20 lines would be copied, move them to `web/components/stub.ts` and use it from both specs (Rule 2).
- `web/browser/kpi-tiles.spec.ts` (new; Playwright, Chromium, 1024 by 768) -- Skipped unless `OCD_SCREEN_STACK` names a `ci/stack.sh` stack. It reads `OCD_SCREEN_URL`, `OCD_SCREEN_USER` and `OCD_SCREEN_PASSWORD`, and strings through `runCi` `catalogs.py dump`.
  - `beforeAll` (timeout 300 s) runs `bash <root>/ci/stack.sh session --name $OCD_SCREEN_STACK SC` through `execFile`. It records `$Data` and the value of `^OcuDocket.Config("steps")`.
  - `afterAll` calls `KpiFixture.Unload()` and puts the step list back as recorded, even after a failure.
  - Then, in order:
    1. Set steps `"0"` and sign in: no "Warehouse KPIs" heading and no `ocu-kpi-grid`.
    2. Set steps `"0 1"`, call `KpiFixture.Load()`, then reload. Take the page's own `/v1/kpis` response (`page.waitForResponse`). The grid's tiles equal its `data`, in order: name, `figure.text` and units (or the rows), and `setting`. The three `OcuZzKpi*` tiles have spans 3, 2 and 1.
    3. One press on a tile's "Definition" shows the API's three texts. The control is at least 44 by 44, and a second press closes it.
    4. Light and dark (`page.emulateMedia({colorScheme})`): contrast of 4.5 or more for every text in the grid, computed as in the gallery spec.
    5. A `page.route` that delays `/v1/kpis` shows exactly one `ocu-progress-line` in the slot and no tile. A route that answers 500 once shows the failure notice. "Try again" sends exactly one more `GET /v1/kpis`, no other API call except status polls, and the tiles return.
    6. With a definition open and the page scrolled, `Moved()` in the session makes one more `GET /v1/kpis` within 10 s. `window.scrollY` is unchanged (±1) and the definition is still open.
  - No page error or console error, except the routed 500.
- `ci/install-tier/screen.sh` -- After the reload checks and before `down`:
  - run `OCD_SCREEN_STACK="$sname" OCD_SCREEN_URL="$surl..."`, with `/ocudocket/` and the account, then `node_modules/.bin/playwright test browser/kpi-tiles.spec.ts` in `$checkout_web`;
  - pass only on rc 0 with no `skipped`; a missing Playwright is a FAIL;
  - scrub the password from shown output as `default.sh` does;
  - document the step in the header. -- AD-22: the browser test runs on merge, in the job that has Chromium.
- `ci/tests/web.test.sh` -- Lines 168-169: the test area is `area1`, so match `routesOf(area1, routes1)`, `slotsOf('zz-test-area', area1)` and `guideOf(area1, guide1)`. Lines 193-194: add `ocu-kpi-harness` and the harness part's selector to the "stays out" grep. -- A shared surface (Rule 19).

**Acceptance Criteria:**
- Given the home view with step 1 on and the test KPIs loaded on a throwaway stack, when it loads, then the "Warehouse KPIs" heading and one grid fill the KPI slot. The tiles equal the page's own `GET /v1/kpis` answer, served through the U-54 path, in order and text for text. The three fixture tiles span 3, 2 and 1 columns. (`web/browser/kpi-tiles.spec.ts`; this is the Integration AC.)
- Given the 7-tile and 8-tile plans in the gallery, when the grid is laid out at 1024 px, then its column starts and spans follow the span rule, no cell is empty, and every row is as tall as its tallest tile. This holds with a definition open and with a wrapping clock-time part. (`web/components/kpi-tiles.spec.ts`)
- Given a `kpi-tile`, when it renders, then it shows the muted name, the figure with its unit words on one line (or its rows of name, value and count), the muted setting line when served, and "Definition" at label size. Every string is an API or catalog string, shown as given. (`kpi.spec.ts`)
- Given `changed` set by a caller, when it is true, then the figure has the changed look and the neutral "Changed" pill, with only the pill under reduced motion. When it is false, nothing of it remains. (`kpi.spec.ts`; the look in `kpi-tiles` gallery spec.)
- Given the grid's place, when `listKpis` is pending, fails, or the state version moves, then one progress line stands in for the grid, the failure notice's "Try again" reloads the grid only, and a refetch updates the tiles in place without moving the reader or closing an open definition. (`kpi.spec.ts` and the browser spec)
- Given a tile's "Definition", when it is pressed, then the `kpi-definition` opens in place under it and grows the row, with the name and the three terms beside their text, or stacked in a one-column tile. The same control closes it, and none is open on arrival. (all three test files)
- Given step 1 off, or a KPI that is not loaded, when the home view shows, then no KPI slot and no tile for it is present. Nothing is disabled and no space is left. "Definition" is at least 44 by 44, and both color modes meet AA contrast. (browser and gallery specs)

### Review Findings

Code review 2026-12-04 (full-opus: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). Fields: severity | fix-risk | footprint | spec-status.

- [x] [Review][Patch] `kpi.spec.ts` pins catalog wording that is not marked Fixed, against AD-22 ("a test names a state, not its sentence, except for wording marked Fixed") and the Catalogs convention. It compares with `strings[...]` and `fill(...)` instead and keeps the API texts literal. high (Rule 6) | low: test-only | in-story | clear [web/src/app/kpi/kpi.spec.ts:179]
- [x] [Review][Patch] `web.test.sh` hard-codes the test area as `area1`. An area folder that Epics 3, 6 or 18 add shifts the index at merge. The alias is now read from `areas.ts`. med | low | in-story | clear [ci/tests/web.test.sh:169]
- [x] [Review][Patch] The fixture `Load()` runs inside a test under the 120 s limit, while its session may take 240 s. The loading test is now given 300 s. med | low | in-story | clear [web/browser/kpi-tiles.spec.ts:prepare]
- [x] [Review][Patch] Cleanup unloads the fixture even when it was there before the run, and nothing reads the put-back state. `beforeAll` now records whether the fixture is present, `afterAll` unloads only what the run added, and the step list and the fixture's presence are read back and compared. med | low | in-story | clear [web/browser/kpi-tiles.spec.ts:afterAll]
- [x] [Review][Patch] Browser test 1 checks "no KPI slot" before the slot could have appeared. It now waits for the page's network to settle first. med | low | in-story | clear [web/browser/kpi-tiles.spec.ts:test 1]
- [x] [Review][Patch] The browser contrast tests measure before the opened definitions render. They now wait for one definition per tile. med | low | in-story | clear [web/browser/kpi-tiles.spec.ts:contrast]
- [x] [Review][Patch] Nothing pinned "the figure with its unit words on one line" (AC3), because jsdom applies no stylesheet. A gallery test now checks it in Chromium. med | low | in-story | clear [web/components/kpi-tiles.spec.ts]
- [x] [Review][Patch] Rule 2: `placesOf` in `web/browser/kpi-tiles.spec.ts` repeats the column math of `cells` in `web/components/kpi-tiles.spec.ts`. Both now use `cells` from `web/components/stub.ts`. med | low | in-story | clear [web/components/stub.ts]
- [x] [Review][Patch] `expect.poll` for the first `/v1/kpis` answer had the 5 s default. It now has 30 s. low | low | in-story | clear [web/browser/kpi-tiles.spec.ts:test 2, 3]
- [x] [Review][Patch] The exact spans 3, 2 and 1 are asserted only while the test KPIs are served alone, and `screen.sh`'s PASS line claimed them unconditionally. The line now says what the spec checks, and the spec notes a skipped exact check. low | low | in-story | clear [ci/install-tier/screen.sh:223]
- [x] [Review][Patch] The gallery heading test compared with `.narrow`, which is not displayed at 1024 px, so that assertion could not fail. The line is removed; the margin check stays. low | low | in-story | clear [web/components/kpi-tiles.spec.ts:heading]
- [x] [Review][Patch] Rule 19: AC4's reduced-motion clause, AC7's 44 px clause and AC7's step-1-off clause had no demonstrated mutation. The three are run and recorded under Verification. low | low | in-story | clear [spec Verification]
- [x] [Review][Patch] The grid's stale-answer guard for a rejected load was untested. A test now covers it. low | low | in-story | clear [web/src/app/kpi/kpi.spec.ts]
- [x] [Review][Patch] `KPI_CHANGED` did not say how a provider shows the fill again for an id already in the set (Epic 11's record). The token's doc now says it. low | low | in-story | clear [web/src/app/kpi/kpi-hooks.ts:3]
- [x] [Review][Patch] The screen lint has no rule against formatting a number (AD-15; recommended by QA, lead's ask). It now has one for templates and `.ts` files, with tests. low | low | footprint extension `web/tools/lint-screen.mjs`, `web/tools/checks.test.mjs` | clear [web/tools/lint-screen.mjs]
- [x] [Review][Patch] No test pinned the default type size of `ocu-in-place`'s new `linkType` input, which the spec's Shared surfaces claim. The shared-components spec now checks it. low | low | footprint extension `web/components/shared-components.spec.ts` | clear [web/components/shared-components.spec.ts:571]
- [x] [Review][Defer] `install-probes` has little room left under its cap. It took 17m46s and 17m40s of its 20 minutes in the last two CI runs (runs 47256506112 and 47199467924), and `--screen` now also runs the KPI browser spec. Measured on stack `k42r`: the spec takes 12.8 s and the fixture load 0.38 s, so this story adds seconds (inference: under a minute on a hosted runner). The cap is raised in `.github/workflows/ci.yml`, which DW-121 already plans. low | low | out-of-footprint | clear [ci/install-tier/screen.sh:212] — deferred: occurrence on DW-121 (owner 30-3)
- [x] [Review][Defer] The changed look (`.kpi-tile-changed` and its keyframes) lives in the KPI area, while DESIGN has `decision-count-changed` extend it. The story that builds the decision count would copy it or edit this folder. low | med | in-epic | spec-bound location [web/src/app/kpi/kpi-tile.component.css:33] — deferred: DW-144 wontfix-accepted, reopen_if the decision-count story copies `.kpi-tile-changed` instead of moving the fade to `web/src/app/shell/`

Rejected:
- `low` Blind: the gate test follows direct imports only, and the browser spec now imports `components/stub.ts` and `grid-spans.ts`. Neither imports `src/generated`, so this is a gap, not a defect. Such an import would fail loudly in `default.sh`'s browser run, and the fix (a gate that follows imports) is outside the story.
- `low` Blind and Acceptance: Auto Run Result, residual risks and Design Notes describe the browser spec as it was before QA. The fix is to edit the spec under review.
- `low` Blind: the `kpis.test.sh` Verification command and its "proves ... as it found them" claim. The fix is a spec edit, and the restore is now read back in `afterAll` (patch above).
- `false` Edge: `$&` in a count text breaks the test's `fill`. Count and total texts are integer counts of lots, so they never hold `$`.
- `low` Edge: a `KPI_TILE_PARTS` component without a `kpi` input throws NG0303. The token documents the input, and a part that breaks it fails loudly in its own story's tests.
- `low` Edge: empty `units` beside a value add a second 8 px gap before the pill. No KPI serves empty unit words, and the fix adds a branch.
- `low` Edge: `OCD_ROOT`, `OCD_SCREEN_STACK` or a URL without its slash, set wrongly in a caller's shell. No CI path sets them so, and each fails loudly. Other browser specs share the pattern.
- `low` Acceptance: AD-2 shared lists (`main.ts` harness choice, the `web.test.sh` "stays out" names, `screen.sh` naming one spec). Spec-bound: Tasks direct all three, and they follow Epic 1's install-tier and harness pattern.
- `low` Acceptance: a failed refetch drops the tiles and closes open definitions. Spec-bound: the matrix rows "Fails" and "Version moves" put the failure notice in place of the grid.
- `low` Acceptance: the grid's `overflow: hidden`. It clips only the rounded corners; tile text wraps, and the gallery checks that the last row's focus ring is whole. No focusable part exists at a tile edge.
- `low` Reviewer (Rule 2): `kpi-harness.ts` repeats `frame-harness.ts`'s bootstrap shape. The spec names the pattern, and a shared helper for two test-only callers is new complexity.

## Spec Change Log

## Review Triage Log

### 2026-12-03 -- Review pass
- verdicts: 37 findings -- high 0, medium 9, low 26, false 1, maybe-false 1
- findings:
    - `[medium]` `[patch]` Blind: `expect(clock.locator('.value')).toBeVisible()` without `await` (`kpi-tiles.spec.ts` gallery) -- real: the matcher returned an unawaited promise; patched with `await`.
    - `[medium]` `[patch]` Blind: the definition-placement assertion in `kpi.spec.ts` compared the sibling with itself when null -- real: always true for the only child of the region; replaced with a containment and document-order check, mutation line added.
    - `[low]` `[patch]` Blind: the gallery test "a tile with no value ..." promised an empty-answer check in Chromium that it does not make -- real but cosmetic: the empty answer is covered in `kpi.spec.ts`; the title now says only what it checks.
    - `[medium]` `[patch]` Blind: `session()` results of `writeSteps`, `Moved()` and the `afterAll` restore were not checked -- real: a failed call would leave the stack changed with a green run; every call now goes through `acknowledged()`, which throws unless the session printed its acknowledgement.
    - `[low]` `[reject]` Blind: `watchProblems` is exported by both `components/stub.ts` and `browser/watch.ts` with different signatures -- not worth fixing: the two serve different harnesses, nothing imports the wrong one today, and a rename or merge is more than a direct correction.
    - `[low]` `[reject]` Blind: `contrastOf` does not blend translucent fills and falls back to white -- not worth fixing: the highlight is measured after its fade, the stated limit does not hide a defect the AC asks for, and a blend is new complexity.
    - `[low]` `[reject]` Blind: literals (`10rem`, `24px`, "Warehouse KPIs") in CSS and specs -- not worth fixing: sizes are rem as the spec asks, and the literal test strings are the pins that catch a wrong catalog value.
    - `[low]` `[reject]` Blind: `web.test.sh` hard-codes `area1` -- spec-bound: Tasks name `area1` for this file.
    - `[low]` `[reject]` Blind: `screen.sh` pass condition is rc 0, file name and no "skipped" -- spec-bound: Tasks name exactly this condition.
    - `[low]` `[reject]` Blind: browser step 2 asserts fixed spans 3, 2, 1 against the stack's whole answer -- spec-bound: AC1 names the spans for the fixture on the throwaway stack, and the spec records that another KPI beside them would change them.
    - `[low]` `[reject]` Blind: no direct test of the `type` and `linkType` inputs -- the label variant is pinned by the "Definition" button classes in `kpi.spec.ts` and the `link-standalone` mutation; the default look stays pinned by the unchanged shared-components spec.
    - `[medium]` `[patch]` Edge: same unawaited `toBeVisible` -- duplicate of the Blind finding; patched once.
    - `[medium]` `[patch]` Edge: same tautological sibling assertion -- duplicate; patched once.
    - `[medium]` `[patch]` Edge: the session ack of the restore and fixture calls is unchecked -- same root cause as the Blind session finding; patched once.
    - `[low]` `[reject]` Edge: original `$Data` of 10 (valueless node with descendants) would be restored as an empty value -- `^OcuDocket.Config("steps")` is a leaf in every shipped path; unlikely and a guard adds branches.
    - `[low]` `[patch]` Edge: an unhandled rejection in the `response` listener when a reload drops the body -- a reload during the pending/failure test can drop a body; the read is now in a try/catch (two lines).
    - `[low]` `[reject]` Edge: fixed `[3,2,1]` spans on a stack that serves other KPIs -- duplicate of the spec-bound Blind finding.
    - `[low]` `[reject]` Edge: `rows: []` makes a wide tile with no rows and no figure -- spec-bound: the Decided-in-stage rule is "rows stand in place of the figure line", and the API serves `rows` only for a declared dimension; a dimension with no members is shown empty, not replaced.
    - `[false]` `[reject]` Edge: two KPIs with one id break `track kpi.id` -- the API serves one answer per declaration id (KPI names are unique per class), so the case is not reachable.
    - `[low]` `[reject]` Edge: an unbreakable long string is clipped by the grid's `overflow: hidden` -- the grid clips only for its rounded corners; text in tiles wraps under the spec's no-nowrap rule and the clip needs an unbroken string the catalog and API do not serve.
    - `[low]` `[reject]` Edge: windows narrower than 1024 px are squeezed -- out of intent: the layout is designed for 1024 px and wider.
    - `[maybe-false]` `[reject]` Edge: the gallery highlight check could be flaky on a slow runner -- the check reads the fill at once and ran green in every pass; if it flakes, pausing the animation settles it. Low if true.
    - `[low]` `[reject]` Edge: the `screen.sh` "skipped" text match is loose -- spec-bound, as above.
    - `[low]` `[reject]` Edge: `sed` scrub of the password with special characters -- the same scrub `default.sh` uses; the account password is fixed and has none.
    - `[medium]` `[patch]` VGap: the placement assertion cannot fail -- duplicate of the Blind finding; patched once.
    - `[medium]` `[patch]` VGap: unawaited `expect` cannot fail -- duplicate; patched once.
    - `[medium]` `[patch]` VGap: browser tests 3 to 7 rely on test 2's step list and fixture and on run order -- real, and the spec says each test creates its state: a shared `prepare()` now sets the steps and loads the fixture once per file run; the spec ran green in order and one test alone (`-g "state change"`) on a fresh stack passed.
    - `[low]` `[reject]` VGap: test 1 may assert absence before the status call answered; fixed sleeps stand in for ready signals on absence checks -- test 2 is the positive twin on the same sign-in, and an absence window is the only way to observe "no more calls"; a longer window adds time for no new evidence.
    - `[low]` `[reject]` VGap: several behaviors have no `mutation:` line of their own (pending line, stale guard, empty answer, failed refetch, fade, catalog keys) -- Rule 19 asks one demonstrated mutation per AC; each AC has one in the list, and the list is complete for the planned mutants.
    - `[low]` `[reject]` VGap: the `screen.sh` pass condition has no test of its own -- it ran in this pass (`--screen` green with the KPI row) and the condition is the one Tasks name.
    - `[low]` `[reject]` VGap: `calls.kpis` is recorded and never asserted -- dead field, harmless; not worth a change.
    - `[low]` `[reject]` VGap: `kpi.spec.ts` compares rendered text with the generated `strings` -- the literal pins ("Warehouse KPIs", "Definition", the term labels, "(287 of 304)") stand beside it, so a wrong catalog value still fails.
    - `[low]` `[reject]` Intent: most behavior is proven on stubbed surfaces; the stack spec checks the real answer -- by design: Tasks split the proof into Vitest, the gallery and the stack spec, and the AC that needs the real endpoint is the stack spec.
    - `[low]` `[reject]` Intent: a failed refetch replaces the tiles with the notice, so an open definition is lost -- spec-bound: the matrix row says a failed refetch shows the failure notice.
    - `[low]` `[reject]` Intent: `ocu-clock-time` is composed only by the test part, `changed` is set by no production code -- spec-bound: the hooks are the seams Epic 11 and Story 7.4 fill; the ruling is in Design Notes.
    - `[low]` `[reject]` Intent: contrast is measured after the highlight fades, and only at 1024 px -- the AC asks for contrast of text at rest in both modes and for 1024 px and wider; the highlight is a 2 s transient.
    - `[low]` `[reject]` Intent: no shell spec for the new `type` and `linkType` inputs -- see the Blind finding on the same point.

## Design Notes

**Governing ADs:**
- AD-2: a screen area is a folder with `area.ts`, found by the generator.
- AD-4: the tile reads the product's KPI value through the API, and the screen compares no figures.
- AD-14: the generated client only, the envelope, the shell's refetch in place, and an absent feature is absent.
- AD-15: no formatting on the screen; strings come from the catalogs.
- AD-18: Angular and the CDK, hand-built `ocu-` components, 1024 px and wider, light and dark from the device, native controls with the focus ring.
- AD-21: the definition text lives in the catalog, and the API serves it.
- AD-22: tier 1 Vitest and gallery Chromium; the browser test in Chromium on a stack, by area, on merge.
- AD-23: the owners, `ci/stack.sh`, the contended paths.
- Conventions: "Screen", "Screen build and serving", "Screen look", "Shared screen components", "App frame", "Catalogs", "Stacks", and, consumed as served, "KPI read path" and "Shares from raw KPIs" (U-54).
- No AC contradicts an AD, and no contract change is needed.

**Decided in-stage:**
- **A tile is "declared wide" by having `rows`.** `rows` is served exactly when the KPI declaration declares a dimension (4.1 `Answer`), so the declaration declares the width.
  - The contract has no width field, and adding one is a contended `contract/**` edit.
  - For every planned tile this gives the UX's outcome: the on-time tile, the only multi-value tile (Story 5.1, mockup `key-home.html` section 2), spans two. Revenue by basket shows its baskets in its definition, not as rows.
  - Reversible: one line in the grid.
- **Rows stand in place of the figure line.** In the mockup and in the UX table of tile words, the on-time tile's six rows are its figure, with no total above them.
- **A figure with an empty `value`** (4.1's no-value share, U-57) shows its text alone, in body, without unit words. Otherwise it would read "No share: the total is 0. of the lots". No new text.
- **`data: []` renders nothing**, not even the heading: the absence rule (UX-DR118). While loading and on failure the heading shows with the progress line or notice in the grid's place, as the AC states.
- **Loading text:** `shell.in-place.loading` ("Loading…"), already shipped. The UX gives no grid-specific wording, so no new public text.
- **"Definition" reads the same open and closed.** `aria-expanded` carries the state, and the UX gives no "close" wording.
- **The counts template** `({count} of {total})` is the UX's own row form ("94.4% (287 of 304)"). It is filled with the API's figure texts by the shell's `fill`, so nothing is formatted on the screen.
- **Hooks for later epics** (`kpi-hooks.ts`): `KPI_CHANGED` (KPI ids) and `KPI_TILE_PARTS` (a component per KPI id). Each is a root `InjectionToken` with an empty default.
  - They are what makes "Epic 11 sets this state … with no edit to this epic's files" possible. They are also the path the AC's clock-time fields take into a tile in the gallery test.
  - Where Epic 11 and Story 7.4 provide them (their own root providers, or an area-generator field) is their choice. This story fixes only the tokens' shape.
- **The browser test's home:** the spec loads its own fixture through `ci/stack.sh session` (the `reset.spec.ts` precedent), so it is self-contained.
  - It runs in `ci/install-tier/screen.sh`, the on-merge job that has Chromium and a `ci/stack.sh` stack.
  - Not in `ci/tier2/`: CI's tier 2 job installs no Chromium, and a `ci/tier2` browser script would turn main's CI red. `.github/workflows/**` is not edited.
  - In `default.sh`'s run of every browser spec it is skipped, because no stack is named. `screen.sh` requires it to run, unskipped.
- **The layout rules for 7 and 8 tiles** are proven in the gallery with stubbed answers. The real stack serves only the fixture's three tiles, which the browser test checks for spans 3, 2 and 1.
- **The grid's states** (implemented): only the first load shows the progress line. A later load keeps the tiles, with no line. A failed load, the first or a later one, replaces the grid with the failure notice, and "Try again" keeps the notice until the call answers, then shows the grid. The failure notice drops the open definitions with the tiles; they come back closed.
- **Changed on a multi-value tile:** each row value takes the highlight and each row has its own neutral "Changed" pill after its value. A tile with a figure line has one pill after its units, or after its figure text when there are no unit words.
- **The open definition reads the tile's `definition`** (the KPI the grid holds), not the value the in-place control loaded, so a refetch that changes a definition text shows in an open definition. The in-place `load` still resolves with it.
- **The definition control keeps room for its focus ring:** the grid clips to its rounded corners and the tile's bottom padding is 4 px, which is less than the ring (3 px wide, 2 px out). The control has a 2 px bottom margin (`spacing.2`), and the gallery spec checks that the ring of the last row is not cut. The tile's own padding stays DESIGN's 16, 20 and 4.
- **One shared stub module for the gallery specs:** `web/components/stub.ts` holds the DESIGN tokens, the stubbed instance (sign-in file, status call, stored session), the page-problem watcher, `box`, `style` and `contrastOf`. `frame.spec.ts` now uses it, and so does the browser spec for `box` and `contrastOf` (Rule 2). The harness choice in `main.ts` is remembered under the tab key `ocudocket.harness` with the value `frame` or `kpi`.
- **Verification command `kpis.test.sh`:** `OCD_TIER_ROOT` is the worktree root, not the release tree `D`. A stack's project name comes from the folder that holds the `ci/stack.sh` that runs, so `D`'s copy looks for another project than the one `ci/stack.sh up --name k42 --from "$D"` made from the worktree.
- **Browser spec:** the three test KPIs are asserted for spans 3, 2 and 1 by layout (the tile widths against the grid's columns), and the other tiles of the answer, if any, are checked text for text. A real KPI beside them would change the spans, which the spec's AC states for the fixture alone. The spec's tests run in serial order and each signs in on its own page.

**For the lead (veto window):** the seven new catalog strings are public text. Six are the UX's words verbatim: "Warehouse KPIs", "Definition", "Changed", and the three term labels. The seventh is the UX's row form "({count} of {total})". None is new wording.

**Extend, don't copy:**
- `ocu-figure-link` and `ocu-in-place` gain a label-size variant, so the tile does not copy them.
- The kpi harness follows `frame-harness.ts`, and `main.ts` chooses between them.
- The gallery spec reuses `frame.spec.ts`'s stubs, or moves them into `web/components/stub.ts`.
- The browser spec follows `reset.spec.ts` (an environment-gated skip, `execFile`, `runCi`).
- The refetch follows the frame harness's `TestViewComponent` effect.
- `ci/tier2/kpis.test.sh`'s step handling is mirrored in TypeScript, because the spec cannot source bash. The two are about 10 lines each.

**Consumes:**
- `GET /v1/kpis` (Story 4.1), through `ShellApi.listKpis`.
- The shell's `Frame`, `HomeComponent` slots, `ocu-in-place`, `ocu-figure-link`, `ocu-progress-line`, `ocu-failure-notice`, `ocu-status-pill` and `ocu-clock-time`.
- `KpiFixture` and `Store.State.Moved()` (tests only).

**Consumed-by:**
- 4.3 and 5.2: `ocu-kpi-definition` under task-check rows; the UX has the on-time definition open on arrival in task check 1.
- 8.4: "Definition" links in task check 4.
- 5.1, 7.4 and 8.x: their KPI declarations become tiles with no screen edit. A multi-value KPI is wide.
- 7.4: `KPI_TILE_PARTS` for the humidity fields.
- 11.4: `KPI_CHANGED` for the changed-figure record.

**Integration AC:** the first AC. The consumer, the home view's KPI slot, reads `GET /v1/kpis` from a real instance, and the browser sees the served names and figures, text for text.

**Ledger inbox:** none.

**Footprint extensions** (none contended): `src/OcuDocket/Text/Kpis.cls`, `web/src/app/shell/figure-link.component.{ts,html}`, `web/src/app/shell/in-place.component.{ts,html}`, `web/src/app/shell/gallery/main.ts`, `web/components/kpi-tiles.spec.ts` (and `web/components/stub.ts` with `frame.spec.ts` if the stubs are shared), `web/browser/kpi-tiles.spec.ts`, `ci/install-tier/screen.sh`, `ci/tests/web.test.sh`.

## Verification

Run from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-4` with `export TMPDIR=<the stage's session scratchpad>`. Make temporary folders with `mktemp` under it and never delete them (Rule 22). Each command is its own foreground call with `timeout: 600000`. A call the harness moves to the background is waited for, never started twice. Once per machine: `(cd web && npx playwright install chromium)`. Slot C is not used. Every runtime check runs on the throwaway stack `k42`, which this session starts and takes down.

The release tree `D` holds uncommitted work through a temporary index: `idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-42-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"`.

**Commands:**
- (loop) `cd web && npm test > "$TMPDIR/web-unit.log" 2>&1; echo rc=$?` -- expected: rc=0; `kpi.spec.ts` runs with all its tests, and the shell specs stay green.
- (loop) `cd web && npm run lint && cd .. && python3 -I ci/catalogs.py check && bash ci/static-checks.sh` -- expected: green.
- (loop) `cd web && npm run gallery > "$TMPDIR/gallery.log" 2>&1; echo rc=$?` -- expected: rc=0; `components/kpi-tiles.spec.ts` passes in light and dark, and `frame.spec.ts` and `shared-components.spec.ts` stay green.
- (loop) Build `D` as above, then `bash ci/stack.sh up --name k42 --from "$D" > "$TMPDIR/k42.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `port=$(bash ci/stack.sh info --name k42 | sed -n 's/^port=//p'); cd web && OCD_SCREEN_STACK=k42 OCD_SCREEN_URL="http://127.0.0.1:$port/ocudocket/" OCD_SCREEN_USER=sam OCD_SCREEN_PASSWORD=ocudocket node_modules/.bin/playwright test browser/kpi-tiles.spec.ts > "$TMPDIR/k42-browser.log" 2>&1; echo rc=$?` -- expected: rc=0, every test passed and none skipped.
- (loop) `eval "$(bash ci/stack.sh info --name k42 | grep -E '^url=')"; OCD_TIER_STACK=k42 OCD_TIER_URL="$url" OCD_TIER_ROOT="$D" bash ci/tier2/kpis.test.sh` -- expected: `kpis_fails=0`. This runs after the browser spec on the same stack, which proves the spec left the fixture and steps as it found them.
- (loop) One call per class, `OcuDocket.Test.Text.CatalogTest` then `OcuDocket.Test.Api.KpiAreaTest`: `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")\n' | bash ci/stack.sh session --name k42 SC` -- expected: all pass, with a count equal to the class's `Test` methods.
- (loop) `bash ci/stack.sh down --name k42` -- expected: `ci/stack.sh ls` no longer lists it.
- (once) `cd web && node_modules/.bin/playwright test browser/kpi-tiles.spec.ts; echo rc=$?` with no `OCD_SCREEN_STACK` -- expected: rc=0, every test skipped (as `default.sh` will see it).
- (once) `bash ci/tests/web.test.sh > "$TMPDIR/web-tier1.log" 2>&1; echo rc=$?` -- expected: rc=0, including "the test-only area's route, slot and guide step are in areas.ts" (as `area1`) and both "stays out" rows.
- (once) A fresh `D2` built like `D` (its own folder name), then `bash ci/install-tier.sh --tree "$D2" --screen > "$TMPDIR/it-screen.log" 2>&1; echo rc=$?` -- expected: rc=0; the log holds the passing KPI tiles browser row, not skipped.
- (once) The other `ci/tests/*.test.sh` files (all but `web.test.sh`), in two halves, one call each -- expected: green.

Each pinning test records its `mutation:` line here when it is written (Rule 19). The planned mutants:
- `gridSpans` without the end-of-row widening → the span tests and the gallery layout go red.
- Wide detection returning false → the fixture spans in the browser spec and the 8-tile plan go red.
- The tile dropping `units` → `kpi.spec.ts` text test.
- `changed` ignored → `kpi.spec.ts` changed test.
- The failure notice's `read` bound to `frame.refresh` → "Try again reloads the grid only" (`kpi.spec.ts` and the browser spec).
- The effect not reading `version()` → the refetch tests.
- `stacked` inverted → the gallery definition test.
- `area.feature` set to `kpi` → the area test and browser step 2.
- The label link without `link-standalone` → the 44-px checks.
- The name colored `--color-line` → the gallery colors and contrast.

mutation: (Rule 19, each applied, observed red, and reverted; the tree was byte-identical after each)
- `gridSpans` without the end-of-row widening -> `kpi.spec.ts` (4 tests: the four plans, the all-wide plans, the 256-plan sweep, the grid's spans) and the gallery spec (the plans of 7 and 8, the open definition, the clock part, the no-value tile).
- Wide detection returning false -> `kpi.spec.ts` (the grid's spans, the rows tile spans two) and `browser/kpi-tiles.spec.ts` step 2 (the fixture spans).
- The tile dropping `units` -> `kpi.spec.ts` (the plain tile, the share and amount tiles, the refetch, the changed look).
- `changed` ignored -> `kpi.spec.ts` (the changed look, the row values).
- The failure notice's `read` bound to `frame.refresh` -> `kpi.spec.ts` ("Try again" calls `listKpis` once) and `browser/kpi-tiles.spec.ts` step 5.
- The effect not reading `version()` -> `kpi.spec.ts` (the refetch, the failed refetch, the stale answer).
- `stacked` inverted -> the gallery spec (the definition in a one-column and in a wide tile).
- `area.feature` set to `kpi` -> `kpi.spec.ts` (the area, the home slot) and `browser/kpi-tiles.spec.ts` step 2.
- The label link without `link-standalone` -> `kpi.spec.ts` (the "Definition" button) and `shared-components.spec.ts` (the figure link).
- The name colored `--color-line` -> the gallery spec (the computed colors and the contrast of every text).
- The in-place region rendered before its link (patched placement assertion) -> `kpi.spec.ts` "opens the definition in place under the link"; reverted byte-identical.

QA pass (Rule 19):
- (QA) `web/src/app/kpi/kpi.spec.ts`: added "shows the served text byte for byte where a number formatter would change it" (AD-15, the tile formats no number): served texts "1,234.50", "52.6", "7.10", "2000" and "3,000.0" that rounding or grouping their `value` would change.
- mutation: (QA) the figure shows `Number(figure.value).toFixed(1)` in place of `figure.text` -> `kpi.spec.ts` the new verbatim test and four older text tests (plain tile, share and amount, refetch, changed look); reverted, tree byte-identical.
- mutation: (QA) a row value shows `Number(row.value.value).toFixed(1)` -> the new verbatim test, "sets a KPI with rows", "highlight on each row value"; reverted.
- mutation: (QA) the counts show `Number(count.value).toFixed(1)` and `Number(total.value).toFixed(1)` -> the new verbatim test and "sets a KPI with rows"; reverted.
- (QA) `web/browser/kpi-tiles.spec.ts` hardened (Rule 19 hermeticity): step 2's spans are now scoped to what the test owns. The whole grid must equal `gridSpans` of the page's own `rows` flags, every laid-out row of three cells must be full (read from the boxes, so it does not lean on the rule), the two fixture tiles with rows must span 2 or more, and the exact 3, 2, 1 is asserted only while every served KPI is a fixture KPI. A real KPI beside the fixture no longer breaks it.
- mutation: (QA) the expected spans computed with every tile narrow (`data.map(() => false)`) -> `browser/kpi-tiles.spec.ts` step 2 red on a throwaway stack; restored from a copy, `git status --short` unchanged.
- Each of the seven browser tests also passed alone on a fresh stack (`--grep` and `file:line`, the fixture left loaded by the previous run and put back by `afterAll`), and the full spec passed in order (7 of 7).
- Lead's lint gap: `web/tools/lint-screen.mjs` has no rule against number formatting (`toFixed`, `Intl.NumberFormat`, `DecimalPipe`, `PercentPipe`, `CurrencyPipe`, `Math.round`); the new test is the only guard. Recommended for the shared tool's owner; not edited here. Code review added the rule, with its tests (below).

Code review pass (Rule 19; each mutation applied, observed red, reverted, and the file checked unchanged with `git status --short` or `cmp`):
- mutation: (CR) the catalog key of "Definition" swapped for `kpis.tile.changed` in `kpi-tile.component.html` -> `kpi.spec.ts` 6 tests red (the texts now compare with `strings[...]`, AD-22); the tile without its unit words -> 5 tests red, as before the change.
- mutation: (CR) the grid's `catch` sets `failed` without the request guard -> `kpi.spec.ts` "drops the failure of a load that a later load has overtaken" red.
- mutation: (CR) `.figure-line` laid out as a column -> gallery "the figure and its unit words stand on one line" red in light and dark (AC3).
- mutation: (CR) the highlight fill set outside the keyframes on `.kpi-tile-changed` -> gallery "with reduced motion the changed figure has no fill at all" red in light and dark (AC4, reduced motion).
- mutation: (CR) `link-standalone` dropped from `figure-link.component.html` -> gallery "every Definition control is at least 44 by 44" red in light and dark, height 20 against 44 (AC7, 44 px).
- mutation: (CR) browser test 1 sets steps "0 1" in place of "0", so the status lists `kpis` -> `browser/kpi-tiles.spec.ts` test 1 red on stack `k42r` (`ocu-kpi-grid` count 1, expected 0), now that it waits for the network to settle (AC7, step 1 off).
- mutation: (CR) `ocu-in-place`'s `linkType` defaulting to `label` -> `shared-components.spec.ts` "keeps the body-strong type" red in light and dark.
- mutation: (CR) a `toFixed(` in `kpi-tile.component.html` -> `npm run lint` fails with "a number formatted in a template" (the new AD-15 lint rule).
- (CR) Stack `k42r` (started and taken down by the review; `ci/stack.sh ls` empty): `browser/kpi-tiles.spec.ts` 7 of 7 passed in 12.8 s. Run alone, the dark contrast test passed. With the fixture loaded before the run, the run left it loaded and the steps at "0". With no `OCD_SCREEN_STACK` all 7 were skipped, rc 0. The fixture's `Load()` took 0.38 s.
- (CR) `npm test` 210 Vitest and 208 node tests green; `npm run gallery` 106 passed; `npm run lint`, `ci/catalogs.py check`, `ci/static-checks.sh` and `ci/tests/web.test.sh` (28 PASS) green.

Shared surfaces:
- the generated `areas.ts` order (`ci/tests/web.test.sh` test area, now `area1`);
- the production `homeSlots` list (now with `kpi`; it shows only with the `kpis` feature, so step-0 installs and `browser/frame.spec.ts`'s first view are unchanged);
- the `web/browser/` spec set that `default.sh` runs (the new spec skips there);
- `ocu-figure-link` and `ocu-in-place` inputs (new, defaulted; the gallery spec pins the default look);
- the `kpis` catalog's keys;
- `ci/install-tier/screen.sh`'s checks;
- the stack's `^OcuDocket.Config("steps")` and the KPI fixture (put back by the spec);
- the screen lint's rules (code review: a number formatter in `web/src` is now a finding; `web/src` has none).

Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The home view's `kpis` slot is filled by the new area `web/src/app/kpi/`: the "Warehouse KPIs" heading and one grid of `ocu-kpi-tile`s built from `listKpis` alone, in API order, with a tile that has `rows` spanning two columns (ruled by the lead). "Definition" opens an `ocu-kpi-definition` in place. The grid reloads on `Frame.version()`, keeps tiles, open definitions and scroll position, and shows the progress line and the failure notice in the grid's place. `changed` is an input with a neutral pill, and `KPI_CHANGED` and `KPI_TILE_PARTS` are the hooks for Epic 11 and Story 7.4.

**Files changed.**
- `src/OcuDocket/Text/Kpis.cls`: the seven screen strings and the class doc.
- `web/src/app/shell/figure-link.component.{ts,html}`, `web/src/app/shell/in-place.component.{ts,html}`: a defaulted label-size variant (`type`, `linkType`).
- `web/src/app/kpi/`: `area.ts`, `grid-spans.ts`, `kpi-hooks.ts`, the grid, tile and definition components, `kpi.spec.ts`, and `gallery/` (test-only harness and clock part).
- `web/src/app/shell/gallery/main.ts`: picks `?frame` or `?kpi`.
- `web/components/kpi-tiles.spec.ts` (gallery, light and dark), `web/components/stub.ts` (stubs shared with `frame.spec.ts`, which now uses it).
- `web/browser/kpi-tiles.spec.ts`: the Playwright spec on a stack, skipped without `OCD_SCREEN_STACK`.
- `ci/install-tier/screen.sh`: runs the browser spec on merge. `ci/tests/web.test.sh`: `area1` and the harness "stays out" names.

**Review.** 37 findings from four layers: high 0, medium 9, low 26, false 1, maybe-false 1 (see the Review Triage Log). Patched: the unawaited `toBeVisible`; the tautological placement assertion (now a containment and document-order check, with a mutation line); the unchecked session calls in the browser spec (`acknowledged()`); the browser spec's dependence on test 2's state (`prepare()` in every test that needs the fixture); the unhandled rejection in the response listener; the over-promising gallery test title. Deferred: none. Rejected: 26 findings, each with its reason in the log (spec-bound, duplicate, unreachable or not worth the complexity).

**Follow-up review recommended: true.** Four medium findings were patched, all in test code. The unverified risk is the patched browser spec's `prepare()` and `acknowledged()`: they ran green in order on a fresh stack and for one test alone, but not for every test alone.

**Verification (final pass, after the patches).**
- `npm test`: 208 Vitest and 203 node tests green. `npm run lint`, `ci/catalogs.py check` and `ci/static-checks.sh` green.
- `npm run gallery`: 104 passed.
- Stack `k42` (taken down; `ci/stack.sh ls` shows none): `browser/kpi-tiles.spec.ts` 7 of 7 passed and none skipped, plus one test alone; `ci/tier2/kpis.test.sh` gave `kpis_fails=0`; `CatalogTest` and `KpiAreaTest` all passed.
- Once: the spec with no `OCD_SCREEN_STACK` gives rc 0 with 7 skipped. `ci/tests/web.test.sh` rc 0. `ci/install-tier.sh --tree "$D2" --screen` rc 0 with the KPI tiles row passing. All 28 other `ci/tests/*.test.sh` files rc 0, none with a FAIL line.
- Mutations: the ten planned ones and the placement one, each red and reverted byte-identical.

**Residual risks.**
- The tier-2 command's `OCD_TIER_ROOT="$D"` cannot find `k42`; the worktree root was used (the stack's project name comes from the folder holding `ci/stack.sh`).
- The browser spec expects spans 3, 2 and 1 for the three test KPIs, so a real KPI placed beside them in the grid would change them (named in Design Notes).
- The grid clips to its rounded corners, so the "Definition" control carries a 2 px bottom margin to keep its focus ring whole.

**Footprint extensions (none contended):** `src/OcuDocket/Text/Kpis.cls`, `web/src/app/shell/figure-link.component.{ts,html}`, `web/src/app/shell/in-place.component.{ts,html}`, `web/src/app/shell/gallery/main.ts`, `web/components/kpi-tiles.spec.ts`, `web/components/stub.ts`, `web/components/frame.spec.ts`, `web/browser/kpi-tiles.spec.ts`, `ci/install-tier/screen.sh`, `ci/tests/web.test.sh`.
