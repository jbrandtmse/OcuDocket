---
title: 'Story 17.2: Open a settled decision read-only from its log entry'
type: 'feature'
created: '2026-12-08'
status: 'done'
baseline_revision: 'e2f500d43430d69c8a5369c3b70f2e6b6dcef6d0'
baseline_commit: 'e2f500d43430d69c8a5369c3b70f2e6b6dcef6d0'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-17-context.md'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-17-1-read-the-decision-log.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** "See the decision" on a log entry (Story 17.1) opens Epic 11's decision view at `#/decisions/<uid>`, whose back-link reads "Decision list" and goes home. The address does not name the log as its origin, the way back does not return to the log where Sam left it, and after a reset the same uid names an open decision again (AD-12, AD-27), so a reloaded address would show an open decision with Approve instead of the home view with banner 3.

**Approach:** Add one route in the log area, `#/log/decisions/<uid>`, that loads Epic 11's `DecisionViewComponent` unchanged in its looks and states, with the log origin in the route's data. The view takes from that origin its back-link ("Decision log", to `/log`) and one rule: from the log, only a settled answer (the log's copy, AD-9) is shown, and anything else is treated as a decision that is gone (home, banner 3). The shell's ScrollKeeper restores the log's position on the way back by the back-link, and the log holds the app unstable until its first answer so the position can be applied. Three edits of this plan are in held or shared files and are marked `[granted 11107e9c]`.

## Boundaries & Constraints

**Always:**
- Reuse Epic 11's `DecisionViewComponent`, `decision-detail` and `option-block` as they are: their read-only, chosen and failed states already render a settled decision ("Approved by {who}: {option}.", the "Approved" field, the "Chosen" pill, no rows, no rows link, no radios, no Approve). The view reads the decision only through `getDecision` (the generated client), which serves a settled decision from the copy kept with its log entry.
- The address carries the decision's uid and nothing else; the origin is the route (AD-18). The route is the log area's, so it matches only while the status lists `log` (AD-14, step switch).
- Every way to `/decisions/<uid>` (a row, the guide) keeps its back-link "Decision list" to `/` and its behavior byte for byte: the new inputs default to today's values.
- No new public text: the back-link reads the existing key `log.view.title` ("Decision log").
- Browser runs use the throwaway stack `e172` (`ci/stack.sh`) and the stacks `ci/install-tier.sh` starts, one at a time. Slot C (`ocudocket-slot-c`, namespace `SC`) is not needed: this story changes no ObjectScript. Every test added or changed passes on a fresh environment, in either order.

**Never:**
- Edit `decision-detail.component.*` or `option-block.component.*` (AC), `web/src/app/decisions/decision-detail.spec.ts` or `web/src/app/strip/strip.spec.ts` (Story 12.3 splits them), any `contract/**` file, any `src/OcuDocket/**` class, or any file under `web/src/app/{shell,decisions,strip}/**` other than the three granted tasks below (orchestrator ruling, 2026-12-08, feature 11107e9c) (and the new file `decisions/decision-origin.ts`).
- Copy `ocu-view`, `ocu-back-link`, `DecisionViewComponent` or ScrollKeeper's logic into the log area, or reach into another component's DOM to restyle or relabel it.
- Add a query parameter or other state to the address, write SQL, or add a dependency.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Open from the entry | a done entry naming `<uid>`; Sam presses "See the decision" | `#/log/decisions/<uid>`; the view opens at the top, title at once (carried from the entry), focus on the title; back-link "Decision log" to `#/log`; the settled copy read-only as Epic 11 draws it | A failed load shows the failure notice with "Try again" (Epic 11) |
| Way back | Sam scrolled the log to Y, opened an entry, then presses the back-link, or the browser's Back | `#/log` at Y (±1 px), entries loaded in place before the position is applied; focus on the log's title (the view rule, no scroll) | After a reload of the read-only address the back-link opens the log at the top; Back still restores Y from the history entry |
| From a row | `#/decisions/<uid>` | unchanged: back-link "Decision list" to `#/`, an open decision with Approve | None |
| Not settled under the log | `getDecision` answers `open` or `failed` for `<uid>` at `#/log/decisions/<uid>` (first load or a refetch) | as a gone decision: nothing drawn, banner 3 raised, home replaces the address | `not-found` does the same (Epic 11) |
| After a reset | the read-only address reloaded once the tab has seen the reset (log empty, uid open again or unknown) | the home view at `#/` with banner 3 ("That page is not available now. This is the decision list.") | None |
| Feature absent | the status does not list `log` | `#/log/decisions/<uid>` matches no route: home with banner 3, no `getDecision` call | None |
| No open decision left | the decision list empty (`noneLeft`), on the demo or not | every done entry still opens its settled copy read-only; the view calls no list | None |

</intent-contract>

## Code Map

- `web/src/app/decisions/decision-view.component.ts` L20-25 `carriedTitle` (title from navigation state), L49 `uid` from `ActivatedRoute.paramMap`, L54 `versionedLoad(() => this.read())`, L122-134 `read()` (a `not-found` answer of the latest load calls `leave()`), L137-141 `leave()` (`frame.notAvailable()`, `navigateByUrl('/', { replaceUrl: true })`); `.html` L1 `<ocu-view>`. Epic 11's, held: task 3 `[granted 11107e9c]`.
- `web/src/app/decisions/routes.ts` -- `decisions/:uid` lazy-loads `DecisionViewComponent`; the pattern for the new route. Read-only.
- `web/src/app/decisions/decision-detail.component.ts` L65 `readOnly` (`state !== 'open'`), L75 `settled`, L83 `chosenName`; `.html` L1-8 the approved line and `ocu-clock-time.approved-at`, L45-56 `.rows-line` (none for a settled copy); `option-block.component.html` L2 radio only when not read-only, L7-8 the "Chosen" pill; host classes `read-only`, `chosen`. Read-only (AC); the browser test reads these selectors.
- `web/src/app/shell/view.component.{ts,html}` -- html L1 hard-codes `<ocu-back-link text="shell.view.home" to="/" />`: task 2 `[granted 11107e9c]`.
- `web/src/app/shell/scroll-keeper.ts` L49-57 `NavigationStart` (saves the leaving entry, `homeY` when leaving `/`), L93-104 `place(url)` (kept state, else `homeY` for `/`, else 0), L110 `whenPlaced()`: task 4 `[granted 11107e9c]`.
- `web/src/app/shell/frame.ts` L75 banner order (1 stopped, 2 fresh, 3 missing; lower wins), L166 `notAvailable()`, L191-196 `accept()` (banner 2 when the reset number moved); `app.routes.ts` L22-33 `featureListed` and the `**` route (banner 3). Read-only.
- `web/src/app/log/routes.ts`, `log-entry.component.{ts,html}` (html L18-20 the link to `['/decisions', uid]`), `decision-log.component.ts` (no pending task today) -- 17.1's, in footprint.
- `web/src/app/decisions/decision-list.component.ts` L58-70 -- the `PendingTasks` pattern (task held until the first answer, released on destroy) the log view extends; `decisions/decisions.spec.ts` L163 -- how a spec waits while the app is held unstable.
- `src/OcuDocket/Flow/Lists.cls` L104-129 `Decision` -- settled → `Store.DecisionLog.Settled(uid)` copy; else shaped from today's row; unknown → `not-found`. Uids are `kind__subject`, stable across a reset (the saved copy restores the candidates). Read-only.
- `contract/decisions.json` L955-1048 `SettledDecision` (`state: settled`, `chosenOption`, `approvedBy`, `approvedAt`, `logEntry`); `web/tools/contract-examples.mjs` L82 `decisionAnswers` (`open`, `settled` = `shipping-rule__all`, `failed`). Read-only.
- `web/src/app/decisions/decision-detail.spec.ts` L1-140 (harness: `withHome(areaRoutes)`, `RouterTestingHarness`, stub frame/api/guide, `openAt`), L142-161, L567-587 -- read to mirror in the new log spec; never edit.
- `web/src/app/log/area.spec.ts` L46-47, L79 (route list `['log']`), `log/decision-log.spec.ts` L82 (a never-answering load), L164 (href `#/decisions/shipping-rule__all`), `web/browser/decision-log.spec.ts` L226 (href) -- shared surfaces to update.
- `web/browser/decision-log.spec.ts` (serial; `read`, `dateTime`, `open`, `DECISION = zz-test-decision__zz-t02` approved with `half` in test 2), `web/browser/reset.spec.ts` L35-70 (run `./reset.sh` in `OCD_SCREEN_RESET_DIR`, sign in again after the session ends), `web/browser/stack.ts` (`session`, `writeSteps`, `readSteps`, `signIn`), `web/browser/task-steps.ts` (`waysShown`; the guide is not involved here).
- `ci/install-tier/log.sh` -- 17.1's `--log` case: `sdir` (the stack folder, holds `reset.sh`), the playwright line, the pass line, the header comment.

## Tasks & Acceptance

**Execution:**
- [x] `web/src/app/decisions/decision-origin.ts` (new, beside the decisions files) -- `export interface DecisionOrigin { readonly back: ViewBack; readonly settledOnly: boolean }`, `export const DECISION_ORIGIN = 'decisionOrigin'` (the route-data key), `export function originOf(data: Data): DecisionOrigin | null` (the object under the key when it has that shape, else null). -- a separate file so the log's routes import the key without pulling the view out of its lazy chunk.
- [x] `web/src/app/shell/view.component.{ts,html}` `[granted 11107e9c]` -- export `interface ViewBack { readonly text: StringKey; readonly to: string }` and `const HOME_BACK: ViewBack = { text: 'shell.view.home', to: '/' }`; add `readonly back = input<ViewBack>(HOME_BACK)`; html L1 becomes `<ocu-back-link [text]="back().text" [to]="back().to" />`; the doc comment says the way back goes home unless the view names another place. -- the "Decision log" back-link (AC 1, UX-DR26); every current view keeps its default.
- [x] `web/src/app/decisions/decision-view.component.{ts,html}` `[granted 11107e9c]` -- read `originOf(inject(ActivatedRoute).snapshot.data)` once; `protected readonly back = origin?.back ?? HOME_BACK`, html `<ocu-view [back]="back">`; in `read()`, when `origin?.settledOnly` and the answer's `state !== 'settled'`, do what a `not-found` answer does (the latest load, on this uid, not destroyed, calls `leave()`; the load ends failed, so nothing is drawn); doc comment states both. -- the origin's back-link, and banner 3 for a log address whose uid is open again after a reset or whose copy is gone, on the first load and on a refetch (AC 1, 4).
- [x] `web/src/app/shell/scroll-keeper.ts` `[granted 11107e9c]` -- keep the position of a view the reader leaves for an address under it (`NavigationStart` whose `url` starts with `router.url + '/'`: store `scrollY` for `router.url`, and note `router.url` as the address being left); in `place(url)`, after the kept-state and home branches, a navigation from an address under `url` back to `url` takes the stored position (else 0); the doc comment says so. Browser Back is unchanged (kept state). -- the back-link returns the log where Sam left it (AC 2); "every view opens at the top" still holds for every other way in.
- [x] `web/src/app/log/routes.ts` -- add `{ path: 'log/decisions/:uid', loadComponent: () => import('../decisions/decision-view.component').then((m) => m.DecisionViewComponent), data: { [DECISION_ORIGIN]: { back: { text: 'log.view.title', to: '/log' }, settledOnly: true } satisfies DecisionOrigin } }`; doc comment. -- the route from the entry (AC 1); gated by `log`.
- [x] `web/src/app/log/log-entry.component.{ts,html}` -- the link goes to `['/log/decisions', uid]` with `[state]="{ title: entry().title }"`; doc comment. -- the address with the origin, and the title at once (UX-DR85).
- [x] `web/src/app/log/decision-log.component.ts` -- hold one `PendingTasks` task from construction until the state first leaves `loading`, released on destroy (extends `decision-list.component.ts` L58-70); doc comment. -- ScrollKeeper applies a position only after the entries are drawn (Back and the back-link).
- [x] `web/src/app/log/settled-decision.spec.ts` (new), `area.spec.ts`, `decision-log.spec.ts` -- vitest, harness as `decision-detail.spec.ts` (stub frame with `features` `['decisions','log']`, `demo`, `notAvailable`; stub `getDecision`, `listDecisions`; `withHome(areaRoutes)`): ROUTE `log/decisions/:uid` is in the generated areas with feature `log`, and without `log` the address goes home with banner 3 and no `getDecision`; OPEN the `settled` example renders `ocu-decision-detail` with the approved line, one `.chosen` block, no radio, no Approve, no `.rows-line`, back-link text `strings['log.view.title']` and href `#/log`, title at once from the navigation state; FROM A ROW `/decisions/<uid>` keeps "Decision list" `#/` and draws the `open` example; SETTLED ONLY the `open` and `failed` examples under the log route (first load, and a refetch after a settled answer) call `notAvailable` once, end at `/` and draw nothing; DEMO with `demo` true and `listDecisions` answering no decision, the log route draws the settled copy and `listDecisions` is not called; WAY BACK (real `ScrollKeeper`, `window.scrollTo` spied, `scrollY` stubbed): `/log` at 640 → `/log/decisions/x` → 0 → back-link navigation to `/log` → 640; `/` → `/log` → 0; and `whenStable` waits for the log's first answer. Update `area.spec.ts` (routes `['log', 'log/decisions/:uid']`), `decision-log.spec.ts` (href `#/log/decisions/shipping-rule__all`; the never-answering loading tests wait a turn of the clock, not `whenStable`, as `decisions.spec.ts` L163). -- tier 1 of every matrix row.
- [x] `web/browser/decision-log.spec.ts` -- (f) expects the href `#/log/decisions/<uid>`. New, after (f) and before (g): (i) for light then dark: read `GET /v1/decisions/<DECISION>` (state `settled`, `logEntry` the log entry's id, `approvedAt` its `at`) and `GET /v1/decisions` (no row with that uid: the list has moved on); open `#/log` at a viewport where it scrolls, scroll to Y > 0 (asserted), press "See the decision": hash `#/log/decisions/<uid>`, scrollY 0, focus on the view's h1; back-link "Decision log" href `#/log`; h1 = copy title; `.approved-line` = `Approved by {approvedBy}: {chosen option name}.`; `.approved-at` "Approved" over `dateTime(approvedAt)`; money and deadline text, every fact sentence and every option's name and effect as served; exactly one `ocu-option-block.chosen` (the chosen option, "Chosen" pill); no `input[type=radio]`, no `ocu-button-primary`, no `.rows-line`, no `ocu-figure-link`; back-link → `#/log` at Y (±1); open again, `page.goBack()` → `#/log` at Y (±1). New last test (j): open the read-only address, run `./reset.sh` in `OCD_SCREEN_RESET_DIR` (as `reset.spec.ts`, waiting for it), sign in again when the sign-in shows, write steps `0 1 2a` if the status no longer lists `log`, check `GET /v1/log` is empty, set the read-only address and `page.reload()` while waiting for the `getDecision` response of that uid (proving the view ran, not the `**` route): hash `#/`, the banner reads `shell.banner.not-available`, no `ocu-decision-view`. Header comment updated. -- AC 1-5 on the real stack (Rule 3).
- [x] `ci/install-tier/log.sh` -- pass `OCD_SCREEN_RESET_DIR="$sdir"` to the playwright run; header comment and pass line name the read-only decision, its way back and the reset. -- the live run of (i) and (j).

**Acceptance Criteria:**
- Given a done decision entry in the log, when Sam presses "See the decision", then Epic 11's view opens at `#/log/decisions/<uid>` from the settled copy, with the back-link "Decision log", the figures, options and notes as approved, the chosen block with "Chosen", "Approved by {who}: {option name}." with "Approved", and no rows, no rows link, no radios and no Approve; `git diff` of the story touches no `decision-detail.component.*` or `option-block.component.*` file.
- Given the read-only decision open, when Sam presses the back-link or the browser's Back, then the decision log returns at the scroll position Sam left it.
- Given no open decision left on the list (on the demo or not), when Sam opens an entry, then its settled decision opens read-only.
- Given the read-only address after a reset, when it is reloaded, then the home view opens with banner 3.
- Given the `--log` case's stack, when the test decision is approved and opened from its entry, then the read-only view matches the copy `GET /v1/decisions/<uid>` serves, with no Approve, in light and dark.

### Review Findings

Code review 2026-12-09 (layers: Blind Hunter, Edge Case Hunter, Verification Gap, Acceptance Auditor; 25 rows, 12 entries after grouping: high 0, medium 5, low 7; 9 rows rejected).

- [x] [Review][Decision] (i) and (j) of `web/browser/decision-log.spec.ts` rely on the earlier serial tests -- (i) expects `zz-test-decision__zz-t02` settled and exactly 2 log entries made by the DW-419 Approve and the Confirm tests; (j) starts from the same and leaves its stack reset with the step list rewritten. Medium, in-story, fix-risk high: an Approve of its own in (i) changes the entry counts 17.1's tests pin and collides with the DW-419 test's Approve of the same decision; a reset must run last. Resolved: escalated, DW-500 (owner burndown, non-blocking). [VG+AA]
- [x] [Review][Patch] AC 1 "notes as approved" had no pin: the OPEN unit test now checks every option's notes and reason as the settled example serves them, and (i) every fact note, option note and reason as `GET /v1/decisions/<uid>` serves them [`web/src/app/log/settled-decision.spec.ts`, `web/browser/decision-log.spec.ts` (i)] (medium) [BH+AA+VG]
- [x] [Review][Patch] The browser's Back to the log was not told apart from the new "under" memory: a WAY BACK unit test now arrives at `/log` with a kept position (300) different from the one left for the read-only view (640) and expects the kept one [`web/src/app/log/settled-decision.spec.ts` WAY BACK] (medium) [VG]
- [x] [Review][Patch] "LINK: the entry title is on the view at once" passed only after an earlier test had loaded the lazy view (red when run alone); it now waits for the view's title [`web/src/app/log/settled-decision.spec.ts` LINK] (medium) [VG]
- [x] [Review][Patch] The light and dark runs of (i) checked nothing that depends on the scheme: (i) now checks the page is in the scheme it emulates and that the chosen block's border is not the other blocks' [`web/browser/decision-log.spec.ts` (i)] (low) [BH+VG]
- [x] [Review][Patch] (i) scrolled the log before the shell had placed it (a late `scrollTo(0, 0)` could move it): it now waits two animation frames after the entries are drawn [`web/browser/decision-log.spec.ts` (i)] (low) [VG]
- [x] [Review][Patch] (j)'s test timeout (420 s) was below its own waits (reset 300 s, sign-in 120 s, way home 30 s): now 600 s [`web/browser/decision-log.spec.ts` (j)] (low) [BH+ECH]
- [x] [Review][Patch] Rule 14: a literal U+2192 in (i), now `→`; the "(Story 17.2)" history tag dropped from the file's header [`web/browser/decision-log.spec.ts`] (low) [AA]
- [x] [Review][Patch] The decision view's class comment: the edited first line put back as it was (it ran to about 170 characters), and the origin sentence now names the log's route and the entry's carried title [`web/src/app/decisions/decision-view.component.ts`] (low) [BH]
- [x] [Review][Defer] A no-answer press that `ApprovePress` still carries shows its failure notice and "Try again" on the read-only settled view; the notice's "Decision log" link leads there through the entry [`web/src/app/decisions/decision-view.component.html` `[press]`] -- deferred: pre-existing in Epic 11's press carry (the row route shows it after a refetch too); the fix is in `decisions/**` outside grant 11107e9c. Escalated, DW-499 (medium, owner burndown). [ECH]
- [x] [Review][Defer] The log's PendingTasks block is the third copy of the hold-until-first-answer rule (`decision-list`, `todo-strip`) [`web/src/app/log/decision-log.component.ts` L46-54] -- deferred: a shared helper needs a shell file outside the grant. wontfix-accepted, DW-501 (low). [AA]
- [x] [Review][Defer] The `--log` case is longer (a real reset, two more tests) and the install-probes budget comment still carries no `--log` term [`.github/workflows/ci.yml` L281] -- deferred: same root cause as DW-490 (occurrence appended); the hosted job used 43.5 to 56.7 of its 122 minutes; `log_seconds` measured below. [BH]

Rejected:
- `low` (j) on the real stack covers only the not-found path, not a uid open again after the reset [BH+AA] -- measured and recorded in this spec (the test uid answers 404 after `./reset.sh`); the open-again branch is pinned by the SETTLED ONLY unit tests with the contract's `open` and `failed` answers; a re-stage after the reset is more than a direct correction.
- `low` ScrollKeeper keeps `under` after the reader went home and then typed or pasted `#/log/decisions/<b>`, so the back link restores the old log position [BH+ECH] -- real, but only by editing the address while the app is open; the fix adds a guard.
- `low` the matrix cell "after a reload the back link opens the log at the top" has no test, and the WAY BACK unit test navigates instead of clicking [BH] -- `under` is instance memory (a reload starts with none) and the default top is pinned by "opens the log at the top when it was not left"; browser (i) clicks the real back link.
- `low` a failed first load of the log on the way back releases the pending task, so the position is applied to the failure notice [ECH] -- rare (an API failure at that moment), the release rule is the spec's and `decision-list`'s; holding through a failure adds branches.
- `false` `originOf` accepts any string as the back link's text [ECH] -- the only producer is `log/routes.ts`, checked at compile time by `satisfies DecisionOrigin` (`StringKey`).
- `false` the ScrollKeeper rule covers any address nested under a view, not only the log [AA] -- task 4 and the doc comment state the general rule; no other nested route exists.
- `false` the QA test file is uncommitted [AA] -- the lead commits the stage's files.

## Spec Change Log

- 2026-12-08 (lead): orchestrator ruling on 17.2, option A, logged at feature 11107e9c (category decide). Granted: (1) `web/src/app/shell/view.component.ts`/`.html`, the `back` input, default unchanged ("Decision list" to `/`); (2) `web/src/app/decisions/decision-view.component.ts`/`.html`, the log origin read from the route data and an answer no longer settled handled as `not-found` -- keep the change to the `<ocu-view [back]>` line and `read()`; Epic 16's branch wraps the states in `<ocu-status>` in both files, so the lead resolves that overlap as a union at integrate-forward and runs the decision-view specs on the merged tree; (3) `web/src/app/shell/scroll-keeper.ts`, the stored scroll position going back from `/log/decisions/<uid>` to `/log`. Focus follows the shell's rule (the view title); no extra return to the "See the decision" link. The route `#/log/decisions/<uid>` with the origin in the route data is right (AD-18). The spec already matched; the lead set `ready-for-dev` without a re-plan.

- 2026-12-09 (lead, re-dispatch): the implement stage blocked on a docker hang (TOOLING), not on the spec. Docker is healthy again and the dead project `ocd-epic-17-log44102` (volume, image) is removed; `ocd-epic-17-log92617` is gone. The implementation, unit/component specs, the browser spec and the mutation checks are in the working tree, uncommitted on purpose (backup outside git). Status reset to `in-progress`: the implement step resumes with that work in place -- do not re-implement it; finish the verification pass (release tree from the working tree, `--log`, `--decisions`, `--screen`, the remaining browser specs), then the review layers and finalize.

## Review Triage Log

### 2026-12-09 — Review pass
- verdicts: 30 findings — high 0, medium 6, low 20, false 4, maybe-false 0
- findings (Blind Hunter BH, Edge Case Hunter ECH, Verification Gap VG; the Intent Alignment Auditor reported readings only, no finding):
  - BH1, ECH1 `[low]` `[patch]` (j) failed instead of skipping when `OCD_SCREEN_RESET_DIR` has no `reset.sh` — now `test.skip` as `reset.spec.ts` does.
  - BH2 `[false]` `[reject]` reset test destroys the stack and others rely on order — the file is `mode: 'serial'`, (j) is last, `log.sh` builds a fresh stack and removes it.
  - BH3, VG4 `[medium]` `[patch]` the wait for the way home was swallowed and (j) had no mutation line — the wait is now a real assertion (30 s), the address is set with `history.replaceState` (a trace showed the view answering the new sign-in and leaving on its own), mutation line written and observed red.
  - BH4 `[low]` `[reject]` `BANNER_GONE` literal — the public text is pinned as served, like the other texts of this file; a catalog read adds a dependency for no gain.
  - BH5, VG1 `[medium]` `[patch]` the carried title through the entry link was pinned by no test — LINK test with a pending `getDecision` added, mutation line written and observed red.
  - BH6 `[low]` `[reject]` `under` is never cleared — it is only read when `leaving` is under the address, and the new "went home" test pins that; a reload loses it by design (Decided in-stage 5).
  - BH7 `[low]` `[patch]` doc comment of `DecisionViewComponent` named only `/decisions/<uid>` — extended.
  - BH8 `[low]` `[reject]` synthesized `ApiError(404)` — it is Decided in-stage 6 (one path for gone decisions); nothing counts or logs the error.
  - BH9, ECH8 `[low]` `[reject]` no timeout on the pending task — the pattern of `decision-list.component.ts`; the destroy case is now tested (VG3).
  - BH10 `[low]` `[reject]` `log_seconds` includes the reset — it is a printed figure, not a gate.
  - ECH2 `[low]` `[patch]` a failed `reset.sh` hid its output — stdout and stderr are in the error.
  - ECH3 `[low]` `[reject]` step list left at `0 1 2a` — the case removes the stack; (j) is last.
  - ECH4 `[low]` `[reject]` the reset empties the stack — (j) is last and serial; `Unstage` output hidden is 17.1's.
  - ECH5 `[low]` `[reject]` `under` is memory only — Decided in-stage 5 (Back restores from the history entry).
  - ECH6 `[low]` `[reject]` query or fragment on `router.url` — no log or decision address carries one.
  - ECH7 `[false]` `[reject]` a cancelled navigation leaves a stale `leaving` — the next `NavigationStart` overwrites it with `router.url`, which is still the old view, and `underTarget` also needs `under.url === url`.
  - ECH9 `[false]` `[reject]` a superseded read throws `not-found` — the code threw it for a stale read before this story, and `versionedLoad` drops a stale result; only `leave()` is guarded by `latest()`.
  - ECH10, VG9 `[low]` `[reject]` `originOf` returns null for malformed data — the route's `satisfies DecisionOrigin` fixes the shape at compile time.
  - ECH11 `[false]` `[reject]` an empty or odd uid — `routerLink` encodes the segment and the link shows only for an entry that names a decision.
  - VG2 `[medium]` `[patch]` the "address under it" guard was unpinned — third WAY BACK test (`/log`, view, home, `/log` opens at the top), mutation line written and observed red.
  - VG3 `[medium]` `[patch]` the release of the pending task on destroy was unpinned — test added, mutation line written and observed red.
  - VG5 `[low]` `[reject]` (i) and (j) rely on earlier tests of the serial file — the 17.1 pattern; the case builds a fresh stack and the spec says so.
  - VG6 `[low]` `[reject]` acts before the signal that the view went home — closed by the real wait of BH3.
  - VG7 `[low]` `[reject]` facts and effects compared when both could be empty — the copy is the staged test decision, which serves them; a guard adds no failing path.
  - VG8 `[low]` `[reject]` a stale `[0, 0]` could satisfy the view's top assertion — `place()` calls `scrollTo` on every navigation end, so the call is the view's own.

## Design Notes

**ADs:** AD-9 (a settled decision is served from the copy kept with its log entry, never worked out again), AD-12 and AD-27 (a reset restores the saved copy, so a uid can be open again), AD-14 (contract, generated client, feature-gated surfaces), AD-15 (served text as served), AD-18 (hash routes; an address carries the uid and nothing else), AD-2 and AD-23 (an area is a folder; Epic 11 owns the decision view, the shell owns `ocu-view` and ScrollKeeper), AD-22 (the browser case runs in an install-tier case). AD-18: the path form keeps the uid the only value in the address; the origin is which route matched, so no query parameter is added. No AC contradicts an AD under that reading.

**Grants (blocking).** Tasks 2, 3 and 4 edit held or shared files (`shell/**`, `decisions/**`); the route, the back-link and the way back cannot be added without them (see the Auto Run Result list). The AC's "edits none of their files" names `decision-detail` and `option-block`; `decision-view.component` is a separate file of the same area. Epic 16 holds additive status wrappers in these folders: the three edits are additive and resolve as unions at integrate-forward. Rejected without a grant: a log-area copy of the view frame, or hiding the view's own back-link from outside (a copy and a DOM override of shell parts); a `canActivate` guard alone for the reset rule (it misses a refetch while the view is open). Fallback if task 4 alone is refused: the log view restores its own position after `ScrollKeeper.whenPlaced()` when arriving from `/log/decisions/...` (a log-area copy of `homeY`, recorded as such).

**Decided in-stage.** (1) Address `#/log/decisions/<uid>`, the log area's route (AD-18; absent with the `log` feature). (2) The back-link reuses `log.view.title`. (3) The entry link carries the entry's title as navigation state, as a row does, so the title shows at once; the browser spec shows the log entry's title equals the decision's. (4) On return the log's title takes focus (the view rule, `preventScroll`); the scroll position is what is kept. (5) After a reload of the read-only address the back-link opens the log at the top (the kept position is in memory); Back restores it from the history entry. (6) Under the log route any answer that is not `settled` leads home with banner 3, also on a refetch. (7) The demo AC is pinned by the unit DEMO test and the live check that the approved decision has left the list; no demo-instance case is added (Epic 19 owns UJ-4's journey). (8) The reset in (j) is the real `./reset.sh`; the steps are written again after it because the stage came after the install's capture (inference: measure whether the restore keeps them and whether `zz-t02` comes back open or unknown; both lead to banner 3). After the reset the tab first shows banner 2 (fresh wins over 3, `frame.ts` L75); the reload shows banner 3.

**Veto items.** None: no new public text.

**Integration ACs (Rule 1/2).** Consumes: `DecisionViewComponent`, `decision-detail`, `option-block` (Epic 11); `getDecision` and the settled copy (Epic 10); `ocu-view`, `ocu-back-link`, `ScrollKeeper`, `Frame.notAvailable` (shell); `log-entry`, `decision-log`, `--log`, `ApproveFlowTest.Stage` (Story 17.1, Epic 10). Integration AC: the log entry (consumer) opens Epic 11's view read-only from the real API's copy (AC 5, browser (i)). Consumed-by: Epic 19 (the demo route's last stop, a log entry "By Demo visitor", opens read-only), Epic 22 (its pack list sits beside the link; unaffected). Extend, don't copy: the route reuses `DecisionViewComponent`; ScrollKeeper's view memory extends `homeY`; the pending task extends `decision-list.component.ts`; `ViewBack` extends `ocu-view`.

**Footprint extensions (report):** `web/src/app/shell/view.component.{ts,html}`, `web/src/app/shell/scroll-keeper.ts`, `web/src/app/decisions/decision-view.component.{ts,html}` (all `[granted 11107e9c]`), `web/src/app/decisions/decision-origin.ts` (new), `web/browser/decision-log.spec.ts`, `ci/install-tier/log.sh` (17.1's files). No SQL (U-130 holds trivially). Ledger inbox: none.

## Verification

`$S` is the session scratchpad. Each command is its own foreground call with `timeout: 600000`; long output goes to `$S/<name>.log`. Browser runs from `web/` against `e172` set `OCD_SCREEN_STACK=e172`, `OCD_SCREEN_URL` (the `url=` of `ci/stack.sh up` plus `/ocudocket/`), `OCD_SCREEN_USER=sam`, `OCD_SCREEN_PASSWORD` (never echoed) and `OCD_SCREEN_RESET_DIR` (its `dir=`); the stack is staged as `log.sh` does (steps `0 1 2a`, `ApproveFlowTest.Stage(3, 1)`), reloaded with `ci/stack.sh reload --name e172` after a web change, and taken down with `ci/stack.sh down --name e172` when done.

**Commands:**
- (loop) `cd web && npm run generate && npm run lint` -- expected: clean.
- (loop) `cd web && npx ng test --include='src/app/log/**/*.spec.ts' > $S/u-log.log 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `cd web && npx ng test --include='src/app/decisions/**/*.spec.ts' > $S/u-dec.log 2>&1; echo rc=$?` -- expected: rc=0 (`decision-detail.spec.ts` unchanged and green).
- (loop) `cd web && npx ng test --include='src/app/shell/**/*.spec.ts' > $S/u-shell.log 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) on `e172`: `cd web && npx playwright test browser/decision-log.spec.ts > $S/b-log.log 2>&1; echo rc=$?` -- expected: rc=0, none skipped (restage the stack before a rerun: (j) restores it).
- (loop) `TMPDIR=$S bash ci/release-tree.sh $S/t172; echo rc=$?`, then `TMPDIR=$S bash ci/install-tier.sh --tree $S/t172 --log > $S/log-case.log 2>&1; echo rc=$?` -- expected: rc=0, 0 FAIL, `decision-log.spec.ts` passed with none skipped, `approve_press_ms=` printed.
- (once) the same tree: `--decisions`, then `--screen`, each its own call -- expected: 0 FAIL.
- (once) on `e172` (restaged): `cd web && npx playwright test browser/frame.spec.ts browser/decision-list.spec.ts > $S/b-shared.log 2>&1; echo rc=$?` -- expected: rc=0.
- (once) `cd web && npm run gallery > $S/gallery.log 2>&1; echo rc=$?` -- expected: rc=0 (`components/frame.spec.ts` back-link and scroll, `components/decision-detail.spec.ts`).
- (once) `cd web && npx ng test > $S/u-all.log 2>&1; echo rc=$?` and `cd web && node --test tools/` -- expected: pass.
- (once) `bash ci/static-checks.sh`, `bash ci/tests/python-unit.test.sh`, `bash ci/tests/install-tier-cli.test.sh`, `bash ci/tests/web.test.sh`, each its own call -- expected: pass.
- (once) `git diff --name-only "$BASE" -- web/src/app/decisions/decision-detail.component.* web/src/app/decisions/option-block.component.* web/src/app/decisions/decision-detail.spec.ts web/src/app/strip/strip.spec.ts contract src`, with `BASE` the `baseline_revision` the implement stage records in this spec's frontmatter -- expected: empty.

**Shared surfaces:** the log routes (`log/area.spec.ts` L46-47, L79; generated `areas.ts`); the log entry link (`log/decision-log.spec.ts` L164, `web/browser/decision-log.spec.ts` L226); the decision view's routes, origin and banners (`decisions/decision-detail.spec.ts` 'the route', 'opened from a row' L171-172, 'a decision that has left the list', 'another address of the same view', 'an address that changes'; `decisions/decisions.spec.ts`; `web/components/decision-detail.spec.ts`; `web/browser/decision-list.spec.ts` L200-235; `web/browser/decisions-api.spec.ts` L91); `ocu-view` and `ocu-back-link` (`shell/frame.spec.ts` L889-891, `shell/shared-components.spec.ts` L378, `shell/shell.spec.ts` `**` and banner 3); ScrollKeeper (`web/components/frame.spec.ts` L250-340, `guide/guide.spec.ts` stub); banners after a reset (`web/browser/reset.spec.ts`, `web/browser/frame.spec.ts`); 17.1's specs (`log/{area,decision-log,shell-parts}.spec.ts`, `web/browser/decision-log.spec.ts`, `web/components/pdf-text.spec.ts`); `strip.spec.ts` (never edited; `/log` href only). No `expected/` file and no FigureGateTest pin is touched. Every test added or changed passes on a fresh environment, in either order (the browser file stays serial on the fresh stack its case builds).

**Mutations (Rule 19; each file backed up in `$S`, restored with `cp`; `git status --short` and `git diff --stat` unchanged after):**
- AC 1: the entry link back to `['/decisions', uid]` → `settled-decision.spec.ts` LINK and browser (i) red (hash, back-link text).
  - mutation: `['/log/decisions', uid]` → `['/decisions', uid]` in `log-entry.component.html` → `settled-decision.spec.ts` LINK and DEMO and `decision-log.spec.ts` LINKS red (3 of 45); on stack `e172` (reloaded) the browser spec red at (f): expected href `#/log/decisions/zz-test-decision__zz-t02`, received `#/decisions/zz-test-decision__zz-t02`. Observed 2026-12-08, restored with `cp`.
- AC 1 (read-only): temporarily `readOnly` = `false` in `decision-detail.component.ts` (never committed) → browser (i) red at "no radio".
  - mutation: `readOnly` = `false` in `decision-detail.component.ts` (restored with `cp`, never committed) → `settled-decision.spec.ts` OPEN red; on `e172` (reloaded) browser (i) red at `input[type="radio"]` (expected 0, received 3). Observed 2026-12-08.
- AC 2: the ScrollKeeper "under" branch removed → WAY BACK unit and (i) back-link position red; the log's pending task removed → the `whenStable` unit test red.
  - mutation: `underTarget` in `scroll-keeper.ts` always 0 → WAY BACK red (1 of 45); on `e172` browser (i) red "the log is back at 993" (expected true). The log's `PendingTasks.add()` replaced by `null` → the `holds the app unstable` test red (1 of 45). Observed 2026-12-08, both restored with `cp`.
  - mutation: the `[state]` of the entry link removed in `log-entry.component.html` → `settled-decision.spec.ts` LINK "the entry title is on the view at once" red (1 of 48). Observed 2026-12-09, restored with `cp`.
  - mutation: `inject(DestroyRef).onDestroy(done)` removed in `decision-log.component.ts` → "stops holding the app unstable when the log is left before its first answer" red (1 of 48). Observed 2026-12-09, restored with `cp`.
  - mutation: `&& this.leaving.startsWith(...)` removed from `underTarget` in `scroll-keeper.ts` → "opens the log at the top when the reader left it for the read-only view and then went home" red (1 of 48). Observed 2026-12-09, restored with `cp`.
- AC 3: the entry link shown only while `frame.demo()` is false → DEMO red.
  - mutation: `log-entry.component.ts` `decision` also requires `!this.frame.demo()` → DEMO red (1 of 16 in `settled-decision.spec.ts`; the other log specs, whose frame stub has no `demo`, red as well). Observed 2026-12-08, restored with `cp`.
- AC 4: the `settledOnly` branch removed from `read()` → SETTLED ONLY red.
  - mutation: the `settledOnly` line removed from `read()` in `decision-view.component.ts` → SETTLED ONLY red (4 of 45: open and failed, first load and refetch). Observed 2026-12-08, restored with `cp`.
  - mutation: `this.frame.notAvailable()` removed from `leave()` in `decision-view.component.ts` (stack `e172` rebuilt from that tree) → browser (j) red at the banner (`expect(ocu-banner).toContainText`, 12 of 13 passed). Observed 2026-12-09, restored with `cp`. Measured on the real stack: after `./reset.sh` the uid answers 404 (unknown, not open again), so (j) pins banner 3 after a reload; the open-again case (`settledOnly`) is pinned by the SETTLED ONLY unit tests.
- AC 5: the route's `back` dropped (default back-link) → (i) red "Decision log".
  - mutation: the route's `back` set to the home back link in `log/routes.ts` → `settled-decision.spec.ts` OPEN red (1 of 45); on `e172` browser (i) red at the back-link text (expected "Decision log", received "Decision list"). Observed 2026-12-08, restored with `cp`.

**QA pass (2026-12-09), Rule 19 re-observed on the final tree (each file backed up in the scratchpad, restored with `cp`, `git status --short` clean after each; stack `e172q`, removed):**
- (QA) test file changed: `web/src/app/log/settled-decision.spec.ts` (two additions: a failed load under the log origin is not a gone decision; the no-open-decision-left case runs with `demo` true and false). Log specs 50 passed; decisions + shell + log 456 passed.
- mutation: `[state]` removed from the entry link in `log-entry.component.html` → `settled-decision.spec.ts` LINK "the entry title is on the view at once" red (1 of 48).
- mutation: `inject(DestroyRef).onDestroy(done)` removed in `decision-log.component.ts` → "stops holding the app unstable when the log is left before its first answer" red (1 of 48).
- mutation: `&& this.leaving.startsWith(...)` removed from `underTarget` in `scroll-keeper.ts` → "opens the log at the top when the reader left it for the read-only view and then went home" red (1 of 48).
- mutation: `this.frame.notAvailable()` removed from `leave()` in `decision-view.component.ts` (release tree rebuilt, fresh stack, full `decision-log.spec.ts`) → browser (j) red at `expect(ocu-banner).toContainText` (12 passed, 1 failed).
- mutation: `void this.router.navigateByUrl('/', { replaceUrl: true })` removed from `leave()` (same way) → browser (j) red at the 30 s wait for the way home (received `#/log/decisions/zz-test-decision__zz-t02`, 12 passed, 1 failed). Removing the `settledOnly` branch alone cannot turn (j) red on the real stack (the uid answers 404 after `./reset.sh`); SETTLED ONLY pins it.
- mutation: `underTarget` always 0 in `scroll-keeper.ts` (stack) → browser (i) light red "the log is back at 993" (1 failed, 5 passed before it).
- mutation: route `back` set to the home back link in `log/routes.ts` → OPEN red (1 of 48); entry link back to `['/decisions', uid]` → LINK, DEMO and `decision-log.spec.ts` LINKS red (3 of 48); `settledOnly` branch off in `read()` → SETTLED ONLY red (4); `settledOnly` ignored (every origin) → FROM A ROW red (1); `listDecisions` called in `read()` → DEMO red (demo true and false, 2 of 50); every `ApiError` treated as gone → "a failed load is not a gone decision" red (1 of 50); log area feature set to `decisions` → ROUTE and `area.spec.ts` red (6); log's `PendingTasks.add()` replaced by null → "holds the app unstable" and "stops holding" red (2 of 48); `underTarget` always 0 → WAY BACK red (1 of 48).

**Code review (2026-12-09), Rule 19 on the review's patches (each file backed up in the scratchpad and restored with `cp`, or the one-line test mutation edited back; `git status --short` and `git diff --stat` unchanged after each):**
- AC 2 (the browser's Back) -- mutation: in `place()` of `scroll-keeper.ts` the `under` position put ahead of the position kept in the history entry → WAY BACK "on the browser's Back the position kept in the history entry wins over the one the log was left at" red (1 of 51).
- AC 1 (notes as approved) -- mutation: the option notes loop removed from `option-block.component.html` (never committed) → OPEN red at "every option note as served" (1 of 51). Browser (i) also compares every fact note, option note and reason with `GET /v1/decisions/<uid>`.
- AC 1 (title at once) -- mutation: `[state]` removed from the entry link in `log-entry.component.html` → LINK "the entry title is on the view at once" red (1 of 51), re-observed on the changed test, which now also passes when run alone (it was red alone before).
- AC 5 (light and dark) -- mutation: (i)'s `emulateMedia` set to `light` for both runs → on the `--log` stack (i) in dark mode red at "the page is in dark mode" (5 passed before it, the rest not run). (i) also checks that the chosen block's border is not the other blocks'.
- Review verification (final tree): log specs 51 passed; `ng test` 846 passed (28 files); `npm run generate` and `npm run lint` clean; `node --test tools/` 284 pass; `npm run gallery` 475 passed; release tree `t172r` from the working tree, `ci/install-tier.sh --log` 0 FAIL with `decision-log.spec.ts` passed and none skipped (`approve_press_ms=6144`, `approve_frames=367`, `log_seconds=166`; 17.1 measured 191); `ci/tests/python-unit.test.sh` 901 pass; `ci/static-checks.sh` rc 0. `decision-view.component.ts` merges with `OCD-epic16` with no conflict (3-way `git merge-file`). All stacks removed.

## Auto Run Result

Status: done
Blocking condition: none

Summary: a settled decision opens read-only from its log entry at `#/log/decisions/<uid>` as Epic 11's view with the log as its origin (back link "Decision log" to `/log`, only a settled answer shown, anything else home with banner 3), the log returns where Sam left it by the back link and by Back, and the log holds the app unstable until its first answer so the position is applied over the drawn entries.

Files changed:
- `web/src/app/decisions/decision-origin.ts` (new): the origin type, its route-data key and `originOf`.
- `web/src/app/shell/view.component.{ts,html}` `[granted 11107e9c]`: the `back` input (`ViewBack`, `HOME_BACK` default).
- `web/src/app/decisions/decision-view.component.{ts,html}` `[granted 11107e9c]`: the origin's back link; a non-settled answer under a settled-only origin is handled as `not-found`.
- `web/src/app/shell/scroll-keeper.ts` `[granted 11107e9c]`: the position of a view left for an address under it is restored on the way back.
- `web/src/app/log/{routes.ts,log-entry.component.{ts,html},decision-log.component.ts}`: the route, the entry link with the carried title, the pending task.
- `web/src/app/log/{settled-decision.spec.ts (new),area.spec.ts,decision-log.spec.ts}`: tier 1 of every matrix row.
- `web/browser/decision-log.spec.ts`, `ci/install-tier/log.sh`: the live read-only checks in light and dark, the way back, and the reset case with `OCD_SCREEN_RESET_DIR`.

Footprint extensions: `web/src/app/shell/view.component.{ts,html}`, `web/src/app/shell/scroll-keeper.ts`, `web/src/app/decisions/decision-view.component.{ts,html}` (granted 11107e9c), `web/src/app/decisions/decision-origin.ts` (new), `web/browser/decision-log.spec.ts`, `ci/install-tier/log.sh` (17.1's files).

Review (3 layers with findings, intent-alignment descriptive): 30 findings, high 0, medium 6, low 20, false 4. Patched: 4 medium entries (the way home waited on a swallowed poll in (j); the carried title through the link; the "address under it" guard; the release of the pending task on destroy), each with a new test and a mutation line observed red, plus 3 low (skip of (j) without a reset folder, the reset's output in its error, one doc comment). Deferred: none. Rejected with reasons: see the triage log.

Follow-up review recommended: true. Patched mediums: 4 (high 0). Unverified risk: browser (j) now asserts that the open view goes home on its own after the new sign-in (30 s); it passed in the install-tier `--log` case and on two stacks, but its timing on a slower stack is not measured.

Verification (final tree, release tree built from the working tree): `npm run generate` and `npm run lint` clean; `ng test` 843 passed (log 48, decisions 161, shell 245 as before); `node --test tools/` pass; `npm run gallery` 475 passed; `ci/install-tier.sh --log` 0 FAIL (twice, the second on the patched tree; `approve_press_ms=` printed), `--decisions` 0 FAIL, `--screen` 0 FAIL; `browser/frame.spec.ts` and `browser/decision-list.spec.ts` on a fresh stack from the final tree 29 passed (on a stack staged with the guide on, three `frame.spec.ts` header checks fail for the staged guide, not for this story); `ci/static-checks.sh`, `ci/tests/python-unit.test.sh`, `ci/tests/install-tier-cli.test.sh`, `ci/tests/web.test.sh` pass; no `decision-detail.component.*`, `option-block.component.*`, `decision-detail.spec.ts`, `strip.spec.ts`, `contract` or `src` file in the diff. All stacks torn down.

Residual risks: Epic 16's `<ocu-status>` wrappers overlap `decision-view.component.{ts,html}`; the lead merges them as a union and runs the decision-view specs on the merged tree.
