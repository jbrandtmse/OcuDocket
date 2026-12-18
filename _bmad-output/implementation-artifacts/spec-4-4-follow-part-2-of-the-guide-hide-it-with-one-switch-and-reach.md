---
title: 'Story 4.4: Follow Part 2 of the guide, hide it with one switch, and reach the finish'
type: 'feature'
created: '2026-12-04'
status: 'done'
baseline_revision: '6e0038b0315551dbb959058ce8bcf7578307b047'
baseline_commit: '7cfda44d599daa97da5e4e21b3dcaec82c049195'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred:
  - summary: >-
      A Part 1 step whose lower Part 1 step is only waiting (its live hook says nothing is open) becomes the current step, but an
      event for it is ignored until the waiting step is done.
    evidence: |-
      applyEvent requires every present lower Part 1 step to be done (the matrix row "Part 1 order"), while currentStep skips waiting
      steps. No Part 1 guide file with a waiting hook exists yet; Epic 19's named-item lines and "nothing open" are the first.
    location: >-
      web/src/app/guide/progress.ts:applyEvent
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** The four ways and the task checks exist (Story 4.3), but nothing reads the guide files as a route. There is no guide strip, no Guide switch, no way for a view to report a step event and no finish. `Frame.guideOn()` is always true, and a task check that is open when the guide turns off stays open with contest words on it (DW-146). Epics 5 to 8, 11, 17 and 19 have nothing to plug their steps and events into.

**Approach:** Build the guide in `web/src/app/guide/`:
- a `Guide` service that keeps the hidden flag in `localStorage` and the done steps with their records in `sessionStorage`, and takes step events from views;
- the strip (`ocu-guide-strip`) and the header switch (`ocu-guide-switch`), placed in the frame through `FRAME_PARTS`;
- the guide-file shape extended with the "Next" line, the event, an optional live hook and an optional finish line.

`ocu-task-check` reports "task check loaded". Turning the guide off closes an open guide-only view. Proof:
- Vitest, with test-only guide files and a test-only view;
- a gallery Chromium spec on a `?guide` harness, which also takes the 1024 by 768 measurements;
- a Playwright spec that drives the same harness against a throwaway stack's real API.

## Boundaries & Constraints

**Always:**
- A step is done only by an event a view reports from real API state, never by a guide control. The guide keeps nothing on the server and calls no API.
- `Frame.guideOn()` stays the one guide-on state that every part reads. The `Guide` service writes it, and so does the harness's `ocuGuide(on)`.
- Every string comes from the generated catalog strings or from the API. The as-of date in the introduction line is `Frame.asOfText()`, never a literal. A clock time goes through `formatInstant` (`clock-time.ts`). Non-ASCII is written as escapes (`·` is `·`).
- Absence rule (AD-14): a step is present only when it is well formed and its area's feature is listed. With no step present there is no strip, no switch and no empty landmark. A part with no present step is absent, label included.
- The strip, the switch and their states follow DESIGN `guide-strip`, `guide-step`, `guide-strip-finish` and the `app-header` switch tokens. Colors come only from `--color-*` tokens with dark twins, and sizes are in rem or tokens. Controls are native, at least 44 px, with the focus ring. `npm run lint` passes.
- Views reuse the shell's components (`ocu-button-primary`, `ocu-button-secondary`, `ocu-status-pill`, `ocu-icon`). Nothing is copied (Rule 2).
- Browser tests on a stack run on a throwaway `ci/stack.sh` stack, never on slot C. They make the state they assert on and put it back, also after a failure. A test names a state, never a sentence, unless the wording is marked **Fixed** (AD-22).
- No test depends on the current set of area folders.

