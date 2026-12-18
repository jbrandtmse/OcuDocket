---
title: "Story 32.6: Announce a Confirm result through the strip's existing live region"
type: 'bugfix'
created: '2026-12-12'
status: 'done'
baseline_revision: '3210319d0db3910af4608883b4b3e2a1b4d826e1'
baseline_commit: '3210319d0db3910af4608883b4b3e2a1b4d826e1'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-32-context.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** When a job leaves the todo strip while its Confirm call runs, the press stands alone in the row's place (`<ocu-confirm-notice class="alone">`, `todo-strip.component.html` L16/L29), and that notice opens its own live `<ocu-status>`. The region is created with the notice, so the result lands in a region that was not in the page before, and screen readers miss it (DW-547, left by Story 17.6). Owner answer U-192: "keep. Announce through the strip's existing live region (screen readers miss a region inserted at the moment of the announcement). It goes to the release-readiness lane, with a browser test that the result is announced."

**Approach:** The alone notice keeps its place, look and text, but its region becomes a quiet wrapper with no role. The strip's container region (the first child of `.rows`, in the page since the first render, Story 17.6) carries the result's words as a visually hidden twin. The twin is spoken only when the result arrives after the job has left. A result shown in the row was already announced by the row's own region, which was there before the press, so it is never announced a second time. Nothing held is edited.

## Boundaries & Constraints

