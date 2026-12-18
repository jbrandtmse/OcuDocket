---
title: 'Confirm a job in its row, with progress and its result'
type: 'feature'
created: '2026-12-06'
status: 'done'
baseline_revision: 'ffb49c01da0a12daf5ff70777b6bb60ae14b169b'
baseline_commit: 'ffb49c01da0a12daf5ff70777b6bb60ae14b169b'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-11-context.md'
  - '{project-root}/_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/DESIGN.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** Confirm in a job row is inert: `ocu-job-row` emits `confirm` and nothing listens (Story 11.5, Decided (k)). Sam cannot finish a job. There is no large-amount guard, no progress, no result in the row, and no mark on the KPI figures the job moved. Also, a press in flight is not visible to other actions (DW-345). An action started during an Approve moves `ChangedFigures.epoch`, so the Approve answer is dropped with no notice, no mark and no guide event.

**Approach:**
- **The press.** A root `ConfirmPress` in the strip area takes the row's Confirm.
  - A job that asks first opens the shared `ocu-large-amount-step` with the "Job" pill.
  - Then it sends `confirmJob(uid, {amountShown})` once and routes the answer into the row: progress in place of the action line, then the notice above the restored action line.
  - If the job has left the strip, the notice stands alone in the place the row had.
- **Exclusion (DW-345).** A new root `PressLock` in the shell lets one press of the screen be in flight at a time. `ApprovePress` and `ConfirmPress` both take it, and while it is held neither Approve nor Confirm is offered.
- **Reuse.**
  - Marks go through 11.4's `ChangedFigures`.
  - The notice reuses `ocu-approve-notice`, through a new `notice` input.
  - The refusal and stop helpers are 11.4's.
  - The guide hears `confirm-pressed` and `confirm-applied` through Epic 4's `Guide`.

## Boundaries & Constraints

**Always:**
- **Served text unchanged (AD-15).** Show these as served: the job's `title`, `figures`, `amount.text`, `agreeLabel` and `progressText`, and the answer's `sentence`, `effect` texts and `remaining`. Fixed words come from catalogs. Never format, parse, compare or add an amount. `asksFirst` alone decides whether the step opens.
- **Request body.** It is `{amountShown: job.amount?.value ?? null}`, from the job the press was made on (AD-10).
- **One press at a time (AD-10, DW-345).** A Confirm is sent once. Nothing repeats it: not "Try again", a second click, a refetch, nor leaving and coming back. While any press of the screen is in flight (Approve or Confirm), no row holds Confirm, no option holds Approve, and nothing stands in either place.
- **Frame calls.**
  - Call `Frame.pressStarted()` when a press is sent.
  - The step holds `Frame.pause()` while it is open, as built.
  - After an answer that is applied, failed or refused, or a stop, call `Frame.refresh()`, the shell's refetch. The strip then reloads through its `versionedLoad` when the version moves. No area refetches by itself.
- **Live regions.** Use the shell's components as they are: `ocu-progress-line`, `ocu-result-notice` (through `ocu-approve-notice`) and `ocu-failure-notice`. There is no second pattern. Nothing moves focus, except that the step takes focus and gives it back.
- **Edits outside `strip/` and `decisions*/`.** Shell files are edited additively only. Epic 4's `kpi/` and `guide/` files are only imported.

**Never:**
- Write or stub server code. Edit `contract/**` or a contended path.
- Add a client-side deadline (Design Notes (c)). Mark the decision count after a Confirm. Mark a figure inside a notice, or a figure moved by someone else.
- Claim an outcome on "no answer": no "Failed" pill, and no "confirmed" pill.
- Run tests on the dev slot, or add a run block to `ci/install-tier/screen.sh` (DW-314).

## I/O & Edge-Case Matrix

