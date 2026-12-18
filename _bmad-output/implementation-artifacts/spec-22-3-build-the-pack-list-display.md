---
title: 'Story 22.3: Build the pack-list display'
type: 'feature'
created: '2026-12-10'
status: 'done'
baseline_revision: '82580d16fc574bfc9512ee2bf4649e2b2fad6a41'
baseline_commit: '82580d16fc574bfc9512ee2bf4649e2b2fad6a41'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-4 L149, AD-9 L210, AD-13 L289, AD-14 L305, AD-15 L323, AD-18 L375, AD-22 L426, AD-23 L446, AD-28 L508; Conventions "Screen" L527, "Test tiers and seams" L544, "Items of step 2a" L548, "Log entry record" L552, "Catalogs" L553, "Screen look" L572, "Shared screen components" L573)'
  - '{project-root}/_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/EXPERIENCE.md (`pack-list` L567, the log and pack list states L752-765, in-place content L789, `result-notice` L462)'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized, multiple-goals]
deferred:
  - summary: >-
      GET /v1/kpis answered 500 on a throwaway stack with the step list "0 1 2a 3"; the cause was not investigated.
    evidence: |-
      Reported by the implementation stage; web/browser/pack-list.spec.ts opens #/log directly because the home view's console error failed later runs. Not caused by this story's diff (inference: step 3 KPIs with no product KPI behind them); what would settle it is GET /v1/kpis on a stack with steps 0 1 2a 3 and no step 3 KPI source.
    location: >-
      GET /v1/kpis (Api area), steps 0 1 2a 3
    severity: medium (unverified)
---

# Story 22.3: Build the pack-list display

<intent-contract>

## Intent

**Problem:** Story 22.2 put a rendered pack list in a log entry's `record`, but nothing shows it. The result notice has no "See the pack list" link, and the settled decision's read does not serve the entry's `record`, although the contract allows it. Two more gaps: the `keep-21` contract example does not carry the labels the server serves, and a row cell cannot carry a catalog key (DW-569).

**Approach:** Add an `ocu-pack-list` component in the log area. It opens in place, in Epic 17's slot of a `log-entry` that has `record.packList`. After an Approve, the notice reads the settled decision. When that decision's `record` holds a pack list, the notice shows "See the pack list", which opens the log at that entry with the list open (router state, not the address). Also: `Lists.Decision` serves the settled entry's `record`; the `keep-21` example gets the served labels, with their pills; and a row cell may be `{"key": ...}`, rendered by `Shape.RowsOf`.

## Boundaries & Constraints

**Always:**
- The screen shows only what the API serves. It formats no number or date and adds no amount (it only filters the served lines by `group`, keeping their order). It sets no HTML from the API. Every word of its own comes from a catalog through `ocuText` (AD-15; Conventions "Screen").
- `ocu-pack-list` composes the shell's `ocu-in-place`, which supplies the control, the "Loading…" line and the failure notice with "Try again", and uses the shell's tokens. It adds no shared component of its own (Conventions "Shared screen components").
- Selectors start with `ocu-` and sizes are in rem. Figures use tabular numerals. Money and counts are right-aligned. Every line shows, with no paging. Light and dark both meet WCAG 2.1 AA. The standalone control is at least 44 px high.
- The groups are told apart by their words only. Both group heading rows have the same colors.
- Router navigation state carries the log entry's id. The address stays `#/log` (AD-18).
- A settled decision's read has `record` exactly when its log entry has one, and serves it unchanged (Conventions "Log entry record").
- New SQL is constant text (U-130). ObjectScript follows the pre-write checklist. Tier 2 and browser runs use ONE throwaway `ci/stack.sh` stack, torn down when done, and never slot A.

