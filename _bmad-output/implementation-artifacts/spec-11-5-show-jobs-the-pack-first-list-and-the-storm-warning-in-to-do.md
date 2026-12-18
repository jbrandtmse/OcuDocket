---
title: 'Show jobs, the pack-first list and the storm warning in "To do and watch"'
type: 'feature'
created: '2026-12-06'
status: 'done'
baseline_revision: '0c94b0aae55b4bbeab05ac28f56a2d0f6d35f32c'
baseline_commit: '0c94b0aae55b4bbeab05ac28f56a2d0f6d35f32c'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-11-context.md'
  - '{project-root}/_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/DESIGN.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** The home view has a slot for "To do and watch" (`HOME_SLOT_ORDER.todo`) and nothing fills it. Sam cannot see the job "Remove expired stock", the pack-first list or the storm warning. The shared `ocu-figure-rows` cannot yet serve a job row (DW-339): nothing outside its own link can open it, it always draws its own bordered box, and its table sits right under its link instead of under the row's whole action line.

**Approach:**
- **The strip area.** A new screen area `web/src/app/strip/` (feature `strip`) fills the `todo` slot with `ocu-todo-strip`. It loads `getStrip` through `versionedLoad` and draws the title "To do and watch" over one container. Inside the container: one `ocu-job-row` per job, then one `ocu-warning-row` per warning, all in the API's order. When the call fails, the failure notice stands inside the container.
- **Job rows.** A press on the row or on its "See the lots" link opens the job's rows (`getJobRows`) in place under the action line, through `ocu-figure-rows` with three additive inputs (DW-339). Confirm's place is drawn behind an output seam that Story 11.6 fills. When the rows answer, the row reports `job-rows-open` through Epic 4's `Guide`. The row reads `NEXT_STEP_UID` for the "Next step" marker.
- **Warning rows.** A warning row shows its pills, its title, "Starts", the optional soft goods lines, its source field and its assumption note. Every clock time goes through the shell's one helper.
- **Fixtures and words.** Every state is drawn from fixtures built from `contract/strip.json`'s example. The fixed words come from a new catalog, `OcuDocket.Text.Strip`.

## Boundaries & Constraints

**Always:**
- **Served text unchanged (AD-15).** Show these exactly as served: `title`, `figures`, `sentence`, `failure`, `rows.label`/`rows.hideLabel`, the warning's `title` and `assumption`, and the soft goods `sentence` and each group's `name`, `units.text` and `value.text`. The screen never formats, parses, compares, adds or sorts. Rows come in the API's order. Each clock time (a fact's `at`, the `dataTime`) is shown by `ocu-clock-time`/`formatInstant` after a catalog label. Fixed words come from catalogs through `ocuText`.
- **No relative words.** A warning never says "today", "tomorrow" or "now".
- **Always present.** The strip is always present while `features` lists `strip`. A failure never takes its place. The title and the container stay, and the failure notice stands inside the container. While `strip` is not listed, the slot leaves no element (AD-14).
- **Refetch.** Only the shell refetches, through `versionedLoad`, in place. A refetch moves no focus and no scroll, and it closes no open rows. Open rows load again in place.
- **Confirm (AD-11, AD-19).** Confirm shows only for a job with `confirm: true` while `Frame.changesStopped()` is false. A failed job shows the "Failed" pill in Confirm's place. The pack-first list (`list: true`) and a stopped screen show nothing in its place.
- **Shell edits.** `in-place` and `figure-rows` are edited additively only. With their default inputs they draw exactly what they draw today. Epic 4's `guide/` and `kpi/` files are only imported.
- **Live regions.** Loading uses the shell's `progress-line`, and failures use the shell's `failure-notice`, each as it is. There is no second pattern.

**Never:**
- Write or stub server code. Edit `contract/**`, `src/OcuDocket/Api/Humidity*`, `python/ocudocket_io/weather*`, `data/**sample*` or any other contended path.
- Send `confirmJob`, show progress or a result for Confirm, or add a second changed-figure record. Those are Story 11.6's.
- Add a placeholder for a missing live warning or a missing soft goods block. Show an empty-strip message. Add a disabled control.
- Run tests on the dev slot, or add a run block to `ci/install-tier/screen.sh` (DW-314).

## I/O & Edge-Case Matrix

Fixtures come from `stripAnswers` (see Tasks). Unless a row says otherwise, the strip is `mustShip`, at 1024×768, with `features` listing `decisions` and `strip`.

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Fresh strip | `mustShip` | Below the decision list, never beside it, stand the `h2` "To do and watch" in `type-display` and one container. The `h2` is one `section-gap` below the list and 12 px above the container. The container has a surface background, a line border and `rounded.lg`. It holds, in order: the job row, the list row, the warning row. A 1 px `line` divider sits between rows, and the last row has none | none |
| Job closed | Row `remove-expired-stock__all` | Line one: the neutral "Job" pill in the 116 px kind column, the title "Remove expired stock" in body-strong, and "7 lots · 3,325 units · $19,302.50" in the 372 px figures column. The action line, at least 44 px high: the muted "1 packaging lot is left out.", then the link "See the lots" (`aria-expanded="false"`). On the right, Confirm (`button-secondary`, tone `action`). No chevron | none |
| Open by link | Press "See the lots" | `getJobRows("remove-expired-stock__all")` is called once. The bare rows open under the action line, across the whole row, with a top hairline. They have no border, radius or background of their own. The as-of line comes first, then the table: total "7 lots" first, then seven rows, then "Gift Basket & Wrap Set" last with the "Left out" pill and its note row. The link has `aria-expanded="true"`, and its `aria-controls` names the region. `job-rows-open` is reported once, with `{uid, title}`, after the answer | none |
| Open by row | A press on the title, the figures or the muted sentence | The same as "Open by link". A second press on the row or the link closes the rows. A press on Confirm, or inside the opened table, does not change the open state | none |
| Rows fail | `getJobRows` rejects | The shell's failure notice stands in the region. "Try again" calls `getJobRows` once and nothing else. No `job-rows-open` is reported until the rows answer | none |
| Pack-first list | Row `pack-first-list__all` | The neutral "List" pill, "Pack these lots first this week", "5 lots · 4,457 units · $28,178.00", the muted "This week's need is expected to use 308 of these units." and "See the lots". No Confirm, and nothing in its place. The row opens like a job | none |
| No lot to pack | `emptyList` (figures "0 lots · 0 units · $0.00", sentence null) | The row stays, with its served figures, which read "0 lots". There is no sentence element. The link stays | none |
| Recorded warning | The `mustShip` warning | Kind column, stacked: the warning-tone "Warning" pill with its triangle, then the neutral "recorded" pill. Title: "Storm warning: high humidity for 14 hours, up to 93%.". Directly under the title (at most `rowGap` 8 px below it): "Starts" over the `at` of the fact that carries one, through the clock helper. Then the muted line "Recorded sample", then the field "Recorded" over `dataTime`. In the 348 px note column: `ocu-assumption-note` with the served assumption. No button, no chevron, and no text matching `/\b(today|tomorrow|now)\b/i` | none |
| Live warning | `withLive` | The live row comes first, then the recorded one. The live row has no "recorded" pill, and its source field is "Weather source" over its `dataTime`. There is no "Recorded sample" line | none |
| Live comes and goes | The state version moves, and the answer turns from `mustShip` to `withLive` and back | The live row appears and leaves on the shell's refetch, with no reload of the page. Focus and `scrollY` are unchanged. An open job row stays open, and its rows load again in place | none |
| No live period | `mustShip` | There is no live row and no placeholder: the container holds exactly 3 rows | none |
| Soft goods | `withSoftGoods` | After "Starts" and before the source: "16,823 units of Cookies and Candy worth $91,446.00 are exposed." then "Cookies: 12,783 units, $67,451.00. Candy: 4,040 units, $23,995.00.". Without the block, no element stands in their place | none |
| Failed job | `failedJob` (state `failed`, `rows` null, `failure` served, `sentence` still served) | Line one is unchanged. The action line holds only the served `failure` sentence (in body), in the link's place, and the warning-tone "Failed" pill in Confirm's place. A press on the row opens nothing and calls nothing | none |
| Failed warning | `failedWarning` (state `failed`) | The "Failed" pill (warning tone) stands under the "Warning" and "recorded" pills. "This warning could not be made ready." stands under the title, before "Starts". The start, the source and the note stay | none |
| Strip fails | `getStrip` rejects | The `h2` and the container stay, and the failure notice stands inside the container. "Try again" calls `getStrip` once and nothing else | none |
| Loading | `getStrip` held | The `h2` and the container show at once, with the shell's progress line inside the container. The app is not stable until the first answer or failure (`PendingTasks`) | none |
| Changes stopped | `changesStopped: true` | No job has Confirm, and nothing stands in its place. The rows still open and read | none |
| Next step | Guide on, `NEXT_STEP_UID` = `remove-expired-stock__all` | The guide-tone "Next step" pill stands after the kind pill, before the title, with an 8 px gap. With the guide off, or another uid, there is no marker. A warning row never has one | none |
| Feature absent | `features` without `strip` | There is no `ocu-todo-strip` element and no `getStrip` call | none |
| Narrow | Widths 320, 375, 480, 767 (guide hidden) | `document.scrollingElement.scrollWidth` is at most the viewport width. Below `(width < 48rem)` each row becomes one column: pills, title, figures, the wrapped action line (link and Confirm each at least 44 px), and the note under the body. At 1024 the DESIGN columns hold (job 116 · 1fr · 372; warning 116 · 1fr · 348) | none |
| Defaults unchanged (DW-339) | `figure-rows` and `in-place` with no new input | The output is identical to today's. Every existing spec of 11.2, 11.3 and Epic 1 passes unchanged | none |

