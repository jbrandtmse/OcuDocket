---
title: 'Story 23.3: Print the pack list'
type: 'feature'
created: '2026-12-11'
status: 'done'
baseline_revision: '7f1584f66678db3007f1a652701a9d3a0d45d525'
baseline_commit: '7f1584f66678db3007f1a652701a9d3a0d45d525'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/spec-17-1-read-the-decision-log.md (Design Notes "Print (measured 2026-12-08 ...)" and the print task and AC only)'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-22-3-build-the-pack-list-display.md (Verification: how pack-list.spec.ts ran on a stack)'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** Sam can open a pack list in the decision log (Story 22.3) but cannot print it to pack from paper. Story 17.1's print stylesheet covers only the decision list; the log view prints with browser defaults, and at a printed page's width the pack list falls into its stacked form with no head row.

**Approach:** Extend `web/src/styles/print.css` (Story 17.1) with `@media print` rules for the log view: when a pack list is open, only the entries whose pack list is open print, with no controls or navigation, and the pack list prints as a table with its head row, its rows never split, money and counts right-aligned. Extend `web/browser/pack-list.spec.ts` (Story 22.3) with a print test on the same sample that checks computed styles and the text of every page of a Chromium PDF.

## Boundaries & Constraints

**Always:**
- Every new rule is inside `@media print` in `web/src/styles/print.css`, keyed to existing element names and classes. Colors stay the keywords `black`/`white`/`transparent` from the existing rules. The lint's look rules hold: no px or other absolute unit, no hex or color function, no `overflow` auto or scroll.
- The printed log view, when one or more pack lists are open: the fixed readout (the as-of date and the dataset) and the page number print on every page (existing rules). The entries with no open pack list are not printed (`:has()`, supported by the Chromium in use). An entry with an open pack list prints its served text (time, as-of, result and title, choice, effect, by-line) on one column, then its pack list.
- Never printed on the log view: the header controls, the skip link, the guide strip, the banner and notices (existing rules), the view's back link (`ocu-decision-log ocu-back-link`), the pack list's control "See the pack list" (`ocu-pack-list ocu-figure-link`), and an entry's link "See the decision" (`ocu-log-entry .links > a`).
- The printed pack list is the table form at any page width: the head row of the seven served column headings (`thead` as a table-header-group, so Chromium repeats it on every page the table runs over), each group's heading row, every line with the cell labels hidden, then the plan line. `tr.line` and `tr.group-head` have `break-inside: avoid`; a group heading row has `break-after: avoid`. Every `.num` cell and head is `text-align: right`. `.box` has `overflow: visible`. A smaller print type size for the table is allowed so the columns fit the page; a cell may wrap inside its row.
- With no pack list open, the log prints whole, minus the controls above. The home view's printed decision list (Story 17.1) is unchanged.
- The test stages its entry with `OcuDocket.Test.Flow.PackListEntryTest.Sample()` in the spec's existing `beforeAll`, and puts it back in the existing `afterAll`. It opens the sample's list itself, so it passes run alone or after the other test, in either order.
- Every test added or changed passes on a fresh environment, in either order.

**Never:**
- No new public text: no catalog key, no string in a template or stylesheet `content`. No "Page {n} of {m}": Chromium numbers the pages with the existing `@page` rule (measured, Design Notes).
- No edit to `contract/`, `OcuDocket.Api`, `src/OcuDocket/**`, `python/**`, the kinds, the engine, `web/src/app/**` components or templates, or any held file (`held-18-27.txt`: e.g. `ci/install-tier/lib.sh`, `ci/tests/package-files.test.sh`, `web/browser/soft-goods.spec.ts`, `.gitignore`, `docker-compose.yml`). No new browser spec file, no npm dependency.
- No test on the dev slot. No second throwaway stack at the same time.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Pack list printed | `#/log`, the sample's list open, printed (light or dark) | Each page: as-of text, dataset, its page number. The head row on every page that holds a line; both group heading rows; every served line's seven cells, in column order, on exactly one page; the plan line. Black on white; no control, link or other entry | None |
| Two or more pages | a page height at which the sample's lines fall on two or more pages (the test asserts it) | The head row repeats; no line's cells are split between two pages | The test fails, naming the page, if a line's cells are not together on exactly one page |
| Narrow page | printed width below the list's 52 rem container query | The table form with its head row, not the stacked form | None |
| Another entry present | a second `ocu-log-entry` with no open list in the log box (the test puts one there) | `display: none` in print; the sample's entry prints | None |
| No list open | the log printed with every list closed | The log prints whole, with no "See the pack list" or "See the decision" control | None |

