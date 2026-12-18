# Epic 11 Context: Sam's decision list, the opened decision and the strip

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Epic 11 builds the screen half of build step 2a. Sam sees the open decisions on the home view, grouped by deadline in the API's order. Sam opens a decision to read its facts, options, recommended option, reason and assumption notes, and opens the rows behind its main number in place. Sam approves, with one guard (a native dialog) at a large amount, and sees progress, then a plain result whose moved figures are marked. Below the list, the "To do and watch" strip shows the jobs, the pack-first list and the storm warning, and a job can be confirmed in its own row. The epic owns the decision and strip components, `large-amount-step`, `figure-rows`, `assumption-note`, `progress-line` use and the changed-figure mark. It is built against the merged step 2a contract with fixtures, because Epic 10 builds the server side at the same time.

## Stories

- Story 11.1: Show the decision list on the home view
- Story 11.2: Open a decision to read its facts, options, reason and assumption notes
- Story 11.3: Open the rows behind a main number in place
- Story 11.4: Approve with a large-amount step, progress and a plain result
- Story 11.5: Show jobs, the pack-first list and the storm warning in "To do and watch"
- Story 11.6: Confirm a job in its row, with progress and its result

## Requirements & Constraints

- **Fixtures only.** Every state is rendered from fixtures generated from the contract's examples (`contract/decisions.json`, `contract/strip.json`, the `x-codeSamples` and response examples). Tests are tier 1 component tests and browser tests with the API answered from fixtures. The tests run on a throwaway stack (`ci/stack.sh`) or with the gallery config, never on the dev slot. Never write or stub server code for these calls. If an AC needs Epic 10's running server, escalate with `## Clarification Needed` naming the AC.
- **Footprint.** Epic 11 owns `web/src/**/decision*/**` and `web/src/**/strip/**`. These are allowed when no running epic owns them: the home-view slots and shared components in `web/src/app/shell/**` (edit additively only), the fixtures, `web/components/**`, `web/browser/**`, `web/tools/**`, `ci/install-tier/screen.sh`, `src/OcuDocket/Text/**` for screen words, and `ci/` checks. Report every edit outside the two owned globs.
  - **Never edit:** `contract/**`, `src/OcuDocket/Api/Decisions*`, `Api/Feeds*`, `Api/Humidity*`, `src/OcuDocket/Flow/**`, `src/OcuDocket/Store/**`, `web/src/**/feeds/**`, `data/**sample*`, `demo/**`, or Epic 4's KPI files.
- **The server says everything.** The screen never formats, compares, parses or adds a number, amount or date. It never sorts rows and never sets HTML from the API. Display text comes as served. The one exception is the shell's clock helper (`clock-time.ts`) for clock-time fields, such as a chased mark's time or a warning's "Starts" time. Fixed strings come from the generated catalogs, with no string outside them.
- **Budgets.**
  - The decision list is visible within 3 s.
  - A press shows a `progress-line` within 1 s, rewords once after 10 s ("Still working. This usually takes about 5 seconds.") and cannot be pressed twice.
  - Every wait over 1 s shows progress.
  - Text is at least 18 px (labels at least 16 px), targets are at least 44 px, contrast is WCAG 2.1 AA in light and dark.
  - At 1024×768, the as-of date, the count and the first decision row are visible without scrolling. With the guide on at step 1, the first decision ends between 696 and 747 px (must-ship) and between 561 and 612 px (full plan); with the guide hidden only "visible without scrolling" applies (AC amended 2026-12-06, UX-DR140).
- **The one failure notice, with "Try again".** "Try again" reloads what the notice stands for and never repeats an Approve or a Confirm. After a press with no answer, the notice adds the decision-log pointer ("The decision log shows whether your action was applied." and "Open the decision log").
- **The one refusal message** serves every refused press, Approve or Confirm.
- **Count and states.** A failed decision stays on the list with a "Failed" pill and still opens, but it is not counted. A settled decision is read-only from its stored copy. The read-only, chosen and failed states must live in `decision-detail` and `option-block`, so that Epic 17 reuses them unchanged.
- **Changes stopped.** No Approve and no Confirm show, and nothing stands in their place. Rows still open and read.
- **Partial-path test rows** (Epic 3 retrospective A-11). For each press, test a press with no answer, a timed-out press, a refused press and a press while changes are stopped. The screen never repeats a press.

