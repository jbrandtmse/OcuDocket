---
title: 'Story 33.5: Measure the pack list in the real log'
type: 'chore'
created: '2026-12-13'
status: 'done'
baseline_revision: 'ddbd46f294c1a61143992b3c2ab117436f53c04a'
baseline_commit: 'ddbd46f294c1a61143992b3c2ab117436f53c04a'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad/custom/skill-rules.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred:
  - summary: 'web/src/app/log/pack-list.component.css comment above the 52 rem container query says the 131/8 fixture needs 47 rem with no wrapped cell; measured in the real log with the amended headings (Story 32.3) the seven columns need about 1,553 px (97 rem). The comment is a stale claim; the 52 rem rule itself is not wrong for the shipped layout (the slot is 46.9 rem at most).'
    evidence: 'Story 33.5 plan measurement, Chromium, real pack list log-0001 (139 lines), per-column max-content widths 222+299+82+284+239+83+344 px'
    location: 'web/src/app/log/pack-list.component.css (comment before @container (width < 52rem))'
    severity: low
---

<intent-contract>

## Intent

**Problem:** UX-DR104 and Story 22.3 AC 1 describe a seven-column pack-list table that stacks only "if seven columns do not fit at 1024"; the real log's slot width was only inferred (DW-601, U-193). Separately, some served public text still names a part its own way instead of by its dataset name (DW-670, owner ruling U-223).

**Approach:** The plan stage measured the slot in Chromium (Design Notes): the table never shows at 1280 or 1440, so the planning text is reconciled to the stacked layout (spec text only, the lead edits it) and a browser smoke check pins the stacked layout at 1280 and 1440. The DW-670 texts change to dataset names, and each change is pinned by a tier 1 test.

## Boundaries & Constraints

**Always:** The new browser check compares every label and value with what `GET /v1/log` served (AD-15: no heading or figure is hard-coded). It runs inside the existing serial describe of `web/browser/pack-list.spec.ts`, which writes the sample and puts it back. Part names are read from the supplied dataset (host cache), never typed into a test. Public text uses US spelling, says only what the product does, and names no other entry.

**Never:** No `web/src` change; the shipped stacked layout reads cleanly (screenshots), so this is not a layout story. No edit to planning artifacts (`epics.md`, `DESIGN.md`, `EXPERIENCE.md`, mockups): they are recorded under Design Notes for the lead. No edit to held files (`held-files.txt`). Contract examples and screen-test fixtures stay as they are, because no changed text or test needs them. No new test file, so the one-job-per-test-file check and the workflow are untouched. Never run `ci/tier.sh 2`, never name a stack `tier2`, never touch `ocd-epic-33-tier2`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Log at 1280 (DW-601) | Sample entry's pack list open, viewport 1280 x 900 | Slot under 52 rem; head row hidden; each line stacks: first cell's value in body-strong weight, label hidden; the other six cells show the served heading as a label, then the served value; nothing wider than the list's box | Test fails naming the width and the cell |
| Log at 1440 (DW-601) | Same, viewport 1440 x 900 | Same as at 1280 (slot measured 750 px at both) | Same |
| Lots task texts (DW-670) | Lots catalog | `lots.task.request` and `lots.task.checked` hold the found part's full dataset name, "Candy Canes (12 ct)" | `test_readme_lots` fails naming the key |
| README short today (DW-670) | `docs/readme/38-short-today.md` line 3 | The shippable marker is followed by "<n> units can ship"; `ci/readme.py` still finds n = 70 = `expected/` | README test fails |
| README order short parts (DW-670) | `docs/readme/39-order-short-parts.md` line 25 | "Dark Chocolate Santas" and "Gingerbread Cookies (10 ct)" (dataset names) where it said "the Santas" and "the Gingerbread Cookies" | README test fails naming the name |

</intent-contract>

## Code Map