Strip fixtures come from `stripAnswers`, answers from `confirmAnswers`, and error bodies from 11.4's `pressAnswers`. Unless a row says otherwise:
- The strip is `mustShip`, and the job is `remove-expired-stock__all` (`asksFirst: true`, `amount` "$19,302.50").
- The viewport is 1024×768, `features` lists `decisions`, `strip` and `log`, and changes are not stopped.

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Asks first | Press Confirm, with the rows closed, and again with them open | The native modal step shows, in order: the neutral "Job" pill, "Remove expired stock" in title, "$19,302.50" in figure-lg, the rule line, then "Go back" and "Agree to remove $19,302.50". Confirm took focus as it was pressed, and focus is now inside the dialog. No call is made. The rows' open state is unchanged | none |
| Went back | "Go back", or Escape | The step closes and focus is on Confirm again. No `confirmJob` call and no guide event | none |
| No ask | `noAsk` (`asksFirst: false`, amount still served) | No step. One call at once with `{amountShown:"19302.50"}` | none |
| In progress | Agree; the answer is held | One `confirmJob("remove-expired-stock__all", {amountShown:"19302.50"})`. In the same render, the progress line "Removing 7 lots…" stands in the action line's place (`grid-column: 2 / -1`), and open rows stay open. No row holds Confirm and no option anywhere holds Approve. `confirm-pressed` is reported once with `{uid, title, rowsOpen}`. `pressStarted` is called | A second agree or click sends nothing |
| 10 seconds | Held for 10 s | The words change once, to "Still working. This usually takes about 5 seconds." | none |
| Done, still holds | `withMoved`; then the version moves and the strip answers `confirmed` | The success notice stands in the row, above the restored action line: "Done.", "You confirmed "Remove expired stock".", "Expired stock: 5,091 units → 1,766 units." (read as "from … to …"), then "See it in the decision log". The success-tone "confirmed" pill with its check stands in Confirm's place. `OcuExpiredUnits` is marked in `ChangedFigures`; the count is not. `confirm-applied` is reported with `{uid, title, figure:"Expired stock", before:"5,091 units", after:"1,766 units"}`. `Frame.refresh` is called once. After the reload the figures read "0 lots · 0 units · $0.00", and the notice and the pill stay | none |
| Served example | `applied` (the contract's example) | The effect reads "Expired stock: 8 lots → 1 lot." as served. Nothing is marked (`moved` is empty) | none |
| Left the strip | `withMoved`; then the strip answers `jobLeft` | There is no job row. The notice stands alone in the place the row had (before the list row), with a row's padding and dividing line. It stays until the next action starts, a reset or a reload | none |
| Failed | `confirmAnswers.failed`; then the strip answers `failedConfirm` | The failure notice stands in the row, with no log pointer, and the warning-tone "Failed" pill stands in Confirm's place. Confirm never returns. After the reload the row shows the served failure sentence as well, and the notice stays. "Try again" calls `getStrip` once and never `confirmJob`. Once the strip answers, the notice goes and the row reads as served (failed) | none |
| No answer | 503 `no-outcome`, 500 `internal`, 504, or a refused connection (`TypeError`) | The failure notice in the row adds "The decision log shows whether your action was applied." and "Open the decision log". Nothing stands in Confirm's place. "Try again" calls `getStrip` once and never `confirmJob`. The job is then drawn as it now stands | none |
| Refused | 409 `not-open` or 404 `not-found`; then the strip answers `confirmed` | The warning notice with `common.error.not-open` stands in the row, and the row shows as it now stands (the "confirmed" pill). Nothing is marked and no `confirm-applied` is reported. If the strip answers `jobLeft` instead, the notice stands alone in the row's place | none |
| Stopped mid-press | 409 `changes-stopped`; then the status says `changesStopped: true` | No notice. `Frame.refresh()` runs. No job holds Confirm, and nothing stands in its place. Rows still open | none |
| Stops while asking | The step is open, then `changesStopped` turns true | The step closes with nothing sent (AD-11) | none |
| Approve in flight (DW-345) | An Approve is held | No row holds Confirm, and nothing stands in its place. `ConfirmPress.confirm` sends nothing and `epoch` does not move. When the Approve answer arrives, its home notice, its count mark and `approve-applied` all follow | none |
| Confirm in flight (DW-345) | A Confirm is held; Sam opens a decision | No option holds Approve, and `ApprovePress.approve` sends nothing. Then the Confirm answer stands in its row | none |
| Reset mid-press | The `resetNumber` changes before the answer arrives | The answer is dropped: no notice and no mark (the `epoch` rule of 11.4) | none |
| Strip left while asking | The strip is destroyed with the step open | The step is gone, nothing is sent and the hold is released. Coming back shows no step | none |
| Narrow | Widths 320 and 767 (guide hidden); the done and in-progress states | `scrollWidth` is at most the viewport width. The notice and the progress line take `grid-column: 1` | none |

</intent-contract>

## Code Map

**Contract and client (read-only)**
- `contract/strip.json`:
  - `confirmJob` L427-517: POST `/v1/strip/{uid}/confirm`, body `ConfirmRequest {amountShown}` (L695), 200 `PressAnswer`. The only answer example is `applied` (effect "Expired stock" 8 lots → 1 lot, `moved: []`). 409/503 come via `default`.
  - `Job` L555-693: `state` is `open|confirmed|failed`; `amount`, `agreeLabel`, `progressText` and `failure` are nullable; `confirm` is true only for an open job with a plan.
- `contract/codes.json`: `not-open` 409, `changes-stopped` 409, `no-outcome` 503 (the 45 s deadline). Spine Conventions "Step 2a calls and the press deadline".
- `web/src/generated/api.ts`: `confirmJob(uid, body)` (beside `getStrip`/`getJobRows`, about L234-244), and `ApiError(status, code)`.

**11.4 press machinery (extend in place)**
- `decisions/approve-press.ts`:
  - `refused` L29 and `stopped` L34 are module-private.
  - `sending` L57, `busy` L63; `approve` L76 returns while sending; `send` L103-143; `failed` L145.
  - The answer is dropped when `epoch` moved (L119, L149). This is DW-345's site.
- `decisions/home-notice.ts`: the `HomeNoticeValue` type (`applied` with lead, sentence, effect and remaining, or `refused`).
- `decisions/approve-notice.component.{ts,html}`: renders the value from `HomeNotice`, with `spoken.css`, the effect lines and their spoken twins, the log link and the refusal. Its only caller is `decision-count`.
- `decisions/decision-log.ts`: `decisionLogPath(features)`.
- `decisions/option-block.component.ts:17`: `PressView` (`progress` with `served`, `failed`, `no-answer`). L72: `pressApprove` focuses its button before it emits (the precedent for Safari focus).
- `decisions/decision-view.component.{ts,html}`:
  - `[busy]="press.busy()"`.
  - `retry` L82-86: reload, then `clear(uid)`.
  - The step L24-35 of the `.html`.
  - The effects: `press.back()` on a uid change, on `changesStopped` and on destroy (L98-113).
- `shell/changed-figures.ts`: `actionStarted` L54, `answered(moved, {count})` L69, `epoch` L37. The record is provided to `KPI_CHANGED` in `app.config.ts`.
- `shell/large-amount-step.component.{ts,html}`: inputs `open`, `name`, `amount`, `agree`; `[pills]` projection; outputs `agreed` and `wentBack`. It records `document.activeElement` as the opener.
- `shell/progress-line.component.ts`: the `ProgressWords` keys `text`, `served` and `later`; the 10 s reword is built in. `press.progress.later` is in `src/OcuDocket/Text/Press.cls`.
- `shell/failure-notice.component.ts`: `read`, and `decisionLog` (adds the no-answer sentence and link).
- `shell/status-pill.component.ts`: tone `success` with `[check]="true"` draws the check.
- `shell/frame.ts`: `refresh` L127 (an arrow property), `pause` L145, `pressStarted` L158, `changesStopped`, `features`. The version moves only through a status read.

**Strip (11.5)**
- `strip/job-row.component.{ts,html,css}`:
  - `confirm = output<Job>()` L35; protected `open` L43.
  - `pressed` L70 excludes `button, ocu-button-secondary, ocu-figure-rows`.
  - The `.side` place L24-28 (Failed pill or Confirm). `.action-line` is `grid-column: 2 / -1`, and `grid-column: 1` below `48rem`.
- `strip/todo-strip.component.{ts,html}`: `versionedLoad` of `getStrip`, `reload`, `@for (job; track job.uid)`, then the warnings.
- `src/OcuDocket/Text/Strip.cls`: `strip.*` keys (`strip.pill.job`, `strip.job.confirm`, …). Key form `<prefix>.<thing>.<part>`.

**Guide (Epic 4, import only):** `guide/events.ts:12-13` already has `confirmPressed = 'confirm-pressed'` and `confirmApplied = 'confirm-applied'`. Its doc says an applied action sends `title`, `figure`, `before` and `after`. `GuideDetail` (`steps.ts:13`) allows booleans. In `progress.ts:19`, Part 1 steps (1-4) complete in order only, so a tier 1 test step numbered 5 or 6 is independent. The seam was checked: no Epic 4 edit is needed.

**Fixtures and tests**
- `web/tools/contract-examples.{mjs,d.mts,test.mjs}`: `pressAnswers` L193 is the pattern (`structuredClone` per answer), and so is `stripAnswers` L220. The test checks schemas with `schemaProblems` and "no two answers share an object".
- `strip/strip.spec.ts`:
  - L42-55: the stubs (`frame` lacks `refresh`, `pressStarted` and `pause`; `ShellApi` lacks `approveDecision`).
  - L57: the test step `job-rows-open`, number 1.
  - L569-599: the 11.5 Confirm tests (the output and changes stopped).
- `components/strip.spec.ts`:
  - `open()` L63: routes for `/v1/strip` and its rows; `newInstance`/`stubInstance` (`components/stub.ts:25-67`, with `stateVersion` and `changesStopped`).
  - L228: a gallery test clicks Confirm and then the table, so the step that now opens must be closed with Escape there.
- `shell/changed-figures.spec.ts:9,24,63`: the pattern for rendering the real `KpiGridComponent` with `provideChangedFigures()` and a stub `listKpis`.
- `browser/decision-list.spec.ts`: `openList` L75-140 has fixture routes and `approveBodies`; the strip test L263, the Approve tests L294-340. `ci/install-tier/screen.sh:286` holds the pass text.
- UX:
  - EXPERIENCE L455 (the step row for Confirm), L462-481 (the notice: where it stands, how long it stays, the two messages, "Try again"), L495-512 (Confirm in a job-row), L683 (no answer), L699-704 (Done, Confirmed, Failed, Conflict, Changes stopped).
  - DESIGN L971 and L976 (the progress line takes the whole action line; the notice stands above the action line; a notice alone has a row's padding and divider), L999 (Confirmed), L1083 (`confirmed` is a success pill).
  - Mockup `key-todo-settings.html` §3 L257, §4 L357-434, §5c L487-506. `ocudocket.css:707` puts the progress line and the notice at `grid-column: 2 / -1`.

## Tasks & Acceptance

**Execution:**
- `web/src/app/shell/press-lock.ts` -- NEW root `PressLock`, which gives one press of the screen at a time (DW-345):
  - `busy: Signal<boolean>`.
  - `take(): (() => void) | null` returns null while held; otherwise it holds the lock and returns an idempotent release.

  The seam Approve, Confirm and Epic 16's Settings change share.
- `web/src/app/decisions/approve-press.ts` -- in place (Rule 2):
  - Replace `sending` with the lock. `busy` becomes `lock.busy`, so it covers any press of the screen.
  - `approve` returns while `lock.busy()`.
  - `send` starts with `const release = this.lock.take(); if (release === null) return;` and calls `release()` where `sending.set(false)` stood.
  - Export `refused` and `stopped`, and update the class doc.

  11.4's tests stay green unchanged. While a Confirm is in flight, Approve is offered nowhere.
- `web/src/app/decisions/approve-notice.component.{ts,html}` -- additive: optional input `notice = input<HomeNoticeValue | null | undefined>(undefined)`. When it is not `undefined`, the component renders that value instead of `HomeNotice.notice()`. The doc says so. `decision-count` is unchanged. One notice renders both the home notice and the row notice.
- `src/OcuDocket/Text/Strip.cls` -- add `strip.pill.confirmed` "confirmed" (EXPERIENCE L700). This is the pill's word.
- `web/src/app/strip/confirm-press.ts` -- NEW root `ConfirmPress`, in the shape of `ApprovePress`:
  - Types:
    - `ConfirmView = PressView | {kind:'applied'; notice: HomeNoticeValue} | {kind:'refused'}`.
    - `ConfirmedBlock {uid, index, view, epoch}`.
  - Public signals: `asking` (`{job, rowsOpen, index} | null`) and `current` (the pressed block while its `epoch` equals `ChangedFigures.epoch()`, else null). Method `viewFor(uid)`.
  - `confirm(job, rowsOpen, index)` does nothing while `lock.busy()`, while `asking` is set, while `!job.confirm`, or while `frame.changesStopped()`. With `asksFirst` it sets `asking`; otherwise it sends. `agree()` sends. `back()` clears `asking`. `clear(uid)` drops the block.
  - `send`:
    - Take the lock. If it is refused, return.
    - Call `changed.actionStarted()`, `frame.pressStarted()` and `guide.report(confirmPressed, {uid, title, rowsOpen})`.
    - Set the block to `progress` with `served: job.progressText ?? strings['press.progress.later']` (Decided (k)).
    - Call `api.confirmJob(uid, {amountShown: job.amount?.value ?? null})`, then release the lock.
  - Route the answer:
    - An answer after the `epoch` moved is dropped. A stop still clears the block and refreshes.
    - `applied`:
      - `changed.answered(moved, {count:false})`.
      - The view becomes `applied` with notice `{kind:'applied', lead:'done', sentence, effect, remaining}`.
      - `guide.report(confirmApplied, {uid, title, figure, before, after})` from `effect[0]`, or nulls.
      - `frame.refresh()`.
    - `failed`: `answered(moved, {count:false})`, the view `failed`, `frame.refresh()`.
    - `refused(error)`: the view `refused`, `frame.refresh()`.
    - `stopped(error)`: the block is cleared, `frame.refresh()`.
    - Anything else: the view `no-answer`.

  The press outlives the strip.
- `web/src/app/strip/confirm-notice.component.{ts,html,css}` -- NEW `ocu-confirm-notice`. Inputs: `view: ConfirmView` and `retry: () => unknown`. It renders:
  - `progress`: `ocu-progress-line [served] later="press.progress.later"`.
  - `applied`: `ocu-approve-notice [notice]`.
  - `refused`: `ocu-approve-notice [notice]="{kind:'refused'}"`.
  - `failed`: `ocu-failure-notice [read]=retry`.
  - `no-answer`: the same, with `[decisionLog]="decisionLogPath(frame.features())"`.

  The one block for every press view, in the row or alone.
- `web/src/app/strip/job-row.component.{ts,html,css}` --
  - The `confirm` output becomes `output<ConfirmPressed>()`, with `{job, rowsOpen: open()}`. Pressing Confirm first focuses its own button, then emits.
  - New inputs: `press: ConfirmView | null` (default null), `busy` (boolean) and `retry`.
  - Template:
    - With a `progress` press, `<ocu-confirm-notice class="press">` replaces the action line.
    - With any other press, it stands before the action line.
  - Confirm's place (`.side`), in order:
    - The Failed pill: the job is served failed, or the press is `failed`.
    - The success `strip.pill.confirmed` pill with its check: the press is `applied`, or the job is served `confirmed`.
    - Nothing: the press is `no-answer`.
    - Confirm: `confirm && !changesStopped && !busy`.
    - Otherwise nothing.
  - Add `.press` to the row press's excluded targets.
  - CSS: `.press` is `grid-column: 2 / -1`, and `1` below `48rem`.

  The row's states.
- `web/src/app/strip/todo-strip.component.{ts,html,css}` --
  - Inject `ConfirmPress` and pass each row `[press]="press.viewFor(job.uid)"`, `[busy]="lock.busy()"`, `[retry]` and `(confirm)="press.confirm($event.job, $event.rowsOpen, $index)"`.
  - `retry` reloads the strip, then `press.clear(uid)` once it is ready, as `decision-view` does.
  - An `orphan` computed: the current block whose uid is not in the served jobs. It renders `<ocu-confirm-notice class="alone">` before the job at its `index`, or after the last job when `index` is past the end. `.alone` has the row padding (12/16/12/20) and the row divider rule.
  - Render `ocu-large-amount-step` from `press.asking()`: `name=job.title`, `amount=job.amount?.text ?? ''`, `agree=job.agreeLabel ?? ''`, with a neutral `strip.pill.job` `ocu-status-pill` in `[pills]`.
  - Effects: `press.back()` when `changesStopped` turns true, and on destroy.

  The press wired.
- `web/tools/contract-examples.{mjs,d.mts,test.mjs}` --
  - Add `confirmAnswers(stripJson)`, each answer its own copy:
    - `applied`: the example, verbatim.
    - `withMoved`: `applied` with effect `[{name:"Expired stock", before:{text:"5,091 units",value:"5091"}, after:{text:"1,766 units",value:"1766"}}]` and moved `[{id:"OcuExpiredUnits", figure:{text:"1,766 units",value:"1766"}}]`.
    - `failed`: `outcome:"failed"`, sentence "The action failed. Nothing was changed.", effect `[]`, moved `[]`, remaining `""`.
  - Extend `stripAnswers`, each from `mustShip`:
    - `confirmed`: the job with `state:"confirmed"`, `confirm:false`, `asksFirst:false`, `figures:"0 lots · 0 units · $0.00"`, and null `amount`, `agreeLabel` and `progressText`.
    - `jobLeft`: the jobs are only the list.
    - `failedConfirm`: `state:"failed"`, `cause:"action"`, null `rows`, `confirm:false`, `asksFirst:false`, null `agreeLabel` and `progressText`, and `failure` "This job failed when it was confirmed. It cannot be confirmed again before the next reset.".
    - `noAsk`: `asksFirst:false`, all else unchanged.
  - The test validates them against `PressAnswer` and `Strip`, and checks that no two answers share an object.

  The confirm fixtures.
- `web/src/app/strip/strip.spec.ts` -- extend tier 1:
  - Add to the stubs: Frame `refresh`, `pressStarted` and `pause` (`vi.fn`, `pause` returning a release); `ShellApi` `confirmJob` with gates and `approveDecision`.
  - Add `GUIDE_STEPS` test steps numbered 5 (`confirm-pressed`) and 6 (`confirm-applied`).
  - Cover every matrix row except the visual measurements, including:
    - The request bodies.
    - `confirmJob` called exactly once in each row ("Try again" included).
    - The guide details.
    - The orphan's place.
    - Both DW-345 rows, with the real `ApprovePress`, `HomeNotice` and `ChangedFigures`.
    - The reset drop, and the step closing on stop and on destroy.
  - Add one integration case: the real `KpiGridComponent` with `provideChangedFigures()` and a stub `listKpis` shows "Changed" only on `OcuExpiredUnits` after an applied `withMoved` Confirm.
  - Update the 11.5 test "emits confirm with the job once" to the `{job, rowsOpen}` payload.
- `web/components/strip.spec.ts` -- gallery, Chromium, light and dark:
  - Route `**/v1/strip/*/confirm` (record the bodies; answer per test; allow holding).
  - Check the step:
    - The order of its parts, the Job pill, focus inside, Escape and Go back returning focus to Confirm with no POST.
    - A version move making no strip call until close.
  - The progress line takes the action line's box (left and right within 1 px), and `page.clock` checks the 10 s reword.
  - Done:
    - The notice's top is at least line one's bottom, and the action line is under the notice.
    - The confirmed pill's success colors and check.
    - After a version move to `confirmed`, the served figures.
  - Left the strip: the alone notice's padding and the divider under it.
  - Failed, refused and no answer, with the contrast of every text.
  - The 320 px sweep.
  - Fix the 11.5 test at L228: press Escape after Confirm.
- `web/browser/decision-list.spec.ts` + `ci/install-tier/screen.sh` -- route `**/v1/strip/*/confirm` from `confirmAnswers.withMoved` and record the bodies. Add one test per scheme:
  - Confirm opens the step with the contract's words, and Go back sends nothing.
  - Confirm, then agree: exactly one POST whose body equals `strip.json`'s `expired-stock` request example.
  - The row then shows the notice and the confirmed pill, with every text's contrast and the 44 px of the step's buttons.

  Update only the pass text (DW-314). This is the Rule 3 evidence.

**Acceptance Criteria:**
- Given the real `TodoStripComponent` and the root `ConfirmPress`, when Sam confirms the job and the answer is `withMoved`, then exactly one `confirmJob` call carries `{amountShown:"19302.50"}`. The row shows the done notice above its action line and the "confirmed" pill in Confirm's place. (Integration: consumers `ocu-todo-strip` and `ocu-job-row` read `ConfirmPress`; `ocu-large-amount-step` has its second caller.)
- Given the real `appConfig` record, when a Confirm answer lists `OcuExpiredUnits` as moved, then Epic 4's `kpi-grid` shows "Changed" on that tile alone, and the decision count is not marked. No file under `web/src/app/kpi/` or `web/src/app/guide/` changes. (Integration: consumer Epic 4 `kpi-grid`.)
- Given the real Epic 4 `Guide` with steps on `confirm-pressed` and `confirm-applied`, when a Confirm is sent with the rows closed and its answer is applied, then the steps are done with `{uid, title, rowsOpen:false}` and `{uid, title, figure, before, after}`. With the rows open, `rowsOpen` is true. A Go back reports nothing. (Integration: consumer Epic 4 `Guide`.)
- Given a press in flight of either kind (DW-345), when Sam reaches the other action, then it is not offered and a direct call sends nothing. The first press's answer still shows its notice, its marks and its guide event. (Integration: consumers `decision-view` and `ocu-job-row` read `PressLock`.)
- Given every Confirm path (asks first, went back, no ask, in progress, 10 s, done, confirmed, left the strip, failed, no answer, refused, stopped, reset), when the tier 1 and gallery specs run, then `confirmJob` is never called more than once per press, "Try again" calls only `getStrip`, and 11.4's and 11.5's specs pass (with the two updates named above).
- Given every fixture in light and dark, when the gallery and stack specs run, then every text pair meets WCAG 2.1 AA, Confirm and the step's buttons are at least 44 px, no console error is logged, and `npm run lint` finds no formatting or literal text.

### Review Findings

Code review 2026-12-06 (full tier, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; no layer failed). 38 raw findings: 17 entries after grouping (0 high, 2 medium, 15 low), 15 rejected. Every patch was applied in the review pass, and the suites are green after it: tier 1 strip 90/90, `npm test` 724 plus 284 node tests, gallery strip 88/88, lint clean.

**DW-345, adjudicated (the lead closes it):** resolved by this story. `PressLock` is held from send to answer by `ApprovePress.send` and `ConfirmPress.send`. `ApprovePress.busy` is the lock's, so no option holds Approve during a Confirm, and `[busy]="lock.busy()"` hides Confirm in every row during an Approve. Both `approve()` and `confirm()` return while the lock is held. 11.4's behavior is unchanged apart from the lock: the diff swaps `sending` for the lock and adds an early return in `send` that 11.4's own flow cannot reach, because `approve()` already guards. The release runs on every path:
- applied and failed: after the await, before the outcome branch;
- refused, no answer and stopped: in the catch;
- reset: before the epoch check, on both branches;
- leaving the view: the press is a root service, so its call still ends.

No path sends a press twice. `send` takes the lock synchronously before its first await; `agree()` clears `asking` before sending; "Try again", a refetch and a remount never call `send`. Tier 1 pins the release on applied, no answer, refused and reset. One window remains: between a 409 `changes-stopped` answer and the status read, Confirm (and Approve, as in 11.4) is offered again. A press in that window is a new human press, and the server refuses it again (rejected below).

- [x] [Review][Patch] (medium) "keeps the notice when the strip cannot be read again" was green from the strip's own failure notice. Now it asserts that the press is kept (`viewFor(JOB)` is `no-answer`) and that its notice returns once the strip answers [web/src/app/strip/strip.spec.ts:1175]
- [x] [Review][Patch] (medium) The `.press` exclusion test read `aria-expanded` before change detection ran (zoneless), so it could not fail. It now settles after the click, and a press on the title is the positive control [web/src/app/strip/strip.spec.ts:1506]
- [x] [Review][Patch] The gallery no-answer test now waits for the version-move reload, then asserts that "Try again" reads the strip exactly once (`strip + 1`) [web/components/strip.spec.ts:713]
- [x] [Review][Patch] AC 3's rows-closed detail is now asserted on the guide's done record, not only on the `report` call [web/src/app/strip/strip.spec.ts:927]
- [x] [Review][Patch] New test: a stop answered after a reset still refreshes the frame and shows no notice (the Tasks' "A stop still clears the block and refreshes") [web/src/app/strip/strip.spec.ts:1417]
- [x] [Review][Patch] New test: a failed answer that lists a moved figure marks that KPI tile and never the count (the Tasks' `failed: answered(moved, {count:false})`) [web/src/app/strip/strip.spec.ts:1105]
- [x] [Review][Patch] The fixed 2600 ms wait in "a version move while the step is open" is now a poll for two status reads after the move, so the test cannot pass without a poll [web/components/strip.spec.ts:554]
- [x] [Review][Patch] `confirmed`, `jobLeft`, `failedConfirm` and `noAsk` were added to the gallery contrast loop (AC 6, "every fixture") [web/components/strip.spec.ts:777]
- [x] [Review][Patch] The catalog word `strip.pill.confirmed` is now pinned literally, as 11.5's words are [web/src/app/strip/strip.spec.ts:200]
- [x] [Review][Patch] Removed `failedRow`, a copy of `confirmRow`, and the third inline copy of the same locator [web/components/strip.spec.ts:114]
- [x] [Review][Patch] `ConfirmPress`'s doc now says a view also goes when "Try again" has read the strip again (`clear`) [web/src/app/strip/confirm-press.ts:39]
- [x] [Review][Patch] Rule 14: 13 literal non-ASCII bytes (U+2026, U+2192, U+00B7) in the two new spec files are now `\u` escapes, as the 11.4 specs write them [web/src/app/strip/strip.spec.ts, web/components/strip.spec.ts]
- [x] [Review][Defer] `confirmAnswers: no two answers share an object` cannot fail: every derived answer replaces `data`, `effect` and `moved` with fresh literals, and the other fields are strings [web/tools/contract-examples.test.mjs:253] — deferred: wontfix-theoretical. It becomes real only if a derived Confirm answer keeps a nested object of `applied` (DW-355)
- [x] [Review][Defer] The root press and notice state outlives a sign-out. `Session.signOut` does not move `ChangedFigures.epoch`, so after a new sign-in in the same tab the earlier Confirm view, home notice and marks come back. 11.4's `HomeNotice` and `ApprovePress` have the same gap [web/src/app/shell/changed-figures.ts:39] — deferred: wontfix-accepted. The account is shared and the notices stay true for it (DW-356, with reopen_if)
- [x] [Review][Defer] The press machinery has no shared home. `ConfirmPress` repeats `ApprovePress`'s asking, pressed, epoch and lock skeleton (about 40 lines; Decided (b) says "about 15"). The strip also imports `refused`, `stopped`, `PressView`, `HomeNoticeValue` and `ocu-approve-notice` from `decisions/` (Rule 2: a copy with a weak reason is LOW) [web/src/app/strip/confirm-press.ts:43] — deferred: wontfix-accepted, reopen when Story 16.3 adds a third press (DW-357)
- [x] [Review][Defer] (QA-pinned) While the progress line stands, "See the lots" is not drawn [web/src/app/strip/job-row.component.html:14] — deferred: by-design. (DW-358) The task "With a `progress` press, `ocu-confirm-notice` replaces the action line", DESIGN L976 ("The progress line takes the whole action line") and EXPERIENCE ("A `progress-line` in place of the action line") all put it there. The rows still open and close by a press on the row
- [x] [Review][Defer] (QA-pinned) After a refusal, Confirm stays while the strip still serves the job open [web/src/app/strip/job-row.component.html:34] — deferred: by-design. (DW-359) The task's order for Confirm's place has no `refused` entry, and EXPERIENCE "Conflict" shows "under it the row as it now stands". With a consistent server the version has moved, so the refresh reloads the job as confirmed or gone. A press there is a new human press, not a repeat

**Rejected**
- `false` (acceptance-auditor) A served "confirmed" or "Failed" pill can stand beside a no-answer notice after a reload. The pill is the served job state (AD-19, AD-27), not a claim about the press, and the Tasks order Confirm's place that way.
- `low` (acceptance-auditor) Confirm is offered between a 409 `changes-stopped` answer and the status read. The window is one status read; a press in it is a new press that the server refuses again; 11.4's Approve behaves the same; the fix adds a state.
- `false` (acceptance-auditor) The ACs say `ocu-job-row` reads `ConfirmPress` and `PressLock`. It reads both through the strip's `[press]` and `[busy]` inputs, which the Tasks specify.
- `false` (acceptance-auditor) 11.5 locators were narrowed beyond the two named updates. Each narrowing to `.side` keeps its assertion's meaning, and it is needed once "Try again" can stand in the row (a Shared-surfaces update).
- `low` (acceptance-auditor) `press-lock.spec.ts` is missing from Footprint extensions. The fix would edit the spec, so the closing summary reports it instead.
- `false` (acceptance-auditor) The `stripAnswers` sharing test misses the four new keys. The final `structuredClone` map makes every answer its own copy, whatever the builders do.
- `false` (verification-gap) The home notice's 20 px margin is unpinned. Bound as `notice() !== null`, the existing 11.4 gallery done test goes red (the notice's bottom passes the count's top, 418 > 416; observed in light and dark).
- `low` (edge-case-hunter) A job that asks first with a null `amount` or `agreeLabel` would draw an empty step. AD-28 and every contract example pair them; the fix adds a branch with no catalog words to fall back on.
- `low` (edge-case-hunter) An empty `progressText` gives a blank line. This is theoretical, since the server serves the words, and 11.4 passes `progressText` the same way.
- `false` (edge-case-hunter) Focus drops to the page after agree. This is spec-bound: Decided (l) and DW-323's ruling.
- `low` (edge-case-hunter, blind-hunter) A poll-started strip read can overtake "Try again"'s read, which then clears the press against the older strip. That needs a press during a ~100 ms read, the newer answer lands right after, the fix changes the shared `versionedLoad`, and 11.4's retry is the same.
- `low` (edge-case-hunter) The progress line rewords again after the strip is drawn anew. That needs a call over 10 s plus leaving and coming back; the shared `progress-line` would need a start time; 11.4's Approve is the same.
- `false` (edge-case-hunter) A 400, 500 or 501 shows the log pointer. This is spec-bound: the matrix "No answer" row names 500, and Decided (c).
- `low` (blind-hunter) The no-answer notice is hidden while the strip itself has failed. The strip's failure notice with "Try again" stands in the container, and the press notice comes back when the strip loads (now pinned by the first patch).
- `false` (blind-hunter) The 320 px sweep omits the failure, no-answer and alone notices. This is spec-bound: the matrix "Narrow" row names the done and in-progress states.

## Spec Change Log

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 31 findings — high 0, medium 0, low 25, false 6, maybe-false 0
- findings:
  - Blind Hunter
    - `[low]` `[patch]` PressLock doc names a Settings change as a taker — reworded to Approve and Confirm.
    - `[low]` `[reject]` a throw between take() and the try leaves the lock held — the calls between (actionStarted, pressStarted, guide.report, show) do not throw; theoretical, and the fix adds a try/finally to a 11.4 sibling.
    - `[low]` `[reject]` focus drops to body after agree — spec Decided (l) leaves focus where the browser puts it (DW-323 ruling).
    - `[low]` `[reject]` agree with a busy lock closes the step silently — the step cannot open while the lock is held and a modal blocks other presses; not reachable.
    - `[low]` `[reject]` confirmed fixture keeps `rows` — the spec's task lists the fixture's fields and does not null `rows`; the pill is what the tests pin.
    - `[low]` `[patch]` lock test title overstates and ends on `toBeTruthy` — renamed to the no-answer ending and the vacuous assertion dropped.
    - `[low]` `[reject]` `waitForTimeout(2600)` in the gallery test — a negative proof needs elapsed time past one poll; its positive half is gated by the poll.
    - `[low]` `[reject]` long comment lines — cosmetic, matches the surrounding files.
    - `[low]` `[patch]` `answered(...)` repeated in both branches of `send` — hoisted above the outcome test.
    - `[low]` `[patch]` `.own` margin rule unpinned — see the verification-gap row; gallery assertion added.
  - Edge Case Hunter
    - `[low]` `[reject]` try/finally for the lock — same as Blind Hunter's second row.
    - `[low]` `[reject]` agree while changes just stopped — the step closes on changesStopped with nothing sent (AD-11, tested); the race is one frame.
    - `[low]` `[reject]` step opens with empty amount or label if null — the contract serves both with `asksFirst` (inference, Decided (k)); the guard adds a branch for an unserved state.
    - `[low]` `[reject]` focus after agree — same as above (Decided (l)).
    - `[low]` `[reject]` orphan notice hidden while the strip is loading or failed — the view stands in `pressed` and shows when the strip is ready; the failed strip shows its own notice with Try again.
    - `[false]` `[reject]` `@switch` without a default — `ConfirmView` is a closed union and every kind has a case.
    - `[false]` `[reject]` an outcome other than applied or failed — `PressAnswer.outcome` is applied or failed only; 11.4's `ApprovePress` branches the same way.
  - Verification Gap
    - `[low]` `[patch]` `.own` margin reset pinned by no test — gallery done test asserts `margin-bottom` is `0px`; mutation line added (red observed).
    - `[low]` `[patch]` epoch guard in `failed()` untested — test "drops a refusal after a reset" added; mutation line added (red observed).
    - `[low]` `[patch]` `PressLock` idempotent release untested — `press-lock.spec.ts` added; mutation line added (red observed).
    - `[low]` `[reject]` stack gate does not name the new tests — DW-314 limits `screen.sh` to its pass text; the gate design is not this story's.
    - `[low]` `[reject]` "never again" in the ten-second tests is unpinned — a repeat to the same words is not observable and not user-visible.
    - `[low]` `[patch]` lock test with `toBeTruthy` — same row as Blind Hunter's lock-test row.
    - `[low]` `[reject]` mutation coverage of destroy and step-close and of the new stack tests — one mutation per AC is the rule; the step-close behaviors have their own matrix-row tests.
  - Intent Alignment (descriptive; no defect claimed)
    - `[false]` `[reject]` readings A to E and the diff's surface (service state under jsdom, layout in the gallery, happy path on the stack) — the intent's own boundary forbids server code, so reading D is not testable here; no divergence to patch.
    - `[false]` `[reject]` stopped-mid-press transient not asserted — the matrix row pins the end state after the status says stopped.
    - `[false]` `[reject]` `Strip.cls` has no ObjectScript test for the new key — the catalog check (`ci/catalogs.py`, `catalogs.test.sh`) pins the roster.
    - `[false]` `[reject]` `strings.ts` untracked — generated and gitignored; `npm run generate` runs in every verification pass.
    - `[low]` `[reject]` no end-to-end Confirm answer on a stack — Epic 10's server is not on this branch (AD-23).
    - `[low]` `[reject]` real GUIDE_STEPS content untouched — the guide events already existed in Epic 4; the tier 1 test steps are the pattern 11.4 used.
    - `[low]` `[reject]` Approve in flight / Confirm in flight only at service level — the spec's rows are pinned with the real `ApprovePress` and a `DecisionViewComponent` check.
- patched: 6 (all low). Deferred: 0.


## Design Notes

**Governing ADs:**
- AD-10: one command at a time; Confirm carries the amount shown; the screen asks first at a large amount; one refusal message.
- AD-11: no Confirm while changes are stopped.
- AD-14: the generated client only; the shell's refetch; no refetch while the step is open.
- AD-15: served text unchanged.
- AD-18: Angular; native controls and dialog.
- AD-19: after Confirm a job's state is confirmed; only an open job has Confirm.
- AD-22: tier 1, then browser.
- AD-23: built against the contract while Epic 10 builds the server.
- AD-27: a confirmed job stays until its condition fails, then leaves; a failed job stays.
- AD-28: `asksFirst`, `agreeLabel` and `progressText` on the shape.
- Conventions rows "Step 2a calls and the press deadline", "Errors on the wire" and "Shared screen components".

**Decided in-stage:**
- (a) **DW-345: exclusion by a lock, not by the epoch.** A shell root `PressLock` is held from send to answer by Approve and Confirm. While it is held, `ApprovePress.busy` (now the lock's) hides Approve and the rows hide Confirm, with nothing in their place (11.4's rule for Approve, made screen-wide). So no action can start while another is in flight, and `epoch` moves during a press only on a reset, which 11.4 drops on purpose. Epic 16's Settings change takes the same lock (Consumed-by). The lock is a new file because a press record that knows both areas would make the shell depend on them.
- (b) **Extend, don't copy (Rule 2).**
  - `ConfirmPress` mirrors `ApprovePress`'s small state machine, but routes the answers to the row, not to home.
  - The shared parts are reused, not copied: the error classifiers (exported from `approve-press.ts`), `PressView`, `HomeNoticeValue` and its rendering (`ocu-approve-notice` with a `notice` input), `decisionLogPath`, `ChangedFigures`, `large-amount-step`, `press.*` words and `PressLock`.
  - A generic press base class was weighed and not chosen: the two flows share about 15 lines of sequencing and differ in every outcome's effect.
- (c) **Press deadline (Epic 1 A-13).** There is no screen deadline, as 11.4 (c) decided. The contract's one deadline is the server's 45 s `no-outcome`. A call that ends with no `PressAnswer` and no refusal code is "no answer". Retro A-11's partial paths are the matrix rows No answer (503, 500, 504 for a timed-out gateway, a refused connection), Refused, Stopped mid-press and Reset mid-press, each with "sent once".
- (d) **No answer claims nothing.** EXPERIENCE L683 says the screen does not claim an outcome it does not know. So a press with no answer shows no "Failed" and no "confirmed" pill, and nothing in Confirm's place until "Try again" reads the strip. AC 5's "Failed pill in Confirm's place" is the failed outcome's (EXPERIENCE L702).
- (e) **The "confirmed" pill** shows for an applied press before the strip reloads, and then from the served `state: confirmed` (AD-19). It also shows on a confirmed job while changes are stopped, because it is a state, not Confirm. Its tone is success with the check (DESIGN L1083, mockup §4b). The word is the new `strip.pill.confirmed`.
- (f) **The lead is always "Done."** A job has no leave-as-is choice. `remaining` is shown as served, and is empty for a Confirm.
- (g) **The refresh after an answer.** Unlike Approve, which remounts home, the strip stays in place. `Frame.refresh()` is the shell's refetch, so the row reads "as the API now gives it" without waiting for the next poll. The strip still reloads only on a version move (AD-14).
- (h) **The guide.** `confirm-pressed` is reported when the call is sent, because "Go back" is not a press (11.4 (h)). `rowsOpen` is the rows' state at the press of Confirm (the step is modal, so it cannot change). The `confirm-applied` detail follows `events.ts`.
- (i) **The orphan's place.** It is the job's index among the served jobs at the press. If the strip has fewer jobs then, it stands after the last job and before the warnings.
- (j) **Fixture wording.** The contract's `applied` example says "Expired stock: 8 lots → 1 lot", while the epics and EXPERIENCE give "5,091 units → 1,766 units". The screen shows what is served, so both are pinned: the verbatim example and `withMoved` with the EXPERIENCE words and the KPI it moves. Which wording Epic 10 serves is Epic 10's (Story 10.6; inference: the contract example is illustrative).
- (k) **Progress words.** `progressText` is served with every `confirm: true` job (the contract pairs them, inference). The progress view passes it as `served`. If it were null, `served` takes the catalog's `press.progress.later` words (from the generated `strings`), so the line is never empty.
- (l) **Focus.** Confirm focuses itself as it is pressed, so the step can give focus back (Safari; the step's doc). After agree, focus stays where the browser leaves it (DW-323's ruling, 11.4 (i)).
- (m) **Live regions (owner action item).** The shell's components are used as they are, and there is no second pattern. The open item stays the owner's.
- (n) **Built as planned, with small choices.**
  - `ocu-approve-notice` carries a host class `own` while it is given a `notice`, and the class drops the home view's 20 px margin under the notice, so a row's notice stands flush above its action line.
  - While a progress line stands in the action line's place, the job's "See the lots" link is not drawn (it is in the action line); the opened rows stay open and the row still opens and closes by a press on it.
  - `ConfirmPress.current` is public, so the strip can find a press whose job left; `viewFor(uid)` reads it.
  - The strip's "Try again" reads the uid of the standing press before it reloads, then drops that press once the strip is ready.
  - The gallery specs find the confirmed job's row by its title (`confirmRow`), not by the link's `aria-controls`, because the link is gone while the progress line stands and after the job failed.

**Ledger inbox:** DW-345 is addressed by Decided (a), the `press-lock.ts` and `approve-press.ts` tasks, the matrix rows "Approve in flight (DW-345)" and "Confirm in flight (DW-345)", and AC 4.

**Server half:** the Confirm call (`Api/Decisions*` strip calls, Story 10.6), the confirmed state, the change item's own KPI read (Epic 4 A-6) and the `moved` ids are all Epic 10's. Nothing is built for them here.

**Integration ACs:**
- AC 1: `ocu-todo-strip`, `ocu-job-row` and the step's second caller.
- AC 2: Epic 4 `kpi-grid`.
- AC 3: Epic 4 `Guide`.
- AC 4: `decision-view` and `ocu-job-row` through `PressLock`.

**Consumed-by:**
- Epic 16 (Settings change): `PressLock.take`/`busy`, `ocu-approve-notice`'s `notice` input, and `ocu-confirm-notice`'s view pattern.
- Epic 19: the `confirm-pressed` (`rowsOpen`) and `confirm-applied` details.
- Epic 17: the decision-log links in the row notice.

**Consumes:**
- From 11.5: `ocu-job-row`, its `confirm` output, Confirm's place and `open`; the strip's `versionedLoad`; `stripAnswers`; `strip.*` words.
- From 11.4: `ApprovePress`, `HomeNoticeValue`, `ocu-approve-notice`, `decisionLogPath`, `PressView`, `ChangedFigures`, `ocu-large-amount-step`, `press.*` words, `served` progress, `pressAnswers`.
- From the shell: `Frame` (`pressStarted`, `refresh`, `pause`, `changesStopped`, `features`), `progress-line`, `failure-notice` and `status-pill`.
- From Epic 4: `Guide.report`, `GUIDE_EVENT.confirmPressed` and `confirmApplied`, and `KPI_CHANGED` through the record.
- `ShellApi.confirmJob`.

**Footprint extensions (outside `strip/**` and `decision*/**`):**
- `web/src/app/shell/press-lock.ts`.
- `src/OcuDocket/Text/Strip.cls`.
- `web/tools/contract-examples.{mjs,d.mts,test.mjs}`.
- `web/components/strip.spec.ts`.
- `web/browser/decision-list.spec.ts`.
- `ci/install-tier/screen.sh` (pass text only).

## Verification

**Commands:** Run every command from the worktree root unless it starts with `cd web`. `SCRATCH` is the session scratchpad. Each command runs in its own foreground call with `timeout: 600000`.
- (loop) `cd web && [ -d node_modules ] || npm ci` -- expected: installed, not committed.
- (loop) `cd web && npm run generate && npm run lint && cd .. && python3 -I ci/catalogs.py check && bash ci/tests/catalogs.test.sh` -- expected: green.
- (loop) `cd web && node --test tools/contract-examples.test.mjs tools/press-words.test.mjs` -- expected: pass.
- (loop) `cd web && npx ng test --include=src/app/strip/strip.spec.ts > "$SCRATCH/u-strip.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `cd web && npx ng test --include=src/app/decisions/decision-detail.spec.ts --include=src/app/decisions/decisions.spec.ts > "$SCRATCH/u-dec.log" 2>&1; echo rc=$?` -- expected: rc=0, with 11.4's tests unchanged.
- (loop) `cd web && npx ng test --include=src/app/shell/shared-components.spec.ts --include=src/app/shell/changed-figures.spec.ts > "$SCRATCH/u-shell.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `cd web && npm test > "$SCRATCH/web-unit.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `cd web && npx ng build --configuration gallery > "$SCRATCH/gb.log" 2>&1; echo rc=$?`, then one call each with `npx playwright test --config playwright.gallery.config.ts` for:
  - `components/strip.spec.ts`
  - `components/decision-detail.spec.ts`
  - `components/decision-list.spec.ts`
  - `components/shared-components.spec.ts`

  Expected: rc=0, in light and dark.
- (loop) Slot C, compile only:
  - `iris_server_info` (`server: "ocudocket-slot-c"`) must report 2026.1.
  - Then `iris_doc_load` and `iris_doc_compile` of `OcuDocket.Text.Strip` with `server: "ocudocket-slot-c"`, `namespace: "SC"`.
  - Expected: clean.
- (loop) Each step in its own call:
  - `TMPDIR="$SCRATCH" bash ci/stack.sh up --name t116`.
  - From `web/`: `OCD_SCREEN_STACK=t116 OCD_SCREEN_URL="<url>/ocudocket/" OCD_SCREEN_USER=… OCD_SCREEN_PASSWORD=… node_modules/.bin/playwright test browser/decision-list.spec.ts`. The account comes from `ci/install-tier/screen.sh:30-31` and is never echoed.
  - `bash ci/stack.sh down --name t116`.
  - Expected: rc=0, none skipped.
- (once) `bash ci/tests/web.test.sh` -- expected: green.
- (once) `TMPDIR="$SCRATCH" bash ci/release-tree.sh "$SCRATCH/d116"`, then `bash ci/install-tier.sh --tree "$SCRATCH/d116" --screen > "$SCRATCH/it-screen.log" 2>&1; echo rc=$?` -- expected: rc=0, with the `decision-list` row passing.
- Mutations (Rule 19): at least one per AC, each recorded here as `mutation: <change> -> <red test>`. Each was applied to a copy-backed file, observed red, and restored from the copy (`cmp` identical, `git status --short` unchanged).
  - mutation: AC 1, `amountShown` sent as `amount.text` -> red: `strip.spec.ts` "sends nothing without an ask ... with the amount it showed" and "sends the contract example's body once on agree".
  - mutation: AC 1, "Try again" also calling `confirmJob` (in `todo-strip.component.ts` `retry`) -> red: the failed and no-answer "Try again" tests (3 tests).
  - mutation: AC 2, `answered(moved, {count:true})` -> red: "stands in the row above the action line ... the figures marked", "reads the contract's own example as served and marks nothing" and the `kpi-grid` integration test.
  - mutation: AC 2, `answered` not called -> red: "stands in the row above the action line ..." and "marks the KPI tile of the moved figure in Epic 4's grid".
  - mutation: AC 3, `rowsOpen` hard-wired to false in `job-row.component.ts` -> red: "shows the served words in place of the action line ..." and "hears the press with the rows open".
  - mutation: AC 3, `confirm-pressed` reported in `confirm()` instead of on send -> red: "closes on Go back and on Escape ... no guide event", "reports the press with the rows closed, once, when the call is sent and not before" and "hears the press with the rows open".
  - mutation: AC 4, the `lock.busy()` guard removed from `ConfirmPress.confirm` -> red: "offers no Confirm while an Approve is in flight ..." (the step must not open for a direct call). The first run of this mutation survived; the test now asserts `asking()` is null right after the call and that no dialog is drawn.
  - mutation: AC 4, `ApprovePress.busy` back to its own `sending` signal -> red: "offers no Approve while a Confirm is in flight ..." and "shows the served words in place of the action line ... offers Confirm and Approve nowhere".
  - mutation: AC 5, the no-answer view drawing the Failed pill -> red: the four "shows the failure notice with the log pointer and claims nothing" tests and the job-row pill test.
  - mutation: AC 5, the orphan rendered after the warnings -> red: "stands after the last job, before the warnings"; and the orphan placed at `index + 1` -> red: "stands alone in the row's place, before the list row" and the refused left-the-strip test.
  - mutation: AC 5, the `epoch` check removed from the answer path of `send` -> red: "drops the answer after a reset".
  - mutation: AC 6, the confirmed pill's tone set to neutral -> red: gallery "done: the notice stands above the action line ..." (light and dark).
  - mutation: AC 6, `.press` without `grid-column` -> red: gallery "in progress the line takes the action line's box ..." (light and dark).
  - mutation: AC 6, the `:host(.own)` margin rule of `approve-notice.component.css` renamed away -> red: gallery "done: the notice stands above the action line ..." (`margin-bottom` is `0px` in a row).
  - mutation: AC 5, the `epoch` check removed from `ConfirmPress.failed` -> red: "drops a refusal after a reset".
  - mutation: AC 4, the `released` guard removed from `PressLock.take` -> red: `press-lock.spec.ts` "lets a release that is called again leave a later hold alone".
- QA tests (QA), added to `web/src/app/strip/strip.spec.ts` (describe "what the rows keep while a press runs and after it (QA)", 4 tests) and `web/components/strip.spec.ts` (1 gallery test, light and dark: "with the rows open the step, the progress line and the notice leave them open ..."):
  - mutation: AC 1 (the row's rows while the line stands), `pressed()` ignoring a press while the progress line shows -> red: "draws no "See the lots" link while the progress line stands, and a press on the row still opens and closes its rows".
  - mutation: AC 5 (refused, job still served open), `confirmable` false for a refused press -> red: "keeps Confirm in a refused job's row while the strip still serves the job open ..." and the existing "puts the confirmed pill, the Failed pill, nothing or Confirm in Confirm's place ...".
  - mutation: AC 5 (the notice stays until the next action or a reset), `ConfirmPress.current` not comparing `epoch` -> red: "takes the notice away from the row when the next action starts ...", "takes the notice and the marks away from the row when a reset is seen after the answer", and the existing orphan, reset-drop tests (5 red in all).
  - mutation: AC 6 (open rows stay open under the line and the notice), `ocu-figure-rows` not drawn while the progress line shows -> red: gallery "with the rows open the step, the progress line and the notice leave them open ..." (light and dark).
- Code review (2026-12-06): each mutation was applied alone to a copy-backed file, observed red and restored (`cmp` identical, with `git status --short` and `git diff --stat` unchanged):
  - mutation: AC 5 (the strip's "Try again" drops the press only once the strip has answered), `retry` clearing on `uid !== undefined` alone (no `state() === 'ready'`) -> red: "keeps the press when the strip cannot be read again, and shows its notice again once the strip answers".
  - mutation: the row press's `.press` exclusion removed from `closest(...)` in `job-row.component.ts` -> red: "ignores a press on its notice for opening and closing the rows, while a press on its title still opens them".
  - mutation: AC 5 (a stop still refreshes after a reset), the `epoch` check moved before the `stopped` branch of `ConfirmPress.failed` -> red: "still refreshes the frame for a stop answered after a reset, with no notice, the call made once".
  - mutation: AC 2 (a failed answer marks what it moved, never the count), `answered(...)` called only on the applied path -> red: "marks the KPI tiles that a failed answer moved, and never the decision count".
  - mutation: AD-14 (no strip call while the step is open), `large-amount-step` taking no `Frame.pause` hold -> red: gallery "a version move while the step is open makes no strip call until it closes" (light and dark; 2 strip calls, expected 1).
  - mutation: shared surface `ocu-approve-notice` (the home notice keeps its 20 px), the `own` host class bound to `notice() !== null` -> red: 11.4's gallery "an answer that took effect opens the home view at the top ..." (light and dark; the notice's bottom 418 passes the count's top 416).

**Shared surfaces:**
- The catalog roster (`strip.pill.confirmed`).
- `ApprovePress.busy`'s meaning (`decision-detail.spec.ts`, which must stay green unchanged).
- `ocu-job-row`'s `confirm` payload: 11.5's `strip.spec.ts` Confirm test is updated.
- The gallery strip spec's Confirm click (L228): updated to close the step.
- `ocu-approve-notice`'s inputs (`decision-count`).
- The `stripAnswers` keys (the 11.5 specs iterate named keys only).
- The stack spec's routes and the `screen.sh` pass text.

Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** A job row's Confirm now runs end to end from fixtures: the large-amount step when the job asks first, one `confirmJob` call with the amount shown, progress in place of the action line, then the done, failed, refused or no-answer notice in the row (or alone in the row's place when the job left the strip), with the "confirmed" or Failed pill in Confirm's place. A root `PressLock` lets one press of the screen be in flight, so Approve and Confirm exclude each other (DW-345). The moved figures mark the KPI tiles through `ChangedFigures`; the decision count is not marked. The guide hears `confirm-pressed` and `confirm-applied`.

**Files changed.**
- New: `web/src/app/shell/press-lock.ts`, `web/src/app/shell/press-lock.spec.ts`, `web/src/app/strip/confirm-press.ts`, `web/src/app/strip/confirm-notice.component.{ts,html,css}`.
- `web/src/app/decisions/approve-press.ts`: `busy` is the lock's; `refused` and `stopped` exported. `approve-notice.component.{ts,css}`: optional `notice` input and the row margin reset.
- `web/src/app/strip/job-row.component.*`, `todo-strip.component.*`: the press wired, the step, the orphan notice.
- `src/OcuDocket/Text/Strip.cls`: `strip.pill.confirmed`.
- `web/tools/contract-examples.{mjs,d.mts,test.mjs}`: `confirmAnswers` and four `stripAnswers` keys.
- Tests: `web/src/app/strip/strip.spec.ts`, `web/components/strip.spec.ts`, `web/browser/decision-list.spec.ts`, and the pass text of `ci/install-tier/screen.sh`.
- Footprint extensions: the shell file `press-lock.ts`, `Strip.cls`, `web/tools/contract-examples.*`, `web/components/strip.spec.ts`, `web/browser/decision-list.spec.ts`, `ci/install-tier/screen.sh` (pass text only). No contended path, `contract/**`, `kpi/` or `guide/` file was touched.

**Review.** 31 findings from four layers: 6 patched (all low: PressLock doc, a vacuous lock test, a hoisted duplicate call, and three missing pinning tests with mutation lines), 0 deferred, 25 rejected with reasons in the Review Triage Log. No high or medium finding.

**Follow-up review recommended:** false (no high patched, fewer than two medium patched).

**Verification (final pass).** `generate`, `lint`, `ci/catalogs.py check` and `ci/tests/catalogs.test.sh` green; contract-example node tests 284 pass; `npm test` 718 Angular tests pass; gallery `strip` 78, `decision-detail` 110, `decision-list` 54, `shared-components` 42 pass (light and dark); slot C: `iris_server_info` reports 2026.1 and `OcuDocket.Text.Strip` compiled clean after the handoff's edit (unchanged since); stack `t116b` `browser/decision-list.spec.ts` 20 of 20, none skipped, stack torn down; `ci/tests/web.test.sh` green; `ci/release-tree.sh` and `ci/install-tier.sh --screen` rc=0 with the `decision-list` row passing. Mutations: 16 recorded, each observed red and restored.

**Residual risks.**
- While the progress line stands, the job's "See the lots" link is not drawn (it lives in the action line the line replaces).
- Between a refused press and the strip's reload, Confirm still shows if the job is still served open.
- The server half (the Confirm call, the confirmed state, the change item's KPI read, the `moved` ids) is Epic 10's and is not built or tested against a real server here.
