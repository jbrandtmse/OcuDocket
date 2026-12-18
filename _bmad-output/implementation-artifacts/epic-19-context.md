# Epic 19 Context: The guide's Part 1, the demo script

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Make the guide's Part 1, "Try a decision · about 2 minutes", the demo script a juror or demo visitor follows: open the decision the guide names, read its recommendation, approve it (agreeing to a large amount where asked), and open the decision log. The guide then goes on to the four task checks (Part 2) and ends with a finish that restates what was seen. The route must never stall: not on a used list, not when nothing is open, not across a reset with the browser open, and not on the demo's one-button sign-in. It is the release's main walkthrough: a newcomer finishes the whole guide in 5 minutes or less on a clean route, or 7 minutes or less starting on a used list. Stories 19.1 and 19.2 built the route and Story 19.3 proved the clean and used-list routes in a browser; Story 19.4 proves the rest: a reset with the browser open, nothing open, and the demo setting.

## Stories

- Story 19.1: Add Part 1's four steps and the item the guide names (done)
- Story 19.2: Go on to the four tasks when nothing is open, and finish with what was seen (done)
- Story 19.3: Test the whole guide route in a browser, clean and from a used list (done)
- Story 19.4: Test the route across a reset with a browser open, with nothing open, and on the demo setting

## Requirements & Constraints

- **Named item:** the first open (approvable or confirmable) and loaded item in the fixed configuration order `stop-buying`, `short-today`, `order-short-parts`, `move-suppliers`, `remove-expired-stock`, `chase-overdue-shipments`, `shipping-rule`. Settled, confirmed and failed items and the pack-first list are skipped; a kind not loaded is simply absent (for example `move-suppliers` belongs to build step `3`, so it is absent on a stack started with steps `1 2a`).
- **Steps complete from real state** in API answers (step events), never from pressing a guide control. Part 1 runs in order; Part 2 steps are independent. Done steps stay done until "Run again" or the end of the browser session; a reset clears nothing of the guide's.
- **The guide never acts:** "Open it" and step 4's label only open a view; steps 1 to 3 have no button and their labels are not controls.
- **"Next" line** is unchanged during the large-amount step, an action in progress, after a failure, refusal or no answer, and while changes are stopped. Otherwise, when the named item stops being open, the line and marker move to the next open item. After a fresh list the guide stays on its step and names "stop buying" again.
- **Nothing open:** demo shows "Everything has been decided." with the "List starts fresh" field; local install adds "The README says how to reset." The guide moves to Part 2 and Part 1 resumes from its step if an item opens again.
- **Finish:** the "what was seen" sentence comes from Part 1's recorded result; after a fresh list since the Approve or Confirm, "The list has started fresh since then." replaces the log sentence; the rules-not-AI statement shows once.
- **Figures:** quote the engine's figures as the screen shows them, never a hand-worked PRD figure (DW-447). Tests read expected figures from `expected/`.
- **Hidden guide:** no guide or contest wording shows, steps keep tracking, the route resumes from the same step.
- **Reset end to end (FR-34, Story 19.4):** after `reset.sh` nothing from before is left waiting in the product: issues, analyses and workflow records match the capture, every decision, job and warning is listed and ready as on a fresh install, the decision log is empty and the reset number has moved by one.
- **Route testing ("tested in full"):** clean, from a used list, across a restore with a browser open, with nothing open, and on the demo setting. Each route test records its duration (5-minute clean, 7-minute used-list targets; the rehearsal times it by hand). Browser tests use the real task numbers on the production build, no stand-ins.

## Technical Decisions

- **Guide files (AD-2):** one `guide.ts` per step in its screen area's folder (`decision-count`, `decisions`, `strip`, `log`), exporting a `GuideFile`; the areas generator collects them. Part 1's Fixed wording has its own catalog class. The guide reads only answers the screen already holds; no Part 1 file calls the API or touches browser storage.
- **Frame edits are closed:** Epic 19's only edits to merged files are 19.1's three (strip publishes `StripAnswer`, guide strip row wraps for DW-346, print hides the "Next step" pill for DW-492; ruling U-213: no behavior change) and 19.2's `confirm-applied`/`approve-applied` details (ruling U-218). Any other edit to an Epic 4, 11 or 17 file is a new owner item.
- **State:** guide progress and recorded results in `sessionStorage`, the hidden flag in `localStorage`, nothing on the server. The shell's `Frame` is the only reader of the status call and never refetches while the large-amount dialog is open.
- **Reset (AD-12, DW-45 / U-22):** a restore ends the old tokens. On the demo the tab stays signed in; on a local install the sign-in shows first, then the same view loads with banner 2.
- **Browser tests (AD-22):** Playwright, Chromium, 1024×768, production build served by the instance, starting from a restore. Start guide-route stacks with `--env 'OCUDOCKET_STEPS=1 2a'`; never edit `release/steps`.
- **CI wiring:** Epic 19's four stack specs run in `ci/install-tier/settings.sh` (`--settings`) after the settings specs, and `install-tier-cli.test.sh` pins their order (DW-648, resolved by 19.3). Nothing checks that a new stack spec is wired (DW-665), so wire 19.4's reset, nothing-open and demo specs by hand. No 19.x story may change a CI time limit (owner ruling; DW-663 goes to Epic 33).
- **Shared helper:** 19.3 added `web/browser/guide-route.ts` (API read as the account, `reset.sh` runner, fresh list, `expected/` figures, hidden-guide scan, Part 2 checks, finish, route clock). In 19.4, use it for the new reset specs, move `guide-part1-nothing-open.spec.ts` off its copied helpers (DW-654), and give `guide-part1.spec.ts` its own reset at start instead of relying on tier order (DW-660).
- **Story 19.4 ledger:** after `reset.sh`, settled, failed or withdrawn items and the recorded storm warning are listed again with their capture-time issue (DW-422); the strip stays unchanged across a failed weather attempt in a cut-network browser case with steps 1 and 2a on (DW-415).

## UX & Interaction Patterns

- Step labels, "Next" wordings and finish variants are Fixed wording, as each story's criteria give them.
- The "Next step" marker is a guide-tone pill before the named item's title on its home-view row, shown only while one of steps 1 to 3 is current and the guide is on; never inside an open view, never in print.
- On a reset with the browser open, the restart shows the failure notice with "Try again", then banner 2 "The list has started fresh. Earlier decisions and the decision log are cleared." once, gone at the next change.
- On the demo, "Enter the demo" leads to a header reading "List starts fresh" over "Not due"; after the Approve it shows the reset time, and the log entry reads "By Demo visitor. Channel: Sam's screen."

## Cross-Story Dependencies

- Builds on Epics 12 to 17 (kinds, jobs, shipping rule, pack-first list, Settings, log), Epic 4's guide frame and Part 2, Epic 11's decision list, strip and marker slot, and Epic 17's log-open event.
- Story 19.4 consumes 19.1 to 19.3: the named-item picker, the guide files, the nothing-open lines, the finish from recorded results, the route specs and the shared route helper. It also needs the demo setting (Epic 1) and `reset.sh`.
- Downstream: Epic 30's release, README and rehearsal open after Epic 19 merges.
