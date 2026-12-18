---
title: 'Open the rows behind a main number in place'
type: 'feature'
created: '2026-12-05'
baseline_revision: '572e30e938da51f08e537242a967d15bee026d12'
baseline_commit: '572e30e938da51f08e537242a967d15bee026d12'
status: 'done'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-11-context.md'
  - '{project-root}/_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/DESIGN.md'
warnings: ['oversized']
deferred:
  - 'At 320 px wide the opened decision (Story 11.2: option blocks, the deadline field and their 348 px note column) already scrolls the page sideways, with or without a rows block open (the page measured 453 px in a 320 px window). Story 11.3 keeps its own block inside its container and adds nothing to the page width (gallery spec, 320 px case); making the decision view itself fit 320 px belongs to 11.2 and the next owner of option-block and decision-detail layout.'
---

<intent-contract>

## Intent

**Problem:** An open decision draws its rows link as an inert button (Story 11.2, Design Note (c)), so Sam cannot see the rows that add up to the decision's main number. The strip's jobs (Story 11.5) need the same rows, and the shape's other blocks (a share's two counts, the week-by-week table, a row's chased time) have no look yet.

**Approach:** A shared shell component `ocu-figure-rows` wraps the shell's `ocu-in-place`. Its link shows the API's served `label` when closed and the served `hideLabel` when open; while an answer has no `hideLabel`, the link keeps its closed words and only `aria-expanded` changes (U-102 Q1). It loads the caller's `Rows` (the decision passes `getDecisionRows`, and 11.5 will pass `getJobRows`) and draws a real table: the as-of line, the total row first, every row, each row's note under it, and the left-out row last. `decision-detail` puts it on the rows line, and on a second line for `weeks` (the week-by-week table, mapped to the same rows). A fact with `counts` gets the new shared `ocu-share-counts`: the share, with `kpis.tile.counts` ("({count} of {total})") beside it (U-102 Q3). The contract gains three additive optional fields in `contract/decisions.json` (U-102): `hideLabel` on `RowsLink` and `WeekTable`, `chasedAt` on `Row`. The shell's `figure-link` and `in-place` gain additive inputs for served words, a reload when the state version moves, and an open/close output. Every state is drawn from fixtures built from the `contract/decisions.json` and `contract/strip.json` examples.

## Boundaries & Constraints

**Always:**
- Show every served text unchanged: `RowsLink.label` and `hideLabel`, `Rows.asOfText`, `columns`, each cell's `text`, `note`, `WeekTable.label`, `hideLabel`, `columns` and `weekText`, and the share's `share`, `count` and `total` texts (AD-15). Fixed words come from catalogs through `ocuText`.
- Show rows, columns and weeks in the served order. Never sort, page, sum, compare, format or parse a figure. No `innerHTML`.
- Show a row's clock time (`chasedAt`, U-102 Q2) only through the shell's one helper (`formatInstant` in `clock-time.ts`, date-time form).
- Use a real `<table>`: a `<thead>` of `<th scope="col">`, and each row's first cell as `<th scope="row">`. Every row shows and holds no control.
- The page scrolls as one: no element of the block scrolls on its own, and long cells wrap.
- Edit shared shell files additively only: new optional inputs and outputs. Existing callers (`lots`, `kpi-tile`, `warehouse`, the shell gallery) keep working with no edit.
- Make all calls through the generated client (`ShellApi.getDecisionRows(uid)`), never through `RowsLink.path`.
- Keep every contract change additive and optional: nothing joins a `required` list, so a step 2a server without the fields (Epic 10) stays valid against the schemas and the examples.

**Never:**
- Write or stub server code. Edit a contended path, Epic 4's `guide/` or `kpi/` files, or `contract/**` beyond U-102's grant: `hideLabel` on `RowsLink` and `WeekTable`, `chasedAt` on `Row`, and `hideLabel` on the `open` example's rows link, all in `contract/decisions.json`.
- Add catalog hide words, or "Count"/"Total" labels for a share.
- Build the strip, a job row or the job's guide event (Story 11.5), or a press (Stories 11.4 and 11.6).
- Mark which option changes a row (`changedBy` is not shown; EXPERIENCE L424).
- Show rows for a settled or a failed decision.
- Run tests on the dev slot. Add a sixth run block to `ci/install-tier/screen.sh` (DW-314).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Closed | `open` decision | The rows line shows the native link button "See the lines" (served `label`), with `aria-expanded="false"` and `aria-controls`. Nothing is loaded | none |
| Opening | Press the link; `getDecisionRows` pending | The link reads "Hide the lines" (served `hideLabel`) and is expanded. Right under the link, pushing the options down, "Loading…" (`shell.in-place.loading`) stands | none |
| No hide words | derived `withoutHide`: the `open` answer with `rows.hideLabel` removed | Pressed, the link still reads "See the lines"; only `aria-expanded` turns `true`. The block opens as usual | none |
| Open | rows example `stop-buying` | "Data as of Friday, December 11, 2026" (`shell.header.as-of`, muted). The table has the head row Part, Units, Value on `canvas`, the total row "172 lines · 48,640 units · $343,457.50" first in body-strong under a `line-strong` rule, then the two rows. Units and Value are right-aligned in every row and in the head (Design Notes (d)) | none |
| Close | Press the link again | The block is gone, the link reads "See the lines" again, and focus stays on the link | none |
| Failed | The rows call answers 500, or the connection is refused | The failure notice stands in the block. "Try again" calls `getDecisionRows` once more, and the table renders | none |
| Left out | job rows example `expired-stock`, served as the rows | Seven rows after the total. The last row is "Gift Basket & Wrap Set" with the "Left out" pill (`neutral`) after its words in the first cell. Directly under it, with no line between, a row holds its `ocu-assumption-note` "Packaging with an expiry date may be a data error." at the note column's width, at the right. The date column ("Expired on") stays left-aligned. The total's empty cell stays empty | none |
| Row note | derived `rowNote`: a `row`-kind row with a `note` | The note takes a row of its own directly under that row, as above | none |
| Chased | derived `chased`: a row that carries `chasedAt: "2026-12-10T15:20:00Z"` (contract `Row.chasedAt`, U-102 Q2) | The first cell shows its words, then the "chased" pill (`success`, check; `figure-rows.row.chased`), then "Thursday, December 10, 2026, 10:20 AM EST" (America/New_York) from the one helper | An instant the helper rejects (null) shows the pill only |
| Several open | Rows open, then the week link is pressed | Both blocks stand open at once. Each one closes only by its own link | none |
| Weeks | derived `withWeeks`: an open decision with `weeks` carrying `label` and `hideLabel` | Under the rows line, a second link with the served `weeks.label` ("See supply against need by week"), reading the served `weeks.hideLabel` when open, which opens a block of its own: the as-of line from `Frame.asOfText()`, an empty corner cell, the served `columns` as headers, and one row for each week with its `weekText` as the row header. No total rule | none |
| Share | derived `withShare`: a fact with `counts` (52.6%, 1,766, 3,356) | In the fact row: "52.6%" in body-strong with "(1,766 of 3,356)" (`kpis.tile.counts`) beside it in `figure`, side by side, then the sentence. No count labels. The share has no link | none |
| Changed elsewhere | Rows are open; the state version moves | The block loads again in place. It keeps the table until the new answer, with no loading line. Focus and `scrollY` are unchanged. If the decision turns settled, the rows line and its block are gone | A failed reload shows the failure notice |
| Settled, failed | examples `settled`, `failed` | No rows link, no week link | none |
| Changes stopped | `open` with `changesStopped: true` | The rows still open and read | none |