</intent-contract>

## Code Map

**Contract (read-only)**
- `contract/strip.json`:
  - `getStrip`, example `fresh-must-ship`: a job with `confirm: true` and `asksFirst: true`; the list with `list: true` and `confirm: false`; the warning, recorded.
  - `getJobRows`, example `expired-stock`: total, 7 rows, then left-out with a note.
  - Schemas `Strip`, `Job` (`rows` is null only when the job failed; `failure` is null unless it failed; `sentence` is nullable) and `ConfirmRequest` (11.6).
- `contract/humidity.json`:
  - `Warning` L167: `source` is `weather-source|recorded-sample`, `dataTime`, `assumption`, optional `softGoods`, and no `failure` field.
  - `Fact` (`at` or `figure`), `SoftGoods` L264, `SoftGoodsGroup` L287.
- `contract/decisions.json`: `RowsLink` (`label`, optional `hideLabel`, `path`), `Rows`, and `ItemFact`.
- `web/src/generated/api.ts:234-244`: `getStrip()`, `confirmJob(uid, body)`, `getJobRows(uid)`. All go through `ShellApi`.

**Shell (extend additively)**
- `shell/area.ts:10`: `HOME_SLOT_ORDER.todo = 30`, between `decisionList` (20) and `kpis` (40). `AreaInfo` is at L39.
  - `shell.spec.ts:248` pins the keys. `decisions.spec.ts:112` filters `homeSlots` by feature, so a new area breaks neither.
- `shell/home.component.ts:28-36`: a slot shows only while `features` lists its feature.
- `shell/versioned-load.ts:20`: loads at start and on each version move. `state`, `value`, `reload`.
- `shell/in-place.component.ts`:
  - `expanded` signal L52; `regionId` L58; `toggled` L90-95; `run` L101-110; `openChange` L49.
  - `.html:1` always draws `ocu-figure-link`.
- `shell/figure-rows.component.{ts,html,css}`:
  - Inputs L67-78, and the `openChange` output.
  - `.html:1` wraps `ocu-in-place`; `.box` L5.
  - `.css:22-27` is the box look; `.as-of` L16.
  - Callers: `decision-detail.component.html:49,54` (they bind no `openChange`).
  - The tier 1 seam test is `shared-components.spec.ts:994`; the `in-place` tests are at L727, L847 and L1077.
- `shell/figure-link.component.ts`: `controls` is required, `expanded` is a `model`, `closedText`/`openText`.
- `shell/next-step.ts:7`: `NEXT_STEP_UID`. Precedent: `decisions/decision-row.component.ts:37` (`marked` = `guideOn && uid`) and `.html:3-5` (the guide-tone pill, `decision-list.pill.next-step`).
- `shell/status-pill.component.ts:5`: tones `neutral|recommended|success|warning|guide`. `warning` always draws `triangle-alert`.
- `shell/clock-time.component.ts`: input `label: StringKey`, `instant`. Muted label over a body-strong value. An invalid instant renders nothing.
- `shell/assumption-note.component.ts`: input `text`, with its own "Assumption note" heading.
- `shell/failure-notice.component.ts`: `read`. `shell/button-secondary.component.ts:6`: `tone: 'neutral'|'action'`, and output `press`.
- `shell/frame.ts:62-68`: `features`, `changesStopped`, `guideOn`, `version`.
- `decisions/decision-list.component.ts:57-72`: the `PendingTasks` hold until the first answer. Its `.css:6-13` gives the container look (`.list`).
- `kpi/kpi-grid.component.css:5-12`: the section title spacing (`section-gap` above, 12 below), import-free precedent.

**Guide (Epic 4, import only)**
- `guide/events.ts:14`: `GUIDE_EVENT.jobRowsOpen = 'job-rows-open'` already exists.
- `guide/guide-state.ts:149`: `Guide.report(event, detail)`. A done step keeps its first record. `GuideDetail` (`steps.ts:13`) is a flat record.
- Precedent: `decisions/decision-view.component.ts:89-95`.
- No Epic 4 file needs an edit. The seam was checked.

**Catalogs**
- Reuse `decision-list.pill.failed` "Failed" and `decision-list.pill.next-step` "Next step" (`src/OcuDocket/Text/DecisionList.cls:19-20`), and `figure-rows.row.left-out`.
- A job's failure sentence is served (`Items.cls:16-17` are its server words).
- Pattern for a new catalog: `src/OcuDocket/Text/FigureRows.cls`, `Press.cls`. Rules: `ci/catalogs.py` (Prefix = one kebab segment; keys start with it). No registration is needed.

**Fixtures and tests**
- `web/tools/contract-examples.mjs`:
  - `exampleOf` L14; `rowsAnswers(decisionsJson, stripJson)` L146 already exposes `jobRows`; `pressAnswers` L193 is the sibling pattern (`structuredClone` per answer).
  - `.d.mts` holds the types.
  - In `.test.mjs`, `documents` (L9) lacks `strip`.
- `decisions/gallery/decisions-harness.ts:26`: slots `decision-count` and `decisions`. `withHome`, `provideGuide`, `NEXT_STEP_UID` via `window.ocuNextStep`, `window.ocuGuide`.
- Gallery specs list `FEATURES` without `strip` (`components/decision-list.spec.ts:39`, `components/decision-detail.spec.ts:42`), so a strip slot added to the harness stays absent there.
- `components/stub.ts`: `newInstance`, `stubInstance`, `watchProblems`, `box`, `style`, `contrastOf`, `designTokens`.
- `browser/decision-list.spec.ts`: `FEATURES` L38 and `openList` L75-116 (fixture routes). `ci/install-tier/screen.sh:286` holds the pass text.
- Unit pattern: `decisions/decisions.spec.ts:28-65` (a stub `Frame` of signals, a stub `ShellApi`, `HOME_SLOTS`, `settle`).
- DESIGN tokens:
  - `spacing.kind-column` 116, `note-column` 348, `touch-min` 44, `section-gap` 36.
  - `job-row.figuresColumn` is 372 px and has no token: use `23.25rem` (lint bans px).
- DESIGN `job-row`/`warning-row` L335-355. Mockup `ocudocket.css:688-719` (`.figure-rows.is-bare` L646). `key-todo-settings.html:141-180`.
- Do not copy the mockup's warning title padding. DESIGN L551 says the start stands directly under the title.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Text/Strip.cls` -- NEW catalog `OcuDocket.Text.Strip`, `Prefix` `strip`, `Step` `2a`. Keys and words (EXPERIENCE's):
  - `strip.title` "To do and watch"
  - `strip.pill.job` "Job"
  - `strip.pill.list` "List"
  - `strip.pill.warning` "Warning"
  - `strip.pill.recorded` "recorded"
  - `strip.job.confirm` "Confirm"
  - `strip.warning.starts` "Starts"
  - `strip.warning.recorded-sample` "Recorded sample"
  - `strip.warning.recorded` "Recorded"
  - `strip.warning.weather-source` "Weather source"
  - `strip.warning.failed` "This warning could not be made ready."
  - `strip.soft-goods.group` "{name}: {units}, {value}."

  These are the strip's fixed words.
