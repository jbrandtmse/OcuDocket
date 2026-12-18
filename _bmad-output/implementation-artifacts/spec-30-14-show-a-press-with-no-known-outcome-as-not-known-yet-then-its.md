---
title: 'Story 30.14: Show a press with no known outcome as not known yet, then its true result'
type: 'bugfix'
created: '2026-12-15'
status: 'done'
baseline_revision: 'dec9cd0946fa19a3bdaae6a6eb24bf9d092d2580'
baseline_commit: 'dec9cd0946fa19a3bdaae6a6eb24bf9d092d2580'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** A press answered 503 `no-outcome` (the press deadline passed while its command was queued or running) shows the failure notice, "OcuDocket could not load or do that." (`approve-press.ts` `failed()`, the same in `confirm-press.ts` and `settings-press.ts`). That reads as failed and put back. But the press may still apply: Story 30.12 check 6 measured the Approve applied about 20 s after its 503 (DW-757). After that late apply, the refetched decision reads settled while the failure notice still stands in its block.

**Approach:** Add a new press view `no-outcome`, chosen only for a 503 `no-outcome`. It shows one new catalog sentence (veto item, Design Notes) in the warning tone, then the existing decision-log sentence and link, and offers the press again, as the `no-answer-yet` view does. The view goes once the item reads settled on a refetch after the state version moves (AD-14). For a decision that is `settled` or `failed`, for a job that is `confirmed` or `failed`, and for the minimum days when the list reads the pressed value, the screen then shows that state as it already draws it. Every other error keeps today's failure notice.

## Boundaries & Constraints

**Always:**
- The view is chosen only on `ApiError` code `no-outcome`. Every other error keeps today's view: 500, 504, no connection, an empty 2xx (`no-answer`), the 65 s limit (`no-answer-yet`), refusals, `not-ready` and `changes-stopped`.
- The screen picks literal catalog keys and parses nothing (AD-15).
- The new sentence is a catalog entry, copied word for word from Design Notes.
- No new status field, no polling of its own: the true result comes from `versionedLoad`'s refetch (AD-14).
- A test added or changed is shown red on today's tree first (Rule 19), with a `mutation:` line.
- Stack work runs on ONE throwaway `ci/stack.sh` stack `e3014`, started and torn down by the stage that uses it, never on slot C.

**Never:**
- Change `common.error.no-outcome` (the wire message), the press deadline, `PRESS_LIMIT_MS` or any server flow.
- Change the `no-answer` or `no-answer-yet` behavior.
- Add a component name that EXPERIENCE and DESIGN do not name (AD-18). Use `ocu-result-notice`, as `no-answer-yet` does.
- Edit a held file (`held-files.txt`: notably `ci/install-tier.sh`, `ci/static-checks.sh`, `.github/workflows/ci.yml`), a planning artifact or `README.md`.
- Start a hosted run.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Approve, 503 | `approveDecision` rejects `ApiError(503,'no-outcome')` | Stays on the decision. In the pressed block: a warning `ocu-result-notice` with `press.notice.no-outcome`, then `shell.failure.no-answer` and an `Open the decision log` link (`#/log`) when the `log` feature is listed. No `ocu-failure-notice`, no "OcuDocket could not load or do that.". Approve is offered again. Nothing is marked, and no `approve-applied` guide event. | today: failure notice |
| Then applied late (DW-757) | The view refetches; the decision reads `settled` | The approved line and the "Chosen" pill show. The notice is gone. No Approve. | today: the failure notice stays |
| Then failed and put back | Refetch reads `failed` | The "Failed" pill and the served failure sentence show. The notice is gone. | — |
| Still open | Refetch reads `open` | The notice stays, and Approve is offered | — |
| Pressed again | Approve under the notice | Sent once more. The progress line replaces the notice, and the server answers as it does | — |
| Confirm, 503 | `confirmJob` rejects no-outcome | The same notice in the job's row. Confirm is offered. The spoken words (`confirmWords`) are the notice's words. | today: failure notice, no Confirm |
| Then settled | The strip refetch reads the job `confirmed` / `failed` | The row's "confirmed" pill, or the "Failed" pill with its failure sentence. The notice is gone. | — |
| Minimum days, 503 | `changeMinimumDays` rejects no-outcome while pressing N days | The same notice in the row. The button is offered. | today: failure notice |
| Then applied | The settings refetch reads N as current | The notice is gone. The row shows N as current | — |
| Then not N | The refetch still reads the old value | The notice stays. Its log pointer gives the answer (Decided in-stage c) | — |
| No `log` feature | Any of the above | The notice without the log sentence and link | — |
| Real stack (browser) | Two slow reconciles queued, then Approve | The notice at about 50 s. Then the approved line, with the notice gone. The failure notice never shows. | today: red |

</intent-contract>

## Code Map

- `web/src/app/decisions/approve-press.ts`:
  - `refused`, `notReady` and `stopped` (L31-44): add `noOutcome(error)` beside them.
  - `failed()` (L188-205): the final `else` maps every other error to `no-answer`.
- `web/src/app/decisions/option-block.component.ts`:
  - `PressView` (L19-23).
  - `pressOpen` (L85-88) offers Approve under `no-answer-yet`.
  - `logPath` (L90).
  - Template `.html` L34-46: the `@switch` of the press views. The `no-answer-yet` case is the sibling, and `failure-notice.component.html` holds the log sentence and link markup.
- `web/src/app/decisions/decision-detail.component.ts`:
  - `approvable` (L66-72) names `no-answer-yet`.
  - The settled and failed render is in `.html` L1-14.
- `web/src/app/decisions/decision-view.component.ts`:
  - `carriedPress` (L83).
  - `versionedLoad` (L63) refetches on every `frame.version()` move (`shell/versioned-load.ts`; `frame.ts` `POLL_MS` 2000).
  - `ApprovePress` keeps the press until `clear` or the next epoch (`changed-figures.ts`: the epoch moves on an action start or a reset, never on a version move).
- `web/src/app/strip/confirm-press.ts`:
  - `ConfirmView` (L16) includes `PressView`.
  - `failed()` (L141-156).