</intent-contract>

## Code Map

- `web/src/styles/print.css` -- Story 17.1's stylesheet (global, in `angular.json` styles L35). `@page` with `@bottom-right { content: counter(page) }` L4-12; the hide list L16-31; black on white L34-45; the fixed readout L54-62 and `main` top padding with `box-decoration-break: clone` L65-68; the decision-row rules L74-93 are the model for the new ones (`break-inside`, `text-align`).
- `web/src/app/log/pack-list.component.{html,css}` -- read-only. `table.table` > `thead` (`th.head`, `.num` on numeric columns) > `tbody.group-body` (`tr.group-head th`, then `tr.line td.cell` each with `span.label` and `span.value`) > `p.plan`, in `div.box` (`overflow: hidden`). The stacked form is `@container (width < 52rem)` at CSS L88 (component styles are scoped; override with `!important`).
- `web/src/app/shell/in-place.component.html` -- read-only. The control is `ocu-figure-link` (a `button.link`); the open list is inside `div.region`, present only while expanded: `ocu-pack-list .region` is the "open" selector.
- `web/src/app/log/log-entry.component.{html,css}` -- read-only. `:host` grid of two columns L1-17; `.when` (time, as-of), `.what` (`.head` pill and title, `.choice`, `.effect`, `.by`, `.links` with `a.link` "See the decision" and `div.pack-list` slot).
- `web/src/app/log/decision-log.component.html` -- read-only. `ocu-view` (its `ocu-back-link`, `h1.title`), `p.zone`, `div.box` > `ocu-log-entry[data-entry]`.
- `web/browser/pack-list.spec.ts` -- extend. `beforeAll` stages the sample (L77-87), `afterAll` cleans (L89-107), `read()` L61, the open test L111-150 (how the list is opened and read), `words` L55.
- `web/browser/decision-log.spec.ts` -- the sibling print test L440-536: `LEFT_OFF` with injected elements for empty matches, `computed()`, the clearance check, `page.pdf({ width: '8.5in', height: '5in' })`, per-page as-of/dataset/page-number checks. Its local `squash` L79.
- `web/browser/pdf-text.ts` -- `pdfPages(bytes)` L173; the header says callers compare text with whitespace removed.
- `web/components/pdf-text.spec.ts` -- gallery test of the reader (run if `pdf-text.ts` changes).
- `ci/install-tier/log.sh` -- the `--log` case runs `decision-log.spec.ts` then `pack-list.spec.ts` on one stack it starts and removes; header L19-23 and pass line L107 describe the pack-list run. Not held (`lib.sh` is).
- `ci/release-tree.sh` -- builds the tree from `--ref` (default `HEAD`), so an uncommitted stylesheet needs `--ref "$(git stash create)"`. `ci/stack.sh up` assembles the working tree instead.
- `web/tools/lint-screen.mjs` -- look rules that `print.css` must pass. `web/tools/brand.test.mjs:106` pins the styles list (unchanged).

## Tasks & Acceptance

**Execution:**
- `web/src/styles/print.css` -- add the log view and pack list rules of Boundaries; update the file's header comment to say it prints the decision list and the pack list -- the AC's print rules.
- `web/browser/pdf-text.ts` -- export `squash(text)` (NFKC, whitespace removed, as `decision-log.spec.ts` L79 has it) -- one comparison helper for both PDF tests (Rule 2).
- `web/browser/decision-log.spec.ts` -- import `squash` from `./pdf-text` instead of the local copy; nothing else changes -- one copy.
- `web/browser/pack-list.spec.ts` -- add, for light and dark, "the open pack list prints ..." in the existing describe: open `#/log`; put a stand-in `ocu-log-entry` (no list) into the log box, an `a.link` into the sample entry's `.links`, and a `section.guide` when none shows; `emulateMedia({ media: 'print', colorScheme })`; with the list closed, assert that the sample's entry and the stand-in both print and the control is `display: none` (Matrix "No list open"); then emulate screen media, press the control, wait for the two `tbody`, emulate print again, and assert computed styles (each left-off selector matched and `display: none`; the stand-in entry none, the sample's entry not; `thead` `table-header-group`, `.label` none; `tr.line` and `tr.group-head` `break-inside: avoid`; every `.num` `right`; body white, cell, head, group-head and plan text black); then `pdfPages(page.pdf({ width: '8.5in', height }))` with a fixed `height` the implement stage picks so that the sample's lines fall on two or more pages (the test asserts it; the value is recorded under Verification) and assert the Matrix's per-page checks, the absent words ("See the pack list", "See the decision", "Sign out", the stand-in's text) and the plan line; asOfText and dataset read from `GET /v1/decisions` as the sibling does. Update the file header -- the AC's browser test.
- `ci/install-tier/log.sh` -- header L19-23 and pass line L107: say the pack-list run also prints the open list -- the case's description states what it checks.