- `web/src/app/shell/in-place.component.{ts,html}` -- additive (DW-339):
  - `ownControl = input(true)`. When false, no `ocu-figure-link` is drawn.
  - `region = input<string>()`. When given, it is the region's id instead of the generated one.
  - `expanded` becomes a public `model(false)`. Writing it from outside opens or closes exactly as a press does: open loads with the progress line; close drops a pending answer. `openChange` fires on every change, own or outside.

  Defaults are unchanged. A control outside the component can drive it.
- `web/src/app/shell/figure-rows.component.{ts,html,css}` -- additive (DW-339):
  - `link = input(true)`, passed as `ownControl`.
  - `region = input<string>()`, passed through.
  - `bare = input(false)`: the `.box` loses its border, radius and background. The table stands on the caller's surface, and the as-of line gets padding `12 var(--cell-edge) 8`.
  - The `openChange` output becomes `open = model(false)`, which keeps the change event's name `openChange`, two-way bound to `in-place`'s `expanded`.
  - Update the doc comment to the new contract.

  A job row can open the rows from its row and from its own link, with no box, under its action line.
- `web/src/app/strip/area.ts` -- NEW `area: AreaInfo = { feature: 'strip', slot: { order: HOME_SLOT_ORDER.todo, component: () => import('./todo-strip.component').then((m) => m.TodoStripComponent) } }`, in the `decisions/area.ts` pattern. The generators collect it, so no shared file is edited.
- `web/src/app/strip/todo-strip.component.{ts,html,css}` -- NEW `ocu-todo-strip`:
  - `versionedLoad(() => api.getStrip().then(a => a.data))`.
  - Template: `<section>`, then `<h2 class="type-display">` `strip.title`, then `.rows`. In `.rows`: while loading, `ocu-progress-line text="shell.frame.loading"`; on failure, `ocu-failure-notice [read]="reload"`; when ready, `@for (job; track job.uid) <ocu-job-row>` and then `@for (warning; track warning.uid) <ocu-warning-row>`.
  - Hold `PendingTasks` until the first answer or failure, as `decision-list` does.
  - CSS: `margin-top: section-gap`; the title's bottom margin is 12. The `.rows` look copies `decision-list .list` (surface, hairline `line` border, `rounded-lg`, `overflow: hidden`, column flex). Rows are divided by a hairline `line` border-bottom, and the last row has none.

  The strip.
- `web/src/app/strip/job-row.component.{ts,html,css}` -- NEW `ocu-job-row`.
  - Input `job: Job`. Output `confirm: Job` (the 11.6 seam; unbound here).
  - State: `open = signal(false)`; `region = 'job-rows-' + uid`.
  - `marked` is `frame.guideOn() && nextStep() === job.uid`. `failed` is `state === 'failed'`.
  - Line one:
    - The kind pill: `strip.pill.list` when `list`, else `strip.pill.job`, neutral.
    - The title cell: the guide-tone `decision-list.pill.next-step` when `marked` (8 px gap), then the title in body-strong.
    - The figures.
  - The action line (`grid-column: 2 / -1`, flex, gap 16, at least 44 px):
    - When not failed: the muted `sentence` if non-null, then `ocu-figure-link` with `closedText=rows.label`, `openText=rows.hideLabel`, `[controls]=region` and `[(expanded)]=open`, drawn when `rows` is non-null.
    - When failed: the `failure` sentence in body, and nothing else on the left.
    - On the right (`margin-inline-start: auto`):
      - Failed: the warning-tone `decision-list.pill.failed`.
      - Else, when `job.confirm && !frame.changesStopped()`: `ocu-button-secondary tone="action"` with `strip.job.confirm`; `(press)` emits `confirm`.
      - Else nothing.
  - A `(click)` on line one and on the action line toggles `open`, unless the row is failed or has no `rows`, or the click's target is inside a `button`. The link toggles through its own model, and Confirm is a separate target.
  - Under the action line: when `rows` is non-null, `<ocu-figure-rows [link]="false" [bare]="true" [region]="region" [(open)]="open" [label]="rows.label" [hideLabel]="rows.hideLabel" [load]="rowsLoad">`. It spans `1 / -1`, bleeds to the row's edges, and has a hairline `line` top border while open.
  - `rowsLoad` calls `getJobRows(uid)`. After each answer that follows an opening (not a version reload), it calls `guide.report(GUIDE_EVENT.jobRowsOpen, {uid, title})`.
  - CSS:
    - Grid `var(--spacing-kind-column) minmax(0,1fr) 23.25rem`.
    - Padding 12/16/12/20, column gap 16, row gap 8.
    - Below `(width < 48rem)`: one column, and the action line wraps.
    - No chevron.

  The job row.
- `web/src/app/strip/warning-row.component.{ts,html,css}` -- NEW `ocu-warning-row`.
  - Input `warning: Warning`.
  - Kind column (`grid-row: 1 / span 2`, column flex, gap 6):
    - The warning-tone `strip.pill.warning`.
    - `strip.pill.recorded` (neutral) when `source === 'recorded-sample'`.
    - The warning-tone `decision-list.pill.failed` when `state === 'failed'`.
  - Title (row 1, `2 / -1`, body-strong).
  - Body (row 2, column 2), in this order:
    - When failed, `strip.warning.failed` in body.
    - `ocu-clock-time label="strip.warning.starts"` with the `at` of the first fact carrying `at`.
    - When `softGoods` is present: its `sentence`, then one line that joins each group's `strip.soft-goods.group` (`{name, units: units.text, value: value.text}`) with a space.
    - Source: for `recorded-sample`, a muted `strip.warning.recorded-sample` line, then `ocu-clock-time label="strip.warning.recorded"`; for `weather-source`, `ocu-clock-time label="strip.warning.weather-source"`. Both take `dataTime`.
  - `ocu-assumption-note [text]="assumption"` (row 2, column 3).
  - CSS:
    - Grid `var(--spacing-kind-column) minmax(0,1fr) var(--spacing-note-column)`.
    - Padding 20/16/20/20, gap 16/8, `align-items: start`.
    - Below `(width < 48rem)`: one column, and the note goes under the body.
    - No button, no chevron.

  The warning row.
- `web/tools/contract-examples.{mjs,d.mts,test.mjs}` -- add `stripAnswers(stripJson)`, each answer a `structuredClone`:
  - `mustShip`: `getStrip` `fresh-must-ship`, verbatim.
  - `withLive`: `mustShip` with a live warning first. The live warning:
    - `uid: "storm-warning__weather-source_20261212T0300Z"`, `subject: "weather-source_20261212T0300Z"`, `issueUid: "issue-0006"`
    - `title: "Storm warning: high humidity for 15 hours, up to 95%."`
    - facts: "Humid period starts" with `at: "2026-12-12T03:00:00Z"`, "Humid period lasts" 15 hours, "Highest forecast humidity" 95%
    - `source: "weather-source"`, `dataTime: "2026-12-11T12:00:00Z"`, the same assumption
  - `withSoftGoods`: the recorded warning with `softGoods`:
    - sentence "16,823 units of Cookies and Candy worth $91,446.00 are exposed."
    - units `{text:"16,823 units", value:"16823"}`, value `{text:"$91,446.00", value:"91446.00"}`
    - groups: Cookies `12,783 units`/`12783`, `$67,451.00`/`67451.00`; Candy `4,040 units`/`4040`, `$23,995.00`/`23995.00`
  - `emptyList`: the list with figures "0 lots · 0 units · $0.00" and `sentence: null`.
  - `failedJob`: the job with `state:"failed"`, `cause:"product"`, `rows:null`, `confirm:false`, `asksFirst:false`, `agreeLabel:null`, `progressText:null` and `failure: "This job could not be made ready. It cannot be confirmed before the next reset."`. Its `sentence` stays served.
  - `failedWarning`: the recorded warning with `state:"failed"`, `cause:"product"`.

  Declare `stripAnswers` in `contract-examples.d.mts` as `Record<'mustShip' | 'withLive' | 'withSoftGoods' | 'emptyList' | 'failedJob' | 'failedWarning', any>`. Add `strip` to the test's `documents`. The test checks each answer's `data` against `Strip` with `schemaProblems`, checks that no two answers share an object, and checks that `mustShip` deep-equals the example. These are the strip fixtures.