**Never:**
- Edit a held file (`held-18-27.txt`), the Epic 10 log store or `Log` area, `Store/Press.cls`, `PressAnswer` or any other part of `contract/` beyond the `keep-21` example's labels.
- Add a second pack-list slot. Copy `figure-rows`, the clock helper or `ocu-status`.
- Make a server call for a pack list that the log answer already carries.
- Compute or restate the packing order, or any of 23.1's figures (AD-4).
- Out of scope: the kind and plan that produce a pack list (Stories 23.1 and 23.2), and printing the pack list (Story 23.2).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Pack list on the log | A `/v1/log` entry with `record.packList` (fixture: 131 ship, 8 wait, built from the `with-pack-list` example) | The entry's links line shows "See the pack list". Pressed, the list opens in the slot as one container: a canvas column head row of the seven served `columns` (wide container only); "Ship:" (strong) with "131 lines" and the revenue text muted, then its 131 lines; "Wait:" with "8 lines" and its revenue, then its 8 lines; each group's lines in served order, the seven cells' `text` (store and basket as served); then "This is a plan. Stock on hand does not change." | No error expected |
| No pack list | An entry with no `record`, or a `record` with no `packList` (such as `{"canceled": [...]}`) | No control. The slot stays empty (Epic 17's pins hold) | No error expected |
| Narrow container | The pack list at a 1024×768 window | No column head row. Each line stacks: its store in body-strong, then each other cell after its heading as a label. No horizontal overflow | No error expected |
| Loading / failed | The component's `load` is pending / rejects | "Loading…" / the failure notice. "Try again" loads again | In place, rest of the entry unchanged |
| Hostile text | A served store `<b>x</b>` | Shown as the literal text | No error expected |
| Notice with a pack list | An applied Approve answer `logEntry: "log-0009"`. The settled read is `state: settled`, `logEntry: "log-0009"`, with a `record.packList`. The `log` feature is listed | The notice shows "See it in the decision log", then "See the pack list". Pressing it navigates to `/log` with state `{packList: "log-0009"}`. The log opens that entry's pack list and scrolls it into view once the page is placed | No error expected |
| Notice, no pack list | The settled read has no `record.packList`, names another `logEntry`, or fails. Or the press was refused | No "See the pack list" (the log link as today) | The failed read is swallowed. The notice is unchanged |
| Carried id not listed | State `{packList: "log-0042"}`, and the log has no such entry (for example after a reset) | The log shows as usual, with nothing open | No error expected |
| Settled read with record (bullet 2) | `GET /v1/decisions/<uid>` of a settled decision whose log entry has a record | `data.record` equals the entry's record, and the answer validates against `getDecision` 200 | A settled decision with no record serves no `record` key |
| Key cell (DW-569) | A row cell `{"key": "<kind>.<thing>.<part>"}` of the item's kind | `items` accepts it in a row cell only, and `Shape.RowsOf` serves `{text, value}`, both the rendered catalog text | Another kind's key, a malformed key, or a key outside a row cell is refused (Python `ValueError` naming the field; the Shape `Fault` for another kind) |

</intent-contract>

## Code Map

**Log area (Epic 17, merged; edit only as listed)**
- `web/src/app/log/log-entry.component.{ts,html,css}` -- the `.links` line holds the "See the decision" link, then the empty `<div class="pack-list" data-slot="pack-list">`. Its `.pack-list:empty{display:none}`. `decision()` is the pattern for a computed `packList()`.
- `web/src/app/log/decision-log.component.{ts,html}` -- `versionedLoad` of `listLogEntries`. A `PendingTasks` hold lasts until the first answer. `@for (entry of list; track entry.id)`.
- `web/src/app/log/decision-log.spec.ts:151,168-178` -- pins the slot as the LAST child of `.links`, one per entry, empty for the `newest-first` example. Keep these pins true: render the component inside the slot only when there is a pack list.
- `web/src/app/log/routes.ts` -- `/log` and `/log/decisions/:uid`. No route is added.

**Shell (reuse, never copy)**
- `web/src/app/shell/in-place.component.{ts,html}` -- the inputs it takes are `closed`/`open` (keys), `load`, `openOnArrival`, `ownControl` and `region`. It owns the progress line `shell.in-place.loading` "Loading…" and the failure notice with "Try again" (`reload`). The `figure-link` control comes with `aria-controls`.
- `web/src/app/shell/figure-rows.component.css` -- the table look to follow (head row `--color-canvas`, muted label headings, `.num` right-aligned, cell padding tokens). `styles/type.css:40` has the tabular-numerals type.
- `web/src/app/shell/scroll-keeper.ts` -- `whenPlaced()`. A view other than home opens at the top after `frame.whenAnswered()` plus a stable render, so the entry is scrolled into view after `whenPlaced()`.
- `web/src/app/shell/text.pipe.ts` (`ocuText` with params), `shell-api.ts` (`getDecision`, `listLogEntries`).

**Result notice (decisions area)**
- `web/src/app/decisions/approve-press.ts:105-145` `send` -- builds the applied notice through `this.notice.set({...})` (L132). It has `uid`, `epoch` (`changed.epoch()`) and `answer.logEntry`.
- `web/src/app/decisions/home-notice.ts` -- `HomeNoticeValue` `applied` (add an optional `packList: string | null`). `HomeNotice.set/notice`.
- `web/src/app/decisions/approve-notice.component.{ts,html}` -- the `logPath()` link `press.notice.log`. Add the second link after it.
- `web/src/app/decisions/decision-log.ts` `decisionLogPath(features)`.
- `web/src/app/decisions/decision-view.component.ts:22-27` `carriedTitle` -- reads `router.currentNavigation()?.extras.state ?? history.state`. This is the sibling to extend (Rule 2).
- `web/src/app/decisions/decision-origin.ts` -- already imported by `log/routes.ts`, so it is the shared home for a carried-state reader.

**keep-21 labels (moved bullet 1)**
- Confirmed: `python/ocudocket/kinds/shipping_rule.py:132` serves `keep-<default>` as `["recommended", "cautious", "leave-as-is"]` (constant). `python/tests/test_shipping_rule.py:151` pins it on the supplied dataset (run 2026-12-10: 39 tests OK). `ShippingRuleTest.cls:66` asserts 3 labels.
- `contract/decisions.json:323` -- the `settled` example's `keep-21` `labels: ["recommended", "leave-as-is"]`. The schema enum at L1274 is exactly `["recommended", "cautious", "leave-as-is"]`.
- TRAP: `ci/tests/contract-step-2a.test.sh:394` mutant `edit`s that exact inline text, and `edit()` (L339-347) requires one occurrence. Write the example's array so the text is not identical, or make the mutant's old text include `"enum": `.
- `web/src/app/decisions/decision-detail-view.spec.ts:349-350` (split by Story 17.6) -- the settled chosen block's pills `[chosen, recommended, leave-as-is]`, tones `[success, recommended, neutral]`. They become `[chosen, recommended, decision-detail.option.cautious, leave-as-is]` and `[success, recommended, neutral, neutral]`. `option-pills.component.ts` `LABEL_PILLS` already maps `cautious`.
- Other users of the `settled` example to re-run: `web/src/app/decisions/decision-detail-{addresses,rows,approve}.spec.ts`, `decisions.spec.ts`, `web/src/app/log/settled-decision.spec.ts`, `web/components/decision-detail.spec.ts` and `decision-list.spec.ts`, and `web/tools/contract-examples.test.mjs`.

**Settled read (moved bullet 2)**
- `src/OcuDocket/Flow/Lists.cls:113` -- `Settled(uid, .copy)`. `Store/DecisionLog.cls:177` `Settled(uid, .copy, .record, .id)` already gives the record. Set `item.record` only when `$IsObject(record)`.
- `src/OcuDocket/Test/Api/DecisionsAreaTest.cls:180-196` -- the settle pattern (`Put("settle")`, `DecisionLogTest.Base()` with `decision` and `chosenOption`, `DecisionLog.Write`, `CandidateWriter.RecordSettled`, `Get`). L196 already asserts that a settled decision with no record has no `record` key.
- `src/OcuDocket/Test/Api/ListsCase.cls` -- the setup is `OnBeforeAllTests` (IssueKpiFixture.Load, Candidates.Attach) and `Features(1)`. `Restore`, `Clean`, `Put` and `Get` are its helpers. Its `^||` saves are per process, so a session-spanning sample must save the prior features in a normal global (an `^IRIS.Temp` node) and put them back.
- `ci/tier2/pack-list.test.sh` (22.2) -- restores first and on exit. The session helper, `curl` with HTTP Basic, and `ci/contract.py validate`.
- Users of `zz-test-decision`'s `cancel` (its `logRecord` is `{"canceled": [...]}`) now get `record` in the settled read: `web/browser/decision-log.spec.ts` (compares with the API), `mcp/test/approve.test.mjs`, and `ApproveFlowTest`. Re-check they assert no exact key set.

**DW-569 key cell**
- `python/ocudocket/items.py` -- `typed()` L245, the row cells L411 (`("money","number","count","date","text")`), `key()` L212 (KEY plus the kind prefix), helper `text()` L162, module doc L40-45.
- `ci/seams.txt:395-407` -- the `step-2a-items` seam. Add a line for the new public helper.
- `src/OcuDocket/Flow/Shape.cls:496-524` `RowsOf` -- the cell loop L513-517 calls `FigureOf` (L798, which has no kind). `Say(kind, key, params)` L791 checks the kind prefix and renders.
- `src/OcuDocket/Test/Flow/ShapeTest.cls:158-165,794` -- the `OcuDocket.Test.Core.ClassFixture` catalog pattern (`ZzPlainJobCatalog`). `python/tests/test_items.py` is where the cell tests go.

**Integration plumbing**
- `src/OcuDocket/Test/Flow/PackListEntryTest.cls` `Sample()` L51 (returns `{ids, uid, at, record, error}`, an entry whose `record.packList` has 3 lines, `decision: null`) and `Clean(sample)` L80.
- `web/browser/stack.ts` -- `session`, `quote`, `readSteps`/`writeSteps`/`restoreSteps` and `signIn`. They read `OCD_SCREEN_STACK` and `OCD_SCREEN_URL`, and `OCD_STACK_ROOT` for the session. `web/browser/watch.ts` `watchProblems`.
- `ci/install-tier/log.sh:76-95` -- runs `browser/decision-log.spec.ts` on the staged `--log` stack. A second spec runs the same way. It sources the held `lib.sh`, which stays unedited.
- Gallery: `web/src/app/shell/gallery/main.ts` (the harness switch `Harness` type and `harnessRequested`), `web/src/app/feeds/gallery/feeds-harness.ts` (the pattern), `web/components/stub.ts` (`contrastOf`, `designTokens`, `stubInstance`, `watchProblems`), `web/tools/contract-examples.mjs` (`readContract`, `exampleOf`).

**Catalog**
- `src/OcuDocket/Text/PackList.cls` (22.2, `Prefix = "pack-list"`, `Step = "3"`). Its entries are the screen's words. `ci/catalogs.py` requires 3-segment keys, no banned words and US spellings. `web/tools/gen-strings.mjs` dumps every catalog key, whatever its step.

## Tasks & Acceptance

**Execution:**
1. `src/OcuDocket/Flow/Lists.cls` `Decision`, settled branch -- `Settled(uid, .copy, .record)`. Set `item.record` only when `$IsObject(record)`. Update the doc comment. -- moved bullet 2.
2. `src/OcuDocket/Test/Api/SettledRecordTest.cls` (new, extends `ListsCase`; STACK ONLY) has two test methods:
   - `TestASettledDecisionServesItsEntrysRecord`: the record is `Text.PackList.Rendered` of `PackListTest`'s fixed input, with steps "0 1 2a 3" saved and put back. It asserts that `data.record.%ToJSON()` equals the entry's.
   - `TestASettledDecisionWithNoRecordServesNoRecordKey`.

   The class also has `ClassMethod Sample()`, which returns `{uid, id, record}` and saves the features, steps and as-of date it changes under `^IRIS.Temp.OcuDocketSettledRecord`, and `ClassMethod Unsample()`, which puts them back and purges.
3. `ci/tier2/pack-list.test.sh` -- add one check after the current ones. In a session it runs `SettledRecordTest.Sample()`. `curl` reads `/v1/decisions/<uid>`, and `ci/contract.py validate contract/decisions.json getDecision 200` validates the whole answer. The served `data.record` must equal the sample's. `Unsample()` runs in the cleanup, before the closing restore. Update the header.
4. `python/ocudocket/items.py` -- add the row-cell value `{"key": K}`. `typed()` accepts it only where the kinds tuple names `"key"`, and only the row cells (L411) name it. The check is `self.key`, so a key of the kind, 3 segments. Add `def keyed(key)`, which returns `{"key": key}` and refuses a non-string or a malformed key, after its sibling `text()`. Update the module doc. -- DW-569.
5. `ci/seams.txt` -- add `step-2a-items	python/ocudocket/items.py	def keyed(key)` (the contract story adds seam lines, Conventions "Test tiers and seams").
6. `src/OcuDocket/Flow/Shape.cls` `RowsOf` -- in the cell loop, a value with `key` becomes `Formatter.Figure(t, t)` with `t = ..Say(kind, key, {})`. Every other value still goes through `FigureOf`. Update the doc comment. -- DW-569, AD-15.
7. `python/tests/test_items.py` -- a key cell of the kind is kept. Refused: a key of another kind, a malformed key, a non-string, and `{"key": ...}` in a fact, a parameter, an effect and a week cell. `keyed()` round-trips.
8. `src/OcuDocket/Test/Flow/KeyCellTest.cls` (new, tier 2) -- a `ClassFixture` catalog `zz-test-keycell` (Step "0") with `zz-test-keycell.row.overdue` "longer than any delivery on record". `RowsOf("zz-test-keycell", ...)` serves `{text, value}` equal to `Renderer.Render` of the key. A cell key of another kind throws. The catalog is removed after the test.
9. `contract/decisions.json` `settled` example -- `keep-21` `labels` become `["recommended", "cautious", "leave-as-is"]` (see the TRAP; fix the `contract-step-2a.test.sh:394` mutant if needed). `web/src/app/decisions/decision-detail-view.spec.ts:349-350` -- the pills and tones as in the Code Map. -- moved bullet 1.
10. `src/OcuDocket/Text/PackList.cls` -- add entries: `pack-list.link.open` "See the pack list", `pack-list.group.head` "{name}:", and `pack-list.view.plan` "This is a plan. Stock on hand does not change." All three wordings are given by EXPERIENCE L764 and L578.
11. `web/src/app/log/pack-list.component.{ts,html,css}` (new, `ocu-pack-list`):
    - Inputs: `load: () => Promise<PackList>` (required) and `openOnArrival` (default false).
    - The template is one `ocu-in-place` with `closed`/`open` = `pack-list.link.open`. Its content is one container with a real `<table>`:
      - a `thead` of the seven `columns` in the fixed order store, basket, quantity, requestedShipDate, units, revenue, revenuePerUnit;
      - per group (`ship`, then `wait`), a `tbody` led by a canvas heading row (`th scope="rowgroup" colspan="7"`): `pack-list.group.head` with `{name}` in body-strong, then `count.text` and `revenue.text` muted;
      - that group's lines in served order, the four figure columns `.num`;
      - after the table, the `pack-list.view.plan` line.
    - Each `td` also holds its column heading as a label, hidden in table mode.
    - A container query on the component's inline size switches to the stacked mode below the width the seven columns need. Measure that width with the 131/8 fixture in the gallery, and set it in rem. In stacked mode the `thead` is not displayed. Each line is a block: the first cell in body-strong, then each other cell after its label.
    - Tokens extend the decision log's (canvas group rows, `--spacing-row-height` min height, body-strong, muted figures). The slot rule `.pack-list:not(:empty)` takes a full line of `.links`.
12. `web/src/app/log/log-entry.component.{ts,html}` -- a computed `packList()` (the served `record.packList` or null) and an input `packListOpen` (boolean). Inside the existing slot, render `<ocu-pack-list [load]="..." [openOnArrival]="packListOpen()">` only when `packList()` is set. `load` resolves the served list, so no call is made. Update the class doc.
13. `web/src/app/decisions/decision-origin.ts` -- export `carriedField(router, name): string | null`, the body of `carriedTitle`. `decision-view.component.ts` uses it for `title` (Rule 2: extend, no copy).
14. `web/src/app/log/decision-log.component.{ts,html}` -- read `carriedField(router, 'packList')` once at construction. Pass `[packListOpen]="entry.id === carried"`. After the first `ready` answer, `await inject(ScrollKeeper).whenPlaced()`, then scroll the carried entry's host into view (`scrollIntoView({block: 'start'})`), once. Update the class doc.
15. `web/src/app/decisions/pack-list-link.ts` (new) -- `packListEntry(api: Pick<ShellApi, 'getDecision'>, uid, logEntry): Promise<string | null>` returns `logEntry` when `getDecision(uid)` answers `state === 'settled'`, the same `logEntry` and a `record.packList`. It returns null otherwise, a rejected read included.
16. `web/src/app/decisions/{home-notice.ts, approve-press.ts, approve-notice.component.{ts,html}}`:
    - `HomeNoticeValue.applied.packList?: string | null`.
    - In `send`, after the applied `notice.set`: when `answer.logEntry` is a string and `decisionLogPath(frame.features())` is not null, `void` a read through `packListEntry`. On a non-null id, while `changed.epoch()` is still `epoch` and the notice shown is still that value, set it again with `packList`.
    - The notice renders `<a class="link" [routerLink]="path" [state]="{ packList: done.packList }">` `pack-list.link.open` after the log link, only with `logPath()` and `packList`. Update the docs.
17. Tier 1 component specs (vitest, new files):
    - `web/src/app/log/pack-list.spec.ts` -- the matrix rows "Pack list on the log", hostile text, and loading/failed with "Try again". The fixture builder makes 131 ship and 8 wait lines from the `with-pack-list` example (counts "131 lines"/"8 lines"), so the screen never computes them. Every served text appears verbatim, no `value` is shown, and every one of the 139 lines renders.
    - `web/src/app/log/pack-list-open.spec.ts` -- no control without `record.packList`. The slot pins of Epic 17 still hold for `newest-first`. A carried id opens that entry's list and calls `scrollIntoView` once after `whenPlaced`. An unknown id opens nothing.
    - `web/src/app/decisions/approve-notice-pack-list.spec.ts` -- the notice matrix rows, including a rejected read, another `logEntry`, the `log` feature absent and a refused press (no read).
18. Gallery (tier 1 Chromium, no instance):
    - `web/src/app/log/gallery/log-harness.ts` (new) -- the real root with the log routes and a wide test host.
    - `web/src/app/shell/gallery/main.ts` -- add `?log` to the harness switch.
    - `web/components/pack-list.spec.ts` (new) -- the stubbed `/v1/log` answers the 131/8 fixture. In light and dark at 1024×768 it checks:
      - the stacked mode (`thead` not displayed; the first cell has the body-strong token's weight; each other cell is preceded by its label);
      - no horizontal overflow;
      - every text's contrast ≥ 4.5:1 (`contrastOf`);
      - both group heading rows have the same colors and different words;
      - the control is ≥ 44 px high.

     On the wide host it checks the table mode with its seven column heads and no overflow. Sentences and figures are ≥ 18 px, labels ≥ 16 px.
19. `web/browser/pack-list.spec.ts` (new, real stack, `OCD_SCREEN_STACK`) -- the integration AC (Rule 1):
    - Save the steps, write "0 1 2a 3", run `PackListEntryTest.Sample()` in a session, and read `GET /v1/log`.
    - Open `#/log` at 1024×768 and press "See the pack list" on the sample's entry.
    - The two group heads, every line's seven cell texts in order, and the plan line equal the served record, in light and dark, with no console problem.
    - `afterAll` runs `Clean(sample)` and restores the steps.
20. `ci/install-tier/log.sh` -- after the decision-log spec, run `browser/pack-list.spec.ts` on the same stack in the same way. Its own PASS/FAIL line requires exit 0, the file named and no skipped test. Update the header.
21. `cd web && node tools/generate.mjs` then `--check`. Run `python3 -I ci/contract.py check`, `python3 -I ci/catalogs.py check`, `python3 -I ci/signature.py check` and `node tools/lint-screen.mjs`.
22. [x] Review patches (pass 1; tier 1 and ObjectScript only, no behavior beyond these):
    - `web/src/app/decisions/pack-list-link.ts`: test `record?.packList` with `!= null`, so a JSON null means no link, as `log-entry`'s `packList()` reads it. Add a case for it to `approve-notice-pack-list.spec.ts`.
    - `web/src/app/decisions/approve-notice-pack-list.spec.ts`: NOT SETTLED answers `state: 'open'` WITH the matching `logEntry` and a `record.packList`, so only the `state` clause can refuse it. NO PACK LIST, ANOTHER ENTRY and NOT SETTLED each also assert that `getDecision` was called once.
    - `web/src/app/decisions/home-notice.ts`: the closing `};` of `AppliedNotice` is mis-indented; align it.
    - A tier 1 spec that mounts the notice and the log routes under one `provideRouter` (real navigation, no spied `navigateByUrl`), presses "See the pack list", and asserts the carried entry's control is open (`aria-expanded` true). New file `web/src/app/decisions/pack-list-hand-off.spec.ts`; if a real-router mount is not feasible in vitest, export the state key as one constant from `decision-origin.ts` used by both the notice template/class and `carriedField` callers, and say so in the report.
    - `web/src/app/log/pack-list-open.spec.ts`: a case where `whenPlaced()` is held pending: no `scrollIntoView` until it resolves, then once.
    - `src/OcuDocket/Test/Flow/KeyCellTest.cls` `TestAKeyCellOfAnotherKindIsRefused`: use a key that EXISTS in another real catalog (such as a `pack-list.*` key) and assert the thrown text names the kind refusal (the `Say` prefix check), so only that check can refuse it. Record the mutation (remove the prefix check, or the branch) as red in `## Verification`.
    - `web/browser/pack-list.spec.ts`: scope the control assertions to the sample's entry row; drop the page-wide `toHaveCount(1)` of `ocu-pack-list`; assert the other rows' state only by id if at all.
    - `src/OcuDocket/Test/Api/SettledRecordTest.cls`: `Sample()` must also save and `Unsample()` restore `^OcuDocket.Config("demo")` if the fixtures it runs (IssueKpiFixture.Load, Candidates.Attach, the settle helpers) can change it (check; skip if they cannot). In `Settle`, record the log entry id in `^IRIS.Temp.OcuDocketSettledRecord("id")` as soon as `DecisionLog.Write` succeeds, so `Unsample` finds it on every path.
    - Rule 19 `mutation:` lines in `## Verification` (apply, observe red, revert byte-identical): AC 1 right-aligned/tabular `.num` class removed (gallery or tier 1 spec red); AC 3 log side (the carried id no longer opens the entry); AC 4 loading branch (a pending `load` shows no "Loading..." because `ocu-in-place` is bypassed in the component); AC 5 hostile text (`innerHTML` binding in place of text) and a formatted figure; AC 9 Python refusals (a malformed key accepted by `keyed`/`typed`).

**Acceptance Criteria:**
- Given a log entry whose `record` holds a pack list, when Sam presses "See the pack list", then it opens in place in that entry's slot. It is one container with two groups, "Ship: 131 lines" and "Wait: 8 lines" for the fixture. Each group has a canvas heading row: the name in body-strong, the count and revenue muted. All lines show in served order under the seven served headings, with money and counts right-aligned in tabular numerals. The list ends with "This is a plan. Stock on hand does not change."
- Given a 1024 px window, where the seven columns do not fit in the slot, when the component lays out, then each line stacks with no head row: the first cell in body-strong, then each other cell after its heading as a label. On a container wide enough, the seven columns show under one head row.
- Given an applied Approve whose settled decision's `record` holds a pack list, when the notice shows, then "See the pack list" follows "See it in the decision log". Pressing it opens the decision log at that entry with its pack list open. Without a pack list, the link is absent.
- Given the pack list's load is pending or fails, when it opens, then "Loading…" or the failure notice with "Try again" stands in its place.
- Given the component, when its tier 1 tests run in light and dark, then the groups are told apart by words, not by color. Contrast meets WCAG 2.1 AA. The component sets no HTML from the API, formats no number and adds no amount.
- Given the real log API serving an entry with a pack list written through the executor (`PackListEntryTest.Sample()`), when the browser spec opens it on a throwaway stack, then the screen shows its two groups and every line as served (Integration AC, Rule 1).
- Given a settled decision whose log entry has a record, when `GET /v1/decisions/<uid>` is read over HTTP, then `data.record` equals the entry's record and validates against `getDecision`. One with no record has no `record` key.
- Given the `settled` example's `keep-21`, when the contract checks and `decision-detail-view.spec.ts` run, then it carries recommended, cautious and leave-as-is, as the server serves them. Its pills read chosen, recommended, cautious and leave-as-is, with tones success, recommended, neutral and neutral.
- Given a row cell `{"key": "<kind>.row.overdue"}` (DW-569), when `items` checks it and `Shape.RowsOf` serves it, then the cell's text and value are the catalog's words. Another kind's key, and a key cell outside a row cell, are refused.

### Review Findings

Code review (2026-12-10, cr spawn 1; tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, plus the reviewer's own Rule 2 and Rule 14 checks): 23 raw findings, 11 entries after grouping (medium 4, low 7), 0 decision-needed, 11 patch, 0 defer, 7 rejected. All 11 patched in this pass (Rule 15: each MED in-story with low fix-risk, each LOW a mechanical two-way door), each new pin with its `mutation:` line in `## Verification`; nothing deferred, no ledger entry. Footprint extension: `web/src/app/decisions/decision-origin.ts` gains `forgetCarried` (Epic 17 merged, not held).

- [x] [Review][Patch] (medium; blind+edge+auditor) The carried entry scrolls up under the sticky app header: `scrollIntoView({block: 'start'})` puts its pill and title behind `ocu-app-header` (sticky, top 0, 4 rem). Fix: `scroll-margin-top` on the `ocu-log-entry` host; a gallery check that the carried entry stands below the header [web/src/app/log/decision-log.component.ts:82, web/src/app/log/log-entry.component.css:1]
- [x] [Review][Patch] (medium; blind+edge) The carried `packList` id stays in the `/log` history entry, so the browser's Back (from a settled decision) and a reload reopen the list and scroll to the entry, overriding the position ScrollKeeper restores. Fix: once used, drop the id from the history entry's state (a `forgetCarried` beside `carriedField`); tier 1 pins it [web/src/app/log/decision-log.component.ts:77, web/src/app/decisions/decision-origin.ts:28]
- [x] [Review][Patch] (medium; verification-gap) "Money and counts are right-aligned" is unpinned in the stacked layout, the only one the real log shows (`.cell.num .value { margin-left: auto }` could go and stay green). Fix: the 1024 gallery test asserts the right edges [web/components/pack-list.spec.ts:61]
- [x] [Review][Patch] (medium; verification-gap) "The screen never computes the counts" cannot fail: the fixture's count text always equals its line count. Fix: a tier 1 case whose served count text differs from the line count; the fixture comment corrected [web/src/app/log/pack-list.spec.ts, web/tools/pack-list-fixture.mjs:1-4]
- [x] [Review][Patch] (low; blind+auditor+verification-gap) `log.sh`'s pack-list PASS line claims "no other entry has the control" (Task 22 dropped that check) and that the plan line is as GET /v1/log served it (it is a catalog string); the header's pack-list sentences sit before the decision-log spec's pass rule, which then reads as the pack-list spec's [ci/install-tier/log.sh:18-25,107]
- [x] [Review][Patch] (low; blind) Two gallery tests drop the console-problem check the file's header promises (the 18 px sizes test and the container-query threshold test) [web/components/pack-list.spec.ts:113,150]
- [x] [Review][Patch] (low; blind+auditor) `SettledRecordTest` declares `Parameter Saved` and never uses it [src/OcuDocket/Test/Api/SettledRecordTest.cls:11-12]
- [x] [Review][Patch] (low; edge) `SettledRecordTest`'s docs say the fixtures' Unload puts the configuration back, but `IssueKpiFixture` keeps its saved record and its reconciler pause in process-private globals: in the script's later session Unload does neither, and only the stack restore that follows puts them back. Fix: the doc comments state it, and that a caller restores the stack after Unsample [src/OcuDocket/Test/Api/SettledRecordTest.cls:1-7,47-52,79-82]
- [x] [Review][Patch] (low; blind+edge) The gallery's wide host reads a JSON-null `packList` as a list (`!== undefined`), unlike `log-entry` and `pack-list-link` [web/src/app/log/gallery/pack-list-wide-host.component.ts:25-26]
- [x] [Review][Patch] (low; verification-gap) The AC 6 planned `mutation:` line names a failure point the browser spec no longer has ("only the entry whose record holds a pack list has the control"); the QA line names the current one [spec ## Verification, AC 6]
- [x] [Review][Patch] (low; reviewer, Rule 14) A literal U+2026 in a test title [web/src/app/log/pack-list.spec.ts:137]

Rejected:
- (low) blind: `Unsample` swallows a failed `Remove`/`Clean` and runs `Detach`/`Unload` outside its Try -- its one caller, `pack-list.test.sh`, restores the stack on exit (`need_restore=1` from check 1), so nothing outlives the script; the fix adds guards.
- (low) blind: the Review Triage Log's counts, the Auto Run Result's patch count and the "Not run" line disagree with each other, and the cycle log's `deferred=1(DW-598outed_burndown)` is garbled -- the fix edits the spec under review or the lead's cycle log (reported to the lead).
- (low) blind: DW-598 has thin evidence and a low grade for a 500 on the home view -- already filed and routed to burndown, and its evidence already says the browser spec opens `#/log` to avoid it; no new occurrence was met in this review.
- (false) verification-gap: no `mutation:` line for AC 5 contrast and "adds no amount", AC 7's no-record half, AC 9's Python other-kind refusal -- Rule 19 asks one demonstrated mutation per AC, not per assertion, and AC 5, 7 and 9 each have one observed red (QA lines); the count clause is covered by the patch above.
- (low) auditor: table-mode rows are under the 48 px row height -- table mode shows only in a container of 52 rem or more, which the real log never is (Design Notes decision 4: about 41-47 rem); the wide test host alone shows it.
- (false) edge: a key cell naming a missing key, or one whose sentence has placeholders, makes `RowsOf` throw -- it fails loudly through the same `Say` as every column and note key; no kind uses a key cell yet, and catalogs are ours (first review pass, same ruling).
- (low) reviewer, Rule 2: `log/gallery/log-harness.ts` repeats `feeds/gallery/feeds-harness.ts`'s bootstrap -- each area's gallery harness has the same shape by the established pattern (seven of them), which the spec's Code Map names; a shared bootstrap would touch all seven test-only harnesses.

## Spec Change Log

## Review Triage Log

### 2026-12-10 - Review pass
- verdicts: 31 findings - high 0, medium 4, low 13, false 0, maybe-false 1 (the rest are descriptive notes folded into their rows)
- findings:
  - `[maybe-false]` `[defer]` blind: GET /v1/kpis 500 with step 3 on has no home - not this story's diff; deferred (medium, unverified).
  - `[low]` `[reject]` blind: AC 7 script check never red - closed in-pass instead: observed red on the stack (see Verification), so no residual.
  - `[low]` `[patch]` blind/edge: Sample/Unsample does not save `demo` - checked: nothing the fixtures call writes it; doc comment says so.
  - `[low]` `[patch]` blind/edge: settled sample leaks its entry if RecordSettled throws - Settle records the id right after Write (Task 22).
  - `[low]` `[reject]` edge: Sample called twice before Unsample leaks the first entry - unlikely, the test and the script call it once.
  - `[medium]` `[patch]` blind/gap/edge: browser spec's page-wide toHaveCount(1) depends on stack state - scoped to the sample's row (Task 22).
  - `[low]` `[reject]` blind: browser afterAll skips cleanup on a partial Sample failure - unlikely, the next run restores; fix adds guards.
  - `[low]` `[patch]` blind: null packList read two ways - `packListEntry` now tests `!= null`, with a case.
  - `[low]` `[reject]` blind: table layout unreachable in the real log (52 rem against a 41-47 rem column) - by design, Design Notes decision 4.
  - `[low]` `[reject]` blind: stacked layout drops table semantics - the spec orders the stacked block layout; `figure-rows` sets block display too; no named harm.
  - `[low]` `[patch]` blind: closing `};` in home-notice.ts mis-indented - aligned.
  - `[low]` `[reject]` blind: long doc lines, repeated `padding: 0`, `colspan="7"`, `TABLE_FROM_REM` and fixture literals - cosmetic, no named caller that diverges.
  - `[low]` `[reject]` edge: carried state reopens and rescrolls on back/reload - cosmetic; fix needs popstate handling.
  - `[low]` `[reject]` edge: whenPlaced rejection or destroyed view - `whenPlaced` has no rejection path and the scroll targets a connected host; fix adds guards.
  - `[low]` `[reject]` edge: a key cell whose sentence takes parameters serves a placeholder - catalogs are ours; key cells are planned for parameterless sentences (DW-569).
  - `[low]` `[reject]` edge: log.sh PASS line could pass a run with zero tests - the spec orders exactly exit 0, file named, no skipped test.
  - `[low]` `[reject]` edge: notice may be set twice for one press - the identity and epoch guards hold; no named harm.
  - `[medium]` `[patch]` gap: notice-to-log hand-off pinned only by two literals - `pack-list-hand-off.spec.ts` drives a real router; mutation red.
  - `[medium]` `[patch]` gap: `whenPlaced` ordering not pinned - pending case added; mutation red.
  - `[medium]` `[patch]` gap: other-kind key test accepts any throw - uses a real other-catalog key and asserts the text; mutation observed red on the stack.
  - `[low]` `[patch]` gap: NOT SETTLED test cannot fail on the `state` clause; link-absence tests do not assert the read - fixed (Task 22).
  - `[low]` `[patch]` gap: missing `mutation:` lines for AC 1 numerals, AC 3 log side, AC 4 loading, AC 5 hostile text and figures, AC 9 refusals - written, each observed red.
  - `[low]` `[reject]` gap: exact-key-set re-check of decision-log.spec, approve.test.mjs and ApproveFlowTest - the implementation stage read them and found no exact key set.
  - `[low]` `[reject]` intent-alignment (descriptive): Reading B implemented, halves meet through spies - covered now by the real-router hand-off spec; the browser spec starts at #/log by design (kpis note).

## Design Notes

**Architecture decisions:**
- AD-4: the screen adds and computes nothing. Group counts and revenue are served.
- AD-9: the settled copy and its entry are written before the answer, so the notice's read finds them.
- AD-13: the record stays with its entry.
- AD-14: contract first, with no new call.
- AD-15: every word comes from a catalog or the API, and every figure from the formatter. The DW-569 key cell is rendered server-side.
- AD-18: the address carries nothing new.
- AD-22: tiers 1, 2 and browser.
- AD-23: the contract story adds the seam line.
- AD-28: no kind adds to `web/`, so the display is generic.
- Conventions: "Log entry record", "Items of step 2a", "Catalogs", "Screen", "Screen look" and "Shared screen components".
- No AC contradicts an AD.

**Measured (2026-12-10, plan stage):**
- The fixture counts were measured on the supplied dataset as of 2026-12-11. The 22.1 engine's `today.parts_short_today` gives 139 due lines (value $7,013.61) and one short part, PART001: 70 shippable, 86 needed, 49 lines need it.
- A scratch pack by revenue per unit (ties broken by the older requested ship date), whole lines, greedy, makes 8 lines wait ($279.92), so 131 ship ($6,733.69). This matches the AC and FR-15, so no halt.
- (Inference, for Story 23.1, not this story: the same scratch oldest-first pack gives 10 waiting at $444.90, not FR-15's $499.90. The tie-break of "oldest first" is 23.1's to fix.)

**Decided in-stage:**
1. The notice knows about a pack list by reading the settled decision (`getDecision`), which moved bullet 2 makes serve `record`. Alternatives: `PressAnswer` stays as U-180 left it, and a log read would carry every entry's record.
2. The log's pack list loads from the answer the log already holds (no second call, AD-14). The "Loading…" and failure states are `ocu-in-place`'s own, pinned by tier 1 with a pending and a rejecting `load`.
3. "See the pack list" shows on any entry whose `record` has `packList` (only short-today plans make one). The same catalog key serves the log control and the notice link. The control's open words equal its closed words, so no unspecified "hide" text is added.
4. Placement stays in Epic 17's slot, in the entry's second column. That column is about 654 px wide at 1024 and about 750 px at the 70rem content maximum (inference from tokens, to be measured). The log is therefore stacked at the supported widths. The table mode is the component's layout for a wide container, pinned on the gallery's wide host.
5. The key cell is a key of the item's own kind (`Say`, as columns and notes are). So Stories 23.1 and 26.1 each put "longer than any delivery on record" in their own catalog. A shared key would add a second key path.
6. The group heading's colon is the catalog pattern `pack-list.group.head` "{name}:". The count and revenue are separate muted texts, with no separator glyph.
7. The fixture is synthetic lines with the supplied dataset's measured group counts. Web files are not under `test_reference_figures`' scan, and the real lines come only with Story 23.2.

**Extend, don't copy (Rule 2):**
- `ocu-pack-list` composes `ocu-in-place`, and follows `figure-rows`' table CSS and tokens without copying the component. `figure-rows` renders the `Rows` shape (total row, left-out, notes, its own load). The pack list's shape differs: two groups and typed fields.
- `carriedField` replaces `carriedTitle`'s body.
- `keyed()` sits beside `text()`. The key-cell branch is in `RowsOf`, beside `FigureOf`, because `FigureOf` has no kind.
- `SettledRecordTest` reuses `ListsCase` and the `DecisionsAreaTest` settle pattern. The browser spec reuses `stack.ts` and `PackListEntryTest.Sample()`.

**Integration (Rules 1, 2):**
- Integration ACs: AC 6 (the browser spec over the real log API) and AC 7 (the settled read over HTTP in `pack-list.test.sh`).
- Consumes: Story 22.2's `LogRecord.packList`, `Text.PackList` and `PackListEntryTest`; Epic 17's `log-entry` slot and the log view; Epic 11/16's `ocu-in-place`, `ocu-status`, the notices and `ScrollKeeper`; Epic 10's settled copy and `DecisionLog.Settled`.
- Consumed-by:
  - Story 23.2, whose Approve records a pack list: its result shows both links, and its entry opens the list.
  - Stories 23.1 and 26.1: they list overdue shipments with a key cell (DW-569). No consumer of the key cell in this story; its first consumers are 23.1 and 26.1.

**Ledger (Rule 17):** DW-569 is addressed by Tasks 4-8 (matrix row "Key cell", the last AC). Not declined.

**Owned files and footprint extensions (Rule 11, report to the lead):**
- Owned by this epic: `contract/decisions.json` (example labels only), `src/OcuDocket/Text/PackList.cls`, `ci/tier2/pack-list.test.sh`, `ci/seams.txt` (contract story), and the new files.
- Outside the footprint, not held:
  - `src/OcuDocket/Flow/Lists.cls`, `src/OcuDocket/Flow/Shape.cls`, `python/ocudocket/items.py`, `python/tests/test_items.py`;
  - `web/src/app/log/{log-entry,decision-log}.component.*`;
  - `web/src/app/decisions/{decision-origin.ts,decision-view.component.ts,home-notice.ts,approve-press.ts,approve-notice.component.*,decision-detail-view.spec.ts}`;
  - `web/src/app/shell/gallery/main.ts`, `ci/install-tier/log.sh`;
  - `ci/tests/contract-step-2a.test.sh` (only for the TRAP);
  - any existing spec that a shared surface below forces.
- Extensions made while implementing (none is held):
  - `ci/signature.py` (the `step-2a-items` seam's name list gains `keyed`; `ci/signature.py check` reads that list, not `ci/seams.txt` alone);
  - `web/components/decision-detail.spec.ts` (the settled example's pills now include the cautious pill);
  - `web/tools/pack-list-fixture.mjs` and `.d.mts` (new: the 131/8 fixture the tier 1 and gallery specs share);
  - `web/src/app/log/gallery/` (new: the log harness and its wide test host);
  - `web/src/app/decisions/pack-list-link.ts` and `AppliedNotice` in `home-notice.ts` (as the spec's Tasks name them).
- No held file is needed.

**Implementation notes:**
- Measured with the 131/8 fixture in Chromium: the seven columns need 47 rem with no wrapped cell. The container query stacks the lines below 52 rem (room for longer store names); the log's own column is about 41 to 47 rem, so the log is stacked, and the table is checked on the wide test host of 64 rem.
- `SettledRecordTest.Sample()` sets the steps after the fixtures attach (the fixture's `Attach` resets them) and refuses a record whose pack list did not render, so the sample cannot silently carry no record.
- The browser spec opens `#/log` directly: with step 3 on, the home view's `GET /v1/kpis` answered 500 on the stack used here when the step list held 3 (observed; cause not investigated, inference: step 3's KPIs have no product KPI behind them on a stack installed without step 3), and a console error from it would fail the spec.

**Spine follow-up for the lead (Rule 20):** Conventions "Items of step 2a" lists the typed values, with `text` allowed only in row cells. DW-569 adds `key` (row cells only, a key of the kind, rendered by `Shape.RowsOf`). That row needs the amendment in the lead's bookkeeping commit.

## Verification

All commands run from the working directory with `TMPDIR` and `OCD_STACK_ROOT` set to the session scratchpad. Each command is one foreground call with `timeout: 600000`.

**Commands:**
- (loop) `cd web && node tools/generate.mjs && node tools/generate.mjs --check && node tools/lint-screen.mjs && node --test tools/` -- expected: no drift, no finding, every tool test passes.
- (loop) `cd web && npx ng test --watch=false --include 'src/app/log/**/*.spec.ts' --include 'src/app/decisions/**/*.spec.ts'` -- expected: all pass.
- (loop) `cd web && npx ng build --configuration gallery && npx playwright test --config playwright.gallery.config.ts components/pack-list.spec.ts components/decision-detail.spec.ts` -- expected: all pass.
- (loop) `python3 -I ci/contract.py check && bash ci/tests/contract-step-3.test.sh && bash ci/tests/contract-step-2a.test.sh && bash ci/tests/contract-content.test.sh && python3 -I ci/catalogs.py check` -- expected: rc 0, no FAIL.
- (loop) `cd python && python3 -B -m unittest tests.test_items tests.test_shipping_rule tests.test_reference_figures` -- expected: OK.
- (once) `bash ci/tests/python-unit.test.sh` and then, in a second call, `bash ci/static-checks.sh` -- expected: one PASS line; rc 0 (`ci/signature.py check` included).
- (once) `cd web && npx ng test --watch=false` (the full web unit suite) -- expected: all pass.
- (once) `cd web && npm run gallery` -- expected: all pass. The harness switch changed. If one call cannot hold it, split it by spec file.
- (once) The stack run. One throwaway stack: first `docker compose ls -a | grep ocd-epic-22` must be empty. Then `bash ci/stack.sh up --name s223`, with `OCD_STACK_CAP=8` for that call only if it refuses at the cap. Then:
  - one class per call through `ci/stack.sh session --name s223` in `SC` with `%UnitTest.Manager`, in order: `OcuDocket.Test.Api.SettledRecordTest`, `OcuDocket.Test.Flow.KeyCellTest`, `OcuDocket.Test.Api.DecisionsAreaTest`, `OcuDocket.Test.Flow.ShapeTest`, `OcuDocket.Test.Text.PackListTest`, `OcuDocket.Test.Flow.PackListEntryTest`, `OcuDocket.Test.Api.LogAreaTest`;
  - then `bash ci/tier2/pack-list.test.sh` and `bash ci/tier2/decisions.test.sh`, each with `OCD_TIER_STACK=s223`, `OCD_TIER_URL` (the `url=` printed) and `OCD_TIER_ROOT`;
  - then `cd web && OCD_SCREEN_STACK=s223 OCD_SCREEN_URL="${url%/api}/" OCD_SCREEN_USER=sam OCD_SCREEN_PASSWORD="$pw" npx playwright test browser/pack-list.spec.ts`, where `url` is the `url=` value `up` printed (it ends in `/ocudocket/api`) and `pw` is the test account's password as `ci/install-tier/log.sh` sets it, passed only through the environment and never printed;
  - then `bash ci/stack.sh down --name s223`.

  Expected: each class total equals its `Test` methods with 0 failed, each script 0 fails, the spec passes, and the stack is gone. The full tier 2/3, the install tier `--log` and the browser runs are the lead's.

**Pinning tests and planned mutations (Rule 19; the implement stage applies each, sees red, reverts byte-identical and writes the `mutation:` line):**
- AC 1: `pack-list.spec.ts`, mutation: lines not filtered by group (all lines under Ship). mutation: `linesOf` returns every line, not the group's → `pack-list.spec.ts` GROUPS and LINES red (4 failed of 10, reverted byte-identical)
- AC 2: `components/pack-list.spec.ts`, mutation: container query removed (table at 1024). mutation: the query's width changed to `(width < 1rem)`, so the table stays at 1024 → `components/pack-list.spec.ts` red (6 failed of 10: the stacked-layout, overflow and threshold tests, light and dark; reverted byte-identical)
- AC 3: `approve-notice-pack-list.spec.ts`, mutation: the `logEntry` equality dropped from `packListEntry`. mutation: the equality dropped → `approve-notice-pack-list.spec.ts` ANOTHER ENTRY red (reverted byte-identical)
- AC 4: `pack-list.spec.ts`, mutation: `ocu-in-place` replaced by a direct render. mutation: the failure-notice branch removed from `shell/in-place.component.html` (the pack list's loading and failed states are `ocu-in-place`'s own) → `pack-list.spec.ts` FAILED red (reverted byte-identical)
- AC 5: `components/pack-list.spec.ts`, mutation: the wait group heading given another color. mutation: a rule gave the second group's heading row `--color-success-soft` → `components/pack-list.spec.ts` same-colors test red, light and dark (reverted byte-identical; QA 2026-12-10: the earlier line named `--color-warning-soft`, which is no token of this app, so that mutant changed nothing and stayed green)
- AC 6: `browser/pack-list.spec.ts`, mutation: `log-entry` renders no `ocu-pack-list` in the slot. mutation: `@if (packList())` changed to `@if (false)` in `log-entry.component.html`, stack reloaded → `browser/pack-list.spec.ts` red at "only the entry whose record holds a pack list has the control" (reverted byte-identical; that check is gone since Task 22 scoped the spec to the sample's row, and the QA line below observed this same mutation red at the current check, "the sample's entry has the control", on stack q223)
- AC 7: `SettledRecordTest` and `pack-list.test.sh`, mutation: the `Lists.cls` change reverted. mutation: the `item.record` line removed from `Lists.cls` `Decision`, stack reloaded → `SettledRecordTest` TestASettledDecisionServesItsEntrysRecord red (reverted byte-identical; `pack-list.test.sh` check 4 observed red too: with `If $IsObject(record)` changed to `If 0` in `Lists.Decision` and loaded into stack s223, a copy of the script without its first restore failed "the settled decision serves its record"; the real script was green again after the restore, `Lists.cls` byte-identical)
- AC 8: `decision-detail-view.spec.ts`, mutation: example labels reverted. mutation: the `keep-21` labels put back to `["recommended", "leave-as-is"]` → `decision-detail-view.spec.ts` "shows no radio, no rows link and no Approve, and marks the chosen option" red (reverted byte-identical)
- AC 9: `test_items`, mutation: `"key"` added to the fact kinds. `KeyCellTest`, mutation: the `RowsOf` key branch removed. mutation: `"key"` added to the fact figure kinds in `items.py` → `test_a_key_is_no_value_outside_a_row_cell` red; mutation: the `RowsOf` key branch disabled (`If 0 {`), stack reloaded → `KeyCellTest` TestAKeyCellIsServedAsTheCatalogsRenderedTextInBothFields red (both reverted byte-identical)

**Review patches, pass 1 (Task 22; each mutation applied, red observed, reverted byte-identical with `git diff --stat` unchanged):**
- mutation: the `[class.num]="column.numeric"` binding removed from the cell in `pack-list.component.html` -> `pack-list.spec.ts` CELLS red (1 failed of 10)
- mutation: the carried id no longer read (`carried` fixed to null in `decision-log.component.ts`) -> `pack-list-open.spec.ts` CARRIED ID, CARRIED ID PAGE NOT PLACED YET and CARRIED ID A LATER REFETCH red, and `pack-list-hand-off.spec.ts` red (4 failed of 10)
- mutation: `await this.keeper.whenPlaced()` removed from `decision-log.component.ts` -> `pack-list-open.spec.ts` CARRIED ID, CARRIED ID PAGE NOT PLACED YET (scrolled before `whenPlaced` resolved) and CARRIED ID A LATER REFETCH red (3 failed of 8)
- mutation: `[state]="{ packList: entry }"` removed from the notice's second link -> `pack-list-hand-off.spec.ts` (real router, no spied `navigateByUrl`) and `approve-notice-pack-list.spec.ts` OPENS red (2 failed of 11)
- mutation: `packList != null` in `pack-list-link.ts` changed to `!== undefined` -> `approve-notice-pack-list.spec.ts` NO PACK LIST (the JSON null record) red
- mutation: the `state === 'settled'` clause removed from `pack-list-link.ts` (a cast stands in for the narrowing) -> `approve-notice-pack-list.spec.ts` NOT SETTLED red (the answer has the matching `logEntry` and a `packList`, so only the state refuses it)
- mutation: `ocu-in-place` bypassed in `pack-list.component.html` (the whole `ocu-in-place` element under `@if (false)`) -> `pack-list.spec.ts` red, LOADING and FAILED among the 10 failed; and the loading branch removed from `shell/in-place.component.html` -> `pack-list.spec.ts` LOADING alone red (both reverted byte-identical)
- mutation: `innerHTML` bound in place of the cell text in `pack-list.component.html` -> `pack-list.spec.ts` HOSTILE TEXT red (1 failed of 10)
- mutation: `cellText` returns a formatted figure (`String(Number(cell.value))`) instead of the served text -> `pack-list.spec.ts` LINES red (1 failed of 10)
- mutation: the shape check removed from `keyed()` in `python/ocudocket/items.py` (`if False:`), so a malformed key is accepted -> `test_items` `test_keyed_makes_the_value_of_a_catalog_key_of_three_segments` red (7 subtests) and `test_a_key_cell_of_another_kind_a_malformed_key_or_a_non_string_is_refused` red (two and four segments); the `KEY.fullmatch` removed from `key()` alone stays green, as `typed()` makes the cell through `keyed()` (75 tests, 9 failures)
- mutation: the prefix check removed from `Shape.Say` (or the whole `If` branch) -> `KeyCellTest` TestAKeyCellOfAnotherKindIsRefused expected red. OBSERVED on stack s223 (the `Say` prefix check commented out and loaded into the stack): `KeyCellTest` TestAKeyCellOfAnotherKindIsRefused red, 1 failed of 3; the original class loaded back, 3 of 3 green, `Shape.cls` byte-identical (the test asserts that the key `common.error.not-open`, a real step 0 catalog key, renders alone, and that the text `RowsOf` throws holds "is not a key of the kind zz-test-keycell").
- Not run (the stack run covers them): `KeyCellTest`, `SettledRecordTest` (compiled on slot A only), `web/browser/pack-list.spec.ts` (type-checked only; the errors tsc reports are the missing node types of this checkout, as for `decision-log.spec.ts`).

**QA stage (22.3, spawn 1; every mutation applied, red observed, reverted with `git status --short` empty; one throwaway stack q223, torn down):** no AC or matrix row lacked a pinning test, so no test was added. All loop commands re-run green on the unchanged tree (web unit `log` and `decisions` 249; `node --test tools/` 288; gallery `pack-list` and `decision-detail` 120; contract step 3, 2a and content checks; catalogs; python 138; stack: `SettledRecordTest` 2, `KeyCellTest` 3, `pack-list.test.sh` 0 fails, `browser/pack-list.spec.ts` 2 passed).
- mutation: the `[class.num]` binding removed from the line cell in `pack-list.component.html` (AC 1) → `pack-list.spec.ts` CELLS red (1 of 10)
- mutation: the container query's width changed to `(width < 1rem)` (AC 2) → `components/pack-list.spec.ts` red, 6 of 10 (the stacked-layout, size and threshold tests, light and dark)
- mutation: the carried id no longer read in `decision-log.component.ts` (AC 3, log side) → `pack-list-open.spec.ts` CARRIED ID, CARRIED ID PAGE NOT PLACED YET and CARRIED ID A LATER REFETCH red, and `pack-list-hand-off.spec.ts` red (4 of 10)
- mutation: `[state]="{ packList: entry }"` removed from the notice's second link (AC 3, notice side) → `pack-list-hand-off.spec.ts` and `approve-notice-pack-list.spec.ts` OPENS red (2 of 11)
- mutation: the `loading` branch of `shell/in-place.component.html` replaced by `false` (AC 4) → `pack-list.spec.ts` LOADING red (1 of 10); an invalid first try (`kind === 'zzz'`) failed to compile, so it was not counted
- mutation: the second group's heading row given `--color-success-soft` (AC 5) → `components/pack-list.spec.ts` same-colors test red, light and dark
- mutation: `@if (packList())` changed to `@if (false)` in `log-entry.component.html`, stack reloaded (AC 6) → `browser/pack-list.spec.ts` red at "the sample's entry has the control" (1 failed, the light run stops the project)
- mutation: `If $IsObject(record) Do item.%Set("record", record)` changed to `If 0 Do ...` in `Lists.Decision`, stack reloaded (AC 7) → `SettledRecordTest` TestASettledDecisionServesItsEntrysRecord red (1 of 2)
- mutation: the `keep-21` labels put back to `["recommended", "leave-as-is"]` (AC 8) → `decision-detail-view.spec.ts` settled chosen-option test red (1 of 39)
- mutation: the shape check of `keyed()` replaced by `if False:` (AC 9, Python) → `test_items` malformed-key and `keyed` tests red; and `RowsOf`'s key branch changed to `If 0 {`, stack reloaded (AC 9, Shape) → `KeyCellTest` TestAKeyCellIsServedAsTheCatalogsRenderedTextInBothFields and TestAKeyCellOfAnotherKindIsRefused red (2 of 3)
- mutation: `innerHTML` bound in place of the cell text (AC 5, hostile text row) → `pack-list.spec.ts` HOSTILE TEXT red (1 of 10)
- mutations_demonstrated=12 (QA)

**Code review (22.3, cr spawn 1; patches of `### Review Findings`; every mutation applied, red observed, reverted with `git diff --stat` unchanged and the files' checksums equal):** web unit `log` and `decisions` 250, full `ng test` 937, gallery `pack-list` and `decision-detail` 122, `python-unit.test.sh` PASS (1318), `static-checks.sh` rc 0, lint-screen and `generate --check` clean, `SettledRecordTest` compiled on slot A (doc comments and the unused parameter only; not run there).
- mutation: `forgetCarried('packList')` removed from `decision-log.component.ts` `showCarried` → `pack-list-open.spec.ts` CARRIED ID red ("the id is dropped from the history entry once used"); and the call moved before `whenPlaced()` → CARRIED ID, PAGE NOT PLACED YET red ("the id stays until the page is placed")
- mutation: `{{ shown.count.text }}` replaced by `{{ linesOf(list, group).length }} lines` in `pack-list.component.html` (a counted count, not the served one; AC 5, Task 17) → `pack-list.spec.ts` SERVED COUNTS red, the other 10 green
- mutation: the `scroll-margin-top` line removed from `log-entry.component.css` and `.cell.num .value { margin-left: auto; }` removed from `pack-list.component.css`, gallery rebuilt → `components/pack-list.spec.ts` red, 4 failed of 12: the carried-entry test ("the carried entry stands below the header"; AC 3, log side) and the 1024 stacked test ("Quantity value at the line's right end: true"; AC 1 in the stacked layout), light and dark

**Shared surfaces:**
- `contract/decisions.json`'s `settled` example (`contract-step-2a.test.sh`, `contract-examples.test.mjs`, the web specs and gallery specs that use it).
- The settled read's key set (`DecisionsAreaTest`, `ApproveFlowTest`, `decision-log.spec.ts`, `mcp/test/approve.test.mjs`).
- The generated strings (`ci/catalogs.py`, `strings.ts`).
- `items` typed values and `ci/seams.txt`/`ci/signature.py`.
- `Shape.RowsOf` (ShapeTest, rows answers).
- The log entry's slot (`decision-log.spec.ts:151,168-178`, `web/browser/decision-log.spec.ts:346`).
- The notice's links and any `ShellApi` stub after an applied Approve (`decision-detail-approve.spec.ts`, `decisions-transport.spec.ts`, guide specs: add `getDecision` where a stub lacks it).
- The gallery harness switch (`npm run gallery`, `ci/tests/web.test.sh`).
- `ci/install-tier/log.sh`'s output lines.
- Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The pack-list display: `ocu-pack-list` in the log entry's slot (opens in place, two groups, seven columns, a container query to a stacked layout), the notice's "See the pack list" link (router state `{packList: id}`, the log opens and scrolls to that entry once placed), the settled read serving the entry's `record`, the `keep-21` example labels, and the DW-569 key cell (`items.keyed`, `Shape.RowsOf`).

**Files changed.** See the diff since baseline_revision: ObjectScript (`Flow/Lists.cls`, `Flow/Shape.cls`, `Text/PackList.cls`, tests `SettledRecordTest`, `KeyCellTest`); Python (`items.py`, `test_items.py`); web (`log/pack-list.component.*`, `log-entry`, `decision-log`, `decisions/{pack-list-link,approve-press,approve-notice,home-notice,decision-origin,decision-view}`, gallery harness and specs, specs, `browser/pack-list.spec.ts`, `tools/pack-list-fixture.*`); contract and CI (`contract/decisions.json` labels, `ci/seams.txt`, `ci/signature.py`, `ci/tier2/pack-list.test.sh`, `ci/install-tier/log.sh`, `ci/tests/contract-step-2a.test.sh` mutant).

**Footprint extensions** (outside Epic 22, not held): `src/OcuDocket/Flow/{Lists,Shape}.cls`, `python/ocudocket/items.py`, `python/tests/test_items.py`, `web/src/app/log/{log-entry,decision-log}.component.*`, `web/src/app/decisions/{decision-origin.ts,decision-view.component.ts,home-notice.ts,approve-press.ts,approve-notice.component.*,decision-detail-view.spec.ts}`, `web/src/app/shell/gallery/main.ts`, `ci/install-tier/log.sh`, `ci/tests/contract-step-2a.test.sh` (the mutant), `ci/signature.py` (the `step-2a-items` name list needs `keyed`), `web/components/decision-detail.spec.ts` (pills of the settled example); new: `web/tools/pack-list-fixture.{mjs,d.mts}`, `web/src/app/log/gallery/`, `web/src/app/decisions/{pack-list-link.ts,pack-list-hand-off.spec.ts}`.

**Review.** One pass, four layers: 31 findings; patches applied (the hand-off, `whenPlaced` ordering, other-kind key and NOT SETTLED tests, the null pack list predicate, the browser spec's hermeticity, the leak in `Settle`, the mutation lines); 1 deferred (the `GET /v1/kpis` 500, medium unverified); the rest rejected with reasons in the Review Triage Log. Patched by verdict: medium 4, low 7. Follow-up review recommended: false (no high patched; the medium patches are test-only pins whose mutations were observed red).

**Verification.** (loop) all green after the patches: generate and `--check`, lint-screen, `node --test tools/` (288), web unit `log` and `decisions` (249), gallery `pack-list` and `decision-detail` (120), contract and catalog checks, python tests (138). (once) green: `python-unit.test.sh` (1318), `static-checks.sh` rc 0, full `ng test` (936), `npm run gallery` (513). Stack s223 (one class per call): SettledRecordTest 2, KeyCellTest 3, DecisionsAreaTest 23, ShapeTest 32, PackListTest 6, PackListEntryTest 1, LogAreaTest 3, all 0 failed; `pack-list.test.sh` and `decisions.test.sh` 0 fails; `browser/pack-list.spec.ts` 2 passed (light, dark). Stack removed, `docker compose ls -a | grep ocd-epic-22` empty.

**Residual risks.** The `GET /v1/kpis` 500 with step 3 on (deferred); the real log column is narrower than the 52 rem table threshold, so the table layout shows only on the wide test host (Design Notes decision 4); the notice-to-log path is covered by a real-router spec, not by a browser run through Approve. Spine follow-up for the lead (Rule 20): Conventions "Items of step 2a" needs the `key` row-cell value.
