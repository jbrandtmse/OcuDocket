---
title: 'Keep the header from covering a phone''s screen, and guard the press answers'
type: 'bugfix'
created: '2026-12-13'
status: 'done'
baseline_revision: 'c002cdfde79694b067745d246958b08a315f1f34'
baseline_commit: 'c002cdfde79694b067745d246958b08a315f1f34'
review_loop_iteration: 0
followup_review_recommended: false
context: []
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** At 320 by 700 px the sticky app header is 671 px tall (227 px at 375 px), so it covers the home view's rows at every scroll position and a click on the row the guide marks cannot land (DW-652, Epic 19 retro A-1). A 2xx press answer with an empty body comes back from the generated client as `undefined`, and the Approve and Confirm presses read it as `run.value.data`, which throws a TypeError and leaves the progress line standing (DW-683, retro A-2).

**Approach:** Owner ruling U-236, used as given. (1) Below 600 px (`37.5rem`) the header's host is not sticky: it keeps wrapping as today and scrolls with the page; from 600 px up nothing changes. (2) One shape check, `pressAnswer`, after FE-7's `isStatusAnswer`, read by both presses: an answer that is not an envelope with a `data` object is a call with no answer and shows the existing no-answer notice. Red-first for both presses; no measurement (the guard is cheaper).

## Boundaries & Constraints

