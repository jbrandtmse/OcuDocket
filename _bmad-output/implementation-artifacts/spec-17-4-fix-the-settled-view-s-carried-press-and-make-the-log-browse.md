---
title: "Story 17.4: Fix the settled view's carried press and make the log browser steps independent"
type: 'bugfix'
created: '2026-12-08'
status: 'done'
baseline_revision: '89a7fc8a0a3df3a2df8f3ff102882797bed13cef'
baseline_commit: '89a7fc8a0a3df3a2df8f3ff102882797bed13cef'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-17-context.md'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-17-2-open-a-settled-decision-read-only-from-its-log-entry.md'
warnings: [oversized]
deferred:
  - summary: >-
      A press that asks first (the large-amount step) and is still waiting is drawn by decision-view.component.html's press.asking() block whatever the origin, so the read-only view might show it.
    evidence: |-
      Blind hunter finding; not verified: the html is outside this story's grant, and press.back() runs only when the uid changes. Settle by opening /log/decisions/<uid> of a uid whose Approve is waiting at the large-amount step.
    location: >-
      web/src/app/decisions/decision-view.component.html:24
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** A no-answer (or still running) press that the root `ApprovePress` carries for a decision shows its failure notice, "Try again" or progress line on the read-only settled view the log opens (DW-499), because the decision view binds `[press]="carriedPress()"` for every origin. And browser tests (i) and (j) of `web/browser/decision-log.spec.ts` stand on the earlier serial tests' Approve and Confirm, and (j) leaves its stack reset with the step list rewritten (DW-500).