- `web/src/app/decisions/gallery/decisions-harness.ts` -- add `...slotsOf('strip', stripArea)` to `slots`, and say so in the doc comment. The home view in the gallery carries the strip only when a spec lists `strip`.
- `web/src/app/shell/shared-components.spec.ts` -- tier 1 tests for the DW-339 inputs:
  - `figure-rows` `[link]=false`: no link, and the region carries the given `region` id.
  - `[(open)]` from outside: open calls `load` once and draws the table; close removes it; an answer that arrives after a close is dropped; `openChange` fires.
  - `bare`: the box carries the bare look (class `bare` on `.box`).
  - `in-place` `ownControl=false` and `expanded` from outside.
  - The existing tests are unchanged.

  The seam, proven.
- `web/src/app/strip/strip.spec.ts` -- NEW tier 1 test, in the `decisions.spec.ts` pattern, with a stub `Frame`, a stub `ShellApi` (`getStrip`, `getJobRows`, plus a `confirmJob` spy that must stay uncalled), the real `Guide` through `provideGuide()` and `GUIDE_STEPS` with one test step whose event is `job-rows-open`, and `NEXT_STEP_UID`. It covers every I/O row except the visual measurements:
  - The DOM order and the pills' tones.
  - Served texts pinned.
  - One `getJobRows` per opening.
  - The row-press targets (Confirm and the open table excluded).
  - Failure notices and their "Try again" calls.
  - The version-move refetch keeping an open row open.
  - The soft goods line text.
  - `formatInstant` texts for `Starts`/`Recorded`/`Weather source` in a fixed zone.
  - No relative words.
  - The marker rules.
  - `changesStopped`.
  - The guide step done with `{uid, title}`.
  - The `confirm` output emitted once with no API call.
  - The slot through the real `HomeComponent` with `HOME_SLOTS` built from the `decisions`, `decision-count` and `strip` areas: present after the list only while `strip` is listed.

  Tier 1.
- `web/components/strip.spec.ts` -- NEW gallery spec, Chromium, light and dark, at 1024×768, `?decisions` harness, `FEATURES` plus `strip`. `/v1/decisions` answers `decisionLists.mustShip`, and `/v1/strip` and `/v1/strip/*/rows` answer from fixtures. It checks:
  - The strip below the list (its top at least the list's bottom plus `section-gap`, the same left edge), the `h2` type, and the container look and dividers.
  - The column widths (116/372/348).
  - Each pill's colors per DESIGN tone (warning with its triangle).
  - The action line at least 44 px, and the link and Confirm each at least 44×44.
  - Open by link and by row press, the bare look (`.box` border width 0, background transparent), and the top hairline.
  - "Starts" at most 8 px under the title.
  - Live, soft goods, failed job, failed warning, strip failure inside the container, and changes stopped.
  - The marker after the kind pill.
  - The width sweep (guide hidden).
  - WCAG AA contrast of every text, and no console error.

  The look, in the browser.
- `web/browser/decision-list.spec.ts` + `ci/install-tier/screen.sh` -- add `strip` to `FEATURES`. In `openList`, answer `**/v1/strip` from `stripAnswers.mustShip` and `**/v1/strip/*/rows` from `rowsAnswers.jobRows`, recording the calls. Add one test in each scheme: the strip under the list with its three rows, "See the lots" opening the job's rows (one rows call), every text's contrast, and the 44 px of the link and Confirm. Update only the pass text of the existing block. This is the Rule 3 evidence, with no new block (DW-314).

**Acceptance Criteria:**
- Given the real `HomeComponent` with the slots of the `decision-count`, `decisions` and `strip` areas, and `features` listing `decisions` and `strip`, when the home view loads `mustShip`, then `ocu-todo-strip` stands after the decision list. Its title "To do and watch" and one container hold the job, the list and the warning in the API's order. With `strip` unlisted it leaves no element. (Integration: consumer `HomeComponent` reads the strip area's slot.)
- Given a job row whose `ocu-figure-rows` uses `link=false`, `bare=true`, `region` and `[(open)]` (DW-339), when Sam presses the row or its "See the lots" link, then the job's rows open once, under the whole action line, with no box of their own, and the link's `aria-expanded`/`aria-controls` describe the region. With no new input, `figure-rows` and `in-place` draw what they draw today, and the 11.2, 11.3 and Epic 1 specs pass unchanged. (Integration: consumer `ocu-job-row` reads `figure-rows`; consumer `decision-detail` unchanged.)
- Given the real Epic 4 `Guide` with a step whose event is `job-rows-open`, when a job's rows answer after Sam opens them, then that step is done with detail `{uid, title}`, and no file under `web/src/app/guide/` or `web/src/app/kpi/` changes. (Integration: consumer Epic 4 `Guide`.)
- Given the guide on and `NEXT_STEP_UID` naming a job's uid, when the strip renders, then that job row shows the "Next step" pill after its kind pill. With the guide off or another uid, it shows none.
- Given an open job with `confirm: true`, when Sam presses Confirm, then `ocu-job-row` emits `confirm` with that job once, no API call is made and the rows' open state does not change. While changes are stopped, Confirm is absent and nothing stands in its place. (Integration seam for 11.6.)
- Given every warning fixture, when it renders, then each clock time is the shell helper's absolute date and time after its catalog label, and no text of the strip matches `/\b(today|tomorrow|now)\b/i`.
- Given every strip fixture in light and dark, when the tier 1, gallery and stack specs run, then every text pair meets WCAG 2.1 AA, the link and Confirm are at least 44 px, no console error is logged, and `npm run lint` finds no formatting, sorting or literal text.

### Review Findings

Code review 2026-12-06 (follow-up, full tier: Blind Hunter, Edge Case Hunter, Verification Gap and Acceptance Auditor on the session model; no layer failed or changed the tree). 33 rows in 16 entries (high 0, medium 0, low 16): 15 patched, 1 deferred (DW-350, `wontfix-accepted`), 15 rows rejected. Each entry: severity · fix-risk · footprint · spec-status.

- [x] [Review][Patch] The `figure-rows` and `in-place` class doc comments stated only the old contract (no `link`, `region`, `bare` or `open` model; "nothing else" closes `in-place`) [web/src/app/shell/figure-rows.component.ts:52, web/src/app/shell/in-place.component.ts:17] — low · low (comment text) · in-story · clear (Tasks: "Update the doc comment to the new contract"). Acceptance+Blind.
- [x] [Review][Patch] The stack spec's header and the decisions harness doc did not name the strip, its two fixture routes or the new test [web/browser/decision-list.spec.ts:17, web/src/app/decisions/gallery/decisions-harness.ts:48] — low · low (comments) · in-story · clear. Blind.
- [x] [Review][Patch] The strip's loading line carried `.state` on its own host, so the strip's padding replaced the progress line's and its bordered box lay flush against the container's border; it now stands in a padded `div.state`, inset as the failure notice is [web/src/app/strip/todo-strip.component.html:19] — low · low (one wrapper; the held-strip tests pass) · in-story · clear. Blind.
- [x] [Review][Patch] A job row that opens on a press showed no pointer (as `decision-row` and `option-block` do); `:host(.opens)` shows it, and a failed row and the opened table keep the default [web/src/app/strip/job-row.component.css:12] — low · low (CSS and one host class) · in-story · clear (Decided in-stage (a)). Blind.
- [x] [Review][Patch] Nothing pinned that the generated home slots, which the production home view reads, hold the strip in the `todo` slot [web/src/app/strip/strip.spec.ts:143] — low · low · in-story · clear. Blind.
- [x] [Review][Patch] "One section gap below the list" was a lower bound only [web/components/strip.spec.ts:123] — low · low · in-story · clear. Blind+Gap.
- [x] [Review][Patch] Nothing tested that "Starts" takes the fact that carries a time by structure, not the first fact or a name [web/src/app/strip/strip.spec.ts:243] — low · low · in-story · clear (Decided in-stage (c)). Gap.
- [x] [Review][Patch] Nothing tested that the job row's open link says a served `hideLabel` [web/src/app/strip/strip.spec.ts:414] — low · low · in-story · clear. Gap.
- [x] [Review][Patch] Nothing tested that the strip releases its stability hold when destroyed during its first load (the decision list pins it) [web/src/app/strip/strip.spec.ts:621] — low · low · in-story · clear. Gap.
- [x] [Review][Patch] Only the `bare` class was tested, not the bare as-of line's inset and 12 px top [web/components/strip.spec.ts:215] — low · low · in-story · clear. Gap.
- [x] [Review][Patch] The closed-row rule (`.opened-rows:not(.open)` hidden) had no test [web/components/strip.spec.ts:177] — low · low · in-story · clear. Gap.
- [x] [Review][Patch] `stripAnswers`' independence test changed a warning and checked no other answer [web/tools/contract-examples.test.mjs:262] — low · low · in-story · clear. Gap.
- [x] [Review][Patch] The `figure-rows` outside-control test bound `(openChange)` into a list it never read; the dead binding is gone (an outside write is the caller's own; the `in-place` test pins `openChange` on every change) [web/src/app/shell/shared-components.spec.ts:1564] — low · low · in-story · clear. Acceptance.
- [x] [Review][Patch] Rule 14: the QA spec's header and `describe` titles narrated history ("QA, Story 11.5. DW-339 moved…", "before Story 11.5", "no new input") and two `describe` titles carried "(DW-339)"; they now state what they pin [web/src/app/shell/in-place-callers.spec.ts:12, web/src/app/shell/shared-components.spec.ts] — low · low · in-story · clear. Review.
- [x] [Review][Patch] Rule 14: six assertions held a literal U+00B7 byte; now `·` [web/src/app/strip/strip.spec.ts:195, web/components/strip.spec.ts:160] — low · low · in-story · clear. Review.
- [x] [Review][Defer] Rule 2: `ocu-todo-strip` repeats `decision-list`'s `PendingTasks` hold (8 lines) instead of one shell helper; the spec names the sibling ("as `decision-list` does") with no reason for a copy [web/src/app/strip/todo-strip.component.ts:35, web/src/app/decisions/decision-list.component.ts:58] — deferred: DW-350 `wontfix-accepted`, `reopen_if` a third such hold appears — low · low (a helper in `shell/versioned-load.ts` and two call sites, about 30 lines across Story 11.1's file, so not a two-way door) · in-epic · clear. Review.

