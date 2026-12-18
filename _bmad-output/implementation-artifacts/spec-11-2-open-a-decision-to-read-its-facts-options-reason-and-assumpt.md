---
title: 'Open a decision to read its facts, options, reason and assumption notes'
type: 'feature'
created: '2026-12-05'
status: 'done'
baseline_revision: '76cf9dede76ce0da5f7fbcd94b473aaaf397f071'
baseline_commit: '76cf9dede76ce0da5f7fbcd94b473aaaf397f071'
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

**Problem:** A decision row opens `#/decisions/<uid>`, but only the gallery harness registers that address (Story 11.1). Sam cannot read a decision's facts, options, recommended option, reason and assumption notes, and the read-only, chosen and failed looks that Epic 17 reuses do not exist yet.

**Approach:** The decisions area gains a route `decisions/:uid` to a view that loads `getDecision(uid)` with the shell's `versionedLoad`. The view puts the served decision into `decision-detail`. That holds the panel (money at risk, deadline, fact rows with their `assumption-note`s, the rows link line) and the options as `option-block`s in one native radio group, with Approve in the selected block. The open, settled, failed and changes-stopped looks come from the answer and the frame. Every state is rendered from fixtures built from `contract/decisions.json` examples. Pressing Approve (Story 11.4) and opening the rows (Story 11.3) are left to their stories behind named seams.

## Boundaries & Constraints

**Always:**
- Show every served text unchanged: `title`, `deadlineText`, `moneyAtRisk.text`, fact `figure.text`, `sentence` and `notes`, option `name`, `effect[].name`, `before.text` and `after.text`, `notes`, `reason`, `rows.label`, `failure` and `approvedBy` (AD-15). Fixed words come from catalogs through `ocuText`.
- Show `approvedAt` only through the shell's one clock helper (`ocu-clock-time`), as the date with the time.
- The address carries only the uid (AD-18).
- Options are native radios in one group. The whole block selects on a click. Arrow keys move the selection, the group is one Tab stop, and Approve is the next stop.
- Sizes are in rem, every control has a visible focus ring, and every target is at least 44 px.
- Option order: recommended first, then the served order, with leave-as-is last unless it is recommended. This is a stable partition, never a sort by any value.
- Approve stands only in the selected block, only for `state: open`, and only while `Frame.changesStopped()` is false. Nothing stands in its place otherwise.
- Edit shared shell files additively only.

**Never:**
- Format, parse, compare or add a number, amount or date. No `innerHTML`.
- Write or stub server code. Do not edit `contract/**` or a contended path.
- Edit Epic 4's `guide/` or `kpi/` files. Add no sixth generator.
- Call `approveDecision` or `getDecisionRows`. Do not build `figure-rows`, `large-amount-step`, `progress-line` use or the press flow; those are Stories 11.3 and 11.4.
- Run tests on the dev slot.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Opened from a row | The `fresh-must-ship` list. Sam presses the first row | The address becomes `#/decisions/stop-buying__all`. At once: the back-link "Decision list" (`shell.view.home`), the h1 with the row's title (navigation state), then "Loading the decision…" until `getDecision` answers. The page is at `scrollY` 0 and focus is on the h1 | none |
| Open | `getDecision` example `open` | The panel in this DOM order. (1) "Money at risk" over `$343,457.50` in figure-lg. In the 348 px note column, "Deadline" over "Sunday, December 13" in figure. (2) Fact rows: `$415,894.50` in body-strong, then its sentence; then the second sentence. (3) "See the lines" on its own line. Then the "Options" title and three blocks: cancel, defer, keep | none |
| Notes | derived `withNotes`: notes on fact 1 and on options cancel and defer | Each note is an `assumption-note` ("Assumption note" label, then the served sentence) in the note column beside its line, and next in DOM order. A fact's notes come right after its sentence. An option's notes come right after its head | none |
| Due today | derived `dueToday`: `dueToday: true`, "Today, December 11" | An orange clock, then the deadline in orange-ink | none |
| Pills and effect | `open` | cancel: "Recommended option" (`recommended` tone), its name, "Effect" with "Value on order for covered parts: $415,894.50 → $72,437.00" (accessible text "… from $415,894.50 to $72,437.00"), and "Reason" with the served reason. defer: "Cautious option" (neutral), no reason. keep: "Leave as is" (neutral), no Effect term (empty `effect`), and its note. Every block shows its effect and notes whether or not it is selected | none |
| Option order | derived `outOfOrder`: served keep, defer, cancel | The blocks read cancel (recommended) first, then defer, then keep (leave-as-is) last. In `settled`, keep-21 is both recommended and leave-as-is, so it stays first | none |
| Selection | `open` | On arrival cancel is checked, has the 2 px `action` border, and holds Approve (large `button-primary`) in its action row. ArrowDown checks defer, and Approve moves into defer. Tab from the checked radio reaches that Approve. Selecting makes no API call. Approve emits `approve` with the option's id and calls nothing | none |
| Settled | example `settled` | Under the title, muted, "Approved by Demo visitor: Keep the 3-week rule." Beside it, `ocu-clock-time` with label "Approved" over the date and time of `approvedAt` ("Friday, December 11, 2026, 10:20 AM EST" in America/New_York). No radios, no radio column, no rows link, no Approve. keep-21 has the 2 px `success-ink` border and "Chosen" (success, check) before its other pills. The other blocks have a `line` border | none |
| Failed | example `failed` (`cause: action`), and derived `failedProduct` (`cause: product`, the other sentence) | Under the title, in the muted line's place: the "Failed" pill (warning), then the served `failure` sentence in body. The read-only look with no block chosen. No rows link, no Approve | none |
| Changes stopped | `open` with status `changesStopped: true` | The view reads as open, and the radios still select, but no block holds Approve and nothing stands in its place | none |
| Changed elsewhere | The view shows `open`. The state version moves and the next answer is `settled`, then `failed` | It reloads in place with no message. It turns read-only, then failed. Focus and `scrollY` are unchanged | none |
| Left the list | `getDecision` answers 404 `not-found` on the first load or on a refetch | The home view opens with banner 3 "That page is not available now. This is the decision list." No failure notice is left behind | `Frame.notAvailable()`, then navigate to `/` |
| Load fails | A 500 answer, or the connection is refused | The title stays. The failure notice stands under it, with no decision-log pointer. "Try again" calls `getDecision` once more, and the decision renders | none |
| Feature absent | The status `features` lack `decisions` | `#/decisions/<uid>` matches no area route. The shell's wildcard opens home with banner 3 | none |
| Reload and Back | The view is open, then Sam reloads, or uses the back-link or Back | A reload keeps the view, with the title at once. The back-link and Back return home at the scroll position Sam left | none |
| Guide event | Any first answer (open, settled or failed) | `Guide.report('decision-open', {uid, title, state, hasNotes})`, once per opening, never on a refetch | A failed load reports nothing |

</intent-contract>

## Code Map