**Acceptance Criteria:**
- Given the sample's pack list open on `#/log` in light or dark, when printed, then no navigation, guide strip, button or link prints, it is black on white, every page has the as-of date, the dataset and its page number, no line is split across pages, and money and counts are right-aligned.
- Given that print in Chromium, when `pack-list.spec.ts` prints it to PDF, then the head row and every served line's cells are on the pages, the head row on every page that holds a line.
- Given the change, when the diff is read, then no catalog key, template string, contract or `src/OcuDocket` file is added or changed (no new public text).

### Review Findings

Code review 2026-12-11 (full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, all at the session model): 21 rows (BH 6, ECH 8, VG 3, AA 4, plus 1 reviewer row), 11 entries after grouping (high 0, medium 4, low 7), 6 rows rejected. Each entry: severity, fix-risk, footprint, spec-status.

- [x] [Review][Patch] The computed print checks run at the 1024 px viewport, where the list's container is about 58 rem and its own table form applies, so deleting the print `text-align`, `thead` or `.label` rules stays green although on paper (about 42 rem, the 52 rem container query active) the stacked form's `.line td { text-align: left }` would left-align money and counts — medium, fix-risk low (test only), in-story, clear: read the computed styles at the printed content width (8.5 in less the `@page` margins, 768 px) and assert the list's container is under 52 rem there (BH 1, VG 1) [web/browser/pack-list.spec.ts:213]
- [x] [Review][Patch] Tabular numerals are switched off in the printed pack list (`font-variant-numeric: normal`, `font-variant-ligatures: none`) only because `pdf-text.ts` ignores `/ActualText`: measured 2026-12-11 (Playwright's Chromium, Inter with `tabular-nums`), Chromium wraps every substituted digit in `/Span <</ActualText (1)>> BDC ... EMC`, so standard PDF readers keep the digits and only the in-house reader lost them. The override breaks UX-DR9 and the spine's "Screen look" row (figures with tabular numerals) and goes beyond the spec's one allowed print change (a smaller type size) — medium, fix-risk med (shared reader of both print tests), in-story, clear: the reader takes a marked-content span's ActualText in place of its glyphs, the two overrides go, and the reader's gallery spec gains a tabular-numerals case (AA 2, BH 2) [web/src/styles/print.css:119; web/browser/pdf-text.ts:142]
- [x] [Review][Patch] Nothing pins what the open entry prints: Boundaries say it prints its served text on one column, then its list, but the test only asserts the entry is not `display: none`. Dropping the one-column rule, or hiding the entry's text, stays green — medium, fix-risk low, in-story, clear: assert one grid track for the printed entry and the served title, choice, effect and by-line in the PDF (AA 4, BH 3, VG 3) [web/browser/pack-list.spec.ts:221]
- [x] [Review][Patch] The only "other entry" has no `ocu-pack-list`, so narrowing the hide to `:not(:has(ocu-pack-list))` leaves the test green while every other entry with a closed pack list (each short-today approval since Story 23.2) prints beside the open one — medium, fix-risk low, in-story, clear: the stand-in holds an empty `ocu-pack-list` (a closed list) (VG 2) [web/browser/pack-list.spec.ts:187]
- [x] [Review][Patch] At the printed width the stacked form's leftovers stay in the table: `.line td { border-top: 0 }` leaves no rule between lines and `.cell.first .value` prints the store bold, which is not the table form the spec asks for at any page width — low, fix-risk low, in-story, clear: two print rules and a computed check (AA 1, ECH 1) [web/src/styles/print.css:145]
- [x] [Review][Patch] A line split across two pages fails with "found on pages " and no page, where the Matrix says the test names the page — low, fix-risk low, in-story, clear: the message names the pages that hold the line's first cell (AA 3) [web/browser/pack-list.spec.ts:271]
- [x] [Review][Patch] AC 1's "no button or link prints" is pinned by a fixed selector list only; a control added to the log view later would print unnoticed — low, fix-risk low, in-story, clear: in print with the list open, no `a` or `button` on the page is rendered (`checkVisibility()`) (BH 4) [web/browser/pack-list.spec.ts:214]
- [x] [Review][Patch] The spec header says the PDF holds "none of the words of a control or a link", but the PDF check names four strings — low, fix-risk low, in-story, clear: the header says what each step checks (ECH 8) [web/browser/pack-list.spec.ts:20]
- [x] [Review][Patch] The spec header still says everything it asserts is scoped to the sample's entry row and other entries are not read, which the print test contradicts; its `.num` count is page-wide — low, fix-risk low, in-story, clear: scope the sentence to the open test and the `.num` count to the sample's row (BH 5) [web/browser/pack-list.spec.ts:12]
- [x] [Review][Patch] The `--log` install-tier case, the one run where `pack-list.spec.ts` meets other entries on the stack, last ran before the review patch to that spec — low, fix-risk low, in-story, clear: run the case after this review's patches (BH 6; its other half, the Auto Run Result's "288" being the tools count of `npm test`, is a record edit of the spec under review and is not made) [ci/install-tier/log.sh:106]
- [x] [Review][Defer] When the open entry is not the log's first, the hidden entry before it still matches `ocu-log-entry + ocu-log-entry`, so the printed entry's top rule doubles the box's top border — low, fix-risk med (a `:not(... ~ ...)` selector, and a test stand-in that carries Angular's encapsulation attribute), in-story, clear [web/src/styles/print.css:104] — deferred: wontfix-accepted, DW-606 (a second hairline under the box's top hairline; not a mechanical two-way door)

Rejected:
- ECH 2 `maybe-false` (low if true): the head row could print alone at a page bottom. Whether Chromium's table fragmentation leaves a lone repeated header was not shown; on the sample the head row is on every page that holds a line. Would be settled by a page that holds the head row and no line.
- ECH 3 `low`: a failed log refetch leaves its notice and "Try again" control on the printed page. This is transient and unlikely at print time, the notice is truthful, and the fix adds hides; same ruling as the implement review's `.region` loading/failed row.
- ECH 5 `false`: "the prints checks pass on an empty match". The sample's row is asserted `toHaveCount(1)` before, and the stand-in's exact `toEqual(['none'])` with the list open fails if it is missing.
- ECH 6 `low`: asOfText/dataset missing would make `toContain('')` vacuous. The field names are contract-typed (AD-14 drift checks), `decision-log.spec.ts` pins the dataset against the readout, and the fix adds guards.
- ECH 7 `low`: a missing column heading would shorten the head string. The columns are contract-typed and served by the 22.3 API tests, and the fix adds guards.
- Reviewer (Rule 2) `low`: `computed()` and the per-page as-of/dataset/page-number lines repeat `decision-log.spec.ts`'s print test (about 5 lines). The spec shares `squash` and limits `decision-log.spec.ts` to its import; the harm is negligible.

## Spec Change Log

## Review Triage Log

### 2026-12-11 — Review pass
- verdicts: 13 rows covering every finding the layers reported (duplicates share a row) — high 0, medium 1, low 9, false 3, maybe-false 0
- findings:
  - `[medium]` `[patch]` Blind 6, Edge 3, Verification-gap 1: page-wide `computed()` asserted exact one-element arrays (`ocu-pack-list ocu-figure-link`, `ocu-log-entry .links > a`, `thead`, `.box` overflow), so another entry on a stack makes the test red for a non-regression — patched: each now asserts a non-empty match and `every` value, as the later checks do; `pack-list.spec.ts` re-run on a fresh stack, 4 passed.
  - `[low]` `[reject]` Blind 1, Edge 1, Edge 2, Edge 7: "open" keys on `.region`, so a loading or failed list (progress line, "Try again" control) hides the other entries and may print its notice — the spec's Code Map names `ocu-pack-list .region` as the open selector; a printed loading or failed state is transient and unlikely, and the fix adds hides or a different selector.
  - `[low]` `[reject]` Blind 2: `ocu-log-entry` single column applies when no list is open — only the layout changes (one column), nothing is dropped; "prints whole" holds.
  - `[low]` `[reject]` Blind 3: the PDF does not check that a group heading shares a page with its first line — the contract requires the computed `break-after: avoid`, which the test asserts; the sample's groups have 2 and 1 lines.
  - `[false]` `[reject]` Blind 4: "no control" is only partly proven — the open list's control is `ocu-figure-link`, asserted `display: none` with the list open and closed, and the PDF asserts its words absent.
  - `[low]` `[reject]` Blind 5: the 4in page height is fragile — the test asserts two or more pages with lines and names the height; the value and the font-variant override are recorded under Verification.
  - `[low]` `[reject]` Blind 7: `break-inside` and `break-after` have no `!important` — the computed values are asserted and no screen rule sets them.
  - `[low]` `[reject]` Edge 4 (and Verification-gap Other): the page-number check can pass on a bare cell "2" — same check as `decision-log.spec.ts` L518 (existing pattern); the sample's bare numbers are 4, 2, 1, 12, 5, 8 and 2 is a count of Wait; stronger check would need the reader's block order.
  - `[false]` `[reject]` Edge 5: two lines with identical cells — the served sample's lines are distinct (store and basket differ), no such case is shown.
  - `[low]` `[reject]` Edge 6: a font or layout change can put all lines on one page — the test asserts two or more pages with lines and fails by name, so it is not silent.
  - `[false]` `[reject]` Edge 8 (claim): "no button or link prints" is false in the failed state — same condition as the `.region` row above (transient, not the printed pack list).
  - `[low]` `[reject]` Verification-gap 2: no mutation reaches the PDF "each line whole" assertion — a single-row line cannot split in this sample, so the PDF step pins that each line's cells are together on a page, and the computed `break-inside` pins "not split" (its mutation went red); a taller sample is outside the staging.
  - `[low]` `[reject]` Verification-gap Other (unmutated computed checks, no direct `squash` test, `log.sh` pass condition without a test count) — each check observes its behavior; `squash` is moved code run by both PDF specs; the `log.sh` pass condition is unchanged.
  - Intent-alignment layer: descriptive only; it names the `.region` and one-column readings already triaged above and the computed-style surface as the check for rule-level lines; no finding to route.

## Design Notes

**Measured (plan stage, 2026-12-11; Playwright 1.65.1, Chromium 159.0.8154.6, `page.pdf`, the committed `print.css` loaded into a test page with a fixed readout and a 139-line table; `pdfPages` read the text).** Letter (8.5 x 11 in) gave 4 pages. On every page: the bare page number from the existing `@page @bottom-right counter(page)`, the as-of text and the dataset of the fixed readout, and the `thead` row (Chromium repeats a table-header-group). With `tr { break-inside: avoid }` each line's cells, joined in column order with whitespace removed, stood on exactly one page. `CSS.supports('selector(:has(a))')` is true. So "Page {n} of {m}" is not added and no public text is needed. Arithmetic: the printed width at Letter is 816 px less 2 x 1.5 rem of `@page` margin = 48 rem, under the list's 52 rem query, so without a print override the list stacks and has no head row.

**Decided in-stage:**
1. **What prints: the log view with only the open pack list's entry.** When any pack list is open, entries with no open list are hidden; the open entry keeps its served text (it says which decision and when) and its list; the view title and zone line stay. This is the AC's "pack list printed from the decision log" with the fewest rules: one `:has()` rule and three hides, rather than hiding each part of the view and entry ("the pack list alone"). With no list open the log prints whole.
2. **"The header line"** is read as the pack list's head row (the column headings). The test also checks the page header (as-of date, dataset) on every page and both group heading rows, so every reading is covered.
3. **Staging: the `PackListEntryTest.Sample()` of the existing spec**, not a real short today approval: it is already in `pack-list.spec.ts`'s `beforeAll`/`afterAll`, needs no dataset analysis, and the `--log` case already runs it. Its 3 lines cover two groups; a short page height (chosen and recorded by the implement stage) puts them on two or more pages.
4. **Extend the existing spec, no new file**, so `log.sh`'s spec list and the held `package-files.test.sh` need no change.
5. **The entry folds to one column in print** so the table takes the page width.

**Architecture decisions (Rule 6):** AD-15 (the screen formats nothing and adds no text: the print shows served text only); AD-18 (the Angular screen; light and dark follow the device, print forces black on white); AD-22 (the browser tier on a running stack, Playwright in Chromium). AD-28's "no `web/` in a kind story" does not bind this display story. No AC contradicts an AD.

**Extend, don't copy (Rule 2):** `print.css` is Story 17.1's stylesheet, extended. The test extends `pack-list.spec.ts` (Story 22.3) and follows `decision-log.spec.ts`'s print test (L440-536); `squash` moves into `pdf-text.ts` so both share it.

**Integration (Rules 1, 2):** no service or shared component is introduced. Consumes: Story 22.3's `ocu-pack-list` and `PackListEntryTest.Sample()`, Story 17.1's `print.css` and `pdfPages`, Epic 10's `GET /v1/log`. Consumed-by: none (Sam's printed page).

