# Epic 6 Context: Task 2, the next-expiring-lot API

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Contest task 2 asks for a REST call that returns the next lot of a part to expire, skipping expired stock and lots too soon to ship. This epic fills OcuDocket's `lots/next-expiring` route, which Epic 2 declared as `not-built`. A signed-in caller gets the lot (quantity, expiry date, the product's inventory-row `uid`) or the reason no lot qualifies. The call runs as one copyable command. Task check 2 at guide step 6 makes the real call on screen, so a juror can watch it work and then run it themselves. Task 2 is a must-ship step 1 feature, and it is the one place where the screen may show an internal identifier.

## Stories

- Story 6.1: Answer the next-expiring-lot call with the lot or the reason none qualifies
- Story 6.2: Run the example call from task check 2 at guide step 6

## Requirements & Constraints

- The call takes a part (for example `PART004`), an optional as-of date and an optional minimum days, and every call needs a sign-in. The address alone in a browser gets the platform's bare 401. The same call with HTTP Basic and the install's account runs as one command.
- With no minimum days the call uses 21, the contest's rule, and never the install's setting. When the current setting differs, the answer also states it. The call accepts any as-of date and states the as-of date and minimum days it used.
- Every answer states the cutoff (as-of date plus minimum days) and lists each skipped lot with its expiry, quantity and reason (`expired`, `too-soon`, `empty`), as well as the counts. A lot expiring on the cutoff day is too soon. A lot of quantity 0 is never returned. With no qualifying lot, the answer has no lot and the API's own sentence with the counts.
- Bad input gets the one error shape `{code, message}` with `unknown-part` (404), `invalid-date` (400) or `invalid-minimum-days` (400). The call never returns an empty answer or a raw error.
- Reference answer: Candy Canes on 2026-12-11 with 21 days gives 10 units expiring in 2028. In the boundary example the cutoff is January 1, 2027, and three lots are too soon (PART004 with 70 units, PART007 with 2,900, PART011 with 410). Tests and README checks compare with `expected/`, never with figures copied into source.
- Task check 2's row reads "Matches the README" on a fresh install and after a reset. A task check compares only on the supplied dataset at the default as-of date.
- Story 6.2 writes its own README step under `docs/readme/` and never edits `README.md`. Story 6.1's file is already there. Public text uses US spelling and plain words, and quotes no product source.

## Technical Decisions

- **One implementation.** The answer comes from the engine's `next_expiring_lot`, and nothing works the figure again. Epic 6 consumes the engine, `contract/lots.json` and the `expected/` step 1 files unchanged. Other epics own them.
- **Contract mapping.** The engine's answer is mapped to the contract in one place in Epic 6's code, not in the engine: `tooSoon` becomes `too-soon`, `part` moves to the top level, and units become integers. A test checks real engine answers against the contract schema. The pack-first list (Epic 23) calls the same engine function later.
- **Areas and text.** `OcuDocket.Api.Lots` extends `OcuDocket.Api.Area`. Its plug-ins declare step `1`. Do not edit `release/steps`. The call's path, parameter names and field names come from `OcuDocket.Text.Calls`. Sentences and dates go through `OcuDocket.Text.Renderer` and `Formatter`, using the area's own catalog (`OcuDocket.Text.Lots`). The screen never formats or parses.
- **Crossings.** ObjectScript reaches Python only through `OcuDocket.Rules.Bridge`, and a float crossing it is an error. The router loads one `OcuDocket.Core.Context` per request, and the area takes its defaults from it.
- **Task check (Epic 4, now merged).** A row's mark comes from `OcuDocket.Api.Marks`, the one class that the Kpi, Lots and Humidity areas call. `GET /v1/lots/next-expiring/task-check` returns the shared `TaskCheck` shape. On screen, use the `task-check` folder's component, `taskCheckRoute` and `checkSummary`, and the guide frame's `Guide.report`.
- **Guide event detail (Epic 4 retro A-4, open).** Step 6 completes with the event `taskTwoAnswered`, and that event must carry a `CheckSummary` detail. Without it, the finish miscounts ("3 of 4 match the README") and the other-data variant never shows. State this in `guide/events.ts` before or within Story 6.2.
- **Guide file well-formedness (Epic 4 retro A-3).** Guide steps pass two silent filters: `isStep` for the four ways and `isStripStep` for the strip, switch and finish. A step that passes one and fails the other shows contest words with no switch. Make the step 6 file pass both, or rely on the planned check that every generated guide step is a well-formed strip step.
- **Sign-in and license units.** Token sign-in and HTTP Basic each took no license unit on a local install (measured). The check through the online demo's proxy is still open.
- **Tests.** Tier 1 tests run without an instance. Tier 2 tests run on an instance through `ci/stack.sh`, in classes `OcuDocket.Test.<Layer>.<Name>Test`. CI runs the README command against a fresh stack. Story 6.2 adds a stack browser test on the production build that the instance serves, with the real task 2, and drops `guide.spec.ts`'s stand-in for the lots check (Epic 4 retro A-6).

## UX & Interaction Patterns

- Guide step 6 is labeled "Next-expiring lot API". Its Next line is "Check task 2: next-expiring lot API." Once the check is open, the line reads "Run the example." with no button. The step is done when the example call has answered and the answer shows. The step comes from a `guide` file in the area's folder under `web/src/app/`, beside its routes file.
- Task check 2 shows these, in order:
  - the title "Task 2: Next-expiring lot API" and the contest line
  - the Candy Canes request line with the 21-day default
  - the call's address as code text in a sunken box, never a link, with "Copy the address", which reads "Copied" after copying
  - the muted 401 line
  - the "Run the example" primary button, which stays after the run
- Pressing the button shows "Calling the next-expiring-lot API…" within 1 second. The answer then shows in the API's own sentence, followed by the one row with its mark. "Show the full response" opens the raw JSON with the `uid` in place, and then reads "Hide the full response". A failed call shows the shell's failure notice, and the button stays.
- The demo variant shows the full command on three lines in a 112 px box, with the shared account from `sign-in.json`, "Copy the command" and its own line. It appears only if the proxy test finds that a license unit is held for no more than a moment. Otherwise the demo shows the local variant.
- With the guide hidden, task check 2, its way in and its step are gone, and an open check view closes. Use only the shell's shared components. Every string comes from the catalogs.

## Cross-Story Dependencies

- Story 6.1 is done. Story 6.2 builds on its working call and its README file.
- Epic 4 is merged, so Story 6.2 can start. Epic 4 supplies `Marks`, the task-check component and route, the guide frame, the strip and the collection of guide steps. Retro items A-3 and A-4 touch Epic 4's files. Make those changes before or within Story 6.2.
- If the demo's proxy test finds that an HTTP Basic call holds a license unit for more than a moment, Story 6.2's README step gives no shared-account command. It points to the demo's sign-in, and to the account the install prints for a local install.