**Never:**
- No edit to `contract/**`, `web/src/**/guide/part1*` or any other contended path. No API change, no server state for the guide.
- No Part 1 guide file, no named-item order, no "Next step" marker, no Part 1 wording beyond the part's label (Epics 11 and 19). No real task area and no contest name (Epics 5 to 8).
- No file named `guide.ts`, `routes.ts` or `area.ts` directly in `web/src/app/guide/`: the areas generator would treat the folder as an area. No edit to `web/tools/gen-areas.mjs` or `ci/seams.txt`.
- The guide never approves, confirms, agrees, changes a selection or moves the reader. The one exception is closing a guide-only view when the guide turns off. No test-only code reaches `web/dist/`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| First load | A signed-in tab, no stored flag, present steps | The guide is on. Header: "Guide", a track with the knob at the right, "On". Under the banner, `section.guide` (region "Guide") holds the strip: the intro line with `asOfText` in `{date}`, then row one: "Guide", "About 5 minutes" (muted), a line-strong rule, "Next:" (muted) and the current step's line (body-strong, one line within 25.5rem), "Open it" (primary) when the current step has `opens`, and "Hide guide" (secondary) at the far right. Then each present part: its label (label type, muted) over an `ol` of `guide-step`s. | none |
| Sign-in | No token | Only `ocu-sign-in` shows: no strip and no switch | none |
| No step present | No well-formed step with a listed feature, or no status answer yet | No `section.guide` and no switch. Ways and entries behave as in 4.3. | none |
| Step states | Some steps done | Current = the first present step by number that is neither done nor waiting. It gets `aria-current="step"`, the action disc with its number and body-strong words. Done: a success-soft disc with a success-ink ring and a check. Upcoming: a line-strong ring, muted. Each step carries its state as visually hidden words. A label with `opens` is a native `<a routerLink>` (action-ink, underlined, 44 px target). A label without `opens` is plain text. | none |
| Part 1 order | An event for Part 1 step n (1 to 4) | It completes only while every present lower Part 1 step is done. One event is applied to the steps in number order, so one event can complete steps 1 and 2 together. | the event is ignored for that step |
| Part 2 | An event for a Part 2 step (5 to 8) | It completes in any order, before Part 1 too | none |
| Event | `Guide.report(event, detail?)`, guide on or hidden | Every present, not yet done step whose `event` names it is marked done. Its record is `{detail, resetNumber}` (the status's reset number at that moment), written to `sessionStorage`. A step that is already done keeps its first record. | storage that throws: the progress stays in memory |
| Task check loaded | `ocu-task-check` gets an answer | It reports `taskCheckLoaded(check.task)` with `checkSummary(check)`: `{compared, matches}`, where `matches` means compared with no row marked `differs` | a failed load reports nothing |
| Open it | Pressed | `router.navigateByUrl(opens)` only. No button while the router is already on `opens`. | none |
| Live hook | A step's `live()` signal gives `{next}` or `{waiting}` | `next` replaces that step's line while it is current. A `waiting` step is skipped for "current". When a waiting step stands before the current one, the first such step's `waiting` line stands in for the "Next" line, and the button stays the current step's. A line with `startsFresh` on the demo adds the label "List starts fresh" and `formatInstant(startsFreshAt, 'time')`, or "Not due". | an unknown key renders nothing |
| Switch | The header switch or "Hide guide" is pressed | Both set `Frame.guideOn`. Off: the header reads "Guide", a line-strong track with the knob at the left, "Off". `role="switch"` with `aria-checked`. The strip, `section.guide`, the four ways and their heading go. KPI tiles, entries and the demo line stay. The flag is kept in `localStorage` and survives a reload. Steps keep tracking. After "Hide guide", focus goes to the header switch. | storage that throws: on by default |
| Off with a check open (DW-146) | `guideOn` turns false while the route data holds `guideOnly` | The home view opens through `ScrollKeeper.toHome()`, with no banner. No contest wording stays on screen. | none |
| Finish | At least one step present, and every present step done or waiting | `guide-strip-finish` replaces the intro, the "Next" line and both parts. Row one: "Guide", a success pill with a check, "Done", then "Run again" and "Hide guide". `{spacing.8}` below, one body paragraph made of: the finish lines of the done steps (`finish(record, {resetNumber})`, by step number), or "No decision was open to try on this visit. You checked the four tasks." when there are none; then the task-checks line; then "Every recommendation here comes from stated rules, with no AI model."; then "There is more under "Other views", below the decision list." | none |
| Task-checks line | The records of the present steps with `task` | When every record has `compared: false`: "Task checks: {total} seen. This data has no README answers." Otherwise: "Task checks: {n} of {total} match the README.", where n counts the records with `compared` and `matches`. `total` is the number of present task steps. No line when there is none. | a record with no detail counts as no match |
| Run again | Pressed | The progress key is cleared, with no API call and no data change. The strip is back at the first step, and focus goes to the strip's band. The hidden flag stays. | none |
| Reset | The status shows a new reset number | Nothing of the guide's is cleared | none |

</intent-contract>

## Code Map

**Guide seam left by 4.3 (extend):**
- `web/src/app/guide/steps.ts`:
  - `GuideFile {number, label, opens, task?}`, with the `GUIDE_STEPS` token (the generated `guideSteps`).
  - `taskSteps` and its `isStep`, which requires `opens` and `task`. Keep `taskSteps`' behavior when `opens` becomes optional.
- `web/src/app/shell/area.ts:63-67,108-110` -- `GuideStep {id, [field]}`, `AreaGuideStep`, `guideOf`. One guide file exports one step. The generator is unchanged.
- `web/src/app/shell/frame.ts:65-66`:
  - `guideOn = signal(true)`, the seam to drive.
  - `asOfText`, `features`, `demo`, `startsFreshAt`.
  - `FRAME_PARTS {guideSwitch?, guideStrip?}` (lines 17-22), whose default factory gives `{}`.
- `web/src/app/shell/root.component.html:16-18` -- `@if (guideStrip)` wraps the strip in `<section class="guide" aria-label=shell.frame.guide>`.
- `app-header.component.html:12-15` -- `@if (guideSwitch)` puts the switch and a divider before the demo line.
- The 1.8 stand-ins `shell/gallery/frame/guide-parts.component.ts` and `components/frame.spec.ts` keep working while `guidePresent` defaults to true.
- `web/src/app/shell/app.config.ts` -- The production providers. This story adds the guide parts.
- `web/src/app/shell/session.ts`:
  - `status()?.data?.resetNumber`. `SESSION_KEY` is the only key it clears.
  - Its doc line 64 claims "Only the shell reads sessionStorage".
- `web/src/app/shell/scroll-keeper.ts:70` -- `toHome()`, the home link's way home, at the top.
- `web/src/app/shell/clock-time.ts:24` -- `formatInstant(instant, 'time')`.
- `text.pipe.ts` -- `ocuText` and `fill`; a `{name}` is filled from the parameters.
- `button-primary.component.ts`, `button-secondary.component.ts` -- `(press)` and the projected label.
- `status-pill.component.ts` -- `tone="success"` with `check`.
- `icon.component.ts` -- `check`.

**Task check (4.3; extend):**
- `web/src/app/task-check/task-check.component.ts` -- `versionedLoad` gives `state` and `value`. The report hooks in on `ready`.
- `task-check-route.ts` -- `taskCheckRoute` appends `guideShown`. It also gets `data.guideOnly`. `withHome` keeps the route's `data` (`app.routes.ts:25`).
- `web/src/app/task-check/gallery/task-harness.ts:23-45`:
  - `TASKS`: 901 and 902 (`kpis`), lots (`lots/next-expiring`) and humidity (`humidity`), with test routes made by `taskCheckRoute` and test steps.
  - Export these for the guide harness, rather than copying them.
- `web/components/task-check.spec.ts` -- The stub answers in every mark state, `ocuGuide`, and the contest-word scan of 4.3. `web/components/stub.ts`:
  - `stubInstance` and `AS_OF_TEXT`;
  - `sign-in.json` is `demo: false` at line 53, and a later `page.route` overrides it;
  - `box`, `contrastOf` and `watchProblems`.
- `web/browser/stack.ts` -- `session`, `readSteps`, `writeSteps`, `restoreSteps`, `fixturePresent`, `loadFixture`, `unloadFixture` and `signIn`. `web/browser/task-check.spec.ts` shows how to forward the API to the stack.
- `ci/install-tier/screen.sh:228-247` -- The task-check stack block, the pattern for the new block.
- `ci/tests/web.test.sh:199-204` -- "Harness stays out".

**Catalogs:**
- `src/OcuDocket/Text/Checks.cls` -- The pattern for a catalog: Prefix, Step and the `Entries` XData.
- `ci/catalogs.py`:
  - A key is exactly three kebab segments.
  - "AI" needs `{"text": ..., "allow": ["AI"]}`.
  - Banned words: no "!" and no clock time.

**Look references:**
- `_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/DESIGN.md`:
  - lines 129-185: the `app-header` switch tokens, `guide-strip`, `guide-strip-finish` and `guide-step`;
  - lines 744-835: the budget and the measured heights;
  - lines 885-898: the parts.
- `mockups/key-home.html` §1 and §7, and `key-task-checks.html` §6 (the finish). `mockups/STYLESHEET.md:150-240` gives the markup: the switch is `role="switch"` with "On" or "Off", and the current step carries `aria-current="step"`. Do not build the pinned line or the step count (STYLESHEET.md:7-27).

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Text/Guide.cls` (new) -- Catalog `guide`, Step `1`, with these keys:
  - `guide.strip.intro` "You are Sam, a warehouse manager, on the morning of {date}. These are the decisions your data needs from you.";
  - `guide.strip.time` "About 5 minutes";
  - `guide.strip.next` "Next:";
  - `guide.strip.open` "Open it";
  - `guide.strip.hide` "Hide guide";
  - `guide.part.try` "Try a decision · about 2 minutes";
  - `guide.part.tasks` "Check the four tasks · about 3 minutes";
  - `guide.state.done` "Done", `guide.state.current` "Current", `guide.state.upcoming` "Upcoming";
  - `guide.switch.on` "On", `guide.switch.off` "Off";
  - `guide.finish.again` "Run again";
  - `guide.finish.part-two` "No decision was open to try on this visit. You checked the four tasks.";
  - `guide.finish.checks` "Task checks: {n} of {total} match the README.";
  - `guide.finish.other-data` "Task checks: {total} seen. This data has no README answers.";
  - `guide.finish.rules` with "allow": ["AI"]: "Every recommendation here comes from stated rules, with no AI model.";
  - `guide.finish.more` "There is more under \"Other views\", below the decision list.".
  - The tag reuses `shell.frame.guide`. -- AD-2 (one catalog per area), AD-15.
- `web/src/app/guide/steps.ts` -- Extend `GuideFile`:
  - `next: StringKey`;
  - `event: string | readonly string[]`;
  - `opens?: string` (now optional);
  - `live?: () => Signal<GuideLive | null>`;
  - `finish?: (record: GuideRecord, now: {resetNumber: number | null}) => readonly GuideLine[]`.
  - Add the types:
    - `GuideLine {key: StringKey; params?; startsFresh?: boolean}`;
    - `GuideLive {next?: GuideLine; waiting?: GuideLine}`;
    - `GuideDetail` (a flat JSON record);
    - `GuideRecord {detail: GuideDetail | null; resetNumber: number | null}`.
  - Add `stripSteps(steps, features)`: the well-formed steps (integer `number` from 1 to 8, label and next keys in `strings`, a non-empty `event`, non-empty `opens` when set, a non-empty `id`) with a listed feature, by number, then id.
  - Add `partOf(n)`: 1 for 1 to 4, else 2.
  - `taskSteps` keeps its rule (it still requires `opens` and `task`). -- The 4.3 seam (Rule 2).
- `web/src/app/guide/events.ts` (new) -- `GUIDE_EVENT`:
  - `decisionOpen`, `approvePressed`, `approveApplied`, `confirmPressed`, `confirmApplied`, `jobRowsOpen`, `logOpen` and `taskTwoAnswered`, each a kebab-case string;
  - `taskCheckLoaded(task: number)`, which gives `task-check-loaded-<task>`.
  - The doc comment states the detail an applied action sends: `title`, `figure`, `before` and `after` as the API's display texts. -- The names later epics send. A guide file may name any string.
- `web/src/app/guide/progress.ts` (new; pure functions) -- `applyEvent(steps, done, event, record)` with the Part 1 order rule; `currentStep`; `isFinished`; `finishLines(steps, done, resetNumber)`; `checksLine(steps, done)`. -- Everything the matrix rows "Step states" to "Task-checks line" say, with no Angular in it.
- `web/src/app/guide/guide-state.ts` (new; `@Injectable({providedIn: 'root'}) Guide`):
  - At construction it reads `localStorage['ocudocket.guide.hidden']` into `Frame.guideOn` and the progress from `sessionStorage['ocudocket.guide.progress']`, and calls each step's `live` once in its injection context.
  - It exposes `steps`, `present`, `current`, `finished`, `nextLine`, `done` and `report(event, detail?)`, plus `setOn(on)` and `runAgain()`.
  - An effect writes `Frame.guidePresent` (present steps exist) and writes the flag to storage whenever `Frame.guideOn` changes.
  - When `guideOn` turns false and the deepest activated route's data holds `guideOnly`, it calls `ScrollKeeper.toHome()` (DW-146).
  - Every storage call is in a try/catch.
- `web/src/app/guide/guide-strip.component.ts/.html/.css` (new; `ocu-guide-strip`, OnPush) -- The strip and the finish, as in the matrix, on the DESIGN tokens. The band is sunken with a line below; its content is at most `content-max` wide with the gutter. Its wrapper takes `tabindex="-1"` for the focus after "Run again". The "Next" words have a max width of 25.5rem and margins of 0.6875rem. Discs are 1.625rem.
- `web/src/app/guide/guide-switch.component.ts/.html/.css` (new; `ocu-guide-switch`) -- `<button type="button" role="switch" [attr.aria-checked]>` holding "Guide" (body-strong), a track of 3.25rem by 1.875rem (rounded full) with a 1.5rem knob, and the state word (muted). It is at least `touch-min` high and toggles `Frame.guideOn`.
- `web/src/app/guide/provide-guide.ts` (new) -- `provideGuide()` gives `FRAME_PARTS` (switch and strip) and `provideAppInitializer(() => { inject(Guide); })`.
- `web/src/app/shell/app.config.ts` -- Add `provideGuide()`.
- `web/src/app/shell/frame.ts` -- Add `readonly guidePresent = signal(true)` ("false while the guide has no step to show; the guide's service sets it").
- `root.component.html` -- Render the guide section only while `guideStrip && frame.guidePresent() && frame.guideOn()`.
- `app-header.component.html` -- Render the switch only while `guidePresent()`.
- `session.ts` -- Change line 64's claim to say that only the shell reads its own key. -- Shell seams for the absence rule.
- `web/src/app/task-check/task-check-route.ts` -- `taskCheckRoute` also sets `data: {...route.data, guideOnly: true}`.
- `web/src/app/task-check/check-summary.ts` (new) -- `checkSummary(check)`.
- `task-check.component.ts` -- On every `ready` answer it calls `inject(Guide).report(taskCheckLoaded(check.task), checkSummary(check))`. -- Step events of the four tasks, and DW-146.
- `web/src/app/guide/guide.spec.ts` (new; Vitest, TestBed, a writable `Frame`, a stubbed `Session.status`, storage stubs that work or throw) -- Cover every matrix row with test-only guide files:
  - the Part 1 order and the double completion;
  - the Part 2 any order;
  - a `live` hook that gives `next` and `waiting`, and the `startsFresh` field on the demo and off it;
  - a test-only view component that reports through `Guide` with no change to guide files (the AC's tier 1 proof);
  - a test-only guide file whose `finish` renders a line from `detail` and `resetNumber`;
  - the checks line: all match, one differs, `changed` counted as a match, other data;
  - the switch from both controls, with `aria-checked` and the words;
  - the storage keys: a reload keeps both, and a reset number change clears nothing;
  - "Run again";
  - DW-146 closing an open `guideOnly` route, and not closing other routes;
  - the absence rows.
  - Texts are compared with `strings[...]` (AD-22).
- `web/src/app/task-check/task-check.spec.ts`, `web/src/app/shell/frame.spec.ts` -- Add:
  - the report on load with its summary, and none on failure;
  - `data.guideOnly` on `taskCheckRoute`;
  - root and header leave no guide section and no switch while `guidePresent` or `guideOn` is false. If the hook list at `frame.spec.ts:848` is exhaustive, add `guidePresent` to it.
- `web/src/app/task-check/gallery/task-harness.ts` -- Export `TEST_TASKS`, `testTaskRoutes` and `testTaskSteps`. The steps gain `next` (existing keys of 34 to 45 characters) and `event: taskCheckLoaded(task)`. 4.3's harness behavior is unchanged.
- `web/src/app/guide/gallery/guide-harness.ts` + `zz-guide-view.component.ts` (test-only; selectors `ocu-guide-harness-*` and `ocu-zz-guide-view`) -- The real `RootComponent` with `provideGuide()`, in this setup:
  - `HOME_SLOTS`: the real `kpi`, `task-check` and `other-views` slots;
  - `VIEW_ENTRIES`: a new-tab entry in the Dashboards place;
  - `GUIDE_STEPS`: four test Part 1 steps (feature `status`):
    - step 1 on `decisionOpen`, `jobRowsOpen` or `confirmPressed`, with a two-line next line (an existing key of about 70 characters);
    - step 2 on `approvePressed` or `confirmPressed`;
    - step 3 on `approveApplied`, whose `finish` fills an existing key's placeholder from `detail.title` and adds lines so that the finish paragraph takes four lines at 1024;
    - step 4 on `logOpen`, with `opens: '/zz-guide/log'`;
  - plus the exported test task steps 5 to 8;
  - routes: `zz-guide` (one button per `GUIDE_EVENT`, `data-probe="report-<event>"`, an existing key as its text, sending a fixed detail), `zz-guide/log` (reports `logOpen` on init), and the test task routes.
  - `window.ocuGuide(on)` and `window.ocuPlaced()`.
  - `web/src/app/shell/gallery/main.ts` adds `?guide`.
- `ci/tests/web.test.sh` -- The "Harness stays out" pattern also refuses `ocu-guide-harness`, `ocu-zz-guide-view` and `zz-guide`.
- `web/components/guide.spec.ts` (new; gallery, Chromium, 1024 by 768, light and dark):
  - Stub answers. Reuse 4.3's task-check answers and 4.2's KPI answer, moving them into a shared module under `web/components/` if they are inline (Rule 2).
  - Checks:
    - The look against the DESIGN tokens, the region landmark, the order of row one, and "Open it" only at steps with `opens`.
    - The step states, with discs and hidden words.
    - Part 1 order, through the test view.
    - Part 2 steps done by opening each check (its `opens` link and its button).
    - Heights: 271 at step 1. 245 ± 1 with a Part 2 step current (Part 1 done). Each Part 2 "Next" line one line high. The finish 185 ± 1 with a four-line paragraph. The Part 2-only finish height is recorded.
    - The as-of readout inside the 768 viewport with the strip at 271 and at 245.
    - The switch on and off from both controls: the header shows "Guide" with the off word. `localStorage` survives a reload. Progress survives a reload.
    - Hidden: no `section.guide`, no ways heading, and a check address gives home with banner 3. With `demo: true`, the KPI tiles with "Definition", the Dashboards stand-in and the demo line stay.
    - DW-146: with a check open, the switch off gives the home view.
    - The contest-word scan, case-insensitive for "task", "readme" and "contest", plus the four contest names. It is red with the guide on and a check open (falsifiable) and empty after turning off.
    - "Run again" changes no answer (the stub records no non-GET call).
    - No strip on the sign-in. Keyboard alone reaches the switch, the steps, "Open it" and "Hide guide".
    - AA contrast, 44 px targets, and no console error.
- `web/browser/guide.spec.ts` (new; Chromium; skipped unless `OCD_SCREEN_STACK` is set) -- 4.3's pattern: `serveDist` of `dist-gallery`, with `/ocudocket/api/**` and `sign-in.json` forwarded to the stack, and the `stack.ts` helpers.
  - `beforeAll` records the steps and the fixture's presence, then sets steps "0 1" and loads the fixture. `afterAll` puts both back and reads them back.
  - Tests:
    1. Sign in through the real form on `?guide`. The intro line equals `guide.strip.intro` filled with the page's own status answer's `asOfText`.
    2. Press "Open it" on the 901 step, then the 902 label. Each step reads done once the page's own `GET /v1/kpis/task-checks` answer is in. Drive Part 1 through the test view. The finish's checks line equals the template filled from those served marks (n = the tasks with no `differs` row, total = the present task steps).
    3. With the 902 check open, the header switch gives the home view, with no strip and none of the scan words. A reload keeps it off. On again, the finish shows. "Run again" leaves the status `stateVersion` unchanged.
  - No page error. -- The Integration AC.
- `ci/install-tier/screen.sh` -- After the task-check block, reuse its gallery build and run `browser/guide.spec.ts` the same way: pass only on rc 0, the file named and no "skipped". Scrub the password and update the header.

**Acceptance Criteria:**
- Given the guide harness on a throwaway stack with the KPI fixture loaded, when the reader opens the 901 and 902 checks from the strip and does the test Part 1 steps, then each step reads done from the page's own API answers, and the finish counts the matching checks from the served marks. The intro line carries the stack's `asOfText`. (`web/browser/guide.spec.ts`; the Integration AC.)
- Given a fresh browser with present steps, when the home view loads after sign-in, then the guide is on and the strip shows the intro, row one, the present parts with their states in words and "Open it" only at steps that open a view. The sign-in shows no guide. (gallery, Vitest)
- Given a test-only view and a test-only guide file, when the view reports the file's event through `Guide.report`, then that step is done and its record is kept for the session, with no edit to any Epic 4 file. Part 1 completes in order, and Part 2 in any order. (Vitest)
- Given the guide turned off with the header switch or "Hide guide", when the screen updates, then both show one state ("Guide" with "Off"), kept in `localStorage`. The strip, the ways and any open task check are gone (DW-146), and the page holds none of the scan words. KPI tiles, entries and the demo line stay, and steps keep tracking. (gallery, Vitest, stack spec)
- Given every present step done or waiting, when the strip updates, then the finish shows row one and the paragraph in order, with the finish lines of the guide files. "Run again" clears progress only. (Vitest, gallery, stack spec)
- Given a 1024 by 768 window, when the gallery spec measures the strip, then it is 245 px with a Part 2 step current and 185 px in the finish, each Part 2 "Next" line stays on one line, and the as-of date is visible without scrolling. (gallery)

### Review Findings

Code review 2026-12-04 (full tier: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 35 raw rows, 17 entries kept, 14 rejected). Each kept entry: severity, fix-risk, footprint in-story, spec clear.

- [x] [Review][Patch] (med, fix-risk low: the rule changes only while a Part 1 step waits, which no guide file does yet) DW-152: a Part 1 step after a waiting Part 1 step became current while its event was ignored. Part 1 now waits as a whole behind its first waiting step, so the current step goes to Part 2, as EXPERIENCE "Other states of the Next line" says for nothing open [web/src/app/guide/progress.ts:30]
- [x] [Review][Patch] (med, fix-risk low: one path added to a test filter) The stack spec counted the token refresh (`POST /ocudocket/api/refresh`, after the 60 s access token) as a write, a false red for any test past 60 s [web/browser/guide.spec.ts:145]
- [x] [Review][Patch] (med, fix-risk low: test code only) The stack spec stubbed the lots and humidity checks whatever the stack answers, so it would hide the real answers once Epics 6 and 7 serve them; it now forwards them and stubs only a 501 [web/browser/guide.spec.ts:112]
- [x] [Review][Patch] (med, fix-risk low: test only) The test of "`live` is called in an injection context" could not fail: the hook's line was never read [web/src/app/guide/guide.spec.ts:470]
- [x] [Review][Patch] (med, fix-risk low: test only) The gallery reload test reloaded before the page had applied the moved reset number; it now waits for the restore banner [web/components/guide.spec.ts:485]
- [x] [Review][Patch] (low) The stack spec read a Part 2 step by its place in the fixed task list, not among the present steps [web/browser/guide.spec.ts:211]
- [x] [Review][Patch] (low) Assertions that cannot fail: the stub's `stateVersion` that nothing writes (two gallery tests), a filled template compared with '', and `one()` compared with null [web/components/guide.spec.ts:570]
- [x] [Review][Patch] (low) The switch's name changed with its state ("Guide On"); the state word is now hidden from the name, and `aria-checked` carries the state [web/src/app/guide/guide-switch.component.html:4]
- [x] [Review][Patch] (low) The step lists lose their list role in Safari with `list-style: none`; they carry `role="list"` [web/src/app/guide/guide-strip.component.html:27]
- [x] [Review][Patch] (low) The task harness starts the guide's service only when a check first renders; its doc comment now says so [web/src/app/task-check/gallery/task-harness.ts:78]
- [x] [Review][Patch] (low) Dead test code: the unused `setGuide` helper and `Signal` import [web/components/guide.spec.ts:136]
- [x] [Review][Patch] (low) The gallery spec wrote the as-of text as a literal instead of the stub's `AS_OF_TEXT` [web/components/guide.spec.ts:160]
- [x] [Review][Patch] (low) `TaskStep` claimed `next` and `event`, which `taskSteps` never checks [web/src/app/guide/steps.ts:54]
- [x] [Review][Patch] (low) The "List starts fresh" label in the "Next" line was muted and regular, where DESIGN gives the line's own style [web/src/app/guide/guide-strip.component.css:56]
- [x] [Review][Patch] (low) The screen lint let any `.ts` in the guide folder use both storages for any key; only `guide-state.ts` (and the guide's spec, for sessionStorage) may now [web/tools/lint-screen.mjs:193]
- [x] [Review][Patch] (low) AC 6: the one-line check of the Part 2 "Next" lines had never been seen red; mutation recorded under Verification [web/components/guide.spec.ts:327]
- [x] [Review][Patch] (low) AC 2: the sign-in, first-load and state-word clauses had no recorded mutation; three recorded under Verification [web/src/app/guide/guide.spec.ts:846]

Rejected:
- false: the strip's first row overflows sideways under 1024 px. Measured on the gallery build at 1024, 800, 700, 600 and 500 px, at steps 1, 4 and 5: the row's scroll width equals its width and the page has no horizontal scroll.
- false: the introduction can read "on the morning of ." with no date. Steps are present only once a status answer lists features, and every answer carries `asOfText` (AD-14).
- false: the stack spec's expected checks line uses a later answer than the guide's first record. The spec writes nothing and a local install does not restore by itself, so a task's answers within a run are the same.
- low, spec-bound: the checks line counts unopened task steps in `total`, and the finish says the Part 2 sentence when no done step has a finish line. The matrix rows "Task-checks line" and "Finish" say exactly that.
- low, theoretical: a `live` hook that returns no function or throws when read, a `finish` that returns a hole, two guide files with one id, an `opens` without its leading slash. Guide files are the build's own typed files; each guard adds a branch.
- low: the guide turning off while a navigation to a check is still in flight leaves the check open. It needs a press inside a pending navigation, and the fix adds a branch that reverses the pinned "when it was off already" case.
- low: `afterAll` unloads the fixture when `fixturePresent()` threw. Adjudicated at implement (a throwaway stack); the fix adds a guard.
- low, maybe-false: a reload during a forwarded status call could reject the route handler. Chromium's fulfill of a cancelled request is sent may-fail; settled by forcing a reload during a pending forward.
- low: the gallery-separation gate exempts any `gallery` folder, and the harness pattern `zz-guide["/]` misses the step ids. Production code never lives in a gallery folder, and a leaked guide harness is still caught by its selectors.

### CI rework (iteration 1)

- [x] [CI] static: `npm run gallery` failed on the hosted runner (run 47330594327, https://github.com/jbrandtmse/OcuDocket/actions/runs/47330594327, head 0752bb6): `web/components/guide.spec.ts:629` "every text of the strip, the finish and the switch has the contrast its size needs, every control is at least 44 high, and the page raises no error" (light mode) hit the 30 s test timeout at line 669, waiting for `locator('ocu-guide-strip ocu-button-secondary button').nth(1)` inside `targets()`. Cause: `targets()` re-reads `locator.count()` and then `nth(at)` while the screen is still changing; after `guideSwitch(page).click()` the strip leaves, so a count of 2 read before it left makes `nth(1)` wait forever. The same pattern may race after `press(...)`, `visitCheck` and `home`. Fix in the test (and any sibling test with the same loop): wait for the state each step expects before measuring (after the switch click, expect the strip gone; elsewhere wait for the expected strip state), and read each group's elements once (e.g. `locator.all()` after the wait, or one `evaluate` over the matched elements) so a re-render cannot leave a stale index. Keep the test's intent and every assertion; prove it with the gallery spec run several times (e.g. `--repeat-each=5` on this test, light and dark) and under CPU slowdown if practical; record its `mutation:` line if the test changes materially.

### Review Findings (CI rework 1)

Code review 2026-12-04, rework re-review of `7cfda44..HEAD` (full tier: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 20 raw rows, 3 entries kept, 17 rejected). High 0, medium 0, low 3, each closed in this pass. Each kept entry: fix-risk low, footprint in-story, spec clear.

- [x] [Review][Patch] (low, fix-risk low: a test helper and its two call sites) Rule 2: the one-pass size read repeated `box`'s body in both specs. `boxesOf` now sits beside `box` in the shared stub, and both tests use it [web/components/stub.ts:100]
- [x] [Review][Patch] (low, fix-risk low: verification only) Rule 19: the minimum-count guards had never been seen red, so the claim "a drifted selector fails instead of measuring nothing" was unproven. Two mutations are recorded under Verification [web/components/guide.spec.ts:650]
- [x] [Review][Patch] (low, fix-risk low: verification only, no code change) Nothing showed the race closed, because the old test also passed locally. Under 6x CPU throttling (CDP `Emulation.setCPUThrottlingRate`, added for these runs only and then removed), the test as of `7cfda44` timed out on its 4th run in `targets()` after the switch click, waiting on `ocu-guide-strip ocu-button-secondary button`. That is the hosted runner's failure. The reworked test passed 40 of 40, and the task-check test 20 of 20 [web/components/guide.spec.ts:629]

Checklist, [CI] run 47330594327: fixed.
- No read of a locator index after a state change remains in either file. Every group is read in one `evaluateAll`. The only waits left are `contrastOf`'s `.first()`, on an element that state holds, and `toHaveCount(0)`.
- No assertion was weakened: the height, width and reach floors and the `readable` minimums are the same.
- The rework's switch and `.link-standalone` mutations were re-run on the refactored reads, and both went red at 32 against 44.
- Gallery: 174 passed. `npm run lint`, `ci/static-checks.sh` and `ci/tests/web.test.sh`: rc=0.

Rejected:
- false: the KPI tile specs' `count()`-then-`nth(at)` click loops (`web/components/kpi-tiles.spec.ts:246`, `web/browser/kpi-tiles.spec.ts:195`) can stall like the guide's loop did.
  - The set cannot shrink. `open()` waits for the first tile, and the grid draws every tile in one pass. A reload keeps the tiles in place (`versionedLoad`). A "Definition" press adds or removes no `ocu-in-place button`.
  - The rework's reason ("they click, not measure") is not why they are safe: a click waits on a missing index too.
  - This would become real if a press or a reload removed or re-created the grid's buttons.
- false: the first measure (step 1) has no explicit wait for its state. The strip is drawn whole when it is attached, and `contrastOf` waits for it. The reads are one pass, and the guards require Hide and the step links. None of the 40 throttled runs went red.
- false: some size loops run over groups that are empty by construction ("Open it" at step 1 and at the finish, and the strip after the switch). Each group is measured under a required guard in at least one call, so no coverage is lost.
- low: the guards check "more than zero", not the exact count, and a group marked `false` may hold anything. Other tests pin those counts: `guide.spec.ts:352` the finish's two buttons, `guide.spec.ts:624` the five step links, and `task-check.spec.ts:119` the four ways. The fix adds a parameter to every call.
- low: the "Open it" size check was never seen red on its own. Rule 19 asks for one mutation per AC, which the switch and shared-button mutations give, and the assertion is the same loop.
- low: the contrast half of both tests has no mutation line. The rework did not change it, and it is not an AC of its own.
- low, spec edit: the rework's Auto Run Result says "5 patched, 5 rejected", and two triage rows say "three mutations". The triage log has 6 `[patch]` rows and 4 `[reject]` rows, and Verification has four rework mutation lines.
- low, lead bookkeeping: the rework's `dev_complete` row in the cycle log has no `story_base`, `loc_added`/`loc_removed`, `nfr_tripwires` or `adr_violations_surfaced`. Relayed to the lead.

## Spec Change Log

- 2026-12-04, lead: re-opened for one CI rework iteration (trigger ci, run 47330594327, job static): the gallery guide test raced the strip leaving after the switch click on the hosted runner. Work only the [CI] item.

## Review Triage Log

### 2026-12-04 - Review pass
- verdicts: 23 findings - high 0, medium 3, low 18, false 2, maybe-false 0
- findings:
  - `[low]` `[reject]` Blind: the finish fallback says "No decision was open" and "the four tasks" when no done step has a `finish`, and `total` counts waiting steps - the wording and the count are the matrix's own ("when there are none", "the number of present task steps"); by-design.
  - `[low]` `[reject]` Blind: the checks line counts the first record of a step, so a later differing answer is not shown - the matrix keeps the first record of a done step; by-design.
  - `[low]` `[patch]` Blind: screen.sh's gallery-build failure names only task-check.spec.ts - the message now names both specs.
  - `[low]` `[reject]` Blind: the harness pattern in web.test.sh is repeated in its message - cosmetic; a shared variable is not worth the churn.
  - `[low]` `[reject]` Blind: the lint exemption covers the whole guide folder - the folder holds the guide's two keys and its specs; reopen_if another guide file uses storage for a third key.
  - `[false]` `[reject]` Blind: `setOn` writes the hidden flag besides the effect - the effect runs after change detection, so a reload straight after the click would lose the flag without it; a Vitest case reads the key right after `setOn`.
  - `[low]` `[reject]` Blind: `guidePresent` defaults to true - decided in-stage (the 1.8 stand-ins keep working); by-design.
  - `[low]` `[reject]` Blind: no live region and a switch name that changes with its state - the switch markup is DESIGN's and the mockup's; by-design.
  - `[low]` `[reject]` Blind: the four-task table is repeated in the specs - test data only; no harm named.
  - `[low]` `[patch]` Blind: a stale `isDone` comment and a stack spec title naming two checks - both corrected.
  - `[low]` `[reject]` Edge: a `live` signal that throws when read breaks the strip - guide files are the build's own; wontfix-theoretical.
  - `[medium]` `[defer]` Edge: a waiting lower Part 1 step blocks an event for a higher Part 1 step - the matrix row is literal; Epic 19's waiting hooks meet it first; deferred, unverified.
  - `[low]` `[reject]` Edge: the finish shows with every step waiting and none done - the matrix defines the finish that way; by-design.
  - `[low]` `[reject]` Edge: "Run again" with a check open leaves that step undone until it reloads - the next visit to the check reports again; unlikely and the fix adds surface.
  - `[low]` `[reject]` Edge: the stored first record is not replaced by a later answer - same as the second Blind row; by-design.
  - `[low]` `[reject]` Edge: two guide files with one id share a done mark - ids come from distinct area folders; wontfix-theoretical.
  - `[false]` `[reject]` Edge: Part 2 steps cannot complete while the guide is hidden - a check route is refused while the guide is off (4.3's `guideShown`), so no Part 2 event can arrive; Part 1 events do keep tracking, as the matrix says.
  - `[low]` `[reject]` Edge: the stack spec's `afterAll` unloads the fixture when `fixturePresent()` threw - the stack is a throwaway one the spec loads the fixture into.
  - `[medium]` `[patch]` Gap: no test builds `appConfig`, so `provideGuide()` could be dropped with every test green - a Vitest test now builds TestBed from `appConfig.providers`; removing `provideGuide()` turns it red.
  - `[low]` `[patch]` Gap: five acceptance criteria lacked a recorded mutation - eight mutations applied, observed red, reverted and recorded under `## Verification`.
  - `[low]` `[patch]` Gap: "exposes the signals a view reads" cannot fail - the test was deleted.
  - `[medium]` `[patch]` Gap: the gallery reload test polls `statusCalls > 1`, true before the reset number moves - it now polls for a count beyond the count read before the move.
  - `[low]` `[reject]` Intent: the lint exemption and the shell-gates change sit outside the guide folder - the story's own gates need them; reported as footprint extensions in the Auto Run Result.


### 2026-12-04 - Review pass (CI rework 1)
- verdicts: 10 findings - high 0, medium 0, low 10, false 0, maybe-false 0 (the intent audit is descriptive and filed no finding)
- findings:
  - `[low]` `[patch]` Blind: a selector that matches nothing makes the size loops pass without measuring (the guide groups and `main a`) - `targets()` takes the groups that must hold a control at that moment and asserts a minimum count; `task-check.spec.ts` asserts `main` holds a link; three mutations recorded.
  - `[low]` `[patch]` Blind: after the switch click nothing asserts the switch itself was measured - the same guard: the switch group must hold a control in every `targets()` call.
  - `[low]` `[reject]` Blind: the rect-reading mapper repeats in three places - three lines each; the existing `box` helper auto-waits, which is the race; a shared helper is not worth the churn.
  - `[low]` `[reject]` Edge: the switch's off state is not awaited before the last measure - the measure is of the switch's size and contrast, which its on and off states share; the strip leaving is the state the test waits for.
  - `[low]` `[patch]` Edge: a zero-match group passes (the guide groups) - same claim as the first row; patched there.
  - `[low]` `[patch]` Edge: `main a` read empty passes - same claim as the first row; patched there.
  - `[low]` `[patch]` Edge: the step-link group can be read empty by the snapshot - same claim as the first row; patched there with `held.links`.
  - `[low]` `[reject]` Edge: `kpi-tiles.spec.ts:246` and `web/browser/kpi-tiles.spec.ts:195` keep a `count()` then `nth(at)` click loop - they click, not measure, and sit outside this story's measured pattern; reopen_if a kpi-tiles gallery run times out on `nth`.
  - `[low]` `[reject]` Edge: only one wait was added besides the atomic reads - the other measure points follow an existing wait (`expect.poll(stepStates)`, `ocu-home`, `.summary`) and each read is atomic, so none can hang.
  - `[low]` `[patch]` Verification gap: the strip buttons, the step-link reach and the task-check link size have no recorded mutation - three `mutation:` lines recorded in `## Verification`, each applied, seen red in light and dark, and reverted.

## Design Notes

**Governing ADs:**
- AD-2: steps are guide files, and the guide catalog is its own class.
- AD-4: the server works every mark. The guide only tallies the API's marks.
- AD-14: absence, a refetch only through the frame, no contract change.
- AD-15: every sentence is from a catalog, and `formatInstant` is the one clock helper.
- AD-18: the progress lives in the browser for the session, and a restore does not clear it. Native controls.
- AD-21: other data.
- AD-22: tiers, and a test names a state.
- AD-23: owners, `ci/stack.sh`, contended paths.

No AC contradicts an AD, and no contract change is needed.

**Decided in-stage:**
- **No strip and no switch without a present step** (the absence rule, AD-14). Today's production build has no well-formed guide step, so it shows neither. The ACs are proven on the `?guide` harness. `Frame.guidePresent` defaults to true, so the 1.8 stand-ins and their tests do not change.
- **Parts come from the step number** (1 to 4 for Part 1, 5 to 8 for Part 2, as EXPERIENCE fixes it). Both part labels are this catalog's. Epic 19's guide files then need no label of their own. Part 1's label shows only with present Part 1 steps.
- **The Part 1 order rule is in the frame.** The rule is UX ("Part 1 runs in order"). An event is applied in step-number order, which gives "Confirm on a closed job completes steps 1 and 2".
- **Seams for later epics, so they add guide files only:**
  - `live` covers Epic 19's named-item lines and "nothing open" (`waiting`), and step 6's "Run the example.".
  - `finish` covers Epic 19's what-was-seen sentences, including "since then" through `resetNumber`.
  - "No 'Open it' while on its view" covers "none inside task check 2".
  - `event` may be a list.
- **"{n} of {total}" and "{total} seen".** `total` is the number of present task steps. The release, with four tasks, renders EXPERIENCE's words exactly. Before then the line does not claim four. The count is a tally of the API's marks: a task matches when no row "differs", and "changed" counts as a match (EXPERIENCE, failure paths). It is not a figure of the data. No call can give it without a contract change.
- **The task-check event** is `task-check-loaded-<task>`, sent on every ready answer with `checkSummary`.
- **DW-146 closes the view through `ScrollKeeper.toHome()`,** the home link's way, with no banner 3: the reader turned the guide off, and nothing failed. The flag is `data.guideOnly` from `taskCheckRoute`, so Epics 5 to 8 get it by construction.
- **Focus:** after "Hide guide" it goes to the header switch, the control that brings the guide back. After "Run again" it goes to the strip's band. Both controls disappear when pressed, so the browser would otherwise drop focus to the body.
- **Storage keys:**
  - `localStorage['ocudocket.guide.hidden']` ("true" or absent);
  - `sessionStorage['ocudocket.guide.progress']` (`{[stepId]: GuideRecord}`).
  - Storage that throws leaves the guide on, with its progress in memory.
- **Heights:** 245 and 271 need both parts, so the harness has test Part 1 steps. The real Part 2 lines arrive with Epics 5 to 8. The gallery checks one-line fit with existing keys of 34 to 45 characters, the "about 45 characters" of DESIGN. The finish's 185 is measured with a four-line paragraph, as in the mockup. The Part 2-only finish is recorded, not asserted (inference until measured).
- **The scan** is case-insensitive for "task", "readme" and "contest", so it also catches "The four tasks".

**For the lead (veto window): public text not word for word in EXPERIENCE or PRD:**
- the step state words "Done", "Current" and "Upcoming" (EXPERIENCE names the states, not their words);
- the switch's "On" (EXPERIENCE gives "Off"; "On" is the mockup's);
- `{total}` in place of the literal "4" in the two task-checks lines.

Every other string is AC or EXPERIENCE wording, verbatim.

**Ledger inbox:** DW-146 is addressed by the matrix row "Off with a check open (DW-146)", the `taskCheckRoute` and `Guide` tasks, and the AC on turning the guide off.

**Extend, don't copy:**
- `GuideFile` and `GUIDE_STEPS` extend 4.3's seam.
- `taskCheckRoute` gains its data flag.
- The guide harness reuses the task harness's tasks and routes and the shared stub answers.
- The stack spec reuses `web/browser/stack.ts`.
- The strip and the switch use the shell's buttons, pill and icon.

**Consumes:**
- `Frame` (`guideOn`, `asOfText`, `features`, `demo`, `startsFreshAt`), `Session.status().data.resetNumber`, `FRAME_PARTS`, `ScrollKeeper.toHome`, `formatInstant`, `ocu-task-check`, and the generated `guideSteps`;
- on the stack, `GET /v1/status` and `GET /v1/kpis/task-checks` (4.1).

**Consumed-by:**
- 5.2, 6.2, 7.5 and 8.4: guide files (`next`, `event: taskCheckLoaded(n)` or `taskTwoAnswered`, `live`). Step 6 relies on "no button on its view".
- 11.x: `Guide.report` with `decisionOpen`, `approvePressed`, `approveApplied`, `confirmPressed`, `confirmApplied` and `jobRowsOpen`, and its detail fields.
- 17.x: `logOpen`.
- 19.1 and 19.2: Part 1 guide files with `live` and `finish`.

**Integration AC:** the first AC. The consumer, `ocu-task-check` on the harness, reads a real stack's `/v1/kpis/task-checks`, reports through `Guide`, and the strip and the finish show the effect.

**Footprint extensions** (none contended):
- `src/OcuDocket/Text/Guide.cls`;
- `web/src/app/shell/{frame.ts, root.component.html, app-header.component.html, app.config.ts, session.ts, frame.spec.ts, gallery/main.ts}`;
- `web/components/guide.spec.ts`, plus any shared stub module moved under `web/components/`;
- `web/browser/guide.spec.ts`;
- `ci/install-tier/screen.sh`, `ci/tests/web.test.sh`.

## Verification

Run every command from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-4` with `export TMPDIR=<session scratchpad>`.
- Temporary folders are made with `mktemp` under it and never deleted (Rule 22).
- Each command is its own foreground call with `timeout: 600000`. A call that moves to the background is waited for, never started twice.
- Slot C is not used. Runtime checks run on the throwaway stack `k44`, which this session starts and takes down.
- Build the release tree `D` as in Story 4.3: a temporary `GIT_INDEX_FILE` under `TMPDIR`, `git add -A`, `write-tree`, then `bash ci/release-tree.sh --ref "$t" "$D"`.

**Commands:**
- (loop) `cd web && npm test > "$TMPDIR/web-unit.log" 2>&1; echo rc=$?` -- expected: rc=0. `guide.spec.ts`, `task-check.spec.ts` and `frame.spec.ts` run all their tests, and `generators.test.mjs` stays green.
- (loop) `cd web && npm run lint && cd .. && python3 -I ci/catalogs.py check && python3 -I ci/signature.py check && bash ci/static-checks.sh` -- expected: green.
- (loop) `cd web && npm run gallery > "$TMPDIR/gallery.log" 2>&1; echo rc=$?` -- expected: rc=0. `guide.spec.ts` passes in light and dark, and `frame`, `task-check`, `kpi-tiles` and `shared-components` stay green.
- (loop) Build `D`, then `bash ci/stack.sh up --name k44 --from "$D" > "$TMPDIR/k44.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `port=$(bash ci/stack.sh info --name k44 | sed -n 's/^port=//p'); cd web && OCD_SCREEN_STACK=k44 OCD_SCREEN_URL="http://127.0.0.1:$port/ocudocket/" OCD_SCREEN_USER=sam OCD_SCREEN_PASSWORD=ocudocket node_modules/.bin/playwright test browser/guide.spec.ts > "$TMPDIR/k44-guide.log" 2>&1; echo rc=$?` -- expected: rc=0, all passed, none skipped.
- (loop) The same with `browser/task-check.spec.ts` -- expected: rc=0, 3 of 3.
- (loop) `OcuDocket.Test.Text.CatalogTest` on `k44`, through `ci/stack.sh session` with `%UnitTest.Manager.DebugRunTestCase`, as in Story 4.3 -- expected: all pass, with a count equal to the class's `Test` methods.
- (loop) `bash ci/stack.sh down --name k44` -- expected: `ci/stack.sh ls` no longer lists it.
- (once) `cd web && node_modules/.bin/playwright test browser/guide.spec.ts browser/task-check.spec.ts; echo rc=$?` with no `OCD_SCREEN_STACK` -- expected: rc=0, all skipped.
- (once) `bash ci/tests/web.test.sh > "$TMPDIR/web-tier1.log" 2>&1; echo rc=$?` -- expected: rc=0, "Harness stays out" included.
- (once) A fresh `D2`, then `bash ci/install-tier.sh --tree "$D2" --screen > "$TMPDIR/it-screen.log" 2>&1; echo rc=$?` -- expected: rc=0. The log holds the three browser rows passing, not skipped.
- (once) The other `ci/tests/*.test.sh` files, in two halves, one call each -- expected: green.

**Planned mutations (Rule 19).** Each is applied, observed red, reverted, and the tree checked byte-identical. Record a `mutation:` line here when its test is written.
- `applyEvent` drops the Part 1 order rule -> Vitest "Part 1 order", gallery Part 1.
- The step's `event` is not matched (every event completes the current step) -> Vitest event rows, stack spec test 2.
- `checkSummary` counts `changed` as a mismatch -> Vitest checks line, stack spec test 2.
- `Guide` does not write the hidden flag -> the gallery reload test, stack spec test 3.
- The DW-146 close is removed -> the gallery DW-146 test and contest scan, stack spec test 3.
- The strip's progress is cleared on a reset number change -> Vitest "reset clears nothing".
- `isFinished` ignores `waiting` -> the Vitest finish row.
- The "Next" words lose their max width (the row grows) -> the gallery 245 check.
- `guidePresent` is not set (the strip shows with no steps) -> Vitest "No step present".
- `finishLines` ignores a guide file's `finish` -> Vitest "test-only guide file supplies a finish line", the gallery finish.

Recorded mutations (each applied, observed red, reverted, and the files put back byte for byte):
- mutation: `applyEvent` drops the Part 1 order rule -> Vitest "completes a Part 1 step only while every present lower Part 1 step is done" (and two more), gallery "Part 1 completes in order" in light and dark.
- mutation: a step's `event` is not matched (an event completes the first step that is not done) -> 11 Vitest tests (the event rows, the records, the reload), stack spec test 2 (the event `task-two-answered`, which no step names, completes step 1).
- mutation: `checkSummary` counts `changed` as a mismatch -> Vitest "says compared with matches when no row is marked differs, and counts a changed row as a match" and the task-check report test. The stack spec stays green: a fresh list serves no `changed` row, so only tier 1 pins it.
- mutation: `Guide` does not write the hidden flag (`setOn` and the effect) -> Vitest "writes the flag when `Frame.guideOn` changes..." and "clears the progress on \"Run again\" and nothing else", gallery "the hidden flag and the progress survive a reload" in light and dark, stack spec test 3.
- mutation: the DW-146 close is removed -> Vitest "opens the home view through the scroll keeper" (and one more), gallery "turning the guide off with a check open ... (DW-146)" and "\"Hide guide\" with a check open" in light and dark, stack spec test 3.
- mutation: the progress is cleared on a reset number change -> Vitest "keeps tracking while the guide is hidden, and clears nothing when the status shows a new reset number".
- mutation: `isFinished` ignores `waiting` -> Vitest "is finished when a step is present and every present step is done or waiting" and "finishes when every present step is done or waiting".
- mutation: the "Next" words lose their max width -> gallery "step 1: the region, the band, ..." in light and dark (the words are wider than 25.5 rem). The gallery height check stays green: the Part 2 lines are one line with or without the limit.
- mutation: `guidePresent` is not set -> Vitest "has no present step, no strip and no switch while no guide file is well formed with a listed feature" and "shows the steps when the status first lists their feature, and drops them when it stops", gallery "with no present step there is no strip, no switch and no empty landmark" in light and dark.
- mutation: `finishLines` ignores a guide file's `finish` -> three Vitest tests (the pure finish lines, the service's finish, the strip's paragraph), gallery "the finish: row one, then one paragraph ..." in light and dark.
- mutation: `applyEvent` applies the Part 1 order test to Part 2 steps too -> Vitest "completes a Part 2 step in any order, before Part 1 too" (pure rules and the service), "keeps the progress in sessionStorage under one key" and the strip's state test.
- mutation: `Guide.report` returns while the guide is hidden -> Vitest "keeps tracking while the guide is hidden, and clears nothing when the status shows a new reset number" and "keeps the progress in memory when storage throws".
- mutation: `Guide.runAgain` also turns the guide on -> Vitest "clears the progress on \"Run again\" and nothing else: the hidden flag stays".
- mutation: the strip shows "Open it" at every step (`@if (true)`) -> Vitest "shows \"Open it\" only while the current step opens a view".
- mutation: the introduction line fills `{date}` with an empty string -> Vitest "shows the introduction with the status's own as-of text" and "reads the date from the frame", and stack spec test 1.
- mutation: `checkSummary` ignores a row marked `differs` -> Vitest "says no match when one row is marked differs" and the task-check report test. The stack spec stays green: its fresh list serves a differing row only for a check the test view does not count. `checkSummary` giving no match at all turns stack spec test 2 red.
- mutation: the strip's vertical padding grows from spacing-12 to spacing-16 -> gallery "the heights at 1024: 271 at step 1, 245 with a Part 2 step current ..." and "the finish: row one, then one paragraph ... 185 high", in light and dark.
- mutation: `provideGuide()` is removed from `appConfig` -> Vitest "the production providers give the frame the guide's switch and strip and start the Guide with the app".
- mutation (CI rework 1): the guide switch's `min-height` drops from the touch minimum to 2rem -> gallery "every text of the strip, the finish and the switch has the contrast its size needs ..." (32 against 44) in light and dark.
- mutation (CI rework 1): the shared button's `min-height` drops to 2rem -> the same gallery test (`ocu-guide-strip ocu-button-secondary button`, 32 against 44), light and dark.
- mutation (CI rework 1): the `.opens::after` reach shrinks from 0.5625 rem to 0.25 rem above and below -> the same gallery test (step-link reach 34 against 43.5), light and dark.
- mutation (CI rework 1): `.link-standalone` `min-height` drops to 2rem -> `task-check.spec.ts` "every text of the home view and of an open check ..." (32 against 44), light and dark. Each group is read in one `evaluateAll` with a minimum-count guard where the screen holds the control, so a drifted selector fails instead of measuring nothing.
- mutation (CI rework 1 review): the strip draws its step labels without their link (`@if (step.opens && false)`) -> the same gallery test, red at "the strip holds a step link" (0 links), light and dark.
- mutation (CI rework 1 review): the task-check test's `main a` selector drifts to `main a.drifted` (a test-side drift, since no single product change empties every link in `main`) -> red at "main holds a link" (0), light and dark.
- mutation (CI rework 1 review): the switch's and `.link-standalone`'s `min-height` mutations above, re-run on the `boxesOf` reads -> both tests red at 32 against 44, light and dark.
- mutation (QA): the strip's `words()` has no catalog guard (an unknown key reaches `fill`) -> Vitest "renders nothing for a live line whose key is not in the catalog, and the rest of the strip stays (QA)" (red with a TypeError before the guard was added; the matrix row "Live hook" says an unknown key renders nothing).
- mutation (QA): the finish paragraph keeps the empty text of a line with an unknown key (no `filter`) -> Vitest "leaves a finish line whose key is not in the catalog out of the paragraph, with no stray space (QA)".
- mutation (QA): "Open it" reports the current step's event itself -> gallery "(QA) a step is done by the page's own answer and by nothing the guide does ..." in light and dark.
- recorded, not asserted: the finish of a route with Part 2 only (a three-line paragraph) measures 159 px at 1024.
- mutation (CR): `waitingSteps` holds nothing (it returns the hooks' waiting set as it is) -> Vitest "holds every Part 1 step that is not done behind the first waiting Part 1 step ...", "skips a waiting step for the current step, holds the Part 1 steps after it, goes on to Part 2 ..." and "does not hold the \"Next\" line when the waiting step stands after the current step" (DW-152).
- mutation (CR): each `live` hook is called with no injection context (`ɵsetCurrentInjector(undefined)` around the call) -> Vitest "is called once, when the guide starts, in an injection context, ...".
- mutation (CR): the guide section is drawn outside `@if (session.signedIn())` in `root.component.html` -> Vitest "shows no strip and no switch while the tab holds no token". The gallery sign-in test is not this clause's pin: signed out, the frame reads no status, so no step is present wherever the section is drawn.
- mutation (CR): `readHidden` reads an absent flag as hidden (`!== 'false'`) -> Vitest "is on at first, with step 1 current ...", "leaves the first load on when the stored flag is absent ..." and two more.
- mutation (CR): the words "done" and "upcoming" are swapped in `STATE_WORDS` -> Vitest "gives each step its state: done with a check, ...".
- mutation (CR): `.next` gets 9rem of start padding, so only a row with "Open it" squeezes its words and a Part 2 "Next" line wraps while step 1 stays 271 -> gallery "the heights at 1024: ..." red at the Part 2 strip height (271 for 245), in light and dark. The as-of clause holds by layout: the readout and the introduction stand above every part of the strip whose height moves, and the 271, 245 and 185 checks carry the first-view budget.
- mutation (CR): the guide clears its progress when the page applies a new reset number -> gallery "the hidden flag and the progress survive a reload, and a reset number that moves clears neither" in light and dark (the test now waits for the restore banner before it reloads).
- mutation (CR): the stack spec's stand-in never applies, so the stack's 501 reaches the page -> stack spec test 2 red (the lots check never loads), which also shows that the stack answers those two checks 501.
- mutation (CR): the screen lint's localStorage exemption is widened back to the guide folder -> node test "lint: the guide's service alone may use localStorage and sessionStorage, its spec sessionStorage, and any other .ts is a finding".
- AD gate (AD-15, CR): a literal "Guide" in `guide-strip.component.html` -> `node tools/lint-screen.mjs` exits 1 (`a text node holds literal text "Guide"`); the file was put back byte for byte.

Tests added by QA (QA): `web/src/app/guide/guide.spec.ts` (two Vitest cases), `web/components/guide.spec.ts` (one gallery case, light and dark). One product fix: `web/src/app/guide/guide-strip.component.ts` (`words()` returns nothing for a key not in the catalog; `summary` drops empty sentences). DW-152 was left for code review, with no test added.

Changed by code review (CR): `progress.ts` (`waitingSteps`, DW-152), `guide-state.ts`, `steps.ts` (`TaskStep`), the strip's template and stylesheet, the switch's template, the task harness's doc comment, `web/tools/lint-screen.mjs` and `checks.test.mjs`; tests in `guide.spec.ts` (one added, four changed), `web/components/guide.spec.ts` and `web/browser/guide.spec.ts`. Run on the final tree: `npm test` (324 Vitest, 209 node), lint, catalogs, signature and static checks, the gallery (174 passed), `ci/tests/web.test.sh`, and on the throwaway stack `k44cr` `browser/guide.spec.ts` 3 of 3 (and tests 3 and 2 each alone) and `browser/task-check.spec.ts` 3 of 3; `k44cr` is down.

**Shared surfaces:**
- the production `FRAME_PARTS` (header row and frame regions; the header's free width now includes the switch once steps are present, which is none today);
- `Frame` gains `guidePresent`;
- `GuideFile`'s fields;
- `taskCheckRoute`'s data;
- the generated strings (the new `guide` catalog);
- the gallery harness choices in `main.ts`;
- the task harness exports;
- the `web/browser/` spec set run by `default.sh` (the new spec skips there);
- `screen.sh`'s checks;
- browser `localStorage` and `sessionStorage` keys (tests clear them per test);
- the stack's steps and the KPI fixture, put back by the spec.

Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The guide is built in `web/src/app/guide/`: the `Guide` service (hidden flag in `localStorage`, progress in `sessionStorage`, the Part 1 order rule, the DW-146 close of a guide-only view), the strip with its finish, the header switch, the extended guide-file shape (`next`, `event`, `opens?`, `live`, `finish`), `GUIDE_EVENT`, and the `guide` catalog (`src/OcuDocket/Text/Guide.cls`). `ocu-task-check` reports `task-check-loaded-<task>` with `checkSummary`, and `taskCheckRoute` sets `data.guideOnly`. `Frame.guidePresent` keeps the strip and the switch absent while no step is present. A `?guide` gallery harness with test-only views carries the gallery and stack proof.

**Files changed.**
- New: `src/OcuDocket/Text/Guide.cls`; in `web/src/app/guide/`: `events.ts`, `progress.ts`, `guide-state.ts`, `provide-guide.ts`, the strip and switch components, `guide.spec.ts` and `gallery/`; `web/src/app/task-check/check-summary.ts`; `web/components/answers.ts` and `guide.spec.ts`; `web/browser/guide.spec.ts`.
- Changed: `steps.ts`, `frame.ts`, `root.component.html`, `app-header.component.html`, `app.config.ts`, `session.ts` (doc line), `gallery/main.ts`, `task-check-route.ts`, `task-check.component.ts`, the task harness exports, `frame.spec.ts`, `task-check.spec.ts`, `task-check.spec.ts` and `kpi-tiles.spec.ts` under `web/components/`, `ci/install-tier/screen.sh`, `ci/tests/web.test.sh`.

**Footprint extensions (none contended).** The spec's list, plus `web/tools/lint-screen.mjs` and `web/tools/checks.test.mjs` (the guide folder alone may use its two storage keys) and `web/tools/shell-gates.test.mjs` (any `gallery` folder counts as gallery code, since the guide harness imports the task harness).

**Review.** 23 findings: 6 patches applied (2 medium: the appConfig wiring test and the reload poll; 4 low: the mutation lines, a vacuous test deleted, the screen.sh message, two wording nits), 1 deferred (a waiting lower Part 1 step blocks a higher event; for Epic 19), 16 rejected with the reasons in the triage log (2 false, the rest by-design, theoretical or not worth the fix). Follow-up review recommended: true, because two medium findings were patched on this first pass and the two patches, a Vitest test over `appConfig.providers` and the changed poll in the gallery reload test, were not re-reviewed.

**Verification.** All (loop) and (once) lines ran green on the final tree: `npm test` (321 Vitest tests, 209 node tests), lint, catalogs, signature and static checks; gallery 172 passed; on stack `k44`, `browser/guide.spec.ts` 3 of 3, `browser/task-check.spec.ts` 3 of 3, `CatalogTest` 3 of 3 with 3 `Test` methods; `k44` is down. With no stack both specs skip (6 skipped). `ci/tests/web.test.sh` passes; it first failed because the new harness pattern `zz-guide` also matched the test area's `zz-guide-step` id, so the pattern is now `zz-guide` followed by a quote or a slash. The other 28 `ci/tests/*.test.sh` files pass, and `install-tier.sh --screen` passes with the guide, task-check and KPI rows run and none skipped.

**Residual risks.** On the stack, the lots and humidity task-check endpoints answer 501 while the status lists their features, so `browser/guide.spec.ts` stubs those two checks in the page (Epics 7 and 8 serve them). A waiting lower Part 1 step blocks later Part 1 events (deferred). The Part 2-only finish measures 159 px at 1024 (recorded, not asserted).

### CI rework 1 (2026-12-04)

Status: done
Blocking condition: none

- **Change.** The hosted-runner timeout was a test race: `targets()` read `count()` and then `nth(at)` while the strip left after the switch click. `web/components/guide.spec.ts` now reads each control group and the step-link reach in one `evaluateAll`, waits for the strip to be gone after the switch click, and asserts a minimum count for the groups the screen must hold. `web/components/task-check.spec.ts` has the same loop over `main a`; it is now one `evaluateAll` with a minimum-count guard. No assertion was weakened and no timeout changed.
- **Review.** 10 findings, all low: 5 patched (zero-match guards in the guide and task-check tests, the switch group measured in every call, the missing mutation lines), 5 rejected with the reasons in the triage log. Follow-up review recommended: false (no high patched).
- **Verification.** `--repeat-each=5` on the contrast test in guide.spec.ts and task-check.spec.ts, light and dark: 20 of 20 passed; full `npm run gallery`: 174 passed; `npm run lint`, `ci/static-checks.sh` and `ci/tests/web.test.sh`: rc=0. Four mutations applied, red in light and dark, reverted (tree byte-identical): see `## Verification`. Not done: CPU slowdown run, and the hosted-runner timeout was not reproduced locally (inference: the race is the one the item names).
- **Residual risk.** `kpi-tiles.spec.ts:246` keeps a click loop over `count()` then `nth(at)`; it clicks rather than measures and is left alone.
- **Footprint extensions.** None.