## Technical Decisions

- **Angular.** Angular 22.3 with the CDK and no component kit. Components are hand-built and named as UX names them (`decision-count`, `deadline-group`, `decision-row`, `decision-detail`, `option-block`, `assumption-note`, `figure-rows`, `large-amount-step`, `todo-strip`, `job-row`, `warning-row`), with `ocu-` selectors and sizes in rem. Routes are hash routes, and a view's address carries only the decision's uid. Every control is native, with a visible focus ring. The options are one native radio group. `large-amount-step` is a native `<dialog>`.
- **Extend Epics 1, 4 and 5; never copy them.** Reuse the area-folder pattern and the generated routes and slots, `versioned-load`, the shell's refetch, `Frame` (the one status reader: as-of text, features, changes-stopped, state version, banner slot), `figure-link` (with its required `controls`), `in-place`, `progress-line`, `result-notice`, `failure-notice`, `status-pill`, `back-link`, `scroll-keeper` and `lint-screen.mjs`. `web/src/generated/` is never committed, and browser specs never import it.
- **Refetch.**
  - Only the shell refetches, in place, when the state version moves, without moving focus or scroll. No area refetches by itself, and nothing refetches while the dialog is open.
  - When an open decision has left the list, the home view opens with banner 3.
  - A feature missing from the status call's list is absent, never disabled.
- **Contract calls.**
  - Decisions: `listDecisions`, `getDecision`, `getDecisionRows` and `approveDecision`. The Approve request carries `{optionId, amountShown}`, where `amountShown` is a two-place decimal string or null.
  - Strip: `getStrip`, `getJobRows` and `confirmJob`.
  - Applied or failed is a 200 `PressAnswer` with `outcome` `applied` or `failed`, plus `sentence`, `effect`, `moved`, `remaining`, `logEntry` and `stateVersion`.
  - Refused is a 409 `not-open` or `changes-stopped`. No answer is a 503 `no-outcome` (it may still be applied).
  - A press has one server deadline, 45 s, which is at least 10 s under the gateway's 60 s timeout. Decide from it when the screen's "no answer" state starts. Never invent a second deadline without recording why under Design Notes.