**DW-339 adjudication (for the lead).** Delivered scope matches the entry: `figure-rows` gained `link`, `region`, `bare` and the `open` model, and `in-place` gained `ownControl`, `region` and the `expanded` model, all additive with defaults that draw what they drew. `in-place` now starts its load and `openChange` from an effect on `expanded`. No production caller binds `openChange` or `expanded`: the KPI tile, `warehouse-check` (`openOnArrival`), `next-expiring-check`, `decision-detail`'s rows and weeks (`reloadOnVersion=false`, `reloadKey`) and the gallery probes. Each caller's shape is pinned in `in-place-callers.spec.ts` (5 tests) and `shared-components.spec.ts` (86). Re-run in this review: the `warehouse-check`, `kpi`, `lots` and `decision-detail` specs (187), the `decision-list` gallery (54) and the `decision-detail` gallery (110), all green. Recommended: `resolved-by:11-5-show-jobs-the-pack-first-list-and-the-storm-warning-in-to-do`.

**11.6 seam (Rules 1 and 2).** `ocu-job-row` emits `confirm` with the `Job` and calls nothing. Confirm's place (`.side`) holds the Failed pill or Confirm, and `ocu-button-secondary`'s `progress` input is the shell's in-place progress for it. `open` is a protected signal in `ocu-job-row`, so 11.6 reports "Confirm pressed" with the open state from the row, or widens the output there, inside `strip/**`. The strip's `versionedLoad` reloads when the version moves, which a press answer's `stateVersion` drives. No finding. DW-345 stays 11.6's.

**Rejected (15 rows):**
- false — Acceptance: `screen.sh`'s comment changed beyond the pass text — the comment now says what the block does, and no run logic was added (DW-314 holds).
- false — Acceptance/Blind/Gap: `in-place-callers.spec.ts` is untracked and missing from the footprint lists — QA and review may not commit; the lead commits it; this review reports it as a footprint extension.
- false — Acceptance: a version reload after a failed first load reports `job-rows-open` — that is the opening's first answer (AC 3); `reported` still stops a second report per opening (Design Notes (h)).
- false — Acceptance: tier 1 does not call `provideGuide()` — it adds only the guide's frame parts and an eager inject; `Guide` is root-provided and the real one runs.
- false — Edge: `getStrip` may never settle, so the app is never stable — the gateway's 60 s timeout ends the call with an error, which releases the hold, as for the decision list.
- low — Acceptance: tier 1 clock texts are not pinned in a fixed zone — tier 1 pins the helper's output and its form; the gallery pins the literal texts in `America/New_York`; a fixed zone under jsdom needs TZ control.
- low — Acceptance: a failed strip refetch replaces the rows (closing open rows) with the failure notice — the shell's pattern in `decision-list` and `kpi-grid`; rare; keeping the last answer beside the notice adds a branch and departs from the siblings.
- spec — Blind: the opened rows' as-of line stands 20 px under the hairline and the hairline 8 px under the action line (mockup 12 and 12) — the code follows the spec's prescribed values (as-of padding 12, no top margin), which stack with `in-place`'s region padding; DESIGN gives no number; the fix changes the spec's values.
- low — Blind: the progress line and the failure notice inside an opened job row run edge to edge — brief or rare states; an inset needs a new `in-place` hook.
- spec — Blind: `open` is the open words on `in-place`/`figure-link` and the state on `figure-rows` — the spec fixes the name (`open = model(false)`).
- low — Blind: `in-place-callers.spec.ts` copies the `settle`, `deferred`, `one` and `text` helpers — every tier 1 spec keeps its own (`strip.spec.ts`, `shared-components.spec.ts`, `decisions.spec.ts`); a shared test module is new surface.
- low — Blind: the feature-absent gallery test waits a fixed 2.5 s — the slot loads lazily, so a shorter wait could pass a mutation; tier 1 pins "no call" deterministically.
- low — Edge: an open, close and reopen before the first answer lets the overtaken answer report the guide step — needs presses faster than the read, and the rows did answer; a guard adds an opening counter.
- low — Edge: a row destroyed during its first rows load still reports the guide step — needs a navigation within the read; a guard adds a destroyed flag.