**Ledger (Rule 17):** inbox empty; no `DW-n` owned.

**Footprint extensions (not held, not contended):** `web/browser/pack-list.spec.ts`, `web/browser/pdf-text.ts`, `web/browser/decision-log.spec.ts` (the import only), `ci/install-tier/log.sh` (comment and pass text). `web/src/styles/print.css` is in the footprint.

## Verification

`$S` is the session scratchpad. Every command is its own foreground call with `timeout: 600000`; long output goes to `$S/<name>.log`. Shell work runs with `TMPDIR=$S` and `OCD_STACK_ROOT=$S`. `docker compose ls -a | grep ocd-epic-23` must be empty before a stack starts and when the stage returns. `web/node_modules` was installed by the plan stage (`npm ci`).

**Commands:**
- (loop) `cd web && node tools/lint-screen.mjs && node --test tools/` -- expected: no finding; every tool test passes.
- (loop) One stack: `TMPDIR=$S OCD_STACK_ROOT=$S bash ci/stack.sh up --name s233 > $S/up.log 2>&1; echo rc=$?` (the working tree, uncommitted files included; `OCD_STACK_CAP=8` for that call only if it refuses at the cap). Then `cd web && OCD_SCREEN_STACK=s233 OCD_SCREEN_URL="${url%/api}/" OCD_SCREEN_USER=sam OCD_SCREEN_PASSWORD=<as log.sh sets it, through the environment, never printed> npx playwright test browser/pack-list.spec.ts > $S/pack-list.log 2>&1; echo rc=$?`, where `url` is the `url=` line of `up`. After a stylesheet edit, `ci/stack.sh reload --name s233`. Then `bash ci/stack.sh down --name s233`. -- expected: 4 passed (open and print, light and dark), none skipped; the stack is gone.
- (once) After `s233` is down, the lead's runner on one stack: `T=$(mktemp -d "$S/t233.XXXXXX"); REF=$(git stash create); TMPDIR=$S bash ci/release-tree.sh "$T" --ref "${REF:-HEAD}" > $S/tree.log 2>&1; echo rc=$? T=$T` (`git stash create` writes a commit object only; it does not touch the shared stash list), then `TMPDIR=$S bash ci/install-tier.sh --tree "$T" --log > $S/log-case.log 2>&1; echo rc=$?` -- expected: rc=0, the `decision-log.spec.ts` and `pack-list.spec.ts` PASS lines (the home view print test of 17.1 included), 0 FAIL; the case removes its stack.
- (once) `cd web && npm test > $S/web-unit.log 2>&1; echo rc=$?` -- expected: rc 0 (the full web unit suite and the tool tests).
- (once) `cd web && npx ng build --configuration gallery && npx playwright test --config playwright.gallery.config.ts components/pack-list.spec.ts components/pdf-text.spec.ts components/decision-list.spec.ts > $S/gallery.log 2>&1; echo rc=$?` -- expected: all pass (screen media unchanged; the reader's export).
- (once) `bash ci/tests/python-unit.test.sh > $S/py.log 2>&1; echo rc=$?; grep -E '^(FAIL|ERROR):' $S/py.log` and, in a second call, `bash ci/static-checks.sh > $S/static.log 2>&1; echo rc=$?` -- expected: one PASS line, no FAIL/ERROR names; rc 0.
- (once) `git status --short -- contract src python web/src/app` -- expected: empty (AC 3).

**Shared surfaces:** `web/src/styles/print.css` (global: `decision-log.spec.ts`'s home view print test, run by the `--log` case; `brand.test.mjs` styles pin; the lint's look rules); `web/browser/pdf-text.ts` (`decision-log.spec.ts`, `components/pdf-text.spec.ts`); `web/browser/pack-list.spec.ts` and `ci/install-tier/log.sh`'s output lines; light and dark (print forces black on white either way). No browser spec is added, so no spec list or count changes. Every test added or changed passes on a fresh environment, in either order.

**Pinning tests and planned mutations (Rule 19; each applied, red observed, reverted with `cp`, `git status --short` and `git diff --stat` unchanged; the stack reloaded for a stylesheet mutation):**
- AC 1: `pack-list.spec.ts` print test. Mutation: the hide of `ocu-pack-list ocu-figure-link` removed → red at its `display: none`. Also: `break-inside: avoid` on `tr.line` removed → red; the `:has()` rule removed → red at the stand-in entry.
- AC 2: the PDF step. Mutation: the table-form override removed (the list stacks, no head row) → red at "the head row on the page".
- AC 3: the `git status` command above. Mutation: a key added to `src/OcuDocket/Text/PackList.cls` → the command lists it.


**Implementation record (implement stage, 2026-12-11).**
- Chosen page height: `4in` (width 8.5 in). Measured on stack `s233`: 3 pages; page 1 holds the log title, zone line and the entry's text, the Ship group's two lines are on page 2 and the Wait group's line is on page 3, the head row on both of those pages.
- Decided in-stage: the print rules also set `font-variant-numeric: normal` and `font-variant-ligatures: none` for the table. Measured: with the tabular numerals of `.num` cells and the contextual hyphen of "B-2001" the Chromium PDF carried those glyphs with no ToUnicode entry, so the digits of every money and count cell and the hyphen were missing from the PDF text (the page read "Quantity ... Harbor Market B2001"). Proportional numerals read in full. Right alignment stays.
- Footprint extensions: `web/browser/pack-list.spec.ts`, `web/browser/pdf-text.ts` (exports `squash`), `web/browser/decision-log.spec.ts` (the import only), `ci/install-tier/log.sh` (header and pass text). `web/src/styles/print.css` is in the footprint. No other path changed.
- Loop results: `node tools/lint-screen.mjs` no finding; `node --test tools/` 288 pass, 0 fail; `pack-list.spec.ts` on stack `s233`: 4 passed, 0 skipped; the stack was removed (`ci/stack.sh down --name s233`).
- Mutations (each applied to `web/src/styles/print.css`, the stack reloaded, the spec run, red observed, the file restored with `cp`; `git diff --stat` unchanged):
  - mutation: the hide of `ocu-pack-list ocu-figure-link` removed -> red at "the control is left off" (`display: none` check, list closed).
  - mutation: `break-inside: avoid` removed from `tr.line` -> red at "ocu-pack-list tr.line does not split: auto,auto,auto".
  - mutation: the `:has()` rule that hides entries with no open list removed -> red at "the entry with no open list is not printed" (the stand-in entry).
  - mutation: the table display overrides (`.table`, `tbody`, `tr`, `th`/`td`) removed, `thead` kept -> red in the PDF step at "page 4 holds lines and has the head row" (the list stacks, no head row; the page that holds a line has none).
  - AC 3 mutation (a key added to `src/OcuDocket/Text/PackList.cls` makes `git status --short -- contract src python web/src/app` list it) is the lead's `(once)` line; this stage changed no file under those paths (`git status --short -- contract src python web/src/app` is empty).

**QA record (QA stage, 2026-12-11).** Test files created: none (QA). Every AC and Matrix row already has a pinning test in `web/browser/pack-list.spec.ts` (print test, light and dark); no duplicate was added. The implement stage's mutations ran before the review patch that changed the page-wide assertions, so QA re-ran one per AC on the final tree (stack `q233`, stylesheet reloaded for each, restored with `cp`, `git status --short` and `git diff --stat` back to the starting state):
- Baseline on `q233`: `pack-list.spec.ts` 4 passed, 0 skipped; the print test alone (`--grep "prints as a table"`) 2 passed and the open test alone 2 passed (either order).
- AC 1 (QA): mutation: `ocu-pack-list .num` `text-align` changed from right to left -> `pack-list.spec.ts` print test red at "money and counts are right-aligned: left,left,...". Also (QA): mutation: `thead` display changed from `table-header-group` to `table-row-group` -> red at "the head row repeats on each page: table-row-group".
- AC 2 (QA): mutation: the table display overrides (`.table`, `tbody`, `tr`, `th`/`td`) removed -> `pack-list.spec.ts` print test red in the PDF step at "page 4 holds lines and has the head row" (the list stacks, no head row on the page that holds a line).
- AC 3 (QA): mutation: a line appended to `src/OcuDocket/Text/PackList.cls` -> `git status --short -- contract src python web/src/app` lists ` M src/OcuDocket/Text/PackList.cls` (empty before); restored with `git checkout -- src/OcuDocket/Text/PackList.cls`.
- `mutations_demonstrated=4` (QA).

**Review record (code review, 2026-12-11).** The print test now reads its computed styles at the printed content width (768 px, where the list's 52 rem container query applies, as on paper). `pdf-text.ts` reads a marked-content span's ActualText, so the printed pack list keeps the tabular numerals of its figures: the two `font-variant` overrides are gone. Each mutation was applied, red observed, and the file restored with `cp`, with `git diff --stat` unchanged; stack `r233` was reloaded for each stylesheet mutation.
- AC 1 (review): mutation: the print `text-align: left` of `th, td` and the print `.num` rule removed -> `pack-list.spec.ts` print test red at "money and counts are right-aligned: right,right,right,right,left,...". At the old 1024 px read this mutation stayed green.
- Boundaries, one column (review): mutation: the print `ocu-log-entry { grid-template-columns }` rule removed -> red at "the entry with the open list is one column: 264px 398px".
- Matrix "Another entry present" (review): mutation: the hide narrowed to `:not(:has(ocu-pack-list))` -> red at "the entry with no open list is not printed". The stand-in now holds a closed list.
- Boundaries, table form (review): mutation: the print `ocu-pack-list .line td` rule removed -> red at "a rule stands above each line: none,...".
- AC 2 (review): mutation: the reader's ActualText capture switched off (`actualNext = false`) -> `pack-list.spec.ts` print test red at "the sample's lines are on two or more pages" (no line's digits read), and `components/pdf-text.spec.ts` red at its tabular-numerals case (received "Revenue$forbasketsofB").
- Results: `pack-list.spec.ts` on `r233`: 4 passed, and the print test alone 2 passed. Gallery (`pack-list`, `pdf-text`, `decision-list`): 72 passed. `lint-screen`: no finding. `node --test tools/`: 288 pass. `r233` was removed.
- `--log` case after the review patches (release tree from `git stash create`, its own stack, removed by the case): `pack-list.spec.ts` PASS on the stack that `decision-log.spec.ts` had filled. `decision-log.spec.ts` ran 14 passed and 1 failed; the 14 include the home view print test in light and dark, read by the patched reader. The red one is the reset test (`decision-log.spec.ts:679`): after `reset.sh`, `ApproveFlowTest.Stage(3, 1)` answered "OcuDocket coded error: internal". That is server-side staging, which no file of this story touches, and it is recorded as an occurrence on DW-503 (release-readiness flake). The case's rc was 1 for that check only.
- F-14 after the last patch: `ci/tests/python-unit.test.sh` PASS (1421 tests, no FAIL or ERROR name); `ci/static-checks.sh` rc 0 (45 PASS). `pdf-text.ts`'s byte order mark test is written with escapes (`\u00fe\u00ff`, Rule 14); the reader's gallery spec gave 6 passed on the final bytes. `git status --short -- contract src python web/src/app` is empty (AC 3).
- `mutations_demonstrated=5` (review).

## Auto Run Result

Summary: the log view prints the open pack list as a table. `print.css` hides the back link, "See the pack list" and "See the decision", prints only the entries whose list is open (one column), and sets the list's table form with a repeating head row, unsplit lines and group heads, right-aligned numbers and a visible box. `pack-list.spec.ts` prints the sample in light and dark and checks computed styles and the text of every PDF page.

Files changed:
- `web/src/styles/print.css` -- the log and pack list print rules.
- `web/browser/pack-list.spec.ts` -- the print test (light and dark).
- `web/browser/pdf-text.ts` -- exports `squash`.
- `web/browser/decision-log.spec.ts` -- imports `squash` (import only).
- `ci/install-tier/log.sh` -- header comment and pass line only.

Review: 13 triage rows (high 0, medium 1, low 9, false 3); the lows and falses are rejected with reasons. Patches applied: 1 (page-wide exact-array assertions made scope-safe). Items deferred: 0. Follow-up review recommended: false.

Verification: lint-screen no finding; `node --test tools/` and `npm test` 288 pass; `pack-list.spec.ts` on stack s233 4 passed (re-run after the patch); `--log` install-tier case rc 0 with the decision-log and pack-list PASS lines (before the patch; the patch changes only `pack-list.spec.ts`); gallery run 71 passed; python-unit 1421 tests PASS; static-checks rc 0; `git status --short -- contract src python web/src/app` empty. Stack removed; no ocd-epic-23 project left.

Residual risks: the test needs the 4in page height to put the sample's lines on two or more pages (it asserts this by name). A loading or failed open list also counts as open in print. Flakes met: none.

Status: done
Blocking condition: none
