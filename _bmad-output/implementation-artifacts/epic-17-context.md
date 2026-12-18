# Epic 17 Context: The decision log views

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Give Sam a record of every choice made on the list. The decision log view (build step 2a) lists every approved decision, confirmed job and minimum-days change, newest first. Each entry shows who decided, when, through which channel and with what effect. Each settled decision opens from its entry read-only, exactly as it stood when it was approved, and shows only what was approved. The log is how Sam, and anyone checking a press that got no answer, learns what was applied. It is also the last stop of the online demo route. The epic also carries cleanup work: two hosted-CI flakes fixed at their cause, constant SQL text for the allow-listed reads, independent log browser steps, CI checks carried over from Epics 10 and 20, the split of the two largest web specs, and a burn-down. A fix-forward (17.8) then makes the log's way-back tests pass on a loaded runner, so that the release's hosted run can be fully green and no later lane meets a red it did not cause.

## Stories

- Story 17.0: Epic 14 deferred cleanup (two hosted-run flakes fixed at their cause) (done)
- Story 17.1: Read the decision log (done)
- Story 17.2: Open a settled decision read-only from its log entry (done)
- Story 17.3: Constant SQL text for the seven allow-listed reads (done)
- Story 17.4: Fix the settled view's carried press and make the log browser steps independent (done)
- Story 17.5: Epics 10, 11 and 20 clean-up: CI checks (done)
- Story 17.6: Split the two largest web specs and keep the status region from the first render (done)
- Story 17.7: Epic 17 burn-down (done)
- Story 17.8: Keep the log's way-back tests green on a loaded runner (fix-forward)

## Requirements & Constraints

- Every log entry holds the clock time, the as-of date, who decided, the channel, the decision or job, the option chosen, the stated effect with figures before → after, and success or failure. Entries last until a reset. Who decided: "Demo visitor" on the online demo, the account's full name locally, the configured account through MCP. The channel reads "Sam's screen", "MCP server" or "API".
- A settled decision opens from the copy kept with its log entry and is never worked out again from today's data. Opened from the log, it shows no press carried by the root `ApprovePress`. After a reset the log is empty, and reloading a read-only decision's address opens home with banner 3.
- Plain language: English only, catalog wording, every date with its year, and a clock time always with its date. No new public text beyond the UX words.
- Each requirement has an automated test of its main consequence. Tests name states, not sentences, except for fixed wording. Tests pass on a fresh environment in either order. Each fix is shown by a named mutation that turns its test red. No rerun stands in for a fix: a flake is diagnosed from the hosted run's logs and artifacts, and the test is then made to wait on the state it asserts.
- Every allow-listed read takes constant SQL text. The source test's NOT_CONSTANT list stays empty.
- Status regions: every `role=status` host is in the page from the first render, and only its text changes.
- 17.8 (DW-589): in the full `npm test` of `web/` on a loaded host (hosted run 48681773968, job `static`), the four way-back tests of `web/src/app/log/settled-decision.spec.ts` time out at 5000 ms. The reproduction is `docker run --cpus=1 node:26.13.1-bookworm-slim` running the full `npx ng test --watch=false`. Every test of that spec must pass there, because what each test waits on is settled by the test itself, with no wait that depends on wall-clock speed. The cause is named in the spec. Each of the four still fails when the behavior it pins is broken, shown by a named, demonstrated mutation.

## Technical Decisions

- There is one API contract, written before both sides. The log is `listLogEntries` (`/ocudocket/api/v1/log`). A decision, whether open, settled or failed, is `getDecision` (`/v1/decisions/{uid}`), which serves a settled decision from the log's copy. The screen calls the API only through the generated client.
- `OcuDocket.Store.DecisionLog` owns the log and each settled decision's copy. The server writes every sentence and formats every figure. The log's catalog keys are in `src/OcuDocket/Text/Log.cls`.
- Presses: `OcuDocket.Flow.Press` writes the press record first and then sends. A failed press answers 200 with `outcome: failed`. A press not finished by the 45 s deadline answers `no-outcome` 503. On the screen, `PressLock.run` waits 65 s. Neither limit changes in this epic.
- Ownership: Epic 11 owns the decisions area (`web/src/app/decisions/**`), and the shell owns the shared components (`web/src/app/shell/`). 17.8's footprint is `web/src/app/log/**`, plus `web/src/app/shell/scroll-keeper.ts` only if the cause is there (Story 17.2 rewrote it). Any other edit needs an orchestrator grant. The app has one config, `web/src/app/shell/app.config.ts`.
- Test tiers: tier 1 (component tests, no instance) runs on every story; the `web/` unit specs run in the `static` job. Tier 2 is every `OcuDocket.Test.*Test` outside `Tier3`, plus `ci/tier2/*.test.sh`, through `ci/tier.sh 2`. Browser specs and the install tier run on merge. Run the full tiers alone on the host, and install-tier modes before or after them, never beside them.
- Stacks start only through `ci/stack.sh`, with throwaway names per story, or through `ci/install-tier.sh`. The log's browser case is install-tier `--log`.
- Step switch: `release/steps` lists the steps switched on, and no story edits it. The log belongs to step 2a. A surface whose feature is absent is absent, never disabled.

## UX & Interaction Patterns

- The `log` area (`web/src/app/log/`, route `#/log`) is the first "Other views" entry. "See the decision" appears only on a done decision entry. Each entry keeps an empty `pack-list` slot for Epic 22.
- The read-only decision is at `#/log/decisions/<uid>`. It loads Epic 11's `DecisionViewComponent` with a `DecisionOrigin`: back-link "Decision log", settled answers only, and any answer that is not `settled` leads home with banner 3. The back-link or the browser's Back returns to the log at the place Sam left it. This way back is what the 17.8 tests pin.
- On a settled-only origin the view shows no carried press: no failure notice, no "Try again", no progress line and no asking step.

## Cross-Story Dependencies

- The epic builds on Epic 10 (the log store, settled copies, presses, and the test-only kind and job), Epic 11 (the decision view, its read-only states and `ApprovePress`), Epic 4 (the guide frame; the log reports "log open") and Epic 16 (Settings and the minimum-days change).
- 17.8 pins the way back that 17.2 built (17.2 rewrote the scroll keeper). It is the fix-forward for the epic's red hosted check `ci-check/epic17-run-1`, and it must land before the release's fully green hosted run.
- Downstream: Epic 22 fills the pack-list slot, and Story 23.2 extends the print stylesheet. Epic 19 relies on "log open". The demo ends on a log entry "By Demo visitor" that opens read-only.