- **The asks-first rule comes from the API.** The answer says "asks first" (setting `large-amount` = 10000.00), and the agree label is the API's. A leave-as-is option never asks.
- **Changed-figure mark.**
  - One screen-wide record holds the figures that Sam's own action moved (from `PressAnswer.moved`). It drives a highlight on `decision-count` and on the moved KPI tiles: a fill that fades over 2 s, and a "Changed" pill that stays until the next action or 10 s, whichever is later. Under reduced motion only the pill shows.
  - KPI tiles are reached through Epic 4's `KPI_CHANGED` injection token (`web/src/app/kpi/kpi-hooks.ts`, a root-provided signal of moved KPI ids). Epic 4's retrospective F-9 warns that the token is a single root value and that `AreaInfo` has no providers. Check the seam first, and escalate if setting it needs an edit to Epic 4's files.
  - The server half (the change item's own KPI read, Epic 4 retrospective A-6) is Epic 10's. Name it under Design Notes; never build it.
- **Guide frame events.** Report events through Epic 4's guide frame (`web/src/app/shell/frame.ts`): "decision open", "Approve pressed", "Approve applied" (with the title and the first figure before and after), "job rows opened", "Confirm pressed" (with whether the rows were open) and "Confirm applied". The "Next step" marker slot is Epic 11's; which uid it names is Epic 19's.
- **Live region.** Follow the shell's existing live-region pattern for `result-notice` and `progress-line`. Do not add a second one. There is an open owner item: text inserted into a `role=status` host that already holds it may not be announced.
- **Blocks the shape already holds.** Some blocks are rendered from fixtures now so that later steps add no file under `web/`: the week-by-week table (step 3, "order short parts"), the soft goods block on a warning (step `soft-goods`), and a share's two counts.

## UX & Interaction Patterns

- **Home view.** The order is: `result-notice` (if any), then `decision-count` ("{n} decisions" / "1 decision" / "No decisions" in display-lg, with the line "You decide everything. Nothing changes until you say so."), then the groups, then the strip below the list, never beside it.
  - "Today" always shows, with an orange clock. The other groups are hidden when empty.
  - The empty list's message differs between a local install and the online demo.
- **Decision row.** One native control, at least 44 px high, opened by Enter or Space. Line one holds the title, the short deadline and the money at risk; line two the recommended option's short form, which wraps and is never cut. A chevron sits centered across both lines. A row due today has a 4 px orange bar and an orange-ink date.
- **Opened decision.**
  - The back-link and the title show at once, then "Loading the decision…". Focus goes to the title, and Back restores the home view's scroll.
  - Each assumption note sits beside its line (in the 348 px note column) and next in DOM order.
  - The recommended option comes first and is preselected with a 2 px action border. Approve sits in the selected option. The leave-as-is option comes last unless it is recommended.
  - An effect reads before → after, announced as "from … to …".
- **In place.** `figure-rows` opens under its link and pushes the content down. Several can be open at once. It is a real table: the total row comes first, every row shows with no paging, and a "Left out" row comes last, outside the total. The page scrolls as one.
- **Dialog.** Focus moves into the dialog and returns to the button that opened it. A click outside does nothing, and nothing opens over it. "Go back" or Escape closes it with no call.
- **Results.**
  - After an Approve, the home view returns at the top with the notice above the count ("Done" or "Recorded"), the row gone, and the count updated without a reload.
  - After a Confirm, the notice shows in the row (or in the row's place if the job left the strip), with a "confirmed" pill in Confirm's place.
  - A notice is announced without taking focus and stays until the next action, a reset or a reload. It never leaves on a timer.
- **Warning row.**
  - It has no button and no chevron.
  - A recorded warning carries the "recorded" pill and never says "today", "tomorrow" or "now". A live warning shows above it.
  - With no live humid period, no placeholder shows.

## Cross-Story Dependencies

- **11.1** sets up the decision area, its home-view slot and the fixtures generated from the contract's examples that every later story uses. No contract-example fixture generator exists yet in `web/tools/`.
- **11.2** depends on 11.1 (opened from a row).
- **11.3's** `figure-rows` is used by 11.2 (the decision's rows link) and by 11.5 (job rows).
- **11.4** depends on 11.2 (Approve in `option-block`). It creates `large-amount-step`, the press and no-answer handling, and the changed-figure record that **11.6** reuses with no record of its own.
- **11.5** sets up the strip area and its slot. **11.6** depends on 11.5 and 11.4.
- **Other epics.**
  - Epic 10 (server, built in parallel) serves the real answers.
  - Epic 4 owns `kpi-tile` and the guide frame.
  - Epic 17 opens settled decisions through 11.2's read-only state.
  - Epic 19 adds guide files only, against the events and marker slots built here.
  - Step 3 and `soft-goods` add no file under `web/` because of the blocks rendered here.

## Rulings since compile

- 2026-12-06, orchestrator ruling U-102 (Story 11.3): the rows answer may carry an optional served `hideLabel` on `RowsLink` and `WeekTable` (the open link words; absent, the link keeps its closed words and changes only `aria-expanded`) and an optional `chasedAt` Instant on `Row` (shown through the shell clock helper after a catalog label; spine Conventions row "Rows clock-time field"). A share's two counts reuse `kpis.tile.counts`. `contract/decisions.json` is granted to Story 11.3 for these additive optional fields only.
- 2026-12-06: DW-337 routed to Story 11.4 (the opened decision must fit 320 px with no page scroll).
- 2026-12-06: DW-339 routed to Story 11.5 (figure-rows needs job-row inputs: row press opens, no own container, table under the action line).
- 2026-12-06: DW-345 routed to Story 11.6 (Confirm and Approve must exclude each other; the shared ChangedFigures epoch drops an in-flight answer).