## Spec Change Log

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 40 findings reported (blind 9, edge 23, gap 8, intent 0), triaged in the 28 rows below, where a row stands for every reported finding that shares its claim — high 0; patched 7 rows (medium 3, low 4); rejected 20 rows (false 6, low 14) and the intent-alignment report (descriptive, no finding)
- findings:
  - `[medium]` `[patch]` Blind/Edge/Gap: the "drops an answer after a close" assertions of `ocu-in-place` and `figure-rows` cannot fail (the region is hidden when closed) — the `in-place` test now reads the region's answer state and the vacuous `figure-rows` tail is removed; mutation line recorded.
  - `[low]` `[patch]` Gap: the `this.open()` guard in `rowsLoad` has no test — test "reports nothing for rows that answer after Sam has closed them" added; mutation line recorded.
  - `[medium]` `[patch]` Gap/Edge: refetch keeps focus is asserted nowhere — `strip.spec.ts` refetch test now focuses the link and asserts `document.activeElement` is unchanged across both refetches; the gallery title no longer claims "comes and goes". `scrollY` stays unpinned in a browser (carried as a residual risk).
  - `[medium]` `[patch]` Gap/Edge: stack spec reads `stripCalls.count` before the strip request is surely counted — the check moved after the wait for the three rows.
  - `[low]` `[patch]` Edge: a press on Confirm's host outside its native button toggled the rows — `ocu-button-secondary` added to the excluded targets.
  - `[low]` `[patch]` Edge: a closed row's empty `ocu-figure-rows` host takes a third grid row, so its 8 px gap made it 8 px taller than a failed row — `.opened-rows:not(.open)` is `display: none`.
  - `[low]` `[patch]` Blind: dead `region` attribute fallback in the `jobRow` test helper — removed.
  - `[false]` `[reject]` Blind/Edge/Gap: a `confirmed` job still shows Confirm — the contract (`Job.confirm`) is "True only for an open job with a plan", so a confirmed job is served `confirm: false` and nothing is drawn.
  - `[low]` `[reject]` Blind/Edge: open state outlives a job turning failed; reopening reloads on its own — a served job does not go from failed back to open (a failed job stays failed until the reset); a guard would add an effect.
  - `[low]` `[reject]` Edge: `reported` is reset by an effect, so a close and reopen in one tick drops the second report — a press cannot close and reopen within one change-detection pass.
  - `[low]` `[reject]` Edge: a stale rows answer after close and reopen reports early — in-place drops such an answer, and the `open()` guard covers the closed case; an opening counter would add state for no reachable harm.
  - `[low]` `[reject]` Blind/Edge: selecting text in a row toggles its rows — the row press is a pointer convenience and the link is the keyboard control (Decided in-stage (a)); a selection check adds a branch for a cosmetic harm.
  - `[low]` `[reject]` Edge: an empty `softGoods.groups` draws an empty paragraph — the server serves a block only with at least one group (AD-28); unreachable.
  - `[false]` `[reject]` Edge: a warning in state `settled`, `confirmed` or `withdrawn` is drawn as open — the strip lists open and failed warnings only (AD-19: the recorded warning never closes); the spec fixes the two states.
  - `[false]` `[reject]` Edge: a fact's `at` may be JSON null — `Fact.at` is an optional `Instant`, never null, in the contract.
  - `[false]` `[reject]` Edge: an unknown `source` is labeled "Weather source" — the contract enum has exactly two values.
  - `[false]` `[reject]` Edge: an empty strip draws an empty bordered box — the spec bans an empty-strip message and a placeholder; by design.
  - `[low]` `[reject]` Blind/Edge: a failed refetch replaces the rows with the failure notice — the spec's own matrix row ("the failure notice stands inside the container") and the decision list do the same; the shell's pattern.
  - `[low]` `[reject]` Blind/Edge: `in-place` runs its load and `openChange` in an effect and `figure-rows`' `openChange` is the model's own output, so an outside write emits no `openChange` there — all existing callers and specs pass unchanged; the press path emits, an outside writer knows its own write; a same-tick open and close has no reachable harm.
  - `[low]` `[reject]` Blind: `figure-rows` "reports openChange" test asserts no `changes` — the existing own-link test asserts `[true]` and `[true, false]`; the claim sat only in a title that this pass reworded.
  - `[low]` `[reject]` Blind: no layout check between 768 and 1023 px; `23.25rem` repeated in the test — the title column is `minmax(0, 1fr)` so nothing overflows, and DESIGN has no token for the column (Decided in-stage (j)).
  - `[low]` `[reject]` Edge: `strip` in `FEATURES` for every stack test — the spec says to add it to `FEATURES`.
  - `[false]` `[reject]` Blind: the stack spec runs one color scheme — the spec adds one test per scheme and the run shows both.
  - `[low]` `[reject]` Gap: weak assertions ("never marks a warning", "a failed job opens nothing") — the neighboring DOM assertions pin the behavior; the weak ones guard a future addition only.
  - `[low]` `[reject]` Gap: AC clauses without a mutation line (defaults, `confirm` once, no relative words, contrast, 44 px, feature absent) — each AC has at least one recorded mutation; the clauses are pinned by passing tests and are not new tests.
  - `[low]` `[reject]` Blind: Design Notes order (m, o, p, q, n) and the "16 red" mutation note — a spec edit outside the diff's concern.
  - `[low]` `[reject]` Gap/Blind: the Tasks list still names `strip.title` while the catalog key is `strip.todo.title` — Decided in-stage (o) records it.
  - Intent-alignment audit: descriptive only; its divergence (the production slot reached through the generated area list, scroll and focus in jsdom only, the stack serving the strip from fixtures) is the spec's own design (AD-23, Design Notes "Server half"). No finding.

## Design Notes

**Governing ADs:**
- AD-14: features gate the slot; the generated client only; the shell refetch in place.
- AD-15: served text unchanged; clock times only through the shell helper; catalogs.
- AD-18: Angular; native controls.
- AD-19: the strip lists open, confirmed and failed jobs, only an open job has Confirm, and the pack-first list has no Confirm. The recorded warning never closes.
- AD-11: no Confirm while changes are stopped.
- AD-22: tier 1, then browser.
- AD-23: built against the contract while Epic 10 builds the server.
- AD-28: one shape for jobs and warnings; the soft goods block is optional from step 1 on.
- Conventions rows "Screen area", "Shared screen components", "Step 2a calls and the press deadline" and "App frame".

**Decided in-stage:**
- (a) **DW-339's shape.** Three additive inputs on `figure-rows` (`link`, `bare`, `region`) and an outside open (`open` as a model), with the matching `ownControl`, `region` and `expanded` model on `in-place`, which `figure-rows` wraps. This is extend, not copy (Rule 2): there is one table component and one in-place region.
  - The job row draws its own `ocu-figure-link` in the action line, and places the bare rows under the line.
  - The row press is a pointer convenience on line one and the action line. The link stays the one keyboard control, and Confirm is a separate full-size target (UX-DR136, EXPERIENCE "each is a separate target").
- (b) **Recorded source field.** UX-DR74 and EXPERIENCE L705 word it as the muted "Recorded sample" line, then "Recorded" over the date and time. This satisfies the AC's "Recorded sample field with its date and time". The live warning has "Weather source" over the time.
- (c) **"Starts".** It is the first fact that carries `at`, chosen by structure, never by name. The lasting and peak facts are already in the served title, so the row draws no other fact (EXPERIENCE L705).
- (d) **The soft goods group line.** It joins served texts through one catalog pattern. Nothing is formatted, and the line matches EXPERIENCE's example word for word. The block shows exactly when the answer carries it (AD-28). The server serves it only with the `soft-goods` feature (AD-14).
- (e) **A failed job's action line** holds only its served `failure`, in the link's place ("its one sentence", DESIGN L1000). The left-out sentence describes rows that no longer open, so it is not drawn.
- (f) **A failed warning's sentence** is a screen catalog string (`strip.warning.failed`), because `Warning` has no `failure` field and the contract is read-only. The words are EXPERIENCE L702's.
- (g) **"0 lots".** The figures are served (Epic 10's wording; the fixture's "0 lots · 0 units · $0.00" is illustrative, inference). The screen hides only a null sentence, and keeps the link while `rows` is served.
- (h) **Guide event.** `job-rows-open` is reported after the rows answer (real API state), with `{uid, title}`, on each opening. A done step keeps its first record. A version reload of open rows reports nothing.
- (i) **Loading stability.** The strip holds `PendingTasks` until its first answer, as `decision-list` does, so a way back to home is placed only once the strip below the list stands.
- (j) **Narrow widths.** One breakpoint, `(width < 48rem)`, is the same as 11.4's DW-337 one (Rule 2). The 372 px figures column is `23.25rem`, because DESIGN has no token for it.
- (k) **Confirm's place.** Confirm is drawn now and emits `confirm`, and the strip binds nothing, as 11.2 did with Approve. It is hidden while changes are stopped (AD-11). A `confirmed` job (11.6's state) draws nothing in Confirm's place until 11.6 adds its pill.
- (l) **No press in this story.** Retro A-11's partial paths and A-13's deadline apply to Confirm (11.6) and DW-345 is 11.6's. Here the only calls are reads: `getStrip` and `getJobRows`, each with the shell's failure notice and a "Try again" that only reads.
- (m) **Job facts are not drawn.** No contract example serves a job fact, and no UX row shows one, so 11.3's Consumed-by note ("`ocu-share-counts` for a job's fact") is not taken up. Reopen if a strip answer serves a non-empty `facts`.
- (o) **The title's catalog key.** `ci/catalogs.py` requires `<prefix>.<thing>.<part>` for every key, so the title is `strip.todo.title`, not `strip.title`. Its words are unchanged ("To do and watch").
- (p) **`in-place` keeps `openChange`.** `expanded` is the model, and `openChange` stays as a separate output that fires after every change of `expanded` (a press, an opening on arrival or a write from outside), so the existing callers and their specs bind it as before. The load now starts in the effect that watches `expanded`, one path for a press and an outside write.
- (q) **Class names in `ocu-job-row`.** The action line is `.action-line` and the opened rows' host is `.opened-rows`, so that neither collides with Confirm's tone class `action` or the container's `.rows`.
- (n) **NFR-3.** The screen calls only the API. A live warning's absence when the weather source is unreachable is the server's (Epic 7). The screen shows what is served and adds no placeholder.

**Server half:** the strip, the rows and the live warning are served by Epic 10 (`Api/Decisions*` strip calls) and Epic 7 (the weather source and humidity). Nothing is built for them here.