**Approach:** In `decision-view.component.ts`, `carriedPress` gives no press when the route's origin allows only a settled answer (`this.origin?.settledOnly`); the decision list's view keeps its press. In the browser file, (i) (light and dark) and (j) each settle a test-only decision of their own that no other test approves, (i) reproducing DW-499 on the real stack (the press's answer dropped on the way back), and (j), still last, puts the step list back and stages the stack again after its reset.

## Boundaries & Constraints

**Always:**
- The DW-499 fix is the `carriedPress` computed of `web/src/app/decisions/decision-view.component.ts` and its own doc comment (L86-87) only (grant, orchestrator ruling 2026-12-09b). The `.html` binding, the class doc comment, the imports and every other line of that file stay as they are.
- Test-only decisions, one per test (none approved by two tests): DW-419 test `zz-test-decision__zz-t02` (`half`, unchanged); (i) light `zz-test-decision__zz-t03`, (i) dark `zz-test-decision__zz-follow1` (each `keep`, on the screen); (j) `zz-test-decision__all` (`keep`, through the API). `keep` is a leave-as-is option: no rows change, no large-amount step.
- The DW-419 test, the Confirm test and every Story 17.1 test keep their code and their pinned counts byte for byte; the file's order becomes: empty log, DW-419, Confirm, entries (light, dark), "Other views" (on, off), step 2a off, print (light, dark), (i) (light, dark), (j).
- Browser runs only on throwaway stacks (`ci/stack.sh up --name e174 …`, or the stacks `ci/install-tier.sh --log` starts), one at a time, torn down when done; slot C is not needed (no ObjectScript). No SQL. No new public text.

**Never:**
- Edit `decision-view.component.html`, `option-block.component.*`, `approve-press.ts`, `decision-detail.*`, any other `web/src/app/decisions/**` file, `web/src/app/{shell,strip}/**`, `decision-detail.spec.ts`, `strip.spec.ts`, `web/browser/{stack,task-steps,watch}.ts`, `contract/**`, `src/OcuDocket/**` (Flow and Test included), or `.github/**`.
- Pin a new deadline on `Press.Seconds()`; change the 65 s press limit; change what DW-419's recorder measures.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| No-answer press, read-only | `ApprovePress` carries a `no-answer` press for `<uid>`; Sam opens `#/log/decisions/<uid>` (settled copy) | the settled copy read-only: no `ocu-failure-notice`, no "Try again", no progress line in any option block (DW-499) | None |
| Running press, read-only | a `progress` press for `<uid>` (call in flight) | no progress line in any option block of the read-only view | None |
| Same press, decision list's view | `#/decisions/<uid>` with that press carried (open or settled answer) | unchanged: the pressed option's block shows the failure notice with "Open the decision log" and "Try again" (or the progress line) | None |
| (i) alone | a fresh `--log` stack; `--grep "opens read-only from its log entry"` | light and dark each settle their own decision on the screen and pass; entry counts read from `GET /v1/log`, never fixed | precondition: its decision answers `open` first |
| (j) alone | a fresh `--log` stack; `--grep "after a reset"` | approves `all` through the API, opens it read-only, resets, banner 3 after the reload; then the step list as found and the stage again: the four staged decisions listed open, the log empty | the re-stage runs once the reset has run, even when a later assertion fails |
| Full file | the `--log` case | every test passes in order, none skipped; the print test still finds ≥ 3 open rows | None |

</intent-contract>

## Code Map

- `web/src/app/decisions/decision-view.component.ts` L55 `origin` (`originOf(route data)`), L86-87 `carriedPress` = `press.pressFor(uid)` for every origin -- the one granted edit. `.html` L9 `[press]="carriedPress()"`, `[busy]`, `[retry]` -- read-only.
- `web/src/app/decisions/approve-press.ts` L65-74 `current`/`pressFor` (a press stands while its `epoch` is `ChangedFigures.epoch()`), L147-160 `failed` (any error that is not stopped or refused → `no-answer`), L99-102 `clear`. `web/src/app/shell/changed-figures.ts` L18: the epoch moves only when an action starts or a reset is seen, so a no-answer press survives navigation. Read-only.
- `web/src/app/decisions/option-block.component.html` L34-39 (failure notice drawn whether or not read-only), `decision-detail.component.ts` L50, L105-108 `pressOf`; `web/src/app/shell/failure-notice.component.html` L3-7 ("The decision log shows whether your action was applied.", link "Open the decision log" to `/log`, "Try again"). Read-only.
- `web/src/app/decisions/decision-detail.spec.ts` L1546-1564 ("keeps a press with no answer on its decision when the reader went back … the decision opened again shows the failure notice") and L1735-1793 ("no answer" cases) -- the pins of the decision list's view showing its carried press; `web/components/decision-detail.spec.ts` (gallery press views). Run, never edit.
- `web/src/app/log/settled-decision.spec.ts` L29-62 (stub frame with `pressStarted`, stub `ShellApi` with `approveDecision`, real root services), L78-98 `settle`/`openAt`, L94 `serve`; `answers.settled` (the settled example, `chosenOption`). The new describe goes here (Epic 17's file).
- `web/browser/decision-log.spec.ts` L12-23 header; L24 `DECISION`; L69-75 `read`; L85-93 `open`; L121-188 DW-419 (unchanged); L208-271 entries (`toHaveLength(2)`, unchanged); L273-365 (i) (expects `DECISION` settled, L292/L304 `toHaveCount(2)`, L296 one "See the decision" link); L432-511 print (L440 `>= 3` open rows); L513-546 (j) (L517 `DECISION`, L527-529 steps written to `0 1 2a`, no re-stage).
- `web/browser/stack.ts` L21-36 `session` (240 s per session), L39-44 `readSteps`, L75-77 `restoreSteps`, L98-104 `signIn`; `web/browser/watch.ts` L14-25 `watchProblems`. Shared, read-only.
- `ci/install-tier/log.sh` L1-15 header, L54-58 the stage lines (steps `0 1 2a`, `ApproveFlowTest.Stage(3, 1)`), L75 playwright run, L81 measurement grep, L84 pass line.
- `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls` L252-255 `StageUid` (1 → `all`, 2 → `zz-t02`, 3 → `zz-t03`), L259 `FollowSubject` `zz-follow1`, L283-331 `Stage` (ForgetEntries, records, plant, waits until listed), L388-408 `Unstage`. `src/OcuDocket/Test/Product/CandidateKpiFixture.cls` options `cancel` (asks first), `half`, `keep` (`leave-as-is`, amount null, plan: no operations); `src/OcuDocket/Flow/Shape.cls` L699 (a leave-as-is option never asks first). Read-only.
- `contract/decisions.json` L673-711 `POST /v1/decisions/{uid}/approve` (Basic accepted, example curl), L1349 `ApproveRequest` `{ optionId, amountShown }`. Read-only.
- `reset.sh` -- restores the install's saved copy (taken before the stage), so after it a staged uid answers 404 (measured in 17.2).

## Tasks & Acceptance

**Execution:**
- [ ] `web/src/app/decisions/decision-view.component.ts` -- `carriedPress = computed(() => (this.origin?.settledOnly ? null : this.press.pressFor(this.uid())))`; its doc comment says that an origin that allows only a settled answer shows no press. -- DW-499 (AC 1, 2).
- [ ] `web/src/app/log/settled-decision.spec.ts` -- new describe `CARRIED PRESS` (real root `ApprovePress`, `TestBed.inject(ApprovePress).approve(served('settled').data, chosenOption)`, the large-amount step agreed when it asks): (a) `approveDecision` rejects with `new TypeError('Failed to fetch')`: `pressFor(SETTLED_UID)?.view.kind` is `no-answer`; at `/log/decisions/<uid>` the view draws the settled copy with no `ocu-option-block ocu-failure-notice`, no button reading `strings['shell.failure.try-again']`, no `ocu-option-block ocu-progress-line`, and the press is still carried afterwards; then `/decisions/<uid>` (same answer) shows the notice in the pressed option's block with `strings['shell.failure.open-log']`; (b) `approveDecision` never answers (`progress`): no progress line in any block at the log address, the progress line in the pressed block at `/decisions/<uid>`. -- DW-499 tier 1, both sides.
- [ ] `web/browser/decision-log.spec.ts` -- constants for the test decisions named under Always and the option `keep`; a helper beside `read` that POSTs an Approve through the API (Basic, `{ optionId, amountShown: null }`, timeout `PRESS_LIMIT_MS`, expects 200 and `outcome` `applied`). Move (i) (light, dark) after the print tests. (i): its decision answers `open` (precondition); `page.route` on its `…/approve` takes the real answer with `route.fetch({ timeout: PRESS_LIMIT_MS })`, records it, then `route.abort()`; open `#/decisions/<uid>`, choose `keep`, press Approve; the fetched answer is 200 `applied`; the block shows the failure notice with "Open the decision log" (the decision list's view keeps its press); `unroute`; read the copy, the entry and the list as now; click "Open the decision log" (in-app, the press stays carried) → `#/log`, then the 600×200 viewport, entries `toHaveCount` the served length, the entry's link found by its `href` `#/log/decisions/<uid>`; on the read-only view, besides today's checks: no `ocu-failure-notice`, no "Try again", no `ocu-progress-line`; way back as now; `problems` apart from Chromium's one line for the aborted call must be empty. (j): its decision answers `open`, approved through the API; `readSteps()` first; open its read-only address; reset; sign in; `restoreSteps(found)` replaces the `0 1 2a` rewrite; the reload checks as now; in a `finally` that runs once the reset has run: the stage again in an SC session (`ApproveFlowTest.Stage(3, 1)`, answer `staged`), `restage_seconds=` printed, then `expect.poll` (120 s) that `GET /v1/decisions` lists the four staged decision uids and `GET /v1/log` is empty; test timeout 720 s. Header comment: the first tests build on each other, (i) and (j) each settle their own decision, the reset is last and stages the stack again. -- DW-500, DW-499 on the real stack (Rule 3).
- [ ] `ci/install-tier/log.sh` -- header comment and pass line: (i) settles its own decisions and shows no carried press read-only, (j) settles its own and stages the stack again; L81 also prints `restage_seconds=` (not a gate). -- the live run.

**Acceptance Criteria:**
- Given a press of Approve that got no answer (or is still running) and is still carried by the root press, when Sam opens that decision read-only from its log entry, then the view shows no failure notice, no "Try again" and no progress line from that press; `git diff` of `web/src/app/decisions/**` is the `carriedPress` computed and its doc comment only.
- Given the same press, when the decision is opened from the decision list (`#/decisions/<uid>`), then its block still shows the press, as before (`decision-detail.spec.ts` press tests green and unchanged).
- Given a fresh `--log` stack, when (i) or (j) runs alone (`--grep`), or the file runs in full, then each passes, settles only its own test decision, and the reset runs last; after (j) the stack holds the step list it found and the stage (four staged decisions listed, empty log).
- Given the `--log` case, when the full file runs, then Story 17.1's tests pin what they pinned (empty log, Confirm then Approve text for text with exactly 2 entries, the "Other views" link, step 2a off, the print view with ≥ 3 open rows) and DW-419's measurement is the same code on the real screens against the real API.

### Review Findings

Code review 2026-12-09 (full tier, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 29 rows, 11 entries). Grant check: `git diff 89a7fc8a -- web/src/app/decisions web/src/app/shell web/src/app/strip contract src .github` is the `carriedPress` computed and its doc comment only; 17.1's and DW-419's test bodies are byte-identical to the base (base L95-272 = HEAD L124-301, base L366-512 = HEAD L301-447).

- [x] [Review][Patch] (i) never shows that the press is still carried when it checks the read-only view, so its absence checks would also pass on a press dropped earlier (med, fix-risk low) [web/browser/decision-log.spec.ts:561]
- [x] [Review][Patch] (i)'s console filter passes any number of `net::ERR_FAILED` lines, not Chromium's one line for the dropped answer (low) [web/browser/decision-log.spec.ts:576]
- [x] [Review][Patch] The re-stage comment and the header say it runs before anything calls the API after the restart; the shell's status read runs every 2 s through the reset, so it runs before the page signs in again (low) [web/browser/decision-log.spec.ts:25,589]
- [x] [Review][Patch] The header of `settled-decision.spec.ts` names neither the `CARRIED PRESS` describe nor the real root `ApprovePress` (low) [web/src/app/log/settled-decision.spec.ts:19]
- [x] [Review][Patch] (j)'s "a reset empties the log" read comes after the stage, whose `ForgetEntries` empties the test decisions' entries; run alone it shows the log empty after the reset and the stage (low) [web/browser/decision-log.spec.ts:617]
- [x] [Review][Patch] `pressedBlock` takes the served index, not the order `decision-detail` draws (`orderedOptions`); right now only because the chosen option is the recommended one (low) [web/src/app/log/settled-decision.spec.ts:501]
- [x] [Review][Patch] A literal `→` in (i)'s effect line (Rule 14; the project writes `→`) (low) [web/browser/decision-log.spec.ts:548]
- [x] [Review][Defer] A web job that answered before the stage answers `GET /v1/decisions` with 500 `internal` for good (Design Note (8)) is recorded nowhere [web/browser/decision-log.spec.ts:589] — deferred: DW-503 (escalated, burndown); unverified, medium if a non-test path (an upgrade that plants plug-ins while web jobs run) reaches it; settle: on a fresh stack reset, sign in, read the list, Stage(3, 1), read the list again
- [x] [Review][Defer] New evidence on DW-502: the view's `DestroyRef` calls `press.back()` when it is left (L117-119), and only the decision list's view sets `asking` [web/src/app/decisions/decision-view.component.ts:117] — deferred: DW-502 (burndown), occurrence appended
- [x] [Review][Defer] The `--log` case grows by a stage after the reset (76-96 s) and two on-screen Approves (DW-490's budget term) [ci/install-tier/log.sh:78] — deferred: DW-490, occurrence appended
- [x] [Review][Defer] The `DecisionViewComponent` class doc and `DecisionOrigin`'s doc do not say that a settled-only origin shows no press [web/src/app/decisions/decision-view.component.ts:28, web/src/app/decisions/decision-origin.ts:5] — deferred: DW-504 (escalated, burndown); outside the 17.4 grant (Epic 16 is editing decisions/**)

Rejected:
- `low` the "See the decision" link is followed by a page click, not a pointer click -- Design Note (9): the pointer click scrolls the link clear of the header and moves the position the way-back check pins.
- `low` (i) leaves its decision settled; a (j) that fails between its Approve and the reset leaves no clean-up -- Design Note (1) defines "as it found it"; failure path on a throwaway stack.
- `low` the Execution boxes read `- [ ]` while the frontmatter says done -- the fix edits the spec under review; `status:` is build-auto's state.
- `low` drop the absence checks of the other press kind (no progress line on a no-answer press; no notice on a running one) -- the tasks list them, and they fail under other mutations (a block drawing both); the positive control is the first patch.
- `low` AC 3's step-list check has no red of its own -- Rule 19 asks one mutation per AC; AC 3 has three.
- `low` the route handler throws before `abort` when `route.fetch` fails -- the test then fails at `applied` (null); a guard adds branches for a failure path.
- `low` the `finally` can replace the first error -- failure path on a throwaway stack (as rejected at implement).
- `low` a stage longer than `session`'s 240 s -- measured: the stage after the reset took 76-96 s locally (126 s in this review's run, beside other lanes' stacks); hosted tier 3's Stage took 60 s (run 48188714670) against 50-64 s locally.
- `low` the 720 s test limit is below the sum of every worst case -- the spec fixes 720 s; measured runs take about a third.
- `low` the reset's 300 s `execFile` limit equals `reset.sh`'s own wait -- a line unchanged from Story 17.2.
- `false` `restoreSteps(found)` before the stage leaves the steps not as found -- the stage's fixture `Attach` writes "0 1 2a", which is what every stack staged by it holds, so `found` is that value.
- `false` the real stack no longer exercises the not-found path after a reset -- 17.2's matrix accepts "uid open again or unknown"; tier 1 pins not-found at the log address ("a not-found answer does the same").

## Spec Change Log

## Review Triage Log

### 2026-12-09 — Review pass
- verdicts: 21 findings — high 0, medium 0, low 16, false 3, maybe-false 2
- findings:
  - `[low]` `patch` Blind: the header comment's "(i)" and "(j)" labels are not defined in the file — patched: the comment above the constants names the tests and decisions.
  - `[low]` `reject` Blind: the reset test's `finally` can replace the first error with its own — failure path only, on a throwaway stack; a guard adds branches for no everyday harm.
  - `[low]` `reject` Blind: the 720 s timeout is below the sum of every wait's worst case — the spec fixes 720 s; the measured run takes about a third of it.
  - `[low]` `reject` Blind: `read` wraps `readStatus` roundabout — works and is covered by the runs; a reshape adds risk to tests the spec says to leave byte for byte.
  - `[low]` `reject` Blind: `approveThroughApi` repeats the auth header and URL of `readStatus` — two short lines; no divergence named.
  - `[maybe-false]` `defer` Blind: no test for the large-amount step still waiting on the settled view — html outside the grant; deferred as unverified medium.
  - `[low]` `reject` Blind: the poll leaves the test job out of the four staged decisions — the job is not what the story's AC names; no harm.
  - `[false]` `reject` Blind: `log.sh` does not gate on `restage_seconds=` — the spec says "printed, not gated"; the re-stage is gated by the test's own poll.
  - `[low]` `reject` Verification gap: AC 4 has no `mutation:` line — AC 4 pins Story 17.1's unchanged tests, which carry their own lines; the order is held by the full `--log` run, which passed.
  - `[low]` `reject` Verification gap: the `finally` re-stage branch is never exercised — failure-path cleanup on a throwaway stack; `wontfix-accepted`, reopen_if a failed (j) leaves a stack unstaged.
  - `[low]` `reject` Verification gap: `restoreSteps(found)` has no mutation of its own — the re-stage mutation covers the step; a separate run costs a stack for a cleanup call.
  - `[low]` `reject` Verification gap: (i)'s browser progress-line check cannot fail on a no-answer press — the unit test (b) carries the progress case; the line is redundant, not wrong.
  - `[low]` `reject` Verification gap: the `ERR_FAILED` console filter is not scoped to the approve URL — `watchProblems` records no URL; one filtered line.
  - `[low]` `reject` Verification gap: `restage_seconds=` is not required by the `log.sh` gate — as specified (not a gate).
  - `[false]` `reject` Verification gap: the unit tests' negative assertions have no positive check — `.approved-line` shows the copy rendered, and the AC 1 mutation turned both tests red.
  - `[false]` `reject` Edge: `readStatus` may throw on a refused connection and end the poll — `expect.poll` retries a throwing callback, and the runs passed through the restart.
  - `[low]` `reject` Edge: `finally` can replace the real failure — same root cause as the second Blind row.
  - `[low]` `reject` Edge: an API Approve that throws after the server applied it leaves the stack unstaged — failure path on a throwaway stack.
  - `[low]` `reject` Edge: the route handler is not aborted when `route.fetch` throws — the test then fails at the notice wait; no wrong pass is possible.
  - `[low]` `reject` Edge: `stageAgain` run twice from `finally` after a partial stage — failure path only; a stack is torn down after a red run.
  - `[maybe-false]` `reject` Edge: the code compares the answer with 'staged ok' where the spec says `staged` — the session prints `RES staged ok` (`log.sh` expects it), and the runs passed.
  - Intent audit: descriptive, no findings; its one divergence (the real stack proves only the no-answer kind, the running kind is a unit test) is the spec's Matrix split.

## Design Notes

**ADs:** AD-9 (a settled decision shows only what was approved, from its log copy: no press of today), AD-23 (Epic 11 owns the decision view; one granted line), AD-14 (the browser reads and approves through the real API), AD-22 (browser tier on a throwaway stack; a clean state comes from a restore or the stage), AD-12 (the reset restores the install's copy, taken before the stage; test staging after capture is the existing `--log` and tier 3 pattern on throwaway stacks), AD-18 (hash routes), AD-3 (no new deadline on `Press.Seconds()`). No AC contradicts an AD.

**DW-499 fits the grant.** The view is the only place the press reaches the read-only copy (`[press]="carriedPress()"`); with `null` there, `decision-detail` passes no press to any block, so no notice, "Try again" or progress line is drawn, and `busy` draws nothing on a read-only copy. The decision list's view has no origin, so `pressFor` is unchanged there. No edit outside the computed is needed.

**How Story 17.1's tests stay meaningful.** Nothing of theirs changes: (i) moves after the print tests, so the entries tests still see exactly the DW-419 Approve and the Confirm (2 entries, Confirm newest), the "Other views" and step-2a-off tests are untouched, and the print test still finds ≥ 3 open rows (`all`, `zz-t03`, `zz-follow1`; only `zz-t02` is settled by then). No 17.1 count changes. (i)'s own `toHaveCount(2)` (17.2's) becomes the served count, since alone it sees 1 entry and in the file 3 or 4.

**DW-419 unchanged.** Its test keeps its decision (`zz-t02`, `half`), its in-page recorder of every frame from the click to the answer, the 65 s limit, `approve_press_ms=`/`approve_frames=` and its log-link step, on the production build against the real API; nothing in this story edits it or runs before it.

**Decided in-stage.** (1) "Leaves the stack as it found it": an Approve cannot be undone between resets (owner-fixed: each decision is raised once between resets), so (i) changes only its own decision and the entry its Approve writes, and nothing another test of the file reads; (j)'s reset changes everything, so (j) puts back the step list it found and the stage the `--log` case started from (the earlier tests' entries are not replayed: the reset is the owner of that state, which is why it runs last). (2) (i) settles on the screen with the answer dropped after the server answered: the real Approve and the real DW-499 path (no answer, notice, its "Open the decision log" link, the entry, the read-only view) in one setup. (3) (j) settles through the API (shortest; channel "API"), since what it checks begins after the approval. (4) `zz-follow1`'s figures follow rows the Confirm changes; `keep` has no amount, so its Approve is unaffected. (5) The re-stage repeats `log.sh`'s two stage lines (bash there, Playwright here; a shared source would need a new file or variable for two lines). Rule 2: the API helper extends `read`; the settle steps reuse `open`, `signIn`, `readSteps`/`restoreSteps`, `session`; the unit test extends `settled-decision.spec.ts`'s harness. (6) Measured, risk 1 (a stage again after the reset): `ApproveFlowTest.Stage(3, 1)` after `reset.sh` took 75 to 96 s (`restage_seconds=`), inside the 240 s of one `session` call; four runs of (j) and two full `--log` runs. (7) Measured, risk 2 (the dropped answer): `route.fetch` then `route.abort()` puts up the no-answer notice with "Open the decision log" and "Try again" in the pressed block, on the decision list's view; the Approve itself is answered 200 `applied` and recorded in the log (both modes). (8) Found: the stage must come before the page calls the API again after the restart. A web job that answered a call before the stage keeps what it knew, and answers `GET /v1/decisions` with 500 `internal` for good, while the SC session and the other reads (decision, strip, log) still work; so the re-stage (with the step list put back as found, in one place) runs right after `reset.sh` returns, before the sign-in, and the `finally` stages only when that did not run. After a reset the uid `all` names an open decision again (AD-12), which the read-only address leaves for the home view with banner 3, as a settled-only origin does for any answer that is not settled; the log is empty either way. (9) Found: Playwright's pointer click on "See the decision" may first scroll the link clear of the header, so the log is left somewhere other than where (i) read its position when its decision is the newest entry (the link not at the end of the page); (i) follows the link with the page's own click, which leaves the position where the reader left it. (10) The poll after the re-stage reads the list and the log with their status kept, so that a 500 or 404 answers "not yet" until its 120 s are over.

**Integration ACs (Rule 1/2).** No new service or module. Consumes: `ApprovePress`, `DecisionViewComponent` and `decision-origin` (Epic 11, Story 17.2), `getDecision`/`approveDecision`/`listLogEntries` and the settled copy (Epic 10), `ApproveFlowTest.Stage` and `reset.sh`. Integration AC: the log entry (consumer) opens the read-only view with no carried press on the real stack ((i)). Consumed-by: Story 17.3's DW-493 step adds a third log entry and must fit (i)'s served counts.

**Footprint (report):** `web/src/app/decisions/decision-view.component.ts` (granted, `carriedPress` only); `web/browser/decision-log.spec.ts`, `ci/install-tier/log.sh` (Epic 17's); `web/src/app/log/settled-decision.spec.ts` (in footprint). Ledger inbox: DW-499 (tasks 1-2, AC 1-2), DW-500 (tasks 3-4, AC 3-4).

## Verification

`$S` is the session scratchpad; each command is its own foreground call with `timeout: 600000`, long output to `$S/<name>.log`. A manual stack: `TMPDIR=$S bash ci/stack.sh up --name e174 --from $S/t174` (record `port=`, `dir=`); stage it as `log.sh` L54-58 does through `bash ci/stack.sh session --name e174 SC` (expect `RES staged ok`), then wait until `GET http://127.0.0.1:<port>/ocudocket/api/v1/status` answers 200; Playwright from `web/` with `OCD_SCREEN_STACK=e174`, `OCD_SCREEN_URL=http://127.0.0.1:<port>/ocudocket/`, `OCD_SCREEN_USER=sam`, `OCD_SCREEN_PASSWORD` (the one `log.sh` uses, never echoed), `OCD_SCREEN_RESET_DIR=<dir>`; `TMPDIR=$S bash ci/stack.sh down --name e174` when done.

**Commands:**
- (loop) `cd web && npm run generate && npm run lint` -- clean.
- (loop) `cd web && npx ng test --include='src/app/log/**/*.spec.ts' > $S/u-log.log 2>&1; echo rc=$?` -- rc=0.
- (loop) `cd web && npx ng test --include='src/app/decisions/**/*.spec.ts' > $S/u-dec.log 2>&1; echo rc=$?` -- rc=0 (press tests of `decision-detail.spec.ts` green, file unchanged).
- (loop) `TMPDIR=$S bash ci/release-tree.sh $S/t174 > $S/tree.log 2>&1; echo rc=$?`, then `TMPDIR=$S bash ci/install-tier.sh --tree $S/t174 --log > $S/log-case.log 2>&1; echo rc=$?` -- rc=0, 0 FAIL, none skipped, `approve_press_ms=`, `approve_frames=` and `restage_seconds=` printed.
- (loop) stack A (`e174`, fresh, staged): `npx playwright test browser/decision-log.spec.ts --grep "opens read-only from its log entry" > $S/b-i.log 2>&1; echo rc=$?` -- rc=0, 2 passed; then down.
- (loop) stack B (`e174`, fresh, staged): `--grep "after a reset"` -- rc=0, 1 passed; then on the same stack `--grep "opens read-only from its log entry"` -- rc=0, 2 passed (the stack (j) left is as it found it); then down.
- (once) `cd web && npm run gallery > $S/gallery.log 2>&1; echo rc=$?` -- rc=0 (`components/decision-detail.spec.ts` press views).
- (once) `cd web && npx ng test > $S/u-all.log 2>&1; echo rc=$?` and `cd web && node --test tools/` -- pass.
- (once) `TMPDIR=$S bash ci/install-tier.sh --tree $S/t174 --decisions > $S/dec-case.log 2>&1; echo rc=$?` -- 0 FAIL.
- (once) `bash ci/static-checks.sh`, `bash ci/tests/python-unit.test.sh`, `bash ci/tests/install-tier-cli.test.sh`, `bash ci/tests/web.test.sh`, each its own call -- pass.
- (once) `git diff --name-only "$BASE" -- web/src/app/decisions web/src/app/shell web/src/app/strip contract src .github` -- exactly `web/src/app/decisions/decision-view.component.ts`; `git diff "$BASE" -- web/src/app/decisions/decision-view.component.ts` changes only L86-87; `docker compose ls -a | grep ocd-epic-17` empty.

**Shared surfaces:** the decision view's press display (`decisions/decision-detail.spec.ts` L1546-1564 and L1735-1793, `web/components/decision-detail.spec.ts`); the log area's specs (`web/src/app/log/{area,decision-log,settled-decision,shell-parts}.spec.ts`); the `--log` install-tier case (`ci/install-tier/log.sh`, `web/browser/decision-log.spec.ts`, its pass line); the staged test decisions and the log's entry counts other tests of the file assert on (17.1's 2 entries and ≥ 3 open rows, unchanged). No `expected/` file, menu or FigureGateTest pin is touched. Every test added or changed passes on a fresh environment, in either order -- bounded here by the ruling that the reset runs last: (i) and (j) each pass alone on a fresh stack, (i) passes after (j) on the stack (j) leaves, and the file passes in its order.

**Mutations (Rule 19; files backed up in `$S`, restored with `cp`; `git status --short` and `git diff --stat` unchanged after):**
- mutation: AC 1 -- the `settledOnly` guard removed from `carriedPress` -> `CARRIED PRESS` (a) and (b) red at the log address (2 failed of 24 in `settled-decision.spec.ts`); on a stack built from the tree without the fix, (i) light red at "no failure notice on the read-only view" (`ocu-failure-notice` count 1, expected 0), after the notice, the entry and the copy checks had passed.
- mutation: AC 2 -- `carriedPress` always `null` -> `CARRIED PRESS` (a) and (b) red at `/decisions/<uid>` and 13 `decision-detail.spec.ts` press cases red ("keeps a press with no answer on its decision when the reader went back", the "no answer" cases, "a second press", the progress cases).
- mutation: AC 3 -- (i)'s own Approve (the click on Approve) removed -> (i) alone on a fresh stack red at its wait for the failure notice (nothing was pressed, so the decision stays open: 95 s, count 0 of 1); (j)'s own Approve removed -> (j) alone red at the approved line of the read-only view (the decision is open, so the address leads home); (j)'s re-stage removed -> (j) red at its poll for the four staged decisions listed open (list 404 and log 404: the stack is reset and not staged, 120 s), and (i) alone on that stack red at its precondition read of its decision (404, not `open`).

**QA stage (QA), observed on this tree; each file restored with `cp` from a scratchpad copy, `git status --short` empty and `git diff --stat` empty after; no test file added or changed (every AC has a pin):**
- mutation: AC 1 (QA) -- the `settledOnly` guard removed from `carriedPress` -> `src/app/log/settled-decision.spec.ts` `CARRIED PRESS` (a) and (b) red (2 failed of 53 in `src/app/log/**`; the other 51 green).
- mutation: AC 2 (QA) -- `carriedPress` always `null` -> 13 of 161 in `src/app/decisions/**` red, all in `decision-detail.spec.ts` "Approve" (progress line, "keeps a press with no answer on its decision when the reader went back", the "no answer" and "a failed outcome" cases, "a second press"), and `CARRIED PRESS` (a) and (b) red at `/decisions/<uid>` (2 failed of 53 in `src/app/log/**`).
- mutation: AC 3 (QA) -- the click on Approve removed from (i) -> (i) light alone on a fresh staged stack red at `toHaveCount(1)` of `ocu-option-block ocu-failure-notice` (0 found, 95 s), so the press and the decision of the test are what the notice and the entry stand on.
- mutation: AC 4 (QA) -- the (i) loop moved back before the entries tests (after Confirm), run with `--grep-invert "after a reset"` on a fresh staged stack -> "the log shows the Confirm and then the Approve text for text ... in light mode" red at `expect(entries).toHaveLength(2)` (received 4: (i) light and dark had settled their decisions first); 5 passed, 1 failed, 6 did not run. Also read from the diff: `git diff 89a7fc8a -- web/browser/decision-log.spec.ts` has no hunk inside the empty-log, DW-419, Confirm, entries, "Other views", step 2a or print tests (hunks: header comment, the constants, the `read` helper split into `readStatus`/`read`/`approveThroughApi`, (i) removed from its old place, (i) and (j) rewritten after print), so their bodies and pinned counts (`toHaveLength(2)`, `>= 3`) are byte for byte the base's, and DW-419's measurement code is untouched.
- hermeticity (QA): one fresh staged stack: (j) alone passed (`restage_seconds=96`), then (i) alone on that stack passed (2 passed, 15 s), then (j) alone again (`restage_seconds=76`) put the stack back for the AC 4 mutation; `playwright test --list` order: empty log, DW-419, Confirm, entries (light, dark), "Other views" (on, off), step 2a off, print (light, dark), (i) (light, dark), (j).
- mutations_demonstrated=4 (QA).

**Code review (CR), observed on this tree after the review patches** (stack `e174r` from a tree of HEAD -- the patches are test files only -- staged as `log.sh` stages it, then taken down):
- (i) alone: 2 passed (light 7.4 s, dark 7.2 s), with the positive control (the decision list's view draws the carried press in the chosen block) and exactly one `net::ERR_FAILED` line; then (j) alone on that stack: 1 passed (2.4 min, `restage_seconds=126`).
- mutation: positive control (CR) -- a `page.reload()` on the log after the notice's link (the in-memory press dropped before the read-only view) -> (i) light red only at `ocu-option-block.chosen ocu-failure-notice` `toHaveCount(1)` (received 0), after every read-only absence check had passed; restored with `cp`, `shasum -c` OK and `git diff --stat` unchanged.
- unit: `src/app/log/**` 53 passed and lint clean after the patches; before them, `src/app/decisions/**` 161 (untouched by the patches), full `ng test` 848 and `node --test tools/` 284 passed; `ci/tests/python-unit.test.sh` 901 PASS and `ci/static-checks.sh` 45 PASS, 0 FAIL after the patches.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `carriedPress` gives no press when the route origin allows only a settled answer (DW-499); browser tests (i) (light, dark) and (j) each settle a decision of their own, (i) with the answer dropped on the way back, and (j), last, restores the step list and stages the stack again after the reset (DW-500).

**Files changed.** `web/src/app/decisions/decision-view.component.ts` (granted: `carriedPress` and its doc comment only; footprint extension, the only path outside Epic 17's footprint); `web/src/app/log/settled-decision.spec.ts` (new `CARRIED PRESS` describe); `web/browser/decision-log.spec.ts` (own decisions, API approve helper, (i) moved after print, (j) restore and re-stage); `ci/install-tier/log.sh` (header, pass line, `restage_seconds=`).

**Review.** 21 rows (see the triage log): 1 patch applied (a comment), 1 deferred (the waiting large-amount step on the read-only view, unverified), the rest rejected with their reasons above. Follow-up review recommended: false (patched counts: high 0, medium 0, low 1).

**Verification.** Handoff run, all green: generate and lint; log specs 53; decisions specs 161 (`decision-detail.spec.ts` unchanged); full `ng test` 848; `node --test tools/` 284; gallery 475; `ci/tests/web.test.sh`; `ci/static-checks.sh` (re-run after the review patch); `python-unit.test.sh` 901; `install-tier-cli.test.sh`; `--log` case in full (`approve_press_ms=6081`, `approve_frames=363`, `restage_seconds=76`); `--decisions` 0 FAIL; (i) alone, (j) alone, then (i) on the stack (j) left; three mutations demonstrated red and reverted. `docker compose ls -a | grep ocd-epic-17` empty.

**Residual risks.** The first `--log` run failed once at the stage (`IssueKpiFixture` reported the recorded storm warning as failed) and did not recur; unexplained, possibly a weather-fixture flake. `_bmad-output/implementation-artifacts/cycle-log-epic-17.md` is modified by the orchestrator (a `hold_ordered` line) and is not part of this commit.
