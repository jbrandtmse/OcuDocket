---
title: 'Approve with a large-amount step, progress and a plain result'
type: 'feature'
created: '2026-12-06'
status: 'done'
baseline_revision: '5db36f00e9bcf2151ceda68510133460ce9d56e1'
baseline_commit: '5db36f00e9bcf2151ceda68510133460ce9d56e1'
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

**Problem:** Approve in an opened decision is inert (Story 11.2, Design Note (d)). Sam cannot act on a decision. There is no guard on a large amount, no progress, and no result, and no record marks the figures that Sam's own action moved. At 320 px the opened decision also scrolls the page sideways (DW-337).

**Approach:**
- **The press.** A root press runner in the decisions area takes `option-block`'s `approve` output. For an option whose served `asksFirst` is true, it first opens a new shared shell dialog, `ocu-large-amount-step`, which Story 11.6's Confirm reuses. It then sends `approveDecision(uid, {optionId, amountShown})` once.
- **While the call runs.** The Approve button turns into a `progress-line` with the served `progressText`. The line rewords once after 10 s.
- **The answer.**
  - Applied: the home view opens at the top, with a result notice above `decision-count`.
  - Refused: the home view opens at the top, reloaded, with the refusal message above `decision-count`.
  - Failed, or no answer: the failure notice stays where Approve was.
- **The changed-figure mark.** One root record in the shell holds the figures that Sam's own action moved. It marks `decision-count` and, through Epic 4's `KPI_CHANGED` token provided in `app.config.ts`, the moved KPI tiles. Epic 4's files are not edited.
- **States and layout.** Every state is drawn from fixtures built from the contract's examples. The opened decision reflows below one narrow breakpoint.

## Boundaries & Constraints

**Always:**
- **Served text unchanged (AD-15).** Show these as served: the option's `name`, `amount.text`, `agreeLabel` and `progressText`, and the answer's `sentence`, `effect` texts and `remaining`. Fixed words come from catalogs through `ocuText`. Never format, parse, compare or add an amount. `asksFirst` alone decides whether the step opens.
- **Request body.** It is `{optionId: option.id, amountShown: option.amount?.value ?? null}`, from the decision the press was made on (AD-9, AD-10).
- **One press at a time.** A press is sent once. Nothing repeats it: not "Try again", a second click, a refetch, nor leaving and coming back. While a press is in flight, no option anywhere holds Approve.
- **Frame calls.** Call `Frame.pressStarted()` when a press is sent. Hold `Frame.pause()` for exactly as long as the dialog is open, and release it on close or on destroy (AD-14).
- **Live regions.** Notices and the progress line use the shell's existing live-region pattern: `ocu-result-notice`, `ocu-failure-notice` and `ocu-progress-line`, each with `role=status`, and inserted with its text. No announcer and no second pattern. Nothing moves focus, except that the dialog takes focus and gives it back.
- **Edits outside `decisions*/`.** Shell files are edited additively only. Epic 4's `kpi/` and `guide/` files are only imported.

**Never:**
- Write or stub server code. Edit `contract/**` or a contended path.
- Add a client-side deadline (Design Notes (c)).
- Build the strip, Confirm or its row (Stories 11.5 and 11.6), or the decision log view (Epic 17).
- Mark a figure from a refetch or from someone else's action, or a figure inside a notice.
- Run tests on the dev slot, or add a run block to `ci/install-tier/screen.sh` (DW-314).

## I/O & Edge-Case Matrix

Every row uses `getDecision` `open` (uid `stop-buying__all`), with `cancel` selected unless the row says otherwise. Answers come from `pressAnswers` (Tasks).

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Asks first | Press Approve in `cancel` (`asksFirst: true`) | A native modal `<dialog>` opens over the `scrim` backdrop and shows, in order: the "Recommended option" pill, the name in title, "$343,457.50" in figure-lg, and "Amounts of $10,000.00 or more ask first." (muted). Then large "Go back" (secondary) and "Agree to cancel $343,457.50" (primary) come in a button pair. Focus is inside the dialog. A click on the backdrop does nothing. No call is made | none |
| Went back | Press "Go back", or press Escape | The dialog closes and focus is on Approve again. No `approveDecision` call is made and no guide event is reported | none |
| Refetch held | The state version moves while the dialog is open | No `getDecision` call while the dialog is open. After it closes, exactly one reload | none |
| No ask | Select `keep` (`asksFirst: false`, amount null), then press Approve | No dialog. The call is sent at once with `{optionId:"keep", amountShown:null}`. "Recording your choice…" stands where Approve was | none |
| In progress | Press "Agree to cancel …"; the answer is held | One call with `{optionId:"cancel", amountShown:"343457.50"}`. Approve becomes the progress line "Canceling 172 purchase order lines…" in the same render. No block holds Approve. `approve-pressed` is reported once. Banner 2 goes | A second click on agree sends nothing |
| 10 seconds | The answer is held for 10 s | The words change once, to "Still working. This usually takes about 5 seconds.", and never again | none |
| Back while pressing | The answer is held; Sam uses the back-link | The home view opens. When the answer is in, the matching result row below applies there. Nothing is sent again | none |
| Done | `applied` | The home view at `scrollY` 0. Above the count is a success notice: "Done." (lead), "You canceled 172 purchase order lines.", "Value on order for covered parts: $415,894.50 → $72,437.00." (read as "… from … to …"), "1 decision left.", and the link "See it in the decision log" (`#/log`, shown only when `features` lists `log`). The list loads again, without the row. The count carries the "Changed" pill and the fill. `approve-applied` is reported with `{uid, title, figure, before, after}` from `effect[0]` | none |
| Recorded | Select `keep`; answer `recorded` | The lead is "Recorded.", followed by the served sentence. No effect line | none |
| Moved figures | `withMoved` (moved `OcuExpiredUnits`) | The KPI tile `OcuExpiredUnits` and the count get the fill, which fades over 2 s, and the "Changed" pill. Other tiles get nothing. Under reduced motion only the pills show | none |
| Mark timing | After `applied`, the next action starts at 3 s, or at 12 s, or never | At 3 s: the marks go at 10 s. At 12 s: the marks go at once. Never: the marks stay. The home notice goes when the next action starts, on a reset (a different `resetNumber`) or on a reload | none |
| Failed | `failed` (`outcome: failed`) | The failure notice stands in the pressed block's action row, with no decision-log pointer. Approve never returns. After the state-version refetch to the `failed` decision, the notice still stands there and the view reads as failed. "Try again" calls `getDecision` once, and never `approveDecision` | none |
| No answer | 503 `no-outcome`, 500 `internal`, 400, or a refused connection | The failure notice where Approve was, plus "The decision log shows whether your action was applied." and "Open the decision log" (`#/log`, when `log` is listed). "Try again" reloads the view: `getDecision` is called once, `approveDecision` is never called, and the decision is drawn as it now stands | none |
| Refused | 409 `not-open`, or 404 `not-found` | The home view at the top, with the list loaded again. Above the count is a warning notice: "Not applied. Something changed before your press arrived, so your press changed nothing. This screen is up to date now." Nothing is marked | none |
| Stopped mid-press | 409 `changes-stopped`; then the status shows `changesStopped: true` | No notice. `Frame.refresh()` runs. Banner 1 shows. No block holds Approve and nothing stands in its place. Rows still open | none |
| 320 px (DW-337) | `open`, `withNotes` and the dialog, at widths 320, 375, 480, 640 and 767 px | `document.scrollingElement.scrollWidth` is at most the viewport width. Notes and the deadline sit under their line. At 1024 the 348 px note column is unchanged | none |

</intent-contract>

## Code Map

**Contract and client**
- `contract/decisions.json` (read-only):
  - `approveDecision` L673-777: POST `/v1/decisions/{uid}/approve`. 200 answers `PressAnswer`; 409 and 503 arrive only via `default`.
  - `ApproveRequest` L1349-1371; `PressAnswer` L1372-1416 (all fields required); `MovedFigure` L1417-1430 `{id, figure}`.
  - `Option` L1165-1226: `amount`, `asksFirst`, `agreeLabel`, `progressText`.
  - The `open` example L178-290 serves `cancel`/`defer` with `asksFirst: true` and `keep` with `asksFirst: false` and a null amount.
  - The only approve examples are `applied` L736-765 (`moved: []`, `remaining: "1 decision left."`, `logEntry: "log-0004"`) and the request `cancel`. `ci/tests/contract-step-2a.test.sh:209-226` pins both by name.