- `web/src/app/shell/area.ts:35-51,74-76,101-118`: an area declares routes in a sibling `routes.ts` (export `routes`). `routesOf` stamps the feature onto each route. `invalidRoutePaths` allows only `:uid`. `web/tools/gen-areas.mjs:27-61` gathers them into the generated `areaRoutes`. Siblings `lots/routes.ts` and `on-time/routes.ts` are guide-only through `taskCheckRoute`; the decision route must NOT use it.
- `web/src/app/shell/app.routes.ts:10-33`: `featureListed` waits for the status and checks the feature. The wildcard calls `Frame.notAvailable()` and redirects to `''`.
- `web/src/app/shell/frame.ts:58,63,71,162-169`: `version`, `changesStopped`, `banner` and `notAvailable()`. `missing` clears on any `NavigationEnd` whose URL is not `/` (L74-76), so call `notAvailable()` and navigate to `/` in either order.
- `web/src/app/shell/view.component.{ts,html}`: `ocu-view` = back-link `shell.view.home` → "/", h1 `#title` with `[ocu-title]` projected, `.blocks`. It focuses the title after the first render.
- `web/src/app/shell/versioned-load.ts:6-41`: `{state, value, reload}`. It reloads on `frame.version()`, keeps `value` during a reload and drops overtaken answers. The pattern is `task-check/task-check.component.{ts,html}:29-50` (`@switch(state())`, `ocu-failure-notice [read]="reload"`, a progress line, and the guide report from an `effect` with `untracked`).
- `web/src/app/guide/events.ts:8-17`: `GUIDE_EVENT.decisionOpen = 'decision-open'` already exists. `guide/guide-state.ts:82,149`: `Guide.report(event, detail?)`. `guide/steps.ts:13`: `GuideDetail` is a flat record of string, number, boolean or null. No edit to Epic 4's files is needed. EXPERIENCE L167-168: step 1 is done by any opened decision, and step 2's line depends on whether the decision has a note (`hasNotes`).
- `web/src/generated/api.ts:9,25,61,75,104-111,182`: `Decision = OpenDecision | SettledDecision | FailedDecision` on `state`; `Option`; `ApiError(status, code)`; `getDecision(uid)`. In `decisions/`, test `error instanceof ApiError && error.code === 'not-found'`; lint forbids comparing `.status` outside `shell/`.
- `contract/decisions.json` `getDecision` examples `open`, `settled` and `failed`. Schemas: `OpenDecision`, `SettledDecision`, `FailedDecision`, `ItemFact` (`figure?`, `counts?`, `notes`), `EffectLine`, `Option` (`reason` present exactly with `recommended`), `RowsLink`.
- `web/tools/contract-examples.{mjs,d.mts}`: `exampleOf`, `readContract`, `decisionLists` (the sibling to extend; each list is its own copy) and `schemaProblems`.
- `web/src/app/decisions/decision-row.component.ts:12-14,40-42`: the private `encodeSegment` and `open()` → `navigateByUrl('/decisions/'+…)`. Its Router-spy tests are in `decisions.spec.ts`.
- `web/src/app/decisions/gallery/decisions-harness.ts:18,23,37,55,62-66` and `zz-decision.component.*`: the 11.1 stand-in route. Test step 1 listens for `decisionOpen`. The hooks are `ocuPlaced`, `ocuGuide` and `ocuNextStep`.
- Shared parts:
  - `shell/status-pill.component.ts`: tones `recommended`, `neutral`, `success` (with `check`) and `warning`.
  - `shell/button-primary.component.ts` with `button.base.ts`: `large`, `press`, and `progress` (11.4's).
  - `shell/clock-time.component.ts`: `label`, `instant`.
  - `shell/icon.component.ts`: `clock`.
  - `shell/failure-notice.component.ts`: `read`, `decisionLog`.
  - `shell/progress-line.component.ts`: `text`.
  - `shell/figure-link.component.ts`: catalog words only, required `closed`, `open` and `controls`.
  - `shell/in-place.component.ts`: renders its own figure-link and region.
- Catalogs:
  - Reuse `shell.view.home` ("Decision list"), `decision-list.column.money`, `decision-list.column.deadline`, `decision-list.row.recommended` ("Recommended option") and `decision-list.pill.failed`.
  - Pattern `src/OcuDocket/Text/DecisionList.cls`. Rules in `ci/catalogs.py`: ASCII only, `\u` escapes, key `<prefix>.<thing>.<part>`.
- `web/tools/lint-screen.mjs`: no literal template text or literal `aria-label`, no px in CSS, no number or date formatting, no `innerHTML`, no hover rules except colors.
- DESIGN:
  - L229-274 tokens: `decision-detail`, `-today`, `option-block`, `-selected`, `-read-only`, `-chosen`, `assumption-note`.
  - L761-762 grids: panel `1fr · note-column`; option `radio · 1fr · note-column`.
  - L925, L929-948: the parts and states.
  - L1081-1084: pill tones.
  - Mockup `mockups/key-decision.html` sections 1, 7 and 9: labels "Options", "Effect", "Reason", the panel `aria-label` "What is at risk", and Chosen before the other pills.
- EXPERIENCE:
  - L307: pill words.
  - L416-431: the view and its rules.
  - L627, L644: banner 3.
  - L672-687: the state table.
  - L813: keys.
- Tests to extend:
  - `web/src/app/decisions/decisions.spec.ts`: TestBed with a stub `Frame` and `ShellApi`; fixtures through `readContract`.
  - `web/components/decision-list.spec.ts`: gallery; `stub.ts` provides `newInstance`, `stubInstance`, `contrastOf`, `box`, `designTokens`, `watchProblems`.
  - `web/browser/decision-list.spec.ts`: hybrid stack spec.
  - `ci/install-tier/screen.sh:275-288`: its run block and pass text.
  - `ci/tests/web.test.sh:211-219`: "Harness stays out" (`ocu-zz-decision`).

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Text/DecisionDetail.cls` -- NEW catalog `OcuDocket.Text.DecisionDetail`, Prefix `decision-detail`, Step `2a`. Keys:
  - `view.loading`: "Loading the decision…"
  - `panel.label`: "What is at risk"
  - `options.title`: "Options"
  - `option.cautious`: "Cautious option"
  - `option.leave-as-is`: "Leave as is"
  - `option.chosen`: "Chosen"
  - `option.effect`: "Effect"
  - `option.reason`: "Reason"
  - `option.approve`: "Approve"
  - `effect.shown`: "{name}: {before} → {after}"
  - `effect.spoken`: "{name}: from {before} to {after}"
  - `note.heading`: "Assumption note"
  - `approved.line`: "Approved by {who}: {option}."
  - `approved.label`: "Approved"
  -- the view's fixed words. The existing keys named in the Code Map are reused, not copied.
- `web/tools/contract-examples.{mjs,d.mts,test.mjs}` -- add `decisionAnswers(contractJson)`, next to `decisionLists`, each answer its own copy:
  - `open`, `settled` and `failed`, verbatim from the `getDecision` examples;
  - derived `withNotes`, with the mockup's note sentences (key-decision.html L176, L194, L206);
  - derived `dueToday`;
  - derived `failedProduct` (`cause: product`, failure "This decision could not be made ready. It cannot be approved before the next reset.");
  - derived `outOfOrder`, with options served keep, defer, cancel.
  - The test checks every answer against `Decision` with `schemaProblems`.
  -- the fixtures of every state.
- `web/src/app/shell/assumption-note.component.{ts,html,css}` -- NEW `ocu-assumption-note`. Input `text` (served). It shows the `decision-detail.note.heading` label, then the text in body, in the DESIGN look (sunken, line border, 3 px line-strong left edge, note-column width) -- a shared component, because Story 11.5's job and warning rows use it too.
- `web/src/app/decisions/option-block.component.{ts,html,css}` -- NEW `ocu-option-block`.
  - Inputs: `option`, `group` (the radio name), `selected`, `readOnly`, `chosen` and `approvable`.
  - Outputs: `selectedChange` and `approve` (the option's id).
  - Content: the native radio (none when read-only), pills (Chosen first, then each label's pill), the name in `title`, the "Effect" term with one `effect.shown` line per effect (its accessible text `effect.spoken`, shown only when there is an effect), the notes beside the head, the "Reason" term when `reason` is present, and the action row with a large `ocu-button-primary` `option.approve` only while `selected && approvable`.
  - States: selected (2 px `action`), read-only (`line`, no radio column) and chosen (2 px `success-ink`).
  -- the block Epic 17 reuses unchanged.
- `web/src/app/decisions/decision-detail.component.{ts,html,css}` -- NEW `ocu-decision-detail`, with input `decision: Decision`.
  - Settled: the approved line with `ocu-clock-time`. Failed: the Failed pill and the `failure` sentence.
  - The panel (`aria-label` `panel.label`): the top row with the due-today clock, the fact rows with notes beside them, and the rows line for `state: open` only.
  - The "Options" title and one radio group of `option-block`s, in the order rule.
  - The selected id starts at the recommended option. It is kept across a refetch while the id is still served.
  - Approvable = `state === 'open' && !frame.changesStopped()`.
  - The rows line shows `rows.label` as a native `<button type="button">` in the shell's link classes (`link link-standalone type-body-strong`), `aria-expanded="false"`, and nothing on a press (Design Notes (c)).
  - The `approve` output of the blocks is not bound here (Design Notes (d)).
  -- the presentational view of every state.
- `web/src/app/decisions/decision-view.component.{ts,html,css}` and `web/src/app/decisions/routes.ts` -- NEW. The route is `decisions/:uid` → `DecisionViewComponent` (lazy).
  - The view reads `:uid` from `ActivatedRoute`. It takes the title at once from the navigation state (`history.state.title`, which survives a reload), and from the answer once it is in.
  - It renders `ocu-view` with the h1, then: loading (`decision-detail.view.loading`), the failure notice with `[read]="reload"`, or `ocu-decision-detail`.
  - It uses `versionedLoad(() => getDecision(uid))`. A `not-found` `ApiError` sets a `gone` flag (nothing rendered), calls `frame.notAvailable()` and navigates to `/`.
  - An `effect` reports `GUIDE_EVENT.decisionOpen` once, on the first ready answer.
  -- the routed view.
- `web/src/app/decisions/decision-row.component.ts` -- `open()` passes `{ state: { title } }` to `navigateByUrl`. Update the Router-spy assertions of `decisions.spec.ts` -- the title at once.
- `web/src/app/decisions/gallery/decisions-harness.ts` -- register the real `routes` from `../routes` in place of the stand-in. `git rm` `web/src/app/decisions/gallery/zz-decision.component.ts` and `.html`. Update the 11.1 tests that read the stand-in (`components/decision-list.spec.ts`: Enter, Space and click open the real view, and the URL and h1 are checked) -- the gallery opens the real view.
- `web/src/app/decisions/decision-detail.spec.ts` -- NEW. Vitest with TestBed, `HOME_SLOTS` and routes from the generated areas, a stub `Frame` (`version`, `features`, `changesStopped`, `guideOn`, `notAvailable` spy), a `ShellApi` stub answering `decisionAnswers()`, and a `Guide.report` spy. It covers:
  - every I/O row except the visual measurements and keys;
  - the generated `areaRoutes` holding `decisions/:uid` with feature `decisions`;
  - a DOM-order check of every note;
  - no call on selection;
  - the `approve` output carrying the id.
- `web/components/decision-detail.spec.ts` -- NEW. Gallery spec in Chromium, light and dark, on the decisions harness, with `**/v1/decisions` and `**/v1/decisions/*` answered from fixtures. It covers:
  - the tokens: figure-lg, figure, the 348 px note column, the 2 px action border, the success border, the line border, the orange clock and orange-ink, and the note's left edge;
  - each note's box beside its line (the same row, in the note column);
  - the arrow keys, Tab to Approve, a click on a block, and Approve moving with the selection;
  - opening from a row: focus on the h1, `scrollY` 0, the back-link and Back restoring the home `scrollY` (in a window short enough to scroll), and a reload keeping the view;
  - harness guide step 1 done after the view opens;
  - contrast (`contrastOf`) of every text pair;
  - 44 px blocks, Approve and the back-link (with the computed `min-height` where content is taller);
  - no console error.
- `web/browser/decision-list.spec.ts` + `ci/install-tier/screen.sh` -- extend the existing stack spec with the opened decision:
  - a row press opens `open` from the fixtures;
  - the title has focus;
  - light and dark contrast;
  - 44 px.
  - Update only the pass text of the existing `screen.sh` block. Add no new block (DW-314's `reopen_if`).
  -- Rule 3 real-runtime evidence.
- `ci/tests/web.test.sh` -- "Harness stays out": drop `ocu-zz-decision` and update its words -- the stand-in is gone.

**Acceptance Criteria:**
- Given a status whose features include `decisions`, when `#/decisions/stop-buying__all` is opened, then the route from the generated `areaRoutes` renders `ocu-decision-view`. Given features without `decisions`, the same address opens home with banner 3. (Integration: consumer `withHome` and the shell router.)
- Given the decisions harness with test step 1 listening for `decision-open`, when a row is pressed and the decision answers, then the guide strip shows step 1 done, and `Guide.report` received `{uid, title, state, hasNotes}` once. A refetch does not report again. (Integration: consumer Epic 4's `Guide`.)
- Given `withNotes`, when it renders, then every `ocu-assumption-note` is the next element sibling of its line's content in DOM order, and its box lies in the 348 px note column on the same row as that line.
- Given every fixture in light and dark, when the gallery and stack specs run, then every text pair meets WCAG 2.1 AA (4.5, or 3 for large text), every option block, Approve and the back-link is at least 44 px, and `npm run lint` (which runs `lint-screen`) raises no finding.
- Given the open view, when Sam selects options with the arrow keys and Tab, then the checked radio moves, Approve stands only in the checked block, and no request leaves the page.

### Review Findings

Code review 2026-12-06, full mode, review tier full-opus, four layers (Blind Hunter, Edge Case Hunter, Verification Gap, Acceptance Auditor). 46 raw findings became 36 entries. 18 were kept (no high, 2 medium, 16 low) and 18 were rejected (appendix below). Every patch was applied in this pass, so no item re-opens the story.

- [x] [Review][Patch] (medium, fix-risk low) A gone decision trapped Back. `leave()` pushed `/` on top of the gone address, so Back loaded it, got `not-found` again and pushed home again. Fixed: `navigateByUrl('/', { replaceUrl: true })`, so home takes the gone address's place, as the shell's wildcard redirect does [web/src/app/decisions/decision-view.component.ts:leave] (blind-hunter+edge-case-hunter)
- [x] [Review][Patch] (medium, fix-risk low) A late or overtaken `not-found` sent the reader home with banner 3. That happened after the view was destroyed, from wherever the reader had gone, and when a later load of the same address had already answered. Fixed: `read()` now leaves only for the latest load of the address shown, and only while the view lives [web/src/app/decisions/decision-view.component.ts:read] (edge-case-hunter+acceptance-auditor)
- [x] [Review][Patch] (low) The radio's accessible name left out the pills ("Recommended option", "Cautious option", "Leave as is"). `aria-labelledby` now names each pill, then the option name (EXPERIENCE "Names": a control is named by its visible words) [web/src/app/decisions/option-block.component.html:3, option-block.component.ts:52-54] (blind-hunter)
- [x] [Review][Patch] (low) The test `draws the new answer without the progress line while the reload is under way` asserted nothing after the answer arrived. It now answers with a settled decision and checks that it is drawn read-only [web/src/app/decisions/decision-detail.spec.ts] (blind-hunter+verification-gap)
- [x] [Review][Patch] (low) Contrast coverage fell short of AC 4. The gallery loop now includes `failedProduct`, and both the gallery and the stack spec now measure the back link's text, so the `screen.sh` pass text holds [web/components/decision-detail.spec.ts, web/browser/decision-list.spec.ts] (blind-hunter+acceptance-auditor)
- [x] [Review][Patch] (low) The gallery helper answered 200 to any status other than 404. It now answers with the status the test sets, with the code `not-found` or `internal` [web/components/decision-detail.spec.ts:open] (edge-case-hunter)
- [x] [Review][Patch] (low) No test checked that read-only blocks drop the radio column. The settled test and both failed tests now measure `.main`'s offset from the block's edge (the border plus the padding) [web/components/decision-detail.spec.ts] (verification-gap)
- [x] [Review][Patch] (low) The unit checks on `window.scrollY` could not fail under jsdom. They are removed; the gallery test pins the scroll [web/src/app/decisions/decision-detail.spec.ts] (verification-gap)
- [x] [Review][Patch] (low) Two "no shared object" assertions could not catch a dropped clone. They now change objects that the derived answers share before the clone [web/tools/contract-examples.test.mjs] (verification-gap)
- [x] [Review][Patch] (low) The not-found gallery tests dropped every problem that held "404", including the `ApiError` text. Only Chromium's failed-resource line is allowed now [web/components/decision-detail.spec.ts] (verification-gap)
- [x] [Review][Patch] (low) Two gallery tests scrolled before the page had been placed, so a late placement could reset the scroll. Both now await `ocuPlaced()` first [web/components/decision-detail.spec.ts] (verification-gap)
- [x] [Review][Patch] (low) Rule 14: the literal arrows in two QA assertions are now `→` [web/src/app/decisions/decision-detail.spec.ts] (reviewer)
- [x] [Review][Patch] (low) AC 5's pinning test is the gallery key test, which had no `mutation:` line. The mutation was applied and recorded under Verification [## Verification] (verification-gap)
- [x] [Review][Patch] (low) AC 2's guide-strip clause had no `mutation:` line, and the Verification sentence saying that the gallery strip pins the guide detail was wrong: the strip marks the step done for any detail. The mutation was applied and recorded, and the sentence corrected [## Verification] (verification-gap)
- [x] [Review][Defer] (low) A failed refetch (a 500 or a refused connection) swaps the drawn decision for the failure notice, and the reader's selection is lost. QA flagged this case [web/src/app/decisions/decision-view.component.ts:phase]. Deferred as DW-322, `by-design`:
  - The spec's "Load fails" row has no first-load limit.
  - EXPERIENCE "A view cannot load" puts the notice in the view.
  - Every area that refetches does the same: Epic 4's KPI grid, the task-check views of Epics 4 and 5, and 11.1's list. Stories 4.2 and 4.3 state it outright: "a failed refetch shows the failure notice".
  - The AC's "in place, with no message, focus and scroll unchanged" binds a refetch that answers. Changing the failure case needs one UX ruling for all areas.
- [x] [Review][Defer] (low) When a refetch turns the decision read-only, or changes stop, focus on a radio or on Approve falls to the page body [web/src/app/decisions/option-block.component.html:2,36]. Deferred as DW-323, `by-design`: EXPERIENCE "Where focus goes" (owner) says the screen does not move focus, which stays where the browser leaves it. Story 11.4's press meets the same case.
- [x] [Review][Defer] (low) A reload, or Forward, to a scrolled decision lands at the top of the page, because `getDecision` is not tracked by `whenStable` [web/src/app/decisions/decision-view.component.ts:49]. Deferred as DW-324, `wontfix-accepted` with `reopen_if`. The task-check views behave the same, so the fix belongs in `versionedLoad`, not in one view.
- [x] [Review][Defer] (low) The effect line may break at its arrow: the mockup puts no-break spaces around it, and the catalog does not [src/OcuDocket/Text/DecisionDetail.cls:25]. Deferred as DW-325, `wontfix-accepted` with `reopen_if`. No-break spaces trade against EXPERIENCE's rule for text at 200%. A break at the arrow with the contract's fixtures was not measured (inference).

**Checks of this pass:**
- Rule 6: AD-14, AD-15, AD-18, AD-22, AD-23 and AD-28 hold for every AC.
- Rule 3: the stack spec passed 8 of 8, with none skipped, on throwaway stack `cr112`.
- The Epic 17 seam holds. `decision-detail` takes a `Decision` and draws the read-only, chosen and failed looks with no view around it (the `the detail on its own` test). It injects only the root `Frame`. Nothing binds its blocks' `approve` output.
- Stories 11.3 and 11.4 extend the rows line and the `approve` output, as Design Notes (c) and (d) say.

**Rejected:**
- `false` (Edge Case Hunter): a view reused for a new uid after `gone`. `leave()` always navigates to `/`, which destroys the view.
- `false` (Edge Case Hunter): the commit's "no server code". `DecisionDetail.cls` is a catalog of screen words under the allowed `src/OcuDocket/Text/**`, compiled on slot C; no decision API code was written.
- `false` (Acceptance Auditor): the comment edited in `screen.sh`. The spec forbade a new block, and none was added; the edit keeps the comment accurate.
- `low`, maybe-false (Edge Case Hunter): an answer whose `uid` differs from the address, for example in case. It is real only if Epic 10 matches uids without regard to case, and only a hand-typed address reaches it.
- `low` (Blind Hunter, Edge Case Hunter): the h1 is empty and focused when no title was carried, including after a failed first load. By design: AD-18 puts only the uid in the address, Design Note (e) says the title comes with the answer, and EXPERIENCE sends focus to the view's title.
- `low` (Edge Case Hunter): the list's first load never settles. Theoretical: the gateway answers within its timeout.
- `low` (Edge Case Hunter): the reader scrolls home while the list's first load is slow. Unlikely, and the placement rule belongs to the shell's `ScrollKeeper`.
- `low` (Edge Case Hunter): an unknown option label. The contract's enum is closed.
- `low` (Edge Case Hunter): no recommended option, or an empty options list. Theoretical: every decision serves a recommended option.
- `low` (Edge Case Hunter): a share's counts and the week table are not drawn. By design: Design Note (j), and Story 11.3's ACs draw both.
- `low` (Edge Case Hunter): Approve and the rows button do nothing yet. By design: Design Notes (c) and (d).
- `low` (Acceptance Auditor): three spec wording points (the Notes row, the Never bullet on `progress-line`, Design Note (r) calling the list file a footprint extension). The fix edits the spec under review, and the Design Notes record the behavior.
- `low` (Verification Gap): the "top of the page" checks cannot fail. The short-window test scrolls to 120 first, and it pins that.
- `low` (Verification Gap): a unit test asserts fixture text only. It can fail, because it pins the contract's two failure sentences that the loop test relies on; only its placement is in question.
- `low` (Verification Gap): AC 4 clauses without a mutation of their own. Rule 19 asks one per AC, and AC 4 has two (the block's `min-height` and the stack contrast).

## Spec Change Log

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 33 findings — high 0, medium 12, low 21, false 0, maybe-false 0
- findings:
  - Blind Hunter
    - `[medium]` `patch` Old title stays over the next uid when the address changes — title now shows the carried title only for its own address (`decision-view.component.ts`); test and mutation added.
    - `[medium]` `patch` Failure notice of the first uid stays over the next uid's load — `settledFor` ties the failure to its address; test and mutation added.
    - `[medium]` `patch` Overtaken `getDecision` answering `not-found` sends the reader home — `leave()` only when the answer is for the address now shown; test and mutation added.
    - `[medium]` `patch` The list's pending task has no tier-1 test — three `ApplicationRef.isStable` tests (first load, failed load, destroy) and two mutations added.
    - `[low]` `patch` `history.state` set by a test and never restored — `afterEach` resets it.
    - `[low]` `reject` Settled decision whose `chosenOption` is not served loses the approved line — the contract's `SettledDecision` names an option that it serves; theoretical, fix adds a branch and wording.
    - `[low]` `reject` Radio accessible name lacks effect and reason as a description — the effect has its spoken twin in the block as the spec requires (EXPERIENCE L339); extra `aria-describedby` is beyond the spec and the fix adds attributes.
    - `[low]` `reject` No forced-colors treatment on the custom radio — the DESIGN has none; a project-wide concern, not this story's.
    - `[low]` `reject` Rows link and Approve are live but inert — by design, Design Notes (c) and (d): Stories 11.3 and 11.4 bind them.
    - `[low]` `reject` A click at the end of a text-selection drag selects the block — harmless (Approve is still a deliberate press) and the fix adds a guard.
  - Edge Case Hunter
    - `[medium]` `patch` Overtaken `not-found` leaves — same root cause as the Blind Hunter row (grouped).
    - `[medium]` `patch` Title of the previous uid stays — same root cause (grouped).
    - `[medium]` `patch` Failure notice stays over the new uid — same root cause (grouped).
    - `[low]` `reject` A 200 answer whose `uid` differs from the request shows the progress line forever — the API answers the uid it was asked for (contract); theoretical.
    - `[low]` `reject` `navigateByUrl('/')` rejected leaves `gone` set — the root route is unguarded; theoretical.
    - `[low]` `reject` No recommended option selects the first block — the contract serves a recommended option with each decision (`reason` present exactly with `recommended`); theoretical.
    - `[low]` `reject` Settled decision with an unserved `chosenOption` — same as the Blind Hunter row.
    - `[low]` `reject` An unknown label throws in the template — the contract's label enum is closed; theoretical.
    - `[low]` `reject` Drag-select click — same as the Blind Hunter row.
    - `[low]` `reject` The list's first load never settles and the app never stabilizes — the shell's gateway deadline ends every call; theoretical.
    - `[low]` `reject` `carriedTitle` with `extras.state` lacking a title ignores `history.state` — only the row sets `extras.state`, with a title; theoretical.
    - `[medium]` `patch` Claim: overtaken `not-found` contradicts the class doc — fixed with the guard (grouped).
    - `[low]` `reject` Claim: the recommended option is selected even when none is — same as the no-recommended row.
    - `[medium]` `patch` Claim: the progress line shows after an address change — fixed (grouped).
    - `[low]` `reject` Claim: the guide event repeats for A, B, A in one view — by design: once per opening of an address (Design Note (i), reading D2).
  - Verification Gap
    - `[medium]` `patch` `hasNotes` is not pinned for a note on a fact alone — test and mutation added.
    - `[medium]` `patch` The changed-elsewhere checks cannot fail on scroll — the gallery test now scrolls to 100 px in a 420 px window first; mutation added (red in light and dark).
    - `[low]` `patch` The loading-state gallery tests depend on a wall-clock delay — replaced by a gate the test opens.
    - `[medium]` `patch` The list's pending task has no tier-1 test — same root cause as the Blind Hunter row (grouped).
    - `[low]` `patch` Several ACs and rows have no `mutation:` line — eleven lines added to `## Verification` (guide detail, title, address change, one radio group, no request on selection, scroll, stack spec contrast, and the review patches).
    - `[low]` `patch` `history.state` leak — same as the Blind Hunter row (grouped).
    - `[low]` `reject` The reload test resolves the same answer and asserts nothing after — it checks that the old view and its radios stand during the reload, which is its claim; a changed answer is covered by the changed-elsewhere test.
    - `[low]` `patch` The failed-decision expectation has a dead `''` branch — compared with `answers[name].data.failure` directly.
  - Intent Alignment Auditor: descriptive report, no findings. It names that the unit spec alone exercises the production route table and the gallery and stack specs the hand-wired harness, which the spec states in its Verification (tier 1, gallery, stack).

## Design Notes

**Governing ADs:**
- AD-14: features gate the route, the shell refetches, banner 3.
- AD-15: served text unchanged; one clock helper; fixed words come from catalogs.
- AD-18: Angular, hash route with the uid only, native controls; five generators, none added.
- AD-22: tier 1, then browser.
- AD-23: built against the contract while Epic 10 builds the server.
- AD-28: one shape for a decision (facts with notes, options, rows link).

**Decided in-stage:**
- (a) Approve follows the selection. On arrival the recommended block is selected and holds Approve, as the AC states. EXPERIENCE L421 and DESIGN L945 and L975 say Approve "sits in the selected block and moves with the selection". The AC does not contradict this, so both hold.
- (b) The view is two components. `decision-view` is the routed view: the route, the load, focus, failure, `not-found` and the guide event. `decision-detail` is presentational and takes a `Decision`. Epic 17 can then show a settled copy inside its own view, with its own back-link, and edit neither `decision-detail` nor `option-block`.
- (c) The rows link. `figure-link` takes catalog words only (`closed` and `open` are required `StringKey`s), and the label is the API's (`RowsLink.label`). Opening the rows, with their "Hide …" words, is Story 11.3's. So 11.2 draws the link line as a native button in the shell's link classes, with the served label and no press. Rule 2: 11.3 replaces it with `ocu-in-place`, with `figure-rows` as its content, and extends the shell's `figure-link` additively for served words. No copy of `figure-link`'s component is made.
- (d) The Approve seam is `option-block`'s `approve` output, which nothing binds until Story 11.4. 11.4 adds the press, the large-amount step, the `progress` on the button, and the failure notice in the action row.
- (e) The title shows at once through navigation state (not the address, AD-18). `history.state` survives a reload, and the scroll keeper merges into it (`scroll-keeper.ts:87-90` spreads the held state). With no state, as from a saved address, the title comes with the answer.
- (f) The fixed words "Options", "Effect", "Reason" and "What is at risk" are the Decision mockup's (`key-decision.html` L166, L186, L192, L195). EXPERIENCE L52-54 leaves only the mockup's option names, effects and reasons undecided, and those are served. The pill words are EXPERIENCE L307's. "Chosen" stands before the label pills, as mockup section 7 shows.
- (g) An effect line is composed from the three served texts by one catalog template with a `→` arrow. It is read as "from … to …" through `effect.spoken` (EXPERIENCE L339, UX-DR131). An option with an empty `effect` has no Effect term. Its notes say what it does.
- (h) `assumption-note` goes under `shell/`, because the strip (11.5) uses it too (the spine's "Shared screen components" row). Its heading key sits in this story's catalog.
- (i) The guide detail is `{uid, title, state, hasNotes}`. `hasNotes` is true when any fact or option has a note, because EXPERIENCE L168 words step 2 by it. Epic 19 reads these fields. The event is reported for any state, because step 1 counts "anything the reader opens" (L167).
- (j) A fact's `counts` (the share's two counts) and `weeks` are Story 11.3's blocks, and this story draws neither.
- (k) No press in this story, so A-11's partial-path rows, A-13's deadline, the live-region item and the changed-figure mark do not apply. A 404 or 500 makes Chromium log a console error, so those paths are tier 1 only (11.1 note (vii)).
- (l) The read-only blocks keep one `fieldset` with no radios. Its legend is the "Options" title.

- (m) The Approve button's label is the catalog's `decision-detail.option.approve`, not the option's served `agreeLabel`: `agreeLabel` is the large-amount step's button (Story 11.4).
- (n) `decision-view` loads for the uid of the address it holds, not for a snapshot of it: when the address changes while the view stays (a new hash), it loads that decision, shows the progress line until the answer is in, and ignores an answer whose `uid` is not the address's. The guide event is then reported once for each uid opened.
- (o) The title takes the navigation state's `title` from the router's current navigation, else `history.state.title`; anything that is not text is ignored.
- (p) The option's notes stand in the block's grid beside its head, after the `main` column that holds the head and the effect (Decision mockup, section 1), so a note's previous element sibling is that `main` column and a fact's is its text column. Several notes of one line stack in the note column.
- (q) Selecting uses a click handler on the block that skips a press on a button, a link or the radio, plus the radio's own `change`. The effect's spoken form is a visually hidden twin of the drawn line, which is `aria-hidden`.
- (r) Footprint extension outside the owned globs: `web/src/app/decisions/decision-list.component.ts` (11.1's list) now holds a pending task until its first load settles, so that the shell's scroll keeper puts a way back to the home view where the reader left it only once the list stands there. Without it the position was clamped to a page the list had not filled. 11.1's loading-line test waits one turn of the clock instead of `whenStable`.
- (s) Shared surface not named above: `web/tools/contract-examples.d.mts` gains the `decisionAnswers` type; the `decision-row` navigation passes `{ state: { title } }`.

- (t) The view ties what it shows to the address it holds: the carried title shows only for the address it was carried for, the failure notice only for the address that failed, and a `not-found` answer only sends the reader home when it answers for the address now shown (review patches; Design Note (n) extended).
- (u) The loading-line, reload and scroll gallery checks hold the decision's answers at a gate the test opens, not at a timer.

**Server half (A-6):** the change item's KPI read is Epic 10's, and nothing is built for it here.

**Integration ACs:** AC 1 (shell router) and AC 2 (Epic 4's `Guide`).

**Consumed-by:**
- 11.3: the rows line in `decision-detail` becomes `ocu-in-place` with `figure-rows`.
- 11.4: the `approve` output of `option-block`, its action row, and `decision-view`'s press handling.
- 11.5: `ocu-assumption-note`.
- Epic 17: `decision-detail` and `option-block` in their read-only, chosen and failed states, with no edit.
- Epic 19: the `decision-open` detail.

**Consumes:** `Frame` (`changesStopped`, `version`, `notAvailable`), `versionedLoad`, `ShellApi.getDecision`, `ApiError`, `Guide.report` and `GUIDE_EVENT`, `ocu-view`, `status-pill`, `button-primary`, `clock-time`, `icon`, `failure-notice`, `progress-line`, `TextPipe`, the `decision-list` catalog keys, `decisionLists` and `schemaProblems`, the `contract/decisions.json` examples, and 11.1's row and harness.

**Footprint extensions:** `src/OcuDocket/Text/DecisionDetail.cls`, `web/src/app/shell/assumption-note.component.*`, `web/tools/contract-examples.{mjs,d.mts,test.mjs}`, `web/components/decision-detail.spec.ts`, `web/components/decision-list.spec.ts`, `web/browser/decision-list.spec.ts`, `ci/install-tier/screen.sh` (pass text), `ci/tests/web.test.sh`.

**Ledger inbox:** none.

## Verification

**Commands:**
- (loop) `cd web && npm ci` if `web/node_modules` is missing -- expected: installed, not committed.
- (loop) `cd web && npm run lint && cd .. && python3 -I ci/catalogs.py check && bash ci/tests/catalogs.test.sh` -- expected: green.
- (loop) `cd web && node --test tools/contract-examples.test.mjs` -- expected: pass, including every `decisionAnswers` fixture fitting `Decision`.
- (loop) `cd web && npm test > "$SCRATCH/web-unit.log" 2>&1; echo rc=$?` -- expected: rc=0. `decision-detail.spec.ts`, `decisions.spec.ts` and `shell.spec.ts` (route paths) pass.
- (loop) `cd web && npm run gallery > "$SCRATCH/gallery.log" 2>&1; echo rc=$?` -- expected: rc=0. `decision-detail.spec.ts` and `decision-list.spec.ts` pass in light and dark.
- (loop) Slot C compile only. `iris_server_info` (`server: "ocudocket-slot-c"`) must report 2026.1. Then `iris_doc_load` and `iris_doc_compile` of `OcuDocket.Text.DecisionDetail` with `namespace: "SC"` -- expected: clean.
- (loop) Run each of these in its own call:
  - `bash ci/stack.sh up --name t112`;
  - from `web/`: `OCD_SCREEN_STACK=t112 OCD_SCREEN_URL="<url= printed by up>/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test browser/decision-list.spec.ts`, with `user` and `pw` set from `ci/install-tier/screen.sh:30-31` (never echoed);
  - `bash ci/stack.sh down --name t112`.
  -- expected: rc=0, none skipped.
- (once) `bash ci/tests/web.test.sh` -- expected: green.
- (once) `bash ci/release-tree.sh "$SCRATCH/d112"`, then `bash ci/install-tier.sh --tree "$SCRATCH/d112" --screen > "$SCRATCH/it-screen.log" 2>&1; echo rc=$?` -- expected: rc=0, with the `decision-list` row passing.
- Mutations (Rule 19). Each was applied, observed red and restored from a copy, checked with `cmp` (identical). Unit lines run `ng test --include=src/app/decisions/decision-detail.spec.ts`; gallery lines rebuild with `ng build --configuration gallery` and run `components/decision-detail.spec.ts` with `-g`.
  - mutation: the option order partition dropped (`option-order.ts` returns the served list) → red: `puts the recommended option first, the served order after it and the leave-as-is option last`, `is a stable partition ...` (2 of 45).
  - mutation: Approve shown in every block (`option-block` ignores `selected`) → red: `starts at the recommended option, which holds Approve ...` and 4 more (5 of 45).
  - mutation: Approve shown while changes are stopped (`approvable` ignores `Frame.changesStopped()`) → red: `reads as open and still selects, but no block holds Approve ...`, `brings Approve back ...` (2 of 45).
  - mutation: the settled check removed, so the radios show (`readOnly` always false) → red: `shows no radio, no rows link and no Approve, and marks the chosen option ...`, both failed-decision tests, `reloads in place, turns read-only, then failed ...` (4 of 45).
  - mutation: `not-found` handled as a failure (the code compared with another) → red: `opens the home view with banner 3 ...` and `does the same when a refetch answers not-found` (2 of 45).
  - mutation: the guide report on every load (the once-per-uid guard removed) → red: `does not report again on a refetch` (1 of 45).
  - mutation: a note moved after the options (the notes loop moved to the end of `option-block`) → red: `stand next in DOM order after the line they affect ...` (1 of 45).
  - mutation: `effect.spoken` dropped (the `.spoken` span removed) → red: `shows the pills, the effect with its spoken form and the reason ...` (1 of 45).
  - mutation: the route's feature renamed (`area.feature` = `decision`) → red: `is decisions/:uid with the decisions feature ...` and 36 more (37 of 45).
  - mutation: the note column at 300 px (`decision-detail.component.css` grid column 18.75rem) → red (gallery): `every note stands in the note column on the row of its line ...`, light and dark.
  - mutation: the success border on the selected block (`option-block.component.css`) → red (gallery): `the selected block has the action border and holds the large Approve ...`, light and dark.
  - mutation: `min-height` deleted from the block (`option-block.component.css`) → red (gallery): `every text of the open decision has the contrast its size needs, and each block, Approve and the back link are at least 44 px`, light and dark.
  - mutation: the list's pending task released at once (`decision-list.component.ts`) → red (gallery): `the back link and the browser Back return to the home view at the scroll position that was left ...`; red in dark mode in the mutated run and in both modes when the pending task was absent altogether during development (the position was clamped to a page that the list had not yet filled).
  - mutation: the list's pending task never held (`decision-list.component.ts`) → red: the three `the list holding the app unstable` tests of `decisions.spec.ts`; and its release on destroy dropped → red: `is stable again when the list is destroyed while its first load is under way` (1 of 35).
  - mutation: `hasNotes` ignores the facts (`decision-view.component.ts`) → red: `reports hasNotes true for a decision whose only note stands on a fact` (1 of 49).
  - mutation: the guide detail drops `state` → red: the four `reports decision-open once for the first ... answer` tests and 2 more (6 of 49). Only the unit spec pins the detail: the gallery's guide step 1 test pins that the event is reported, and the strip marks the step done for any detail.
  - mutation: the title not tied to its address (`this.carried` alone) → red: `shows no title of the first decision over the next one while it loads` (1 of 49).
  - mutation: the failure notice kept across an address change → red: `shows the loading line, not the failure notice of the first address, while the next one loads` (1 of 49).
  - mutation: a `not-found` of an address the view has left sends the reader home → red: `is not sent home by a not-found answer of the address it has left` (1 of 49).
  - mutation: the carried title ignored → red: `shows the back link and the title at once ...`, `shows the title from the history entry ...` and the two failed-load tests (4 of 49).
  - mutation: an address change does not reload → red: `loads the decision the new address names, and shows nothing of the old one meanwhile` and 3 more (4 of 49).
  - mutation: each block its own radio group (`[name]="nameId"`) → red: `puts the blocks in one native radio group ...` (1 of 49).
  - mutation: selecting changes the frame's state version, so the decision loads again → red: `starts at the recommended option ... without a call` and `selects a block on a click anywhere on it ...` (2 of 49).
  - mutation: the view scrolls to the top when an answer comes in (`window.scrollTo(0, 0)` in `read()`) → red (gallery, light and dark): `a change elsewhere reloads the view in place ...`, which now scrolls to 100 px in a 420 px window first.
  - mutation: the opened-decision stack spec (`browser/decision-list.spec.ts`): the `.label` color of `decision-detail.component.css` set to the `line` color → red: `a row opens its decision from the contract's example ...` (light mode; the run stops at the first failure).

- QA stage (QA): tests appended to `web/src/app/decisions/decision-detail.spec.ts` (5 tests: 509 → 514) and `web/components/decision-detail.spec.ts` (4 tests in light and dark: 266 → 274). No new file. Each mutation was applied, observed red and restored from a copy, checked with `cmp` (identical).
  - mutation: the money text bound through `[innerHTML]` (`decision-detail.component.html`) → red: `shows each served text exactly as served: no formatting, no markup read from it, no placeholder filled twice` (1 of 54).
  - mutation: the deadline text upper-cased in the template → red: that test, `draws the panel in order ...` and `draws the due-today clock ...` (3 of 54).
  - mutation: the guide detail takes the carried title (`decision-view.component.ts`) → red: `reports the served title to the guide, not the title the row carried` (1 of 54).
  - mutation: only the first effect drawn (`option-block.component.html`) → red: `draws one line for each effect of an option, in the served order, each with its spoken twin, under one Effect term` (1 of 54).
  - mutation: only the first note of a fact drawn, and separately only the first note of an option → red each time: `stacks several notes of one fact, and of one option, in the served order, each next to the one before` (1 of 54 each).
  - mutation: the decision view does not raise banner 3 on `not-found` (`this.frame.notAvailable()` removed) → red (gallery, light and dark): `a decision that has left the list: the first load answers not-found ...` and `a decision that leaves the list while it is open ...`.
  - mutation: the feature check always true (`shell/app.routes.ts`, restored) → red (gallery, light and dark): `a status without the decisions feature: the decision address opens the home view with banner 3 ...`.
  - mutation: `outline: none` on the rows link's focus-visible (`decision-detail.component.css`) → red (gallery, light and dark): `the back link and the rows link show the focus ring when a key reaches them`.

- Code review stage (CR). It added 4 unit tests (54 → 58 in `decision-detail.spec.ts`) and changed the gallery, stack and fixture tests listed under `### Review Findings`.
  - Method: each mutation was applied, observed red and restored from a copy, checked with `cmp` (identical).
  - Unit lines run `ng test --include=src/app/decisions/decision-detail.spec.ts`. Gallery lines rebuild with `ng build --configuration gallery` and run `components/decision-detail.spec.ts` with `-g`.
  - mutation: `read()` leaves without the destroyed-view check (`decision-view.component.ts`) → red: `raises no banner and moves no one when a not-found answer comes after the reader has left the view` (1 of 58).
  - mutation: `read()` leaves without the latest-load check → red: `is not sent home by a not-found answer that a later load of the same address has overtaken` (1 of 58).
  - mutation: `leave()` without `replaceUrl` → red: `puts the home view in the place of the gone address in the history, so that Back does not lead to it again` (1 of 58).
  - mutation: the radio named by the option name alone (`[attr.aria-labelledby]="nameId"`) → red: `names each radio by the visible words of its block head: its pills, then the option name` (1 of 58).
  - mutation: `decisionAnswers` returns its answers without the final `structuredClone` → red: `decisionAnswers: no two answers share an object ...` (1 of 24, `node --test tools/contract-examples.test.mjs`).
  - mutation: `grid-template-columns` dropped from `:host(.read-only) .block` (`option-block.component.css`) → red (gallery, light and dark): the settled test and both failed tests (6 runs); `.main` stood at 65 px from the block's edge instead of 21.
  - mutation (AC 5): each block its own radio group (`[name]="nameId"`) → red (gallery, light and dark): `the arrow keys move the selection and Approve with it, Tab reaches that Approve, ...`. ArrowDown left `defer` unchecked.
  - mutation (AC 2, the guide strip): the view's `guide.report` call removed → red (gallery, light and dark): `a row opens the view: the address, the title at once, the focus on it, the top of the page and the guide's first step done`. The step stayed `current`.
  - Runs after the last patch, all green:
    - `npm run lint`.
    - `node --test tools/contract-examples.test.mjs`: 24 pass.
    - `npm test`: 518 Vitest and 240 Node tests pass.
    - Gallery: `decision-detail.spec.ts` 48 passed, `decision-list.spec.ts` 54 passed.
    - Stack `cr112` (`ci/stack.sh up`, then down): `browser/decision-list.spec.ts` 8 passed, none skipped.

**Shared surfaces:**
- the catalog roster (`strings.ts`, `ci/catalogs.py dump`);
- the generated `areaRoutes` (`shell.spec.ts` route paths; `generators.test.mjs` pins the generator, not this list);
- the decisions harness routes and the removed stand-in (`components/decision-list.spec.ts`, `ci/tests/web.test.sh`);
- `decision-row`'s navigation call (`decisions.spec.ts` Router spies);
- the `screen.sh` pass text.

Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Story 11.2 is implemented. `#/decisions/:uid` (feature `decisions`) opens `ocu-decision-view`, which loads `getDecision` through `versionedLoad`, shows the carried title at once and reports `decision-open` once per opened address. `ocu-decision-detail` draws the panel (money at risk, deadline, fact rows with `ocu-assumption-note`s, the inert rows link) and the options as `ocu-option-block`s in one native radio group, with Approve in the selected block only for an open decision while changes are not stopped. Settled, failed and changes-stopped looks come from the answer and the frame. The stand-in `zz-decision` route is gone.

**Files changed.**
- `src/OcuDocket/Text/DecisionDetail.cls`: new catalog `decision-detail` (14 keys).
- `web/src/app/decisions/`: new `routes.ts`, `decision-view`, `decision-detail`, `option-block`, `option-order.ts` and the specs; `decision-row` passes the title in navigation state; `decision-list` holds a pending task until its first load settles (Design Note (r)); the harness registers the real route; `gallery/zz-decision.component.{ts,html}` removed.
- `web/src/app/shell/assumption-note.component.*`: new shared component.
- `web/tools/contract-examples.{mjs,d.mts,test.mjs}`: `decisionAnswers` fixtures.
- `web/components/decision-detail.spec.ts` (new), `web/components/decision-list.spec.ts`, `web/browser/decision-list.spec.ts`: gallery and stack specs.
- `ci/tests/web.test.sh`, `ci/install-tier/screen.sh`: stand-in word dropped; pass text of the existing block.

**Footprint extensions** (outside `web/src/**/decision*/**` and `strip/**`): `src/OcuDocket/Text/DecisionDetail.cls`, `web/src/app/shell/assumption-note.component.*`, `web/tools/contract-examples.{mjs,d.mts,test.mjs}`, `web/components/decision-detail.spec.ts`, `web/components/decision-list.spec.ts`, `web/browser/decision-list.spec.ts`, `ci/install-tier/screen.sh`, `ci/tests/web.test.sh`. No contended path, no `contract/**`, no server code, no edit to Epic 4's files.

**Review.** 33 findings from four layers: 6 patched entries (all medium: the title, failure notice and `not-found` of an address the view has left, the list's pending task test, `hasNotes` for a fact-only note, the scroll check of a reload), 4 low patches (gate instead of timer, `history.state` reset, dead branch, mutation lines), none deferred, 17 rejected as theoretical or by design (each with its reason in the triage log).

**Follow-up review recommended: true.** The patches to `decision-view.component.ts` (address-bound title, failure notice and `not-found` handling) were verified by new tests and mutations but not by a second independent review layer; patched counts: medium 6 entries, high 0.

**Verification (after the last patch).** `npm run lint`, `ci/catalogs.py check`, `ci/tests/catalogs.test.sh`: green. `node --test tools/contract-examples.test.mjs`: 24 pass. `npm test`: 509 passed. `npm run gallery`: 266 passed. Slot C: `OcuDocket.Text.DecisionDetail` compiled clean in `SC` (`ocudocket-slot-c`, IRIS 2026.1). Stack `t112`: `browser/decision-list.spec.ts` 8 passed, stack removed. `ci/tests/web.test.sh`: green (30 PASS). Release tree built from the working tree; `ci/install-tier.sh --screen`: all checks passed with the `decision-list` row passing. Mutations: see `## Verification`.

**Residual risks.** Keys and visual measurements are covered by the gallery only. Opening the rows (11.3) and Approve (11.4) are inert behind named seams. The stack spec answers `getDecision` from fixtures, so no real server answer is exercised until Epic 10's server code lands.