**Always:** From 600 px wide (and at 1024 and wider) the header is exactly as today: sticky, top 0, same look. Below 600 px it wraps and hides nothing (AD-18, EXPERIENCE "wraps before it hides anything"). The breakpoint is in `rem` (`lint-screen` forbids `px`; the repo's other queries use `rem`). The empty-answer path shows the same view as a call with no answer (`{ kind: 'no-answer' }`: the failure notice with "The decision log shows whether your action was applied." and "Open the decision log"), claims no outcome, marks no figure, reports no applied step to the guide, and sends nothing again. The red of each new press test is observed on today's code before the guard is written. US spellings.

**Never:** Edit a held file: `web/src/app/shell/press-lock.ts` (Epic 33), `status.component.ts`, `status-regions.spec.ts`, `strip/confirm-notice.component.*`, `strip/strip-announce.spec.ts`, `strip/todo-strip.component.html`, `web/browser/decision-list.spec.ts` (Epic 32), `docker-compose.yml`, `.gitignore`. Edit `decision-count.component.html` or `sign-in.component.html` (Story 34.2's). Change the generated transport (`web/tools/gen-api.mjs`), the press deadline, `PRESS_LIMIT_MS` or the notices' words; add a catalog key, a contract field, a second layout or a menu. Touch the Settings press (see Design Notes). Run browser or stack tests on slot B.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Phone width (DW-652) | Signed in, guide on, home view, 320x700 or 375x700 | `ocu-app-header` computed `position` is `static`; its parts end inside the page; with the marked row scrolled into view, the point at its center is inside that row; a click on it opens the decision and step 2 is current | No error expected |
| Breakpoint | Viewport 599 / 600 px wide | 599: `static`; 600: `sticky`, top `0px` | No error expected |
| Wide (unchanged) | 1024x768 | `sticky`; after the window scrolls 400 px the header's top is still 0 | No error expected |
| Empty Approve answer (DW-683) | `approveDecision` resolves `undefined`, `null`, or an envelope with no `data` | Failure notice with the log pointer in the pressed block, no Approve, no progress line, count not marked, `approveDecision` called once, no TypeError | Treated as no answer |
| Empty Confirm answer (DW-683) | `confirmJob` resolves the same three values | Row's `ocu-confirm-notice` with the failure message, the no-answer line and the log link; no "Confirmed" pill; lock released; `confirmJob` called once | Treated as no answer |
| Answer with data | A real `PressAnswer` envelope | Unchanged (applied / failed paths) | Existing |

</intent-contract>

## Code Map

- `web/src/app/shell/app-header.component.css` -- `:host` (L2-9) is the sticky box (`position: sticky; top: 0; z-index: 1`). `.bar` already wraps (`flex-wrap: wrap`; `.bar.wrapped` pads the last line). NOT held. Existing queries to follow: `job-row.component.css:69` `@media (width < 48rem)`, `log-entry.component.css:13`.
- `web/src/app/shell/app-header.component.ts` -- class doc comment L10-14 ends "It stays at the top of the window." The `wrapped` measure (ResizeObserver) is unaffected.
- `web/src/styles/print.css:54-57` -- print already sets the header `position: static !important`; unaffected.
- `web/src/app/log/log-entry.component.css:9-10` -- `scroll-margin-top` sized for the sticky header; below 600 px it only leaves a small gap above a scrolled-to entry. Left as is.
- `web/src/app/shell/session.ts` -- FE-7, the sibling: `isStatusAnswer` (L63-67: non-null object, `data` a non-null object) guards `readStatus` (L151). Its red-first test: `session.spec.ts:446` (loops `undefined`, `null`, `{}`, `{ stateVersion }`).
- `web/src/app/decisions/approve-press.ts` -- exports `refused` (L32) and `stopped` (L37), already imported by `confirm-press.ts` and `settings-press.ts`. `send` L108-155: `run.value.data` at L126; the no-answer view is `this.show(uid, option.id, epoch, { kind: 'no-answer' })` (as `failed`, L180). Class doc L41-51.
- `web/src/app/strip/confirm-press.ts` -- imports `refused, stopped` from approve-press (L5). `send` L96-135: `run.value.data` at L115; no-answer view `this.show(uid, index, epoch, { kind: 'no-answer' })` (L147). Class doc L33-44.
- `web/src/app/shell/press-lock.ts` -- HELD (Epic 33), read only: `PressRun<T>` `answered` carries the call's resolved value as is.
- `web/tools/gen-api.mjs:240` -- the generated client returns `undefined` for an empty body (`text === '' ? undefined : JSON.parse(text)`); a `null` body parses to `null`. Unchanged.
- `web/src/app/decisions/decision-detail-approve.spec.ts` -- `describe('no answer')` L563: rejection cases through `api.approveDecision.mockImplementation`, `open`, `pressApprove`, `agree`, `settleAll`, `blocks`, `one`, `words`, `approveButtons`, `progressOf`, `ChangedFigures.count()`.
- `web/src/app/strip/strip-confirm.spec.ts` -- `describe('no answer')` L462: `confirmHeld()` then `held.reject(...)`; helpers `jobRow`, `one`, `words`, `sideOf`, `tones`, `confirmButtons`, `stubs.confirmJob`, `guideRecord(appliedStep)`, `PressLock.busy()`.
- `web/browser/guide-part1.spec.ts` -- stack spec (needs a stack up with `--env 'OCUDOCKET_STEPS=1 2a'`, `OCD_SCREEN_STACK`, `OCD_SCREEN_RESET_DIR`, `OCD_SCREEN_URL`, `OCD_SCREEN_USER`, `OCD_SCREEN_PASSWORD`). `test.describe('at 1024 by 768')` L66; `for (const width of [320, 375])` L159 with `viewport { width, height: 700 }`; the DW-346 step-2 test (L181-195) opens the decision by its address because "at 320 px the sticky header covers the row" (L185 comment). File header comment L9-24.
- `web/browser/guide-route.ts` -- `openMarked(page)` (L365): the marked `ocu-decision-row`'s `button.row` click, waits for the decision view with the served title; `openHome`, `NAMED`, `PILL`, `expectStepTwoLine`, `partSteps`.
- `web/components/frame.spec.ts` -- gallery frame harness (no stack); `for (const scheme ...)` L74; header at 1024 sticky (L98-108); "the header wraps at 600 wide / text at 200%" (L177-199). Helpers `open`, `ready`, `style`, `box`.
- `web/components/decision-detail.spec.ts` (DW-337, 320-767 px sweep) and `web/components/guide-part1.spec.ts` (DW-346, 320/375) -- gallery regression for narrow widths.
- `web/browser/frame.spec.ts` (stack; header sticky at 1024, L117-) and `web/browser/guide-part1-nothing-open.spec.ts` (stack; 320x700 fit, L79) -- shared-surface stack regression.

## Tasks & Acceptance

**Execution:**
1. `web/src/app/decisions/decision-detail-approve.spec.ts` -- in `describe('no answer')`, add one `it` per empty value (`undefined`, `null`, `{ asOf: '2026-12-11', stateVersion: '1-1' }`), named for DW-683: `api.approveDecision` resolves the value; open, press, agree, settle; then the same assertions as the rejection cases (notice in the pressed block's `.actions` with `shell.failure.message`, `shell.failure.no-answer` and the `#/log` link; no Approve; no progress line; `ChangedFigures.count()` false; `approveDecision` called once). -- DW-683 red-first pin for Approve.
2. `web/src/app/strip/strip-confirm.spec.ts` -- in `describe('no answer')`, the same three values through `confirmHeld()` + `held.resolve(value as never)`: the row's `ocu-confirm-notice` holds `shell.failure.message`, `shell.failure.no-answer` and the `open-log` link; no side pill, no warning or "Confirmed" tone; no Confirm button; `confirmJob` once; no applied guide record; `PressLock.busy()` false. -- DW-683 red-first pin for Confirm.
3. Run both spec files on today's code (Verification 1) and record the red under Verification as `red-first:` (which assertions, and the TypeError / unhandled rejection vitest reports).
4. `web/src/app/decisions/approve-press.ts` -- add, beside `refused` and `stopped`, `export function pressAnswer(answer: unknown): PressAnswer | null` (null unless `answer` is a non-null object whose `data` is a non-null object; then that `data`), extending FE-7's `isStatusAnswer` shape check. In `send`, replace L126 with `const answer = pressAnswer(run.value); if (answer === null) { this.show(uid, option.id, epoch, { kind: 'no-answer' }); return; }`. Add to the class doc: an answer with no press answer in it (an empty 2xx body) is a call with no answer. -- DW-683 guard.
5. `web/src/app/strip/confirm-press.ts` -- import `pressAnswer` with `refused, stopped`; replace L115 the same way with `this.show(uid, index, epoch, { kind: 'no-answer' })`; same doc sentence. -- DW-683 guard, one helper for both presses.
6. `web/src/app/shell/app-header.component.css` -- add after `:host`: `@media (width < 37.5rem) { :host { position: static; } }` with a one-line contract comment (below 600 px the header wraps and scrolls with the page, U-236). `app-header.component.ts` -- doc comment: "It stays at the top of the window from 600 px wide; in a narrower window it scrolls with the page." -- DW-652 fix.
7. `web/components/frame.spec.ts` -- one gallery test (in the scheme loop, beside the wrap tests): at 320, 375 and 599 px wide `ocu-app-header` `position` is `static`; at 600, 1023 and 1024 it is `sticky` with `top` `0px`. -- pins the breakpoint without a stack.
8. `web/browser/guide-part1.spec.ts` -- (a) in the 320/375 loop add a test "the header scrolls with the page and the marked row opens by a click (DW-652)": `openHome`; one `PILL`; header `position` `static`; every header part's right edge ≤ the width and no sideways scroll; scroll the marked row (`ocu-decision-row` that has the guide pill) into view; `document.elementFromPoint` at the center of its `button.row` is inside that button; `openMarked(page)`; step 2 is current; no problems. Log one line `header height at <w>: <h> px`. (b) In the existing DW-346 step-2 test, open the decision with `openMarked(page)` in place of the hash navigation, and drop the L185 comment. (c) Add `for (const [w, h] of [[600, 700], [768, 1024]])` describe and a test in `at 1024 by 768`: header `sticky`; the page is taller than the window by at least 400 px (guard against a vacuous pass); after `window.scrollTo(0, 400)` the header's top is 0; log the header height. (d) Update the file header comment to name the DW-652 checks. -- AC 1 browser test (Rule 3).
9. Record under Verification: header heights at 320, 375, 600, 768 and 1024 (from the log lines), and the gallery and stack mutations below.

**Acceptance Criteria:**
- DW-652: Given a signed-in home view with the guide on at 320x700 and at 375x700, when the page is scrolled to the row the guide marks, then the header is not sticky, nothing in it ends past the page's width, the point at the row's center is the row, and a click on it opens the marked decision with step 2 current.
- Given a window 600 px wide or wider (600x700, 768x1024, 1024x768), when the page scrolls, then the header is sticky at top 0 as today, and the gallery's existing 1024 header and 600 px wrap tests stay green.
- DW-683: Given an Approve or a Confirm whose call resolves with an empty 2xx answer (`undefined`), `null`, or an envelope without `data`, when the answer is read, then the no-answer failure notice with "Open the decision log" shows where the button was, no outcome is claimed, nothing is sent again, and no TypeError is raised; and the same tests were red on the code before tasks 4 and 5.
- Given a press answer with `data`, when it is read, then every existing Approve and Confirm spec stays green.

- [x] [Review] DW-699: below 600 px the header does not wrap its left group, so the page's `overflow-wrap: anywhere` squeezes the as-of readout to about one character per line (671 px tall at 320, 227 at 375) -- `web/src/app/shell/app-header.component.css` -- inside the existing `@media (width < 37.5rem)` rule, let the header's groups wrap (for example `flex-wrap: wrap` on `.group`) so the readout keeps whole words and the header is short at 320 and 375; measure the height at 320, 375, 600, 768 and 1024 on a throwaway stack and record it (nothing may change at 600 px and wider); add a check to the existing narrow-width browser test in `web/browser/guide-part1.spec.ts` that the as-of readout is not broken mid-word (or the header is under a stated height, from the measurement) at 320x700 and 375x700, with a recorded mutation.

### Review Findings

Code review 2026-12-13 (full; layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 26 raw findings, 8 entries after grouping, 5 rejected.

- [x] [Review][Patch] The stack scroll checks read their result in a separate step from the scroll and never assert that the scroll held (MED, fix-risk low, in-story). `ScrollKeeper.place` can `scrollTo(0, 0)` after `openHome` returns, and a short page clamps `scrollBy`; either can make the 375 center-point check or `stickyAtTop`'s top read pass with no scroll, or fail falsely. Fix: scroll and read in one `evaluate`, assert the row's center is at 100 px and `{ y: 400, top: 0 }`, poll the page-height guard [web/browser/guide-part1.spec.ts:29-39, 250-260]
- [x] [Review][Patch] The DW-683 empty-answer tests copy the `no answer` loop body instead of joining its table (Rule 2; MED, fix-risk low, in-story). The Approve copy dropped the sibling's "Try again" check and neither checks `GUIDE_EVENT.approveApplied`. Fix: the empty answers become rows of the existing `cases` tables; the Approve body also checks the guide hears no applied Approve [web/src/app/decisions/decision-detail-approve.spec.ts:563-617; web/src/app/strip/strip-confirm.spec.ts:462-516]
- [x] [Review][Patch] Test header comments: the DW-652/DW-683 text sits on one 343-character line, "it makes no Approve" no longer says the Approve it presses is answered by a route, and `components/frame.spec.ts`' header does not name the new position test (Rule 14; LOW) [web/browser/guide-part1.spec.ts:13-26; web/components/frame.spec.ts:10-15]
- [x] [Review][Patch] Mutation record gaps (Rule 19; LOW): AC 4 has no `mutation:` line, and the `data: null` cases were never seen red [spec ## Verification]
- [x] [Review][Defer] Below 600 px the header is 671 px tall at 320 px because `.group` does not wrap and `body`'s `overflow-wrap: anywhere` lets the as-of readout shrink to one character per line (MED, fix-risk med) [web/src/app/shell/app-header.component.css:35-39] — deferred: outside this story's ACs (Design Notes: "Its own height is not in scope"; Epic 34 takes no extra scope) — DW-699, escalated, owner burndown
- [x] [Review][Defer] The Settings press reads `run.value.data` unguarded [web/src/app/settings/settings-press.ts:73] — deferred: DW-698 (escalated); occurrence appended
- [x] [Review][Defer] Below 600 px the decision log's `scroll-margin-top` and two comments still assume a sticky header (LOW, out of footprint) [web/src/app/log/log-entry.component.css:9-10; web/src/app/log/decision-log.component.ts:29] — deferred: DW-700, wontfix-accepted
- [x] [Review][Defer] `DESIGN.md` L885 (`app-header` row: "it stays in place while the page scrolls") has no U-236 exception; the Design Notes pointed at L775 (LOW) [_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/DESIGN.md:885] — deferred: DW-701, routed to this story for the lead's planning change

**Rejected:**
- `low` blind: the 1024 tests rebuild `openMarked` and `expectStepTwoLine` inline, and `Fact`/`Served` duplicate `Detail` - lines this story did not change (pre-existing); not this change's defect.
- `low` edge: `pressAnswer` accepts `data: {}` or an array - decided in-stage in Design Notes (the envelope's `data` object only, as FE-7 checks); the contract types the body; a wider check adds guards for an unreachable state.
- `low` edge: the route glob could miss the Approve URL and let a real Approve through - the URL is the contract's path through the generated client; `sent === 1` fails the run on a miss, and only the throwaway stack is at risk.
- `false` edge: the `rem` breakpoint moves with the browser's default text size - Design Notes chose this on purpose (it moves up with the text, the safe direction).
- `false` verification-gap: `PressLock.busy()` false cannot be failed by this diff - it pins the matrix row's "lock released" and fails if the release moves; it is not structurally unfalsifiable.

Code review 2026-12-13 (rework re-review, iteration 1; full; layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; diff `c002cdfd` to the working tree). 23 raw findings: 17 low, 6 false; 6 entries after grouping, all LOW and all patched; 13 rejected. Checklist: DW-699 confirmed fixed (Verification, "Code review, rework re-review").

- [x] [Review][Patch] The test file's header comment was not reflowed as the rework's triage log says: lines 19, 21 and 24 ran 151 to 159 characters against 110 to 132 (LOW, fix-risk low, in-story) [web/browser/guide-part1.spec.ts:16-27]
- [x] [Review][Patch] The new 320/375 and 600+ checks were credited to DW-652 only; the header comment now names DW-699 for the height ceiling, the whole words and the `nowrap` check (LOW, fix-risk low, in-story) [web/browser/guide-part1.spec.ts:19-21]
- [x] [Review][Patch] The words check's selector `ocu-app-header .readout` also matches the readout of `ocu-demo-reset-info`, so `toBeVisible()` is a strict-mode error on a demo stack; narrowed to `ocu-app-header .group.start .readout` in its three places (LOW, fix-risk low, in-story) [web/browser/guide-part1.spec.ts:267,271,280]
- [x] [Review][Patch] The CSS comment's reason ("stuck, it would cover most of a phone's screen") no longer holds at 183 px; it now says what the rule does, in EXPERIENCE L102's words (LOW, fix-risk low, in-story) [web/src/app/shell/app-header.component.css:11-12]
- [x] [Review][Patch] No test that runs on pull requests pinned the new rule or its 599/600 edge (only the push-time install tier did): the gallery breakpoint table now expects both groups `wrap` at 320, 375 and 599 and `nowrap` at 600, 1023 and 1024, and the file's header names it (LOW, fix-risk low, footprint extension the story already holds) [web/components/frame.spec.ts:11-16,207-226]
- [x] [Review][Patch] The `mutation:` DW-699 (CSS) line came from the test's earlier form (with the height ceiling first, a 227 px header cannot go red on the words check); re-run on the final test and the line corrected (Rule 19 LOW) [spec ## Verification]

**Rejected (re-review):**
- `false` edge, acceptance: the height and right-edge checks run before the readout is awaited - rows render only when `frame.phase()` is `ready` (`root.component.html:31`), `Frame.accept()` sets `ready` only once `session.status()`, the readout's source, is filled (`frame.ts:61`, `accept`), and `openHome` waits for a row.
- `false` edge, verification-gap, acceptance, blind: the `## Auto Run Result` now covers only the rework pass - Rule 14: "A rework pass's `## Auto Run Result` covers only that pass"; the story's earlier record stays under Verification and Review Findings.
- `low` edge: an as-of text longer than the default could wrap at 320 and pass the 200 px ceiling - every stack installs the owner-fixed default date; deriving the ceiling from line counts adds logic for a date no stack has.
- `low` edge, acceptance, blind: the demo header below 600 px has no test - measured here on the gallery frame harness with `sign-in.json` in the demo form: from 320 to 599 px no word of either readout is drawn on two lines, nothing ends past the page and nothing scrolls sideways; the header is static, 249 px at 320 and 340, 185 px from 360 to 540, 119 px at 599; a demo-stack test is more than a direct correction; the end group's divider can stand at a line end (cosmetic, as the start group's, already seen).
- `low` blind: walk every text node of the header, not only the as-of readout - beyond the item, which names the as-of readout; the height ceiling catches a squeezed group.
- `low` blind: the query's `.group` override sits above the base `.group` rule - it holds because the base rule sets no `flex-wrap`, and the gallery table now goes red on a pull request if one is added (mutation recorded).
- `low` acceptance, blind: the Approach, Design Notes L158 and the round-1 `[Defer]` row still call DW-699 out of scope, and the ledger shows DW-699 open - the fix edits the spec under review (the lead's text), and closing DW-699 is the lead's adjudication; noted for the lead.
- `low` blind: commit `2d21bb02` (between `ac61e443` and `c002cdfd`) is outside the rework range - read for context: the first review's test patches and QA's empty-answer stack test, no HIGH; the cycle log's `dev_complete` fields are the lead's.

## Spec Change Log

- 2026-12-13 (lead, after re-review 1): DW-699 was taken into this story by the lead's ruling (rework iteration 1) and is fixed: below 600 px both header groups wrap (183 px at 320 and 375). Where the Approach, the Design Notes or the round-1 `[Defer]` row call DW-699 out of scope, read them as superseded by this entry.


- 2026-12-13 (lead): rework iteration 1 of 3, trigger med_first_review: DW-699 (the header's left group does not wrap below 600 px). Lead ruling (decide): the AC and owner ruling U-236 say the header wraps; one CSS rule inside the existing query, in-story.


## Review Triage Log

### 2026-12-13 - Review pass
- verdicts: 20 findings - high 0, medium 1, low 14, false 5, maybe-false 0 (patch 3, reject 17)
- findings:
  - `[low]` `[reject]` blind: `settings-press.ts:73` reads `run.value.data` unguarded - the Settings press is outside the AC and the Never list (DW-698 filed); listed under Design Notes "Seen, not in scope".
  - `[low]` `[reject]` blind and edge: `pressAnswer` accepts `data: {}` or an array - the spec decided in-stage that the check is the envelope's `data` object only, as FE-7 checks its envelope; the contract types the body; a wider check is spec-bound.
  - `[low]` `[reject]` blind and edge: `log-entry.component.css` `scroll-margin-top` still sized for a sticky header below 600 px - cosmetic gap, recorded in Design Notes as left as is.
  - `[low]` `[reject]` blind and edge: `stickyAtTop` needs a page 400 px taller than the window - the assertion is the deliberate guard against a vacuous pass and passed on the stack; sub-pixel `top` is not seen (exact 0 under sticky).
  - `[low]` `[reject]` blind: the hash-address route to the marked decision is no longer exercised at 320 px - the DW-346 test opens the row by click now, as the AC wants; the address route is exercised elsewhere.
  - `[low]` `[reject]` blind: no 601 px case or `z-index` check in the static state - 599 and 600 pin the edge; z-index unchanged and unasserted before.
  - `[low]` `[reject]` blind: header breakpoint hard-coded in one CSS file - the spec's design note chose the literal `37.5rem`; the gallery test pins it.
  - `[false]` `[reject]` blind: browser/frame.spec.ts failures on a guide-steps stack are an unresolved coupling - re-run on a default stack: 9 passed (stack steps, not the change); not this story's.
  - `[low]` `[reject]` blind: duplicate or weaker click test at 320 - both stack tests run green; distinct claims.
  - `[false]` `[reject]` edge: Confirm press needs an `effect` array check - not reachable for a typed envelope; same ruling as `data: {}`.
  - `[false]` `[reject]` edge: partial `data` in Confirm calls `answered(undefined)` - same ruling as `data: {}`.
  - `[low]` `[reject]` edge: smooth scroll or fractional top - the test polls `scrollY` to 400 and the sticky top is exactly 0; passed.
  - `[low]` `[reject]` edge: Settings press unguarded (claim, low confidence) - as the first row.
  - `[low]` `[reject]` edge: scroll-margin gap below 600 px (claim) - as the third row.
  - `[medium]` `[patch]` verification-gap: at 375 the center-point check could not fail under the sticky mutation - patched: the marked row's center is scrolled to 100 px below the window's top; the mutation is red at 320 and 375 (recorded).
  - `[low]` `[patch]` verification-gap: no `mutation:` line for `stickyAtTop` at 600, 768 and 1024 - patched: mutation run at 768 and 600, red, recorded.
  - `[low]` `[patch]` verification-gap: no `{ data: null }` case - patched: a fourth input in both press specs (green); the finding's "survives mutation" claim is an equivalent mutant (recorded), so the case pins behavior, not the conjunct.
  - `[false]` `[reject]` verification-gap: `ChangedFigures.count()` `toBe(false)` does not discriminate - other assertions in the same tests do (the notice, no button, no progress line); the count assertion states the AC's "marks no figure".
  - `[false]` `[reject]` intent-alignment: descriptive only; reading H2 and P1/P4 implemented; `pressAnswer` sits in `approve-press.ts` beside `refused` and `stopped` by the spec's design (placement, not behavior, differs from P2).
  - `[low]` `[reject]` intent-alignment: Approve spec does not assert `PressLock.busy()` or an applied guide step - the Approve press has no such record on this path; progress line and notice asserted.

### 2026-12-13 - Review pass (rework iteration 1, DW-699)
- verdicts: 17 findings - high 0, medium 3, low 14, false 0, maybe-false 0 (patch 10, reject 7)
- findings:
  - `[low]` `[reject]` blind: the start group's divider stays alone at the end of the brand's line when the readout wraps - a 1 px decorative hairline, seen on a 375 px screenshot as faint; hiding it changes the look at widths where the readout still fits beside the brand; recorded under Verification "Seen, not changed".
  - `[medium]` `[patch]` blind: no assertion behind the header height - the test now expects the header under 200 px (measured 183 px); red at 320 (671) and 375 (227) under the nowrap mutation.
  - `[low]` `[patch]` blind: fragility of the word check and the 320 mutation not attributed to the words check - wait for the readout added, text read with `innerText`; the words check run alone is red at 320 and 375 (recorded); the hyphen-token claim is moot (no hyphen in the readout).
  - `[low]` `[patch]` blind: header comment reflowed unevenly and spec bookkeeping - the header comment is reflowed to one width and names the new checks; `review_loop_iteration` stays 0 (no bad_spec loopback); the `app-header.component.ts` doc comment is outside this pass's two files and still true ("one row that wraps").
  - `[low]` `[patch]` edge: `createTreeWalker(null)` when the readout is absent - `toBeVisible()` before the evaluate.
  - `[medium]` `[patch]` edge: only word breaks asserted - the height ceiling above.
  - `[low]` `[patch]` edge: the hidden dataset span's text counts as readout text - the text now comes from `innerText`, which leaves out `display: none`.
  - `[low]` `[reject]` edge: divider orphaned at a line end - as the first row.
  - `[low]` `[reject]` edge: below 320 px or at larger text zoom a long word could still break - 320 px is the narrowest width the product designs for (AD-18); a wider net adds a test for a width no screen of the product's range has.
  - `[low]` `[reject]` edge: the `wrapped` signal against a taller start group - `.bar.wrapped` only adds bottom padding, the measured heights (183 px) and the screenshot show no defect.
  - `[low]` `[reject]` edge (claim): the recorded heights are not asserted - the ceiling (< 200) and the `nowrap` check now assert the figures that matter; the exact numbers stay a measurement.
  - `[medium]` `[patch]` verification-gap: nothing pins "no change at 600 px and wider" - `stickyAtTop` expects both groups `nowrap`; red at 600, 768 and 1024 under the `wrap` mutation (recorded).
  - `[low]` `[patch]` verification-gap: the readout is read without waiting for it - as the edge row; `toBeVisible()` added.
  - `[low]` `[patch]` verification-gap: the 320 red of the recorded mutation was attributed to the header height, not the words check - recorded again in final form with the words check alone red at 320 and 375.
  - `[low]` `[patch]` verification-gap (other): one header comment line about 170 characters - reflowed.
  - `[low]` `[reject]` verification-gap (other): the demo-reset line in the end group is unobserved at 320 and 375 - the sideways-scroll and right-edge checks cover every header part, and the demo line is only present in demo mode.
  - `[low]` `[reject]` intent-alignment: descriptive; the divergences it names (no height assertion, no 600 px check, weak 320 attribution) are the rows above, patched.

## Design Notes

**Breakpoint: below 600 px, written `@media (width < 37.5rem)`.** Basis: the owner's "about 600 px" (U-236); 600 is the usual phone/tablet boundary (the "compact" window class ends there), so every phone held upright (up to about 430 px CSS wide) is below it and a small tablet held upright keeps today's header. `rem` because `lint-screen` forbids `px` and the other queries use `rem`; at the default 16 px text size it is 600 px, and with a larger browser text setting it moves up with the text, the safe direction (the header grows with the text).

**600 to 1023 px: left exactly as today** (sticky, wrapping). The header's heights there are recorded, not changed (task 9); nothing gets worse because no rule applies at those widths. Below 600 px the header still takes its full height at the top of the page (671 px at 320 px, measured by Story 19.1's review); it now scrolls away, which is ruling (a). Its own height is not in scope.

**Press guard.** Sibling extended (Rule 2): FE-7's `isStatusAnswer` / `readStatus` in `session.ts`. One exported helper in `approve-press.ts` beside `refused` and `stopped`, which `confirm-press.ts` already imports from there: smaller than two copies. The empty answer takes the existing `no-answer` view, so the notice, its words and the "Try again" read are unchanged (AD-15: no new text). Decided in-stage: the check is the envelope's `data` object only, as FE-7 checks its envelope; a `data` object of the wrong shape is outside the AC (the contract types it). No measurement of whether a press can meet an empty body (U-236: only if cheaper than the guard; a measurement needs a reset timed into a press on a stack, the guard is about 15 lines; inference).

**Decided in-stage:** the breakpoint test lives in the gallery (no stack, deterministic) and the click test on the stack (the real marked row, Rule 3); the DW-346 step-2 test now opens the row by a click, because its comment's claim becomes false with this fix (Rule 14); new tests sit in the existing spec files beside their siblings, not in new files (the stack spec's setup of steps and reset would otherwise be copied).

**Needs planning change (for the lead):** `EXPERIENCE.md` L102 (Frame row) and L361 (`app-header` row) say the header stays at the top of the window on every view; add "below about 600 px wide it wraps and scrolls with the page (U-236)". `DESIGN.md` L775 ("Narrower than 1024") may carry the same clause. The epic context already states the change.

**Governing ADs:** AD-18 (one designed layout at 1024 and wider; narrower, the page wraps: the change applies only below 600 px), AD-14 (the envelope with `data`; the screen calls only through the generated client, unchanged), AD-10 and the Conventions row "Step 2a calls and the press deadline" (tags AD-7, AD-10, AD-14, AD-28: every press through `PressLock.run`, 65 s, never re-sent; unchanged, `press-lock.ts` held and not edited), AD-15 (no new sentence), AD-22 (tier 1 component specs, the gallery, a browser test on a running stack). No AC contradicts an AD. F-13: U-236 checked against the spine and the held paths; no conflict.

**Integration ACs (Rule 1/2):** no new service or module; `pressAnswer` is a shared helper whose consumers are in this story: `ApprovePress.send` and `ConfirmPress.send`, observed through the opened decision's block and the strip's job row (matrix rows "Empty Approve answer", "Empty Confirm answer"). Consumes: FE-7's pattern (`session.ts`), `PressLock.run` (Story 16.3 / DW-370), the generated client. Consumed-by: none beyond the two presses.

**Ledger inbox:** DW-652 is addressed by tasks 6-8 and AC 1-2. DW-683 is addressed by tasks 1-5 and AC 3-4. Neither is declined.

**Footprint:** in the story's footprint: `app-header.component.{css,ts}`, `approve-press.ts`, `confirm-press.ts`, their component specs. Footprint extensions (not held, not contended): `web/browser/guide-part1.spec.ts` (Epic 19, merged), `web/components/frame.spec.ts` (Story 1.8). No `contract/`, `src/OcuDocket/` or ObjectScript change.

**Seen, not in scope:** `web/src/app/settings/settings-press.ts:73` reads `run.value.data` with no guard, the same empty-2xx TypeError for a minimum-days change (the AC names Approve and Confirm); `pressAnswer` would serve it with the same two lines. `web/src/app/log/log-entry.component.css:10` sizes `scroll-margin-top` for a sticky header; below 600 px it leaves a gap of one header height above a scrolled-to entry (cosmetic).

## Verification

**Setup:** `SCRATCH` is the stage's session scratchpad; files there start with `e34-`. Every `ci/` call runs with `TMPDIR="$SCRATCH" OCD_STACK_ROOT="$SCRATCH"`. One stack for this worktree at a time: `docker compose ls -a | grep ocd-epic-34` prints nothing before `up`; if `up` refuses at its cap, that one call runs with `OCD_STACK_CAP=8`. Every command is its own foreground call with `timeout: 600000`; a call moved to the background is waited for, never started twice. Stack specs run from `web/` with `OCD_SCREEN_STACK=e343 OCD_SCREEN_RESET_DIR=<dir= printed by up> OCD_SCREEN_URL=http://127.0.0.1:<port= printed by up>/ocudocket/ OCD_SCREEN_USER=sam OCD_SCREEN_PASSWORD=<the local stack's password, as ci/install-tier/settings.sh L32 sets it; never printed>` (the form `ci/install-tier/settings.sh` L46 uses).

**Commands:**
1. (loop) Red-first, tasks 1-2 only: `cd web && npx ng test --watch=false --include='src/app/decisions/decision-detail-approve.spec.ts' --include='src/app/strip/strip-confirm.spec.ts' > "$SCRATCH/e34-u-red.log" 2>&1; echo rc=$?` -- expected: rc≠0, red only in the six new tests.
2. (loop) After tasks 4-5: `cd web && npx ng test --watch=false --include='src/app/decisions/**/*.spec.ts' --include='src/app/strip/**/*.spec.ts' --include='src/app/shell/session.spec.ts' --include='src/app/shell/shell.spec.ts' --include='src/app/shell/frame.spec.ts' --include='src/app/shell/status-regions-views.spec.ts' --include='src/app/log/shell-parts.spec.ts' --include='src/app/log/settled-decision.spec.ts' --include='src/app/settings/settings-panel.spec.ts' --include='src/app/guide/part1-integration.spec.ts' --include='src/app/guide/part1-reset.spec.ts' > "$SCRATCH/e34-u-shared.log" 2>&1; echo rc=$?` -- expected: rc=0, no unhandled error.
3. (loop) `cd web && npm run lint > "$SCRATCH/e34-lint.log" 2>&1; echo rc=$?` -- expected: rc=0 (no `px` in the new rule).
4. (loop) Gallery build: `cd web && node tools/generate.mjs && npx ng build --configuration gallery > "$SCRATCH/e34-gal-build.log" 2>&1; echo rc=$?` -- expected: rc=0. Then `cd web && npx playwright test --config playwright.gallery.config.ts components/frame.spec.ts components/decision-detail.spec.ts components/guide-part1.spec.ts > "$SCRATCH/e34-gal.log" 2>&1; echo rc=$?` -- expected: rc=0.
5. (loop) `bash ci/stack.sh up --name e343 --env 'OCUDOCKET_STEPS=1 2a' > "$SCRATCH/e34-up.log" 2>&1; echo rc=$?` -- expected: rc=0, `dir=` and `url=` printed.
6. (loop) `cd web && <env above> npx playwright test browser/guide-part1.spec.ts > "$SCRATCH/e34-b-part1.log" 2>&1; echo rc=$?` -- expected: rc=0, none skipped; the header-height lines printed.
7. (loop) Same env: `npx playwright test browser/frame.spec.ts` -- rc=0, none skipped. Then `browser/guide-part1-nothing-open.spec.ts` -- rc=0. Then `browser/guide-route-clean.spec.ts` (clicks the marked row at 1024) -- rc=0. One call each.
8. (loop) `bash ci/stack.sh down --name e343`; `docker compose ls -a | grep ocd-epic-34` -- expected: nothing listed.
9. (once) `cd web && npx ng test --watch=false > "$SCRATCH/e34-u-all.log" 2>&1; echo rc=$?` -- rc=0. `cd web && node --test tools/ > "$SCRATCH/e34-tools.log" 2>&1; echo rc=$?` -- rc=0. `bash ci/static-checks.sh > "$SCRATCH/e34-static.log" 2>&1; echo rc=$?` -- rc=0.

**Mutations to record (Rule 19; restore with `git checkout -- <file>` or `cp`, then `git status --short` and `git diff --stat` unchanged):**
- AC 3 (Approve): the guard in `ApprovePress.send` removed (back to `run.value.data`) → the three Approve DW-683 tests red.
- AC 3 (Confirm): the same in `ConfirmPress.send` → the three Confirm DW-683 tests red.
- AC 1/2 (breakpoint, gallery): the `@media` rule removed, gallery rebuilt → the new gallery test red at 320/375/599; `37.5rem` changed to `48rem` → red at 600.
- AC 1 (stack, at runtime, as the stack serves a built copy): `page.addStyleTag({ content: 'ocu-app-header { position: sticky !important; }' })` before the check in a scratch copy of the new 320 test → red on `static` and on the row's center point.

**Shared surfaces:** the header's computed `position` and height (asserted by `components/frame.spec.ts`, `browser/frame.spec.ts`, held `browser/decision-list.spec.ts` at 1024 only, `print.css`); the presses' views and `PressLock` state (asserted by `decision-detail-approve.spec.ts`, `strip-confirm.spec.ts`, both `press-deadline.spec.ts`, `approve-notice-pack-list.spec.ts`, `pack-list-hand-off.spec.ts`, `decision-detail-view.spec.ts`, `strip-reading.spec.ts`, `status-regions-views.spec.ts`, `settled-decision.spec.ts`, `settings-panel.spec.ts`, `guide/part1-integration.spec.ts`). Every test added or changed passes on a fresh environment, in either order. Stack checks run only on the throwaway stack `e343`, never on slot B.

**Results (2026-12-13, Story 34.3 dev stage):**

- `red-first:` the six new DW-683 tests (three Approve in `decision-detail-approve.spec.ts`, three Confirm in `strip-confirm.spec.ts`) were run on today's code before the guard: rc=1, `6 failed | 98 passed (104)`, and vitest reported six Unhandled Rejections, `TypeError: Cannot read properties of undefined (reading 'data')` and `... of null (reading 'data')` in the Approve and Confirm presses, and `... of undefined (reading 'moved')` / `(reading 'outcome')` for the envelope with no `data`. After tasks 4-5 the shared set (Command 2) passed: 23 files, 486 tests, rc=0.
- `red-first:` the gallery breakpoint test (task 7) was first run against a gallery built without the `@media` rule: red at 320, 375 and 599 (static expected, sticky found), green at 600, 1023 and 1024, in light and dark.
- `mutation:` AC 3 Approve: the guard in `ApprovePress.send` replaced by `run.value.data` -> the three Approve DW-683 tests red (`3 failed | 101 passed`); restored with `cp`; `git status --short` and `git diff --stat` unchanged.
- `mutation:` AC 3 Confirm: the same in `ConfirmPress.send` -> the three Confirm DW-683 tests red (`3 failed | 101 passed`); restored with `cp`; both outputs unchanged.
- `mutation:` AC 1/2 gallery: the `@media` rule removed and the gallery rebuilt -> red at 320, 375, 599 (6 of 12 across the two schemes); `37.5rem` changed to `48rem` and the gallery rebuilt -> red at 600 only (2 of 12); restored with `cp`; both outputs unchanged; the gallery rebuilt on the real rule: `components/frame.spec.ts`, `decision-detail.spec.ts`, `guide-part1.spec.ts`, 171 passed.
- `mutation:` AC 1 stack: `page.addStyleTag({ content: 'ocu-app-header { position: sticky !important; }' })` before the checks of the 320 test -> red on `position` (expected `static`, received `sticky`); with that one `toHaveCSS` line also removed -> red on the row's center point (`covered` true: the header is what is at the point); restored with `cp`; both outputs unchanged.
- `mutation:` AC 1 stack, final form (review pass; the row's center is scrolled to 100 px below the window's top, where a stuck header would be): `ocu-app-header { position: sticky !important; }` added in place of the `position` assertion -> red on "the point at the center of the marked row is the row" at 320 and at 375; restored with `cp`; `git diff --stat` unchanged. (With the earlier `scrollIntoView` forms the check stayed green at 375 under this mutation; the row's center then sat below the 227 px header.)
- `mutation:` AC 2 stack: `ocu-app-header { position: static !important; }` added at the start of `stickyAtTop` -> red on `position` (expected `sticky`, received `static`) at 768 by 1024 and at 600 by 700; restored with `cp`; `git diff --stat` unchanged.
- `mutation:` `pressAnswer`'s `data !== null` conjunct removed -> all tests stay green (an equivalent mutant: `typeof null` is `'object'` and the result `null` is the no-answer value either way); the `data: null` envelope case in both press specs pins the behavior, not that conjunct.
- Review pass re-runs after the patches: shared unit set 23 files, 488 tests rc=0; `npm run lint` rc=0; `ng test` 48 files, 1064 tests rc=0; `node --test tools/` rc=0; `ci/static-checks.sh` rc=0; stack `e343` (steps `1 2a`) `browser/guide-part1.spec.ts` 13 passed, header heights again 671 / 227 / 117 / 117 / 65 px; stack taken down, `docker compose ls -a | grep ocd-epic-34` prints nothing.
- Header heights (stack `e343`, from the log lines): 320 px wide 671 px (static); 375 px 227 px (static); 600 px 117 px (sticky, top 0); 768 px 117 px (sticky, top 0); 1024 px 65 px (sticky, top 0).
- Stack specs on `e343` (steps `0 1 2a` as installed): `browser/guide-part1.spec.ts` 13 passed; `browser/guide-part1-nothing-open.spec.ts` 2 passed; `browser/guide-route-clean.spec.ts` 2 passed; `browser/frame.spec.ts` 6 passed, 3 failed on that guide-steps stack: `header at 1024` (light and dark) at its `ocu-app-header .divider` count (expected 1, found 2) and the Tab-order test at the Sign out stop, both after the position assertions, caused by the Guide switch the stack's steps put in the header. Re-run on a default stack (no steps; `ci/stack.sh up --name e343`, as the install leaves it): `browser/frame.spec.ts` 9 passed and the held `browser/decision-list.spec.ts` 20 passed, none skipped (read only). Stack `e343` taken down: `docker compose ls -a | grep ocd-epic-34` prints nothing.
- Command 3 (`npm run lint`) rc=0; Command 9: `ng test` 48 files, 1062 tests rc=0; `node --test tools/` rc=0; `ci/static-checks.sh` rc=0.
- `node_modules` and `src/generated/` were absent in the worktree; `npm ci` and `node tools/generate.mjs` were run in `web/` (both untracked by git).

**QA stage (2026-12-13):**

- (QA) `web/browser/guide-part1.spec.ts` - added `an Approve answered with 200 and no body shows the no-answer notice, claims nothing and sends once (DW-683)` (in `at 1024 by 768`): a Playwright route answers the stop buying Approve POST with 200 and an empty body (the server never sees the press), so the built client reads `undefined`. It checks the pressed block's failure notice with the no-answer line and the `#/log` link, no progress line, no approve notice, no Approve button, one send, the guide's step 3 not done, and no page error. Judged cheap and real: it covers the generated transport's empty-body read (`text === ''`), which the unit specs stub out.
- `mutation:` DW-683 stack: `ApprovePress.send` put back to `run.value.data` (via `ci/stack.sh reload --name q343`, as the stack serves a built copy) -> the new stack test red (no failure notice after 10 s); restored with `cp`; `git status --short` and `git diff --stat` identical.
- Gap 2 judged covered, nothing added: the 320 and 375 test already scrolls the marked row's center to 100 px below the window's top (where a sticky header would be) and then clicks through `openMarked`; its mutation line (final form) is red at both widths. A check at scroll 0 could not fail on the sticky mutation (a sticky header sits in the flow at the top), so none was added.
- Stack `q343` (steps `1 2a`): `browser/guide-part1.spec.ts` 14 passed; unit specs `decision-detail-approve.spec.ts` and `strip-confirm.spec.ts` 106 passed; `npm run lint` rc=0. Stack taken down; `docker compose ls -a | grep ocd-epic-34` prints nothing.

**Code review (2026-12-13):**

- The four empty answers are now rows of each `no answer` table (`decision-detail-approve.spec.ts`, `strip-confirm.spec.ts`), so they run the siblings' whole body: Approve's "Try again" reads the decision once and never sends again, and the guide hears no `approveApplied`. Both files: 106 passed.
- `red-first:` (replayed) `approve-press.ts` and `confirm-press.ts` replaced by their `e93ce192` copies -> exactly the eight empty-answer rows red (`8 failed | 98 passed (106)`: four Approve, four Confirm, the two `data: null` rows included), with eight Unhandled Rejections `TypeError: Cannot read properties of undefined|null (reading 'data'|'moved'|'outcome')`; restored with `cp`; `git status --short` and `git diff --stat` identical.
- `mutation:` AC 4: `pressAnswer` made to `return null` first -> 26 red (`26 failed | 80 passed`): 13 Approve and 13 Confirm applied and failed-outcome specs; restored with `cp`; both outputs identical.
- The stack scroll checks now scroll and read in one step and say where the scroll landed: `stickyAtTop` polls the page-height guard, then polls `{ y: scrollY, top }` to `{ y: 400, top: 0 }` (scrolling back to 400 if the shell moved the window); the 320/375 test polls one `evaluate` that puts the marked row's center at 100 px and reads `{ atHundred, row }` to both true.
- `mutation:` AC 2 stack, final form: in a copy of the spec, the two `toHaveCSS` lines of `stickyAtTop` replaced by `ocu-app-header { position: static !important; }` -> red at 1024 by 768, 600 by 700 and 768 by 1024 on `{ y: 400, top: -400 }` (expected `top: 0`); restored with `cp`; `git diff --stat` identical.
- `mutation:` AC 1 stack, final form: the `position` assertion of the 320/375 test replaced by `ocu-app-header { position: sticky !important; }` -> red at 320 and 375 on `{ atHundred: true, row: false }`; restored with `cp`; `git diff --stat` identical.
- Stack `e343` (steps `1 2a`): `browser/guide-part1.spec.ts` 14 passed, none skipped; header heights 671 / 227 / 117 / 117 / 65 px at 320 / 375 / 600 / 768 / 1024. Stack taken down; `docker compose ls -a | grep ocd-epic-34` prints nothing. Gallery `components/frame.spec.ts` 52 passed; `npm run lint` rc=0; `ci/tests/python-unit.test.sh` rc=0 (1744 tests); `ci/static-checks.sh` rc=0.

**Rework pass, iteration 1 (DW-699, 2026-12-13):**

- Change: inside the existing `@media (width < 37.5rem)` rule of `app-header.component.css`, `.group { flex-wrap: wrap; }`, so the as-of readout keeps whole words. The 320/375 test in `browser/guide-part1.spec.ts` now also waits for the readout, reads the readout's visible words (a `Range` over each word of `ocu-app-header .readout`, text from `innerText`) and expects none drawn on more than one line, the text not empty, and the header under 200 px (the measurement is 183 px). `stickyAtTop` (600, 768, 1024) also expects both groups `flex-wrap: nowrap`.
- Header height before the change (stack `e343`, steps `1 2a`): 320 px wide 671 px; 375 px 227 px; 600 px 117 px; 768 px 117 px; 1024 px 65 px.
- Header height after the change (same stack, rebuilt with `ci/stack.sh reload`, and again on a fresh `up` after the review patches): 320 px wide 183 px; 375 px 183 px; 600 px 117 px; 768 px 117 px; 1024 px 65 px. Nothing changed at 600 px and wider.
- `mutation:` DW-699 (CSS), on the final form of the test (re-run at the re-review): the `.group { flex-wrap: wrap; }` rule removed and the stack reloaded (`ci/stack.sh reload --name e343`) -> the 320/375 test red on the height ceiling at 320 (`Expected: < 200`, received 671) and, run alone because the describe is serial, at 375 (received 227); restored with `cp`; `git status --short` and `git diff --stat` identical to before the mutation.
- `mutation:` DW-699 (runtime, final form of the test): `ocu-app-header .group { flex-wrap: nowrap !important; }` added by `page.addStyleTag` at the start of the 320/375 test -> red on the height ceiling (`Expected: < 200`, received 671 at 320 and 227 at 375); with the ends, sideways-scroll and height assertions removed from the copy, the words check alone is red at 320 (received `Data, as, Friday, December, 11, 2026`) and at 375 (received `December`, then the rest of the date); spec restored with `cp` from a saved copy (`cmp` identical).
- `mutation:` scope of the rule (600 px and wider): `ocu-app-header .group { flex-wrap: wrap !important; }` added by `page.addStyleTag` at the start of `stickyAtTop` -> red on `flex-wrap` (expected `nowrap`, received `wrap`) at 1024 by 768, at 600 by 700 and at 768 by 1024; restored with `cp`; `git diff --stat` identical. (A rule moved out of the media query would show the same computed value.)
- Final run: `browser/guide-part1.spec.ts` 14 passed, none skipped (header heights 65 / 117 / 117 / 183 / 183 px at 1024 / 600 / 768 / 320 / 375); `browser/guide-part1-nothing-open.spec.ts` 2 passed; `browser/guide-route-clean.spec.ts` 2 passed; gallery `components/frame.spec.ts`, `decision-detail.spec.ts`, `guide-part1.spec.ts` 171 passed on a rebuilt gallery; `npm run lint` rc=0; `ng test` 48 files, 1064 tests rc=0; `node --test tools/` rc=0; `ci/static-checks.sh` rc=0. `browser/frame.spec.ts` was not re-run (nothing changes at 600 px and wider, asserted by the new `nowrap` check; the previous pass ran it on a default stack: 9 passed). Stack `e343` taken down, `docker compose ls -a | grep ocd-epic-34` prints nothing.
- Seen, not changed: below 600 px the start group's 1 px divider stays at the end of the brand's line when the readout wraps under the brand (a faint hairline; screenshot at 375 px read); hiding it would change the look at widths where the readout still fits beside the brand.

**Code review, rework re-review (2026-12-13):**

- DW-699 confirmed fixed. Stack `e343` (fresh `up`, steps `1 2a`, on the patched tree): `browser/guide-part1.spec.ts` 14 passed, none skipped; header heights 65 / 117 / 117 / 183 / 183 px at 1024 / 600 / 768 / 320 / 375; the readout's words whole at 320 and 375. A scratch probe on the gallery frame harness (outside the tree, not committed) at 320, 340, 360, 375, 390, 414, 430, 480, 540, 599, 600, 700, 768, 1023 and 1024 px: both groups `wrap` below 600 and `nowrap` from 600; no word of a readout drawn on two lines and nothing past the page at any width, in the default and the demo sign-in; heights 183 px from 320 to 540, 117 px at 599 to 700, 65 px from 768 (default; the gallery's stand-in switch is narrower than the stack's).
- `mutation:` DW-699 (gallery, runs on pull requests): the `.group { flex-wrap: wrap; }` rule removed and the gallery rebuilt -> the breakpoint table of `components/frame.spec.ts` red at 320, 375 and 599 in light and dark (6 of 12: `flex-wrap` expected `wrap`, received `nowrap`), green at 600, 1023 and 1024; with the rule in place and `flex-wrap: nowrap` added to the base `.group` rule instead -> the same 6 red; restored with `cp` each time; `git status --short` and `git diff --stat` identical; the gallery rebuilt on the real rule.
- Runs after the patches: `npm run lint` rc=0; gallery `components/frame.spec.ts`, `decision-detail.spec.ts`, `guide-part1.spec.ts` 171 passed; the stack run above, then the stack taken down (`docker compose ls -a | grep ocd-epic-34` prints nothing); `ci/tests/python-unit.test.sh` rc=0 (1744 tests); `ci/static-checks.sh` rc=0. No unit spec was touched: the two changed specs are Playwright specs, run above.

## Auto Run Result

Summary (rework pass, iteration 1, DW-699): below 600 px the header's two groups wrap (`.group { flex-wrap: wrap; }` inside the existing `@media (width < 37.5rem)` rule), so the as-of readout keeps whole words; the header is 183 px at 320 and 375 px (671 and 227 px before) and unchanged at 600, 768 and 1024 px (117, 117, 65 px). The 320/375 stack test checks the readout's words stay whole and the header is under 200 px; the 600/768/1024 tests check the groups do not wrap.

Files changed:
- `web/src/app/shell/app-header.component.css` - the `.group` wrap rule and its contract comment.
- `web/browser/guide-part1.spec.ts` - the readout words, text and height checks at 320 and 375; the `nowrap` check in `stickyAtTop`; the file header comment.

Review findings: patches applied 10 (3 medium, 7 low); deferred 0; 7 rejected with reasons in the Review Triage Log.
Follow-up review recommended: false (this pass patched 0 high).
Verification: see "Rework pass, iteration 1" under Verification (stack `guide-part1` 14, `guide-part1-nothing-open` 2, `guide-route-clean` 2, gallery 171, `ng test` 1064, lint, tools, static checks).
Residual risks: the header is still 183 px at 320 and 375 px (a layout change beyond one rule would be needed to shorten it); the start group's 1 px divider can stand alone at the end of the brand's line when the readout wraps below it; `browser/frame.spec.ts` not re-run this pass.

Status: done
Blocking condition: none