**Always:**
- One announcement per result. The place the job stands when the result arrives decides where it is announced. If the job is in the strip, its row's region announces it, as today. If the job has already left, the container region announces it.
- The container region is the same DOM node from before the press to after the announcement. It is empty whenever no alone notice stands, so Story 17.6's "empty once ready" checks stay green.
- The alone notice and everything inside it carry no `role="status"` and no `aria-live`. The row's notice keeps today's structure (its region wraps the notice's own wrapper).
- The spoken words are the visible notice's words without its links and buttons. They come from the same catalog keys and served sentences (`fill`, `strings`), are joined with single spaces, and are never parsed (AD-15). A test pins them equal to the visible notice.
- Every test added or changed passes on a fresh environment, in either order.

**Never:**
- Edit a held file. These include `web/src/app/strip/todo-strip.component.ts`, `confirm-press.ts` and `strip-confirm.spec.ts` (Epic 19), and every path in `.coordination/epic-32-prompts/held-files.txt`. The existing alone-notice cases (`strip-confirm.spec.ts` L381-411, L545-553) must stay green unedited.
- Move the visible alone notice into the container region. Its place among the rows is pinned by held and gallery tests: `.rows` children are `['ocu-status','ocu-confirm-notice','ocu-job-row','ocu-warning-row']`.
- Wrap the rows in the container region (17.6's Never). Add any live role or `aria-live` outside `status.component.ts`. Use CDK `LiveAnnouncer` or any region on `body`. Take focus.
- Add or change public text, catalog strings, `contract/**`, `src/**`, `python/**` or `ci/install-tier/**`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| In the strip | The result (any of applied, refused, failed, no-answer, no-answer-yet) arrives while the row stands | The row's region shows and announces the notice, as today. The container stays empty | none |
| Left after its result | The result was shown in the row, then a reread drops the job | The alone notice shows the same view, quiet. The container gets no words (no double announcement) | none |
| Left during the call | The reread drops the job while the progress line stands, then the answer arrives | The container node from before the press holds the spoken words. The alone notice shows the result with no live region. No other live region holds the words | none |
| No answer yet while alone | 65 s pass while the job has left | The container speaks `press.notice.no-answer-yet` | none |
| The alone notice goes | The next action starts, a reset is seen, or "Try again" rereads the strip | The twin goes with it, and the container is empty again | none |
| Refetch fails while alone | `versionedLoad` goes `failed` | The container shows the failure notice, as today. No twin | none |

</intent-contract>

## Code Map

- `web/src/app/strip/todo-strip.component.html`: L4-10 is the container `<ocu-status>` (state branches only, first child of `.rows`). L14-18 and L27-31 hold the two alone notices. The template reads the component's protected `orphan()`, `state()`, `retry` and `press`. NOT HELD; IN FOOTPRINT (`web/src/**/todo*`).
- `web/src/app/strip/todo-strip.component.ts` (HELD, read only): `orphan` L50-54 is `press.current()` when its uid is not among the served jobs. `imports` L32 already lists `ConfirmNoticeComponent` and `StatusComponent`, so no new component can be used in the template without editing it. That is why the twin is a mode of `ConfirmNoticeComponent`.
- `web/src/app/strip/confirm-notice.component.{ts,html,css}`: its root `<ocu-status>` holds the `@switch` on `view().kind`. `view` and `retry` are required inputs. The `:host` css is `display:block`.
- `web/src/app/strip/confirm-press.ts` (HELD, read only): `ConfirmView` L16. `show()` sets a new block object at each change, so the view's identity changes exactly when the press moves on.
- `web/src/app/strip/job-row.component.html` L11-15: the row's own `<ocu-status>` wraps the notice and stays from the first render.
- `web/src/app/shell/status.component.ts` L15-19: `live` is true only when no ancestor `StatusComponent` exists, and the host binds role and aria-live from it. `status.component.css` is `display: contents`.
- The words:
  - `web/src/app/decisions/approve-notice.component.html`: the applied notice is the lead (`press.notice.done`/`recorded`), the sentence, the effect lines (`.shown` aria-hidden, `.spoken` via `press.notice.effect-spoken`), `remaining`, then links. The refused notice is `common.error.not-open`.
  - `web/src/app/shell/failure-notice.component.html`: `shell.failure.message`, then `shell.failure.no-answer` with a log link, then "Try again".
  - `confirm-notice.component.html` L19: `press.notice.no-answer-yet`.
  - `web/src/app/shell/text.pipe.ts` L8: `fill`.
  - `web/src/app/decisions/spoken.css`: the visually hidden `.spoken` class. Reuse it.
- `web/src/app/shell/versioned-load.ts`: the state stays `ready` during a reread. `frame.ts`: `POLL_MS` is 2000, the version is the status's top-level `stateVersion` (L197), and the press is not paused by `PressLock`. `changed-figures.ts` L39: the epoch follows `resetNumber` only.
- Tests that must stay green unedited:
  - `strip-confirm.spec.ts` (held).
  - `web/components/strip.spec.ts` L670-685 (the alone notice in Chromium: place, padding, divider, contrast).
  - `shell/status-regions.spec.ts` L139-175 (the job row's region) and `status-regions-views.spec.ts` L313-345 (the container is empty once ready).
  - `web/tools/status-hosts.test.mjs` (every notice inside an `<ocu-status>`; `ocu-confirm-notice` wraps).
- Fixtures: `strip.spec-setup.ts` has `useStripHooks`, `stripWith`, `served`, `stubs`, `settle`, `deferred`, `jobRow`, `confirmOf`, `words`, `JOB`. In `tools/contract-examples.mjs`: `strips.noAsk` (a job that does not ask first), `strips.jobLeft`, `confirmAnswers().withMoved/failed`, and `pressAnswers().errorStatus` with the refused and no-outcome errors.
- `web/browser/decision-list.spec.ts`:
  - `Seen` is at L74-90 and `openList` at L91-158. The status route L104-112 already rewrites `resetNumber`. The strip route is L127-130 and the confirm route L138-141. The agree test is L323-340.
  - Run by `ci/install-tier/screen.sh` L280 (not held) on a stack, on the gallery build (`dist-gallery/`).

## Tasks & Acceptance

**Execution:**
- [ ] `web/src/app/shell/status.component.ts` -- add `readonly quiet = input(false)`. `live` becomes a `computed`: no ancestor region and not `quiet`. The host bindings read `live()`. Add one doc sentence: a quiet host only wraps (used where another region already in the page speaks its words). A host inside a quiet one sees an ancestor, so it is quiet too -- U-192.
- [ ] `web/src/app/strip/confirm-notice.component.{ts,html,css}` -- add `readonly mode = input<'row' | 'alone' | 'spoken'>('row')`.
  - `row`: as today.
  - `alone`: as today, but with `<ocu-status [quiet]="true">`.
  - `spoken`: no `<ocu-status>` and no notice; it renders `@if (spoken(); as text) { <span class="spoken">{{ text }}</span> }`.
  - `spoken` is a `linkedSignal` over `view`. The first view gives `null`. Each later view gives `confirmWords(view)`, so a result that stood before this component existed is never spoken.
  - Export `confirmWords(view: ConfirmView): string | null`:
    - `progress`: null.
    - `applied`: the lead, the sentence, each effect's `press.notice.effect-spoken` and `remaining`, the empty parts dropped.
    - `refused`: `common.error.not-open`.
    - `failed`: `shell.failure.message`.
    - `no-answer`: `shell.failure.message` and `shell.failure.no-answer`.
    - `no-answer-yet`: `press.notice.no-answer-yet`.
  - `styleUrls` adds `../decisions/spoken.css`. In `spoken` mode the host is `display: contents`, through a host class.
  - Update the doc comment (the contract, not history) -- Rule 2: a Confirm's words have one owner, beside the template that draws them.
- [ ] `web/src/app/strip/todo-strip.component.html` -- in the container `<ocu-status>`, after the two state branches, add `@else if (orphan(); as alone) { <ocu-confirm-notice [mode]="'spoken'" [view]="alone.view" [retry]="retry" /> }`. Both alone notices get `[mode]="'alone'"`. Nothing else moves -- DW-547.
- [ ] `web/src/app/strip/strip-announce.spec.ts` (new; uses `useStripHooks()` and the `strip.spec-setup.ts` helpers) -- tier 1 cases for every row of the matrix, with the `noAsk` strip and `stubs.confirmJob` held at a `deferred`:
  - (a) Left during the call: the container node captured before the press holds the words of `withMoved`. The alone notice holds no `[role]`/`[aria-live]` element. Exactly one `[role="status"]` contains the sentence.
  - (b) The same for refused (`ApiError`), failed and no-answer.
  - (c) In the strip: the container is empty after the answer and still empty once the job has left.
  - (d) The twin goes on `ChangedFigures.actionStarted()`.
  - (e) Words equality: for each result view, the twin's words equal the words of a `row`-mode notice of the same view, read with `[aria-hidden="true"]`, `a` and `button` removed (whitespace normalized).
- [ ] `web/src/app/shell/status-regions.spec.ts` -- in `describe('ocu-status')`, one case: a `[quiet]="true"` host and a host inside it have no role and no aria-live, and a sibling plain host keeps `status`/`polite`.
- [ ] `web/browser/decision-list.spec.ts` -- one test outside the light/dark loop. Extend `Seen` and `openList` the way `list.answer` and `reset.added` already work: a mutable strip answer, a `stateVersion` suffix added to the forwarded status, and an optional gate the confirm route awaits before it answers. Then:
  1. Capture the `.rows > ocu-status` element handle and check it has `role="status"`/`aria-live="polite"`.
  2. Hold the Confirm. Press Confirm and agree, and wait for the row's progress line.
  3. Switch the strip to `strips.jobLeft` and set the suffix. Wait for `.rows > ocu-confirm-notice.alone` and one job row.
  4. Release the gate with `confirms.withMoved`.
  5. Expect: the handle is still connected and is `.rows`' first child; its text contains `withMoved.data.sentence` and `Expired stock: from 5,091 units to 1,766 units.`; the visible alone notice shows the sentence; `ocu-confirm-notice.alone` has no `[role]`/`[aria-live]` inside or on it; exactly one `[role="status"]` in the page contains the sentence; no problems seen.
  Update the file's header comment -- U-192: the browser test.

**Acceptance Criteria:**
- Given a job that leaves the strip while its Confirm call runs, when the result (applied, refused, failed, no-answer or no-answer-yet) arrives, then its words are in the strip's container region, the same `[role="status"]` node that was `.rows`' first child before the press, and in no other live region.
- Given an alone notice stands, when its region and its descendants are read, then none carries `role="status"` or `aria-live`, and its place, padding, divider and text are unchanged (the held `strip-confirm.spec.ts` and gallery `components/strip.spec.ts` stay green unedited).
- Given a job still in the strip when its result arrives, when the result shows and the job later leaves, then the row's region announced it, and the container never holds its words.
- Given each result view, when the twin speaks, then its words equal the visible notice's text without its hidden parts, links and buttons.
- Given the decisions harness on a ci/stack.sh stack in Chromium, when the job leaves during a held Confirm and the answer then arrives, then `browser/decision-list.spec.ts`'s new test finds the result in the container region from before the press (the browser test that the result is announced).

### Review Findings

Code review 2026-12-12 (full; layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 5 patch (all applied), 0 decision-needed, 0 defer, 7 rejected.

- [x] [Review][Patch] No-answer twin ignores the `log` feature: with `log` off it speaks "The decision log shows whether your action was applied.", which the visible notice does not show (AC 4; QA's red case). MED, fix-risk low, in-story. Fix: `confirmWords(view, decisionLog)` adds `shell.failure.no-answer` only with the same `logPath()` the failure notice gets; the first-view rule moves to its own `linkedSignal` so the words follow the feature without letting a status poll speak a first-view result (`Frame.features` is a new array per status answer) [web/src/app/strip/confirm-notice.component.ts:37]
- [x] [Review][Patch] The browser test reads only text and attributes: nothing shows the twin is out of sight (a missing `.spoken` class or stylesheet would print the result twice at the top of the strip, green everywhere), nothing queries the ARIA role, and the container is not shown empty before the answer. MED, fix-risk low, in-story. Fix: `.spoken` box at most 2 px, `getByRole('status')` holding the sentence counts 1, container empty before `release()`; tier 1 case (a) checks the words sit in `.spoken` [web/browser/decision-list.spec.ts:428]
- [x] [Review][Patch] "In no other live region" is checked against `[role="status"]` only. LOW, fix-risk low, in-story, mechanical. Fix: the holder searches take `[role="status"], [aria-live]` [web/src/app/strip/strip-announce.spec.ts:67]
- [x] [Review][Patch] The effect line is a hard-coded rendered sentence in two tests (AD-22: a test names a state, not its sentence). LOW, fix-risk low, in-story, mechanical. Fix: build it from `press.notice.effect-spoken` and the `withMoved` example's effect line [web/src/app/strip/strip-announce.spec.ts:24]
- [x] [Review][Patch] Rule 14: a literal U+2026 in the served progress words of two test views (`'Removing 7 lots…'`). LOW, fix-risk low, in-story, mechanical (found by the reviewer). Fix: one shared `progress` view written with `'\u2026'` [web/src/app/strip/strip-announce.spec.ts:186]

Measured in this review (throwaway stack `cr326`, gallery harness, Chromium): a one-off probe of Chromium's accessibility tree (CDP `Accessibility.getFullAXTree`, added to the browser test for one run and then restored) found the result sentence once under `status (live=polite, atomic=true)` (the container) and once under plain `generic` nodes (the alone notice), with no live ancestor for the latter. No screen reader was run.

Rejected:
- `false` Edge: a bare `quiet` attribute would read as false. Every caller binds `[quiet]`; no template writes the bare attribute.
- `false` Edge: an `applied` view carrying a refused notice makes the twin speak nothing. `ConfirmPress` builds `applied` only around an applied notice (confirm-press.ts L122-123) and a refusal as `{ kind: 'refused' }` (L141-142).
- `low` Edge: a result that lands in the same change-detection pass as the job's departure is announced by nobody. It needs both answers inside one frame while a confirmed job leaves (AD-19 keeps confirmed jobs listed); the fix needs an "announced" mark on the held `ConfirmPress` block.
- `low` Edge: a result that arrives while the container shows a failed reread is not announced once the reread succeeds. Decided in-stage (Design Notes), the same as before the story; the fix needs the held `ConfirmPress`.
- `low` Blind and Edge: the progress line's 10 s "Still working" change is no longer announced while the notice stands alone (the old alone region had stood for 10 s by then, so the earlier triage reason did not cover it). The Tasks set `progress` to no words; the result itself is still announced, and a job leaves during a call only on a reset or another session's change. Speaking progress would add a timer to the twin.
- `low` Blind: `web/tools/status-hosts.test.mjs` cannot tell a quiet `ocu-status` from a live one, so a future misplaced `[quiet]` would pass it. No such use exists, the alone and spoken modes are pinned by `strip-announce.spec.ts`, and the guard would need a new check (the spec keeps it unedited).
- `low` Verification gap (other): the held `strip-confirm.spec.ts` `noticeOf` now finds the twin's host first; both stand under the same `orphan()` while the strip is ready, so no reachable regression is missed, and the file is held.

## Spec Change Log

## Review Triage Log

### 2026-12-12 - Review pass
- verdicts: 13 findings - high 0, medium 1, low 3, false 3, maybe-false 0 (6 rejected as by-design or not worth a fix)
- findings:
  - `[medium]` `[patch]` Blind-none; verification-gap: the trailing alone notice (after the last row) had no test and no mutation - patched: new `strip-announce.spec.ts` case with no jobs left, mutation recorded (red 1 of 17).
  - `[low]` `[patch]` Blind: the "one owner" doc comment on `ConfirmNoticeComponent` overstated - reworded to say the words come from the same catalog strings and the spec pins them to the visible text.
  - `[low]` `[patch]` Blind: `mode` input had no doc comment - added.
  - `[low]` `[patch]` Blind: mutation lines name lettered cases the spec file does not letter - counts clarified ("of the 16 cases first written"); case names stay as the spec's plan letters them.
  - `[low]` `[reject]` Blind and edge: progress is not spoken while the alone notice stands - the spec decides it (`confirmWords` gives null for progress; the old region was created with the notice and was not reliably heard either).
  - `[low]` `[reject]` Blind: effect line hard-coded in two tests - a contract or catalog edit would fail them loudly; not worth the added parsing.
  - `[low]` `[reject]` Blind: browser test `release()` not in `finally` - a failed assertion ends the page and its routes with the test.
  - `[false]` `[reject]` Blind: `quiet` coverage for failure notice's "Try again" progress region - `status-regions.spec.ts` pins a nested host inside a quiet one, and the alone case asserts no role or aria-live anywhere inside the notice.
  - `[false]` `[reject]` Edge: twin first created holding a final view (result and departure in one tick, or Try again after a failed reread) - the spec records this as decided: a result shown in the row or while the container shows a failed reread is not announced again.
  - `[false]` `[reject]` Edge: identical successive words do not re-announce - each press starts at the progress view, which gives null and removes the span, so the next result renders a new span.
  - `[low]` `[reject]` Edge: the browser test does not assert the pressed uid is the one removed - it waits for the alone notice and one job row, which fails if no orphan forms.
  - Intent-alignment auditor: descriptive only; it reports readings B and C implemented, with the browser test on the gallery harness with scripted strip and Confirm routes (as the spec's task prescribes) and no assistive-technology check - recorded as a residual risk, no finding.
  - `[low]` `[reject]` Edge, `no-answer` words always carry the decision-log sentence, while the visible notice shows it only with the `log` feature - spec-bound (`confirmWords` as written); recorded as a residual risk.

## Design Notes

**Decided in-stage:**
- One announcement per result. The job's place when the result arrives picks the region: its row's region, which stands from the row's first render, or the container. A result already announced in the row is not spoken again when the job leaves later. This reads the AC's "a Confirm result for a job that has left the strip" as a result that arrives after the job has left, and it meets the prompt's "no double announcement".
- The twin stays in the container while the alone notice stands, so in browse mode its words read twice. This is the same trade the effect lines' `.spoken` twins already make. Clearing it on a timer would add a clock to the view.
- The twin is a mode of `ConfirmNoticeComponent`, not a new component, because `TodoStripComponent.imports` is held. A new component would need a held-file grant. The mode also keeps the Confirm's words beside the template that draws them (Rule 2).
- `StatusComponent` gains `quiet` rather than `ConfirmNoticeComponent` dropping its `<ocu-status>`. Without its own region, the alone notice's "Try again" button region would become live inside it, and `status-hosts.test.mjs` (DW-371's guard) would need rewriting. With `quiet`, that guard stays unedited and green.
- A result that arrives while no strip is on screen, or while the container shows a failed reread, is shown and not announced, as today. The container that would carry it was not in the page then.
- The new spec file writes its own small helpers (hold `confirmJob`, switch the strip answer, move `stubs.frame.version`; about 8 lines). `strip-confirm.spec.ts`'s helpers are local to a held file and cannot move to `strip.spec-setup.ts`. This copy is the reason recorded under Rule 2; unifying them is a LOW, not routed.
- The browser test goes into `decision-list.spec.ts` rather than a new file. It reuses `openList`, and `--screen` already runs the file, so no install-tier script changes (Rule 8).

**Needs held-file grant:** none.
**Needs planning change:** none. EXPERIENCE "Announcements" (L842: a result-notice is announced, nothing announced takes focus) and "the notice stands alone in the strip, in the place the row had" stay true.
**Public text (veto item):** none. The words are existing catalog strings and served sentences.

**Governing ADs:**
- AD-18: hand-built Angular components, no component kit (no CDK announcer).
- AD-15: the screen joins catalog and served strings; it never parses or formats them.
- AD-14: the version moves, the view refetches in place, and the stub moves only `stateVersion`.
- AD-19: the strip lists open, confirmed and failed jobs, so a job leaves only when it is no longer served.
- AD-22: tier 1 component specs, plus the browser tier on a stack.

**Integration ACs:** `ConfirmNoticeComponent`'s `spoken` mode is consumed by `TodoStripComponent`'s container region. The observable effect is that a browser user's live region carries the result (the browser AC above).
- **Consumed-by:** `TodoStripComponent` (this story), and later stories that pin the strip (26.3).
- **Consumes:** `ConfirmPress.current` through `TodoStripComponent.orphan()`, `StatusComponent`, `fill` and `strings`.

**Ledger:** DW-547 is addressed by every AC above (Tasks: `todo-strip.component.html`, `strip-announce.spec.ts`, the browser test).

**Footprint extensions (not held, outside `web/src/**/todo*`):**
- `web/src/app/shell/status.component.ts`
- `web/src/app/shell/status-regions.spec.ts`
- `web/src/app/strip/confirm-notice.component.{ts,html,css}`
- `web/browser/decision-list.spec.ts`
- New: `web/src/app/strip/strip-announce.spec.ts`

**Continuity:** Story 32.4 (done) touched only Python, IRIS and README files, so nothing in this story's area carries over.

## Verification

`$S` is the implementing session's scratchpad. Export `TMPDIR=$S`. Each command is one foreground call with `timeout: 600000`, and long output goes to a log under `$S`. Never `rm` a computed path. Restore a file with `cp` or `git checkout --`.

**Commands:**
- (loop) `cd web && node tools/generate.mjs > /dev/null && npx ng test --watch=false --include='src/app/strip/**/*.spec.ts' > $S/u-strip.log 2>&1; echo rc=$?` -- rc=0, the new `strip-announce.spec.ts` included, and `strip-confirm.spec.ts` green unedited.
- (loop) `cd web && npx ng test --watch=false --include='src/app/shell/**/*.spec.ts' > $S/u-shell.log 2>&1; echo rc=$?` -- rc=0 (`status-regions*.spec.ts`).
- (loop) `cd web && node --test tools/status-hosts.test.mjs` -- all pass, file unedited.
- (loop) `cd web && npm run lint && npx ng build > $S/build.log 2>&1; echo rc=$?` -- clean, rc=0.
- (loop) `cd web && npx ng build --configuration gallery > $S/gb.log 2>&1 && npx playwright test --config playwright.gallery.config.ts components/strip.spec.ts components/press-deadline.spec.ts > $S/g.log 2>&1; echo rc=$?` -- rc=0.
- (loop) Browser, on one throwaway stack:
  1. `docker compose ls -a | grep ocd-epic-32` prints nothing.
  2. `TMPDIR=$S OCD_STACK_ROOT=$S bash ci/stack.sh up --name s326 > $S/up.log 2>&1; echo rc=$?` (add `OCD_STACK_CAP=8` only if it refuses at the cap). Read `port=` from the log.
  3. `cd web && OCD_STACK_ROOT=$S OCD_SCREEN_STACK=s326 OCD_SCREEN_URL=http://127.0.0.1:<port>/ocudocket/ OCD_SCREEN_USER=sam OCD_SCREEN_PASSWORD=ocudocket npx playwright test browser/decision-list.spec.ts > $S/b.raw 2>&1; echo rc=$?`. Never print the password; read the summary with `grep -E "passed|failed|skipped"`. Expect rc=0, no skipped test, and the new test passed. The step needs `dist-gallery/` from the gallery command above.
  4. Keep the stack for later loop passes. Take it down as soon as the browser work is done.
- (once) `TMPDIR=$S OCD_STACK_ROOT=$S bash ci/stack.sh down --name s326`, then `docker compose ls -a | grep ocd-epic-32` prints nothing.
- (once) `cd web && npx ng test --watch=false > $S/u-all.log 2>&1; echo rc=$?` -- rc=0, and the total is the old total plus the new cases.
- (once) `cd web && node --test tools/ > $S/tools.log 2>&1; echo rc=$?` -- rc=0.
- (once) `bash ci/tests/web.test.sh > $S/web-test.log 2>&1; echo rc=$?` -- rc=0.
- (once) `bash ci/static-checks.sh > $S/sc.log 2>&1; echo rc=$?` -- rc=0.
- (once) `git diff --name-only` lists only the paths in Tasks. `git diff --stat -- contract src python expected ci` is empty. No held path is touched (compare with `held-files.txt`).

**Shared surfaces:**
- `StatusComponent`'s host attributes, on every region of the screen. `quiet` defaults to false, so every existing `status-regions*.spec.ts` case must stay green unedited.
- The `.rows` children list (unchanged), pinned by `strip-confirm.spec.ts` (held), `components/strip.spec.ts` L679 and `status-regions-views.spec.ts`.
- `web/tools/status-hosts.test.mjs` (unchanged).
- The web component spec total (one new file, one new shell case).
- `browser/decision-list.spec.ts` under `ci/install-tier.sh --screen` (one more test, same file).
- No `expected/`, contract, catalog, menu or install-tier list changes. The December 11 and 14 figures are untouched.

Standing criterion: every test added or changed passes on a fresh environment, in either order. Each new case starts its own strip and stubs through `useStripHooks`. The browser test opens its own page, routes and gate.

**Mutations to demonstrate (Rule 19; back up to `$S`, restore with `cp`, then `git status --short` and `git diff --stat` unchanged):**
- AC 1: remove the container's `@else if (orphan())` branch → `strip-announce.spec.ts` case (a) and the browser test go red.
  - mutation: applied; red: `strip-announce.spec.ts` 6 of the 16 cases first written (cases a, b and the next-action case) and the browser test (gallery rebuilt); restored with `cp`, `git diff --stat` unchanged.
- AC 2: drop `[mode]="'alone'"` from one alone notice → case (a)'s "no live region inside the alone notice" goes red.
  - mutation: applied to the trailing alone notice (the one after the last row); red: `strip-announce.spec.ts` 1 of 17 (the after-the-last-row case); restored with `cp`, `git diff --stat` unchanged.
  - mutation: applied to the in-loop alone notice; red: `strip-announce.spec.ts` 6 of the 16 cases first written (cases a and b, and the in-the-strip case); restored with `cp`, `git diff --stat` unchanged.
- AC 3: make the twin speak the first view too → case (c) goes red.
  - mutation (code review, on the `moved` linkedSignal that now holds the first-view rule): `moved`'s computation returns `true` for every view; red: `strip-announce.spec.ts` 3 of 19 (the in-the-strip case, the first-view case, and the first-view-with-other-features case); restored with `cp`, `git status --short` and `git diff --stat` unchanged.
- AC 4: leave the effect lines out of `confirmWords` → case (e) goes red for `withMoved`.
  - mutation: applied; red: `strip-announce.spec.ts` 4 of the 16 cases first written (case a and case e for the three applied views); restored with `cp`, `git diff --stat` unchanged.
- `quiet`: make `live` ignore `quiet` → the new `status-regions.spec.ts` case goes red.
  - mutation: applied; red: the new `status-regions.spec.ts` case (1 of 9); restored with `cp`, `git diff --stat` unchanged.

**QA (QA stage, 2026-12-12):**
- (QA) `web/src/app/strip/strip-announce.spec.ts`: one case added, "equal the visible notice's words for no-answer while the log feature is off" (AC 4 with `log` off). QA found it red against the implement stage's code; code review made `confirmWords` take the failure notice's `logPath()`, and it is green.
  - mutation (code review): the `no-answer` words always add `shell.failure.no-answer` → that case red (1 of 19); restored with `cp`, `git status --short` and `git diff --stat` unchanged.
- Re-checked after the implement stage's last patch: AC 1 mutation (remove the container's `@else if (orphan())` branch) → `strip-announce.spec.ts` 8 of 18 red (the 7 announce cases plus the new log-off case, which fails for its own reason too); restored with `cp`, `git status --short` shows only the spec file edit.
- Browser: `web/browser/decision-list.spec.ts` re-run once on throwaway stack `s326q` after the last review patch: 21 passed, none skipped; stack torn down.

**Code review (2026-12-12):**
- `strip-announce.spec.ts` "speaks nothing for the first view it sees when the status lists other features later" (new): a twin created on a result stays silent when the status's features change.
  - mutation: `spoken` back to one `linkedSignal` that reads `logPath()` before its first-view check → that case red (1 of 19); restored with `cp`, tree unchanged. (Reading it only after the check, as `previous === undefined ? null : confirmWords(view, this.logPath())`, makes no dependency on the first view and stays green: that form is safe too.)
- `strip-announce.spec.ts` case (a) now checks the twin's words sit in its `.spoken` span.
  - mutation: `<span class="spoken">` → `<span>` → case (a) red (1 of 19); restored with `cp`, tree unchanged.
- Browser test (AC 5): the container is empty before the answer, the `.spoken` span's box is at most 2 px wide, `getByRole('status')` holding the sentence counts 1, and the live-region count takes `[role="status"], [aria-live]`. On throwaway stack `cr326` (gallery rebuilt for each run; torn down; no `ocd-epic-32` project remains):
  - full file: 21 passed, none skipped.
  - mutation: the in-loop alone notice without `[mode]="'alone'"` (its region live again) → the new test red at `alone.locator('[role], [aria-live]')` (expected 0, received 1); restored with `cp`, tree unchanged.
  - mutation: `'../decisions/spoken.css'` dropped from `styleUrls` → the new test red at the `.spoken` box (expected at most 2, received 974); restored with `cp`, tree unchanged. With `class="spoken"` dropped instead, it is red too (no `.spoken` element).
- After the review's patches: strip specs 111 pass (`strip-confirm.spec.ts` unedited); full web unit run 957 pass in 43 files (955 plus QA's case and the new features case); `node --test tools/` 288 pass; lint and `ng build` clean; gallery `strip.spec.ts` and `press-deadline.spec.ts` 92 pass; after the last patch (the `\u2026` escape) `ci/tests/web.test.sh` rc=0 (30 PASS), `ci/tests/python-unit.test.sh` rc=0 (1555 tests), `ci/static-checks.sh` rc=0 (45 PASS); `git diff --stat -- contract src python expected ci` empty; no held path touched.


## Auto Run Result

Status: done
Blocking condition: none

**Summary:** A Confirm result for a job that has left the strip is spoken by the strip's container region (the `[role="status"]` node first in `.rows` from the first render) as a visually hidden twin. The alone notice keeps its place, look and text in a quiet region with no role. A result shown in the row is announced by the row's own region only. No held file was edited.

**Files changed:**
- `web/src/app/shell/status.component.ts`: `quiet` input; `live` is a computed.
- `web/src/app/strip/confirm-notice.component.{ts,html,css}`: `mode` (`row`, `alone`, `spoken`), exported `confirmWords`, `spoken` linkedSignal.
- `web/src/app/strip/todo-strip.component.html`: container branch for the twin; both alone notices in `alone` mode.
- `web/src/app/strip/strip-announce.spec.ts` (new, 17 cases), `web/src/app/shell/status-regions.spec.ts` (1 case), `web/browser/decision-list.spec.ts` (1 test, extended `Seen` and `openList`).

**Review:** patches applied 4 (medium 1, low 3); deferred 0; rejected 8 with the reasons in the triage log. Follow-up review recommended: false (one medium patched, no high).

**Verification (after the last patch):** strip specs 109 pass; full web unit run 955 pass in 43 files (937 before plus 18 new); `status-hosts.test.mjs` and `node --test tools/` rc=0; lint and `ng build` clean; `ci/tests/web.test.sh` and `ci/static-checks.sh` rc=0; `git diff --stat -- contract src python expected ci` empty. Before the last patch, on throwaway stack `s326` (torn down; no `ocd-epic-32` project remains): browser `decision-list.spec.ts` 21 of 21 including the new test, and gallery `strip.spec.ts` and `press-deadline.spec.ts` 92 pass. The last patch changed a test, two comments and no template or logic, so those two runs were not repeated. Mutations: see `## Verification`.

**Residual risks:** the browser test runs on the gallery decisions harness with scripted strip and Confirm answers, and no assistive technology was run. The no-answer twin always carries the decision-log sentence, while the visible notice shows it only when the `log` feature is on.