- `web/browser/pack-list.spec.ts` -- the sibling to extend: the serial describe `the pack list on the real log API` (beforeAll writes steps "0 1 2a 3" and `PackListEntryTest.Sample()`, afterAll cleans), `read()`, `cellsOf()`, `COLUMN_KEYS`, `words()`; tests open `#/log` at 1024 x 768. The print test already reads styles at 768 px "where the list's own layout would stack it".
- `web/browser/stack.ts` -- `signIn`, `stackName`, `address`, `session`; reuse, no change.
- `web/browser/watch.ts` -- `watchProblems`; reuse.
- `web/src/app/log/pack-list.component.css` -- READ ONLY: `:host { container-type: inline-size }`; `@container (width < 52rem)` hides `thead`, makes cells blocks, shows `.label`, `.cell.first .label` hidden, `.cell.first .value` in `--type-body-strong-font-weight` (600).
- `web/src/app/log/pack-list.component.html` -- READ ONLY: `th.head`, `td.cell[.num][.first] > span.label + span.value`.
- `web/src/app/log/log-entry.component.css`, `web/src/app/shell/root.component.css` -- READ ONLY: the slot is `content-max` 1120 px less gutters, box border, entry padding, the 16.5 rem deadline column and its gap.
- `ci/install-tier/log.sh` -- runs `browser/pack-list.spec.ts` on its stack (lines 18-24 header, ~102-112 run and PASS line). Footprint; not held. `ci/install-tier.sh` is held (epic21) and needs no change.
- `src/OcuDocket/Text/Lots.cls:21,33` -- `lots.task.request`, `lots.task.checked` (not held).
- `python/tests/test_readme_lots.py` `ReadmeTaskTexts.test_the_request_and_checked_texts_hold_the_found_products_name_and_the_request_its_minimum_days` (~line 190) -- strips the "(12 ct)" suffix before `assertIn`; `names()`, `figures()`, `catalog()` helpers.
- `python/tests/test_readme_short_today.py` (`readme()`, phrase test ~line 86), `python/tests/test_readme_order_short_parts.py` (`readme()`, `words()`, phrase test ~line 86); `python/tests/test_order_short_parts_catalog.py` `name_of(code)` (dataset name of `part004`, `part008`).
- `docs/readme/38-short-today.md:3`, `docs/readme/39-order-short-parts.md:25` -- the README texts.
- Read-only pins of the Lots texts that need no change: `src/OcuDocket/Test/Api/LotsTest.cls` (held; compares with `Renderer.Render`), `web/src/app/lots/lots.spec.ts` (held; reads `strings[...]`), `web/browser/next-expiring.spec.ts:145` (reads the catalog dump). `web/src/generated/` and `web/dist-gallery/` are untracked build output.

## Tasks & Acceptance

**Execution:**
- `web/browser/pack-list.spec.ts` -- inside the existing top describe (after the scheme loop, so it shares the sample), add one test, light scheme: for each width of [1280, 1440] (`test.step` per width) set the viewport to width x 900, open `#/log`, sign in, open the sample entry's list, wait for both `tbody`. Assert: the `ocu-pack-list` host width / root font size < 52 (rem), and annotate the measured px; `thead` computed `display` is `none`; for every `tr.line` of the sample, the first `td`'s `.label` is `display: none` and its `.value` font-weight equals `--type-body-strong-font-weight` read from `document.documentElement`; each other `td`'s `.label` is displayed and its text equals `list.columns[COLUMN_KEYS[i]]` as served; every line's seven `.value` texts equal `cellsOf(line)` in served order; the `.box` has `scrollWidth <= clientWidth` and no `td` right edge exceeds the box's right edge; no console problem. Update the file's header comment to say what the new test pins -- DW-601: pin the layout that shows in the real log.
- `ci/install-tier/log.sh` -- extend the header sentence about `pack-list.spec.ts` and its PASS text to say the open list stacks with labels at 1280 and 1440 -- keeps the tier's own words true.
- `src/OcuDocket/Text/Lots.cls` -- `lots.task.request`: "The example asks for the next-expiring lot of Candy Canes (12 ct). It gives no minimum days, so the call uses 21, as the contest states the rule."; `lots.task.checked`: "Next-expiring lot of Candy Canes (12 ct)" -- DW-670, U-223.
- `python/tests/test_readme_lots.py` -- in that test, assert the full dataset name (`names()[found part]`, no suffix stripped) is in both texts; update the module docstring if it says otherwise -- DW-670 pin.
- `docs/readme/38-short-today.md` -- line 3: `-->70 can ship,` becomes `-->70 units can ship,` (the marker stays first; 70 is `expected/supplied/2026-12-11/step-3-engine.json` `short-today.part001.shippable`) -- DW-670.
- `python/tests/test_readme_short_today.py` -- add an assertion (in the phrase test or a new method) that the README matches `short-today\.part001\.shippable -->[\d,]+ units can ship` -- DW-670 pin.
- `docs/readme/39-order-short-parts.md` -- line 25 becomes: "...as of Friday, December 11, 2026, December 21, 2026 for Dark Chocolate Santas and January 3, 2027 for Gingerbread Cookies (10 ct). Each line carries the part's one price, so an order's value is its units times that price (<marker>$34,352.50 for Dark Chocolate Santas and <marker>$20,970.00 for Gingerbread Cookies (10 ct))." Markers and every other word unchanged -- DW-670.
- `python/tests/test_readme_order_short_parts.py` -- add a test: the paragraph that starts "Approving the full or the cautious order" contains `name_of("part008")` and `name_of("part004")` at least twice each and does not match `\bthe Santas\b` -- DW-670 pin.