**Integration ACs:**
- AC 1: consumer `HomeComponent`.
- AC 2: consumer `ocu-job-row`; `decision-detail` unchanged.
- AC 3: consumer Epic 4 `Guide`.
- AC 5: the seam for 11.6.

**Consumed-by:**
- 11.6:
  - `ocu-job-row`'s `confirm` output and Confirm's place.
  - The `open` state, for "Confirm pressed" with whether the rows were open.
  - The strip's `versionedLoad`, for the reload after Confirm.
  - `strip.job.confirm`.
- Epic 19: the job row's reading of `NEXT_STEP_UID`, and the `job-rows-open` detail.
- Step 3 (chase job) and step `soft-goods`: `ocu-job-row` and `ocu-warning-row` draw them with no file under `web/` (AR-85).
- Epic 7: the live warning row.

**Consumes:**
- From 11.1: `NEXT_STEP_UID`, `decision-list.pill.failed`/`.next-step`, `contract-examples` and the decisions harness.
- From 11.2: `ocu-assumption-note`.
- From 11.3: `ocu-figure-rows` and `rowsAnswers.jobRows`.
- From the shell: `versionedLoad`, `Frame`, `HOME_SLOT_ORDER`, `in-place`, `figure-link`, `status-pill`, `clock-time`/`formatInstant`, `button-secondary`, `failure-notice`, `progress-line`.
- From Epic 4: `Guide.report`, `GUIDE_EVENT.jobRowsOpen` and `provideGuide`.
- `ShellApi.getStrip` and `getJobRows`.

**Footprint extensions:**
- `src/OcuDocket/Text/Strip.cls`.
- `web/src/app/shell/{in-place.component.ts,in-place.component.html,figure-rows.component.ts,figure-rows.component.html,figure-rows.component.css,shared-components.spec.ts}`.
- `web/tools/contract-examples.{mjs,d.mts,test.mjs}`.
- `web/components/strip.spec.ts`.
- `web/browser/decision-list.spec.ts`.
- `ci/install-tier/screen.sh` (pass text only).

**Ledger inbox:** DW-339 is addressed by:
- the `in-place` and `figure-rows` tasks;
- AC 2;
- the I/O rows "Open by link", "Open by row" and "Defaults unchanged (DW-339)";
- the `shared-components.spec.ts` task.

## Verification