- `contract/codes.json`: `not-open` 409 L11 (refusal message), `changes-stopped` 409 L16 (banner), `no-outcome` 503 L46 (the 45 s press deadline, at least 10 s under the gateway's 60 s; it "may still be applied").
- `contract/strip.json` `confirmJob`: it reuses `PressAnswer`. The Job has nullable `amount`/`agreeLabel`/`progressText` and `asksFirst`. This is the dialog's second caller (11.6).
- `contract/settings.json:118-121`: the `large-amount` setting, value "$10,000.00", `changeable: false`. `src/OcuDocket/Ops/LargeAmountSetting.cls:11`: `Default = "10000.00"`.
- `web/src/generated/api.ts`:
  - `approveDecision(uid, body)` L186.
  - `ApiError(status, code)` L104-111.
  - No timeout. A refused connection rejects with a `TypeError`, not an `ApiError`.
- `web/src/app/shell/shell-api.ts`: a 401 ends the session (`ended-action` for a press). Every other error is rethrown.

**Shell (extend additively)**
- `frame.ts`:
  - `pause()` L145-155 holds `version` until released. It is tested in `frame.spec.ts:168,319,335`, and no product code calls it yet.
  - `pressStarted()` L158 clears banner 2. `refresh` L127. `changesStopped` L63. `features` L62.
  - `accept()` L187-197 notes a new `resetNumber` through `Session`.
- `session.ts:75`: `status` (`data.resetNumber`).
- `scroll-keeper.ts:70-80`: `toHome()` opens home at the top. Precedents: `app-header.component.ts:54`, `guide-state.ts:139`.
- `progress-line.component.ts`:
  - `ProgressWords` L8-13 has `text` as a required `StringKey`.
  - `PROGRESS_LATER_MS` L16. The 10 s reword is built in: `later`, one `setTimeout` L44.
  - Host `role=status`. It shows at once, with no 1 s delay.
  - The tests at `shared-components.spec.ts:391-450` use fake timers.
- `button-primary.component.html:1-2`: `[progress]` replaces the button with the progress line. `button.base.ts:13-16`.
- `button-pair.component.html`: `[safe]` first, then `[act]`.
- `result-notice.component.ts:17`: `role=status`, `aria-live=polite`, input `tone`, and a projected `[lead]` slot (`.lead:empty` is hidden).
- `failure-notice.component.ts:21-22`: `read`, and `decisionLog: string|null` (a router path). With `decisionLog` it adds `shell.failure.no-answer` and the `shell.failure.open-log` link.
- `next-step.ts`: the precedent for a root `WritableSignal` token.
- `app.config.ts`: the providers. `provideGuide()` is the precedent for wiring a root token (Epic 4 retro F-9).
- No `<dialog>` exists yet.
- Breakpoints in use: `(width < 64rem)` in `home.component.css:8`, and `(max-width: 30rem)` in `figure-rows.component.css:9`.

**Epic 4 seam (import only)**
- `kpi/kpi-hooks.ts:10-13`: `KPI_CHANGED`, `InjectionToken<Signal<ReadonlySet<string>>>`, root, with an empty read-only default.
  - Its doc says the provider supplies its own signal.
  - The fade replays when an id enters the set. An id already in the set must leave it and come back in a later pass.
  - The pill stays while the id is in the set.
- `kpi-grid.component.ts:27` and `.html:8`: `[changed]="changed().has(kpi.id)"`. `Kpi.id` is the KPI name, for example `OcuExpiredUnits` (`src/OcuDocket/Ops/ExpiredStockKpi.cls:12`).
- `kpi-tile.component.css:51-68`: the fill lives in `kpi-tile-fade 2s ease-out` keyframes from `--color-highlight`. The pill is `kpis.tile.changed` ("Changed"), neutral.
- `base.css:63-70`: under reduced motion, `animation: none`.
- Override precedents: `kpi/gallery/kpi-harness.ts:30`, `kpi.spec.ts:413,438`.

**Decisions area (11.1-11.3)**
- `decision-view.component.ts`:
  - `versionedLoad` L52; `read()` L91-103; `leave()` L106-110.
  - The guide report effect L74-80.
  - `.html:7` binds only `[decision]`.
- `decision-detail.component.html:61-71`: the blocks, with `(approve)` unbound. `.ts:54`: `approvable`.
- `decision-detail.component.css:45-52`: `.top, .fact` use `minmax(0,1fr) var(--spacing-note-column)`. L109-111: notes are in `grid-column: 2`.
- `option-block.component.ts:13-17`: `LABEL_PILLS`. L35-47: the inputs and the `approve` output. L52: `pills`.
- `option-block.component.html`:
  - The pills L8-11.
  - The action row L36-40: `<ocu-button-primary [large]="true" (press)="approve.emit(option().id)">`.
- `option-block.component.css`:
  - L8 and L35: the grid with the `[note] var(--spacing-note-column)` track.
  - L89-96: notes go in the note column, row 1.
  - L137-143: `.actions`.
  - Mockup: `.option-block__actions>.progress-line{align-self:stretch}`, `ocudocket.css:605`.
- `web/src/app/decision-count/`: no inputs. It reads `DecisionListAnswer.current()` (`decisions/decision-list-answer.ts:10-13`). `.html:1-6` holds the h1 in display-lg and the line. The 11.1 Consumed-by says: "11.4: a `changed` input, and the notice goes above the count".
- `decisions/gallery/decisions-harness.ts:36-41,50-71`:
  - The test guide steps `zz-decisions-1..4` use `decisionOpen`, `approvePressed`, `approveApplied` and `logOpen`.
  - The harness has no `KPI_CHANGED` provider and no KPI slot.
- `guide/events.ts:8-17`: `approvePressed`, `approveApplied`. The doc (L3-4) says the applied detail is `title`, `figure`, `before`, `after`. `guide-state.ts:149` `report`; `steps.ts:13` `GuideDetail`.

**Catalogs**
- Reuse:
  - `common.error.not-open` (Common.cls:13): the refusal message, beginning "Not applied.".
  - `shell.failure.*`.
  - `kpis.tile.changed` ("Changed").
  - `decision-list.row.recommended`, `decision-detail.option.cautious`, `decision-detail.option.leave-as-is`.
- Pattern: `src/OcuDocket/Text/FigureRows.cls`; rules in `ci/catalogs.py`.
- Not yet in any catalog: "Still working…", "Done.", "Recorded.", "Go back", "See it in the decision log", "Amounts of $10,000.00 or more ask first.".

**Fixtures and tests**
- `web/tools/contract-examples.{mjs,d.mts,test.mjs}`:
  - `exampleOf` L13-24.
  - `decisionAnswers` L82-138 and `rowsAnswers` L146-184 are the siblings.
  - `schemaProblems`. The test's `documents` are at L8.
- Unit specs to extend: `decision-detail.spec.ts` (a stub `ShellApi`), `decisions.spec.ts`, `shared-components.spec.ts`, `kpi.spec.ts` (read only).
- `web/components/decision-detail.spec.ts`:
  - `open()` L74.
  - The `stray` collector L80-81 flags any non-GET call. Allow only the approve route that the test answers.
- `web/components/answers.ts:45`: `tile(id, wide)` for KPI stubs.
- `web/browser/decision-list.spec.ts`:
  - `openList` L75-116 answers decisions from fixtures and forwards the rest to the stack.
  - `FEATURES` L34.
  - Per-scheme tests L120-207.
- `ci/install-tier/screen.sh:275-292`: the pass text L286.
- UX:
  - EXPERIENCE L448-455 (the step), L461-470 (progress, notice placement and lifetime), L476-485 (the two messages, "Try again", the highlight), L674-684 (state wording), L840 and L851 (announced without focus; dialog focus).
  - DESIGN L288-301 and L927 (dialog: 600 px, `rounded.xl`, padding 24/28, one shadow, `scrim`), L303-332 and L964-975 (progress, notice), L203, L370 and L981 (changed mark).
  - Mockup `key-decision.html` §2 L295-306, §3 L309-334, §4 L383-394.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Text/Press.cls` -- NEW catalog `OcuDocket.Text.Press`, `Prefix` `press`, `Step` `2a`. Keys:
  - `step.rule` "Amounts of $10,000.00 or more ask first."
  - `step.back` "Go back"
  - `progress.later` "Still working. This usually takes about 5 seconds."
  - `notice.done` "Done."
  - `notice.recorded` "Recorded."
  - `notice.effect` "{name}: {before} → {after}."
  - `notice.effect-spoken` "{name}: from {before} to {after}."
  - `notice.log` "See it in the decision log"

  These are the press words that Approve, Confirm and Settings share. The wording is EXPERIENCE's.
- `web/tools/press-words.test.mjs` -- NEW node test. It pins that the `press.step.rule` text contains the `value` of the `large-amount` setting in the `contract/settings.json` example, and that `LargeAmountSetting.cls` keeps `Default = "10000.00"`. A change to either one fails loudly (Design Notes (b)).
- `web/src/app/shell/progress-line.component.ts` + `button-primary.component.html` -- additive changes:
  - `ProgressWords.text` becomes optional, and a new `served?: string` holds the API's words.
  - `ProgressLineComponent` gains `served = input<string>()`, and `text` becomes optional. Served words show until `later` takes over.
  - `button-primary` passes `served` through.

  Served progress words, with no edit to existing callers.
- `web/src/app/shell/changed-figures.ts` -- NEW root `ChangedFigures`, plus `provideChangedFigures()` (`{provide: KPI_CHANGED, useFactory: () => inject(ChangedFigures).kpis}`).
  - Signals:
    - `kpis: Signal<ReadonlySet<string>>`
    - `count: Signal<boolean>`
    - `epoch: Signal<number>`, which moves on each action start and on each reset.
  - `actionStarted()` moves `epoch`. The marks clear at max(now, markedAt + 10 s).
  - `answered(moved, {count})` replaces the marks and cancels a pending clear. If an id is already in the set, it empties the set first and sets the new marks on the next macrotask, so the fade replays.
  - A different `Session.status().data.resetNumber`, compared for equality only, clears the marks and moves `epoch`.

  This is the epic's one screen-wide record (11.6 and Settings call it).
- `web/src/app/shell/app.config.ts` -- add `provideChangedFigures()`. KPI tiles are marked with no edit to `kpi/`.
- `web/src/app/shell/large-amount-step.component.{ts,html,css}` -- NEW `ocu-large-amount-step`.
  - Inputs: `open` (boolean), `name`, `amount`, `agree` (all served strings).
  - Projection: `[pills]`.
  - Outputs: `agreed`, `wentBack`.
  - Behavior:
    - `showModal()` when `open` turns true. It records the opener (`document.activeElement`) and takes `Frame.pause()`.
    - "Go back" and the `cancel` event (Escape) close it, emit `wentBack` and give focus back to the opener.
    - Agree closes it and emits `agreed` once.
    - Release the hold on close and on destroy. A backdrop click does nothing.
  - Look: DESIGN tokens, with `width: min(var(--spacing-dialog-width), 100% - 2rem)`. The pills, the name in `type-title`, the amount in `type-figure-lg`, the muted `press.step.rule` line, then `ocu-button-pair` with large `button-secondary` `press.step.back` and large `button-primary` showing the served agree words.

  Shared by Approve (11.4) and Confirm (11.6).
- `web/src/app/decisions/option-pills.component.{ts,html}` -- NEW. It is the pill markup of `option-block`, moved out of it: `LABEL_PILLS`, ids for `aria-labelledby`. `option-block` and the dialog both use it, with no copy (Rule 2).
- `web/src/app/decisions/approve-press.ts` -- NEW root `ApprovePress`.
  - State: `asking` ({uid, title, option} | null), `busy`, and `pressFor(uid)`, which gives `{optionId, view: {kind:'progress', served} | {kind:'failed'} | {kind:'no-answer'}}` or null.
  - `approve(decision, optionId)` does nothing while busy. With `asksFirst` it sets `asking`; otherwise it sends.
  - `agree()` sends. `back()` clears `asking`.
  - `send`:
    - `changed.actionStarted()`, `frame.pressStarted()`, `guide.report(approvePressed, {uid, title, option})`.
    - The press state becomes progress.
    - `api.approveDecision(uid, {optionId, amountShown: amount?.value ?? null})`.
  - Then route the answer:
    - `applied`: `changed.answered(moved, {count:true})`; `homeNotice.set(...)` with lead `recorded` when the option carries `leave-as-is`, else `done`; `guide.report(approveApplied, {uid, title, figure, before, after})`, with nulls when `effect` is empty; then `scrollKeeper.toHome()`.
    - `failed`: `changed.answered(moved, {count:false})`; the view becomes failed.
    - `ApiError` 409 `not-open`, or 404 `not-found`: `homeNotice.set({kind:'refused'})`, then `toHome()`.
    - 409 `changes-stopped`: clear the press, then `frame.refresh()`.
    - Anything else: no-answer.
  - Press states clear when `epoch` moves, except the one just set.

  The press outlives the view, so the back-link works while the call runs.
- `web/src/app/decisions/home-notice.ts` + `approve-notice.component.{ts,html,css}` -- NEW.
  - Root `HomeNotice` (`set`, and `notice`). The notice is computed: shown while `changed.epoch()` equals its value when the notice was set.
  - `ocu-approve-notice` renders `ocu-result-notice`:
    - Success: the lead, the sentence, one `press.notice.effect` per effect line with its `-spoken` twin (the pattern of `option-block`), the `remaining`, and the `press.notice.log` link to `/log` while `frame.features()` lists `log`.
    - Refused: warning tone with `common.error.not-open`.

  The notice above the count.
- `web/src/app/decision-count/decision-count.component.{ts,html,css}` --
  - Render `<ocu-approve-notice>` above the count, outside the load's `@if`.
  - While `ChangedFigures.count()` is set, give `.figure` the highlight fill and its 2 s fade keyframes, which copy `kpi-tile-changed` (Design Notes (e)). Put the neutral `kpis.tile.changed` pill after it, wrapping to the next line when it does not fit.

  The count's mark.
- `web/src/app/decisions/option-block.component.{ts,html,css}` --
  - Use `ocu-option-pills`.
  - New optional input `press: PressView | null`:
    - `progress`: Approve's `[progress]` becomes `{served, later: 'press.progress.later'}`.
    - `failed`: an `ocu-failure-notice` with `read` from a new `retry` input.
    - `no-answer`: the same, with `decisionLog` set.
  - The action row draws whenever `press` is set, even when read-only. In that case Approve is never shown.
  - `.actions > ocu-button-primary` stretches.
  - DW-337: below `@media (width < 48rem)` the `note` track is dropped and notes go under the main column (`grid-column: main / end`).

  The Approve seam filled.
- `web/src/app/decisions/decision-detail.component.{ts,html,css}` --
  - New output `approve`, bound from each block's output.
  - Optional inputs `press` ({optionId, view} | null), `busy` (boolean) and `retry`.
  - `approvable` adds `!busy()`.
  - DW-337: below `(width < 48rem)`, `.top` and `.fact` become one column, with the deadline and each note under their line (`grid-column: 1`).

  Epic 17's read-only use binds none of these.
- `web/src/app/decisions/decision-view.component.{ts,html}` --
  - Bind `(approve)` to `press.approve(decision, $event)`. Pass `[press]="press.pressFor(uid)"`, `[busy]="press.busy()"` and `[retry]`.
  - `retry` reloads the view. When the reload answers, the press state for that uid clears.
  - Render `ocu-large-amount-step` from `press.asking()`, with `ocu-option-pills` in `[pills]`, `option.name`, `option.amount.text` and `option.agreeLabel`.

  The press wired.
- `web/src/app/decisions/gallery/decisions-harness.ts` -- add `provideChangedFigures()`. The decision-count mark draws in the gallery.
- `web/tools/contract-examples.{mjs,d.mts,test.mjs}` -- add `pressAnswers(decisionsJson)`. Each answer is its own copy:
  - `applied` (verbatim).
  - `recorded`: sentence "You kept the 3-week rule. Nothing was changed.", effect `[]`.
  - `withMoved`: `applied` with `moved: [{id:"OcuExpiredUnits", figure:{text:"1,766 units", value:"1766"}}]`.
  - `failed`: `outcome:"failed"`, sentence "The action failed. Nothing was changed.", effect `[]`, moved `[]`, remaining `""`.
  - Error bodies `refused` (`not-open`), `stopped` (`changes-stopped`), `noOutcome` (`no-outcome`) and `gone` (`not-found`), each with the catalog's message.

  The test checks each answer against `PressAnswer` and each error body against the common `Error` schema, and that no two answers share an object. These are the press fixtures.
- `web/src/app/shell/shared-components.spec.ts` -- tier 1 tests:
  - `progress-line` and `button-primary` with `served`, and with `later` after 10 s (fake timers).
  - `ocu-large-amount-step`: `showModal`, the hold taken and released (on close and on destroy), the `cancel` event, focus back to the opener, and `agreed` once.
  - `ChangedFigures`: the timing rule with fake timers (3 s, 12 s, never), the replay, the reset, and the `epoch`.
  - Existing callers unchanged.
- `web/src/app/shell/changed-figures.spec.ts` -- NEW integration test:
  - An injector built from `appConfig.providers` resolves `KPI_CHANGED` to the record's set.
  - `KpiGridComponent`, rendered with `provideChangedFigures()` and a stub `listKpis` (tiles `OcuExpiredUnits` and `OcuLateOrders`), shows "Changed" only on `OcuExpiredUnits` after `answered(withMoved.moved)`.

  The Epic 4 seam, proven.
- `web/src/app/decisions/decision-detail.spec.ts` + `decisions.spec.ts` -- every I/O row except the visual measurements, against the stub `ShellApi` with gates:
  - The request bodies.
  - `approveDecision` called exactly once in each row, "Try again" included.
  - Guide details.
  - Notices on home, through the router.
  - The mark on the count.
  - The `epoch` clearing.
  - Changes stopped.
  - Partial paths: no answer, 503, refused, stopped.
- `web/components/decision-detail.spec.ts` -- gallery, Chromium, light and dark:
  - The dialog: open (`dialog[open]`, the backdrop's computed color is the `scrim` token, width at most 600 px, the order of its parts, focus inside), a backdrop click doing nothing, Escape and Go back returning focus to Approve with no POST, and the frame hold (a version move makes no call until close).
  - The progress line under a held answer, with `page.clock` fast-forwarding 10 s for the reword.
  - Done and refused on home at `scrollY` 0, with the notice above the count, contrast and 44 px.
  - The count's fill (`animation-name` set, the `highlight` color) and the pill. Under `emulateMedia({reducedMotion:'reduce'})`, the pill only.
  - The guide steps 2 and 3 done.
  - DW-337: the width sweep, plus 1024 unchanged.
  - `stray` allows the answered approve POST only.
- `web/browser/decision-list.spec.ts` + `ci/install-tier/screen.sh` -- extend the stack spec. In each scheme:
  - Open `open`, press Approve, and see the dialog. Go back: no POST.
  - Approve, then agree, with `**/v1/decisions/*/approve` answered from `pressAnswers.applied` and its request body checked.
  - Home: the notice above the count with the "Changed" pill, contrast and 44 px.

  Update only the pass text of the existing block. This is the Rule 3 evidence, with no new block (DW-314).

**Acceptance Criteria:**
- Given the opened `open` decision in the gallery harness, when Sam presses Approve on `cancel`, agrees, and the answer is `applied`, then exactly one `approveDecision` call carries `{optionId:"cancel", amountShown:"343457.50"}`, and the home view shows the success notice above the count, with the count marked. (Integration: consumers `decision-view` and `decision-count` read `ApprovePress`, `HomeNotice` and `ChangedFigures`.)
- Given the real `appConfig` providers, when `ChangedFigures.answered` receives `withMoved.moved`, then Epic 4's `kpi-grid` shows the "Changed" pill on tile `OcuExpiredUnits` alone. No file under `web/src/app/kpi/` or `web/src/app/guide/` changes. (Integration: consumer Epic 4 `kpi-grid` through `KPI_CHANGED`.)
- Given `ocu-large-amount-step` used with only `name`, `amount`, `agree` and a projected "Job"-style pill, when it opens and Sam presses agree, then it holds the frame while open and emits `agreed` once, and on Go back emits `wentBack` and gives focus back to its opener. (Integration seam for 11.6.)
- Given every press path (asks first, went back, in progress, 10 s, done, recorded, failed, no answer, refused, stopped), when the tier 1 and gallery specs run, then `approveDecision` is never called more than once per press, "Try again" calls only `getDecision`, and `npm run lint` finds no formatting or comparison of an amount.
- Given every fixture in light and dark, when the gallery and stack specs run, then every text pair meets WCAG 2.1 AA, the dialog's buttons and Approve are at least 44 px, and no console error is logged.

### Review Findings

Code review 2026-12-06 (full, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, plus the reviewer's own checks; 43 rows). Each entry: severity, fix-risk, footprint, disposition (Rule 15).

- [x] [Review][Patch] The fade of a mark replays only by chance in a browser: `answered` takes a marked figure out and puts it back on the next macrotask, and a CSS animation restarts only when the browser computes styles in between (measured in Chromium on plain DOM: a class off and on across two `setTimeout(0)` tasks, or one frame apart, starts no new animation, running or finished; two frames apart does). The Approve flow replays either way in the gallery (its move home is the likely style flush, inference); a Confirm or a settings change on home (11.6, Epic 16), which consume this record with no edit, has no such flush (inference). The marks now return two animation frames on [web/src/app/shell/changed-figures.ts:85] — medium, fix-risk low (one timer kind, tests updated), in-story. Applied; gallery test added for the replay on the count the reader is looking at.
- [x] [Review][Patch] AD-11: the large-amount step stays open with its agree button when changes stop while it is open (`Frame.changesStopped` is not held by `Frame.pause`), so the screen offers an Approve while changes are stopped. Close the step when changes stop [web/src/app/decisions/decision-view.component.ts:87] — high (Rule 6), fix-risk low, in-story.
- [x] [Review][Patch] "`asksFirst` alone decides whether the step opens" has no pinning test, and AC 4's "comparison of an amount" clause cannot fail (lint has no comparison rule): every fixture has `asksFirst` true exactly when an amount is served. Add a case with an amount and `asksFirst: false` [web/src/app/decisions/decision-detail.spec.ts] — medium, fix-risk low, in-story.
- [x] [Review][Patch] Leaving the view with the step open is not shown to clear `asking`; without `press.back()` on destroy every Approve would do nothing afterwards and every spec stays green [web/src/app/decisions/decision-detail.spec.ts:1377] — medium, fix-risk low, in-story.
- [x] [Review][Patch] "marks nothing for the figure inside it" is asserted after the reset has removed the notice, so it cannot fail; assert it while the notice stands [web/src/app/decisions/decision-detail.spec.ts:1600] — medium, fix-risk low, in-story.
- [x] [Review][Patch] AC 5: the gallery checks no contrast for the recorded notice, the failure notice of a failed or unanswered press [web/components/decision-detail.spec.ts:1117] — low, fix-risk low, in-story.
- [x] [Review][Patch] The step's dialog has no accessible description: a screen reader hears the option's name and "Go back", not the amount or the rule line; add `aria-describedby` [web/src/app/shell/large-amount-step.component.html:1] — low, fix-risk low, in-story.
- [x] [Review][Patch] The second half of "is not offered while the first is in flight, and the next action takes the first press state away" cannot fail (a `recorded` answer clears the press itself); keep the in-flight half [web/src/app/decisions/decision-detail.spec.ts:1761] — low, fix-risk low, in-story.
- [x] [Review][Patch] The notice standing "whatever the load's state" is untested (outside the load's `@if`) [web/src/app/decision-count/decision-count.component.html:1] — low, fix-risk low, in-story.
- [x] [Review][Patch] A failed outcome is not checked to report no `approve-applied` [web/src/app/decisions/decision-detail.spec.ts:1605] — low, fix-risk low, in-story.
- [x] [Review][Patch] "no two answers share an object" has three assertions on fresh literals that cannot fail, and none on `recorded.data.moved`, the one field spread from `applied` [web/tools/contract-examples.test.mjs:225] — low, fix-risk low, in-story.
- [x] [Review][Patch] A gallery test reads the approve body as soon as the progress line shows, before the route handler is known to have run (Rule 19 hermeticity) [web/components/decision-detail.spec.ts:982] — low, fix-risk low, in-story.
- [x] [Review][Patch] The stack spec's header says Approve is "the only call it does not forward"; the decision list, a decision and its rows are answered from fixtures too [web/browser/decision-list.spec.ts:24] — low, fix-risk low, in-story.
- [x] [Review][Patch] The count's "Changed" pill stands 20 px after the count (the row's gap); DESIGN `decision-count-changed` extends `kpi-tile-changed`, whose `pillGap` is 8 px [web/src/app/decision-count/decision-count.component.css:29] — low, fix-risk low, in-story.
- [x] [Review][Patch] AC 3's seam test projects a plain `span`, not a "Job"-style `status-pill` [web/src/app/shell/shared-components.spec.ts] — low, fix-risk low, in-story.
- [x] [Review][Patch] Rule 2: the decision log's address and its `log` feature check are written twice (`option-block`, `approve-notice`), and 11.6's no-answer notice needs a third; one helper [web/src/app/decisions/option-block.component.ts:19, web/src/app/decisions/approve-notice.component.ts:11] — low, fix-risk low, in-story.
- [x] [Review][Patch] Focus does not return to Approve in a browser that does not focus a button on click (Safari on a Mac and an iPad, which AD-22 checks at the rehearsal): the step records `body` as its opener. Approve takes focus as it is pressed [web/src/app/decisions/option-block.component.html:37] — low, fix-risk low, in-story. (11.6's Confirm opens the same step and needs the same; the step's doc says so.)
- [x] [Review][Patch] An address change with the step open keeps the step of the first decision over the next one; the uid change drops the asking option [web/src/app/decisions/decision-view.component.ts:97] — low, fix-risk low, in-story.
- [x] [Review][Patch] The partial path "back while pressing" is pinned for an applied answer only; a press with no answer after the back-link has no test [web/src/app/decisions/decision-detail.spec.ts:1478] — low, fix-risk low, in-story.
- [x] [Review][Patch] The lead "Recorded." versus "Done." (Design Note (f): the `leave-as-is` label) is not told apart from "no effect line" by any test [web/src/app/decisions/decision-detail.spec.ts:1553] — low, fix-risk low, in-story.
- [x] [Review][Defer] A press in flight is not visible to the other actions: an action that 11.6 or Epic 16 starts during an Approve moves `epoch` and the Approve answer is dropped with no notice, mark or guide event [web/src/app/decisions/approve-press.ts:119] — deferred: DW-345, medium, fix-risk low, in-epic, `routed owner=11-6-confirm-a-job-in-its-row-with-progress-and-its-result` (no Confirm exists yet; 11.6 plans the exclusion).
- [x] [Review][Defer] DW-337 holds only with the guide hidden: Epic 4's guide strip is wider than a 320 px page (327 and 367 px) [web/src/app/guide/**] — deferred: DW-346, medium, fix-risk low, out-of-footprint (Epic 4's files are import-only here), `escalated owner=burndown`.

Rejected:
- `low` Sign-out does not clear the root press, notice and marks (blind 1, edge 5): a sign-out and sign-in on one tab without a reload, by the same shared account on the demo; the fix adds a branch to the record.
- `low` The progress line rewords again after a reopen during a press (blind 6, edge 11, auditor 4): needs the back-link, a reopen and a press over 10 s (the server answers in about 5 s); the fix adds a start-time input to the shell's `progress-line`.
- `low` The `gone` fixture and `errorStatus` are unused and the 404 refusal is not answered over HTTP in the gallery (blind 9): tier 1 pins `not-found` on the refused path, and the generated client maps every non-2xx body the same way.
- `false` The stack spec measures no 44 px on home (blind 10, second half): the stack lists no `log`, so the notice holds no control and the count none; AC 5's 44 px are the step's buttons and Approve, which the stack spec measures.
- `false` A 2xx answer without `data`, `moved` or `effect` throws (edge 1): `PressAnswer` requires every field (contract), and the server is built to it.
- `low` A call that never settles keeps `busy` (edge 2): the spec forbids a screen deadline (Design Note (c)); the gateway ends any call at 60 s.
- `low` After 409 `changes-stopped` Approve can show for one status read (edge 3): a press there is refused again and nothing sends by itself; the fix adds state.
- `low` A failed answer clears earlier marks before their 10 s (edge 4): the spec names `answered(moved, {count:false})` for a failed answer.
- `false` `asksFirst` with a null amount (edge 7): an option asks first only at an amount of the setting or more, so an asking option always serves one.
- `low` "Try again" overtaken by a version-move load clears the press before the new answer (edge 8): needs a version move inside the retry's call; the next load draws the decision a moment later and nothing is sent.
- `false` The refetched decision no longer lists the pressed option (edge 9): option ids are fixed names per kind (AD-28).
- `low` Focus falls to the page after agree (edge 10): Design Note (i), DW-323's ruling.
- `low` A wall clock moved backward stretches the 10 s rule (edge 12): needs a clock change inside the ten seconds after an answer; the fix changes the time source.
- `false` The shell re-sends a 401-refused Approve after renewing the token (edge 14): a 401 is refused before the API writes a press record, so the server sees one press.
- `low` Without the `log` feature, the no-answer notice drops the sentence "The decision log shows whether your action was applied." with the link (auditor 1): Design Note (g) sends the pointer through `failure-notice`'s `decisionLog`, which draws the sentence and the link together, and a sentence about an absent log would claim what the product does not show (AD-14).
- `low` `progress-line` shows catalog words through `fill` instead of the `ocuText` pipe (auditor 6): the pipe's whole body is that `fill` call; output and existing callers unchanged.
- `low` The refusal notice draws "Not applied." as body text, not a lead (auditor 7): Design Note (f).

After the patches: `npm run lint` green; `npm test` 619 unit tests and 266 tool tests pass; gallery (Chromium, light and dark) `decision-detail` 110, `decision-list` 54, `shared-components` 42 and `kpi-tiles` 24 pass. Files the review added or changed outside the spec: `web/src/app/decisions/decision-log.ts` (new), `decision-view`, `option-block`, `approve-notice`, `decision-count` CSS, `shell/changed-figures.ts`, `shell/large-amount-step.component.{ts,html}`, and the specs `decision-detail.spec.ts`, `shared-components.spec.ts`, `changed-figures.spec.ts`, `contract-examples.test.mjs`, `components/decision-detail.spec.ts`, `browser/decision-list.spec.ts` (header comment only).

## Spec Change Log

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 41 rows (some rows cover two findings that share a root cause) — high 0, medium 3, low 34, false 3, maybe-false 1
- findings:
  - `[low]` `[reject]` Blind 1: an applied answer that arrives after a reset or another action starts shows nothing — `send` drops it when `epoch` moved; this is the spec's rule ("Press states clear when `epoch` moves"; the home notice goes on a reset), and a reset makes the press moot. The Approve that returns is the reset decision's own. Not worth guards.
  - `[low]` `[reject]` Blind 2: `actionStarted` inside the one-macrotask replay window cancels the replay — needs a second action to start within 0 ms of an answer; no such caller exists (11.6 starts after a press ends).
  - `[low]` `[reject]` Blind 3: focus after Agree falls to body — Design Note (i), DW-323's ruling: focus stays where the browser leaves it.
  - `[low]` `[reject]` Blind 4: `ProgressWords` allows neither `text` nor `served` — the spec asks for both optional; every caller passes one.
  - `[low]` `[reject]` Blind 5: `DECISION_LOG_PATH` and the `log` feature check written in two components — two one-line uses; a shared helper adds a public export for no named divergence.
  - `[low]` `[reject]` Blind 6: `asksFirst` true with a null amount opens a blank step — the contract serves an amount for every asking option (`open` example), so not reachable.
  - `[low]` `[reject]` Blind 7: catalog wording of `press.progress.later` and the hard-coded rule line — wording is EXPERIENCE's and pinned to the setting by `press-words.test.mjs` (Design Note (b)).
  - `[low]` `[reject]` Blind 8: 768 px boundary untested — the sweep covers 767 and 1024; the rule is `width < 48rem`, pinned by the `(width < 48rem)` mutation.
  - `[low]` `[reject]` Blind 9: no direct unit tests of `ApprovePress` and `HomeNotice` — covered through the real roots in `decision-detail.spec.ts`; the two paths named are pinned by the tests added in this pass.
  - `[low]` `[reject]` Blind 10: long comment lines and a double blank line — cosmetic.
  - `[low]` `[reject]` Edge 1: when the answer arrives while home is already open, `toHome()` is a same-URL navigation and the list reloads on the next version poll (2 s) — the frame's version move is the reload mechanism (AD-14); a window of one poll only on the back-while-pressing path.
  - `[low]` `[reject]` Edge 2 and 15: after 409 `changes-stopped`, `pressed` is cleared before the refresh settles, so Approve can show for one read — a repeat is refused by the server again, and nothing sends by itself.
  - `[low]` `[reject]` Edge 3: an applied answer after a reset gets no result — same as Blind 1.
  - `[low]` `[reject]` Edge 4: browser Back to another decision with the step open leaves the step up — the step shows its own option and amount, so agreeing sends what it shows; a view left to home clears it on destroy.
  - `[low]` `[reject]` Edge 5: a carried press naming an option the re-read decision no longer serves — `clear(uid)` runs when the reload answers.
  - `[low]` `[reject]` Edge 6 and 14: a `failed` answer calls `answered([], {count:false})`, which clears earlier marks — the spec names exactly this call; earlier marks were already on a 10 s timer from `actionStarted`.
  - `[low]` `[reject]` Edge 7 and Blind 3 duplicate: replay cancelled by `actionStarted` in the replay window — as Blind 2.
  - `[low]` `[reject]` Edge 8: the opener is `body` in a browser that does not focus a button on click — Chromium and Firefox focus it; the matrix row is measured in Chromium. Reopen if Safari matters.
  - `[low]` `[reject]` Edge 9: asksFirst with a null amount — as Blind 6.
  - `[low]` `[reject]` Edge 10: an outcome other than `failed` is treated as applied — the contract's enum has two values.
  - `[low]` `[reject]` Edge 11: no focus target after Agree — as Blind 3.
  - `[low]` `[reject]` Edge 12: the stack tier has no refused or went-back test — the gallery rows pin both; the stack spec is the Rule 3 evidence for the press, with no new block (DW-314).
  - `[false]` `[reject]` Edge 13 (claim: "the list loads again" on the went-back path): the list reloads in place on the next version poll and on any fresh mount; the matrix row for this path asks for the notice and one send.
  - `[false]` `[reject]` Edge 14 (claim: "marks clear at max(now, markedAt + 10 s)") — the claim holds for `actionStarted`; `answered` replacing the marks is the spec's own rule.
  - `[maybe-false]` `[reject]` Edge 16/Gap hermeticity: the gallery count-fill read during the 2 s fade — passed in four full runs; would be low if true.
  - `[medium]` `[patch]` Gap 1: no test pinned the epoch clearing of a failed or no-answer press, nor a late answer after a reset, and the existing "next action" test was vacuous — removing the epoch comparison left every spec green. Added "takes the failure notice of a press with no answer away when the next action starts ..." and "drops an answer that arrives after a reset ..." to `decision-detail.spec.ts`; both red under the mutations now in `## Verification`.
  - `[medium]` `[patch]` Gap 2: the count-only replay of the mark was unpinned — added the `shared-components.spec.ts` case; red without the clause.
  - `[medium]` `[patch]` Gap 3: `noticeOf` assertions on the decision route could not fail for the failed and stopped rows — both now read `HomeNotice.notice()`; `contract-examples.test.mjs` "no two answers share an object" now asserts on the mutated copy.
  - `[low]` `[patch]` Gap 4: missing `mutation:` lines for AC 1 (notice and mark), AC 3 (agreed once, focus) and AC 4 (once, no amount formatting) — applied, red, restored (`cmp` identical); lines written under `## Verification`.
  - `[low]` `[patch]` Gap 5: the gallery "changes stopped" row set the stopped status before the press, so a status poll between the flag and the click could remove Approve — the instance now reports stopped from the press on (`approve.stops`).
  - `[low]` `[reject]` Gap 6: `querySelector('b')` null for served markup — the text equality beside it has the force.
  - `[low]` `[reject]` Gap 7: "Refetch held" is pinned by the gallery spec with the real `Frame`; the unit rows stub `Frame` and pin the hold call.
  - `[false]` `[reject]` Gap 8: gallery count-fill contrast read during the fade — the fill is `--color-highlight` under ink text, measured for AA by the same helper in both schemes; four green runs.
  - `[low]` `[reject]` Intent 1: moved KPI tiles are not checked end to end in the composed app — `changed-figures.spec.ts` renders the real `kpi-grid` with `appConfig`'s provider and the real press fills the record; the composed home has no second wiring to test.
  - `[low]` `[reject]` Intent 2: refusal shows the catalog text, not the served message — `common.error.not-open` is the spec's chosen source (Design Note (f)); the fixture message equals it.
  - `[low]` `[reject]` Intent 3: "Recorded." comes from the `leave-as-is` label — Design Note (f).
  - `[low]` `[reject]` Intent 4: failed outcome with a non-empty `moved` would mark tiles — the spec's `answered(moved, {count:false})`; the contract's failed example serves none.
  - `[low]` `[reject]` Intent 5: the width sweep hides the guide strip, whose overflow is Epic 4's — recorded as a risk in Auto Run Result.
  - `[low]` `[reject]` Intent 6: the stack spec answers Approve from the contract example — Epic 10's server is not on this branch; the spec names this.
  - `[low]` `[reject]` Intent 7: the rule line is a catalog constant — Design Note (b).
  - `[low]` `[reject]` Intent 8: "the next action" has only Approve as caller — `actionStarted` is the seam for 11.6.

## Design Notes

**Governing ADs:**
- AD-9 and AD-10: the press carries the option and the amount shown; one command at a time; one refusal message; the screen asks first at a large amount.
- AD-11: changes stopped means no Approve.
- AD-14: the generated client only; the state version; no refetch while the large-amount question is open (`Frame.pause`).
- AD-15: served text unchanged; fixed words from catalogs.
- AD-18: Angular; the step is a native dialog.
- AD-22: tier 1, then browser.
- AD-23: built against the contract while Epic 10 builds the server.
- AD-28: `asksFirst`/`agreeLabel`/`progressText` on the shape.
- Conventions rows "Step 2a calls and the press deadline", "Errors on the wire" and "Shared screen components".

**Decided in-stage:**
- (a) **The press outlives the view.** `ApprovePress` is root-scoped. The back-link works during a press, and the result shows on home (EXPERIENCE `back-link`). An applied or refused answer opens home at the top wherever Sam is. A failed or no-answer state stays with its uid until the next action, a reset or a reload. While a press is in flight no Approve is offered anywhere (AD-10).
- (b) **The threshold sentence.** No field serves "Amounts of {the setting's value} or more ask first." (EXPERIENCE L448). The setting is not changeable (`settings.json`, `changeable: false`), and only its declaration writes it. So the catalog holds the sentence EXPERIENCE L674 gives, and `press-words.test.mjs` pins it to the setting's served value and to the declaration's default. A contract field would be a cross-epic change for no reader-visible gain.
- (c) **Press deadline (Epic 1 A-13).** The screen adds no deadline of its own. The contract's one deadline is the server's 45 s (`no-outcome` 503), at least 10 s under the gateway's 60 s, and the gateway ends any longer call with a 5xx. The "no answer" state starts when the call ends without a `PressAnswer` and without a refusal code: `no-outcome`, `internal`, any other error status, or a refused or dropped connection. Retro A-11's partial paths are the rows No answer, Refused and Stopped mid-press, plus "never repeats" in every row.
- (d) **Refused, failed and stopped.** 404 `not-found` takes the refused path, because "gone from the list" is a refusal (EXPERIENCE "Conflict: refused"). A `failed` outcome keeps its notice in the pressed block even after the refetch turns the view failed (the block draws its action row while `press` is set). 409 `changes-stopped` shows no notice: the banner says why (`codes.json`).
- (e) **The count's fill copies the tile's.** The fill and its 2 s keyframes are copied from `kpi-tile.component.css:51-68`, because component styles are scoped and Epic 4's files may not change (DESIGN L203: `decision-count-changed` extends `kpi-tile-changed`). The "Changed" pill reuses `kpis.tile.changed`. The count is marked after an applied Approve only.
- (f) **Notice words.** The lead is "Recorded." when the chosen option carries `leave-as-is`, else "Done.". "Nothing was changed." for a leave-as-is choice is part of the served sentence (AD-15), and the screen adds no words when `effect` is empty. The refusal notice shows `common.error.not-open` whole, which begins with its lead "Not applied.". This keeps the one message, with no split.
- (g) **The decision log link.** The log view is Epic 17's, at `#/log` (the "Other views" entry's address, `VIEW_ENTRY_ORDER.decisionLog`). The links show only while `features` lists `log` (AD-14: an absent feature's surface is absent). The no-answer pointer goes through `failure-notice`'s existing `decisionLog` input.
- (h) **Guide.** `approve-pressed` is reported when the call is sent, because "Go back" changes nothing and is not a press. Its detail is `{uid, title, option}`. The `approve-applied` detail is `{uid, title, figure, before, after}` from the first effect line, or nulls (`events.ts` doc).
- (i) **Focus.** The dialog's first control, "Go back", takes focus through `showModal`. Go back and Escape give focus back to the opener. After agree, the opener becomes the progress line, and focus stays where the browser leaves it (DW-323's ruling).
- (j) **DW-337.** One breakpoint, `(width < 48rem)`, matches DESIGN's "a narrower page wraps", with no second layout. Below it the note column and the deadline flow under their line. The 1024 layout is unchanged, so 11.2's measurements hold.
- (k) **Live regions (owner action item).** The shell's components are used as they are. The open item, that text inserted together with its `role=status` host may not be announced, stays the owner's, and this story adds no second pattern.

- (l) **Decided in-stage (implement).**
  - The `approve-pressed` detail's `option` is the option's id (`cancel`), the stable value; the `approve-applied` detail is the API's display text.
  - The step's dialog is shown after its buttons are drawn (`afterNextRender`) and "Go back" is focused explicitly, because Chromium puts focus on the dialog itself when the buttons are not drawn yet.
  - A refusal, a stop and a refused connection are told apart by the error's `code` alone (`not-open`, `not-found`, `changes-stopped`): `lint-screen.mjs` reserves comparisons with `.status` to `src/app/shell/`.
  - An answer that arrives after the epoch moved (a reset or a later action) is dropped, apart from a stop, which still refreshes the frame.
  - While a decision carries a press (progress, failed, no answer), no block of it holds Approve; "Try again" reads the decision and drops the press once the decision has answered. The press never repeats.
  - `ocu-decision-count` draws `ocu-approve-notice` only while a notice exists, so the count slot stays an empty element before the load answers (`decisions.spec.ts` unchanged).
  - `button-secondary` passes `served` through as `button-primary` does, so one `ProgressWords` value works in both; the `.spoken` rule is `decisions/spoken.css`, shared by `option-block` and `approve-notice`.
  - The 320 px sweep measures the screen's own views with the guide hidden: the guide strip's "Next" line and its push button (Epic 4's files) are wider than a 320 px page (327 and 367 px) and stay Epic 4's to fix.

**Server half (Epic 4 A-6):** the change item's own KPI read (Story 4.1 AC 2), the `moved` ids it serves (KPI names, such as `OcuExpiredUnits`), and the leave-as-is sentence with "Nothing was changed." are Epic 10's (Story 10.5). Nothing is built for them here.

**Integration ACs:** AC 1 (`decision-view`, `decision-count`), AC 2 (Epic 4 `kpi-grid` through `KPI_CHANGED`), AC 3 (the seam for 11.6).

**Consumed-by:**
- 11.6: `ocu-large-amount-step` with a "Job" pill; `ChangedFigures.actionStarted`, `answered` and `epoch`; the `press.*` words; `served` progress.
- Epic 16 (Settings change): `ChangedFigures`, and `press.progress.later` and `press.notice.*`.
- Epic 17: the `#/log` address, which the notice links to.
- Epic 19: the `approve-pressed` and `approve-applied` details.

**Consumes:**
- From 11.2: `option-block`'s `approve` output and action row; `decision-detail`; `decision-view`.
- From 11.1: `decision-count`, `DecisionListAnswer` and `contract-examples`.
- From the shell: `Frame` (`pause`, `pressStarted`, `refresh`, `features`), `ScrollKeeper.toHome`, `Session.status`, `progress-line`, `button-primary`, `button-pair`, `result-notice` and `failure-notice`.
- From Epic 4: `KPI_CHANGED`, `kpis.tile.changed`, `Guide.report` and `GUIDE_EVENT`.
- `ShellApi.approveDecision`.

**Footprint extensions:**
- `src/OcuDocket/Text/Press.cls`.
- `web/src/app/shell/{changed-figures.ts,changed-figures.spec.ts,large-amount-step.component.*,progress-line.component.ts,button-primary.component.html,button-secondary.component.html,app.config.ts,shared-components.spec.ts}`.
- `web/tools/{contract-examples.mjs,contract-examples.d.mts,contract-examples.test.mjs,press-words.test.mjs}`.
- `web/components/decision-detail.spec.ts`.
- `web/browser/decision-list.spec.ts`.
- `ci/install-tier/screen.sh` (pass text only).

**Ledger inbox:** DW-337 is addressed by the I/O row "320 px (DW-337)", the DW-337 parts of the `option-block` and `decision-detail` tasks, and the gallery width sweep.

## Verification

**Commands:** Run every command from the worktree root unless it starts with `cd web`. `SCRATCH` is the session scratchpad. Each command runs in its own foreground call with `timeout: 600000`.
- (loop) `cd web && [ -d node_modules ] || npm ci` -- expected: installed, not committed.
- (loop) `cd web && npm run lint && cd .. && python3 -I ci/catalogs.py check && bash ci/tests/catalogs.test.sh` -- expected: green.
- (loop) `cd web && node --test tools/contract-examples.test.mjs tools/press-words.test.mjs` -- expected: pass.
- (loop) `cd web && npx ng test --include=src/app/decisions/decision-detail.spec.ts > "$SCRATCH/u-detail.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `cd web && npx ng test --include=src/app/shell/shared-components.spec.ts --include=src/app/shell/changed-figures.spec.ts > "$SCRATCH/u-shell.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `cd web && npm test > "$SCRATCH/web-unit.log" 2>&1; echo rc=$?` -- expected: rc=0, with `kpi.spec.ts`, `frame.spec.ts` and `decisions.spec.ts` unchanged and passing.
- (loop) `cd web && npm run generate && npx ng build --configuration gallery > "$SCRATCH/gb.log" 2>&1; echo rc=$?`, then one call for each spec: `npx playwright test --config playwright.gallery.config.ts components/decision-detail.spec.ts`, `components/decision-list.spec.ts`, `components/shared-components.spec.ts` and `components/kpi-tiles.spec.ts` -- expected: rc=0, in light and dark.
- (loop) Slot C, compile only:
  - `iris_server_info` (`server: "ocudocket-slot-c"`) must report 2026.1.
  - Then `iris_doc_load` and `iris_doc_compile` of `OcuDocket.Text.Press` with `server: "ocudocket-slot-c"`, `namespace: "SC"`.
  - Expected: clean.
- (loop) Each step in its own call:
  - `TMPDIR="$SCRATCH" bash ci/stack.sh up --name t114`.
  - From `web/`: `OCD_SCREEN_STACK=t114 OCD_SCREEN_URL="<url>/ocudocket/" OCD_SCREEN_USER=… OCD_SCREEN_PASSWORD=… node_modules/.bin/playwright test browser/decision-list.spec.ts`. The account comes from `ci/install-tier/screen.sh:30-31` and is never echoed.
  - `bash ci/stack.sh down --name t114`.
  - Expected: rc=0, none skipped.
- (once) `bash ci/tests/web.test.sh` -- expected: green.
- (once) `TMPDIR="$SCRATCH" bash ci/release-tree.sh "$SCRATCH/d114"`, then `bash ci/install-tier.sh --tree "$SCRATCH/d114" --screen > "$SCRATCH/it-screen.log" 2>&1; echo rc=$?` -- expected: rc=0, with the `decision-list` row passing.
- Mutations (Rule 19), one per AC at least, each recorded here as `mutation: <change> -> <red test>`. Each is applied to a copy-backed file and restored from the copy (`cmp` identical, `git status --short` unchanged). Required ones:
  - mutation: `amountShown` sent as `amount.text` (`approve-press.ts`) -> `decision-detail.spec.ts` "sends the press once, with the option and the amount shown" and "sends the amount shown as the value of the amount, never its text" red (AC 1).
  - mutation: `provideChangedFigures()` removed from `app.config.ts` -> `changed-figures.spec.ts` "resolve KPI_CHANGED to the set of the record of changed figures" red (AC 2).
  - mutation: the dialog's `cancel` handler calls `confirm()` instead of `goBack()` -> `shared-components.spec.ts` "Escape (the cancel event) does what Go back does" and `decision-detail.spec.ts` "goes back with Escape the same way" red (AC 3).
  - mutation: `Frame.pause()` not taken (`large-amount-step.component.ts` holds a no-op) -> `shared-components.spec.ts` "stays closed and holds nothing until it opens" and `decision-detail.spec.ts` "opens the step ... and calls nothing" and "holds the frame while the step is open" red (AC 3).
  - mutation: "Try again" also calling `approveDecision` (`decision-view.component.ts` `retry`) -> `decision-detail.spec.ts` "Try again only reads the decision" (four no-answer rows) and "keeps its notice when the refetch turns the decision failed" red (AC 4).
  - mutation: the 10 s clear rule replaced by an immediate clear on `actionStarted` (`changed-figures.ts`, `wait = 0`) -> `shared-components.spec.ts` "clears the marks ten seconds after they were set when the next action starts at 3 seconds" red (AC 4).
  - mutation: the `(width < 48rem)` rule disabled in `option-block.component.css` and `decision-detail.component.css` (`width < 0rem`) -> gallery `components/decision-detail.spec.ts` "DW-337: the open decision ..." and "DW-337: the withNotes decision ..." red at 320 px.
  - mutation: the step's rule line colored `neutral-soft` instead of `ink-muted` (`large-amount-step.component.css`) -> gallery `components/decision-detail.spec.ts` "Approve on the recommended option opens the step" red (AC 5).
  - mutation: the second answer's count-only replay clause removed (`changed-figures.ts` `answered`) -> `shared-components.spec.ts` "replays the fill of the count when a second answer marks the count again with no moved KPI" red (AC 1, count mark).
  - mutation: `answered(answer.moved, { count: true })` sent as `count: false` on applied (`approve-press.ts`) -> `decision-detail.spec.ts` "opens the home view at the top with the success notice above the count, and the count marked" and "marks the moved KPI and the count in the record ..." red (AC 1, notice and mark).
  - mutation: `current` ignoring the epoch (`approve-press.ts`) -> `decision-detail.spec.ts` "takes the failure notice of a press with no answer away when the next action starts, and offers Approve again" red; the `epoch !== epoch` early return removed -> "drops an answer that arrives after a reset ..." red (AC 4, epoch clearing).
  - mutation: a second `approveDecision` sent in the `catch` of `send` (`approve-press.ts`) -> `decision-detail.spec.ts` the four "leaves the failure notice with the pointer to the decision log after ..." rows red (AC 4, never more than once).
  - mutation: the amount formatted on the screen (`option.amount?.text.toLocaleString()` in `approve-press.ts`) -> `npm run lint` red, "a date or time formatted outside src/app/shell/clock-time.ts" (AC 4, no formatting of an amount).
  - mutation: `agreed` emitted twice in `confirm` (`large-amount-step.component.ts`) -> `shared-components.spec.ts` "agree closes it, emits agreed once however often it is pressed ..." red; `goBack` closing with `close(false)` -> "\"Go back\" closes it, emits wentBack once ... gives focus back to the opener" and "Escape (the cancel event) does what \"Go back\" does" red (AC 3).
  - Each was applied to a copy-backed file, the specs run, and the file restored from the copy (`cmp` identical, `git status --short` unchanged).
- (QA) Tests added by the QA stage (gaps only; each mutation applied to a copy-backed file, run, restored, `cmp` identical, `git status --short` unchanged):
  - `web/src/app/decisions/decision-detail.spec.ts` (QA), describe "the result on the home view (QA)", five tests; `web/components/decision-detail.spec.ts` (QA), two tests tagged "(QA)", light and dark.
  - mutation: the notice takes focus (`approve-notice.component.ts` sets `tabindex=-1` and focuses `ocu-result-notice` after each render) -> `decision-detail.spec.ts` "takes no focus for the notice: it is a polite status region ..." red (announced without taking focus).
  - mutation: `HomeNotice.notice` also drops the notice when `Frame.version()` moves (`home-notice.ts`) -> `decision-detail.spec.ts` "keeps the notice and the mark while the list loads again for a version move ..." red, and gallery "(QA) after an applied answer a state version move loads the list again in place ..." red (notice stays until the next action).
  - mutation: `decision-count.component.ts` marks the count when its text changes -> `decision-detail.spec.ts` "marks nothing when the count changes for a version move that no press of this screen made" red, and gallery "(QA) a count that changes for a version move no press of this screen made is not marked ..." red (figures moved by someone else are never marked).
  - mutation: `ChangedFigures.clearNow` leaves `counted` set (`changed-figures.ts`) -> `decision-detail.spec.ts` "keeps the Changed pill on the count until the next action and ten seconds, whichever is later, and then draws it plain" red (the count's pill follows the record: 3 s action, 10 s later).
  - mutation: `[busy]` bound to `carriedPress() !== null && press.busy()` (`decision-view.component.html`) -> `decision-detail.spec.ts` "offers Approve nowhere while a press is in flight, on another decision as well, and again once the answer is in" red (no option anywhere holds Approve).
- (Review) Tests added or changed by the code review. Mutations applied to the patched files in four batches, each batch touching disjoint paths, every named test red and nothing else red but the tests of the same path; each file restored from its copy (`cmp` identical, `git status --short` and the diff hash unchanged):
  - mutation: the replay put back on the next macrotask again (`changed-figures.ts` as before the review) -> `shared-components.spec.ts` "replays the fill of the count when a second answer marks the count again with no moved KPI" and "takes a figure that is already marked out and puts it back two animation frames later ..." red, and `changed-figures.spec.ts` "draws the fill again for a figure that a second answer moves while it is still marked" red (AC 2, the replay).
  - mutation: the replay removed (`again = false` in `answered`) -> gallery `components/decision-detail.spec.ts` "a second answer that marks the count again while it is still marked fades its fill once more ..." red, light and dark (the replay in the browser).
  - mutation: the `changesStopped` effect in `decision-view.component.ts` does nothing -> `decision-detail.spec.ts` "closes with nothing sent when changes stop while it is open, and no block holds Approve" red (AD-11).
  - mutation: `press.back()` removed from the view's destroy hook -> `decision-detail.spec.ts` "holds the frame while the step is open and lets go when the view is left ... and the step is gone for good" red.
  - mutation: `press.back()` removed from the uid-change effect -> `decision-detail.spec.ts` "closes with nothing sent when the address names another decision while it is open" red.
  - mutation: `option-block`'s `pressApprove` focuses nothing -> `decision-detail.spec.ts` "gives focus back to Approve after \"Go back\" when the press itself left Approve unfocused, as a click does in Safari" red (AC 3, focus back to the opener).
  - mutation: the step opens on `option.amount !== null` instead of `option.asksFirst` (`approve-press.ts`) -> `decision-detail.spec.ts` "asks first by asksFirst alone: an option with an amount that does not ask first is sent at once with the amount shown" red (AC 4, no comparison of an amount; lint has no comparison rule, so this test is the clause's pin).
  - mutation: the lead chosen by `answer.effect.length === 0` (`approve-press.ts`) -> `decision-detail.spec.ts` "says \"Done.\" for an option that is not leave-as-is, even when the answer states no effect line" red (Design Note (f)).
  - mutation: `approve-applied` reported before the `failed` branch (`approve-press.ts`) -> `decision-detail.spec.ts` "leaves the failure notice where Approve was, with no pointer to the log, marks no count, and never gives Approve back" red.
  - mutation: a press with no answer leaves nothing on its decision (`pressed.set(null)` in place of the no-answer view) -> `decision-detail.spec.ts` "keeps a press with no answer on its decision when the reader went back ..." red, with the no-answer rows (partial path: back while pressing).
  - mutation: `ocu-approve-notice` moved inside the load's `@if` (`decision-count.component.html`) -> `decision-detail.spec.ts` "shows the notice above the count slot while the list is still loading, and after the list fails to load" red.
  - mutation: a `.changed` class on the notice's sentence (`approve-notice.component.html`) -> `decision-detail.spec.ts` "takes the notice away on a reset, and marks nothing for the figure inside it" red (never a mark inside a notice).
  - mutation: `aria-describedby` removed from the step's dialog -> `shared-components.spec.ts` "shows the projected pill (a \"Job\"-style status pill), the name, the amount ..." red and gallery "Approve on the recommended option opens the step ..." red, light and dark.
  - mutation: the count's `.changed` margin as before the review (pill at the row's 20 px gap) -> gallery "the count carries the changed look after an applied answer ..." red, light and dark (DESIGN `pillGap` 8 px).
  - mutation: `pressAnswers` returns its answers without `structuredClone` -> `contract-examples.test.mjs` "pressAnswers: no two answers share an object ..." red.

**Shared surfaces:**
- The catalog roster (`strings.ts`, `ci/catalogs.py dump`).
- `ProgressWords` and `progress-line`/`button-primary` inputs (`shared-components.spec.ts`, and every `[progress]` caller).
- `app.config.ts` providers (`KPI_CHANGED` was empty by default: `kpi.spec.ts` and `kpi-tiles.spec.ts` must still pass).
- `option-block`'s pill DOM and `aria-labelledby` ids (`decision-detail.spec.ts`, the gallery).
- `decision-count`'s DOM, including the 11.1 first-view measurements, which have no notice.
- The decisions harness providers.
- The gallery `stray` collector.
- The `screen.sh` pass text.

Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Approve works from an opened decision. A root `ApprovePress` opens the shared `ocu-large-amount-step` for an option that asks first, sends `approveDecision` once with `{optionId, amountShown}`, shows the served progress words (reworded once after 10 s), and routes the answer: applied or refused goes home at the top with a notice above the count, failed or no answer keeps the failure notice in the pressed block, and a stopped press refreshes the frame with no notice. The root `ChangedFigures` record marks the count and, through Epic 4's `KPI_CHANGED` token provided in `app.config.ts`, the moved KPI tiles. DW-337 is fixed below `48rem`. Server half (Epic 4 A-6): Epic 10's.

**Files changed.**
- `src/OcuDocket/Text/Press.cls`: new `press.*` catalog.
- `web/src/app/shell/`: `changed-figures.ts` (+ spec), `large-amount-step.component.*`, `progress-line`/`button-primary`/`button-secondary` served words, `app.config.ts` provider, `shared-components.spec.ts`.
- `web/src/app/decisions/`: `approve-press.ts`, `home-notice.ts`, `approve-notice.component.*`, `option-pills.component.*`, `spoken.css`, and edits to `option-block`, `decision-detail`, `decision-view`, the harness and `decision-detail.spec.ts`.
- `web/src/app/decision-count/`: notice slot, the fill and the "Changed" pill.
- `web/tools/`: `pressAnswers`, `press-words.test.mjs`, `contract-examples` test.
- `web/components/decision-detail.spec.ts`, `web/browser/decision-list.spec.ts`, `ci/install-tier/screen.sh` (pass text only).

**Footprint extensions** (outside `decision*/` and `strip/`): the shell files, `web/tools/*`, `web/components/decision-detail.spec.ts`, `web/browser/decision-list.spec.ts`, `ci/install-tier/screen.sh`, `src/OcuDocket/Text/Press.cls`.

**Review.** Four layers, 41 triage rows (high 0, medium 3, low 34, false 3, maybe-false 1). Patched: 3 medium (epoch clearing and late answer after a reset unpinned, count-only replay unpinned, vacuous notice assertions) and 2 low (missing mutation lines, a stop-flag race in the gallery row). Deferred: none. Rejected: every other finding, each with its reason in the Review Triage Log.

**Follow-up review recommended: true.** Two or more medium entries were patched (3 medium, 2 low). The patches are tests only, each red under a named mutation; the unverified risk is that the press and notice rows still rest on the stubbed `ShellApi` until Epic 10's server answers them.

**Verification.** `npm run lint`, `catalogs.py check`, `catalogs.test.sh`: green. Node tests 50 and 266: pass. `ng test`: 607 passed. Gallery build, then Playwright `decision-detail` 104, `decision-list` 54, `shared-components` 42, `kpi-tiles` 24, light and dark: pass. Slot C (IRIS 2026.1): `OcuDocket.Text.Press` loaded and compiled clean. Stack `t114` spec `decision-list.spec.ts`: 14 passed, none skipped, stack removed. `ci/tests/web.test.sh`: 30 PASS, 0 FAIL. Install tier `--screen` on the release tree: all checks passed, with the `decision-list` row passing.

**Residual risks.**
- Epic 4's guide strip is wider than the page at 320 px with the guide on (Next line 327 px, push button 367 px); the DW-337 sweep hides the guide, and the overflow is Epic 4's to fix.
- Dialog focus return uses the element that had focus; a browser that does not focus a button on click (Safari) would return it to the page.
- The press is answered only from contract fixtures until Epic 10's server is merged.