**Acceptance Criteria:**
- Given a fresh stack with the sample entry, when `pack-list.spec.ts` runs, then every test passes (the existing four and the new one) with none skipped, and the new test fails if the list shows its seven-column table at 1280 or 1440.
- Given the changed texts, when `ci/readme.py` checks the README parts and `python/tests/test_readme_*.py` run, then every figure and definition marker still matches with none skipped and the new pins pass.
- Given the full tier 1 suites (`python-unit`, `static-checks`, `web`, `catalogs`, `readme`), when they run once, then they pass, so no other pin of the Lots texts or the README broke.

### Review Findings

Code review 2026-12-13 (tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor): 26 rows (blind 7, edge 9, gap 6, auditor 3, lead 1), 15 entries (high 0, medium 1, low 14): 13 patch, 2 defer, 6 rejected.

- [x] [Review][Patch] The overflow clauses cannot catch a wrap-rule regression with the three-line sample: a cell is block-level, so its edge passes the box only on a width change, and the sample's text fits unwrapped; the header said more than the test checks (verification-gap; QA's open question) [web/browser/pack-list.spec.ts:28]
- [x] [Review][Patch] The header sentence compares the box with itself ("neither the list's box nor any cell is wider than the box") [web/browser/pack-list.spec.ts:29]
- [x] [Review][Patch] The seven cells of a line are never seen to stand one under another, though the test is titled "stacks" [web/browser/pack-list.spec.ts:394]
- [x] [Review][Patch] The label is never seen before its value (matrix: "the served heading as a label, then the served value") [web/browser/pack-list.spec.ts:397]
- [x] [Review][Patch] An empty served heading would pass the label check (both sides empty) [web/browser/pack-list.spec.ts:401]
- [x] [Review][Patch] Only the first cell's weight is read: every value in body-strong would pass [web/browser/pack-list.spec.ts:396]
- [x] [Review][Patch] The cell-overflow check counts cells and names none (matrix: "Test fails naming the width and the cell") [web/browser/pack-list.spec.ts:370]
- [x] [Review][Patch] The 1440 step was never seen red on its own (the four mutations went red at 1280) [## Verification]
- [x] [Review][Patch] AC 3 (the full tier 1 suites) has no `mutation:` line [## Verification]
- [x] [Review][Patch] The README 39 pin counts each dataset name but does not tie it to its own figure: the two names swapped would pass [python/tests/test_readme_order_short_parts.py:107]
- [x] [Review][Patch] The README 39 negative check is narrow: a short "Gingerbread Cookies" or a "The Santas" at a sentence start passes [python/tests/test_readme_order_short_parts.py:112]
- [x] [Review][Patch] The README 39 pin fails naming the part code, not the dataset name (matrix: "fails naming the name") [python/tests/test_readme_order_short_parts.py:110]
- [x] [Review][Patch] Test module docstrings: `test_readme_lots.py` line 9 runs to 187 characters; `test_readme_order_short_parts.py` and `test_readme_short_today.py` do not state their new pins, nor the former its dataset-cache need [python/tests/test_readme_lots.py:9]
- [x] [Review][Defer] `ci/install-tier/log.sh` is now held by epic26 (held-files.txt written 15:06, after `1c246b98` at 12:34), and `OCD-epic26` `8cefd29b` (Story 26.3) rewrites the same header lines: a three-way merge of the file has one conflict, in the header comment; the PASS-line hunk merges clean [ci/install-tier/log.sh:24] — deferred: held, not patchable in this story; DW-728 escalated owner=burndown; resolution at merge: keep 26.3's header and insert this story's clause after "no control, link or other entry;"
- [x] [Review][Defer] `log.sh` wording: "the served heading before each value" (the first cell's label is hidden), light mode not said, and the run comment at line 101 names only 1024 [ci/install-tier/log.sh:25] — deferred: held; DW-729 wontfix-accepted, reopen_if the DW-728 merge leaves the wording

Rejected:
- edge `false`: no `document.fonts.ready` wait. The values read (slot width, container-query state, computed weight, the order of rectangles) do not depend on font metrics, and with `overflow-wrap: anywhere` the overflow outcome for this text is the same in any font.
- edge `false`: scroll and client widths round apart. The slot is a whole 750 px at both widths (measured; 1120 - 48 - 2 - 40 - 264 - 16), so both widths are whole numbers.
- edge `false`: `next()` raises StopIteration when the paragraph is missing. That is a loud red pointing at the line, not a silent pass.
- edge `false`: several shippable markers. Part 38 holds exactly one `short-today.part001.shippable` marker.
- edge `low`: README 39 lines 7, 12 and 27 still say "the Santas". Left as is by ruling (U-223; Design Notes "Decided in-stage" 3).
- gap `false`: the README 39 pin reads a dataset cache it did not create. It reads the suite's documented fixture (`dataset_cache`), which `ci/tests/python-unit.test.sh` fetches first and `test_readme_lots.py` already reads. A missing cache fails loudly with the fetch command, and no other test's state or run order is involved. The other half of that gap row, "the other Lots pins cannot fail", is by design (AD-15: they compare with the catalog's renderer). Restating AC 3 would edit the spec's intent. Its missing mutation line is the patch above.

## Spec Change Log

## Review Triage Log

### 2026-12-13 — Review pass
- verdicts: 20 findings (blind 7, edge 9, gap 4, intent 0; several share a row below) — high 0, medium 1, low 16, false 3, maybe-false 0
- findings:
  - `[low]` `[patch]` Blind: the 750 px claim in the WINDOW_WIDTHS comment is not asserted (also Edge) — comment now says "under 52 rem", which the test asserts.
  - `[low]` `[patch]` Blind: the inserted `log.sh` header lines wrap unevenly — re-wrapped.
  - `[medium]` `[patch]` Gap: only the head-row clause of the browser AC had a `mutation:` line — three mutations applied and observed red (weight, first label, served heading), lines written, tree restored.
  - `[low]` `[patch]` Gap and Edge: the per-line loops would pass vacuously for an empty group — `expect(expected.length ...).toBeGreaterThan(0)` added per group.
  - `[low]` `[reject]` Blind, Edge, Gap (three rows): README 39 lines 7, 12 and 27 still say "the Santas", and the new pin covers one paragraph only (five findings: blind 2, edge 2, gap 1) — the ruling (U-223) and Design Notes "Decided in-stage" 3 limit the change to line 25; the lead may extend it. Spec-bound.
  - `[low]` `[reject]` Blind: no step on the table side of the 52 rem boundary, and light mode only — the intent pins the stacked layout at 1280 and 1440; the table side is shown by the print test at 768 and by Design Notes "Decided in-stage" 1.
  - `[low]` `[reject]` Blind: the box is not compared with the page width — a box wider than the page is not reachable with the slot at 750 px; fix adds a branch for nothing met.
  - `[low]` `[reject]` Gap: the sample's short text cannot overflow — chosen in-stage (Design Notes, Decided in-stage 2); the header comment says what is compared.
  - `[low]` `[reject]` Edge, Gap: `log.sh` greps the file name, not "5 passed" — the same gate as the sibling claims; the Verification run shows 5 passed.
  - `[false]` `[reject]` Edge: sign-in flash at the second width — the test waits for the sign-in form or the header readout and branches on the form; it passed at both widths in every run.
  - `[false]` `[reject]` Edge: the weight token compared as a raw string — the token is "600" in the page and a mismatch fails loudly, never silently.
  - `[false]` `[reject]` Edge: the README 39 test reads the dataset cache and others do not — `test_readme_lots` and `name_of()` fail loud the same way, by design.
  - `[low]` `[reject]` Edge: the whole-array `toEqual` does not name the cell — the failure message names width and group and Playwright prints the differing cell.
  - `[none]` `[reject]` Intent-alignment layer: a description, no finding; the planning text is the lead's by design and the generated strings file is untracked build output.

## Design Notes

**Measurement (DW-601), 2026-12-13, by the plan stage.** Throwaway stack `ocd-epic-33-e33meas` (`ci/stack.sh up --env OCUDOCKET_STEPS='1 2a 3'`, as of 2026-12-11, attempt=1), Approve of `short-today__PART001` option `by-revenue` over HTTP (200 applied, entry `log-0001`, 139 lines: 131 ship, 8 wait, the real store names and the amended headings). Chromium (playwright from `web/node_modules`), light mode, `#/log`, list opened from "See the pack list". Stack taken down after.

| Viewport | main | log box | entry | pack-list slot | layout shown |
| --- | --- | --- | --- | --- | --- |
| 1024 | 1024 px | 976 px | 974 px | 654 px (40.88 rem) | stacked, no head row |
| 1280 | 1120 px | 1072 px | 1070 px | **750 px (46.88 rem)** | stacked, no head row, no horizontal overflow |
| 1440 | 1120 px | 1072 px | 1070 px | **750 px (46.88 rem)** | stacked, no head row, no horizontal overflow |

The slot is 1120 (content-max) - 48 (gutters) - 2 (box border) - 40 (entry padding) - 264 (deadline column) - 16 (gap) = 750 px, the same at every window from about 1168 px up, so the table never shows on screen at any desktop width (threshold 52 rem = 832 px). The seven columns unwrapped need about 1,553 px (97.07 rem): Store 222, Basket 299, Quantity 82, Requested ship date 284, "Candy Canes (12 ct) needed" 239, Revenue 83, "Revenue per unit of Candy Canes (12 ct)" 344. Screenshots (scratchpad, session-only): `<tmp>/claude-501/s/251290080426/scratchpad/e33-packlist-1024.png`, `.../e33-packlist-1280.png`, `.../e33-packlist-1440.png`; raw numbers `.../e33-measure.json`, `.../e33-columns.json`. The stacked list reads cleanly (store in body-strong, each field after its label, money and counts right-aligned), so the shipped layout is not broken and no `web/src` change is needed. The printed list is a table with its head row (Story 23.3, the print test in `pack-list.spec.ts`).

**Needs planning change: `epics.md` UX-DR104 (line 581).** Replace "Rows have seven columns: "Store", "Basket", "Quantity", "Requested ship date", "Candy canes needed", "Revenue", "Revenue per candy cane"; all lines show" with "Rows have seven fields with their headings from the API: "Store", "Basket", "Quantity", "Requested ship date", "Candy Canes (12 ct) needed", "Revenue", "Revenue per unit of Candy Canes (12 ct)"; all lines show", and replace "If seven columns do not fit at 1024, each row stacks with no head row: the first cell in body-strong, then each other cell after its heading as a label." with "On screen each row stacks with no head row: the first cell in body-strong, then each other cell after its heading as a label (the list's slot in the decision log is at most 750 px wide at any window width, and the seven columns need about 1,553 px; measured in Chromium at 1024, 1280 and 1440 px, Story 33.5). Printed, the list is a table with its head row on every page (Story 23.3). [AMENDED 2026-12-13, Story 33.5, DW-601, U-193]"

**Needs planning change: `epics.md` Story 22.3 (lines 6538-6542).** AC 1's "**And** rows have seven columns with their headings from the API (...)" becomes "**And** each row has seven fields with their headings from the API (...)" (headings unchanged), and the AC "**Given** the seven columns do not fit at 1024 px / **When** the component lays out / **Then** each row stacks with no head row: ..." becomes "**Given** the list's slot in the decision log, at most 750 px wide at any window width (measured, Story 33.5) / **When** the component lays out on screen / **Then** each row stacks with no head row: the first cell in body-strong, then each other cell after its heading as a label; printed, the list is a table with its head row (Story 23.3) [AMENDED 2026-12-13, Story 33.5, DW-601, U-193]".

**Needs planning change: `DESIGN.md` (held by epic34).** Line 1047 `pack-list` row: "Seven columns at 1024 are not measured; if they do not fit, each row stacks, ..." becomes "On screen each row stacks (measured in Story 33.5: the slot in the log is at most 750 px wide and the seven columns need about 1,553 px), with no head row: ...; printed, the list is a table with its head row." Line 836: "the seven columns of `pack-list` | Not drawn and not measured" becomes "... | Not drawn; measured in Story 33.5: they do not fit, the rows stack".

**Needs planning change (DW-670 text):** the old request text "The example asks for the next-expiring lot of Candy Canes. ..." also stands in `epics.md` UX-DR97 (line 565) and Story 6.2 (line 3007), `EXPERIENCE.md:745` (held by epic34) and the mockup `key-task-checks.html` (lines 247, 307; row name at 317): each becomes "...lot of Candy Canes (12 ct). ..." and "Next-expiring lot of Candy Canes (12 ct)".

**Decided in-stage:**
1. The smoke check pins both 1280 and 1440 (the brief asks for 1280; the AC says "pins the layout that shows", and both show the same layout), in light mode only: the layout does not depend on the scheme.
2. The check uses the 3-line sample of `PackListEntryTest.Sample()`, not a real Approve: the stacked layout follows the slot width (a container query), not the content, and the sample is what the spec already writes and cleans.
3. `39-order-short-parts.md`: only line 25 changes, as ruled. Lines 7 and 27 say "the Santas" after line 3 named "Dark Chocolate Santas" in full; that is a short reference, not a different name, and it is not in DW-670's list. The lead may extend it.
4. Line 25 drops "the" before the names ("for Dark Chocolate Santas"), as line 3 does.
5. The stale CSS comment (47 rem) is not edited (no `web/src` change, per the brief); it is under `deferred:`.

**ADs:** AD-15 (texts and headings come from the server; the browser test compares with served text, the catalog holds the wording), AD-22 (browser tier on a running stack; tier 1 README and catalog tests), AD-23 (only `ci/stack.sh` starts stacks; one per lane). No AD is contradicted.

**Extend, don't copy (Rule 2):** the new browser test extends `pack-list.spec.ts`'s describe and reuses `read`, `cellsOf`, `COLUMN_KEYS`, `signIn`, `watchProblems`; the README pins reuse `readme()`/`words()` of their files, `names()` of `test_readme_lots.py` and `name_of()` of `test_order_short_parts_catalog.py`. U-214 check: the sibling spec matches AD-15 for headings and cells (served text). Its `PLAN_LINE` constant is hard-coded; do not copy that for the labels.

**Integration ACs (Rule 1/2):** no service, module or shared component is introduced. Consumed-by: none. Consumes: `GET /v1/log` (served pack list), the Lots catalog through `ci/catalogs.py`, `ci/readme.py`.

**Ledger (Rule 17):** DW-601 is addressed (measurement above, planning changes, the browser task); DW-670 is addressed (the Lots, README and test tasks).

**Footprint extensions:** `src/OcuDocket/Text/Lots.cls`, `docs/readme/38-short-today.md`, `docs/readme/39-order-short-parts.md` (outside the Epic 33 footprint, not held). Held-file grants: none needed.

## Verification

Throwaway environment: one `ci/stack.sh` stack named `e33pack`, started after `docker compose ls -a | grep ocd-epic-33` shows none of this lane (the lead's `ocd-epic-33-tier2` excepted), taken down at the end. Export `TMPDIR` and `OCD_STACK_ROOT` as the session scratchpad.

**Commands:**
- `(cd python && python3 -I -B -m unittest discover -s tests -t . -p 'test_readme_*.py')` -- (loop) expected: OK, the new pins included.
- `bash ci/tests/readme.test.sh` -- (loop) expected: PASS.
- `bash ci/tests/catalogs.test.sh` -- (loop) expected: PASS.
- `bash ci/stack.sh up --name e33pack` -- (loop) expected: rc 0, attempt=1; note `port=`.
- `(cd web && OCD_SCREEN_STACK=e33pack OCD_SCREEN_URL=http://127.0.0.1:<port>/ocudocket/ OCD_SCREEN_USER=sam OCD_SCREEN_PASSWORD=ocudocket node_modules/.bin/playwright test browser/pack-list.spec.ts)` -- (loop) expected: 5 passed, 0 skipped.
- `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","OcuDocket.Test.Api.LotsTest","/nodelete")\n' | bash ci/stack.sh session --name e33pack SC` -- (once) expected: All PASSED (the catalog compiles and the row label is the rendered text).
- `bash ci/stack.sh down --name e33pack` -- (loop) expected: rc 0; `docker compose ls -a | grep ocd-epic-33-e33pack` empty.
- `bash ci/tests/python-unit.test.sh` -- (once) expected: PASS (log under the scratchpad; grep `FAIL:`/`ERROR:`).
- `bash ci/static-checks.sh` -- (once) expected: PASS.
- `bash ci/tests/web.test.sh` -- (once) expected: PASS.

**Mutations (Rule 19), each applied, observed red, reverted, tree identical:**
- browser AC: mutation: `@container (width < 52rem)` changed to `@container (width < 40rem)` in `web/src/app/log/pack-list.component.css`, stack reloaded (`ci/stack.sh reload --name e33pack`) -> the new test "the open list stacks on screen at 1280 and at 1440 px" went red at the 1280 step ("the head row is hidden at 1280 px", expected "none", received "table-header-group"); restored, reloaded, 5 passed.
- browser AC, weight: mutation: the `font-weight: var(--type-body-strong-font-weight);` line removed from `.cell.first .value` in `pack-list.component.css`, stack reloaded -> the new test went red ("the first cell's value is in the body-strong weight at 1280 px", expected "600", received "400"); restored with `git checkout`.
- browser AC, first label: mutation: the `.cell.first .label { display: none; }` rule removed, stack reloaded -> red ("the first cell's label is hidden at 1280 px", expected "none", received "block"); restored with `git checkout`.
- browser AC, served heading: mutation: the label span of `pack-list.component.html` shows `column.key` instead of `list.columns[column.key]`, stack reloaded -> red ("the label of basket is the served heading", expected "Basket", received "basket"); restored with `git checkout`, reloaded, 5 passed. The 1440 step has the same assertions in the same loop; the slot is the same width at both, so no mutation tells the steps apart.
- Lots texts: mutation: "Next-expiring lot of Candy Canes" put back in `lots.task.checked` -> `test_readme_lots` (`test_the_request_and_checked_texts_hold_the_found_products_full_dataset_name_...`) went red.
- README 38: mutation: "units " removed on line 3 -> `test_readme_short_today` `test_the_shippable_figure_is_stated_in_units` went red.
- README 39: mutation: "for the Santas and January" put back on line 25 -> `test_readme_order_short_parts` `test_what_approve_creates_names_the_ordered_parts_by_their_dataset_names` went red (part008 and the "the Santas" pattern).

QA stage (2026-12-13), no new test file; no stack started. Every AC already had a pinning test with an observed red; the tier 1 mutations were re-applied on the final tree (each reverted by `cp` from a scratchpad copy, `git status --short` and `git diff --stat` identical before and after):
- (QA) mutation: `lots.task.checked` put back to "Next-expiring lot of Candy Canes" in `src/OcuDocket/Text/Lots.cls` -> `test_readme_lots` `test_the_request_and_checked_texts_hold_the_found_products_full_dataset_name_and_the_request_its_minimum_days` red (the test reads the catalog source through `ci/catalogs.py`, so it is the catalog pin).
- (QA) mutation: "(12 ct)" removed from `lots.task.request` only -> the same test red (each text is asserted on its own, with its key as the message).
- (QA) mutation: "units " removed on line 3 of `docs/readme/38-short-today.md` -> `test_readme_short_today` `test_the_shippable_figure_is_stated_in_units` red.
- (QA) mutation: "for Dark Chocolate Santas and January" put back to "for the Santas and January" on line 25 of `docs/readme/39-order-short-parts.md` -> `test_readme_order_short_parts` `test_what_approve_creates_names_the_ordered_parts_by_their_dataset_names` red (part008 count and the "the Santas" pattern); and "(10 ct)" removed after the second name -> same test red for part004.
- (QA) Browser AC: the four implement-stage mutations stand (head row, weight, first label, served heading); the box-overflow clauses (`scrollWidth`, cell right edge) have no observed red (secondary to the AC, which is the table versus the stack; no stack started, per the brief).
- (QA) After the mutations: `test_readme_*.py` 96 OK, `ci/tests/readme.test.sh`, `catalogs.test.sh`, `install-tier-cli.test.sh` PASS, `bash -n ci/install-tier/log.sh` OK.

Code review (2026-12-13), on one fresh stack `e33cr` (`ci/stack.sh up --name e33cr`, attempt=1; taken down after): the patched `pack-list.spec.ts` ran 5 passed, 0 skipped, before and after the mutations. Each browser mutation is a CSS rule that a scratch copy of the spec injects into the page with `page.addStyleTag` once the list is open, because `web/src` is held. Each copy was restored with `cp` and checked byte-identical with `cmp`. The tier 1 mutations were restored with `cp`, and `git status --short` and `git diff --stat` were identical before and after each.
- (review) browser AC, the 1440 step: mutation: `:root { --spacing-content-max: 87.5rem }` injected at the 1440 step only -> red at 1440 ("the list's slot at 1440 px is under 52 rem (1030 px)", received 64.375); the 1280 step passed.
- (review) browser AC, overflow clause: mutation: `ocu-pack-list td { min-width: 900px }` -> red ("no cell passes the box's right edge at 1280 px", naming each cell). This answers QA's open question. Rule 19 asks for one observed red per AC, and AC 1's pinning assertion (table against stack) has four. This red shows that the overflow clause fails on a width change. With the three-line sample it cannot catch a wrap-rule regression, and the test header now says so.
- (review) browser AC, stacking: mutation: `ocu-pack-list .line td { display: inline-flex }` -> red ("the ship line 1: basket stands under store at 1280 px").
- (review) browser AC, label before value: mutation: `ocu-pack-list .label { order: 1 }` -> red ("the ship line 1: the value of basket stands after its label at 1280 px").
- (review) browser AC, the other values' weight: mutation: `ocu-pack-list .value { font-weight: var(--type-body-strong-font-weight) }` -> red ("the value of basket is not in the body-strong weight at 1280 px").
- (review) README 39, each name with its figure: mutation: the two names swapped in the cost clause of line 25 -> `test_what_approve_creates_names_the_ordered_parts_by_their_dataset_names` red for both parts (the name after each full-cost marker).
- (review) README 39, no short form: mutation: "The order goes to that supplier" made "The Santas order goes to that supplier" -> the same test red ("3 != 2 : every mention of Santas is the dataset name Dark Chocolate Santas"); the old case-sensitive `\bthe Santas\b` check stayed green.
- (review) AC 3: mutation: `lots.task.checked` put back to "Next-expiring lot of Candy Canes" in `src/OcuDocket/Text/Lots.cls` -> `bash ci/tests/python-unit.test.sh` exit 1, FAIL naming `test_readme_lots` `test_the_request_and_checked_texts_hold_the_found_products_full_dataset_name_and_the_request_its_minimum_days` (1777 tests run).
- (review) After the patches: `test_readme_*.py` 96 OK; `bash ci/tests/python-unit.test.sh` PASS (1777 tests); `bash ci/static-checks.sh` PASS.

Shared surfaces: the Lots catalog texts `lots.task.request` and `lots.task.checked` (pinned by `test_readme_lots.py`; read through the catalog by `LotsTest.cls`, `web/src/app/lots/lots.spec.ts`, `web/browser/next-expiring.spec.ts`, which need no change); the README parts 38 and 39 (`ci/readme.py` markers, `test_readme_short_today.py`, `test_readme_order_short_parts.py`); `web/browser/pack-list.spec.ts` (run by `ci/install-tier/log.sh`; no new test file, so the one-job-per-test-file check is unchanged). Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

Summary: DW-601: one browser test in `web/browser/pack-list.spec.ts` pins the stacked pack list at 1280 and 1440 px, every label and value compared with what `GET /v1/log` served; `ci/install-tier/log.sh` says so. DW-670: `lots.task.request` and `lots.task.checked` name "Candy Canes (12 ct)"; README part 38 says "70 units can ship"; README part 39 line 25 names the parts by their dataset names; each is pinned by a tier 1 test. No `web/src` change; planning text left to the lead (Design Notes).

Files changed:
- `web/browser/pack-list.spec.ts` -- the new test, `WINDOW_WIDTHS`, header comment.
- `ci/install-tier/log.sh` -- header sentence and PASS text.
- `src/OcuDocket/Text/Lots.cls` -- the two task texts.
- `docs/readme/38-short-today.md`, `docs/readme/39-order-short-parts.md` -- the README texts.
- `python/tests/test_readme_lots.py`, `test_readme_short_today.py`, `test_readme_order_short_parts.py` -- the pins.
- this spec.

Review: 20 findings from three layers (the fourth is descriptive); 4 patched (comment claim, `log.sh` wrap, three recorded mutations for the browser AC, empty-group guard), 0 deferred this pass, 16 rejected with reasons in the Review Triage Log (README 39 lines 7, 12 and 27 are spec-bound, ruling U-223). Follow-up review recommended: false (one medium patched).

Verification: `test_readme_*.py` 96 OK; `ci/tests/readme.test.sh`, `catalogs.test.sh`, `static-checks.sh`, `web.test.sh` PASS; `python-unit.test.sh` PASS (1777 tests); `pack-list.spec.ts` on stack `e33pack`: 5 passed, 0 skipped, run again after the patches; `OcuDocket.Test.Api.LotsTest` All PASSED (implement pass). Four browser mutations and three tier 1 mutations observed red and reverted. Stack taken down.

Residual risks: the check uses the three-line sample, so overflow of very long real-log text is pinned by measurement only; footprint extensions: `src/OcuDocket/Text/Lots.cls`, `docs/readme/38-short-today.md`, `docs/readme/39-order-short-parts.md`.
