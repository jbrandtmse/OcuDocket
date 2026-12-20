---
title: "Story 30.25: Make the home view, a decision's page, the confirm step and the log readable on a phone"
type: 'bugfix'
created: '2026-12-19'
status: 'done'
baseline_revision: 'cf0adc443b5d953c7745ee2f7c7e60dfb39be419'
baseline_commit: 'cf0adc443b5d953c7745ee2f7c7e60dfb39be419'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** At 390 px (and 600 px) the home view's decision list cannot be read: the row's grid keeps its fixed deadline, money and chevron tracks (`0px 264px 144px 28px` at 390, `34px 264px 144px 28px` at 600), so titles and the group heading ("Today") stand one letter per line, and the money and chevron are clipped off the right edge by the list's `overflow: hidden`. The KPI grid stays three across and breaks words and figures mid-word ("separat / ely", "52.6 / %"), and on a decision's page the opened "See the lines" and week tables keep all their columns, so cells 17 to 50 px wide break words and amounts ("$343,45 / 7.50"). The earlier narrow checks only looked for sideways scrolling, which the clipping hides, so they passed.

**Approach:** Below 48rem, on screen only, let the same parts take more lines instead of more columns: the decision row stacks (title; deadline and money on one line; the recommended option), its group heading puts the column labels on a line under its name, the KPI grid goes one across (definitions stack their terms), and the figure-rows table stacks each line with every value after its column heading. CSS plus one attribute; no text changes. Tests measure what the judge saw (whole words, the row's shape, money on screen) at 390 and 600 px and pin today's layout at 768 and 1366 px.

## Boundaries & Constraints

**Always:**
- Every new rule sits in `@media screen and (width < 48rem)` (the 48rem precedent of `job-row.component.css:69`, `option-block.component.css:142`, `decision-detail.component.css:142`). At 768 px and wider, and in print at any paper size, the computed layout is byte-for-byte today's.
- Nothing is hidden, added or reordered: every element shown today at 390 px is still shown, in the same reading order. The stacked table shows each value after its column heading, taken from the API's existing column heading (no new string).
- Words wrap at spaces (a break right after a hyphen is a word break); amounts and counts in the decision row, the KPI figure and the stacked table's numeric cells stay on one line.
- The new tests sit in files the default runs already pick up: the gallery (`web/components/*.spec.ts`, `npm run gallery`, run by `ci/tests/web.test.sh`, tier 1) and the browser spec the install tier runs (`web/browser/guide-part1.spec.ts`, `ci/install-tier/settings.sh:95`). Each test title this story adds or extends contains `phone width`.
- Non-ASCII in code only as escapes (Rule 14); comments state the contract, not the history.

**Never:**
- No change to any catalog string, template text, `README`, or the narrow line "This screen is designed for a tablet on its side or a laptop. In a narrower window it wraps." (it stays and becomes true).
- No change to `body { overflow-wrap: anywhere }` in `web/src/styles/base.css` (every view relies on it); fix the parts, not the global rule.
- No sideways scroll inside a box (no `overflow: auto` table); no `display: none` on anything shown today; no second text for a narrow window.
- Not in this story: the header and guide filling the first 390 px screen; the "See the lines" amounts that break at 1366 px (Story 30.29); the week and line tables at 768 px; widths under 390 px beyond today's no-sideways checks.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| List at 390 / 600 | Gallery `?decisions#/`, `lists.fullPlan`, guide hidden | Each row: title over the full row width less the chevron (width at least half the row), no title word on two lines; deadline under the title with the money on the same line, right-aligned, one line, inside the window; option under them; chevron inside the window. Group heading name on one line; "Deadline" and "Money at risk" on the line under it, the money label's right edge within 1 px of the row money's right edge. No sideways scroll | Mutation: drop the row's media block, red |
| List at 768 / 1366 | Same | Row and heading `grid-template-columns` equal today's measured literals (`202px 264px 144px 28px` at 768, `554px 264px 144px 28px` at 1366 in the gallery harness; confirm in the red run); the deadline stands beside the title | Mutation: `48rem` to `49rem`, red at 768 |
| List printed narrow | Viewport 600, `emulateMedia({ media: 'print' })` | Row grid keeps four tracks | Mutation: drop `screen and`, red |
| KPIs at 390 / 600 | Gallery `?kpi#/`, `PLAN_8`, then every Definition open | One tile per row, each as wide as the grid (within 1 px), in served order; no word on two lines in the grid; each figure on one line; terms of an open definition stand above their texts | Mutation: drop the grid's media block, red |
| KPIs at 768 / 1366 | Same | Three tracks and the span rule (`expectLaidOut(PLAN_8)`) | Breakpoint mutation, red at 768 |
| Decision page at 390 / 600 | `open` (rows `decisionRows`) and `withWeeks` (rows `wide`), every rows link opened, then (on `open`) Approve to the large-amount step, as the DW-337 sweep does | No sideways scroll; table head row not displayed; every non-first cell with a heading shows it as a muted label before its value; numeric values on one line; no word on two lines anywhere in `ocu-decision-detail` or the step (text in visually hidden `.spoken` elements skipped) | Mutation: drop figure-rows' media block, red |
| Decision page at 768 / 1366 | Same, one rows link open | Table displays as a table with its head row; no cell has a label | Breakpoint mutation, red at 768 |
| To do and watch at 390 / 600 | Gallery strip harness, a job row's rows opened, then its Confirm step | No word on two lines in the opened table or the step; no sideways scroll | Same figure-rows mutation, red |
| Decision log at 390 / 600 | Gallery `?log` harness (131/8 fixture) | No word on two lines in any entry; no sideways scroll (green today: a guard) | none |
| Real stack at 320 / 375 | `browser/guide-part1.spec.ts` DW-346 home test, stack with steps 1 and 2a | Every decision title keeps whole words; every row's money and chevron end inside the window | Red on the stack before the CSS, green after reload |

</intent-contract>

## Code Map

- `web/src/app/decisions/decision-row.component.css:6-66` -- the row grid `minmax(0,1fr) deadline money 28`; `.money` already `nowrap`; `.option` spans 1/4, `.chevron` col 4 rows 1/3. Add the stacked block here.
- `web/src/app/decisions/decision-row.component.html` -- cell order title, deadline, money, option, chevron (no change).
- `web/src/app/decisions/deadline-group.component.css:6-17` -- the heading shares the row's four tracks; `.name` is the h2 that goes vertical. Add the stacked heading.
- `web/src/app/decisions/decision-list.component.css:6-13` -- `.list { overflow: hidden }`: why the money is clipped, not scrolled.
- `web/src/app/kpi/kpi-grid.component.css:15-23` -- `repeat(3, minmax(0, 1fr))`.
- `web/src/app/kpi/kpi-tile.component.ts:22` -- host binding sets inline `grid-column: span N`: an inline style beats a stylesheet rule, so the narrow rule on `ocu-kpi-tile` in the grid needs `grid-column: 1 / -1 !important` (precedent: `styles/print.css`). Leave the binding: `src/app/kpi/kpi.spec.ts:192,355,483,492` pin `style.gridColumn`.
- `web/src/app/kpi/kpi-definition.component.css:28-36` -- `.term` is `10rem minmax(0,1fr)` unless `.stacked` (span 1 only); stack it below 48rem as well.
- `web/src/app/shell/figure-rows.component.html:19-44` / `.css:8-14,41-115` -- the shared lines table (decision page rows and weeks, strip job rows). Add `[attr.data-label]` on each non-first `td` (the column's heading, `null` when empty) and the stacked block.
- `web/src/app/log/pack-list.component.css:86-150` -- the sibling stacked table (container query, head row hidden, label then value, numbers at the line's end): the pattern figure-rows follows.
- `web/src/styles/base.css:19` -- `overflow-wrap: anywhere` on body: why min-content collapses to a letter.
- `web/src/styles/print.css` -- printed list: keep it untouched by using `screen and`.
- `web/components/stub.ts` -- shared gallery helpers (`box`, `style`, `boxesOf`); add the whole-word helper here.
- `web/browser/guide-part1.spec.ts:268-283` -- the inline "no word drawn on more than one line" check of the header readout: the sibling to generalize. Its DW-346 home test (`:307`) and DW-652 test run at 320/375; the home test is the earlier narrow check that passed.
- `web/components/decision-list.spec.ts:57-88,179` -- `open(page, lists.x)`, `drawn`, the 560 px count test; add the phone-width tests here.
- `web/components/kpi-tiles.spec.ts:43-79,112` -- `open(page, plan)`, `expectLaidOut`, the definition test.
- `web/components/decision-detail.spec.ts:179,499,669-690,1302-1345` -- `viewportWidthsBelowTheBreakpoint` (leave it), `pageWidth`, the 320 px seven-column test (must stay green stacked), the DW-337 sweep and `step(page)`, `pressApprove`.
- `web/components/strip.spec.ts:503-523` -- the 320-767 sweep with an opened job row; `open(page, strips.withSoftGoods, { guide: false })`, `jobRow`, `link`, `confirmButton`, `stepOf`.
- `web/components/pack-list.spec.ts:41-50` -- `open(page, address)` on the log harness.
- Evidence: `~/git/contests/contest-50/reviews/mock-judging-2026-12-19/voter.md` finding 1; shots `10`, `11`, `36` (broken), `34`, `35` (fine). Probe (plan stage, gallery at HEAD 44ddd21e): list broken at 390 and 600 as above; decision page top, options, large-amount step and log fine at 390; opened lines tables broken at 390 and 600.

## Tasks & Acceptance

**Execution:**
1. `web/components/stub.ts` -- add `wordsOnTwoLines(locator)` (returns the words of the locator's subtree drawn on more than one line; skips text in visually hidden elements; a break right after `-` does not count), generalized from `browser/guide-part1.spec.ts:268-283`; make that spec use it. -- one helper, Rule 2.
2. Tests first, then run them red: `web/components/decision-list.spec.ts`, `kpi-tiles.spec.ts`, `decision-detail.spec.ts`, `strip.spec.ts`, `pack-list.spec.ts` -- add the `phone width` tests of the matrix (390 and 600, guide hidden, plus the 768/1366 pins and the print case). `web/browser/guide-part1.spec.ts` -- extend the DW-346 home test at 320/375 with the matrix's last row. Record each red (log line) in the spec before any CSS; bring up stack `e3025` and record the browser red now (Verification).
3. `web/src/app/decisions/decision-row.component.css` -- stacked row: tracks `minmax(0, 1fr) auto var(--spacing-28)`; title cols 1-2 row 1; deadline col 1 row 2; money col 2 row 2 (right, nowrap); option cols 1-2 row 3; chevron col 3 rows 1-3, centered. 
4. `web/src/app/decisions/deadline-group.component.css` -- stacked heading on the same three tracks: name cols 1-2 row 1; the deadline label col 1 and the money label col 2 (right) on row 2.
5. `web/src/app/kpi/kpi-grid.component.css`, `kpi-definition.component.css` -- one track; every tile full width (`!important` over the inline span); definition terms stacked.
6. `web/src/app/shell/figure-rows.component.html`, `.css` -- `data-label` on non-first `td`; stacked block: table, rows and cells `display: block`, head row `display: none`, each line one block with the hairline between lines, `td[data-label]::before { content: attr(data-label) }` in `ink-muted` at the label type, numeric values `white-space: nowrap` at the line's end, first cell as the line's lead; note rows keep their place under their line.
7. Rerun the step-2 tests green; run the mutations of Verification; then the (once) commands.

**Acceptance Criteria:**
- Given the web client at 390 px and at 600 px, when the home view, a decision's page (with its lines and weeks open), the large-amount step, a job row's opened lines and its Confirm step, and the decision log are shown, then no word of their text is drawn on two lines, the decision row's money and chevron are inside the window, and the page does not scroll sideways (matrix rows 1, 4, 6, 8, 9).
- Given the same parts at 768 px and 1366 px, when they are measured, then the row and heading grid tracks equal today's literals, the KPI grid keeps three tracks and the span rule, and the lines tables keep their head row and no labels (rows 2, 5, 7).
- Given a print of the list from a 600 px window, when it is laid out, then the row keeps its four tracks (row 3).
- Given the stack with steps 1 and 2a, when the DW-346 home test runs at 320 and 375 px, then titles keep whole words and money and chevron end inside the window (row 10).
- Given the change, when `git diff` is read, then no catalog, template text, README or `base.css` line changed.

### Review Findings

Code review 2026-12-19 (stage cr, full tier, layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 25 raw findings (24 from the layers, 1 from the reviewer's accessibility check), 12 entries after grouping (0 high, 2 medium, 10 low), all patched; 9 rejected; 0 deferred. F-14 after the patches: tier 1 python unit rc 0 (2129 tests, no FAIL/ERROR), `ci/static-checks.sh` rc 0; whole gallery 182 + 194 + 217 passed; `ng test` 1152 passed; `node --test tools/` 292 passed; lint and `ng build` rc 0; AC 5 search check rc 0. Each entry: severity; fix-risk; footprint; spec-status.

- [x] [Review][Patch] Stacked lines show a column heading with no value after it when the cell's text is empty (medium; fix-risk low, one binding; in-story; clear). Probe at 390 px: the `wide` total line reads "Description", "Location", "Expired on", "Next step" with nothing after, and the strip's `remove-expired-stock__all` total line (the contract's real `expired-stock` rows) reads "Expired on" alone; Chromium's accessible names carry the same bare labels. The sibling pack-list draws neither label nor value for an empty cell. The test's `readTable` required the label on empty cells. [web/src/app/shell/figure-rows.component.html:38]
- [x] [Review][Patch] The list test checks the money and chevron against the window, not the list that clips them; `chevron.left >= rowBox.left` cannot fail (medium; fix-risk low, test only; in-story; clear). `.list { overflow: hidden }` clips about 25 px inside the window at 390 px, so a small overflow of the row would pass. [web/components/decision-list.spec.ts:478-481]
- [x] [Review][Patch] A total line served first keeps its line-strong top rule under the box's border: a double rule at the top of the stacked table (low; fix-risk low, one rule; in-story; clear). Probe at 390 px: box border 1px line, first line `total` 1px line-strong. [web/src/app/shell/figure-rows.component.css:143-146]
- [x] [Review][Patch] Nothing pins a wide tile's definition terms at 768 px; a `48rem` -> `49rem` drift in `kpi-definition.component.css` would stack them and stay green (low; fix-risk low, test only; in-story; clear). Probe: at 768 px tile 6's texts stand beside their terms. [web/components/kpi-tiles.spec.ts:358-366]
- [x] [Review][Patch] The narrow first/last-child padding rules and the note-row padding rule repeat what `tbody tr th, tbody tr td { padding: 0 }` already does under Angular's emulated encapsulation (low; fix-risk low, deletion; in-story; clear). [web/src/app/shell/figure-rows.component.css:158-173]
- [x] [Review][Patch] The no-sideways-scroll check is written out four more times, one copy named `sideways` that is true when the page does not scroll sideways (low; fix-risk low, test only; in-story; clear; Rule 2). One helper in `stub.ts`. [web/components/decision-detail.spec.ts:1358, strip.spec.ts:841, decision-list.spec.ts:452, kpi-tiles.spec.ts:352]
- [x] [Review][Patch] The heading's 768 literal and print track count have never been seen red: the row's mutations stop at the row's assertion first (low; fix-risk low; in-story; clear; Rule 19 mutation lines). [web/src/app/decisions/deadline-group.component.css:56]
- [x] [Review][Patch] The print test's `boxesOf(rows).length === 5` counts DOM nodes, whatever the printed layout (low; fix-risk low, deletion; in-story; clear). [web/components/decision-list.spec.ts:528]
- [x] [Review][Patch] Task 3's chevron "rows 1-3, centered" is not pinned: dropping `grid-row: 1 / 4` keeps every horizontal assertion green (low; fix-risk low, one assertion; in-story; clear). [web/src/app/decisions/decision-row.component.css:113-116]
- [x] [Review][Patch] Two new test comments state the layout as history ("as they were", "as it was") (low; fix-risk low; in-story; clear; Rule 14). [web/components/decision-list.spec.ts:449, decision-detail.spec.ts:1353]
- [x] [Review][Patch] The header comment of the browser spec still says DW-346 checks only sideways scroll at 320 and 375 px (low; fix-risk low, comment; in-story; clear). [web/browser/guide-part1.spec.ts:19-20]
- [x] [Review][Patch] AC 1 names the home view, but the decision count, the strip's closed rows and the KPI section heading are not measured at 390/600 (low; fix-risk low, guard assertions; in-story; clear). Probe: none of them breaks a word today. [web/components/strip.spec.ts:839-851, kpi-tiles.spec.ts:336]

Patches applied (12 of 12, 2026-12-19):
- Empty values: `[attr.data-label]` is `null` when the cell's text is empty (`figure-rows.component.html:38`); `readTable` checks every empty value has no label (decision-detail) and the strip test checks the expired-stock total line has none. Accessible names follow: no bare heading is read either.
- Row edge: the list test checks `money.right` and `chevron.right` against the row (the list's clip edge) and that the chevron is centered down the row; the cannot-fail `chevron.left >= rowBox.left` is gone. The browser DW-346 test keeps the window edge matrix row 10 names.
- Top rule: `tbody tr:first-child { border-top: 0 }` now follows `tbody tr.total`; the decision-detail phone test checks the first line has no top rule.
- Definitions: the KPI 768/1366 pin opens tile 6's definition and checks each text stands beside its term.
- Repeated padding rules: the narrow first/last-child block and the note-row `padding: 0` are deleted; measured at 390 px every stacked cell's padding is 0 (`tbody tr th, tbody tr td` wins under emulated encapsulation), so the earlier triage line on the first/last-child inset described a rule that changed nothing.
- `noSideways(page)` lives in `stub.ts` and replaces the four copies (decision-detail, strip, decision-list, kpi-tiles); pack-list's older `noOverflow` is left as it was.
- Print test: the DOM-count line is deleted (and the unused `boxesOf` import).
- Comments: the list and decision-page test headers state the layout from 768 px and in print; the browser spec header names what DW-346 now checks.
- Home view: the strip phone test checks whole words in `ocu-decision-count` and `ocu-todo-strip` before opening the job row; the KPI phone test checks `ocu-kpi-grid` (heading included).
- Mutation lines for the heading (768, print), the chevron, the option wrap, the definitions (768), empty values, the first rule and the row edge are under `## Verification`, each observed red.
- Stack: not re-run. The patches change the lines table (template and CSS), gallery tests and one comment of the browser spec; the DW-346 home test reads the decision rows only, whose CSS (`decision-row`, `deadline-group`) is unchanged since its red-then-green run on `e3025`.

Rejected:
- The first column's heading ("Part") is not shown below 48rem (acceptance): spec-bound, task 6 and matrix row 6 hide the head row; the sibling pack-list does the same. by-design.
- The install tier now checks whole words at 320 px although the Never list scopes out widths under 390 px (acceptance): matrix row 10 asks for exactly that check; spec-bound.
- `::before` labels are not measured by the whole-word helper (edge): a label is a short column heading and a flex item that wraps to its own line before it could break inside a word at 390 px or wider; the fix adds guards. low, unlikely.
- A break after an en dash, an em dash or U+2010 would count as a broken word (edge): no catalog under `src/OcuDocket/Text` holds one; theoretical, real only if a served title gains such a dash.
- At 320 px with six-figure money the deadline column is about 53 px wide (edge): widths under 390 px are outside the story (Never; Decided in-stage); spec-bound.
- A nowrap number wider than the stacked line would be clipped by `.box` (edge, blind): at 390 px the widest served amount ("$343,457.50") fits with room to spare; theoretical, real only for amounts over about 250 px.
- The KPI grid has no print pin (edge): false, `styles/print.css:25` hides `ocu-kpi-grid` in print.
- AC 4's money and chevron checks on the stack were never seen red (gap): Rule 19 asks one mutation per AC; AC 4's pinning title check went red on stack `e3025`, and the gallery's money and chevron checks went red at 485 and 529 px.
- Screen readers lose the table (orchestrator question): false for Chromium, measured at 390 px: the stacked table keeps its table, row, rowheader and cell roles, and each cell's name is its heading then its value ("Units 48,640 units"); only the column headers go, as in the shipped pack-list. Safari is the rehearsal's hand check (AD-22). (inference for Safari)

## Spec Change Log

## Review Triage Log

### 2026-12-19 — Review pass
- verdicts: 17 rows (findings of the four layers grouped by root cause; each row names the layers) — high 0, medium 0, low 14, false 2, maybe-false 0, plus 1 descriptive row
- findings:
  - `[low]` `[patch]` (edge, blind, gap) The stacked block's `padding: 0` loses to `th:first-child` / `td:last-child` (higher specificity), so the lead and last value keep a second 20 px inset — fixed: added the first/last-child zeroing rule in the media block of `figure-rows.component.css`.
  - `[low]` `[patch]` (blind, edge, gap) The `:host` custom-property override in the media block undoes the existing `max-width: 30rem` narrow-padding rule (and `--cell-gap` was unused) — fixed: the override is removed, so below 30rem the lines keep the 8 px edge.
  - `[low]` `[patch]` (gap) Print is pinned only for the list — fixed: decision-detail.spec.ts "phone width print" (600 px, print media: a table with its head row); mutation recorded.
  - `[low]` `[patch]` (gap) Missing mutation lines for the KPI and lines 768 pins, the heading block, the definition block — fixed: run and recorded in `## Verification`; the log guard is green by design and carries none.
  - `[low]` `[patch]` (gap) Loops could pass with nothing checked (labeled cells, numeric cells, terms, pin lines) — fixed: counts asserted.
  - `[low]` `[patch]` (gap) Measurements after the guide is hidden, the last link click and the step opening did not wait for a drawn frame — fixed: `drawn(page)` added in decision-detail.spec.ts and strip.spec.ts.
  - `[low]` `[reject]` (blind, edge) Table semantics may drop when table parts are `display: block` and `thead` is `display: none`; roles would help — rejected: the sibling `pack-list` stacks the same way without roles, the spec's one template change is the `data-label`, and the label text is exposed as generated content; unlikely harm, fix adds template surface.
  - `[low]` `[reject]` (edge, blind) The first column's heading and the head row are no longer displayed — the spec's task 6 and matrix row 6 say "head row not displayed"; spec-bound (by design).
  - `[low]` `[reject]` (blind) `::before` labels are not checked for whole words — the labels are short column headings from the API; a break there is not reachable in the tested fixtures and the fix adds guards.
  - `[low]` `[reject]` (edge) A very wide money value, a long KPI figure or a numeric cell at under 390 px could clip or wrap — widths under 390 px are outside the story (Never) and no real figure is that wide; theoretical.
  - `[low]` `[reject]` (blind, edge) The helper is looser than the old readout check (a break after a hyphen, hidden text) — the spec defines exactly that rule; the mutation reds show it detects broken words.
  - `[low]` `[reject]` (blind) Siblings use plain `(width < 48rem)` while this story uses `screen and` — the spec fixes `screen and` for the print guarantee.
  - `[low]` `[reject]` (blind) The spec's Auto Run Result still read `ready-for-dev` — finalize writes it.
  - `[low]` `[reject]` (blind) Coverage at 320/375 only on the home list — the spec's matrix names 390 and 600 for the other views (the browser tier keeps 320/375).
  - `[false]` `[reject]` (edge) The helper skips text in 0-height overflow-hidden boxes — only boxes of 2 px or less, the visually hidden `.spoken` text, which is the spec's rule.
  - `[false]` `[reject]` (blind) Mutation evidence missing for `.option` flex-wrap and chevron — the row's media-block mutation covers the block they sit in; the title/money reds depend on the same block.
  - Intent-alignment layer (descriptive, 1 row): readings A and B are both met (gallery tier plus one real-stack row); reading D (confirm step and log) adds guard tests only, as the spec says; no divergence to patch.

## Design Notes

**Views at 390 px and the rule behind each (plan-stage probe on the gallery at HEAD):**
- Home, decision list: `decision-row.component.css:9` and `deadline-group.component.css:8` fix 264 + 144 + 28 px tracks plus three 16 px gaps; with `overflow-wrap: anywhere` (base.css:19) the title's min-content is one letter, so `minmax(0,1fr)` gets 0 px (34 px at 600); `.list { overflow: hidden }` clips money (right edge 485 at 390) instead of scrolling. Row 760 px tall at 390.
- Home, KPIs: `kpi-grid.component.css:17` three tracks of about 100 px; words break inside the tile.
- Decision page: the top, facts, options, large-amount step and back link read fine; the opened lines and weeks tables (`figure-rows`, all columns kept, `overflow-wrap: anywhere` on cells) break words and amounts at 390 and 600 (and with the synthetic `wide` fixture at 768; out of scope).
- Confirm step (large-amount step) and decision log: fine at 390 and 600 (log stacks below 40rem); guarded by the new tests.

**Decided in-stage:**
- Breakpoint `48rem` on screen only: the project's existing narrow breakpoint, so 768 px stays as today (the voter found 768 fine) and the printed list (A4 page area is about 746 px) cannot pick up the stacked row.
- KPIs one across, not two, below 48rem: the span rule has no two-track form, and one track needs no new span arithmetic.
- The stacked table labels each value with a CSS `attr(data-label)` pseudo-element instead of pack-list's label spans: the wide layout and every existing `textContent` assertion on the table stay byte-identical; Chromium exposes generated content to screen readers, so a value is read after its heading. Sibling named: `pack-list.component.css` (Rule 2).
- The whole-word helper moves from `browser/guide-part1.spec.ts` to `components/stub.ts` (browser specs already import from `../components`), so one helper serves the gallery and the browser tier (Rule 2).
- The browser extension stays at the spec's own 320/375 widths and checks titles, money and chevron, not deadlines: at 320 px a weekday may still break inside a stacked row (the ACs name 390 and 600).
- Not in this story, for the Planner to weigh: at 390 px the header and the guide strip fill the first screen (the voter's last point under finding 1); the AC does not name it.

**Architecture:** AD-18 (one designed layout at 1024 and wider; narrower, the page wraps): complies; a row that no longer fits takes more lines and nothing is hidden or added, as the existing 48rem rules already do. AD-15 (the screen never formats a number): only `white-space` changes. AD-22 (tests in tiers): the red tests are tier 1 gallery component tests; the real-data check is the browser tier on a throwaway stack.

**Integration ACs (Rule 1):** no service, module or shared component is introduced; the test helper's consumers are this story's tests. Consumed-by: none. Consumes: none.

**Screen text:** none changed. No `OLD -> NEW` items for the Planner.

**Ledger inbox:** none.

**Footprint extensions (outside Epic 30's `paths_hint`):** `web/src/app/decisions/decision-row.component.css`, `web/src/app/decisions/deadline-group.component.css`, `web/src/app/kpi/kpi-grid.component.css`, `web/src/app/kpi/kpi-definition.component.css`, `web/src/app/shell/figure-rows.component.html`, `web/src/app/shell/figure-rows.component.css`, `web/components/stub.ts`, `web/components/decision-list.spec.ts`, `web/components/kpi-tiles.spec.ts`, `web/components/decision-detail.spec.ts`, `web/components/strip.spec.ts`, `web/components/pack-list.spec.ts`, `web/browser/guide-part1.spec.ts`.

**ETA:** implement about 3 hours (CSS about 1 h, tests about 1 h, gallery runs, mutations and one stack about 1 h).

## Verification

`S` is your session scratchpad; every file you write there starts with `e30-25`. `export TMPDIR=$S OCD_STACK_ROOT=$S`. Every command is its own foreground call with `timeout: 600000`; one test-runner call at a time. A command the harness moves to the background is waited for, never restarted.

Shared surfaces: `web/components/stub.ts` exports (new helper); the header-readout check of `browser/guide-part1.spec.ts` (now the helper); the `td` attributes of `figure-rows` (new `data-label`); the gallery's test counts (self-counted by `web.test.sh`). `viewportWidthsBelowTheBreakpoint` and the strip's 320-767 loop are not changed. Every test added or changed passes on a fresh environment, in either order.

One stack, `e3025`, for the browser rows only; before `up`, `docker compose ls -a | grep ocd-epic-30` prints nothing; down when done.

**Commands:**
- (loop) Gallery build: `cd web && node tools/generate.mjs && npx ng build --configuration gallery > $S/e30-25-gal-build.log 2>&1; echo rc=$?` -- rc 0.
- (loop) `cd web && npx playwright test --config playwright.gallery.config.ts components/decision-list.spec.ts components/kpi-tiles.spec.ts components/decision-detail.spec.ts components/strip.spec.ts components/pack-list.spec.ts -g 'phone width' > $S/e30-25-phone.log 2>&1; echo rc=$?` -- after task 2: the 390/600 tests of the list, KPIs, decision page and strip red (record the failing lines: title words, money right edge, tile widths, broken table words); the log guard, the 768/1366 pins and the print case green (they pin today). rc 0 after task 6.
- (once) Stack, before task 3: `bash ci/stack.sh up --name e3025 --env 'OCUDOCKET_STEPS=1 2a' > $S/e30-25-up.log 2>&1; echo rc=$?`. Then in `web`, with `OCD_SCREEN_STACK=e3025`, `OCD_SCREEN_URL=http://127.0.0.1:<port= of ci/stack.sh info>/ocudocket/`, `OCD_SCREEN_USER`/`OCD_SCREEN_PASSWORD` the stack account as `ci/install-tier/log.sh:42-43` takes it (never printed), `OCD_SCREEN_RESET_DIR=<dir=>`: `npx playwright test browser/guide-part1.spec.ts -g 'DW-346|DW-652' > $S/e30-25-browser-red.log 2>&1; echo rc=$?` -- red on the home test. After task 6: `bash ci/stack.sh reload --name e3025 > $S/e30-25-reload.log 2>&1; echo rc=$?`, the same playwright line to `e30-25-browser.log` -- rc 0. Then `bash ci/stack.sh down --name e3025`; `docker compose ls -a | grep ocd-epic-30` prints nothing.
- (once) Whole gallery, three calls: `npx playwright test --config playwright.gallery.config.ts components/decision-list.spec.ts components/decision-detail.spec.ts > $S/e30-25-gal1.log 2>&1; echo rc=$?`; then `components/strip.spec.ts components/kpi-tiles.spec.ts components/pack-list.spec.ts components/frame.spec.ts` to `e30-25-gal2.log`; then `components/guide-part1.spec.ts components/guide.spec.ts components/feed-health.spec.ts components/settings.spec.ts components/task-check.spec.ts components/humidity-tile.spec.ts components/shared-components.spec.ts components/press-deadline.spec.ts components/pdf-text.spec.ts` to `e30-25-gal3.log` -- rc 0 each.
- (once) `cd web && npx ng test --watch=false > $S/e30-25-unit.log 2>&1; echo rc=$?`, then `node --test tools/ > $S/e30-25-tools.log 2>&1; echo rc=$?`, `npm run lint > $S/e30-25-lint.log 2>&1; echo rc=$?`, `npx ng build > $S/e30-25-build.log 2>&1; echo rc=$?` -- rc 0 each.
- (once) `bash ci/tests/python-unit.test.sh > $S/e30-25-pyunit.log 2>&1`; grep `FAIL:` and `ERROR:` -- none.
- (once) `bash ci/static-checks.sh > $S/e30-25-static.log 2>&1; echo rc=$?` -- rc 0.
- (once) `git diff --quiet -- src docs README.md web/src/styles web/src/generated; echo rc=$?` -- rc 0 (no catalog, text or global style change). Then `git diff -- web/src/app/shell/figure-rows.component.html` and `git diff --stat -- 'web/src/app/*.html'` -- the only template change is the `data-label` binding.

**Mutations (Rule 19), one per AC; copy each file to `$S/e30-25-<name>.bak`, mutate, run the `phone width` line (after a gallery build), restore with `cp`, confirm `git status --short` unchanged:**
- AC 1: delete the media block of `decision-row.component.css` -> red: the decision-list phone width test (title words, money edge).
- AC 1 (lines): delete the media block of `figure-rows.component.css` -> red: the decision-detail and strip phone width tests.
- AC 1 (KPIs): delete the media block of `kpi-grid.component.css` -> red: the kpi-tiles phone width test.
- AC 2: `48rem` -> `49rem` in `decision-row.component.css` -> red: the 768 pin.
- AC 3: drop `screen and` in `decision-row.component.css` -> red: the print case.
- AC 4: the browser red before reload stands for it (record its log line).
- AC 5: a search check; no mutation.

mutation: AC 1 (row), `@media screen and (width < 48rem)` block of `decision-row.component.css` deleted -> red, 2 failed / 17 passed: decision-list.spec.ts phone width 390 and phone width 600 ("the title takes at least half the row", "money ends inside the window"); restored with `cp`, `git status --short` unchanged.
mutation: AC 1 (lines), media block of `figure-rows.component.css` deleted -> red, 6 failed / 13 passed: decision-detail.spec.ts phone width 390 and 600 for `open` and `withWeeks` ("no word of the page on two lines", "the head row is not displayed"), strip.spec.ts phone width 390 and 600 (words of the opened row, head row); restored, status unchanged.
mutation: AC 1 (KPIs), media block of `kpi-grid.component.css` deleted -> red, 2 failed / 17 passed: kpi-tiles.spec.ts phone width 390 and 600 ("tile 1 is as wide as the grid"); restored, status unchanged.
mutation: AC 2, `width < 48rem` -> `width < 49rem` in `decision-row.component.css` -> red, 1 failed / 18 passed: decision-list.spec.ts "phone width pin 768" (the row's tracks are not `202px 264px 144px 28px`); 1366 stays green; restored, status unchanged.
mutation: AC 3, `screen and` dropped in `decision-row.component.css` -> red, 1 failed / 18 passed: decision-list.spec.ts "phone width print" (the printed row has three tracks); restored, status unchanged.
mutation: AC 2 (KPIs), `width < 48rem` -> `width < 49rem` in `kpi-grid.component.css` -> red, 1 failed / 19 passed: kpi-tiles.spec.ts "phone width pin 768"; restored, status unchanged.
mutation: AC 2 (lines), `width < 48rem` -> `width < 49rem` in `figure-rows.component.css` -> red, 1 failed / 19 passed: decision-detail.spec.ts "phone width pin 768"; restored, status unchanged.
mutation: AC 3 (lines), `screen and` dropped in `figure-rows.component.css` -> red, 1 failed / 19 passed: decision-detail.spec.ts "phone width print"; restored, status unchanged.
mutation: AC 1 (heading), the media block of `deadline-group.component.css` made inert (`@media print and (width < 1px)`) -> red, 2 failed / 18 passed: decision-list.spec.ts phone width 390 and 600 (heading shape); restored, status unchanged.
mutation: AC 1 (definitions), the media block of `kpi-definition.component.css` made inert -> red, 2 failed / 18 passed: kpi-tiles.spec.ts phone width 390 and 600 (the text stands under its term); restored, status unchanged.
mutation: AC 1 (confirm step) (QA), `width: min(var(--spacing-dialog-width), 100% - 2rem)` -> `width: 7rem` in `large-amount-step.component.css` -> red, 2 failed: strip.spec.ts phone width 390 and 600 ("no word of the step on two lines"); restored with `cp`, `git status --short` empty.
mutation: AC 1 (decision log) (QA), `@media (max-width: 40rem)` -> `(max-width: 1px)` in `log-entry.component.css` (the entry keeps its 264 px deadline column) -> red at 390, 1 failed / 1 passed: pack-list.spec.ts phone width 390 ("entry 0 at 390 px"); 600 stays green (the two columns fit there, as designed); restored with `cp`, `git status --short` empty. The log guard is a guard on the unchanged tree and now has a demonstrated red.
mutation: AC 4, the browser red before the reload stands for it (below).
mutation: AC 1 (empty values) (CR), the `cell.text === '' ? null :` guard dropped from `[attr.data-label]` in `figure-rows.component.html` -> red: decision-detail.spec.ts phone width 390 and 600 `withWeeks` ("table 0, cell 1: an empty value has no label", received "Description"), strip.spec.ts phone width 390 and 600 ("no heading over an empty value"); `open` stays green (no empty value in `decisionRows`).
mutation: AC 1 (first rule) (CR), `tbody tr:first-child` put back before `tbody tr.total` in `figure-rows.component.css` -> red: decision-detail.spec.ts phone width 390 and 600, `open` and `withWeeks` ("table 0: no rule above the first line").
mutation: AC 1 (row edge) (CR), `margin-inline-end: -16px` added to the stacked `.chevron` in `decision-row.component.css` -> red: decision-list.spec.ts phone width 390 and 600 ("the chevron ends inside the row, which the list clips", rows 0-4); the window-edge checks stay green under it.
mutation: AC 1 (chevron) (CR), `grid-row: 1 / 4` dropped from the stacked `.chevron` -> red: decision-list.spec.ts phone width 390 and 600 ("the chevron is centered down the row", off by 16 to 54 px).
mutation: AC 1 (option) (CR), `flex-wrap: wrap` dropped from the stacked `.option` -> red: decision-list.spec.ts phone width 390 ("no word of the row on two lines": "$55,322.50", rows 2 and 3); 600 stays green.
mutation: AC 2 (heading) (CR), `width < 48rem` -> `width < 49rem` in `deadline-group.component.css` -> red: decision-list.spec.ts "phone width pin 768" (heading tracks `521.688px 104.312px 28px`, not `202px 264px 144px 28px`).
mutation: AC 2 (definitions) (CR), `width < 48rem` -> `width < 49rem` in `kpi-definition.component.css` -> red: kpi-tiles.spec.ts "phone width pin 768" ("term 1 stands beside its text": 66 against > 461.3).
mutation: AC 3 (heading) (CR), `screen and` dropped in `deadline-group.component.css` -> red: decision-list.spec.ts "phone width print" ("ocu-deadline-group .heading").
(CR) The eight ran as two gallery builds, each red under its own message: batch A (empty values, chevron row, definitions 49rem, heading 49rem) 8 failed / 12 passed; batch B (first rule, row edge, option wrap, heading print) 7 failed / 13 passed. Each restored with `cp` from the scratchpad; `git status --short` and `git diff --stat` byte-identical to before (cmp).
mutation: AC 5, search check: `git diff --quiet -- src docs README.md web/src/styles web/src/generated` rc 0; the only template change is the `data-label` binding on the `td` of `figure-rows.component.html`.

Red-first evidence (before any CSS; gallery built at the unchanged tree, `-g 'phone width'`: 10 failed, 9 passed; the 768/1366 pins, the print case and the log guard green):
- decision-list.spec.ts phone width 390 / 600: "row 0 at 390 px: the title takes at least half the row" (expected >= 170, received 0; at 600 expected >= 275, received 34); "no title word on two lines"; "the deadline is under the title" (received 579 against >= 1220: it stands beside the title); "the money ends inside the window" (expected <= 390, received 485); "the chevron ends inside the window" (received 529); "heading 0".
- kpi-tiles.spec.ts phone width 390 / 600: "tile 1 is as wide as the grid" (expected <= 1, received 227.34 at 390 and 367.34 at 600); "tile 2 stands under tile 1"; "the figure \"1002,234\" is on one line"; "no word of the grid on two lines".
- decision-detail.spec.ts phone width 390 / 600, `open` and `withWeeks`: "no word of the page on two lines" (broken words and amounts of the opened tables); "table 0: the head row is not displayed" (expected "none", received "table-header-group").
- strip.spec.ts phone width 390 / 600: "no word of the opened row on two lines"; "the head row is not displayed".
- Pins green on the unchanged tree: the row and heading tracks are `202px 264px 144px 28px` at 768 and `554px 264px 144px 28px` at 1366, as the spec predicted.
- Stack `e3025` (steps 1 and 2a, built from the unchanged tree), `browser/guide-part1.spec.ts -g 'DW-346|DW-652'`: rc 1, 1 failed / 4 passed: "at 320 px wide > the page does not scroll sideways and the list reads at phone width with the guide on at step 1 (DW-346)" -> "Error: the title of row 0 at phone width" (a title word on two lines). After `ci/stack.sh reload --name e3025`: rc 0, 9 passed (320 and 375 px). Stack `e3025` taken down; `docker compose ls -a | grep ocd-epic-30` prints nothing.
- Green after the CSS: gallery build rc 0; the `(loop)` phone width line rc 0, 19 passed.

QA (stage qa, 2026-12-19): no test file changed; every AC already had a recorded red. The two gaps the implement stage named (the confirm step and the log, no recorded mutation) are closed by the two `(QA)` mutation lines above (gallery only, no stack). After restoring and rebuilding the gallery, the `phone width` line is rc 0, 20 passed. mutations_demonstrated=2.

## Auto Run Result

Status: done
Blocking condition: none

Summary: below 48rem on screen the decision row stacks (title; deadline and money; option; chevron down the edge), its group heading puts the column labels under its name, the KPI grid goes one across with stacked definition terms, and the figure-rows table stacks each line with every value after its column heading (`data-label` on non-first cells; the only template change). 768 px and wider and print are as before. No catalog, text, README or `base.css` change.

Files changed:
- `web/src/app/decisions/decision-row.component.css`, `deadline-group.component.css` -- stacked row and heading.
- `web/src/app/kpi/kpi-grid.component.css`, `kpi-definition.component.css` -- one across; terms stacked.
- `web/src/app/shell/figure-rows.component.css`, `.html` -- stacked lines table; `data-label`.
- `web/components/stub.ts` -- `wordsOnTwoLines` helper; `web/browser/guide-part1.spec.ts` uses it and checks titles, money and chevron at 320/375.
- `web/components/decision-list.spec.ts`, `kpi-tiles.spec.ts`, `decision-detail.spec.ts`, `strip.spec.ts`, `pack-list.spec.ts` -- `phone width` tests (390/600, 768/1366 pins, print cases, log guard).

Review: 17 triage rows; patches applied 6 (first/last-child inset, `:host` override removed, figure-rows print test, missing mutations recorded, non-empty loop assertions, `drawn` waits); deferred 0; rejected 11 with reasons in the triage log. followup_review_recommended: false (no high, no medium patched).

Verification: gallery phone width line 20 passed; whole gallery 182 + 194 + 217 passed; `ng test` 1152 passed; `node --test tools/`, lint, `ng build` rc 0; python unit 2129 passed (no FAIL/ERROR); `ci/static-checks.sh` rc 0; no-text-change diff check rc 0. Stack `e3025` browser rows: red before the CSS, green after reload (9 passed at 320/375), stack down. The post-review patches touched the lines table CSS and gallery tests only, so the stack rows were not rerun.

Residual risks: the lines table's table semantics below 48rem rest on generated labels (same pattern as the log's pack list); widths under 390 px for the stacked lines are checked only for sideways scroll; the header and guide filling the first 390 px screen is not in this story.