**Commands:** Run every command from the worktree root unless it starts with `cd web`. `SCRATCH` is the session scratchpad. Each command runs in its own foreground call with `timeout: 600000`.
- (loop) `cd web && [ -d node_modules ] || npm ci` -- expected: installed, not committed.
- (loop) `cd web && npm run generate && npm run lint && cd .. && python3 -I ci/catalogs.py check && bash ci/tests/catalogs.test.sh` -- expected: green.
- (loop) `cd web && node --test tools/contract-examples.test.mjs` -- expected: pass.
- (loop) `cd web && npx ng test --include=src/app/strip/strip.spec.ts > "$SCRATCH/u-strip.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `cd web && npx ng test --include=src/app/shell/shared-components.spec.ts > "$SCRATCH/u-shell.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `cd web && npx ng test --include=src/app/decisions/decision-detail.spec.ts --include=src/app/decisions/decisions.spec.ts > "$SCRATCH/u-dec.log" 2>&1; echo rc=$?` -- expected: rc=0, unchanged.
- (loop) `cd web && npm test > "$SCRATCH/web-unit.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `cd web && npx ng build --configuration gallery > "$SCRATCH/gb.log" 2>&1; echo rc=$?`, then one call each:
  - `npx playwright test --config playwright.gallery.config.ts components/strip.spec.ts`
  - `components/decision-list.spec.ts`
  - `components/decision-detail.spec.ts`
  - `components/shared-components.spec.ts`

  Expected: rc=0, in light and dark.
- (loop) Slot C, compile only:
  - `iris_server_info` (`server: "ocudocket-slot-c"`) must report 2026.1.
  - Then `iris_doc_load` and `iris_doc_compile` of `OcuDocket.Text.Strip` with `server: "ocudocket-slot-c"`, `namespace: "SC"`.
  - Expected: clean.
- (loop) Each step in its own call:
  - `TMPDIR="$SCRATCH" bash ci/stack.sh up --name t115`.
  - From `web/`: `OCD_SCREEN_STACK=t115 OCD_SCREEN_URL="<url>/ocudocket/" OCD_SCREEN_USER=… OCD_SCREEN_PASSWORD=… node_modules/.bin/playwright test browser/decision-list.spec.ts`. The account comes from `ci/install-tier/screen.sh:30-31` and is never echoed.
  - `bash ci/stack.sh down --name t115`.
  - Expected: rc=0, none skipped.
- (once) `bash ci/tests/web.test.sh` -- expected: green.
- (once) `TMPDIR="$SCRATCH" bash ci/release-tree.sh "$SCRATCH/d115"`, then `bash ci/install-tier.sh --tree "$SCRATCH/d115" --screen > "$SCRATCH/it-screen.log" 2>&1; echo rc=$?` -- expected: rc=0, with the `decision-list` row passing.
- Mutations (Rule 19), at least one per AC, each recorded here as `mutation: <change> -> <red test>`. Each is applied to a copy-backed file and restored from the copy (`cmp` identical, `git status --short` unchanged). Planned:
  - AC 1: `area.ts` slot order set to `HOME_SLOT_ORDER.kpis + 1`, or the feature set to `strips` -> `strip.spec.ts` slot tests red.
  - AC 2: `figure-rows` `bare` ignored -> gallery "bare look" red. The `in-place` outside write of `expanded` not loading -> `shared-components.spec.ts` "opens from outside" red. The row click handler removed -> `strip.spec.ts` "opens by a press on the row" red.
  - AC 3: the report sent before the answer, or never -> `strip.spec.ts` guide step test red.
  - AC 4: `marked` without `guideOn` -> `strip.spec.ts` marker test red.
  - AC 5: Confirm also shown while `changesStopped` -> `strip.spec.ts` "changes stopped" red. A press on Confirm toggling `open` -> "Confirm is a separate target" red.
  - AC 6: "Starts" shown with `fact.at` raw instead of through `ocu-clock-time` -> `strip.spec.ts` clock text test red.
  - AC 7: the pill's warning tone replaced with neutral -> gallery color test red. `.rows` keeps no dividers -> gallery divider test red.

Mutations run (Rule 19), each applied to a copy-backed file, observed red, and restored from the copy (`cmp` identical, `git status --short` unchanged):
- mutation: AC 1, `strip/area.ts` order set to `HOME_SLOT_ORDER.kpis + 1` -> `strip.spec.ts` "is the strip feature in the todo slot, between the decision list and the KPIs" red.
- mutation: AC 2, `strip/job-row.component.ts` `pressed` returns at once (no row press) -> `strip.spec.ts` "opens by a press on the title, the figures or the muted sentence" and "opens the pack-first list like a job" red.
- mutation: AC 2, `shell/in-place.component.ts` outside write of `expanded` no longer loads -> `shared-components.spec.ts` "opens from outside as a press does", and the `ocu-in-place` press tests, red (16 red in all).
- mutation: AC 2, `shell/figure-rows.component.html` drops `[class.bare]` -> `shared-components.spec.ts` "with bare draws the box with the bare class" red; the gallery `.box.bare` border changed to 1 px -> `components/strip.spec.ts` "a job opens by the link and by a press on the row" red in light and dark.
- mutation: AC 3, `strip/job-row.component.ts` never calls `guide.report` -> `strip.spec.ts` "marks the job-rows-open step done...", "reports once per opening..." and the rows-fail "reports nothing until the rows answer" red.
- mutation: AC 3, `strip/job-row.component.ts` `rowsLoad` reports without the `this.open()` guard -> `strip.spec.ts` "reports nothing for rows that answer after Sam has closed them" red (the only red).
- mutation: AC 2, `shell/in-place.component.ts` close no longer bumps `requests` (`else this.requests += 0`) -> `shared-components.spec.ts` "shows the progress line while the load is pending, closes from outside, and drops an answer that arrives after the close" red (the only red).
- mutation: AC 4, `marked` without `guideOn` -> `strip.spec.ts` "stands after the kind pill and before the title while the guide is on..." red.
- mutation: AC 5, Confirm shown while `changesStopped` -> `strip.spec.ts` "shows no Confirm for a job without confirm, and none while changes are stopped..." red.
- mutation: AC 5, a press on a button no longer excluded from the row press -> `strip.spec.ts` "keeps the open state under a press on Confirm and under a press inside the opened table" (and the link tests, which then toggle twice) red.
- mutation: AC 6, "Starts" drawn from the raw `fact.at` instead of `ocu-clock-time` -> `strip.spec.ts` "draws the recorded warning with its two pills, its start...", "orders the body...", the live, soft goods and failed-warning tests red.
- mutation: AC 7, the Warning pill's tone set to neutral -> `components/strip.spec.ts` "a pill of each kind has its tone" red in light and dark; `todo-strip.component.css` row dividers set to none -> `components/strip.spec.ts` "the strip stands below the list..." red in light and dark.

QA additions (Story 11.5 qa stage):
- (QA) `web/src/app/shell/in-place-callers.spec.ts` (new, tier 1): `ocu-in-place` and `ocu-figure-rows` as the callers that predate DW-339 use them (plain control, open on arrival with the reload inputs, the decision's `reloadKey` shape): one load per opening, a close then a new opening drops the old answer, `openChange` reports each change once, two controls stay apart.
- (QA) `web/components/strip.spec.ts` (four new tests, light and dark): `scrollY`, focus and the open rows across a refetch that brings and takes the live warning; the held strip (title, container, progress line inside); `strip` not listed (no element, no call); the pack-first list with no lot to pack. The `open` helper gained the `hold` and `features` options.
- mutation: refetch keeps scroll, focus and open rows, `todo-strip.component.html` tracks `job` instead of `job.uid` -> `components/strip.spec.ts` "a refetch that brings the live warning ..." red (focus lost).
- mutation: loading state, the progress line removed from the strip's `@default` -> `components/strip.spec.ts` "while the strip is held ..." red.
- mutation: feature absent, `strip/area.ts` feature set to `status` -> `components/strip.spec.ts` "with strip not listed ..." red.
- mutation: empty list, `job-row.component.html` draws the sentence element for a null sentence -> `components/strip.spec.ts` "the pack-first list with no lot to pack ..." red.
- mutation: `in-place.component.ts` `watchKey` reloads without the `moved` guard -> `in-place-callers.spec.ts` "loads once on arrival with every reload input given ..." red.
- mutation: `figure-rows.component.html` forces `[reloadOnVersion]="true"` -> `in-place-callers.spec.ts` "loads once per opening, never for a version move ..." red.
- mutation: `in-place.component.ts` `watchExpanded` loads twice per opening -> all five `in-place-callers.spec.ts` tests red.
- Each mutation was restored from a scratchpad copy (`cmp` identical); `git status --short` shows only the two QA files.

Code review additions (2026-12-06), each applied to a copy-backed file, observed red, and restored from the copy (`cmp` identical):
- mutation: AC 1, the generated `src/generated/areas.ts` without the strip's `slotsOf` line -> `strip.spec.ts` "is in the generated home slots, which the real home view reads" red (the only red).
- mutation: AC 6, `warning-row.component.ts` `starts` taken from `facts[0]` -> `strip.spec.ts` "takes Starts from the fact that carries a time, wherever it stands and whatever its name" red (the only red).
- mutation: AC 2, `job-row.component.html` `[openText]="rows.label"` -> `strip.spec.ts` "says the served hide words on the link while the rows are open..." red (the only red).
- mutation: loading stability, `todo-strip.component.ts` without `onDestroy(done)` -> `strip.spec.ts` "is stable again when the strip is destroyed while its first load is under way" red (the only red).
- mutation: AC 2, `figure-rows.component.css` without `.as-of.bare` -> `components/strip.spec.ts` "a job opens by the link and by a press on the row..." red in light and dark (the as-of inset).
- mutation: closed row, `job-row.component.css` without `.opened-rows:not(.open)` -> `components/strip.spec.ts` "the closed job row..." red in light and dark (the row's bottom).
- mutation: AC 1, `todo-strip.component.css` `margin-top: calc(2 * var(--spacing-section-gap))` -> `components/strip.spec.ts` "the strip stands below the list..." red in light and dark.
- mutation: row press, `job-row.component.css` `:host(.opens)` cursor `auto` -> `components/strip.spec.ts` "the closed job row..." red in light and dark (the cursor).

**Shared surfaces:**
- The catalog roster (`strings.ts`, `ci/catalogs.py dump`).
- The generated `homeSlots` and `areaRoutes` rosters (`shell.spec.ts:274`, `decisions.spec.ts:112`).
- The `in-place` and `figure-rows` public inputs and outputs (`shared-components.spec.ts`, `decision-detail` and its specs, `kpi-tile`, `warehouse-check`, `lots`).
- The decisions harness slots (gallery specs that list `strip`).
- `contract-examples` exports and the test's `documents`.
- The stack spec's `FEATURES` and the `screen.sh` pass text.

Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The strip area (`ocu-todo-strip`, `ocu-job-row`, `ocu-warning-row`) fills the home view's `todo` slot while `features` lists `strip`. Job rows open their rows in place from the row or the link through `ocu-figure-rows`, which gained the additive inputs `link`, `region`, `bare` and a two-way `open` (DW-339), over `ocu-in-place`'s `ownControl`, `region` and `expanded` model. The guide hears `job-rows-open` after the rows answer. Confirm's place and its `confirm` output are drawn for Story 11.6. The fixed words are in the new catalog `OcuDocket.Text.Strip`. Every state is drawn from `stripAnswers`, built from the contract's example; no server code was written and no contended path or Epic 4 file was touched.

**Files changed.**
- `src/OcuDocket/Text/Strip.cls`: the `strip` catalog.
- `web/src/app/strip/**`: area, strip, job row, warning row, and `strip.spec.ts`.
- `web/src/app/shell/{in-place,figure-rows}.component.*`, `shared-components.spec.ts`: DW-339 inputs and tests.
- `web/tools/contract-examples.{mjs,d.mts,test.mjs}`: `stripAnswers`.
- `web/src/app/decisions/gallery/decisions-harness.ts`, `web/components/strip.spec.ts`: the gallery strip slot and spec.
- `web/browser/decision-list.spec.ts`, `ci/install-tier/screen.sh` (pass text only): the stack test.

**Review.** Four layers ran. Patched: the vacuous "drops a late answer" assertions (now read the region's answer state), a test for a rows answer after close (guide stays silent), the focus check across a refetch, the stack spec's early counter read, Confirm's host excluded from the row press, closed rows no longer take a grid gap, a dead helper clause. Patched by verdict: medium 3, low 4. Deferred: none. Rejected: 20 grouped rows (false 6, low 14), each with its reason in the Review Triage Log.

**Follow-up review recommended: true.** Unverified risks: no browser test pins `scrollY` across a refetch (focus is pinned in jsdom only), and `ocu-in-place` now starts its load and emits `openChange` in an effect rather than in the press handler (all existing specs pass unchanged).

**Verification.** `generate`, `lint`, `ci/catalogs.py check` and `ci/tests/catalogs.test.sh` green; `contract-examples.test.mjs` passes; `npm test` 660 vitest tests pass; `strip.spec.ts` (33) and `shared-components.spec.ts` (86) pass; gallery `strip` (50), `decision-list` (54), `decision-detail` (110) and `shared-components` (42) pass in light and dark; slot C compile of `OcuDocket.Text.Strip` clean (`iris_server_info` 2026.1); stack `t115` `decision-list.spec.ts` 16 passed and torn down; `ci/tests/web.test.sh` green; `install-tier --screen` rc=0 with the `decision-list` row passing, and its stack removed.

**Footprint extensions (outside `web/src/**/decision*/**` and `web/src/**/strip/**`).** `src/OcuDocket/Text/Strip.cls`; `web/src/app/shell/{in-place.component.ts,in-place.component.html,figure-rows.component.ts,figure-rows.component.html,figure-rows.component.css,shared-components.spec.ts}`; `web/tools/contract-examples.{mjs,d.mts,test.mjs}`; `web/components/strip.spec.ts`; `web/browser/decision-list.spec.ts`; `ci/install-tier/screen.sh` (pass text only); `web/src/app/decisions/gallery/decisions-harness.ts` is inside `decision*`.

**Residual risks.** Server half (strip, rows, live warning) is Epic 10 and Epic 7; the screen was proven against contract fixtures only. The Tasks list names the catalog key `strip.title`; the key is `strip.todo.title` (Design Notes (o)).