- `web/src/app/strip/confirm-notice.component.ts`:
  - `confirmWords` (L25-43) is an exhaustive switch.
  - `.html` L7-26.
- `web/src/app/strip/todo-strip.component.html` L23 `[press]="press.viewFor(job.uid)"`.
- `job-row.component.ts` L66-71: the pills from `job().state`. `.html` L30-38: Confirm is hidden only for `no-answer`.
- `web/src/app/settings/settings-press.ts`:
  - `SettingsView` (L16-22).
  - `change()` (L57-86).
  - `failed()` (L93-108).
- `settings-panel.component.ts`: `view` (L70), `logPath`, `current` (L89).
- `settings-panel.component.html` L60-80: the row's `@switch`.
- `src/OcuDocket/Text/Press.cls`: the doc (L1-5) and `press.notice.no-answer-yet` (L24), the sibling entry.
- `Text/Shell.cls` L29-31: the failure notice's words, reused.
- `contract/codes.json` L51-55: the `no-outcome` description. Its last sentence, "The screen shows the failure notice with its decision log sentence.", becomes untrue.
- `ci/tests/contract-step-2a.test.sh` L315-324 pins that description's "Deadline", "50 seconds" and "60 seconds". Keep them.
- Specs that pin today's 503 view (not held):
  - `decisions/decision-detail-approve.spec.ts`: L357-375 (went back), L564-628 (the "no answer" table, whose first row is 503), L604-626, L715-728.
  - `strip/strip-confirm.spec.ts` L462-505 (the table's first row, and the "Try again" test with `noOutcome`).
  - `settings/settings-panel.spec.ts` L330-360 (first row) and L390.
  - `strip/strip-announce.spec.ts` L195-205 (the views table).
  - Gallery: `web/components/decision-detail.spec.ts` L1205-1228 and `web/components/strip.spec.ts` L711-730 (`presses.noOutcome`).
  - The refetch gallery pattern (`seen.served.answer` plus `seen.instance.stateVersion`) is at L798-810.
  - `web/tools/contract-examples.mjs` L190-210: `pressAnswers.noOutcome`, unchanged.
- Browser:
  - `web/browser/stack.ts`: `session`, `signIn`, the `OCD_SCREEN_*` variables.
  - `web/browser/decision-log.spec.ts`: the header, `PRESS_LIMIT_MS`, `approveThroughApi`, `KEEP` and the staged uids (L12-40). This is the sibling.
  - `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls` `QueueSlowReconcile(count)` (L373): it prints `RES queue ...` twice, then `RES queued ok`. `Unstage` (L735) removes the slow command.
  - `ci/tier3/approve.test.sh` L330-341 is check 6, the same late apply over HTTP.
- `ci/install-tier/log.sh`:
  - Header L1-35.
  - The `pack-list.spec.ts` block (L106-120) is the pattern for the new spec's block. The trap unstages and takes the stack down.
  - It is not held. `ci/install-tier.sh` is held: do not edit it.

## Tasks & Acceptance

**Execution:**
1. Text and contract, no behavior:
   - `src/OcuDocket/Text/Press.cls`: add `press.notice.no-outcome` (Design Notes, word for word) and update the class doc.
   - `contract/codes.json` `no-outcome`: replace its last sentence with "The screen says that the outcome is not known yet."
   - Run `cd web && node tools/generate.mjs`.
2. Red first, tests only:
   - `decision-detail-approve.spec.ts`:
     - Move the 503 row out of the "no answer" table into a new `describe('no outcome')`, with one test for each of the matrix rows from "Approve, 503" to "Pressed again", plus the "No `log` feature" row.
     - The settled and failed refetches use `served('settled')` / `served('failed')` with the uid set and `frame.version.set(...)`, as L548-551 do.
     - In the went-back, L604-626 and L715 tests, use `500 internal`, which keeps today's view pinned. The L604 no-pointer test moves to the new block.
   - `strip-confirm.spec.ts`:
     - The 503 row becomes a `no outcome` block: the notice in the row and Confirm offered; then `stripNow('confirmed')` (and `'failedConfirm'`) with `moveVersion`, and the pill shows with the notice gone.
     - The "Try again" test uses `500 internal`.
   - `strip-announce.spec.ts`: add a `no-outcome` row to the views table.
   - `settings-panel.spec.ts`:
     - The 503 row moves to a `no outcome` test: the notice in the row, then the list served with the pressed value current and a version move, and the notice is gone. A list still at the old value keeps the notice.
     - L390 stays as it is (the status node).
   - Gallery `components/decision-detail.spec.ts`:
     - L1205's test becomes "no outcome": the notice with its warning colors and contrast, Approve offered, then a refetch serving settled, and the approved line with no notice.
     - Keep one no-answer gallery test on a 500 `internal` body: `common.error.internal`, inline.
   - Gallery `components/strip.spec.ts` L711: the same split, with `serveStrip(..., 'confirmed', ...)`.
   - New `web/browser/no-outcome.spec.ts` (DW-757). The header says what it needs, the `--log` stage, as `decision-log.spec.ts` does. Steps:
     - Read `zz-test-decision__zz-t02` over the API and require it `open`. On anything else, fail with a plain message; never skip.
     - Open it signed in, and select `keep`.
     - Run `QueueSlowReconcile(2)` through `session` and require `queued ok`.
     - Press Approve at once.
     - Expect the notice with the Golden literal (a constant, as `BANNER_GONE` is), then `.approved-line` and no notice. Allow `test.setTimeout(300_000)` and a timeout of 120 s for the settle.
     - Watch the whole time that `ocu-failure-notice` never appears (`page.locator(...).count()` sampled, or a `MutationObserver` flag) and that "OcuDocket could not load or do that." never shows.
     - Print `no_outcome_seconds=` (from the press to the notice) and `late_apply_seconds=` (from the press to the approved line).
   - `ci/install-tier/log.sh`: after the `pack-list.spec.ts` block, run `browser/no-outcome.spec.ts` on the same stack with its own PASS or FAIL line: rc 0, the file named in the output, no `skipped`, and both `=` lines printed (`grep -h` them). Update the header.
   - Observe red and record the `red-first:` lines.
3. `approve-press.ts`:
   - `export function noOutcome(error)`: `ApiError` with code `no-outcome`.
   - In `failed()`, a `noOutcome` branch before the last `else`, after the epoch check: `this.show(uid, optionId, epoch, { kind: 'no-outcome' })`.
   - Update the class doc.
4. `option-block.component.ts` and `.html`:
   - `PressView` gains `{ kind: 'no-outcome' }`.
   - `pressOpen` admits it.
   - A new `@case ('no-outcome')`: `<ocu-result-notice tone="warning">` holding `<p class="sentence">` with `press.notice.no-outcome`, then, when `logPath()` is set, the log sentence and the `link link-standalone` `routerLink` of `failure-notice.component.html`. Add `RouterLink`.
   - Update the docs.
5. `decision-detail.component.ts`: `approvable` admits `no-outcome`.
6. `decision-view.component.ts`: `carriedPress` returns null for a `no-outcome` view when `decision()` is defined and its state is not `open`. Update the doc.
7. `confirm-press.ts`: a `noOutcome` branch in `failed()` shows `{ kind: 'no-outcome' }`. Update the doc.
8. `confirm-notice.component.ts` and `.html`:
   - A `@case ('no-outcome')` with the same markup.
   - `confirmWords` returns the notice sentence, plus `shell.failure.no-answer` when the log path is set (the `no-answer` case's form).
9. `todo-strip.component.ts` and `.html`:
   - `shownFor(job)`: `press.viewFor(job.uid)`, but null for a `no-outcome` view when `job.state !== 'open'`.
   - Bind it at L23. The orphan path stays as it is.
10. `settings-press.ts`:
    - `SettingsView` gains `{ kind: 'no-outcome'; readonly days: number }`.
    - `failed(error, epoch, days)` gets a `noOutcome` branch.
    - Update the doc.
11. `settings-panel.component.ts` and `.html`:
    - `view` is null for a `no-outcome` view whose `days` equals the served current choice.
    - Add the `@case ('no-outcome')` with the same markup.
12. Run Verification and record every `mutation:` line.

**Acceptance Criteria:**
- Given an Approve, a Confirm or a minimum-days change answered 503 `no-outcome`, when the screen shows the answer, then:
  - its place holds the warning notice `press.notice.no-outcome` (plus the log sentence and link while `log` is listed);
  - no failure notice and no "OcuDocket could not load or do that." shows;
  - the press is offered again.
  - The web unit specs and the gallery pin it, red on today's tree.
- Given that press, when the state version moves and the decision reads `settled` (or `failed`), the job reads `confirmed` (or `failed`), or the minimum days read the pressed value, then:
  - the notice is gone;
  - the screen shows that state: the approved line and "Chosen"; the "Failed" pill and sentence; or the "confirmed" pill; or the new current value.
  - The unit specs pin both settled screens for Approve and Confirm.
- Given a real stack (`e3014`, staged as `--log` stages it) with two slow reconciles queued ahead of an Approve, when `web/browser/no-outcome.spec.ts` runs, then (DW-757):
  - it is red on today's tree (the failure notice at the 503);
  - after the fix, the notice shows, then the approved line, and the failure notice never shows.
  - `no_outcome_seconds` and `late_apply_seconds` are recorded.
- Given the change, when `ci/catalogs.py check`, `ci/contract.py check`, `contract-step-2a.test.sh` and `contract-content.test.sh` run, then each passes. The full web unit suite, `node --test tools/`, `npm run lint`, `ci/static-checks.sh` and tier 1 pass too.

### Review Findings

Code review 2026-12-15 (stage cr-1; layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). Each line gives severity, fix-risk and footprint.

- [x] [Review][Patch] AD-22: the browser spec names the Golden sentence and the failure words as literals (`NOTICE`, `FAILURE_WORDS`). The Golden sentence is not Fixed wording, and it is in its veto window, so a rewording would turn the release run's `--log` case red, and no catalog check would catch it. Read both by catalog key through `ci/catalogs.py dump`, as `demo.spec.ts` and `frame.spec.ts` do [web/browser/no-outcome.spec.ts:19] (high; fix-risk low, sibling pattern, same strings; in-story)
- [x] [Review][Patch] The `no-outcome` view is hidden by a derived filter, never cleared. After the screen has read the true result, it can come back. The job read `confirmed` can later leave the strip, and the orphan path then shows "Not known yet ... may still be applied" alone. The minimum days read at the pressed value can later change again through another actor. Fix: clear the stored press once the true result is read, with effects in the strip and the settings panel (the strip's existing `effect` + `untracked` pattern) [web/src/app/strip/todo-strip.component.ts:59, web/src/app/settings/settings-panel.component.ts:77] (medium; fix-risk low; in-story)
- [x] [Review][Patch] AC 1 says the gallery pins the notice for all three presses, but no gallery test draws the minimum-days notice: warning colors, contrast in light and dark, the log link, the button offered, and the drop [web/components/settings.spec.ts] (medium; fix-risk low; in-story)
- [x] [Review][Patch] The minimum-days drop never fires while changes are stopped. `current()` reads `choices()`, which is null while stopped, but the row's `@switch` still renders. Read the served list instead [web/src/app/settings/settings-panel.component.ts:79] (low; fix-risk low; in-story)
- [x] [Review][Patch] After the reader goes back and opens the decision again, `selectedId` falls back to the first block, while the carried `no-outcome` (or `no-answer-yet`) notice stands on the pressed option. Approve is then offered under another option, beside "Wait before you press again". Fall back to the carried press's option before the first block [web/src/app/decisions/decision-detail.component.ts:95] (low; fix-risk low; in-story)
- [x] [Review][Patch] Rule 14: literal U+00B7 in the new gallery line, copied from the line of the 500 test [web/components/strip.spec.ts:731] (low; fix-risk low; in-story)
- [x] [Review][Patch] Doc comments narrower than the contract and now stale. "Queued or running" leaves out the never-sent case that `codes.json` names (`Text/Press.cls`, `approve-press.ts`, `confirm-press.ts`, `settings-press.ts`). "A call that ends without an answer or a refusal is a call with no answer" and the doc of `pressOpen` predate `no-outcome` [src/OcuDocket/Text/Press.cls:63, web/src/app/decisions/approve-press.ts:282] (low; fix-risk low; in-story)
- [x] [Review][Patch] The decision block's no-answer failure notice lost its only log-off pin, because that test moved to the `no-outcome` block. Pin it again on a 500 `internal` [web/src/app/decisions/decision-detail-approve.spec.ts:601] (low; fix-risk low; in-story)
- [x] [Review][Patch] The "then settled" Approve test asserts that the guide hears no `approve-applied`, which is the DW-803 defect, as if it were required. Drop that assertion [web/src/app/decisions/decision-detail-approve.spec.ts:412] (low; fix-risk low; in-story)
- [x] [Review][Defer] Is the Golden sentence true for a no-outcome press that was never sent? `Press.FindFullName` sends the full-name lookup through the change item's queue with all the time left. Behind a backlog of 49 s or more (DW-757 cites a reconcile of up to 80 s), `Decisions.Pressed` finds `call.Left < 1` and sends nothing (`ChangesTest` `TestAPressWhoseLookupUsesUpItsDeadlineAnswersNoOutcomeAndSendsNoCommand`). The notice then says "may still be applied. Wait before you press again" for a press that will never apply, and it never clears while the item stays open. The API answers both cases alike, and the Design Notes evidence cites only the queued case [src/OcuDocket/Text/Press.cls:74] — deferred: DW-804 decision-pending owner=burndown (Planner's wording call, with the veto item; non-blocking) (medium; fix-risk low; in-story)
- [x] [Review][Defer] The API and MCP channel answer `no-outcome` with `common.error.no-outcome` ("OcuDocket could not load or do that. ..."), which reads as failed for an outcome not known. Decided in-stage (h) kept it out of this story [src/OcuDocket/Text/Common.cls:24] — deferred: pre-existing; DW-805 decision-pending owner=burndown (wording for the Planner; non-blocking) (medium; fix-risk low; out-of-footprint)
- [x] [Review][Defer] A late-applied Confirm never reports `confirm-applied` either, so a guide step waiting on it stays open: DW-803's gap holds for Confirm as well as Approve [web/src/app/strip/guide.ts] — deferred: occurrence appended to DW-803 (medium; fix-risk low; in-epic)
- [x] [Review][Defer] `ci.yml`'s install-probes time basis has no term for the `--log` case's new spec (QA: `log_seconds=659` with it). `ci.yml` is held [ci/install-tier/log.sh:124] — deferred: occurrence appended to DW-800 (low; fix-risk low; out-of-footprint)

Rejected:
- blind-hunter: the browser spec has no `watchProblems`, no `chosenOption` check and no POST count. low: the gallery no-outcome tests fail on any page or console error other than the 503 for the same screens, and the approved line and the API's `settled` show the press applied. A change would need a stack run for no new evidence.
- edge-case-hunter (twice): a Confirm whose job left the strip before it was ever read confirmed keeps the notice. by-design, Decided in-stage (d). The patch above clears the press once the job has been read confirmed or failed.
- edge-case-hunter and acceptance-auditor: a minimum-days change that fails or is refused after the 503 keeps the notice. by-design, Decided in-stage (c), the lead's veto ruling.
- edge-case-hunter: Approve offered on another option while the notice stands. false: the server refuses that press `not-open` once the first press has applied ("Not applied. ... your press changed nothing."), or applies what was pressed if the first was never sent (AD-10). The screen tells the truth either way.
- verification-gap: the browser spec depends on the `--log` stage and leaves `zz-t02` settled. by-design, Decided in-stage (g). A settled decision opens again only through a reset. `decision-log.spec.ts` follows the same model, and this spec fails with a plain message rather than skipping. The "either order" line is spec text.
- verification-gap: the recorder and the gallery tests' second halves were never seen red. low: Rule 19 asks for one mutation per AC. AC 3 has two observed reds, and the unit-level `carriedPress`/`shownFor` mutations pin the gallery halves.
- verification-gap: AC 4 has no `mutation:` line. false: AC 4 is a gate with no behavior of its own (Verification).
- verification-gap and acceptance-auditor: the Auto Run Result's residual risk and the QA record disagree. low, and the fix would edit the spec under review. The QA record (one `install-tier.sh --log` run, PASS) supersedes it.
- acceptance-auditor: pressing again can bring "Not applied". false: that is true of the second press, and nothing applies twice (AD-10).
- acceptance-auditor: more than one stack name was used (`e3014q`, `log$$`). false: these were stage choices with no code consequence, and every stack was taken down.

## Spec Change Log

## Review Triage Log

### 2026-12-15 - Review pass
- verdicts: 24 rows (findings the layers shared are one row) - high 0, medium 1, low 6, false 17 (the harm is a behavior the spec decided in-stage, or does not occur), maybe-false 0
- findings:
  - `[medium]` `[patch]` verification-gap: `status-regions.spec.ts` view tables lack `no-outcome` (the spec names that file a shared surface) - added `{ kind: 'no-outcome' }` to both tables; the specs pass.
  - `[low]` `[patch]` verification-gap: nothing pins that only code `no-outcome` selects the view (a mutation to `status === 503` stayed green) - added `a 503 with another code` to the approve "no answer" table; mutation `noOutcome` -> `error.status === 503` turned that test red, then restored.
  - `[low]` `[reject]` verification-gap: the `log.sh` block was never run through `install-tier.sh --log` - its greps match the green browser log's output (`^no_outcome_seconds=50.2`, `^late_apply_seconds=71.8`, `1 passed`); `install-tier.sh` is held, and the hosted run is the first host.
  - `[low]` `[reject]` blind-hunter: the spec's Verification Record cites scratchpad log paths - the stage prompt asks for the log path in each `red-first:` line; the paths hold no secrets or names.
  - `[low]` `[reject]` blind-hunter and edge-case (settings): a notice hidden by a derived filter could return if the value later moves to another value by another actor - needs a second actor changing the setting before the next press; a press epoch replaces it on any action of this reader.
  - `[low]` `[reject]` edge-case: the browser spec's recorder lives on `window` and a floating `waitForResponse` promise - affect only a failing or reloading run; not reachable in the passing path.
  - `[low]` `[reject]` blind-hunter: loose spots in the browser spec (array copy, 120 s waits near the 300 s timeout) - measured 50.2 s and 71.8 s leave room; the 120 s settle and 300 s timeout are the spec's own numbers.
  - `[reject]` blind-hunter and edge-case: an orphaned Confirm (job gone from the strip) keeps the notice - Decided in-stage (d): the outcome is not known.
  - `[reject]` blind-hunter and edge-case: Approve is offered again under "Wait before you press again", so a second press can be refused - Decided in-stage (a): a press that was never sent would leave the view stuck; the server refuses a second press (AD-10).
  - `[reject]` blind-hunter and edge-case: a settings change that failed and was put back keeps the notice; refetches that stop leave the notice - Decided in-stage (c); the log pointer answers.
  - `[reject]` blind-hunter: the settings third case (list reads a value that is neither old nor pressed) - the notice stays, as for the old value; no harm named.
  - `[reject]` blind-hunter: browser coverage is the Approve press only - the spec's AC 3 names Approve; Confirm and settings are pinned by unit and gallery specs.
  - `[reject]` blind-hunter and verification-gap: the browser spec depends on `decision-log.spec.ts` having staged `zz-t02`, and leaves it settled - Decided in-stage (g) and Task 2: it requires `open` and fails with a plain message otherwise; it never skips.
  - `[reject]` blind-hunter: `common.error.no-outcome` still carries the failure sentence - Decided in-stage (h); the wire message is not this story's.
  - `[reject]` blind-hunter and verification-gap: no mutation for `pressOpen`, the templates, `confirmWords`, the log sentence or the still-open rows - Rule 19 asks one mutation per AC; the spec's list is recorded and each passes; the offered-again and log assertions are named in the unit tests.
  - `[reject]` blind-hunter: the Auto Run Result still read `ready-for-dev` - rewritten at finalize.
  - `[reject]` edge-case: the removed no-answer test without a log pointer - the spec's Task 2 moves it into the new block; the failure notice's log-off branch has its own coverage in `failure-notice` specs.
  - `[reject]` edge-case: the link text is not in `confirmWords` - the spec says the spoken words follow the `no-answer` case's form.
  - `[reject]` verification-gap: AC 3's browser spec has only a red-first line, with half of it never red - the spec's mutation for AC 3 is "the browser red run on today's tree"; recorded.
  - `[reject]` verification-gap: the browser spec's header wording and long doc lines - cosmetic.
  - `[reject]` intent-alignment auditor: descriptive report; it lists the Approve-only real stack, mocked refetch at the unit level, and the orphan Confirm path, all of which are in the spec's design decisions. No defect claimed.
  - `[reject]` edge-case: the Approve path keeps the press stored after the decision reads settled - the derived `carriedPress` hides it, and a settled decision cannot read open again.
  - `[reject]` blind-hunter: the Approve refusal path (`not-open` after a late apply) goes home - existing refusal behavior, outside this story (Never: change `no-answer`/refusals).
  - `[reject]` blind-hunter: the sentence "may still be applied" never turns into a final answer for the minimum days - Decided in-stage (c).

## Design Notes

**Golden text (public; veto window; with evidence):**
- `press.notice.no-outcome`: "Not known yet. Your action has not finished, and it may still be applied. Wait before you press again."
- Evidence:
  - "has not finished": `codes.json` no-outcome says "not sent, or had not finished when the press deadline ... passed". `Api/Decisions.cls` L23, `Strip.cls` and `Settings.cls` answer no-outcome by the deadline.
  - "may still be applied": `codes.json` says "The press may still be applied". 30.12 check 6 measured it: 503 at 49.98 s, then settled with the press record `applied`.
  - "Wait before you press again": the screen offers the press again (decision a). A second press after the first applied is refused (AD-10: a press names what it rests on, and the change item refuses it when that no longer holds; `Decisions.cls` refuses `not-open`).
- Reused after it, unchanged: "The decision log shows whether your action was applied." and "Open the decision log" (`shell.failure.no-answer` and `shell.failure.open-log`; EXPERIENCE L479 and L683). This is the true half of `common.error.no-outcome`. Its first sentence, "OcuDocket could not load or do that.", is the part this story removes from the screen.
- Contract text: the `codes.json` no-outcome description ends "The screen says that the outcome is not known yet." Evidence: tasks 3, 7 and 10 choose the notice for exactly this code.
- No EXPERIENCE or DESIGN text exists for this state. EXPERIENCE's "No answer" row (L683) gives the failure notice for every no-answer case.

**Needs planning change (lead; not blocking):**
- EXPERIENCE.md State Patterns "No answer" (L683) and L269/L479 ("After a press that got no answer ... the failure notice") should gain a row for a 503 no-outcome: this notice, the press offered again, the notice gone once the item reads settled.
- The `review-judge-walk.md` F17 "sub-state for an outcome not yet known" is this.

**Decided in-stage:**
- (a) The press is offered again under the notice, as after `no-answer-yet` (`option-block.component.ts` L30, L85). Reasons:
  - A no-outcome press can be one that is never sent (`ChangesTest`: a lookup that used up its deadline sends no command), and hiding the press would leave that view stuck.
  - A second press is safe: the server refuses it once the first applied (AD-10).
- (b) The notice goes only when the item reads a settled state on a refetch. A refetch that still reads `open` keeps it.
- (c) The minimum days have no state field. A change that fails and is put back after a no-outcome reads the same as one still queued, so the notice stays and its log pointer answers. Approve and Confirm show both results. Reading the log to tell the two apart is larger than this story. The Planner may judge.
- (d) A Confirm whose job the strip no longer serves keeps the notice: the outcome is not known.
- (e) `no-answer` (500, 504, no connection, an empty 2xx) and `no-answer-yet` are unchanged. The AC names 503 `no-outcome`.
- (f) No new component (AD-18 names components as EXPERIENCE and DESIGN do). The markup is the `no-answer-yet` notice plus failure-notice's log lines, copied in three templates for that reason (Rule 2).
- (g) The browser spec runs in the `--log` case, after `pack-list.spec.ts`. That stack is staged with open test decisions (restaged by `decision-log.spec.ts`'s last test), and the trap unstages it.
- (h) `common.error.no-outcome` (the wire message, which the MCP tool passes through) is not changed: this story is the screen's.

**How the screen learns the true result:**
- `frame.ts` reads the status every 2 s (`POLL_MS`, L8). AD-14 says "the version moves at the end of every command that changed what a reader can see".
- `versioned-load.ts` L38-41 reruns the view's load on a version move: `decision-view.component.ts` L63, `todo-strip.component.ts` L44 and `settings-panel.component.ts` `loaded`.
- The refetched state draws itself: `decision-detail.component.html` L1-14 and `job-row.component.ts` L66-71.
- Tasks 6, 9 and 11 drop the `no-outcome` view once it does.
- Not used:
  - The home notice: no answer was given.
  - The log: it is a pointer only.

**Presses covered:** Approve (both results), Confirm (both results), the minimum days (applied; failed per decision c).

**ADs:**
- AD-14: the refetch on a version move, and `no-outcome` listed once in `contract/`.
- AD-15: a catalog sentence and literal keys.
- AD-10: the second press is refused by rests-on.
- AD-18: component names.
- AD-22: the browser tier on a stack.
- No AC contradicts an AD.

**Rule 2:**
- `noOutcome` extends the `notReady`/`stopped` helpers.
- The view kind extends `PressView`/`SettingsView`, beside `no-answer-yet`.
- The browser spec is a sibling of `decision-log.spec.ts`, and its `log.sh` block copies the `pack-list.spec.ts` block.
- `QueueSlowReconcile(2)` is reused as it is.

**Integration ACs:** no new service.
- Consumes: the `no-outcome` code (`contract/codes.json`) and the state version (`versionedLoad`).
- Consumed-by: Story 30.5's release run (install tier `--log` runs the browser spec) and Story 30.3's rehearsal.

**Ledger:** DW-757 is addressed by the matrix row "Then applied late (DW-757)", AC 3 and the browser spec.

**Time:** the `--log` case grows by about 2 to 3 min locally: the session, `RecomputeTest.Settle` and about 75 s to the late apply (inference until measured). It runs in the hosted `install-probes` job, whose basis is 85.67 min against `timeout-minutes: 154`, so it fits (inference). `ci.yml` is held, and its basis comment can take the term after Epic 21 merges (as DW-800). No held-file grant is needed.

**Footprint extensions (none held):**
- `src/OcuDocket/Text/Press.cls` and `contract/codes.json`.
- The web files of tasks 3-11 and their specs.
- `web/components/{decision-detail,strip}.spec.ts`.
- `web/browser/no-outcome.spec.ts` (new) and `ci/install-tier/log.sh`.

**Not this story's:** the guide hears no `approve-applied` after a late apply, so a step waiting on it stays open. The decision leaves the list, but the guide does not move on. The lead may route it.

## Verification

Throwaway environment: `S=<tmp>/claude-501/s/808540221120/scratchpad; export TMPDIR=$S OCD_STACK_ROOT=$S`. Files there start with `e30-14`. One command per foreground call with `timeout: 600000`.

Shared surfaces:
- `PressView` and `SettingsView`: `confirmWords` and the view tables in `strip-announce.spec.ts` and `status-regions.spec.ts`.
- The catalog's key set: one new key.
- The `codes.json` no-outcome description.
- The 503 rows of the "no answer" tables (moved).
- `log.sh`'s sequence and time.
- Every test added or changed passes on a fresh environment, in either order.

**Commands:**
- (loop) `cd web && node tools/generate.mjs > $S/e30-14-gen.log 2>&1; echo rc=$?`. Expected: rc 0.
- (loop) `cd web && npx ng test --watch=false --include='src/app/decisions/decision-detail-approve.spec.ts' --include='src/app/strip/strip-confirm.spec.ts' --include='src/app/strip/strip-announce.spec.ts' --include='src/app/settings/settings-panel.spec.ts' > $S/e30-14-unit.log 2>&1; echo rc=$?`. Expected: rc 0. Red first: rc≠0 only in the new no-outcome rows.
- (loop) `cd web && npx ng build --configuration gallery > $S/e30-14-gal-build.log 2>&1; echo rc=$?`, then `cd web && npx playwright test --config playwright.gallery.config.ts components/decision-detail.spec.ts components/strip.spec.ts > $S/e30-14-gal.log 2>&1; echo rc=$?`. Expected: rc 0 for both.
- (loop) `python3 ci/catalogs.py check && python3 ci/contract.py check && bash ci/tests/contract-step-2a.test.sh && bash ci/tests/contract-content.test.sh && bash -n ci/install-tier/log.sh`. Expected: pass.
- (once, red, then green) the browser spec on `e3014`:
  - First, `docker compose ls -a | grep ocd-epic-30` must print nothing.
  - Start: `bash ci/stack.sh up --name e3014 > $S/e30-14-up.log 2>&1`, then read `port=`. Do this on the tree after task 2 and before tasks 3-11.
  - Stage: in `bash ci/stack.sh session --name e3014 SC`, run `Set ^OcuDocket.Config("steps") = "0 1 2a"`, `Set sc = ##class(OcuDocket.Test.Tier3.Flow.ApproveFlowTest).Stage(3, 1)` and a `RES staged` line. Expect `staged ok`.
  - Run: `cd web && OCD_SCREEN_STACK=e3014 OCD_SCREEN_URL=http://127.0.0.1:<port>/ocudocket/ OCD_SCREEN_USER=<log.sh's user> OCD_SCREEN_PASSWORD=<log.sh's pw> npx playwright test browser/no-outcome.spec.ts > $S/e30-14-browser-red.log 2>&1; echo rc=$?`. Expected: red on the failure notice. The password is never printed.
  - After tasks 3-11: `bash ci/stack.sh reload --name e3014`, stage again, and run once more to `$S/e30-14-browser-green.log`. Expected: rc 0, with both `=` lines.
  - Then `Do ##class(OcuDocket.Test.Tier3.Flow.ApproveFlowTest).Unstage()` and `bash ci/stack.sh down --name e3014`.
- (once) `cd web && npx ng test --watch=false > $S/e30-14-unit-all.log 2>&1; echo rc=$?`, `cd web && node --test tools/ > $S/e30-14-tools.log 2>&1; echo rc=$?` and `cd web && npm run lint > $S/e30-14-lint.log 2>&1; echo rc=$?`. Expected: rc 0 for each.
- (once) `bash ci/static-checks.sh > $S/e30-14-static.log 2>&1; echo rc=$?`. Expected: rc 0.
- (once) `bash ci/tests/python-unit.test.sh > $S/e30-14-pyunit.log 2>&1`, then grep `FAIL:` and `ERROR:`. Expected: none.
- (once, at the end) `docker compose ls -a | grep ocd-epic-30`. Expected: nothing.

Mutations (Rule 19), one per AC:
- AC 1: the `noOutcome` branch removed from `approve-press.ts` `failed()` → the approve no-outcome tests go red (failure notice). The same in `confirm-press.ts` and `settings-press.ts` → their specs go red.
- AC 2: the `carriedPress` drop removed → the approve "then settled" test goes red (the notice stays). `shownFor`'s drop removed → the confirm "then confirmed" test goes red. The settings `view` drop removed → the settings "then applied" test goes red.
- AC 3: the browser red run on today's tree.
- AC 4 is a gate with no behavior of its own: no mutation. The `codes.json` sentence has no test; it is recorded as unpinned.

## Verification Record (implement stage)

red-first (Rule 19), on today's tree with only the `PressView`/`SettingsView` kind and the `confirmWords` case added so the specs compile:
- red-first: web unit specs (`decision-detail-approve`, `strip-confirm`, `strip-announce`, `settings-panel`): 19 failed, 153 passed; the new no-outcome rows failed on "OcuDocket could not load or do that." where "Not known yet..." was expected, and the settled, failed, still-open, pressed-again and went-back rows on the failure notice standing. Log: <tmp>/claude-501/s/808540221120/scratchpad/e30-14-unit-red.log.
- red-first: gallery `components/decision-detail.spec.ts` and `components/strip.spec.ts`: 4 failed (the new no-outcome test in light and dark in each file), 202 passed. Log: <tmp>/claude-501/s/808540221120/scratchpad/e30-14-gal-red.log.
- red-first: browser `web/browser/no-outcome.spec.ts` on stack e3014 (staged as `--log` stages it): red after 2.0 m; the page showed " OcuDocket could not load or do that.The decision log shows whether your action was applied.Open the decision logTry again" where the Golden sentence was expected. Log: <tmp>/claude-501/s/808540221120/scratchpad/e30-14-browser-red.log.

green after tasks 3-11:
- Unit specs of the four files: 173 passed (<tmp>/claude-501/s/808540221120/scratchpad/e30-14-unit.log); the whole suite: 49 files, 1131 tests passed.
- Gallery: 206 passed (<tmp>/claude-501/s/808540221120/scratchpad/e30-14-gal.log).
- Browser on e3014 after `ci/stack.sh reload` and a new stage: passed; `no_outcome_seconds=50.2`, `late_apply_seconds=71.8` (<tmp>/claude-501/s/808540221120/scratchpad/e30-14-browser-green.log). The stack was unstaged and taken down; `docker compose ls -a | grep ocd-epic-30` prints nothing.
- `ci/catalogs.py check`, `ci/contract.py check`, `contract-step-2a.test.sh`, `contract-content.test.sh`, `bash -n ci/install-tier/log.sh`: pass. `node --test tools/`, `npm run lint`, `ci/static-checks.sh`: rc 0.
- After the review patches: the five web unit files 191 passed; gallery 206 passed; the whole suite 49 files, 1132 tests passed; `node --test tools/`, lint and `ci/static-checks.sh` rc 0; `python-unit.test.sh` PASS (1887 tests, no `FAIL:` or `ERROR:`).

mutations (each applied, observed red, restored from a scratchpad copy; `git status --short` unchanged):
- mutation: `approve-press.ts` `failed()` `noOutcome` branch off: 7 approve no-outcome tests red.
- mutation: `confirm-press.ts` `noOutcome` branch off: 6 confirm no-outcome tests red.
- mutation: `settings-press.ts` `noOutcome` branch off: 4 settings no-outcome tests red.
- mutation: `decision-view.component.ts` `carriedPress` drop off: the approve "then settled" and "then failed" tests red (the notice stays).
- mutation: `todo-strip.component.ts` `shownFor` drop off: the confirm "then confirmed" and "then failed" tests red.
- mutation: `settings-panel.component.ts` `view` drop off: the settings "then applied" test red.
- mutation: `approve-press.ts` `noOutcome` loosened to `error.status === 503` -> the approve "no answer" row `a 503 with another code` red (restored from a scratchpad copy; tree unchanged).
- The `codes.json` sentence has no test: unpinned.

Footprint extensions (none held): `web/src/app/{decisions,strip,settings}/*.css` (the `.sentence` margin of the notice's paragraphs), `web/src/app/strip/todo-strip.component.ts`, `web/browser/no-outcome.spec.ts` (new), `ci/install-tier/log.sh`, `src/OcuDocket/Text/Press.cls`, `contract/codes.json`.

## Verification Record (QA stage)

No test file was added: the implement stage's specs already pin every row of the matrix (Rule 2). Extra mutations (Rule 19), each applied, observed red, restored with `git checkout`; `git status --short` empty after each:
- mutation: `option-block.component.ts` `pressOpen` and `decision-detail.component.ts` `approvable` no longer admit `no-outcome` -> 5 approve no-outcome tests red (Approve not offered again; pressed-again; went-back).
- mutation: `option-block.component.html` shows the log sentence and link with no `log` feature (`logPath() ?? '#/log'`) -> the approve "no log sentence and no link" test red.
- mutation: `settings-panel.component.ts` `view` drops the notice when any current value is read, not the pressed one -> 4 settings tests red (including "keeps the notice when the list still reads the old value").
- mutation: `confirm-notice.component.ts` `confirmWords` `no-outcome` case without the decision-log sentence -> 2 strip tests red (`strip-confirm`, `strip-announce`).
- mutation: `decision-view.component.ts` `carriedPress` drop removed, run on the real stack e3014q (`web/browser/no-outcome.spec.ts`) -> red: the notice stays after the approved line (`toHaveCount(0)` received 1). The browser spec's second half is now observed red.

Runs (QA): the five web unit files 191 passed; gallery `components/decision-detail.spec.ts` and `components/strip.spec.ts` 206 passed; `bash ci/static-checks.sh` rc 0; browser spec on a fresh stack e3014q: passed, `no_outcome_seconds=50.1`, `late_apply_seconds=71.7`.
Residual closed: `ci/install-tier.sh --tree <release tree> --log --down` ran once: all checks passed, the `no-outcome.spec.ts` block printed its PASS line with `no_outcome_seconds=50.2` and `late_apply_seconds=71.9`, `log_seconds=659`. `docker compose ls -a | grep ocd-epic-30` prints nothing.

## Verification Record (code review)

Tests added by the review patches. Each mutation was applied, observed red and restored from a scratchpad copy; `git status --short` and `git diff --stat` were unchanged, and the files were byte-identical:
- mutation: `todo-strip.component.ts`, the effect's `press.clear` taken out → `strip-confirm` "does not bring the notice back alone when the job, once read confirmed, then leaves the strip" red.
- mutation: `settings-panel.component.ts`, the effect's `press.clear` taken out → `settings-panel` "does not bring the notice back when the list, once read at the pressed value, later reads another value" red.
- mutation: `settings-panel.component.ts` `servedDays` read from the stop-gated `choices()` → `settings-panel` "drops the notice while changes are stopped, once the list reads the pressed value as current" red.
- mutation: `decision-detail.component.ts` `selectedId` without the carried press's option → `decision-detail-approve` "selects the pressed option when the decision is opened again ..." red.
- mutation: `option-block.component.html`, the no-answer case given `logPath() ?? '#/log'` → `decision-detail-approve` "no answer > shows no pointer to the decision log while the status does not list it" red.
- mutation: `settings-press.ts` `noOutcome` branch disabled, then the gallery rebuilt → gallery `components/settings.spec.ts` "a change answered 503 no-outcome ..." red in light and dark (2 failed).
- `web/browser/no-outcome.spec.ts` now reads `press.notice.no-outcome` and `shell.failure.message` from `ci/catalogs.py dump`, as `demo.spec.ts` and `frame.spec.ts` do. Both values are byte-equal to the literals it held. Loaded with no stack, it skips (1 skipped), so the read runs. Its assertions and the AC 3 mutation lines above are unchanged.

Runs after the last patch:
- The five story unit files: 196 passed. The whole web unit suite: 49 files, 1137 passed.
- `node --test tools/`: 289 passed. `npm run lint`: rc 0.
- The whole gallery (`playwright.gallery.config.ts`): 573 passed.
- `ci/catalogs.py check`, `ci/contract.py check`, `contract-step-2a.test.sh`, `contract-content.test.sh`, `bash -n ci/install-tier/log.sh`: pass.
- `ci/static-checks.sh`: rc 0. `ci/tests/python-unit.test.sh`: PASS, 1887 tests, no `FAIL:` or `ERROR:` line.
- No stack was started; `docker compose ls -a | grep ocd-epic-30` prints nothing.

## Auto Run Result

Status: done
Blocking condition: none

Summary: a press answered 503 `no-outcome` now shows the warning notice `press.notice.no-outcome` ("Not known yet. Your action has not finished, and it may still be applied. Wait before you press again.") with the decision-log sentence and link while `log` is listed, and offers the press again. It goes once the refetch reads the decision settled or failed, the job confirmed or failed, or the minimum days at the pressed value. Every other error keeps today's view. Approve, Confirm and the minimum days are covered.

Files changed:
- `src/OcuDocket/Text/Press.cls`, `contract/codes.json` (and the regenerated web client, which produced no tracked change): the new catalog sentence and the contract sentence.
- `web/src/app/decisions/{approve-press,option-block.component,decision-detail.component,decision-view.component}.ts`, `option-block.component.html`, `.css`: the view, its notice and its drop.
- `web/src/app/strip/{confirm-press,confirm-notice.component,todo-strip.component}.ts`, `confirm-notice.component.html`, `todo-strip.component.html`, `.css`: the same for Confirm.
- `web/src/app/settings/{settings-press,settings-panel.component}.ts`, `settings-panel.component.html`, `.css`: the same for the minimum days.
- Specs: `decision-detail-approve`, `strip-confirm`, `strip-announce`, `settings-panel`, `shell/status-regions`, and the gallery `components/{decision-detail,strip}.spec.ts`.
- `web/browser/no-outcome.spec.ts` (new) and `ci/install-tier/log.sh`: the real-stack check (DW-757).

Review: 24 rows, 2 patched (the `no-outcome` rows in `status-regions.spec.ts`; the "503 with another code" row), 0 deferred, 22 rejected with reasons in the Review Triage Log. Follow-up review recommended: false (no high patched, one medium patched).

Verification: the red-first runs and every (loop) and (once) line recorded in the Verification Record all passed; `docker compose ls -a | grep ocd-epic-30` prints nothing.

Residual risks: the `log.sh` block has not run through `install-tier.sh --log` (held; the hosted run is its first host); the `--log` case grows by about 2 to 3 minutes (inference); the guide hears no `approve-applied` after a late apply (DW-803, not this story's); the `codes.json` sentence has no test.