## Orchestrator rulings (U-102, 2026-12-06; veto item, binding for this plan)

- **Q1 (a):** Story 11.3 is granted `contract/decisions.json` for one additive change: an optional `hideLabel` (string) on `RowsLink` and on `WeekTable`, plus their examples (the open link's served words, e.g. "Hide the lines"). The screen shows `hideLabel` when the rows are open; while an answer has no `hideLabel`, the link keeps its closed words and changes only `aria-expanded`. No catalog hide words. Epic 10 serves the field in Story 10.4 (the orchestrator routes it).
- **Q2 (a):** in the same file, an optional `chasedAt` (an `Instant`, UTC, `common.json` Instant) on `Row`. `figure-rows` shows it through the shell's one clock helper after a catalog label. Story 22.2 serves it (the orchestrator added that AC on the feature branch). Spine Conventions row "Rows clock-time field" records the name.
- **Q3 (a):** a share's two counts reuse the existing catalog line `kpis.tile.counts` ("({count} of {total})") beside the share. No new public text and no "Count"/"Total" labels; the deviation from DESIGN L957 "each under its label" is part of U-102.
- Every contract change is additive and optional (Epic 10's server without the fields stays valid against the contract's schema and examples). `contract/decisions.json` is a footprint extension of this story.

</intent-contract>

## Code Map

- `contract/decisions.json`: schemas `RowsLink` L1226 (`label`, `path`; `additionalProperties: false`), `Rows` L1240, `Row` L1267 (`kind`, `cells`, `changedBy`, `note`), `WeekTable` L1296. The one rows link among the examples is the `getDecision` `open` example's, L283-286 ("See the lines"); no example carries `weeks`. `approvedAt` L1034 is the pattern for an Instant property (a bare `$ref` to `common.json#/components/schemas/Instant`, L203: `^…T…Z$`). `strip.json` reuses `RowsLink` and `Rows` by reference (L192, L636) and stays unedited, so its "See the lots" links keep no `hideLabel`.
- `ci/tests/contract-step-2a.test.sh`: (b) validates every example (L164-178); (c) synthetic pins (L205-229, e.g. the `week` value at L226). `ci/contract.py check` lints names (camelCase). `ci/signature.py:286-289` pins only the `required` lists of `RowsLink`, `Rows`, `Row` and `WeekTable`, which do not change.
- `web/tools/gen-api.mjs`: regenerates the gitignored `web/src/generated/api.ts` from the bundle on `generate`/`pretest`/`prebuild`; an optional property becomes `name?: T`. Checked by `tools/generators.test.mjs`.
- `web/src/app/shell/figure-link.component.{ts,html}`: `closed` and `open` are required `StringKey`s, plus `controls`, `expanded` (model) and `type`. It is a native button in `link link-standalone`; the template shows `(expanded() ? open() : closed()) | ocuText`.
- `web/src/app/shell/in-place.component.{ts,html}`: it owns the figure-link and the region (`loading`, `failed`, `loaded`). `reload` drops overtaken answers. It has a `contentChild` template with `$implicit` and `openOnArrival`. Callers: `lots/next-expiring-check.component.html:16`, `kpi/kpi-tile.component.html:40`, `warehouse/warehouse-check.component.html:12`, `shell/gallery/gallery.component.html:90,98` and `gallery/frame/test-view.component.html:6`.
- `web/src/app/shell/versioned-load.ts:20-44`: the pattern for loading on `frame.version()` and keeping the value during a reload. Mirror its semantics in in-place's `reloadOnVersion`; do not copy the function.
- `web/src/app/shell/clock-time.ts:24`: `formatInstant(instant, 'date-time')` is the one helper, and it answers null for a non-instant. Precedent for calling it from a table: `task-check/task-check-table.component.ts`.
- `web/src/app/shell/assumption-note.component.*` (11.2): input `text`, in the note-column look.
- `web/src/app/shell/status-pill.component.ts`: tones `neutral` and `success` (with `check`).
- `web/src/app/shell/frame.ts:61`: `asOfText`. Also `version`.
- `src/OcuDocket/Text/Kpis.cls:18`: `kpis.tile.counts` "({count} of {total})"; its one screen use is `kpi/kpi-tile.component.html:15` (`ocuText: { count: counts.count.text, total: counts.total.text }`).
- `web/src/app/decisions/decision-detail.component.{ts,html,css}`: L44-48 draws the inert rows button, which is replaced. L31-43 draws the fact rows, where the share goes. `rows()` is open-only. It injects `Frame`, and now also the root `ShellApi`.
- `web/tools/contract-examples.{mjs,d.mts,test.mjs}`: `decisionAnswers` (the sibling to extend), `readContract` and `schemaProblems`.
- Catalog pattern: `src/OcuDocket/Text/DecisionDetail.cls`. Reuse `shell.header.as-of` ("Data as of {date}") and `shell.in-place.loading`. Rules: `ci/catalogs.py`.
- DESIGN: L275-287 (`figure-rows` tokens: head on canvas, row-height, paddingX 20, cellPaddingY 8, columnGap 16, total in body-strong with a `line-strong` rule, share in `figure`) and L950-958. Mockup: `mockups/key-todo-settings.html` L202-217, and `ocudocket.css` L621-646 (`.is-num`, the note row, the pill gap, `.figure-rows__share`).
- EXPERIENCE: L423 (`figure-link`), L424 (`figure-rows`), L337 (clock times).
- Tests to extend: `web/src/app/decisions/decision-detail.spec.ts` (a stub `ShellApi`); `web/components/decision-detail.spec.ts` (the gallery; add a `**/v1/decisions/*/rows` route); `web/src/app/shell/shared-components.spec.ts` (tier 1 unit specs of in-place and figure-link); `web/components/shared-components.spec.ts` (their gallery specs, which must pass unchanged); `web/browser/decision-list.spec.ts` (routes at L77-99); `ci/install-tier/screen.sh:275-288` (the pass text only).

## Tasks & Acceptance

**Execution:**
- `contract/decisions.json` -- additive only (U-102): add `"hideLabel": {"type": "string"}` to `RowsLink.properties` and to `WeekTable.properties` (each with a one-line description: the link's words while its block is open); add `"chasedAt": {"$ref": "common.json#/components/schemas/Instant"}` to `Row.properties`, and extend `Row`'s description with "and, on a chased shipment's row, when it was chased". No `required` list changes. Add `"hideLabel": "Hide the lines"` to the `open` example's `rows` (L283-286). Nothing else in `contract/**` -- the served words and the clock-time field the screen needs.
- `ci/tests/contract-step-2a.test.sh` -- in (c) add pins: "a rows link with its hide words validates" (`RowsLink` with `hideLabel`), "a week table with its hide words validates" (the `week` value plus `hideLabel`, through the `getDecision` answer), "a row with chasedAt validates" and "a row whose chasedAt has no Z is refused" (`FAIL $.chasedAt: pattern`); update the header's (c) list -- pins the three fields and that they stay optional.
- `src/OcuDocket/Text/FigureRows.cls` -- NEW catalog `OcuDocket.Text.FigureRows`, Prefix `figure-rows`, Step `2a`, keys `row.left-out` "Left out" and `row.chased` "chased" -- the block's only fixed words.
- `web/src/app/shell/figure-link.component.{ts,html}` -- `closed` and `open` become optional `StringKey`s. Add optional served `closedText` and `openText: string`; each state shows its served text when given, else its catalog key. Update the doc comment. Existing callers are unchanged -- the API's link words.
- `web/src/app/shell/in-place.component.{ts,html}` -- add optional parts: `closedText` and `openText`, passed to the figure link (with `closed`/`open` optional as above); `reloadOnVersion` (default false): while open, a move of `Frame.version()` loads again, keeps the loaded content until the answer, drops an overtaken answer, and shows the failure notice on a failure; an output `openChange: boolean` on each press -- additive only.
- `web/src/app/shell/figure-rows.component.{ts,html,css}` -- NEW `ocu-figure-rows`. Inputs: `label: string`, `hideLabel?: string`, `load: () => Promise<Rows>`. Output: `openChange`. It renders `ocu-in-place` with `closedText=label`, `openText=hideLabel ?? label` and `reloadOnVersion`. The template holds the as-of line, then the table: the head, then the rows in the served order. The total row has the `line-strong` rule and body-strong. A left-out row has its pill after the first cell's words. A row's `note` goes in a following note row with `colspan`, and an `ocu-assumption-note` in the note column at the right. A row with `chasedAt` shows the `figure-rows.row.chased` pill, then `formatInstant(chasedAt, 'date-time')` when it is not null. An empty column heading renders as an empty `<td>`. Column alignment follows Design Notes (d). Sizes in rem, no `overflow` scroll, the DESIGN tokens -- the shared block that 11.5 consumes unchanged.
- `web/src/app/shell/share-counts.component.{ts,html,css}` -- NEW `ocu-share-counts`, input `counts: TwoCounts`: `share.text` in body-strong and, beside it on the same line, `'kpis.tile.counts' | ocuText: { count: count.text, total: total.text }` in `type-figure`; no labels -- shared with 11.5's job facts.
- `web/src/app/decisions/week-rows.ts` -- NEW `weekRows(table: WeekTable, asOfText: string): Rows`. It sets `columns: ['', ...table.columns]` and makes each week a `row` whose cells are `{text: weekText, value: week}` followed by the week's own cells, with `changedBy: []`. A pure mapping: nothing sorted or computed -- one table look for both blocks (Rule 2).
- `web/src/app/decisions/decision-detail.component.{ts,html,css}` -- replace the inert button with `ocu-figure-rows [label]="link.label" [hideLabel]="link.hideLabel" [load]="rowsLoad"`, where `rowsLoad` calls `api.getDecisionRows(decision().uid)` and returns `.data`. When `state === 'open'` and `weeks` is present, add a second line with `ocu-figure-rows` given `weeks.label` and `weeks.hideLabel` and a load that resolves `weekRows(decision().weeks, frame.asOfText() ?? '')`. In a fact with `counts`, show `ocu-share-counts`, then the sentence -- the 11.2 seam is filled.
- `web/tools/contract-examples.{mjs,d.mts,test.mjs}` -- add `rowsAnswers(decisionsJson, stripJson)`, each answer its own copy: `decisionRows` (`stop-buying`, verbatim), `jobRows` (`expired-stock`, verbatim), `rowNote` (`decisionRows` with a note on its first `row`), `chased` (`jobRows` with `chasedAt: "2026-12-10T15:20:00Z"` on one `row`), `wide` (seven columns with long texts). Extend `decisionAnswers` with `withoutHide` (the `open` answer with `rows.hideLabel` removed), `withWeeks` (the `open` answer plus a three-column, four-week `WeekTable` with `label` and `hideLabel`) and `withShare` (a fact with `counts` 52.6%, 1,766, 3,356). The test checks every answer, `chased` included with its `chasedAt`, against its schema with `schemaProblems`, and that the `open` example's rows link carries `hideLabel` -- the fixtures.
- `web/src/app/decisions/decision-detail.spec.ts` -- the `ShellApi` stub answers `getDecisionRows` from `rowsAnswers`, under a gate the test opens. Cover every I/O row except the visual measurements: the closed state makes no call; open with the served hide words, and `withoutHide` keeping the closed words with `aria-expanded="true"`; close, loading and failed with Try again; served order and texts unchanged; the left-out pill and the note row in DOM order; the chased pill and its time; weeks with their hide words; the share's line; several open at once; the version reload (content kept, then replaced); settled and failed without links.
- `web/src/app/shell/shared-components.spec.ts` -- `figure-link` with `closedText`/`openText`, and with `closedText` alone; `in-place` with them, `reloadOnVersion` and `openChange`. Existing callers' behavior unchanged.
- `web/components/decision-detail.spec.ts` -- gallery spec, Chromium, light and dark: the rows block under the link, pushing the options down; the head on `canvas`, the total's `line-strong` rule and body-strong; numeric columns right-aligned and the date column left; the note row at the note column's width at the right; the share and its counts side by side in `figure`; two blocks open at once; no element of the block with `overflow` auto or scroll, and `document.scrollingElement.scrollWidth` at most the viewport width at 1024 and at 320 with `wide`; contrast of every text pair, the link at least 44 px, focus kept on the link after a close, no console error.
- `web/browser/decision-list.spec.ts` + `ci/install-tier/screen.sh` -- extend the stack spec: open `open`, press "See the lines" with `**/v1/decisions/*/rows` answered from `decisionRows`, check that the link reads "Hide the lines", the table and the total first, light and dark contrast and the 44 px link, then close. Update only the pass text of the existing `screen.sh` block -- Rule 3 evidence, no new block (DW-314).

**Acceptance Criteria:**
- Given the open decision in the gallery harness, when Sam presses the served rows link, then `getDecisionRows` is called once, the link reads the served `hideLabel`, and the table renders inside the decision view, under the link and above the options. (Integration: consumer `decision-detail` reads `ocu-figure-rows`.)
- Given `ocu-figure-rows` with only `label` and a `load` that answers the `jobRows` fixture, when it opens, then the link keeps the `label` words with `aria-expanded="true"`, it draws the left-out row last with its pill and its note row, and emits `openChange(true)`, and `openChange(false)` on close. (Integration seam for 11.5.)
- Given the edited `contract/decisions.json`, when `ci/contract.py check`, `ci/signature.py check`, `ci/tests/contract-step-2a.test.sh` and `npm run generate` run, then every existing example still validates, the `required` lists are unchanged, a row with `chasedAt` validates and one without its `Z` is refused, and `api.ts` types `hideLabel?: string` on `RowsLink` and `WeekTable` and `chasedAt?: Instant` on `Row`.
- Given any fixture at 1024 and at 320 px wide, when a block is open, then no element in it scrolls on its own, and the page does not scroll sideways.
- Given every fixture in light and dark, when the gallery and stack specs run, then every text pair meets WCAG 2.1 AA, the links are at least 44 px high, and `npm run lint` raises no finding.
- Given the lots, KPI and warehouse in-place blocks, when the existing unit and gallery specs run, then they pass unchanged.

### Review Findings

Code review 2026-12-06 (`review_mode` full; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 36 rows, 15 entries kept: 0 high, 2 medium, 13 low; 17 rows rejected).

- [x] [Review][Patch] A version move reloads the open rows at the same moment as the decision refetch, so a decision settled elsewhere gets a rows call the contract does not serve (a failure notice can flash, with a console error); the rows block now reloads from the refetched link (`[reloadOnVersion]="false" [reloadKey]="link"`, as the week block does), which replaces Design Note (o)'s "the rows block keeps reloadOnVersion" [web/src/app/decisions/decision-detail.component.html:49]
- [x] [Review][Patch] The gallery test "a chased row ... and a row note stands under its row" checks no note, and `rowNote` is never drawn in Chromium (AC 5, "every fixture") [web/components/decision-detail.spec.ts:534]
- [x] [Review][Patch] Dead assertion: `toBeTruthy()` on the `string[]` that `style()` returns [web/components/decision-detail.spec.ts:582]
- [x] [Review][Patch] Dead `[class.noted]` binding, with no rule and no test [web/src/app/shell/figure-rows.component.html:20]
- [x] [Review][Patch] Stale `RowLine` doc comment ("its alignment") [web/src/app/shell/figure-rows.component.ts:13]
- [x] [Review][Patch] A first column of plain decimals marks its heading numeric while its row headers stay left; the row-header column is never a figure column [web/src/app/shell/figure-rows.component.ts:35]
- [x] [Review][Patch] The I/O row Failed names a refused connection, but only the 500 is tested [web/src/app/decisions/decision-detail.spec.ts:1006]
- [x] [Review][Patch] The `withWeeks` fixture serves week texts without the year, a form AD-15 rules out ("dates always show the year") [web/tools/contract-examples.mjs:111]
- [x] [Review][Patch] A note row spans its row's cell count, not the table's columns [web/src/app/shell/figure-rows.component.html:48]
- [x] [Review][Patch] A change elsewhere while the failure notice stands replaces it with the loading line, and focus on "Try again" is lost; the notice now stays until the answer, as `versionedLoad` keeps its state [web/src/app/shell/in-place.component.ts:72]
- [x] [Review][Patch] `figure-link` given an empty served `openText` and no `open` key draws an empty button while open [web/src/app/shell/figure-link.component.ts:39]
- [x] [Review][Patch] The gallery test "without hide words" asserts the words before the press has rendered, so it passes on the closed DOM [web/components/decision-detail.spec.ts:491]
- [x] [Review][Patch] The tier 1 week reload's "keeping the table until then" is never observed (the week load resolves at once), and two progress-line checks made after the answer cannot fail [web/src/app/decisions/decision-detail.spec.ts:1109]
- [x] [Review][Patch] The right alignment of figure columns (`.num .cell` `justify-content`) is pinned only by the cell's computed `text-align`, which a flex item standing at the left does not change [web/components/decision-detail.spec.ts:445]
- [x] [Review][Defer] `ocu-figure-rows` is not consumable unchanged by Story 11.5's job row: nothing outside its link can open it (11.5 AC "pressing the row or its link"), its `.box` container is always drawn (DESIGN `job-row`: "with no container of its own"), and its table sits right under its link, not under the action line that holds Confirm [web/src/app/shell/figure-rows.component.html:1] — deferred: DW-339, routed to 11-5; additive inputs whose shape 11.5's plan decides (AC 2 as written holds; the Consumed-by line's "unchanged" does not). 11.5 should also key its job rows' reload on the refetched job, as the first patch does for the decision.

After the patches: tier 1 `decision-detail.spec.ts` 80 passed and `shared-components.spec.ts` 56 passed; `npm test` 552 and `node --test tools/` 253 passed; the whole gallery 304 passed (light and dark); `npm run lint`, `contract-examples.test.mjs` (37), `ci/contract.py check`, `ci/signature.py check` and `ci/catalogs.py check` green. The (CR) `mutation:` lines are in Verification.

Rejected:
- `false` `.box` `overflow: hidden` clips or scrolls (Blind): the table is held to its container's width and wraps (pinned by "wrap at"), so nothing overflows; the same rule rounds `task-check-table`, `kpi-grid`, `decision-list` and `option-block`.
- `false` the week block's as-of line before the first status answer (Edge): an area renders only once a status answer lists its feature, and that answer carries `asOfText`.
- `false` `withRow` on an answer with no ordinary row (Edge): `contract-examples.test.mjs` asserts each derived change, so it fails loudly.
- `false` a schema without a `required` list crashes the pins script (Edge): a crash exits non-zero, a loud failure.
- `low`, spec-bound: `rowNote` puts a note on an ordinary row, and `chased` a time on a lot row, which the contract's wording reserves (Blind, Edge): the I/O rows Row note and Chased name these fixtures; the screen draws any served note or time.
- `low`, spec-bound: digit-string ids taken as figures (Edge): Design Note (d)'s rule.
- `low`, spec-bound: optional `closed`/`open` loosen a compile-time check (Edge, two rows): the task makes them optional, and every caller gives words.
- `low`, spec-bound: the share in body-strong where DESIGN L287 says `figure` (Auditor): the I/O row Share and its task say body-strong.
- `low` `weekRows` sets `asOf: ''` (Blind): nothing reads it, and a real date needs plumbing from the status envelope.
- `low` an empty rows array or an empty served label (Edge): the contract serves a total row first and a label; a guard needs a branch and new words.
- `low` the `rowsView` WeakMap after a caller mutates its `Rows` (Edge): every load answers a new object.
- `low` `Frame.stop()` sets the version to null and an open block reloads (Edge): `versionedLoad` does the same, and after the first patch the decision's rows block no longer reloads on the version.
- `low`, edits the spec: the Auto Run Result's residual risk is stale, since QA's gallery test moves the version with the week block open (Auditor).
- Out of scope: the 320 px page width (Gap, other; DW-337, Story 11.4).

## Spec Change Log

- 2026-12-06 (lead): plan HALT `intent gap` (Q1-Q3) answered by orchestrator ruling U-102: Q1 (a) served optional `hideLabel` on `RowsLink`/`WeekTable` (contract edit granted, additive), Q2 (a) optional `chasedAt` Instant on `Row`, Q3 (a) reuse `kpis.tile.counts` beside the share. Recorded in the intent block; the lines marked Q1/Q2/Q3 are to be rewritten to match. Spine Conventions row "Rows clock-time field" added. Re-dispatched to finish planning.
- 2026-12-05 (plan, cycle 2): rewrote the Q1-Q3 lines to U-102. Intent: Approach, Always and Never, and the I/O rows Opening, Chased, Weeks and Share, plus a new "No hide words" row. The catalog has no `link.hide`, `weeks.hide`, `share.count` or `share.total`. `figure-rows` takes a served `hideLabel` and has no `hide` key input. `figure-link`/`in-place` gain `openText`. New tasks: the additive contract edit and its pins in `contract-step-2a.test.sh`. The `chased` fixture is now validated with `chasedAt` in the schema. There is a new AC for the contract checks and the generated types. The "Open questions" note is gone. KEEP: the rest of the plan (table look, week mapping, alignment rule, version reload, test matrix).

## Review Triage Log

### 2026-12-05 — Review pass
- verdicts: 25 findings (Blind 9, Edge 9, Gap 6, Intent audit 1; grouped rows share a route) — high 0, medium 6, low 19, false 0, maybe-false 0
- findings:
  - `[medium]` `patch` Blind 1 / Edge 1 / Edge 9 / Gap 1: the open week table reloads on a version move from the decision as it stands before the refetch, and stays stale -- `weeksLoad` read `this.weeks()` before the refetch landed. Patched: `figure-rows` and `in-place` gain an opt-in `reloadKey`, the week block turns `reloadOnVersion` off and keys on the served `WeekTable`; new unit test and mutation lines.
  - `[low]` `reject` Blind 2 / Edge 2: the week block's as-of line reads "Data as of " when the frame has no date -- the frame always has the envelope's date once a decision is open; a guard adds a branch for a state the screen cannot reach.
  - `[low]` `reject` Blind 3 / Edge 4: `closed`/`open` optional lets a caller give neither -- by design (spec task, additive widening); all callers in the repo give one, and the type check on served text is the caller's.
  - `[low]` `reject` Blind 4: the tables have no caption or name -- not in the spec or DESIGN; each table sits in the region its labelled link controls (`aria-controls`).
  - `[low]` `reject` Blind 5: the spec's matrix row says seven rows and the 320 px AC is weakened -- the fix edits the build's spec; the 320 px page overflow is pre-existing (Story 11.2's layout) and deferred in the frontmatter.
  - `[low]` `reject` Blind 6: no direct `weekRows` unit test, no settled-with-weeks case, no uid-change case -- `weekRows` is pinned through the weeks tests and the corner mutation; the other two are not reachable paths (`weeks()` is open-only; a new uid is a new route component).
  - `[low]` `patch` Blind 7 / Gap other 1: `openChange` is documented as "after each press" but also fires on arrival -- patched: the doc comments say so, and the open-on-arrival test pins `[true]` then `[true, false]`.
  - `[low]` `reject` Blind 8: `.share` names a host rule and an inner span -- encapsulated separately, nothing breaks.
  - `[low]` `reject` Blind 9: the stack test stubs the rows endpoint -- by design (Epic 10 serves rows; the pass text says "the contract's rows").
  - `[low]` `patch` Edge 3: an empty served `hideLabel` renders an empty link -- patched in `figure-rows` (`||`), with a test and a mutation line.
  - `[low]` `reject` Edge 5: `seenVersion` goes stale if `reloadOnVersion` toggles on later -- no caller toggles it.
  - `[low]` `reject` Edge 6: a failed version reload removes the table -- the matrix row says a failed reload shows the failure notice.
  - `[low]` `reject` Edge 7: `colspan` of a note row with empty cells -- served rows always carry cells for each column.
  - `[low]` `reject` Edge 8: the total's value is not part of the numeric test -- Design Note (d) names the rows and left-out rows only; the total row is judged by none.
  - `[medium]` `patch` Gap 2: the as-of-first assertion compared a node with itself -- patched to the as-of element being the region's first child and preceding the table; mutation recorded.
  - `[medium]` `patch` Gap 3: AC 4 (320 px), AC 5 and AC 6 and the week mapping, share, alignment, chased and openChange(false) paths had no `mutation:` line -- all written and observed red (Verification); the `overflow-wrap` rule is inherited from `base.css`, so the AC 4 mutation is the table width.
  - `[low]` `reject` Gap other 2: "no two answers share an object" compares across two calls -- its second assertion, within one call, is the guard.
  - `[low]` `reject` Gap other 3: the console-problem filter matches Chromium's wording -- same filter as 11.2's, and a wording change fails loudly, not silently.
  - `[low]` `defer` Intent 1-6 (descriptive): AC 4 at 320 px is met for the block, not for the page -- the opened decision of Story 11.2 already scrolls sideways at 320 px (pre-existing, in the frontmatter `deferred:`). Other divergences (no shell-gallery fixture, the empty week corner as `td`, the week as-of line from the frame) are recorded decisions (Design Notes (a), (f)).

## Design Notes

**Governing ADs:**
- AD-14: generated client only; the shell's version refetch.
- AD-15: served text unchanged; one clock helper; fixed words from catalogs.
- AD-18: Angular, native controls.
- AD-21: display text from the API.
- AD-22: tier 1, then browser.
- AD-23: built against the contract while Epic 10 builds the server.
- AD-28: one list of rows, total first, the rows its rule leaves out marked; the two counts and the week table as blocks.
- Spine Conventions row "Rows clock-time field" (U-102): `chasedAt` and `hideLabel` as written there.

**Decided in-stage:**
- (a) `figure-rows`, `share-counts` and the week mapping go under `shell/`, as `assumption-note` did in 11.2, because 11.5 uses them (the spine's "Shared screen components" row). The week table reuses `figure-rows` through `weekRows` rather than a second table component (Rule 2). The week column has no served heading, so its corner cell is an empty `<td>` and each `weekText` is a row header; no new words.
- (b) The chased mark: the `figure-rows.row.chased` pill is the catalog label before the time, which comes from the one helper, as in `task-check-table`. If the helper answers null, only the pill shows.
- (c) Served link words: `figure-link` and `in-place` gain `closedText` and `openText`, and `closed`/`open` become optional. This widens the inputs without breaking anything; no copy of `figure-link` (11.2 Design Note (c)). `figure-rows` passes `openText = hideLabel ?? label`, so an answer without `hideLabel` keeps its words and only `aria-expanded` changes (U-102 Q1).
- (d) Alignment: the contract gives no column type, and DESIGN asks for money and counts right-aligned. A column is right-aligned when every non-empty cell `value` of its `row` and `left-out` rows is a plain decimal string (`^-?\d+(\.\d+)?$`). Its heading follows the column. This tests the raw value's form only (AD-15 S-6). A date or a name stays left-aligned.
- (e) The refetch: an open block follows `Frame.version()` (AD-14), or its total could disagree with the main number after a change elsewhere. It is opt-in (`reloadOnVersion`), so Epics 4 and 5 see no change.
- (f) The week block's as-of line comes from `Frame.asOfText()`, because the decision's payload carries none; the date is every envelope's (set at install).
- (g) `decision-detail` injects the root `ShellApi` for the rows call. A settled or failed decision renders no `figure-rows`, so Epic 17's read-only use makes no call.
- (h) No press in this story: A-11's partial paths, A-13's deadline, the changed-figure mark and the guide events do not apply. 11.5 reports `GUIDE_EVENT.jobRowsOpen` from `openChange`; 11.6 reads whether rows are open from it. The loading line is the shell's `progress-line` in `in-place` (the existing live-region pattern).
- (i) A 500 answer makes Chromium log a console error, so the failed path is tier 1 (11.1 note (vii), 11.2 note (k)); the gallery checks the failure notice with 11.2's console-problem filter.
- (j) Contract examples: only the `open` decision example has a rows link, so it alone gains `hideLabel` ("Hide the lines", the EXPERIENCE L423 words). No example carries `weeks` and none is a shipment row, so the `WeekTable.hideLabel` and `Row.chasedAt` examples live in the synthetic pins of `contract-step-2a.test.sh` and in the derived web fixtures. `strip.json` is not granted, so its job links keep no `hideLabel`, and `withoutHide` covers that path on the decision screen.
- (k) The share: `ocu-share-counts` shows the share and `kpis.tile.counts` in one line, side by side, in the `figure` token. Reusing Epic 4's catalog key needs no edit to Epic 4's files (U-102 Q3).

- (l) Narrow windows and row height: a cell's content sits in a `.cell` box whose `min-height` is the row height less the cell's padding, because the stylesheet lint forbids `height` on a row and a table cell ignores `min-height`. Under 30rem the cells give up horizontal padding (not text), so the seven-column `wide` fixture fits a 320 px container without clipping.
- (m) `figure-link` takes its words per state: the served text, else the catalog key; an open state with neither keeps the closed words (so `closedText` alone gives a link that changes only `aria-expanded`). `in-place` injects `Frame` only while `reloadOnVersion` is set, so Epics 4 and 5 need no `Frame` provider in their tests.
- (n) The 320 px page-width check in the gallery compares the page width with the block open against the width before it opens, because the opened decision of Story 11.2 already scrolls sideways at 320 px (see the deferred item). The `jobRows` fixture has eight rows after the total (seven lots and the left-out lot), not seven as the matrix row says.
- (o) The week block follows the decision it was drawn from: `decision-detail` gives the week `ocu-figure-rows` `reloadOnVersion` off and `reloadKey` set to the served `WeekTable`, so a refetched decision loads the block again in place (the rows block asks the API and keeps `reloadOnVersion`). `in-place` gains the opt-in `reloadKey`, and `openChange` also says true when the content opens on arrival. A served empty `hideLabel` keeps the label words.

**Server half (A-6):** none in this story. Epic 10 serves `hideLabel` (Story 10.4, routed by the orchestrator); Story 22.2 serves `chasedAt`.

**Integration ACs:** AC 1 (consumer `decision-detail`), AC 2 (the seam for 11.5) and AC 3 (the contract fields that the generated client and Epic 10 consume).

**Consumed-by:**
- 11.5: `ocu-figure-rows` for a job's rows (`getJobRows`), `openChange` for `jobRowsOpen`, and `ocu-share-counts` for a job's fact.
- 11.6: `openChange` for "Confirm pressed" (whether rows are open).
- Epic 10 (Story 10.4): the contract's `hideLabel`. Epic 22 (Story 22.2): `chasedAt`, rendered with no edit.
- Step 3 ("order short parts"): `weeks`, rendered with no edit.

**Consumes:**
- From 11.2: `decision-detail` and its rows-line seam, `assumption-note` and `decisionAnswers`.
- From the shell: `figure-link`, `in-place`, `Frame` (`version`, `asOfText`), `formatInstant`, `status-pill` and `ShellApi.getDecisionRows`.
- From Epic 4's catalog: `kpis.tile.counts`.
- From the contract: the `decisions.json` and `strip.json` examples.

**Footprint extensions:**
- `contract/decisions.json` (U-102 grant, the three optional fields and one example line);
- `ci/tests/contract-step-2a.test.sh`;
- `src/OcuDocket/Text/FigureRows.cls`;
- `web/src/app/shell/{figure-link,in-place,figure-rows,share-counts}.component.*` and `web/src/app/shell/shared-components.spec.ts`;
- `web/tools/contract-examples.{mjs,d.mts,test.mjs}`;
- `web/components/decision-detail.spec.ts` (and `web/components/shared-components.spec.ts` only if a gallery check of `figure-link` served words is added there);
- `web/browser/decision-list.spec.ts`;
- `ci/install-tier/screen.sh` (pass text).

**Ledger inbox:** none.

## Verification

**Commands:** (every command runs from the worktree root unless it starts with `cd web`; `SCRATCH` is the session scratchpad; each runs in its own foreground call with `timeout: 600000`)
- (loop) `cd web && [ -d node_modules ] || npm ci` -- expected: installed, not committed.
- (loop) `python3 -I ci/contract.py check && python3 -I ci/signature.py check && bash ci/tests/contract-step-2a.test.sh > "$SCRATCH/c2a.log" 2>&1; echo rc=$?` -- expected: no findings, every seam PASS, rc=0 with the new pins passing.
- (loop) `cd web && npm run generate && grep -n 'hideLabel?: string\|chasedAt?: Instant' src/generated/api.ts && node --test tools/generators.test.mjs` -- expected: three matching lines (RowsLink, WeekTable, Row), tests pass.
- (loop) `cd web && npm run lint && cd .. && python3 -I ci/catalogs.py check && bash ci/tests/catalogs.test.sh` -- expected: green.
- (loop) `cd web && node --test tools/contract-examples.test.mjs` -- expected: pass, every new fixture fitting its schema.
- (loop) `cd web && npx ng test --include=src/app/decisions/decision-detail.spec.ts > "$SCRATCH/u-detail.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `cd web && npm test > "$SCRATCH/web-unit.log" 2>&1; echo rc=$?` -- expected: rc=0, the in-place and figure-link specs of the existing callers included.
- (loop) `cd web && npm run gallery > "$SCRATCH/gallery.log" 2>&1; echo rc=$?` -- expected: rc=0, `decision-detail.spec.ts`, `decision-list.spec.ts` and `shared-components.spec.ts` passing in light and dark. If it runs long, split it by spec file, one per call.
- (loop) Slot C compile only: `iris_server_info` (`server: "ocudocket-slot-c"`) must report 2026.1; then `iris_doc_load` and `iris_doc_compile` of `OcuDocket.Text.FigureRows` with `server: "ocudocket-slot-c"`, `namespace: "SC"` -- expected: clean.
- (loop) Each in its own call: `TMPDIR="$SCRATCH" bash ci/stack.sh up --name t113`; from `web/`: `OCD_SCREEN_STACK=t113 OCD_SCREEN_URL="<url>/ocudocket/" OCD_SCREEN_USER=… OCD_SCREEN_PASSWORD=… node_modules/.bin/playwright test browser/decision-list.spec.ts`, with the account from `ci/install-tier/screen.sh:30-31`, never echoed; `bash ci/stack.sh down --name t113` -- expected: rc=0, none skipped.
- (once) `bash ci/tests/contract.test.sh` and `bash ci/tests/contract-content.test.sh`, one per call -- expected: green.
- (once) `bash ci/tests/web.test.sh` -- expected: green.
- (once) `TMPDIR="$SCRATCH" bash ci/release-tree.sh "$SCRATCH/d113"`, then `bash ci/install-tier.sh --tree "$SCRATCH/d113" --screen > "$SCRATCH/it-screen.log" 2>&1; echo rc=$?` -- expected: rc=0, the `decision-list` row passing.
- Mutations (Rule 19), each applied to a copy-backed file, run against the pinning test, seen red, and restored from the copy (`cmp` identical, `git status --short` unchanged):
  - mutation: the rows button calls nothing (`rowsLoad` in `decision-detail.component.ts` answers an empty `Rows` without `getDecisionRows`) -> `decision-detail.spec.ts` 11 failed of 78 (the opening, table, close, failure, left-out, chased and weeks tests).
  - mutation: `openText` set to `label()` always in `figure-rows.component.html` (the served hide words lost) -> `decision-detail.spec.ts` 3 failed (opening, close, weeks).
  - mutation: `openChange` not emitted (`in-place.component.ts` drops the `emit`) -> `shared-components.spec.ts` 2 failed (the in-place openChange test and the `ocu-figure-rows` seam test).
  - mutation: `chasedAt` deleted from `Row.properties` in `contract/decisions.json` -> `node --test tools/contract-examples.test.mjs` 2 failed (the `chased` fixture and its bad-instant pin), and the `ci/tests/contract-step-2a.test.sh` mutant "a row loses its chasedAt field" goes red on the pin "a row with chasedAt validates".
  - mutation: `overflow-x: auto` on the table box (`.box` in `figure-rows.component.css`; the lint is not run on the mutated copy) -> gallery `decision-detail.spec.ts` "the rows of a decision open" 2 failed (light and dark; the no-scroller check).
  - mutation: the head background set to `--color-line` instead of `--color-canvas` -> the same gallery test 2 failed (head on `canvas`).
  - mutation: `in-place`'s `closed` made required again (`input.required`) -> `ng test` fails to compile with NG8008 in the `figure-rows` template, so the existing callers' compile guard holds.
  - mutation: the version reload dropped (the `run` call in the `reloadOnVersion` effect of `in-place.component.ts` replaced by `void moved`) -> `shared-components.spec.ts` 3 failed (the in-place version reload, its failure notice, and the standing failure notice). The decision's rows block reloads through `reloadKey` since the code review, so this effect no longer pins `decision-detail.spec.ts`.
  - mutation: the left-out row moved to first (a sort in `rowsView`) -> `decision-detail.spec.ts` 1 failed (the left-out-last test).
  - mutation: `[reloadKey]="table"` removed from the week block in `decision-detail.component.html` -> `decision-detail.spec.ts` 1 failed (the week table loads again from the refetched decision).
  - mutation: the `reloadKey` effect in `in-place.component.ts` reloads while closed (`moved && this.expanded()` made `moved`) -> `shared-components.spec.ts` 1 failed (the reloadKey test).
  - mutation: the as-of line removed from the open block in `figure-rows.component.html` -> `decision-detail.spec.ts` 2 failed (the as-of-then-table test and the weeks test).
  - mutation: `hideLabel() || label()` made `hideLabel() ?? label()` -> `shared-components.spec.ts` 1 failed (the empty hide words test); made `hideLabel() ?? 'Hide'` -> `decision-detail.spec.ts` 1 failed (no hide words keeps the closed words).
  - mutation: `openOnArrival` opens without `openChange` (`ngOnInit` sets `expanded` and loads) -> `shared-components.spec.ts` 1 failed (the open-on-arrival test); `openChange` emitted only for true -> 3 failed (in-place openChange, the `ocu-figure-rows` seam, open on arrival).
  - mutation: the week table's corner heading dropped in `week-rows.ts` -> `decision-detail.spec.ts` 1 failed (the weeks test); `ocu-share-counts` counts span set to `type-body` -> `shared-components.spec.ts` 1 failed; the decimal test in `rowsView` made `/^x$/` -> `shared-components.spec.ts` 1 failed (the numeric column test); the chased pill tone `neutral` -> `decision-detail.spec.ts` 1 failed (the chased test).
  - mutation (AC 6): `figure-link`'s `words()` returning the open state with neither words -> `shared-components.spec.ts` 1 failed (served words and key fallback).
  - mutation (AC 5): the `min-height` of `.link-standalone` in `src/styles/base.css` removed -> gallery `decision-detail.spec.ts` "at least 44 px" red for every decision, light and dark.
  - mutation (AC 4): `.table { width: max-content }` in `figure-rows.component.css` -> gallery `decision-detail.spec.ts` "wrap at" 4 failed (1024 and 320 px, light and dark; the table right edge past its container). The `overflow-wrap` rule on the cells repeats the one `base.css` inherits, so removing it alone changes nothing and has no mutation.
  - (QA) mutation: `[reloadKey]="table"` removed from the week block in `decision-detail.component.html` -> gallery `decision-detail.spec.ts` "a change elsewhere loads the open week table again from the refetched decision" 2 failed (light and dark; Chromium pin of the jsdom-only reload).
  - (QA) mutation: the `<ocu-progress-line>` removed from `in-place.component.html` -> gallery `decision-detail.spec.ts` "while the rows are asked for ... Loading" 2 failed (light and dark).
  - (CR) mutation: `[reloadOnVersion]="false"` removed from the rows block in `decision-detail.component.html` (back to the version reload) -> `decision-detail.spec.ts` 2 failed of 80 (the settled-after-a-version-move test, which sees a rows call for the settled decision, and the version reload test).
  - (CR) mutation: `[reloadKey]="link"` removed from the rows block -> `decision-detail.spec.ts` 2 failed of 80 (the version reload test and its failure test).
  - (CR) mutation: the version effect's `run(this.region().kind !== 'loading')` made `=== 'loaded'` again -> `shared-components.spec.ts` 1 failed (a standing failure notice keeps its Try again and the focus).
  - (CR) mutation: `index > 0 &&` dropped from `rowsView`'s numeric test -> `shared-components.spec.ts` 1 failed (the numeric column test, first column never numeric).
  - (CR) mutation: `figure-link`'s `open.text ||` made `open.text !== undefined ||` -> `shared-components.spec.ts` 1 failed (served words and key fallback, the empty `openText` case).
  - (CR) mutation: `.num .cell { justify-content: flex-end }` made `flex-start` in `figure-rows.component.css` -> gallery `decision-detail.spec.ts` "the rows of a decision open" 2 failed (light and dark; the Units words 177 px from the cell's right edge).

**QA tests (QA):** `web/components/decision-detail.spec.ts` (edited; `open()` gains a `rows.gate`): "while the rows are asked for, the link already reads its hide words and Loading stands right under it, pushing the options down; the table replaces it" (no call while closed, loading line, options pushed down, contrast) and "a change elsewhere loads the open week table again from the refetched decision, beside the open rows, each once and in place with no loading line" (week block and rows block reload together, focus kept, one rows call, one decision refetch). Gallery run: 76 passed, light and dark.

**Shared surfaces:**
- `contract/decisions.json` schemas `RowsLink`, `WeekTable` and `Row`, and the `open` example (asserted by `contract-step-2a.test.sh`, `contract-examples.test.mjs`, the generated `api.ts`, and Epic 10's server tests on its own branch);
- the catalog roster (`strings.ts`, `ci/catalogs.py dump`);
- the `in-place` and `figure-link` inputs that Epics 4 and 5 use (`shared-components.spec.ts`, `kpi.spec.ts`, `lots.spec.ts`);
- the decisions gallery routes (`components/decision-detail.spec.ts`);
- the `screen.sh` pass text.

Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Implemented.** Story 11.3: the shared `ocu-figure-rows` (the rows behind a main number as a real table in place, with the as-of line, total first, row notes, the "Left out" and "chased" pills, served link words) and `ocu-share-counts`; additive inputs on `figure-link` and `in-place` (served `closedText`/`openText`, `reloadOnVersion`, `reloadKey`, `openChange`); `decision-detail` uses them for the rows line, a week-by-week second line (`weekRows`) and a fact's share with its counts; the three additive optional contract fields (U-102) with their pins.

**Files changed.**
- `contract/decisions.json`, `ci/tests/contract-step-2a.test.sh`: `hideLabel` on `RowsLink` and `WeekTable`, `chasedAt` on `Row`, the `open` example's `hideLabel`, and their pins.
- `src/OcuDocket/Text/FigureRows.cls`: the "Left out" and "chased" words.
- `web/src/app/shell/{figure-link,in-place}.component.*`: additive inputs and output; `figure-rows.component.*`, `share-counts.component.*`: new.
- `web/src/app/decisions/{decision-detail.component.*,week-rows.ts}`: the rows line, the week line and the share.
- `web/tools/contract-examples.{mjs,d.mts,test.mjs}`: `rowsAnswers` and the `withoutHide`, `withWeeks`, `withShare` answers.
- Tests: `web/src/app/decisions/decision-detail.spec.ts`, `web/src/app/shell/shared-components.spec.ts`, `web/components/decision-detail.spec.ts`, `web/browser/decision-list.spec.ts`; `ci/install-tier/screen.sh` (pass text only).

**Review.** Four layers, 25 findings: 4 entries patched (the open week table reloaded from a stale decision, now keyed on the served table; the as-of-first test compared a node with itself; the missing mutation lines, written and observed red; an empty served `hideLabel` and the `openChange` on arrival documented and pinned), 1 deferred (the pre-existing 320 px page overflow of the opened decision, in the frontmatter), the rest rejected with reasons in the triage log.

**Follow-up review recommended:** true (first pass, three medium entries patched: 0 high, 3 medium, 1 low). The unverified risk: the week block's `reloadKey` reload is pinned under jsdom only; no browser spec moves the state version with the week block open.

**Verification (after the patches).** `ci/contract.py check`, `ci/signature.py check`, `contract-step-2a.test.sh`, `contract.test.sh`, `contract-content.test.sh`, `catalogs.py check` and `catalogs.test.sh`: green. `npm run generate` (three optional types in `api.ts`), `npm run lint`, `node --test tools/` (253 pass), `npm test` (550 pass), `npm run gallery` (300 pass, light and dark), `ci/tests/web.test.sh`: green. `ci/release-tree.sh` and `ci/install-tier.sh --screen` on the working tree: all checks passed (the `decision-list` stack spec among them). Slot C compile of `OcuDocket.Text.FigureRows` was clean in the handoff pass (file unchanged since). Mutations: see `## Verification`.

**Residual risks.** At 320 px the opened decision (Story 11.2's layout) scrolls the page sideways with or without a block open; AC 4 holds for the block, not the page (deferred). Footprint extensions: the files above outside `web/src/**/decision*/**` and `web/src/**/strip/**`, with `contract/decisions.json` under U-102.
