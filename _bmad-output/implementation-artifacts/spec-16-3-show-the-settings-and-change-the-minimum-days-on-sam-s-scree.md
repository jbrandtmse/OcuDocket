---
title: 'Story 16.3: Show the settings and change the minimum days on Sam''s screen'
type: 'feature'
created: '2026-12-08'
status: 'done'
baseline_revision: 'f4fc5e21246563a8d81e0e620057f55f8e503d68'
baseline_commit: 'f4fc5e21246563a8d81e0e620057f55f8e503d68'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-16-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized, multiple-goals]
deferred:
  - summary: >-
      The in-place region and the todo strip's container are created together with their failure notice when a failure follows a ready state, so a region is not in the page from the first render there (DW-371).
    evidence: |-
      `web/src/app/shell/in-place.component.html` and `web/src/app/strip/todo-strip.component.html` put the `ocu-status` inside a state branch. Loading to failed to loading keeps one node; ready to a later failure creates a new one. Hoisting the region changes what `strip.spec.ts` and the decision-count child assertions see, and the orchestrator ruling of 2026-12-08 bars editing them (Epic 12 Story 12.3 splits those files).
    location: >-
      web/src/app/shell/in-place.component.html, web/src/app/strip/todo-strip.component.html
    severity: medium
  - summary: >-
      Eight templates (decision-list, decision-view, kpi-grid, humidity-tile, health-view, task-check, next-expiring-check, todo-strip) have only the static `status-hosts.test.mjs` scan for the "in the page from the first render" rule, which cannot see persistence.
    evidence: |-
      The scan reads template text. `status-regions.spec.ts` covers the decision count, the option block, the job row, the root, sign-in and in-place. A host moved inside an `@if` in one of the eight passes every test.
    location: >-
      web/tools/status-hosts.test.mjs
    severity: medium
  - summary: >-
      The first run of `OcuDocket.Test.Flow.ApproveTest` after a stack `up` or `reload` fails one or two methods that are not about this change (the "unlisted" case of the recheck test, `TestALeaveAsIs...`), and a second run is green.
    evidence: |-
      Seen by the DW-418 handoff on the unchanged HEAD tree and again twice in the review pass (unlisted: "the Approve failed and changed 1" and "the candidate is failed" red, then <INVALID OREF> on the next read). The cause is not found; a warm-up of the reconciler or the first listing is suspected (inference).
    location: >-
      src/OcuDocket/Test/Flow/ApproveTest.cls
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** Story 16.2 serves the settings (`GET /v1/settings`) and the minimum-days press (`PUT /v1/settings/minimum-days`), but Sam's screen has no Settings view, so Sam cannot see the settings or return to 21 days. Five owned ledger items ride along:
- DW-353: the change must hold `PressLock`.
- DW-370: every press of the shell needs a 65 s no-answer limit.
- DW-371: `role=status` hosts must stay in the page.
- DW-456: Story 16.1's browser spec runs in no CI path.
- DW-470: the contract example is stale.

DW-418 (Approve's failed path) is gated on Epic 13.

**Approach:**
- Add one screen area, `web/src/app/settings/`. It is found by convention: its `area.ts` holds the "Other views" entry, and its `routes.ts` routes `/settings`. The area renders only what `listSettings` and the change's `PressAnswer` serve.
- The change is a root press service, built like `ConfirmPress`. It takes the shell's `PressLock` through a new shared press runner in `press-lock.ts`, and that runner carries the 65 s limit for Approve, Confirm and Settings alike.
- A shell `ocu-status` live region replaces the role on the notice components.
- One install-tier case, `--settings`, runs both browser specs on one fresh `1 2a` install.

## Boundaries & Constraints

**Always:**
- Every sentence, name, value and figure on the panel is the API's (`Setting.name/value/affects`, `MinimumDaysChoice.text/saves/shelfLifeLeft`, `PressAnswer.sentence/moved`). The screen's own fixed words come from catalogs through `ocuText` (AD-15, Screen convention). The screen never formats, parses, compares or adds a figure. The only raw value it passes on is the choice's integer `days`, as the `{days}` parameter of a catalog template and as the body's `oldValue`/`newValue`.
- `oldValue` is the `days` of the choice served with `current: true`. `newValue` is the chosen choice's `days`.
- The press is sent once and is never repeated by anything. "Try again" only reloads the list.
- Compose the shell's shared components (`ocu-view`, back link, `ocu-button-primary` with `unavailable` and `progress`, `ocu-progress-line`, `ocu-failure-notice`, `ocu-approve-notice` for the done and refused notices, `ocu-result-notice`). Add no view-level copy of any of them.
- Colors come only from generated `--color-*` tokens with dark twins. Use min-heights only (`--spacing-row-min-height` for rows, `--spacing-control-lg` for the segment box). Use native `<input type="radio">` controls and the one global focus ring. `npm run lint` (lint-screen) stays green.
- Every check that presses for real runs on ONE throwaway stack, `e163`, started from a fresh release tree with `--env 'OCUDOCKET_STEPS=1 2a'` and torn down by the session that started it. If `ci/stack.sh up` refuses with "There is no place for a new stack", run that call with `OCD_STACK_CAP=8`. Slot E (`ocudocket-slot-e`, namespace `SC`) is for catalog load and compile only.
- US spelling. Catalog text is ASCII, written with `\u` escapes: the ellipsis is `…`.

**Never:**
- Edit any existing `src/OcuDocket/Flow/*.cls`, `python/ocudocket/engine/**`, a contended path (`web/src/**/log/**`, `demo/**`, `python/ocudocket/kinds/stop_buying*`, `kinds/shipping_rule*`, `jobs/remove_expired*`, `jobs/pack_first*`), `README.md` or `release/steps`. There are two gated exceptions, each its own task: `Flow/Approve.cls` for DW-418, only after Epic 13 merges, and `contract/settings.json` for DW-470, only with the orchestrator's grant.
- Build a large-amount step for Settings, a theme control, or anything else on UX-DR21's list.
- Import `web/src/generated/` in a browser spec (App frame convention). Browser specs read texts with `ci/catalogs.py dump`, as `shippable-stock.spec.ts` does.
- Hard-code a reference figure in a test. Read it from `expected/`, or from the API answer the page itself received.
- Do any Superset work.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Entry | Home view, status features include `settings`, guide on or off | "Settings" link under "Other views" at `VIEW_ENTRY_ORDER.settings`, opening `#/settings`. It is absent when `settings` is not listed. | None |
| Panel, values | `listSettings` with 5 rows (steps `1 2a`) | Back link and the "Settings" title. Then one container with one row per served setting, in the served order, each at least 68 px high. Each row has the name (body-strong) over the muted affects line, and the value (title) at the right. Each row with `changeable:false` also shows "Set at install" and has no control and no chevron. | Load fails: the failure notice in the panel, whose "Try again" reloads |
| Control | The `minimum-days` row with 4 choices, current 21 | One native radio group of 4 equal segments, 48 px high, in a box with a 1.5 line-strong border around and between them. Each segment's label is the choice's `text`. The current choice is checked and drawn with the action fill, on-action body-strong text and a check. The others are surface with ink. Under each segment are the labels "Saves" and "Shelf life left for stores" over the served values. Then "Change to 21 days" is unavailable, with "Choose another value." beside it. | None |
| Choose | Sam picks 14 | The button reads "Change to 14 days" and is available. Nothing is sent. | None |
| Press, applied | Press with current 21, chosen 14 | No dialog opens. The lock is taken. Within 1 s the button's place holds the progress line "Changing the minimum days to 14…" (after 10 s it reads `press.progress.later`). The body is `{"oldValue":21,"newValue":14}`. Then the row holds the success notice: "Done." and the served `sentence` (no effect lines repeated). `ChangedFigures.answered(moved)` marks `OcuShippableUnits`, and the frame is refreshed. The refetched list shows 14 current, and the button is unavailable again. | None |
| Failed | 200 `outcome:"failed"` | The failure notice in the panel. The list reloads, and the value is unchanged. "Try again" reloads the list only. | Failed path |
| Refused | 409 `not-open` (or `not-found`) | The one refusal message (`common.error.not-open`) in the row. The frame is refreshed, and the row shows the value as it now is. | Coded refusal |
| Stopped on press | 409 `changes-stopped` | No notice. The frame is refreshed. The banner explains, and the control and button go. | Coded refusal |
| No answer | Any other error (503 `no-outcome`, 5xx, network) | The failure notice with the decision-log pointer (`decisionLogPath`). | No outcome claimed |
| No answer in 65 s (DW-370) | A stub that never answers, for an Approve, a Confirm and a Settings press | At 65 s the lock is released, Approve and Confirm are offered again, and "No answer from the server yet. Reload to see whether this went through." shows where that press's outcome notices show. There is still exactly 1 request. A late settle after the limit changes nothing. | Never re-sent |
| Lock (DW-353) | An Approve or Confirm in flight | The Settings press sends nothing while `PressLock.busy()`. While a Settings press is in flight, Approve and Confirm are not offered. | None |
| Changes stopped | `Frame.changesStopped()` true | The minimum days shows its value like the other rows, with no radio group, no button and no "Set at install". | None |
| Status hosts (DW-371) | Epic 11's views and the shell, before and after a progress line or notice appears | The same `[role=status]` nodes exist from first render. Only their content changes. No `[role=status]` is nested in another. | None |

</intent-contract>

## Code Map

- `web/src/app/shell/area.ts:17-22` -- `VIEW_ENTRY_ORDER.settings = 20`, `AreaInfo {feature, entry}`. `web/tools/gen-areas.mjs` collects `area.ts`/`routes.ts`. The route gets a `featureListed` `canMatch` (`shell/app.routes.ts:10-24`).
- `web/src/app/feeds/{area.ts,routes.ts,health-view.component.*}` -- THE sibling view. It has an entry with no slot, a lazy route, and `versionedLoad(async () => (await api.getFeeds()).data)` (`shell/versioned-load.ts:20`, which refetches in place when `Frame.version` moves). Its template is `<ocu-view>` + `<span ocu-title>` + `.box`/`.row` (`min-height: var(--spacing-row-min-height)`, padding 12/20).
- `web/src/generated/api.ts:55-77,230-235` (generated, gitignored; `cd web && npm run generate`) -- `listSettings()` and `changeMinimumDays({oldValue,newValue})`. The types are `Setting`, `MinimumDaysChoice {current, days, saves, shelfLifeLeft, text}` and `PressAnswer {outcome, sentence, effect, moved, remaining, logEntry, stateVersion}`. Calls go through `ShellApi` (`shell/shell-api.ts:27`).
- `web/src/app/strip/confirm-press.ts:44-150` -- THE press sibling. Its order is: `lock.take()` → `changed.actionStarted()` → `frame.pressStarted()` → epoch → progress → call → `release()` → epoch check → `changed.answered(moved,{count:false})` → view → `frame.refresh()`. `failed()` (:131) maps errors through `refused()`/`stopped()` (`decisions/approve-press.ts:30,35`). `current` is bound to `ChangedFigures.epoch`.
- `web/src/app/decisions/approve-press.ts:48-160` -- the same shape, with `send()` at :104-145. Its doc comment at :46, and `confirm-press.ts:40`, say "No client-side deadline". DW-370 changes that.
- `web/src/app/shell/press-lock.ts:8-26` (+`press-lock.spec.ts`) -- `busy` and `take()`. It has no timer.
- `web/src/app/decisions/option-block.component.ts:17` (`PressView` kinds), `option-block.component.html:34-41` and `strip/confirm-notice.component.html:1-17`, `strip/job-row.component.html:32` -- where the outcome views render. Each gets the new `no-answer-yet` kind.
- `web/src/app/decisions/approve-notice.component.ts:18-45` -- the done and refused notices. It takes an own `notice: HomeNoticeValue` (`decisions/home-notice.ts:7`), as Confirm does. It shows the log link while the `log` feature is listed (`decision-log.ts:2`).
- `web/src/app/shell/button-primary.component.html:1-19`, `button.base.ts` -- `[progress]` (`ProgressWords`, `progress-line.component.ts:11`) swaps the button for a progress line. `unavailable: {reason, params}` disables it and shows the reason beside it.
- `web/src/app/shell/failure-notice.component.ts:13-37` -- `read`, and `decisionLog` for the no-answer pointer.
- `web/src/app/shell/changed-figures.ts:22-110` -- `actionStarted()`, `answered(moved,{count})`, `epoch`. The KPI tile marks the moved ids (`kpi/kpi-grid.component.html:8`, `kpi-tile.component.html:10-13`: `.kpi-tile-changed` + "Changed" pill).
- `web/src/app/shell/frame.ts:37-200` -- `features`, `changesStopped`, `version`, `refresh()`, `pressStarted()`.
- Live regions today: only `result-notice.component.ts:17` (`role:'status','aria-live':'polite'`) and `progress-line.component.ts:32` (`role:'status'`) declare one, always on a component host created inside `@if`/`@switch`. The use sites are:
  - shell: `root.component.html:19,27,30`, `in-place.component.html:11,14`, `sign-in.component.html:5,11,49,53,66,68`, `button-primary/secondary.component.html:2`;
  - Epic 11: `decision-count.component.html:2`, `decision-list.component.html:15,18`, `decision-view.component.html:17,20`, `option-block.component.html:37,39`, `approve-notice.component.html:2,17`, `confirm-notice.component.html:3-15`, `job-row.component.html:12`, `todo-strip.component.html:10,23,32,35`;
  - other areas: `feeds/health-view.component.html:4,38`, `kpi/kpi-grid.component.html:13,16`, `humidity/humidity-tile.component.html:3,24`, `task-check/task-check.component.html:12,15`, `lots/next-expiring-check.component.html:9,11`.

  Specs that assert the attribute: `shell/shared-components.spec.ts:480`, `decisions/decision-detail.spec.ts:1917`, and the gallery `web/components/shared-components.spec.ts`.
- `web/tools/lint-screen.mjs:1-32,120,210` -- no literal text, tokens only, no fixed heights on row or control sizes. The focus ring is global (`web/src/styles/base.css:51-59`). There is no segmented control yet. The only native radio styling is `decisions/option-block.component.css:44-67`; follow its pattern, but don't share the file.
- `src/OcuDocket/Text/Settings.cls` (Story 16.2, Epic 16 footprint) -- the server's `settings.*` words, and `settings.row.fixed` "Set at install". `Text/Log.cls:25` holds `log.setting.choice` "Change to {days} days". `Text/Press.cls` holds `press.notice.done` and `press.progress.later`. `Text/Common.cls:13` holds `common.error.not-open`. `Text/Shell.cls:25-28` holds the failure words.
- Gallery tier: harness `feeds/gallery/feeds-harness.ts:23-42`, the shared `shell/gallery/main.ts:21-47` (the `Harness` union and its if-chain) and `web/components/feed-health.spec.ts` (`stub.ts`, `serveDist`, `tools/contract-examples.mjs` `exampleOf(readContract('settings'),'listSettings',…)`). Run it with `cd web && npm run gallery`.
- `web/browser/shippable-stock.spec.ts:22-66` -- the stack spec pattern:
  - `test.skip(stackName === '')` (:60), because `ci/install-tier/default.sh:146` runs every spec with no stack;
  - serial, 120 s, 1024×768, `emulateMedia({colorScheme})`;
  - texts from `runCi(root,'catalogs.py',['dump',root])`, figures from `expected/supplied/2026-12-11/step-1-engine.json` (`stock.shippable.21.units`, `.14.units`);
  - `stack.ts:98` `signIn`, `watch.ts:14` `watchProblems`.

  `web/browser/decisions-api.spec.ts:39-44,116` reads the API with Basic auth: `/v1/strip`, where the pack-first job is the `kind === 'pack-first-list'` entry with `uid pack-first-list__all`. The job is NOT in this branch (Epic 15), so the spec asserts it only where it is served. `GET /v1/log` (`contract/log.json:8-10,150`) is newest first, with `title`, `choice`, `effect`, `result`, and the channel inside `byLine`.
- `ci/install-tier.sh:5,16,17-36,37-134,140,153-188` -- the usage, flags, arms and mapping that a new case edits. `ci/install-tier/dashboards.sh:26-153` is the case template: up with `--env`, `stack_field`, the spec run with the password masked, "passes only on exit 0 with no skipped test", `<case>_seconds=`. `offline.sh:38` quotes a two-step `--env`.
- `ci/tests/install-tier-cli.test.sh:41,51,98,130-132,147-149` -- the case roster.
- `.github/workflows/ci.yml:229-333` -- `install-probes`: the timeout comment terms (:233-281), `timeout-minutes: 122` (:282), and the steps in order (:312-333).
- `ci/tests/package-files.test.sh` -- pins the timeout and its modes:
  - header prose :26-27;
  - `"install-probes" => 122` :430;
  - the `modes` hash :486;
  - the mutants `cut_timeout` :617, "install-probes back at 20" :627, and the mode-order mutants :645-648.
- `contract/settings.json:69,83,111` -- DW-470's three stale example values. `ci/tests/contract-step-2a.test.sh` validates the examples.
- `src/OcuDocket/Flow/Approve.cls:57,79,83` (HELD by Epic 13), `Flow/Confirm.cls:104-108` (`Fail`), `Test/Flow/ApproveTest.cls:386-416`, `Test/Tier3/Flow/ApproveFlowTest.cls:486-504` -- DW-418.

## Tasks & Acceptance

**Execution:**
- [x] `src/OcuDocket/Text/Settings.cls` -- add the screen's words:
  - `settings.view.title` "Settings"
  - `settings.panel.saves` "Saves"
  - `settings.panel.shelf-life` "Shelf life left for stores"
  - `settings.panel.same` "Choose another value."
  - `settings.panel.changing` "Changing the minimum days to {days}…"

  All five are EXPERIENCE's words. The loading line reuses `shell.in-place.loading`, and the button reuses `log.setting.choice` (Design Notes). Extend the class doc.
- [x] `src/OcuDocket/Text/Press.cls` -- add `press.notice.no-answer-yet` "No answer from the server yet. Reload to see whether this went through." (DW-370, owner ruling U-104 A-5).
- [x] `web/src/app/shell/press-lock.ts` -- (DW-370) add `PRESS_LIMIT_MS = 65_000` and one runner, for example `PressLock.run<T>(call: () => Promise<T>)`. The runner:
  - answers `busy` without calling when the lock is held;
  - otherwise takes the lock and races the call against the limit;
  - releases on settle or at the limit;
  - answers `{answered}`, `{error}` or `{noAnswerYet}`;
  - drops anything that settles after the limit;
  - never calls twice.

  `press-lock.spec.ts` gets fake-timer cases: a never-settling call releases at 65 s and not at 64.999 s; a late settle is ignored; one call only.
- [x] `web/src/app/decisions/approve-press.ts`, `web/src/app/strip/confirm-press.ts` -- send through the runner. Map `noAnswerYet` to a new view kind `no-answer-yet`, added to `PressView` (`option-block.component.ts:17`) and so to `ConfirmView`. Replace the "No client-side deadline" doc lines with the 65 s rule.
- [x] `web/src/app/decisions/option-block.component.html`, `web/src/app/strip/confirm-notice.component.html` (and `job-row.component.html`/`todo-strip.component.html` where they branch on the kind) -- render `no-answer-yet` as a warning `ocu-result-notice` with `press.notice.no-answer-yet`, where `no-answer` renders. With the lock free, Approve and Confirm are offered again.
- [x] `web/src/app/shell/status.component.ts` (+ `.html`/`.css`) -- NEW `ocu-status`, (DW-371). Its host is `role="status"` `aria-live="polite"`, with no visual box of its own, and its content is projected. Remove `role`/`aria-live` from `result-notice.component.ts:17` and `progress-line.component.ts:32`. Every template in the Code Map's live-region list then puts its notice and progress-line `@if`/`@switch` block inside an `ocu-status` that is never itself inside that block:
  - the shell's templates, including the button templates' progress swap;
  - Epic 11's templates;
  - the other areas' templates, so they keep announcing.

  A region may hold one area's several states, but no region nests another. Update the attribute assertion at `shared-components.spec.ts:480` to look at the region. In `decisions/decision-detail.spec.ts` edit EXACTLY the three role assertions (line 1588 and lines 1916-1917) so they read the role off the new `ocu-status` region, and nothing else in that file (orchestrator ruling 2026-12-08, option 1, feature 91f5676c).
- [x] `web/tools/status-hosts.test.mjs` -- NEW, run by `node --test tools/`. It scans `web/src/app/**/*.html`:
  - every `ocu-result-notice`, `ocu-failure-notice`, `ocu-progress-line`, `ocu-approve-notice`, `ocu-confirm-notice` and `[progress]` button use lies inside an `<ocu-status>` element, or inside a component whose own template wraps it;
  - no `role="status"` or `aria-live` appears in any template or component outside `status.component.ts`.
- [x] `web/src/app/settings/area.ts` -- NEW. `{feature:'settings', entry:{order: VIEW_ENTRY_ORDER.settings, label:'settings.view.title', opens:{route:'/settings'}}}`, with no slot.
- [x] `web/src/app/settings/routes.ts` -- NEW. The path `settings` lazy-loads `SettingsPanelComponent`.
- [x] `web/src/app/settings/settings-press.ts` -- NEW root service `SettingsPress`, modeled on `ConfirmPress` (Rule 2). The press outlives the view:
  - `change(choice, current)` returns at once when the lock is busy, changes are stopped, or `choice.days === current.days`;
  - otherwise: `changed.actionStarted()`, `frame.pressStarted()`, then the progress view with `settings.panel.changing` `{days}` and later `press.progress.later`;
  - the runner with `api.changeMinimumDays({oldValue, newValue})`;
  - on any answer, `changed.answered(moved,{count:false})`, then `frame.refresh()`;
  - the view kinds are `progress`, `applied` (a `HomeNoticeValue` with `lead:'done'`, `sentence`, `effect: []`, `remaining`), `failed`, `refused`, `no-answer` and `no-answer-yet`, and `changes-stopped` clears the view;
  - the view is bound to `ChangedFigures.epoch`.
- [x] `web/src/app/settings/settings-panel.component.{ts,html,css}` -- NEW `ocu-settings-panel`:
  - Load with `versionedLoad(listSettings)`, and show `ocu-view` with the title.
  - While loading: `ocu-progress-line text="shell.in-place.loading"`. A failed load shows the failure notice with `read = reload`.
  - One `.box` with one `.row` per served setting, in the served order, with name, affects, value, and `settings.row.fixed` for the rows that cannot change.
  - The `changeable` row, unless `Frame.changesStopped()`, also has the control:
    - a `<fieldset>` radio group labelled by the row's name;
    - 4 equal segments, each a native radio over its label with a check icon (`ocu-icon`) on the chosen one;
    - under each segment, "Saves" and "Shelf life left for stores" over the served texts;
    - then `ocu-button-primary`. The button reads `log.setting.choice` with `{days}`, and its `unavailable` is `{reason:'settings.panel.same'}` while the chosen value is the current one. While `PressLock.busy()` it is unavailable with no reason. `progress` comes from the press view.
  - The chosen value resets to the current one whenever the served current value changes and no press is in flight.
  - Outcome views stand in the row, inside one `ocu-status`: `ocu-approve-notice [notice]` for applied and refused, `ocu-failure-notice [read]="reload"` for failed, the same with `[decisionLog]` for no-answer, and the warning notice for no-answer-yet.
- [x] `web/src/app/settings/settings-panel.spec.ts` -- NEW, tier 1 (vitest, TestBed with a stub `ShellApi`, `Frame` and fake timers). It covers every matrix row except the gallery look:
  - the order and words from a `listSettings` fixture;
  - fixed rows with "Set at install" and no control;
  - the radio group with 4 inputs and the current one checked;
  - "Choose another value." while current;
  - choosing sends nothing;
  - the press body, the progress words, and the applied notice text equal to "Done." + the served sentence;
  - `answered` called with `moved`;
  - failed, refused, stopped, no-answer and no-answer-yet (65 s, one request);
  - the lock both ways, against `ApprovePress` and `ConfirmPress` (DW-353);
  - changes stopped;
  - the same `[role=status]` node before and after each outcome.

  It also checks that the area's entry is `VIEW_ENTRY_ORDER.settings` with route `/settings`, and that it sits after a `decisionLog` entry and before `dashboards` when they are present.
- [x] NEW spec files (orchestrator ruling 2026-12-08: never edit `web/src/app/strip/strip.spec.ts`, and in `web/src/app/decisions/decision-detail.spec.ts` only the three role assertions named in the Code Map; Epic 12 Story 12.3 splits both), e.g. `web/src/app/decisions/press-deadline.spec.ts`, `web/src/app/strip/press-deadline.spec.ts`, and `web/src/app/shell/shell.spec.ts` (or a new shell spec) -- add the DW-370 case (a never-answering stub: release at 65 s, Approve or Confirm offered again, the notice, one request) and the DW-371 node-identity cases (progress, then the notice, then a reset: the same `[role=status]` nodes) for the decision count, the opened decision, the strip's job row, the root's first load and no answer, in-place and sign-in.
- [x] `web/src/app/settings/gallery/settings-harness.ts`, `web/src/app/shell/gallery/main.ts` (one `?settings` branch), `web/components/settings.spec.ts` -- NEW gallery check in Chromium, light and dark, with stubbed answers from the contract example:
  - every row is at least 68 px high, and the segment box is 48 px high;
  - the 4 segments are equal in width (±1 px);
  - the box border and dividers use `--color-line-strong` at `--spacing-control-border`;
  - the chosen segment is filled `--color-action` with `--color-on-action` text, and the others are `--color-surface`/`--color-ink`;
  - contrast passes;
  - the focus ring shows on the radio;
  - the progress line is visible less than 1000 ms after the click (stub delayed 3 s);
  - with `page.clock` and a stub that never answers, the no-answer-yet notice shows at 65 s, and the button returns for the next press;
  - no page problems.
- [x] `web/browser/settings.spec.ts` -- NEW, journey "Sam returns to 21 days". It skips unless `OCD_SCREEN_STACK` is set, and needs a fresh `1 2a` install. It runs serial, at 1024×768, once for each of light and dark. Each round:
  1. Home: "Settings" sits under "Other views".
  2. Open it: 5 rows, and minimum days "21 days" is current.
  3. Choose 14, press: no dialog; the progress line is visible within 1 s; the notice is "Done." followed by the PUT answer's own `sentence`, which names the `expected/` 21 and 14 shippable figures.
  4. Back home: the 8th tile reads the 14-day figure, with `.kpi-tile-changed` and "Changed".
  5. Where `/v1/strip` serves a `pack-first-list` job, its figures differ from those before the change.
  6. Settings again: choose 21, press; the notice names the 14 → 21 figures; home tile 21 with the mark.
  7. `GET /v1/log` (Basic auth) has two new entries, newest first: "Minimum days" / "Change to 21 days" and "Minimum days" / "Change to 14 days", each `result: done` with the screen channel in `byLine`.

  The spec ends at 21 days.
- [x] `ci/install-tier/settings.sh` -- NEW case `--settings` (DW-456), from `dashboards.sh`:
  - one fresh stack up with `--env 'OCUDOCKET_STEPS=1 2a'`;
  - then `web/browser/shippable-stock.spec.ts`, then `web/browser/settings.spec.ts`, each passing only on exit 0, named in the output, with no skipped test;
  - the password masked;
  - down and verify, then print `settings_seconds=`.

  Header doc in the case style.
- [x] `ci/install-tier.sh`, `ci/tests/install-tier-cli.test.sh` -- add `--settings`: the usage, flag, arm, the one-case check and mapping; the roster `cases=`, the usage string, an `ok "--settings runs settings.sh"` line and `refused` combinations.
- [x] `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh` -- add the step "Settings and the shippable stock tile in Chromium, on a fresh step 1 and 2a install" running `--settings`, last in `install-probes`. Raise `timeout-minutes` 122 by the measured `settings_seconds`, doubled and rounded up to the next 5 minutes, with a comment line in the existing style and the new sum. Update the pins: the header prose, `"install-probes" => <new>`, the `modes` hash, and the "back at 20" mutant's from-value. Add a mutant that puts the value back at 122 and a mode-order mutant for `--settings`.
- [x] DW-470 (GRANTED by the orchestrator 2026-12-08 for line 111 ONLY; lines 69 and 83 already carry $31,661.00 and $96,135.00 on Epic 13's branch and arrive when Epic 13 merges: do NOT edit them). `contract/settings.json` -- in `listSettings`' example change only:
  - ~~:69~~ not this story's (Epic 13's U-134 grant);
  - ~~:83~~ not this story's (Epic 13's U-134 grant);
  - :111 `"id": "storm-warning-lookahead"` to `"id": "storm-look-ahead"`.

  In the same gated task, add `web/tools/settings-example.test.mjs`, run by `node --test tools/`. For each catalog key `settings.<id>.name` (from `ci/catalogs.py dump`), the example row whose `name` equals that text has the id `<id>`. Then run `bash ci/tests/contract-step-2a.test.sh` and `bash ci/tests/contract.test.sh`.
- [x] [Review] DW-418 (Epic 13 HAS MERGED: the branch integrated forward at 5a489eab, feature 0ffbdcac; do this task now, orchestrator ruling 2026-12-08: a failed Approve queues a reconcile as Confirm does). `src/OcuDocket/Flow/Approve.cls` -- add `Method Fail(...)`, which calls `..Failed(...)` and then `..QueueReconcile()`, as `Confirm.Fail` does, and route the three `..Failed(` calls (:57, :79, :83) through it. In `Test/Flow/ApproveTest.cls`, the forced-failure test (:386) asserts `ChangesTest.SentSince(mark, "OcuDocket.Flow.Reconcile") >= 1`. In `Test/Tier3/Flow/ApproveFlowTest.cls:504`, the issue leaves `workflow` within `ClosedWithin`: it reads `workflow action error` or is closed.

**Acceptance Criteria:**
- [x] Given the settings area folder, when the home view loads with step 2a on, then "Settings" is under "Other views" in the Decision log → Settings → Dashboards → Data feed health order (at its own place while "Decision log" is absent), with the guide on or off, and no shared list was edited.
- [x] Given Sam opens Settings, when the panel loads, then it shows the back link, the title and one row per served setting (at least 68 px). Each row has the name in body-strong over the muted affects line, and the value in title at the right. The fixed rows read "Set at install" with no control and no chevron.
- [x] Given the minimum-days row, when it renders, then it holds 4 equal segments as one native radio group 48 px high, the current one with the action fill and a check, each with "Saves" and "Shelf life left for stores" under it, then "Change to {n} days". While the chosen value is the current one, the button is unavailable with "Choose another value.", and choosing alone sends nothing.
- [x] Given Sam chooses 14 and presses, when the change is sent, then no large-amount step opens, holds `PressLock` (DW-353), the progress line "Changing the minimum days to 14…" stands in the row within 1 s, and then "Done. Minimum days: 21 → 14. Shippable stock: 53,123 units → 70,248 units." stands in the row. On home the shippable-stock tile carries "Changed", and the log has a new entry.
- [x] Given the change fails, is refused or gets no answer, when the answer arrives, then each shows its matrix row's notice, and "Try again" never repeats the change.
- [x] Given the status says changes are stopped, when Settings is open, then the minimum days shows its value only, with no control and no button.
- [x] (DW-370) Given any press of the shell (Approve, Confirm or Settings) gets no answer, when 65 s have passed since it was sent, then the lock is released, Approve and Confirm are offered again, and "No answer from the server yet. Reload to see whether this went through." shows where the outcome notices show. The press is never re-sent.
- [x] (DW-371) Given Epic 11's views and the shell's, when a progress line or a notice appears or goes, then every `role=status` host was in the page from the first render and only its content changed.
- [x] (Integration, Rule 1) Given a fresh `1 2a` stack, when `web/browser/settings.spec.ts` runs the journey 21 → 14 → 21 in light and dark, then the notices, the tile's mark, the pack-first values (where served) and the two log entries per round hold. `ci/install-tier.sh --settings` runs it and `shippable-stock.spec.ts` on one fresh install, and `install-probes` runs that case (DW-456).
- [x] (DW-470, gated) Given the grant, when the contract is checked, then `listSettings`' example carries `storm-look-ahead`, `$31,661.00` and `$96,135.00`, and the contract tests pass.
- [x] (DW-418, gated) Given an Approve that takes the failed path, when it ends, then a reconcile is queued, as for a failed Confirm.

- [x] [Smoke] S-1 (integrate-forward with Epic 13, full tier 2 on one stack): `OcuDocket.Test.Flow.ApproveTest:TestALeaveAsIsChangesNoDataChecksNoAmountAndLogsThatNothingWasChanged` fails "the press says what the kind says and moved nothing" (press.Moved is not `[]`). Deterministic repro on a fresh default stack: run `OcuDocket.Test.Api.ShippingRuleTest` (Epic 13), then `ApproveTest`. Epic 13's own hosted tier 2 passed the same pair WITHOUT Epic 16's eighth KPI. Hypothesis (confirm first): a shipping-rule test changes the minimum days (an Approve of option 14, or ShippingRuleCase.SetMinimum through the data API) and puts 21 back without rebuilding OcuDocket's cubes, so `OcuDocketShippableStock` stays at the 14-day figure until the next recompute, which the leave-as-is Approve reports as a moved figure. Fix at the cause: whoever changes the minimum days outside a command restores the cubes too (e.g. rebuild after `ShippingRuleCase.Restore`/`SetMinimum`, as `ShippableStockTest`'s Restore does), not by weakening ApproveTest's assertion.
  - Fixed at the cause and proven on stack `s2b`: HEAD `ShippingRuleTest` then `ApproveTest` red every time; `ShippingRuleCase.SetMinimum` now builds the shippable-stock cube after a write that changed the days, so `ShippingRuleTest` (7 methods) then `ApproveTest` (17) are 0 failed. Pin: `ShippingRuleTest.TestAWriteOfTheMinimumDaysBuildsTheShippableStockCubeAtTheDaysItHolds`; the cause is under `## Design Notes`, "Rework 2b evidence".
- [x] [Smoke] S-2 (full tier 2 and tier 3 on one stack): after the 91 tier 2 classes ran on one stack, `ci/stack.sh restore` brings back minimum days 14 (measured: 21 before the restore, 14 after), so `ci/tier2/settings.test.sh` and `ci/tier2/shippable-stock.test.sh` fail ("the install's minimum days are '14', not 21"); in tier 3, `ci/tier3/minimum-days.test.sh` answers 409 not-open on 21 -> 14 and `Tier3.Flow.MinimumDaysFlowTest` and `Tier3.Flow.WithdrawTest` fail. A restore on a stack that only ran ShippingRuleTest and ApproveTest gives 21, and before the Epic 13 merge the same full runs passed. Find what leaves 14 in the saved copy or in the product after a restore (the container's saved copy is taken on a start with the `capture` flag, docker/before-start.sh; or an Approve of the shipping-rule option 14 applying a real plan that no test puts back). If a reset does not return every setting to its install value, that is a PRODUCT defect against Story 16.2's AC ("a reset after a change: every setting has its install value"): fix it and pin it. Otherwise fix the test that leaves the state.
  - No product defect: the saved copy is untouched (`capture-time` constant, `reset-number` +1 per restore) and a restore returns 21; the 14 comes from `CandidateKpiFixture.LoadHeads`/`Load` holding it (Epic 13's `HoldMinimum`) in `settings.test.sh` and `MinimumDaysFlowTest.Stage`, which now release it.
  - After: `ci/tier2/settings.test.sh` 45 PASS, then `shippable-stock.test.sh`, `MinimumDaysFlowTest`, `WithdrawTest` and `ci/tier3/minimum-days.test.sh` (15 PASS) green on one stack; evidence under `## Design Notes`, "Rework 2b evidence".
- [x] [Smoke] S-3: `OcuDocket.Test.Ops.AfterInstallTest:TestAnAnalysisItemThatRunsAlreadyIsRestarted` failed in 2 of 3 full tier 2 runs ("the analysis item OcuDocket Analysis did not start") and passes alone. Check whether it is linked to S-2 (does it re-run the install end, or restart the container with a capture flag?); if not linked, record it as a flake with evidence (the lead files it) rather than changing it.
  - Linked, not a flake: on HEAD `ApproveTest` + `MinimumDaysTest` then `AfterInstallTest` fails "the analysis item ... did not start" every time (green alone); `MinimumDaysTest` leaves the real shipping rule decision's analysis running. `ShippingRuleCase.ClearDecision`, called at the end of `MinimumDaysTest` and `MinimumDaysFlowTest`, clears it: 0 open processes and `AfterInstallTest` green behind it. It costs about 1 minute in each class (timeouts are the lead's to check).
- [x] [Smoke] S-4: in the same tier 3 run, Epic 13's `ci/tier3/shipping-rule.test.sh` failed "stays: the recompute or the reconcile was not applied" and "settled: the recompute or the reconcile was not applied" (after relax-14 applied and the minimum days read 14, so the command path through `Flow/Approve.cls` with DW-418 and the minimum-days recompute are in scope), then its restore hit a Docker error. Reproduce on one stack; decide whether it is this story's (DW-418's failed path, the eighth KPI's rebuild) or an inherited/environment failure, with evidence.
  - Not this story's and not reproduced: `ci/tier3/shipping-rule.test.sh` is green (0 fails, 18 PASS) on its own stack on the Epic 13 tree, on this story's HEAD, and on the working tree; the lead's red run had a host load of 240 to 390 and a Docker kill error. Left for the lead's full run to confirm.
- [x] [Smoke] Proof for S-1..S-4: the FULL `ci/tier.sh 2` and the FULL `ci/tier.sh 3` each green on one stack (as CI runs them), plus the story's own tests on a fresh stack. Done 2026-12-09, lane `epic-16b`, one stack each, torn down: tier 2 (91 classes, 881 methods, 16 scripts) `tier_seconds=1247`, then again on the final tree `tier_seconds=1236`; tier 3 (11 classes, 71 methods, 7 scripts) `tier_seconds=3167` on the tree before the review's last patch (that patch changes only `ShippingRuleCase.Restore` and one assertion of `ShippingRuleTest`, which no tier 3 class or script runs). Both tiers fresh installs (`attempt=1`). The story's own and touched classes (`ShippingRuleTest`, `MinimumDaysTest`, `MinimumDaysFlowTest`, `ApproveTest`, `AfterInstallTest`, `WithdrawTest`, `settings.test.sh`, `minimum-days.test.sh`, `shipping-rule.test.sh`) ran inside those full runs.
  - Done: the full tier runs above (rework 2b); the targeted repro of each item ran on one stack before and after the fix (see each item). [lead, 2026-12-09: replaces the stale "Open on purpose" note]

**Rework iteration 2 brief (lead, smoke trigger; scope: S-1..S-4 only; do not re-derive the rest of the story):**
- Measurements already taken (logs in the session scratchpad `<tmp>/claude-501/s/851417473519/scratchpad/`): `e16-tier2-v3.log`, `e16-tier3-v3.log`, `f16y-order.log` (each tier 2 class in order with the stored minimum days after it: all 21), `f16y-scripts.log` (the minimum days read 21 before `ci/tier2/settings.test.sh` and 14 after its first `ci/stack.sh restore`; the earlier scripts dashboards..on-time each read 21).
- S-1 ruling (orchestrator): Epic 13's helper `src/OcuDocket/Test/Api/ShippingRuleCase.cls` (`SetMinimum`/`Restore`) MAY be fixed: Epic 13 has merged and its tests are free. List it as a footprint extension in the spec. Fix the cause (the stale cube after the minimum days changed outside a command), not ApproveTest's assertion.
- S-2 ruling (orchestrator): find out whether a reset (restore) returns every setting to its install value. If it does not, that is a PRODUCT defect against Story 16.2's AC ("a reset after a change: every setting has its install value"): fix it in this rework and pin it with a test. Either way, record the evidence (what the saved copy holds, when it is taken, what restores it) in `## Design Notes`. Measurement leads: the saved copy is `$D/ocudocket/saved/`, taken by `docker/before-start.sh` on a start with the flag `capture` (`capture-time` and `reset-number` files beside it change on every capture), and put back on `restore`. Read `capture-time`/`reset-number` (through `ci/stack.sh session` or `docker exec` into the stack's own container) at class and script boundaries to see whether and when a recapture happens; a recapture while the minimum days or a setting is not the install value would explain a restore to 14. Which test or script triggers a capture (an install end re-run, a `reload`, a restart with the flag) is the thing to find.
- S-3: decide link-or-flake with evidence (is `AfterInstallTest:TestAnAnalysisItemThatRunsAlreadyIsRestarted` linked to the S-2 mechanism?). Do not change `AfterInstallTest` unless it is linked.
- S-4: reproduce Epic 13's `ci/tier3/shipping-rule.test.sh` on its own stack, decide with evidence whether this story causes it; fix if so. Its restore hit a Docker error in the lead's run (a dead-container condition of the host); judge the two "was not applied" failures separately from that.
- Do NOT change product behavior for the retro's A-2 (whether the minimum days accept any whole number).
- Never edit an existing Flow class other than `Flow/Approve.cls`, an existing engine module or contract file. Epic 12 still holds `Flow/{Reconcile,Action,Executor,Recompute,Feed,Press}.cls`: if a fix needs one of them, HALT with an intent gap naming it.
- Docker and the host: the host load is high. Run ONE stack at a time and tear each down before the next, with `OCD_STACK_LANE=epic-16b OCD_STACK_CAP=8` and `TMPDIR` set to the scratchpad. Two dead containers named `ocd-epic-16-tier3-iris-1` and `ocd-epic-16-shiprule93987-iris-1` are being removed by the daemon: never touch them, never reuse those names. A docker command that hangs (`docker ps` over 10 s, a `down` that times out): set the spec `blocked` with `TOOLING: docker hang` and return; no retry loops. The FULL `ci/tier.sh 2` and `ci/tier.sh 3` runs are NOT yours: the parent runs them after you return. Your proof is the targeted repro of each item on a fresh stack, before and after the fix, plus the story's own unit tests that you touch.
- Known, not this story's: one `ExecutorTest` timing method red on hosted runners only (Epic 12); DW-489 (an `ApproveTest` first-run flake).
- When an item is decided, tick it in `## Tasks & Acceptance` with the evidence in one or two lines; write the Rule 19 `mutation:` line for every pinning test you add or change under `## Verification`.

**Rework iteration 2 status (blocked):**
Blocking condition: TOOLING: docker hang
- `ci/stack.sh up --name r2a` (lane epic-16b) took 25 minutes to get its image and container (host load average 240 to 390, other worktrees' `down -v` calls running 5 minutes and more), the IRIS inside never finished starting, then `docker ps` answered after 18 to 20 s and `ci/stack.sh down --name r2a` timed out at 170 s. The container `ocd-epic-16b-r2a-iris-1` is left `Exited (137)` and its folder `ocd-epic-16b-r2a` stays in the scratchpad `ocd-stacks`; it needs a `ci/stack.sh down --name r2a` (lane epic-16b) once the daemon answers.
- S-1 source change made, not yet run: `src/OcuDocket/Test/Api/ShippingRuleCase.cls` builds the cube `OcuDocketShippableStock` again in `Restore` when a `SetMinimum` write changed the minimum days (footprint extension, orchestrator's S-1 ruling). S-2, S-3 and S-4 are not started; nothing is measured.

**Rework iteration 2b brief (re-dispatch 2026-12-09, after the Docker pause; supersedes the iteration 2 brief where they differ):**
- Scope: the unchecked `[Smoke]` items S-1..S-4 and their proof item, nothing else. The one uncommitted edit in the tree, `src/OcuDocket/Test/Api/ShippingRuleCase.cls` (the S-1 fix: `Restore` rebuilds the shippable-stock cube after a `SetMinimum` write; unverified), stays: verify it and fix it if it is wrong. It is a footprint extension (orchestrator's S-1 ruling).
- Docker is healthy again. Raise the stack cap per call with `OCD_STACK_CAP=8`; lane `OCD_STACK_LANE=epic-16b` for every stack; `TMPDIR=<tmp>/claude-501/s/851417473519/scratchpad`. One stack at a time, torn down as soon as you are done with it. Never reuse the names `ocd-epic-16-tier3` and `ocd-epic-16-shiprule93987`. The earlier pass left the stack `r2a` (lane `epic-16b`, folder `ocd-epic-16b-r2a` under the scratchpad's `ocd-stacks`, volume `ocd-epic-16b-r2a_durable`): remove it first with `ci/stack.sh down --name r2a`. Helper scripts `r2-class.sh` and `r2-cap.sh` are in that scratchpad (read, copy to your own names). Lead measurements: `e16-tier2-v3.log`, `e16-tier3-v3.log`, `f16y-order.log`, `f16y-scripts.log` in the same scratchpad.
- The FULL `ci/tier.sh 2` and the FULL `ci/tier.sh 3` are the parent's proof runs, made after you return. Your proof is the targeted repro of each of S-1..S-4 on a fresh stack before and after the fix, plus the story's own tests you touch. Do not start a full tier run.
- S-2: if a reset does not return every setting to its install value, that is a PRODUCT defect against Story 16.2's AC: fix it and pin it with a test. Either way record the evidence (what the saved copy holds, when it is taken, what restores it) in `## Design Notes`.
- S-1 ruling: fix the stale cube, never ApproveTest's assertion. S-3: change `AfterInstallTest` only if linked to S-2. S-4: reproduce `ci/tier3/shipping-rule.test.sh` on its own stack; fix if this story causes it.
- Do NOT change product behavior for the retro's A-2 (whether the minimum days accept any whole number). Never edit an existing Flow class other than `Flow/Approve.cls`, an existing engine module or contract file; Epic 12 holds `Flow/{Reconcile,Action,Executor,Recompute,Feed,Press}.cls`: if a fix needs one, stop and say which (an intent gap).
- AD-3 (amended on Epic 12's branch): instants only from `Core.Clock.Now()`; `Core.Clock.Ticks()` is for durations only; write no new test that asserts a deadline on the whole-second `Press.Seconds()`.
- A docker command that hangs (`docker ps` over 10 s, a `down` that times out): report it and stop (the parent sets the spec `blocked` with `TOOLING: docker hang`); no retry loops, and no container or image removal while Docker is unhealthy. HTTP 401 "OAuth token revoked": report `TOOLING: api-401` and stop.
- Known, not this story's: one `ExecutorTest` timing method red on hosted runners only (Epic 12); DW-489 (an `ApproveTest` first-run flake).

### Review Findings

Code review 1 (2026-12-08, full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). Each line: severity | fix-risk | footprint | spec-status. Every patch below was applied in the review pass; the evidence and the mutation lines are under `## Verification`, "Code review 1 additions".

- [x] [Review][Patch] The decision count's whole host is the live region, so the count, its line and the "Changed" pill are announced on each load and change; the region is a second mechanism (`StatusHostDirective`) that `StatusComponent`'s nesting check and the static scan cannot see. Limit the region to the notice with an `ocu-status` in the count's template, drop the directive, and make the "nothing in the count slot" assertions read "only the empty region" [web/src/app/decision-count/decision-count.component.ts:22] — med | med (six files, two of them Epic 11 specs) | in-story | clear (DW-371 task: the notice block inside an `ocu-status`)
- [x] [Review][Patch] "Try again" on the row's failed or no-answer notice reads the list again but leaves the same failure notice standing, so it looks broken; the sibling views drop the press view once the read answers (`decision-view.component.ts` `retry`, `todo-strip.component.ts` `retry`) [web/src/app/settings/settings-panel.component.html:69-72] — med | low | in-story | clear (EXPERIENCE "Try again" row; "Try again" still only reads the list)
- [x] [Review][Patch] `expectKept` never ties a notice or progress line to a region that stood at the first render, so a notice in a region created with it passes the eight-view cases [web/src/app/shell/status-regions-views.spec.ts:56] — med | low | in-story | clear
- [x] [Review][Patch] The no-answer notice's "Try again" is never pressed in a test, so a re-send there (the most harmful case, outcome unknown) passes every test (AC 5) [web/src/app/settings/settings-panel.spec.ts:304] — med | low | in-story | clear
- [x] [Review][Patch] The Settings view's load region (loading line, failed load, "Try again") has no node-identity case [web/src/app/settings/settings-panel.spec.ts:143] — med | low | in-story | clear
- [x] [Review][Patch] The journey puts nothing back when a round fails after the change to 14, so a reused stack stays at 14 and every rerun fails its precondition (it happened at the implement stage) [web/browser/settings.spec.ts:95] — low | low | in-story | clear
- [x] [Review][Patch] The gallery "late answer changes nothing" checks assert before the late answer reaches the page, and a comment claims more than the assertion [web/components/press-deadline.spec.ts:110-116,143-146] — low | low | in-story | clear
- [x] [Review][Patch] The comment "no refresh" after a late Approve answer has no assertion [web/src/app/decisions/press-deadline.spec.ts:68] — low | low | in-story | clear
- [x] [Review][Patch] A reference figure (70,248 units) is restated in a unit stub; only the moved id is asserted [web/src/app/settings/settings-panel.spec.ts:34] — low | low | in-story | clear
- [x] [Review][Patch] `PressLock`'s class doc says no action starts while another one's answer is due, but `run` lets the lock go at the limit while the call may still be out [web/src/app/shell/press-lock.ts:16-20] — low | low | in-story | clear
- [x] [Review][Patch] Dead `&&` operand in the gallery stub of the settings list [web/components/settings.spec.ts:52] — low | low | in-story | clear
- [x] [Review][Patch] The role scan misses `[attr.role]="'status'"` and the other live roles (`alert`, `log`) [web/tools/status-hosts.test.mjs:110] — low | low | in-story | clear
- [x] [Review][Defer] `SettingsPress` repeats `ConfirmPress`'s skeleton (`view`/`current`, `change`/`send`, `failed`, `show`; the busy, error, stale-epoch and no-answer-yet ladder is now written three times) and imports `refused`, `stopped` and `HomeNoticeValue` from `web/src/app/decisions/` [web/src/app/settings/settings-press.ts:49-99 vs web/src/app/strip/confirm-press.ts:59-151] — deferred: med | med | in-story | spec-bound ("built like `ConfirmPress`"); Rule 2 copy the spec forces, routed to burndown on DW-357, whose reopen_if (a settings press that imports press parts from `decisions/` or copies the skeleton) fired; Epic 11 retro A-1 names this story, but its bullet was never added to Story 16.3
- [x] [Review][Defer] The todo strip's orphan Confirm notice (`ocu-confirm-notice class="alone"`) creates its own region together with its notice [web/src/app/strip/todo-strip.component.html:17,30] — deferred: low | med | in-story | clear; the same ruled root cause as DW-476 (the strip's DOM shape is pinned by `strip.spec.ts`, which the rulings bar), recorded as an occurrence there

Rejected:
- `low` The KPI grid's region sits inside the section that a ready answer with no KPIs removes (`kpi-grid.component.html:1`): reaching it needs an empty KPI list followed by a failed refetch, and the fix restructures the section.
- `false` The late-settle case of `press-lock.spec.ts` cannot fail without the `over` guard: the guard has no observable effect (the release is idempotent and a promise resolves once); the case pins the observable contract.
- `false` The pack-first assertions never run on this branch: the spec asks for them only where `/v1/strip` serves the job (Epic 15's); making them unconditional edits the spec.
- `false` The in-place and todo-strip identity cases capture after the region exists: the residual is DW-476 (ruled outside this story).
- `false` Mutation lines missing for sub-claims of AC 4 and AC 5: Rule 19 asks one demonstrated mutation per AC, and each AC's recorded line names what was run; the new no-answer pin below gets its own line.
- `false` The QA spec files are untracked: the lead commits them with the review's patches (Rule 16 rework or bookkeeping commit).
- `low` After an applied change the old pick is offered for the length of one status read and one list read; a press in that window is refused and writes nothing; the fix adds a branch.
- `false` A second changeable setting would repeat the minimum-days radios, or a list with no current choice would leave a dead control: the contract and PRD FR-33 serve one changeable setting with exactly one current choice.
- `low` If changes stop while the PUT is out, the progress line goes with the control until the answer: needs a stop inside the press's seconds, and the banner explains; the fix adds a branch.
- `false` A 400 is shown as no answer: the screen sends only served choices against the served current one, and the matrix maps any other error to no answer.
- `false` `run` could answer `busy` after the progress view is set: the busy check and the call to `run` happen in the same synchronous turn.
- `false` The guide gets no Applied event for a press applied after the 65 s limit: by design, as for the no-answer path; the screen claims no outcome it does not know.
- `false` The in-place region is created with its failure notice: DW-476, routed outside this story by ruling.
- `false` `display: contents` drops the role: measured in this review, Chromium 159's accessibility tree (CDP `Accessibility.getFullAXTree`) keeps a `display: contents` element with `role=status` as a status node, not ignored, with `live=polite`; current Firefox and Safari also expose such an element.

Code review 2 (2026-12-08, re-review of the DW-418 rework, iteration 1; full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; diff `1ef75eca..HEAD`, source only). Each line: severity | fix-risk | footprint | spec-status. Every patch below was applied in the review pass and run on the throwaway stack `e16r3` (steps `1 2a`), since torn down; the evidence and the mutation line are under `## Verification`, "Code review 2 additions".

- [x] [Review][Patch] A failed Approve queued its reconcile at once, so the reconcile's raise made the product close the spent issue before the issue read workflow action triggered; the analysis process then waited 30 s, reported nothing and ended in error (measured on HEAD: "did not read workflow action triggered within 30 seconds, so the result of its workflow action was not reported", then `ErrBPTerminated`). `Fail` now takes the record's `issueUid` and calls `AwaitAction` before `QueueReconcile`, as the done path does (AD-9) [src/OcuDocket/Flow/Approve.cls:114-120] — high | low (one call and one argument; the failed path waits as the done path does) | in-story | clear (AC 11 still holds; AD-9 binds)
- [x] [Review][Patch] The zz-break test accepted `closed` without checking that the analysis process reported the failure, so the race above passed green (HEAD: 150 asserts, 0 failed, with the timeout in the event log). It now takes a log mark and asserts, through `AssertAnalysisReported(logMark, "failure")`, that the process reported the result once as a failure and logged no error [src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls:497,517] — med | low | in-story | clear
- [x] [Review][Patch] Each failed case's queued reconcile ran while the next case wrote its records (first run on a fresh `e16r3`: the unlisted case's Approve was refused `not-open` right behind the reconcile the optionless case queued, which made DW-489 more likely); `Clean` now first settles every reconcile queued since the class started (`RecomputeTest.Settle`) [src/OcuDocket/Test/Flow/ApproveTest.cls:79,135-137] — med | low | in-story | clear (Rule 19 hermeticity)
- [x] [Review][Patch] The `ApproveFlowTest` class doc still said the zz-break issue ends in workflow action error, and the status loop wrote the product's status words instead of `Issues.#ActionError` and `#Closed` [src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls:10-12,510-516] — low | low | in-story | clear

Rejected (code review 2):
- `low` `SentSince` also counts a Reconcile the reconciler timer sends: the timer queues only while a record waits, which in `ApproveTest` is the unlisted case's ~50 ms, and no timer Reconcile was sent in three full runs on `e16r3`; the fix adds a parameter to a shared helper outside this task's grant. reopen_if: an `ApproveTest` case window holds a Reconcile header from `OcuDocket Reconciler`.
- `false` Failed routes with no reconcile assertion of their own (entry refused, answer sentence, not put back): they share the three `Fail` call sites, each pinned and each with a recorded mutation.
- `false` The not-put-back path queues a reconcile while changes are stopped: AD-10 lets the reconcile go on while changes are stopped, and AD-7 asks for it after a candidate write.
- `false` A refusal after the product call queues no reconcile: a refusal writes nothing (AD-10), and the timer's `FailDue` queues one for a listed open record whose issue is spent.
- `false` `Failed` throwing would skip the reconcile: no reachable exception is shown; every call in it returns a status.
- `low` The unreadable-record route has no issue uid and so does not wait: it is reached only on a non-404 read failure of the data API, and the fix is an issue lookup by record uid (a new branch).
- `low` `Approve.Fail` copies `Confirm.Fail` (Rule 2): after the patch they differ by the wait a decision's workflow task needs (a job's issue has none, AD-19); one shared `Fail` would go in `Action.cls`, held by Epic 12.
- `low` Story 10.5's matrix row and the spine's open-risk row on DW-418 still describe the old failed path: the first is a closed story's record that the DW-418 ruling superseded; the second is the lead's to update (Rule 20).

Code review 3 (2026-12-09, re-review of rework iteration 2, S-1..S-4; full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; diff `e2c5b55c..HEAD` (10c87bdc), source and CI only). Each line: severity | fix-risk | footprint | spec-status. Every patch below was applied in the review pass and run on the throwaway stack `e16r4` (a default install, as the tiers use), since torn down; the evidence is under `## Verification`, "Code review 3 additions".

The previous round's items:
- S-1, fixed at the cause. The measured cause is a harness write, not a product defect: `HoldMinimum` wrote 14 through the data API over a cube built at 21, and the leave-as-is Approve's own recompute rebuilt the cube (AD-5) and reported the move (only `OcuShippableUnits` moved, 53123 to 70248). No command writes the setting that way. `SetMinimum` is the one helper every outside write goes through (`HoldMinimum`, `ReleaseMinimum`, the class, `ci/tier3/shipping-rule.test.sh`), so the rebuild belongs there. It puts back what it changed: the days, and a cube built at those days on the as-of date that the tiers' installs and `ListsCase` share. DW-489's leave-as-is half fits the same cause (occurrence appended, inference).
- S-2, fixed. The saved copy holds 21 (`capture-time` unchanged across restores, `reset-number` +1 each, 21 and no hold note after each restore). The 14 came from the hold of `LoadHeads` after the restore. Every hold is now released on every path: in `MinimumDaysTest` through `UnloadHeads`; in `Stage` directly, or through `IssueKpiFixture.Load`'s own `Unload` when the load fails; and in `settings.test.sh` also when `LoadHeads` fails (patch below).
- S-3, fixed; the link is shown. A repro pair proves it: `AfterInstallTest` is red behind `MinimumDaysTest` without `ClearDecision` and green with it. It was re-run green here on the patched cleanup, and so was `WithdrawTest` behind `MinimumDaysFlowTest`. The cause is not the S-2 restore mechanism but the leftover of these classes' own presses. `ClearDecision` clears the shipping rule KPI's issues and the kind's one record, the same set `ShippingRuleCase.Clean` already clears. On the tiers' step 0 installs the install holds none of its own. A head cube still counting the deleted record re-raised nothing within 150 s (measured).
- S-4, environmental, and the evidence supports it. The lead's red log (`e16-tier3-v3.log`) shows `shipping_rule_seconds=1230`, against 171 in the green run. The session reads around the two failed gate sends answered, and the restore then failed with a Docker daemon kill error ("did not receive an exit event"). Which wait ran out is not recorded, because `gate()` prints only "error". It would be real if it recurred on a host whose `docker ps` answers within 10 s.
- Proof, sound. The implement-stage review's last patch removed the `Restore` rebuild and its process-private flag. The flag was set in `SetMinimum` and killed in `OnBeforeAllTests`, and only `Restore` read it. No tier 3 class or script calls `Restore`, so the tier 3 run of 3167 s stands for that patch. This review's own patches do reach tier 3 (`ClearDecision` and `Analyzing` through `MinimumDaysFlowTest.Unstage`). `MinimumDaysFlowTest` and `WithdrawTest` were re-run green, and the lead's full tier 3 covers `ci/tier3/minimum-days.test.sh`.

- [x] [Review][Patch] `Analyzing` stopped waiting on an issue that waits on its workflow task even before the task's id is written. `ClearIssues` closes such an issue only when the id is written (`HoldsTask`), so it would delete the analysis that a process still waits on, which is the S-3 condition. The wait now ends on the cleaner's own close condition. [src/OcuDocket/Test/Api/ShippingRuleCase.cls:147] — low | low (one conjunct) | in-story | clear
- [x] [Review][Patch] `Analyzing` repeated `IssueKpiFixture.LatestAnalysis`'s query and the product's status words (Rule 2). It now calls that query and uses `Issues.#Ended` and `#EndedBad`, so an analysis that cannot be read now counts as still being analyzed, not as idle. [src/OcuDocket/Test/Api/ShippingRuleCase.cls:148-149] — low | low | in-story | clear
- [x] [Review][Patch] When `LoadHeads` failed after `HoldMinimum` wrote 14, `settings.test.sh` left 14 and the hold note: the trap puts back only the install's record, and `shippable-stock.test.sh`, which does not restore first, then reads 14. `ReleaseMinimum` (a no-op with no note) now runs whatever `LoadHeads` answered. [ci/tier2/settings.test.sh:91] — low | low | in-story | clear
- [x] [Review][Patch] `OnAfterAllTests` restarted the weather item before `UnloadHeads` put the install's steps back. The item's first attempt recomputes at once, so on a stack where it ran, a recompute at 21 with step 2a on wrote the shipping rule record again after `ClearDecision`. The steps now go back first. On the tiers' step 0 stack the item is added disabled and `Wake` does nothing. [src/OcuDocket/Test/Flow/MinimumDaysTest.cls:152-153] — low | low (two lines swapped) | in-story | clear
- [x] [Review][Patch] The class doc of `MinimumDaysTest` did not say that the class deletes the shipping rule decision's record, issues and analyses (Rule 14). [src/OcuDocket/Test/Flow/MinimumDaysTest.cls:14-19] — low | low | in-story | clear
- [x] [Review][Patch] Rule 19: the "Rework 2b mutations" lines lacked the `mutation:` label, and the line under the new `AssertNotEquals` credited a mutation that turns a different assertion red (the `AssertNotEquals` is a precondition). Both are corrected under `## Verification`. — low | low | in-story | clear
- [x] [Review][Defer] `ClearDecision` returns nothing. When its polls run out, or a read or `RecomputeTest.Settle` gives up, it deletes the issue under a running analysis silently, and only a later class (`AfterInstallTest`, `WithdrawTest`) notices, which blames that class. [src/OcuDocket/Test/Api/ShippingRuleCase.cls:126-136] — deferred: med | med (a void helper becomes a status, with two callers and an assertion in the tier 3 test; the new failure path needs a tier run to show it adds no flake) | in-story | clear; re-review, so DW-505 is routed to burndown (no later Epic 16 story in the tracker)
- [x] [Review][Defer] `MinimumDaysTest.TestAChangeTo14IsAppliedLoggedAndEveryFigureFollows` failed "the state version moved once" in 3 of 3 runs on a fresh default stack, with no class before it (HEAD once, the patched tree twice). The reconcile that the 21-to-14 recompute queues withdraws Epic 13's real shipping rule decision, which `OnBeforeOneTest`'s `Put(21)` raised, and answers `changed=1` 1.1 s after the press. It is green in both full tier 2 runs (order and timing). [src/OcuDocket/Test/Flow/MinimumDaysTest.cls:351] — deferred: pre-existing (Story 16.2's method, unchanged here, exposed by the Epic 13 merge) | med | med | in-epic | clear; DW-506 routed to burndown. It is a risk for the integrate-forward tier 2 run.

Rejected (code review 3):
- `false` `ClearDecision` leaves the head cube counting the deleted record, so the product's minute task raises the issue again (three layers). Measured on HEAD: after `MinimumDaysTest`, 0 issues, analyses, open processes and open tasks at +0, +75 and +150 s; after the patched `MinimumDaysFlowTest`, 0; `AfterInstallTest` and `WithdrawTest` green behind them.
- `low` `settings.test.sh` releases to 21 before `Quiet`, whose recompute then raises the real decision during the version checks. The press 21 to 14 withdraws the record seconds later, long before its analysis (about 55 s) reaches its task, so it is never listed during steps 2 to 4. This is the state the script ran in before Epic 13's hold existed. 45 PASS on `e16r4` and in both full tier 2 runs. Moving the release would restructure `steps_on` (two callers).
- `low` A cube build that fails after the write is later answered OK by `SetMinimum`'s early return. The first failing call returns the error (the class stops, the test fails, or `HoldMinimum` releases), so a stale cube only follows a red. A guard needs the stale flag the implement-stage review removed.
- `low` A closed issue with no analysis, or an analysis waiting while its issue is not in the workflow, keeps `Analyzing` at 1 until the polls run out. The wait is bounded, measured calls ended early (50 to 100 s), and the fix adds status branches.
- `low` A failed issue query in `Analyzing`, and `WaitsOnWorkflow` raising inside `ClearDecision` with no `Try`: both need a product table that the `_SYSTEM` session cannot read. Neither has been seen.
- `low` `ClearDecision` is skipped when `Original` is "" or "?", or runs with mark 0 when `Stage` never ran. The first happens only when the settings cannot be read at class start, and then every test fails first. The second costs at most 20 s a poll, and only while an issue is analyzed.
- `low` `Stage` and `steps_on` ignore whether `ReleaseMinimum` worked, and the release overrides the fixture's documented hold. Both callers need 21 (the press from 21, the script's 21 check) and say so where they call it. A failed release fails the next step loudly ("not-open", "the install's minimum days are '14'"). `CandidateKpiFixture` is outside this rework's files.
- `low` `Restore` builds the cube on `ListsCase`'s as-of date before the install's date is put back. The tiers install on the owner-fixed default, 2026-12-11, which `ListsCase` sets, and every own cube a test recompute builds behaves the same way in `ListsCase.Restore`. It would be real for a tier run on an install with another as-of date.
- `low` The class headers of `ShippingRuleCase` and `CandidateKpiFixture` do not mention the build or the clear. The docs of `SetMinimum` and `ClearDecision` state both. The header is shared with Epic 12's concurrent edit (overlap note), and the fixture is outside this rework's files.
- `false` The implement stage ran the full tiers and ticked the proof while a sub-bullet still says "Open on purpose". The proof runs exist (`e16-2b-tier2.log`, `e16-2b-tier2b.log`, `e16-2b-tier3.log`). The stale sub-bullet is the lead's bookkeeping, not code.
- `false` The tier 3 proof was taken before the last patch, which also changed `SetMinimum`. The change in `SetMinimum` was the process-private flag that only `Restore` read; see "Proof" above.
- `false` The S-3 tick says "linked" although the cause is not the S-2 mechanism. The link shown is to the classes' own leftover (see S-3 above); the wording is spec text.
- `false` The S-4 decision rests on non-reproduction alone. The lead's red log carries the timing and the Docker daemon error (see S-4 above).
- `false` The AC-level mutation lines were not checked by the verification-gap layer (out of its line range). This diff changes no AC's pinning assertion.


**Rework iteration 3 (lead, 2026-12-09; trigger: fresh check red; scope: these two items only, test code only):**
- [x] [Smoke] DW-506: the lead's fresh-environment check (fresh default stack `f163r`, the rework's changed classes `ShippingRuleTest`, `AfterInstallTest`, `MinimumDaysTest`, forward then reversed) is red on `OcuDocket.Test.Flow.MinimumDaysTest:TestAChangeTo14IsAppliedLoggedAndEveryFigureFollows` "the state version moved once" in BOTH orders (`ShippingRuleTest` 7/7 and `AfterInstallTest` 15/15 green in both). Code review 3 measured the cause: the reconcile the 21-to-14 recompute queues withdraws Epic 13's real shipping-rule decision (raised at 21 by `OnBeforeOneTest`'s `Put(21)`) and moves the state version again about 1.1 s later. The product is right (AD-7: a recompute queues the reconcile); the test's oracle is wrong. Fix the TEST so it is self-contained on a fresh stack (Rule 19): for example settle the queued reconcile before counting, or assert the press record's own state version, or keep the real decision from being raised by the test's own setup. It must stay a real pin: name the mutation (for example the command moving the version twice itself) and observe it red. Evidence: `<tmp>/claude-501/s/910604696282/scratchpad/fresh-163r.out`.
  - Done (rework 3): the cause was not the test's count alone. The recompute that the change runs inline (`Action.RecomputeAfter`) withdraws the real shipping rule decision that the class's own setup raised at 21 and queues a reconcile that closes its issue; that reconcile runs on a second job and moved the version before the command's own `State.Moved` in the measured run (press record `<reset>-6` against `number` 4; the Ens headers show the reconcile delivered while the command ran). So neither `number + 1` right after the send nor the press record's version is a fixed value while the decision stands. `TestAChangeTo14...` now clears the decision first (`ClearDecision(+..Mark)`, then `Settle()`), settles the reconcile after the send (`RecomputeTest.Settle(mark)`), and asserts the version moved exactly once, as before. Green alone on a reloaded stack and in both orders on fresh `e16r5`; mutation under `## Verification`, "Rework 3 additions".
- [x] [Smoke] DW-505: `ShippingRuleCase.ClearDecision` returns nothing: when its polls run out (or a read or `RecomputeTest.Settle` gives up) it deletes the issue under a running analysis silently, and only a later class notices. Make it return a `%Status` (or fail its caller's assertion) when it gives up, and have its callers (`MinimumDaysTest.OnAfterAllTests`, `MinimumDaysFlowTest`) assert or report it. Keep the edit additive (Epic 12 also edits `ShippingRuleCase.cls`).
  - Done (rework 3): `ClearDecision(mark, polls)` returns a `%Status`: an error when the last check still found an issue being analyzed, when `Analyzing` could not read the issues (new `Output sc`), or when `RecomputeTest.Settle` (now `As %Status`, an error while messages were unprocessed after its 20 s or when the headers cannot be read) gave up on the last poll; it clears in every case. `MinimumDaysTest.OnAfterAllTests` adds it to its status (the manager logs it against the class), `MinimumDaysFlowTest.Unstage` returns it and the test method asserts it, and `ci/tier3/minimum-days.test.sh`'s cleanup trap prints a FAIL line and a non-zero exit when `Unstage` did not answer ok. Pin: `ShippingRuleTest.TestClearDecisionAnswersAnErrorWhenAnIssueIsStillBeingAnalyzedAndOkWhenNothingIs`; mutation under `## Verification`.
- [x] [Smoke] Proof: the story's changed classes on a fresh stack, forward and reversed (`ShippingRuleTest`, `AfterInstallTest`, `MinimumDaysTest`), all green, and `MinimumDaysFlowTest` plus `ci/tier3/minimum-days.test.sh` green on one tier 3 stack. The lead re-runs the full tiers at integrate-forward.
  - Done (rework 3), one fresh default stack `e16r5` (lane `epic-16b`, torn down) built from the working tree: forward `ShippingRuleTest` 8 of 8 (the new test included), `AfterInstallTest` 15 of 15, `MinimumDaysTest` 11 of 11; reversed `MinimumDaysTest` 11 of 11, `AfterInstallTest` 15 of 15, `ShippingRuleTest` 8 of 8. Tier 3 stack `e16t3` (default install, torn down): `Tier3.Flow.MinimumDaysFlowTest` 1 of 1 (its new Unstage assertion passed) and `ci/tier3/minimum-days.test.sh` `minimum_days_fails=0`, no cleanup FAIL line. `bash ci/static-checks.sh` rc=0. The full tiers are the lead's.

Lead's operating notes for rework iteration 3 (rules for this pass; they bind the handoff and every review layer):
- TEST code only: no product class, no Flow class, no engine module, no contract file. If a fix seems to need one, stop and report an intent gap naming it.
- DW-506: the fix must hold BOTH on a fresh default stack alone AND in the full tier 2 order (it was green there), and stay a real pin of "the press moves the version once" (Rule 19: name the mutation, apply it, observe red, revert, write the `mutation:` line under `## Verification`).
- DW-505: `ClearDecision` returns a `%Status` when its polls run out or a read or `RecomputeTest.Settle` gives up; its callers assert or report it.
- Epic 12 also edits `src/OcuDocket/Test/Api/ShippingRuleCase.cls` and `ShippingRuleTest.cls`: keep edits there small and additive (no reformatting, no reordering, no renames).
- AD-3 (amended on Epic 12's branch): instants only from `Core.Clock.Now()`; `Core.Clock.Ticks()` is for durations only. Write no new test that asserts a deadline on the whole-second `Press.Seconds()`.
- Proof, on ONE fresh throwaway stack: `ci/stack.sh up --name e16r5` with `OCD_STACK_CAP=8`, `OCD_STACK_LANE=epic-16b`, `TMPDIR=<tmp>/claude-501/s/910604696282/scratchpad`. Run `OcuDocket.Test.Api.ShippingRuleTest`, `OcuDocket.Test.Ops.AfterInstallTest`, `OcuDocket.Test.Flow.MinimumDaysTest` forward, then reversed, each class in its own call (the session lines are in `~/git/contests/contest-50/OcuDocket/.worktrees/.coordination/epic-16-prompts/freshcls.sh`; full class names are required; use the scratchpad above, not the one named in that script). Then `MinimumDaysFlowTest` and `ci/tier3/minimum-days.test.sh` on one tier 3 stack (see `ci/tier.sh` for how tier 3 is set up), or report exactly why not. Tear every stack down before returning (`ci/stack.sh down --name <name>`, same `TMPDIR`). Do NOT run the full `ci/tier.sh 2` or `3`. Never use the names `ocd-epic-16-tier3` or `ocd-epic-16-shiprule93987`; never touch another epic's stacks (`ocd-epic-12-*` and others).
- Docker: a docker command that hangs (`docker ps` over 10 s, or a `down` that times out): stop, set the spec `blocked` with `TOOLING: docker hang`, and return; no retry loops, and no container or image removal while Docker is unhealthy. HTTP 401 "OAuth token revoked": `blocked` with `TOOLING: api-401`.
- Rule 22 (U-152): treat an `rm` inside `sh -c`, `bash -c` or `docker exec` as held, like any `rm` on a computed path.
- Known, not this story's: one `ExecutorTest` timing method red on hosted runners only (Epic 12); DW-489 (an `ApproveTest` first-run flake).

Code review 4 (2026-12-09, re-review of rework iteration 3, DW-505 and DW-506; full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; diff `f4fc5e21..HEAD` (92828a00), test and CI code only). Each line: severity | fix-risk | footprint | spec-status. No stack was started: the patches below change comments, one error text, one assertion label and `## Verification` lines only. After them: `bash ci/tests/python-unit.test.sh` 976 tests green, `bash ci/static-checks.sh` rc=0.

The previous round's items:
- DW-506, fixed, and still a real pin. The count reads `number + 1` after `RecomputeTest.Settle(mark)`, so a second move by the command (or by the reconcile it queues) gives `number + 2` and is red: the settle waits before the count and cannot absorb a move. `press.StateVersion = StateVersion.Current()` right after it is red if the command did not move the version and the reconcile did. The mutation (`Changes.Handle` moving twice) was observed red on `e16r5` (`run-e16r5-...TestAChangeTo14...-235408.out`, "the state version moved once, with that reconcile run"). Self-contained: the test clears the real decision itself (`ClearDecision`, then `Settle()`), so it starts from the same state on a fresh stack and after any earlier class; green on fresh `e16r5` forward and reversed (11 of 11 each, outputs read). The full tier 2 order was not run in this pass (barred; the lead's integrate-forward run): see the deferred row below. The recorded cause in the Done note does not fit AD-10 as built: see the rejected row on it.
- DW-505, fixed. Every caller acts on the status: `MinimumDaysTest.OnAfterAllTests` adds it (the manager's `LogStateStatus` marks the class failed), `TestAChangeTo14...` and the new `ShippingRuleTest` method assert it, `MinimumDaysFlowTest.Unstage` returns it and its test asserts it, and the tier 3 trap prints a FAIL line and exits non-zero. No other caller of `ClearDecision` exists in `src/` or `ci/`. Every other caller of `RecomputeTest.Settle` (13 call sites: `RecomputeTest` 3, `ApproveTest`, `WeatherTest` 2, `HumidityTest`, `HumidityFiguresTest`, `MinimumDaysTest.Quiet`; `DataApiTest.Settle` and `ReconcilerTest.Settle` are their own methods) uses `Do`, so the status is discarded and the loop behaves as before; the one change is an early return on an unreadable header table, where it used to poll 20 s.
- Proof, sound. `ShippingRuleTest` 8 of 8, `AfterInstallTest` 15 of 15, `MinimumDaysTest` 11 of 11, forward and reversed on fresh `e16r5`; `MinimumDaysFlowTest` 1 of 1 and `minimum-days.test.sh` `minimum_days_fails=0` with no cleanup FAIL line on `e16t3` (outputs and `mdscript.log` read). `ShippingRuleTest` went from 7 to 8 methods by `TestClearDecisionAnswersAnErrorWhenAnIssueIsStillBeingAnalyzedAndOkWhenNothingIs`, the Rule 19 pin of DW-505: it belongs to this rework (mutation `Quit $$$OK` red in `run-e16r5-...ShippingRuleTest-235209.out`).
- Overlap with Epic 12: none textual. A three-way `git merge-file` of `ShippingRuleCase.cls`, `ShippingRuleTest.cls`, `RecomputeTest.cls`, `MinimumDaysTest.cls`, `MinimumDaysFlowTest.cls` and `minimum-days.test.sh` (base `0ffbdcac`) against both `origin/OCD-epic12` and the newer local `OCD-epic12` gives 0 conflicts, before and after this review's patches. Epic 12 adds five `RecomputeTest.Settle` callers, all `Do`. Semantic note: Epic 12 raises a second real step 2a decision (stop buying, at any minimum days); its `IssueKpiFixture.LoadHeads` quiets it (`QuietKinds`), and `MinimumDaysTest` loads through that fixture, so clearing only the shipping rule decision should still suffice after the merge (inference; the integrate-forward run confirms it).

- [x] [Review][Patch] Texts written for a narrower set of give-up causes than the code has: `RecomputeTest.Settle`'s doc did not name the unreadable-headers error; `ClearDecision`'s doc named only a class that ends at 21, not a test that clears before its press; its give-up text said the cleanup deleted the issue "under its analysis" when the issue may have had none; `Unstage`'s doc, `MinimumDaysFlowTest`'s assertion label and the tier 3 script's header named only two of the three give-up causes, and the header left out an `Unstage` that does not answer [src/OcuDocket/Test/Flow/RecomputeTest.cls:312, src/OcuDocket/Test/Api/ShippingRuleCase.cls:120,145, src/OcuDocket/Test/Tier3/Flow/MinimumDaysFlowTest.cls:135,205, ci/tier3/minimum-days.test.sh:15] — low | low (comments and two strings; the text the new test checks, "still being analyzed", is kept) | in-story | clear
- [x] [Review][Patch] Rule 19: the second DW-506 `mutation:` line named "the test as it was at HEAD", which is now the fixed test [spec `## Verification`, "Rework 3 additions"] — low | low | in-story | clear
- [x] [Review][Patch] Rule 19: the `not pinned` line said the `Settle` give-up of `ClearDecision` cannot be caused without a fault seam; a test can store a pending `Reconcile` header (`FeedHealthTest.MakeHeader`), so the reason is corrected (the branch stays unpinned: see the rejected row) [spec `## Verification`, "Rework 3 additions"] — low | low | in-story | clear
- [x] [Review][Defer] `TestAChangeTo14...` now asserts `ClearDecision(+..Mark)` before its press, so the class depends on the shipping rule KPI going quiet within 40 polls and runs the clear twice; the worst case is 40 x (3 s + a `Settle` of up to 20 s), not "40 polls of 3 s" as the residual-risk line says, and the full tier 2 order was not run in this pass [src/OcuDocket/Test/Flow/MinimumDaysTest.cls:321] — deferred: med (unverified) | med | in-story | clear; maybe-false: measured calls end in 50 to 100 s and fresh `e16r5` is green both orders; settled by the lead's integrate-forward tier 2 run (`MinimumDaysTest` green, its time, tier 2 under 30 minutes); DW-508 `wontfix-theoretical`

Rejected (code review 4):
- `low` The recorded cause of DW-506 (Done note, Spec Change Log: the reconcile "runs on a second job" and moved the version "before the command's own `State.Moved`") does not fit AD-10 as built: `OcuDocket Changes` has `PoolSize = 1`, `Action.QueueReconcile` queues the reconcile on that item (`Gate.Queue`), and `State.Moved` runs inside `Changes.Handle`, so a reconcile the command queued runs after it. The reading that fits one job: a reconcile queued earlier (by the setup's recompute, or by the reconciler timer, which queues one every 5 s while an open record waits to be listed) ran ahead of the command, which also fits code review 3's headers (reconcile 61 after command 54). No product defect is shown; the fix holds under either reading (the clear leaves no open record for the timer, and the settles bracket the press). The fix would edit the spec's narrative, so it is recorded here instead.
- `low` The `Settle` give-up of `ClearDecision` is pinned by no test (verification-gap): a test could store a pending `Reconcile` header with `FeedHealthTest.MakeHeader`, but it writes a fake header into the production's message store and waits 20 s on every tier 2 run, and the AC already has its demonstrated mutation (the still-being-analyzed branch). reopen_if: a tier run where `ClearDecision` answers OK while a `Reconcile` header after its mark is still unprocessed.
- `low` The callers' reporting (`OnAfterAllTests`, `Unstage`, the trap's FAIL line and exit code) is pinned by no test (verification-gap, acceptance-auditor): a tier 1 case with a fake `stack.sh` (as `ci/tests/tier.test.sh` has for `listed-install.test.sh`) could pin the FAIL line, but it is new harness code in a shared test file for three one-line forwards and a six-line trap; the spec's `not pinned` line records it.
- `false` Other version-counting methods of `MinimumDaysTest` keep the DW-506 race (`TestAStaleOldValue...` `Put(14)`, `TestASetThatFails...`) (verification-gap, blind-hunter): methods run in collation order, and after test 1's `OnAfterOneTest` `Put(21)` raises the record again, test 2 (`TestAChangeWhoseKpiRead...`, which counts no version) withdraws it, and AD-27 writes nothing for a withdrawn record before a restore, so `TestAStaleOldValue...`'s `Put(14)` withdraws nothing; the failed path of `TestASetThatFails...` neither recomputes nor queues a reconcile, and test 2's reconcile runs on the one change job before its `OnAfterOneTest` recompute returns. Before this rework test 1 did the withdrawing in the same way. Green in every recorded run (f163r, e16r4, e16r5).
- `false` The new `ShippingRuleTest` method's open issue gets a product analysis that the clear then deletes, leaving a waiting process (edge-case-hunter): `OcuDocket.Product.Analysis` refuses an issue whose impacted record cannot be read (`NoRecordMessage`; `zz-clear-record` is no record) before it writes an option or sends a task, so nothing waits; `AfterInstallTest`, which checks the analysis item, was green right behind it on `e16r5`.
- `false` `ClearDecision` deletes the record while the head cube still counts it, so the product raises the issue again, now in the middle of `TestAChangeTo14...` (blind-hunter): code review 3 measured no issue, analysis, process or task at +0, +75 and +150 s after such a clear, and the press's reconcile rebuilds the candidate cubes seconds later; green on `e16r5` both orders.
- `false` A throw inside `ClearDecision` skips the clear and the rest of `Unstage` while callers assume a full restore (edge-case-hunter): a throw is loud in all three callers (the test method's error, the manager's `LogStateStatus`, the trap's "no answer" FAIL line), and the same lines were skipped on a throw before this rework.
- `false` `polls` below 1 clears unchecked (edge-case-hunter): no caller passes it, and the answer is then an error that names 0 checks.
- `false` The second DW-506 mutation line was not re-applied in this pass (acceptance-auditor): the red was observed by the lead on `f4fc5e21`'s test, which is the patched test without the three lines (`fresh-163r.out`, both orders).
- `false` No mutation isolates the clear before the press from the settle after it (acceptance-auditor): Rule 19 asks one demonstrated mutation per AC, and the pin's mutation is recorded and observed.
- `low` On the poll where `Analyzing` first reads quiet, a `Settle` that gave up ends the loop (edge-case-hunter): the give-up is returned as an error (DW-505's ask), and polling on adds a branch and up to 15 minutes to a stuck run.
- `low` `Settle` and `Analyzing` do not read `%SQLCODE` after a failing `%Next` (edge-case-hunter, two rows): never seen on a `COUNT(*)` or a one-column read as `_SYSTEM`; each fix adds a branch.
- `low` `MinimumDaysTest.Quiet` drops `Settle`'s new status (blind-hunter): unchanged behavior, reached only by a reconcile stuck 20 s at class start, and returning it adds a failure path to the class's setup and to `settings.test.sh` with no tier run in this pass.
- Not filed (outside the rework range, not high; cr-rework): `ci/tier2/settings.test.sh` compares `/v1/status` with the answer's version after its 21-to-14 PUT (lines 337, 347, 360) with no settle of the reconcile that withdraws the real decision (blind-hunter). Unchanged here and green in every run (45 PASS on `e16r4`, both full tier 2 runs); if the integrate-forward tier 2 run goes red there, the cause is DW-506's.

## Spec Change Log

- 2026-12-09 (rework iteration 3, DW-505, DW-506): both items and the proof ticked with evidence (see each item). Test code only; edits to `ShippingRuleCase.cls` and `ShippingRuleTest.cls` are additive (a status on `ClearDecision` and `Analyzing`, one new test). The DW-506 cause differs from code review 3's reading: the second move is the reconcile of the change's own inline recompute, which can run before the command's own move, not a later one (see the item).

- 2026-12-09 (lead): rework iteration 3 of 3 opened, trigger fresh check (DW-506 red on a fresh stack, both orders); items DW-506, DW-505 (test code only). Status set to in-progress.

- 2026-12-09 (rework iteration 2b, S-1..S-4): S-1 to S-4 ticked with evidence (see each item and `## Design Notes`, "Rework 2b evidence"); the proof item stays open for the parent's full tier runs. Footprint extensions: `ShippingRuleCase.cls`, `ShippingRuleTest.cls`, `MinimumDaysTest.cls`, `MinimumDaysFlowTest.cls`, `ci/tier2/settings.test.sh`. No product class changed.

- 2026-12-09 (lead, re-dispatch after the Docker pause): status back to `in-progress` for rework iteration 2 (S-1..S-4). The earlier pass of this iteration was cut off by a Docker hang before verifying anything; its one uncommitted edit (`src/OcuDocket/Test/Api/ShippingRuleCase.cls`, the S-1 cube rebuild in `Restore`) stays in the tree for this pass to verify. The retro's A-2 (the four-value minimum days, U-150/U-153) is NOT in this story: it is Story 16.4.
- 2026-12-08 (lead, rework iteration 2 of 3, trigger smoke): the full suite on the tree merged with Epic 13 (5a489eab + DW-418) failed in tier 2 (ApproveTest leave-as-is moved; settings and shippable-stock scripts see minimum days 14 after a restore; AfterInstallTest in 2 of 3 runs) and tier 3 (MinimumDaysFlowTest, WithdrawTest, minimum-days.test.sh 409). Items S-1..S-3 added under Tasks & Acceptance with the lead's diagnosis.


- 2026-12-08 (lead, re-open for the gated task): Epic 13 merged and the branch integrated forward (5a489eab). The DW-418 task is now open as the only item of this pass (orchestrator: deliver it in 16.3, no re-own). Epic 13's retro heads-up (U-146, F-2): Epic 10's tier 3 fixture switches step 2a on, so kinds meet planted order lines with two unit prices: run `ApproveFlowTest`, `ConfirmFlowTest` and `CandidateReconcileTest` early.

- 2026-12-08 (lead, orchestrator ruling option 1, feature 91f5676c, after the implement stage's DW-371 intent gap): DW-371 goes ahead. Exception to the earlier rule: in `web/src/app/decisions/decision-detail.spec.ts` edit exactly the three role assertions (line 1588, lines 1916-1917) to read the role off the `ocu-status` region; edit nothing else there. `strip.spec.ts` stays untouched. The other spec files that read the role off the old hosts (`web/components/decision-detail.spec.ts:1099`, `web/src/app/shell/shared-components.spec.ts:237,408,479-480`, `web/components/shared-components.spec.ts:318,366-367`) get ordinary edits. Status reset to ready-for-dev for the re-dispatch.

- 2026-12-08 (lead, orchestrator rulings): DW-470's contract grant covers `contract/settings.json` line 111 only (the id `storm-look-ahead`); lines 69 and 83 arrive with Epic 13's merge. DW-370/DW-371's shell-wide edits are approved as additive (overlaps resolved at integrate-forward), but `web/src/app/decisions/decision-detail.spec.ts` and `web/src/app/strip/strip.spec.ts` are NOT edited (Epic 12 Story 12.3 splits them): put new tests in new spec files. DW-418 stays gated on Epic 13's merge; if Epic 13 is still unmerged when this story closes, the lead re-owns it to burndown.
- 2026-12-08 (implement dispatch, orchestrator rulings): DW-418 is NOT in this pass: Epic 13 has not merged, so `Flow/Approve.cls` and its tests are not touched and that task stays unchecked. DW-418 left for after Epic 13 merges (orchestrator ruling). New tests go in NEW spec files; the existing assertions in `decisions/decision-detail.spec.ts` and `strip/strip.spec.ts` must pass unchanged, and if the design cannot keep them passing the run HALTs with an intent gap naming the assertion. Stack rules: ONE throwaway stack at a time (`e163`, steps `1 2a`), torn down before the run returns; if `ci/stack.sh up` refuses with "There is no place for a new stack", run that one call with `OCD_STACK_CAP=8`; a docker command that hangs (`docker ps` over 10 s) sets the spec `blocked` with `TOOLING: docker hang`; no `npm install`/`npm ci` (a new third-party dependency is a veto item); known reds on this base, not this story's: `ci/tests/tier2/status.test.sh` (DW-465) and one `ExecutorTest` timing method (Epic 12). Never edit `web/src/**/log/**`. Report every non-footprint path changed as a footprint extension.

- 2026-12-08 (implement stage): DW-418 left for after Epic 13 merges (orchestrator ruling); `Flow/Approve.cls` and its tests are untouched and that task and its AC stay unchecked.
- 2026-12-08 (implement stage, in-stage decisions on the live-region design, DW-371):
  - `ocu-status` is the one region component (`web/src/app/shell/status.component.ts`). A region inside another region has no role, found by injection, so no `role=status` stands in another even where a component's own template holds a region (the buttons' progress swap inside a failure notice).
  - Existing assertions that are not editable (`strip.spec.ts`, and `decisions.spec.ts`/`decisions-transport.spec.ts` on `ocu-decision-count` having no child) fix three places: the decision count's host is the region (`StatusHostDirective` through `hostDirectives`, same file), the in-place region and the strip's container show a region only while a state (loading, failed) stands, and `ocu-confirm-notice` holds its own region so that a job that left the strip still has its notice as a direct child of the container. The three role assertions of `decision-detail.spec.ts` read `closest('[role="status"]')`, which is the count's host there; the other spec files read `closest('ocu-status')`.
  - `web/src/app/shell/session.spec.ts`: four sibling assertions (the notice stands before the button) read the region's next sibling (`closest('ocu-status')?.nextElementSibling`), because the notice now stands in a region that stands before the button. Nothing else changed in that file.
  - `Unavailable.reason` of `ocu-button-primary` is optional, so that a button can be unavailable with no words beside it (Design Note 7).
  - The Settings button is `ocu-button-primary` at its default size; the segments' fill is on the label, so contrast reads the text on the fill.
  - `ci/tests/install-tier-cli.test.sh` also pins that `settings.sh` runs `shippable-stock.spec.ts` before `settings.spec.ts` on its one install, and its stale count of case files is now eighteen.

## Review Triage Log

### 2026-12-08 — Review pass
- verdicts: 33 findings — high 2, medium 4, low 23, false 4, maybe-false 0
- findings:
  - `high` `patch` Blind: Approve is not offered again on the opened decision after the no-answer-yet notice (`decision-detail.component.ts` `approvable` still required `press() === null`) — verified: `carriedPress` hands the no-answer-yet press down, so `approvable` was false and `OptionBlock.showsApprove` hid Approve; the DW-370 AC failed on the real screen. Patched: `approvable` accepts a press of kind `no-answer-yet`; new case in `decisions/press-deadline.spec.ts` renders `DecisionDetailComponent`; mutation (the old condition) turns it red.
  - `medium` `defer` Blind: the in-place region and the strip's container are created together with their notice when a failure comes after a ready state (DW-371 "from first render") — verified: `in-place.component.html` and `todo-strip.component.html` put `ocu-status` inside the `@else` or `@if (state() !== 'ready')`; loading to failed to loading keeps one node, ready to a later failure creates a new one. The fix hoists the region, which breaks `strip.spec.ts` and the decision-count child assertions that the orchestrator rulings forbid editing; deferred to Epic 12 Story 12.3 (the spec split).
  - `low` `patch` Blind: the in-place node-identity test never compares nodes — verified; the case now captures the region while loading and compares it on failed and on the next loading; mutation (one region per state) turns it red.
  - `false` `reject` Blind: the DW-470 AC is ticked though lines 69 and 83 are not changed — the AC is the spec's own, ruled to cover line 111 only (Spec Change Log, 2026-12-08); the fix is to edit this build's spec.
  - `low` `reject` Blind: `display: contents` on the region may drop its role in some browsers — the spec requires a host with no visual box; current engines keep the role of a `display: contents` host; no harm shown.
  - `low` `patch` Blind: the segment readings are not tied to their radio — verified; each radio now has `aria-describedby` to its own readings (`settings-panel.component.html`), pinned in `settings-panel.spec.ts`.
  - `low` `reject` Blind: the control is built for one setting but rendered per row — unreachable: Story 16.2 serves one changeable setting with choices; the matrix names only the minimum days.
  - `low` `reject` Blind: after a no-answer-yet a second press can use a stale `oldValue` — the server refuses a stale `oldValue` (the not-open refusal row), so no wrong write; Design Note 4 leaves the next status poll to move the views.
  - `low` `reject` Blind: `status-hosts.test.mjs` skips inline templates and the decision count's host — no inline template or nested region exists in the diff; the node-identity cases cover the count; not worth added complexity.
  - `false` `reject` Blind: the edit of `web/components/decision-detail.spec.ts` is not logged — the Spec Change Log entry of 2026-12-08 (ruling option 1) names `web/components/decision-detail.spec.ts:1099` for an ordinary edit.
  - `low` `patch` Blind: polish (trailing space in a comment, import order, grep pins) — the trailing space is removed; import order is not linted and the grep pins match the sibling cases, so those are rejected.
  - `high` `patch` Edge: Approve never offered again after a timeout on the opened decision — same root cause as the first Blind finding; patched there.
  - `low` `reject` Edge: the button stays enabled on a stale current value after an applied answer — the window is the refresh in flight; a press in it is refused by the server (stale `oldValue`) and shows the one refusal message; no wrong write.
  - `false` `reject` Edge: served choices with no current choice leave a dead control — the contract serves exactly one choice with `current: true`; unreachable.
  - `medium` `defer` Edge: a region created with its content (in-place, todo strip) — same root cause as the second Blind finding; deferred there.
  - `low` `reject` Edge: the DW-470 AC ticked with two of three values absent — same as the fourth Blind finding: spec edit, rejected.
  - `low` `patch` Edge: the in-place identity test — same root cause as the third Blind finding; patched there.
  - `low` `reject` Edge: a stale pick survives while another press holds the lock — the button is unavailable while the lock is held and the pick resets when the served value changes; no wrong send.
  - `low` `reject` Edge: a stale epoch skips `answered` and the refresh — matches `ConfirmPress` (the design the spec names); a reset means the screen was reset, and the status poll refreshes the views.
  - `low` `reject` Edge: an empty list renders an empty box, two changeable rows repeat the radios — unreachable with the served settings (5 rows, one changeable).
  - `false` `reject` Edge: `PressLock.run` with a non-promise return — `call` is typed `() => Promise<T>`; the type system rules it out.
  - `medium` `patch` Gap: the button's region node identity is never asserted across a progress swap — verified; `status-regions.spec.ts` now compares Approve's region across progress and back, and `settings-panel.spec.ts` compares every region node with `toBe`.
  - `low` `patch` Gap: the in-place test compares no node and has an always-true assertion — same as the third Blind finding; patched there.
  - `low` `patch` Gap: the root's regions are captured only after the first state passed — verified; the case now captures them at the first render, while the progress line stands, and compares after the failure notice.
  - `medium` `defer` Gap: eight templates have only the static source scan for "in the page from first render" — verified: `status-hosts.test.mjs` reads template text and cannot see persistence; deferred with the region work in Epic 12 Story 12.3, where one identity case per view fits.
  - `low` `patch` Gap: assertions that cannot fail (`?.closest` on a missing line, the decision count's self-compare, a truthy computed color) — verified; the line is asserted present, the self-compare is dropped, and the border color is compared with `warning-ink`.
  - `low` `reject` Gap: `SettingsPress.change`'s own guards are reached only through the unavailable button — the UI path is pinned; the guards are defense in depth and a service-level case is not worth its size.
  - `low` `reject` Gap: the pack-first assertions are conditional on the job being served — by design: the job is Epic 15's and is not on this branch; the spec asks for the assertion only where served.
  - `low` `reject` Gap: the install-tier pins are source-text checks — the sibling cases are pinned the same way, and the `--settings` run exercises the script.
  - `low` `reject` Gap: the todo strip's region sits inside an `@if` — same root cause as the second Blind finding; deferred there.
  - `low` `reject` Gap: AC 10 partly delivered — same as the fourth Blind finding: spec edit, rejected.
  - `low` `patch` Gap: the `mutation:` lines are not under `## Verification` — a pointer line is added under `## Verification`; the lines stay under `## Auto Run Result`.
  - `low` `patch` Gap: the root case stops the frame only at its end — `Frame.stop()` moved to `afterEach`.
  - Intent Alignment Auditor: descriptive report, no findings (it names the tiers each matrix row is proved on: the stack journey for the applied path, stubbed surfaces for the rest).

### 2026-12-08 — Review pass (rework iteration 1, DW-418; `followup_pass` true; diff = HEAD 1ef75eca to the working tree)
- verdicts: 13 findings — high 0, medium 2, low 9, false 0, maybe-false 2
- findings:
  - `maybe-false` `reject` Blind: the failed path queues the reconcile with no `AwaitAction` first — the failed path leaves the product's issue at workflow action error (`ApproveFlowTest` reads that or closed), the task orders `Confirm.Fail`'s shape, and the Tier 3 test and `approve.test.sh` are green; the success-path wait guards a close before the process read `workflow action triggered`, which a failed apply does not reach. Low if real, and a wait is a new branch.
  - `medium` `patch` Blind: only one of the three rerouted failed calls has a reconcile assertion — verified, same root cause as the first Gap finding. Patched with it.
  - `low` `reject` Blind: `SentSince` counts any Reconcile after `base` — `ConfirmTest` pins its reconcile the same way, no other sender runs in the unit test's window, and the mutation turned it red; tying the header to the Approve is a new counting branch for no reachable case.
  - `low` `reject` Blind: the Tier 3 assertion pins no final state and repeats `WaitIssue` — the tolerance is the task's text, `ApproveTest` carries the pin, and extending `WaitIssue` edits `DecisionFlowTest`, which this task is not granted.
  - `low` `reject` Blind: DW-418's ledger and `epics.md` lines are still open — the lead writes the ledger (Rule 15) and resolves it at the story gate.
  - `low` `reject` Blind: the spec names `5a489eab` and `1ef75eca` — both are true (the merge, and the head this stage started from) and each is labelled.
  - `low` `reject` Edge: the Tier 3 poll runs the whole `ClosedWithin` when `StatusOf` reads empty — a missing issue row is not reachable in that fixture, and the failure then shows the status read.
  - `low` `reject` Edge: `QueueReconcile` raising would replace the failed status — it returns a status (`Gate.Queue`, logged) and `Confirm.Fail` has the same shape.
  - `low` `reject` Edge: `SentSince` counts any Reconcile — same as the Blind row above.
  - `medium` `patch` Gap: the record-unreadable and the recheck/entry-check calls of `Approve.Run` could be put back to `..Failed(...)` with every test green — verified: no `SentSince` in `TestARecordThatCannotBeRead...`, `TestARecheckThatFails...` or the entry-refused test. Patched: the assertion added to `TestARecordThatCannotBeReadFailsTheDecisionWithItsEntry` and to each case of `TestARecheckThatFailsFailsTheDecisionAfterTheProductCallAndAppliesNothing`; one un-routing mutation for each call under `## Verification`, both red.
  - `low` `reject` Gap: the Tier 3 edit is a tolerance that pins nothing of DW-418 — by the task text; `ApproveTest` carries the pin.
  - `low` `reject` Gap (other): `SentSince` counts any Reconcile — same as the Blind row above.
  - `maybe-false` `defer` Gap (other): the first `ApproveTest` run after a stack `up` or `reload` fails one or two unrelated methods (the "unlisted" recheck case, `TestALeaveAsIs...`), and the rerun is green — seen before this change on the HEAD tree (the handoff) and again in this pass; the cause is not found (a first-run warm-up is the lead). Deferred as medium (unverified) in the frontmatter.
  - Intent-alignment layer (descriptive, no finding): the contract states no DW-418 behavior; the diff implements the task text at the ObjectScript surface (`Approve.Fail` and the unit and Tier 3 tests). Nothing to act on.

### 2026-12-09 — Review pass (rework iteration 2b, S-1..S-4; `followup_pass` not set; diff = HEAD e2c5b55c to the working tree, `src/` and `ci/`)
- verdicts: 21 findings — high 0, medium 2, low 15, false 4, maybe-false 0
- findings:
  - `[low]` `[reject]` blind 1: `ClearDecision` clears when its polls run out and reports nothing; ignores the clear statuses — a leftover analysis fails the next class (`AfterInstallTest`) loudly with its own message; a status path adds branches to a cleanup helper.
  - `[low]` `[reject]` blind 2: `Analyzing` does not check the SQL statuses; a no-analysis issue waits the whole budget — only a schema change makes the query fail; the wait is bounded (40 x 3 s, measured 50 to 100 s added).
  - `[medium]` `[patch]` blind 3 / verification-gap 1: the `Restore` rebuild loses its status and has no pinning test or mutation — mutation run: with the rebuild removed `ShippingRuleTest` then `ApproveTest` stay green (the install's as-of date equals the class's), so the rebuild and its stale flag were removed (patched).
  - `[low]` `[reject]` blind 4: `ReleaseMinimum` failures unnoticed in `settings.test.sh` and `Stage` — a minimum days left at 14 fails the next step loudly (`not-open`, the script's 21 assertion).
  - `[low]` `[patch]` blind 5: the new test never asserts the two reference figures differ — `AssertNotEquals` added (70248 and 53123). Its other parts (no test of `ClearDecision`, of the `Restore` rebuild) are `reject`/moot as in rows 1 and 3.
  - `[low]` `[reject]` blind 6: cleanup placed in the Api base class, default `mark` 0, `ClearDecision` inside the `Ready` guard — the helper has three callers that all pass a mark; a class that fails before `Ready` is a red class already. The process-private stale flag part is moot (the flag is gone).
  - `[low]` `[reject]` edge 1: `Analyzing` on a failed query reads as idle — same as blind 2.
  - `[low]` `[reject]` edge 2: an analysis in status `workflow` of an issue not in the workflow, or an issue with no analysis, burns all 40 polls — bounded at 2 minutes plus `Settle`, which returns at once with nothing queued; the full runs added 50 to 100 s.
  - `[low]` `[reject]` edge 3: polls exhausted, no status — same as blind 1.
  - `[false]` `[reject]` edge 4: `SetMinimum` answers an error when the cube build fails after the write — `BuildCubes.Build` tries again after the cube lock (`$$$NoCubeLock`) and any other failure is worth the error.
  - `[false]` `[reject]` edge 5: `HoldMinimum` before step 0's cubes exist fails the build — the install builds the cube; the full tier 2 and tier 3 runs hold the minimum days on such stacks and are green.
  - `[low]` `[reject]` edge 6: `LoadHeads` fails after `HoldMinimum` wrote 14 and the script skips the release — a failed load makes the script fail on its own message.
  - `[low]` `[reject]` edge 7: `ReleaseMinimum` is void and `Stage` cannot see a failed write — same as blind 4.
  - `[low]` `[reject]` edge 8: the process-private stale flag is not read by `HoldMinimum`/`ReleaseMinimum` callers — moot: the flag was removed with the `Restore` rebuild.
  - `[low]` `[reject]` edge 9: `OnAfterAllTests` skips `ClearDecision` when `Ready` is 0 — same as blind 6.
  - `[low]` `[reject]` edge 10: no `%IsDefined` guard on the reference file's figures — a missing figure reads 0 and the KPI comparison fails with the figure's name in its label.
  - `[low]` `[reject]` edge 11 (claim): the header says the days are always back at 21 after the step — the line states what the script does; a failed write is edge 7.
  - `[medium]` `[reject]` verification-gap 2: `ClearDecision` and `Analyzing` have no test host and a failed query is silent — the pin is `AfterInstallTest` behind `MinimumDaysTest` (both mutations recorded: the call removed, and an earlier variant that did not wait, red); the schema-change case is theoretical (rows blind 1 and 2).
  - `[low]` `[reject]` verification-gap 3: `Stage` discards the `ReleaseMinimum` result — same as blind 4.
  - `[false]` `[reject]` verification-gap 4: worst case of `ClearDecision` is about 15 minutes — each `Settle` returns at once when nothing is queued; measured 50 to 100 s per call; the tier 2 job takes 20.6 minutes against its 30.
  - `[false]` `[reject]` intent-alignment (descriptive): the diff touches test classes and one CI script only and the press path is not exercised here — intended: the story's press path is covered by its earlier passes, and this pass fixes the harness state S-1..S-3 named.

### 2026-12-09 — Review pass (rework iteration 3; DW-505, DW-506; diff `f4fc5e21..` of `src` and `ci`)
- verdicts: findings of the four layers grouped by claim in the rows below — high 0, medium 0, low 11 rows (2 patched, 9 rejected), false 4 rows, maybe-false 0
- findings:
  - `low` `patch` The new `minimum_days_cleanup_fails` line and the cleanup exit code are not in the script's header (blind-hunter; edge-case-hunter: same line) — the header now says it, and the earlier sentence is removed.
  - `low` `patch` The DW-506 `mutation:` line names a mutation that is not the one that shows the added setup lines are needed (verification-gap) — the line now names the removal of the three added lines, which is HEAD's test, red in the lead's fresh check.
  - `low` `reject` The cleanup-failure reporting (`OnAfterAllTests`, `Unstage`, the script's trap) is pinned by no test (verification-gap; intent-alignment note 1) — a hermetic test of the trap needs a fake `stack.sh` and a whole green script run; the spec's `not pinned` line already records it; the three call sites are one line each.
  - `low` `reject` `Settle` and `ClearDecision` read stale by the last `Hang` (blind-hunter, edge-case-hunter, three rows) — the final hang is 1 s (`Settle`) or 3 s (`ClearDecision`) after a check that already says give up; the clear is made either way and the error text says "after N checks"; the fix adds a branch to a loop.
  - `low` `reject` `Settle` and `Analyzing` do not read the fetch's `%SQLCODE` after `%Next` (blind-hunter, edge-case-hunter, three rows) — neither read has been seen to fail mid-fetch; each fix adds a status branch.
  - `low` `reject` `polls` below 1 skips the loop (edge-case-hunter, verification-gap note) — no caller passes it; the error text still says what happened.
  - `low` `reject` `Unstage` returns only `ClearDecision`'s status and does not catch a throw from it (blind-hunter, edge-case-hunter) — the other steps were silent before; no throw has been seen (`WaitsOnWorkflow` raising is the previous review's rejected row).
  - `low` `reject` The new test leaves `zz-clear-issue` behind if `AddIssue` or `Analyzing` throws (blind-hunter) — the next `Clean` and `ClearDecision` of any class of the kind clear the KPI's issues; no throw seen.
  - `low` `reject` The sed in the trap shows only the first line of a multi-line error (edge-case-hunter) — the FAIL line still fires and the exit code is non-zero; the full text is in the stack session.
  - `low` `reject` Branches with no test: unreadable issues, the `Settle` errors, `polls` 0 (blind-hunter, verification-gap) — recorded under `## Verification` as not pinned; a fault seam is a product change, barred in this pass.
  - `false` `reject` The new `ShippingRuleTest` test flakes if the product's analysis item picks up the issue (edge-case-hunter, verification-gap) — an issue with a new analysis counts as analyzed until the analysis ends or waits on its task, which takes about 55 s (measured in code review 3); the test's window is a few seconds, and it is green in two orders.
  - `false` `reject` `TestAChangeTo14...` moved its oracle so that it counts a reconcile (intent-alignment note 2) — the premise (nothing left to withdraw) is asserted by the two new setup assertions, and the mutation (`Moved` twice) is red on the count.
  - `false` `reject` The trap's second `Unstage` runs with mark 0 (intent-alignment note 4) — the tier 3 run on `e16t3` printed no cleanup FAIL line; mark 0 only widens `Settle` to every header, which is processed by then.
  - `false` `reject` The header of `ShippingRuleTest` counts "Five more tests" wrongly (verification-gap) — four listed before plus the new one is five.
  - Intent-alignment notes 3 and 5 (the test clears shared state in the method; items beyond the ask) — descriptive, no bad outcome named; recorded as `low` `reject`.

## Design Notes

**ADs:** AD-2, AD-4, AD-10, AD-11, AD-14, AD-15, AD-18 and AD-22, with AD-7 and AD-9 for DW-418. Conventions rows: Screen, Screen look, Shared screen components, App frame, Screen build and serving, Catalogs, Errors, Commands and presses, Step 2a calls and the press deadline, Settings, Stacks, and Test tiers and seams. F-13: owner answers U-104 (A-4, A-5) and U-134 fit AD-10, AD-14, AD-15 and AD-18. The 65 s limit sits past the 45 s press deadline and the 60 s gateway. No contended path is touched.

**Extend, don't copy (Rule 2):**
- `SettingsPress` follows `ConfirmPress`. The shared part (lock, limit, single send, late-drop) moves into the shell runner that all three presses call, so the 65 s rule is written once.
- The view follows `HealthViewComponent` (`versionedLoad`, `ocu-view`, `.box`/`.row`).
- The notices reuse `ApproveNoticeComponent`'s own-notice form, as Confirm does.
- The radio styling follows `option-block.component.css:44-67` in its own CSS, because segments are a different shape (box and dividers) from option radios.

**Decided in-stage:**
1. **The done notice shows "Done." and the served sentence, with `effect: []`.** The sentence already states the change (16.2 Design Note 8). Passing the effect line would add "Minimum days: 21 days → 14 days." and break the fixed notice. The screen drops nothing it would have to compose.
2. **Reused words, no new text:** the loading line is `shell.in-place.loading` "Loading…", and the button is `log.setting.choice` "Change to {days} days", the same words as the log entry's choice (EXPERIENCE :586).
3. **`{days}` is the raw integer of the served choice.** It is not a formatted figure: 21, 14, 7 or 0 read the same in any format.
4. **The no-answer-yet notice is a warning `result-notice` with the one sentence and no "Try again".** The sentence itself says to reload. A late answer after 65 s is dropped. The next status poll's version moves the views if it was applied.
5. **Refused, stopped and failed all refresh the frame,** so the row shows the value as it now is (EXPERIENCE :470, :610).
6. **DW-371 by one shell region, not per-view roles.** The notice components lose their own role, so every use site wraps them, including the areas outside Epic 11. Otherwise those would stop announcing.
7. **While another press holds the lock, the Settings button is unavailable with no reason line.** "Choose another value." is only for the current value.
8. **Journey rounds:** light and then dark, each 21 → 14 → 21, so 4 log entries in all. Each round asserts its own two newest. The spec ends at 21, so a later spec sees the install value.

**Veto items for the lead (public text):**
- `settings.view.title`, `settings.panel.saves`, `settings.panel.shelf-life`, `settings.panel.same` and `settings.panel.changing` are EXPERIENCE's own words (S17, :606, :773). They are not new.
- `press.notice.no-answer-yet` is the owner's wording (U-104 A-5). It is in no UX or PRD document, so it is listed here for the lead.

**Lead actions (planning documents, DW-470):**
- `_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/EXPERIENCE.md:607`: "$31,660.00" → "$31,661.00" and "$96,134.00" → "$96,135.00".
- `_bmad-output/planning-artifacts/epics.md:587` (UX-DR106): the same two.

Other copies are the shipping-rule decision's figures and the mockups (`EXPERIENCE.md:331,454`; `epics.md:689,1180,4680-4686`; `contract/decisions.json:86,310,352-358,406-412`). They are outside DW-470, which names `settings.json`, EXPERIENCE and UX-DR106. Route them if the lead wants them aligned.

**Rework 2b evidence (S-1 to S-4; one stack `s2b`, lane `epic-16b`, one class or script per call, torn down at the end):**
- S-1, cause: `CandidateKpiFixture.HoldMinimum` (every `Load` and `LoadHeads`) writes the minimum days 14 through `ShippingRuleCase.SetMinimum`, which builds no cube. After `ShippingRuleTest` the cube stands at 21 (53123), so the Approve of `TestALeaveAsIs...` reads `before` 53123 and its recompute builds the cube at 14 (70248): the shippable-stock figure "moved". Measured by `Action.Figures` before and after one recompute right after `CandidateKpiFixture.Load`: only `OcuShippableUnits` differs, 53123 to 70248. `ApproveTest` alone, or after a restore, is green. The earlier draft (a rebuild in `ShippingRuleCase.Restore` only) was still red after a reload, because the stale write is the hold, not the restore. Fix: `SetMinimum` builds the cube again after any write that changed the days. A second rebuild in `Restore`, on the install's own as-of date, was tried and taken out: the install's as-of date (2026-12-11) is the date the class sets, so it rebuilt the same figure, and with it removed `ShippingRuleTest` then `ApproveTest` (twice) stayed green (the mutation line under `## Verification`).
- S-2, what the saved copy holds, when it is taken, what restores it: the saved copy is `$D/ocudocket/saved`, copied by `docker/before-start.sh` only when the flag is `capture` (written by `docker/after-start.sh` after the first install or a `reload`); `capture-time` read 02:42:03 before and after two restores and `reset-number` rose by 1 for each; a `restore` copies `saved` over `$D/iris`. After a restore the minimum days read 21 and `^OcuDocketCandidateMinimum` was absent; `CandidateKpiFixture.LoadHeads` on that stack made them 14 with the note 21, and the next restore returned 21 again. So a reset returns every setting to its install value (Story 16.2's AC holds, no product change). `ci/tier2/settings.test.sh` runs `LoadHeads` in `steps_on` after each restore and then asserts 21, which is why it read 14 right after its first restore; its exit left 14 for `shippable-stock.test.sh`. `MinimumDaysFlowTest.Stage` loads the same fixture, so its press from 21 was refused `not-open`.
- S-3: `ci/tier3` and `ci/tier2` classes that press the minimum days at 21 with step 2a on make the real decision raise an issue; the product's analysis of it takes about 55 s to reach its workflow task, longer than those classes. Deleting the issue before that leaves the process waiting (`ReconcileTest.Waiting` counts it, and the analysis item cannot be restarted: `AfterInstallTest`). `ShippingRuleCase.ClearDecision` waits for the analysis, then clears. `ApproveTest` and `ShippingRuleTest` leave nothing.
- S-4: three green runs of `ci/tier3/shipping-rule.test.sh` (Epic 13 tree, HEAD, working tree).
- Seen, not in S-1..S-4: `MinimumDaysTest.TestAChangeTo14IsAppliedLoggedAndEveryFigureFollows` ("the state version moved once") fails on the first run after a `reload` or right behind `ApproveTest` on HEAD as well (and its sibling `TestASetThatFails...` once); it is green on a rerun and in the lead's full-run order. A background reconcile moving the version is the suspect (inference). Not changed.

**Footprint extensions (not contended, not held):**
- `src/OcuDocket/Text/Press.cls`
- `web/src/app/shell/**` (press-lock, status component, result-notice, progress-line, buttons, root, in-place, sign-in, gallery main)
- `web/src/app/decisions/**`, `web/src/app/strip/**` and `web/src/app/decision-count/**`
- the status wrap in `web/src/app/{feeds,kpi,humidity,task-check,lots}/**/*.html`
- `web/components/shared-components.spec.ts`
- `web/tools/status-hosts.test.mjs`
- `ci/install-tier.sh`, `ci/install-tier/settings.sh`, `ci/tests/install-tier-cli.test.sh`
- `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh`
- rework 2b (orchestrator's S-1 ruling for the first; the others are Story 16.2's and Epic 13's test files and a tier 2 script, the fix being at the test that leaves the state): `src/OcuDocket/Test/Api/ShippingRuleCase.cls`, `src/OcuDocket/Test/Api/ShippingRuleTest.cls`, `src/OcuDocket/Test/Flow/MinimumDaysTest.cls`, `src/OcuDocket/Test/Tier3/Flow/MinimumDaysFlowTest.cls`, `ci/tier2/settings.test.sh`
- rework 3 (DW-505, DW-506; test code only): `src/OcuDocket/Test/Api/ShippingRuleCase.cls`, `src/OcuDocket/Test/Api/ShippingRuleTest.cls`, `src/OcuDocket/Test/Flow/MinimumDaysTest.cls`, `src/OcuDocket/Test/Flow/RecomputeTest.cls` (`Settle` answers a status; `Do` callers are unchanged), `src/OcuDocket/Test/Tier3/Flow/MinimumDaysFlowTest.cls`, `ci/tier3/minimum-days.test.sh`

Gated: `contract/settings.json` (grant) and `Flow/Approve.cls` with its two tests (after Epic 13).

**Integration ACs:** the journey on a real stack: the screen reads `listSettings`, presses `changeMinimumDays`, and the KPI area, the log area and the strip follow.

**Consumes:** Story 16.2's `listSettings`, `changeMinimumDays`, `PressAnswer.sentence/moved` and log entry; Story 16.1's `OcuShippableUnits` tile; Epic 11's `PressLock`, `ChangedFigures`, notices and progress line; Epic 15's pack-first job, where served.

**Consumed-by:** the shell press runner and `ocu-status` are consumed by Approve, Confirm and Settings in this story, and by every later press or notice. Epic 17's decision log view shows the entries this panel causes.

**Declined DW-412:** re-routed to Epic 12 Story 12.4 (orchestrator ruling 2026-12-08).

## Verification

**Setup:**
- `SCRATCH` = the session scratchpad. Export `TMPDIR="$SCRATCH"` for every `ci/` call.
- Build the fresh tree: `idx=$(mktemp -u "$SCRATCH/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$SCRATCH/ocd.XXXXXX")/ocd-163; bash ci/release-tree.sh --ref "$t" "$D"`.
- Rule 22 applies: no `rm` on a computed path, and the scratchpad is left as it is.

**Commands:**
- (loop) Slot E: `iris_server_info` on `ocudocket-slot-e` must report 2026.1 and port 52865. Then `iris_doc_load` and `iris_doc_compile` (namespace `SC`) of `Text/Settings.cls` and `Text/Press.cls`. Expected: clean.
- (loop) `python3 -I ci/catalogs.py check && bash ci/tests/catalogs.test.sh`. Expected: green.
- (loop) `cd web && npm run generate && npm run lint`. Expected: green.
- (loop) `cd web && npx ng test --watch=false --include 'src/app/settings/**/*.spec.ts' --include 'src/app/shell/**/*.spec.ts' --include 'src/app/decisions/**/*.spec.ts' --include 'src/app/strip/**/*.spec.ts' --include 'src/app/other-views/**/*.spec.ts' > "$SCRATCH/vitest.log" 2>&1; echo rc=$?`, then `cd web && node --test tools/`. Expected: rc=0.
- (loop) `cd web && npx ng build --configuration gallery && npx playwright test --config playwright.gallery.config.ts components/settings.spec.ts components/shared-components.spec.ts components/decision-detail.spec.ts components/strip.spec.ts`. Expected: pass.
- (loop) `bash ci/stack.sh up --name e163 --from "$D" --env 'OCUDOCKET_STEPS=1 2a' > "$SCRATCH/e163.log" 2>&1; echo rc=$?` (rc=0, prints `port=`), then from `web/`: `OCD_SCREEN_STACK=e163 OCD_SCREEN_URL=http://127.0.0.1:<port>/ocudocket/ OCD_SCREEN_USER=sam OCD_SCREEN_PASSWORD=ocudocket node_modules/.bin/playwright test browser/shippable-stock.spec.ts browser/settings.spec.ts`. Expected: pass with no skipped test. Then `bash ci/stack.sh down --name e163`. A run past about 180 s is moved to the background: wait for it, and never start a second stack.
- (loop) `bash ci/tests/install-tier-cli.test.sh && bash ci/tests/package-files.test.sh`. Expected: PASS.
- (once) `bash ci/install-tier.sh --tree "$D" --settings > "$SCRATCH/it-settings.log" 2>&1; echo rc=$?`. Expected: rc=0. Report `settings_seconds=` and use it for the timeout term.
- (once) `bash ci/tests/web.test.sh > "$SCRATCH/web.log" 2>&1; echo rc=$?` (licenses, lint, the full `npm test`, the full gallery, `generate --check`). Expected: rc=0.
- (once) `python3 -I ci/signature.py check && python3 -I ci/readme.py check && bash ci/static-checks.sh`, then `bash ci/tests/python-unit.test.sh`. Expected: green.
- (once, DW-470, only with the grant) `bash ci/tests/contract-step-2a.test.sh && bash ci/tests/contract.test.sh`. Expected: green.
- (once, DW-418, only after Epic 13 has merged) On a fresh `e163` with steps `1 2a`: the session run of `OcuDocket.Test.Flow.ApproveTest`, then `ci/tier3/approve.test.sh`, then `OcuDocket.Test.Tier3.Flow.ApproveFlowTest`, one call each. Expected: green.

Rule 19 mutation lines: see `## Auto Run Result`, `### Mutations`; the review pass added one (the Approve no-answer-yet offer on the opened decision: the old `approvable` condition turns `decisions/press-deadline.spec.ts` red, and one region per state in `in-place.component.html` turns `status-regions.spec.ts` red).

**QA additions (QA stage, 2026-12-08; Rule 19 lines, each applied, red observed, reverted with `git checkout --`, tree unchanged):**
- `web/src/app/shell/status-regions-views.spec.ts` (QA, NEW, DW-477): one node-identity case for each of decision-list, decision-view, kpi-grid, humidity-tile, health-view, task-check, next-expiring-check and todo-strip (loading, failed load, "Try again", a refetch that fails, the next answer; the regions taken at first render stay the same objects, and none nests). `todo-strip` asserts loading, failed and a reload under the failure, and the notices (not the region) after its answer, because its region stands only while a state does (DW-476, routed outside this story).
  - mutation: the `<ocu-status>` of `decision-list.component.html` rebuilt on each change of `state()` (`@for (k of [state()]; track k)`) → `status-regions-views.spec.ts` "the decision list keeps its status node" red.
  - mutation: the same wrap on `phase()` in `decision-view.component.html` → "the opened decision keeps its status node" red.
  - mutation: the same wrap on `state()` in `kpi-grid.component.html` → "the KPI grid keeps its status node" red.
  - mutation: the same wrap on `load()` in `humidity-tile.component.html` → "the humidity tile keeps its status node" red.
  - mutation: the same wrap on `state()` in `health-view.component.html` → "the health view keeps its status node" red.
  - mutation: the same wrap on `state()` in `task-check.component.html` → "the task check keeps its status node" red.
  - mutation: the same wrap on `failed()` in `next-expiring-check.component.html` → "the next-expiring check keeps its status nodes" red.
  - mutation: the same wrap on `state()` in `todo-strip.component.html` → "the todo strip keeps its status node" red.
- `web/components/press-deadline.spec.ts` (QA, NEW, DW-370 in Chromium, light and dark, `page.clock`, a stub that never answers): an Approve on the opened decision and a Confirm in the strip: progress line at 64 s, at 66 s the no-answer-yet notice (warning border) in the block or row inside a status region, the press offered again, one request, and a late answer changes nothing.
  - mutation: `approvable` back to the old condition (`this.press() === null`) in `decision-detail.component.ts` → the Approve case red, light and dark (a browser-level pin of the review's high finding).
  - mutation: `PRESS_LIMIT_MS` 65_000 → 100_000 in `press-lock.ts` → all four cases red.
  - mutation: the `no-answer-yet` case removed from `confirm-notice.component.html` → the Confirm case red, light and dark.
- `web/components/settings.spec.ts` (QA, two new cases in the existing file): the done notice reads "Done." and the served sentence only while the stub's answer carries an effect line, and the row look (name in body-strong over the muted affects line, the value in title at the right, "Set at install" muted with no control, icon or chevron).
  - mutation: `settings-press.ts` passes `answer.effect` instead of `[]` → the "served effect lines are not repeated" case red, light and dark (this is the browser-level half of the AC 4 mutation that the implement stage ran on the unit case only).
  - mutation: `.fixed` dropped from the muted rule in `settings-panel.component.css` → the row look case red, light and dark.

**Code review 1 additions (2026-12-08; Rule 19 lines, each applied, red observed, restored from a scratchpad copy, tree fingerprint unchanged):**
- `web/src/app/shell/status-regions.spec.ts` "the decision count": the count's one region is an `ocu-status` in its template, the notice stands in it, and the count stands outside it (AC 8, review finding on the count's host region).
  - mutation: the count block moved inside the count's `<ocu-status>` in `decision-count.component.html` → "holds one status region, ... only the notice stands in it" red.
- `web/src/app/settings/settings-panel.spec.ts`: "Try again" on the failed and no-answer notices reads the list once, sends nothing, and the notice goes (AC 5); the view's load region stands from the first render through the failed load and the answer (AC 8).
  - mutation: the panel's `retry` without `press.clear` → the failed-outcome and no-answer cases red.
  - mutation: the panel's `retry` also calls `change()` after a no-answer → the no-answer case red (the change sent twice).
  - mutation: the load region built only while `state() !== 'ready'` → the loading and failed-load case red.
- `web/src/app/shell/status-regions-views.spec.ts` `expectKept`: every notice and progress line stands in a region of the first render (AC 8).
  - mutation: the decision list's failure notice put in an `<ocu-status>` of its own under `@if (state() === 'failed')` → "the decision list keeps its status node" red (green before the tightening, as the verification-gap layer showed).
- `web/tools/status-hosts.test.mjs`: the live-role pattern also catches `[attr.role]` bindings and the `alert` and `log` roles.
  - mutation: the pattern put back to `role\s*[=:]\s*["']status["']|aria-live` → "the scan sees a bare notice, ..." red.
- `web/browser/settings.spec.ts` `afterEach`: a round that stops partway puts the minimum days back to 21 through the API. On the throwaway stack `e16r` (working tree with the review's patches, steps `1 2a`): `settings.spec.ts` and `shippable-stock.spec.ts` 4 passed; then the minimum days set to 14 through the API, `settings.spec.ts` red at its 21-days precondition (1 failed, 1 did not run) and the stack at 21 after it; a rerun 2 passed. `e16r` torn down.
- After the patches: `ng test` 29 files, 847 tests green; `node --test tools/` 288 green; `npm run lint` green; the whole gallery (`npm run gallery`) 498 passed; `ci/tests/install-tier-cli.test.sh`, `ci/tests/package-files.test.sh` and `ci/catalogs.py check` green.

**DW-418 early runs (implement stage, before the change, on `e163r` built from the integrated-forward tree 1ef75eca with steps `1 2a`, one class per call; Epic 13 retro heads-up U-146, F-2):** `OcuDocket.Test.Tier3.Flow.ApproveFlowTest` 4 methods, 150 asserts, 0 failed; `OcuDocket.Test.Tier3.Flow.ConfirmFlowTest` 3 methods, 91 asserts, 0 failed; `OcuDocket.Test.Tier3.Flow.CandidateReconcileTest` 17 methods, 446 asserts, 0 failed; `OcuDocket.Test.Flow.ApproveTest` 17 methods, 291 asserts, 0 failed. The planted order lines with two unit prices did not disturb any of them. `e163r` torn down.

**DW-418 additions (2026-12-08; Rule 19 line, applied, red observed, restored from a scratchpad copy, tree fingerprint unchanged):**
- `Flow/Approve.cls` `Fail` (Failed, then `QueueReconcile`) on the three failed paths; `ApproveTest` forced-failure test asserts a queued `OcuDocket.Flow.Reconcile`; `ApproveFlowTest` reads the spent issue as `workflow action error` or `closed`. On the throwaway stack `e163` (steps `1 2a`): `ApproveTest` 17 methods green (the first run after an `up` or `reload` failed one or two unrelated methods, also on the HEAD tree, and the rerun was green), `ci/tier3/approve.test.sh` `approve_fails=0`, `ApproveFlowTest` 4 methods green. `e163` torn down.
  - mutation: `QueueReconcile` removed from `Approve.Fail` (tree reloaded onto `e163`) -> `ApproveTest` red: "a reconcile was queued by the failed path, as for a failed Confirm" (and the forced-failure method fails).
  - mutation: the record-unreadable call in `Approve.Run` put back to `..Failed(...)` (unrouted; tree reloaded onto `e163`) -> `TestARecordThatCannotBeReadFailsTheDecisionWithItsEntry` red: "a reconcile was queued by the failed path".
  - mutation: the recheck and log-entry call in `Approve.Run` (`If reason '= ""`) put back to `..Failed(...)` -> `TestARecheckThatFailsFailsTheDecisionAfterTheProductCallAndAppliesNothing` red in five cases (amount, optionless, unlisted, gone, mismatch): "<case>: a reconcile was queued by the failed path". Each mutation was applied to a copy of the class, reloaded onto `e163`, run twice (the first run after a reload fails one or two unrelated methods, see Residual risks), and restored with `cp` from a scratchpad copy (`cmp` identical).
  - Final tree on a fresh `e163` (steps `1 2a`): `OcuDocket.Test.Flow.ApproveTest` 17 methods, 298 asserts, 0 failed (second run); `ci/tier3/approve.test.sh` `approve_fails=0`; `OcuDocket.Test.Tier3.Flow.ApproveFlowTest` 4 methods, 150 asserts, 0 failed. `e163` torn down.

**Code review 2 additions (2026-12-08, DW-418 re-review; one throwaway stack `e16r3`, steps `1 2a`, built from the working tree, one class per session call, torn down):**
- On HEAD `3d294bae` (before the patches): `ApproveTest`, first run after `up`: 17 methods, 269 asserts, 5 failed, in `TestALeaveAsIs...` (the press's moved figures) and the unlisted case of the recheck test (its Approve refused `not-open` in 46 ms, right behind the reconcile the optionless case's failure queued, which ran during the unlisted case's setup). `ApproveFlowTest`: 4 methods, 150 asserts, 0 failed, while the event log of `OcuDocket Analysis` held, for the zz-break issue, "did not read workflow action triggered within 30 seconds, so the result of its workflow action was not reported" and `ErrBPTerminated`.
- After the patches (`Approve.Fail` waits with `AwaitAction`; `ApproveFlowTest` asserts the failure report; `ApproveTest.Clean` settles queued reconciles), `reload`: `ApproveTest`, first run after the reload: 17 methods, 298 asserts, 1 failed (`TestALeaveAsIs...`, the moved figures, DW-489; the recheck test green). `ApproveFlowTest`: 4 methods, 153 asserts, 0 failed; the analysis process logged, for the zz-break issue, "read workflow action triggered after 0 polls ... so its result is reported as failure", and no error. After the mutation run below and a `reload` of the restored tree: `ApproveTest`, first run after the reload: 17 methods, 298 asserts, 0 failed. `ci/tier3/approve.test.sh` was not run again: the patches change only the failed path, and it presses only applied Approves.
  - mutation: `Do ..AwaitAction(issueUid)` removed from `Approve.Fail` (the mutant reloaded onto `e16r3`; the working tree restored at once with `cp` from a scratchpad copy, `cmp` identical, `git diff --stat` and `git status --short` unchanged) -> `ApproveFlowTest` `TestAPlanTheDataApiRefusesLeavesNoRowFailsTheDecisionAndSpendsItsIssue` red: "the process reported the result once, as a failure".
- `bash ci/static-checks.sh` rc=0; `bash ci/tests/python-unit.test.sh` 976 tests green.

**Rework 2b mutations (Rule 19; each applied to a copy of the release tree or observed on the tree without the fix, red observed, the working tree never mutated, `git status --short` unchanged):**
- mutation: `ShippingRuleCase.SetMinimum` with the `BuildShippable` call replaced by a comment (a copy of the tree loaded onto `s2b`) -> `ShippingRuleTest.TestAWriteOfTheMinimumDaysBuildsTheShippableStockCubeAtTheDaysItHolds` red ("the KPI reads the file's shippable units at 14 days with no recompute between"), 1 of 7 failed. Without the fix at all (HEAD): `ApproveTest.TestALeaveAsIs...` red behind `ShippingRuleTest`.
- mutation: `ci/tier2/settings.test.sh` without the `ReleaseMinimum` line (the HEAD script) -> "FAIL settings: the install's minimum days are '14', not 21", `settings_fails=1`.
- mutation: `MinimumDaysFlowTest.Stage` without `ReleaseMinimum` (HEAD) -> `TestTheFiguresOfAnOpenDecisionAndJobFollow...` red ("the change to 14 is applied => not-open"); with it but without the `ClearDecision` call in `Unstage` (the tree of the first reload, then the first cleanup variant that did not wait) -> `WithdrawTest` red right behind it ("withdrawn: no analysis, task or process of the analysis item waits"), green alone.
- mutation: `MinimumDaysTest.OnAfterAllTests` without the `ClearDecision` call (HEAD) -> `AfterInstallTest.TestAnAnalysisItemThatRunsAlreadyIsRestarted` red behind it ("the analysis item OcuDocket Analysis did not start"); with the call both are green and the probe reads 0 issues, 0 open processes, 0 open tasks.

**Review 2b additions (2026-12-09, Rule 19; applied to the working tree on the throwaway stack `s2c`, restored with `cp` from a scratchpad copy):**
- `ShippingRuleCase.Restore` rebuild of the cube (the rebuild this pass removed).
  - mutation: the rebuild removed (the first draft's shape), the tree reloaded onto `s2c` -> `ShippingRuleTest` 7 of 7 green, then `ApproveTest` 17 of 17 green, twice. It is not a pin of anything, so it was taken out with its stale flag.
- `ShippingRuleTest.TestAWriteOfTheMinimumDaysBuildsTheShippableStockCubeAtTheDaysItHolds`: the new `AssertNotEquals` on the file's 14-day and 21-day figures.
  - precondition, not a pin: it reads only the committed `expected/` file, so no code change turns it red; it fails only when the file's two figures are equal or missing (they are 70248 and 53123). The test's pin is its 14-day `AssertEquals`, whose mutation is the first "Rework 2b mutations" line.

**Code review 3 additions (2026-12-09, rework re-review; one throwaway stack `e16r4`, a default install as the tiers use, built from HEAD `10c87bdc`, then `ci/stack.sh reload` with the review's patches; one class or script per call; torn down):**
- HEAD: `MinimumDaysTest` as the first class after `up`: 11 methods, 1 failed (`TestAChangeTo14...`, "the state version moved once", DW-506). Then the shipping rule KPI's issues, analyses, open analysis processes and open workflow tasks, probed at +0, +75 and +150 s: all 0, the record gone, the steps back at 0. A head cube that still counted the deleted record re-raised nothing.
- Patched tree (weather item not running on the stack, so the reorder in `OnAfterAllTests` changes nothing here): `MinimumDaysTest` twice (11 methods, the same 1 failed each time, DW-506; probes at +0 and +60 s all 0), then `AfterInstallTest` 15 of 15, `ShippingRuleTest` 7 of 7 (the new test 9 asserts), `ci/tier2/settings.test.sh` 45 PASS `settings_fails=0`, `Tier3.Flow.MinimumDaysFlowTest` 1 of 1 (probe after it all 0), `Tier3.Flow.WithdrawTest` 4 of 4. `ci/tier3/minimum-days.test.sh` was not run; it stages through the same `Stage`/`Unstage`.
- The review's patches change no pinning assertion of an AC or of S-1 to S-4, so there is no new `mutation:` line; the S-3 pins (`AfterInstallTest` behind `MinimumDaysTest`, `WithdrawTest` behind `MinimumDaysFlowTest`) were re-run green on the patched cleanup.
- DW-506 cause, read from the Ens message headers of the first patched run: the `ZzMinimumDaysCommand` of the 21-to-14 press (header 54), then the `Reconcile` its recompute queued (61) answered `changed=1` 1.1 s later, which moved the version a second time.
- `bash ci/static-checks.sh` rc=0; `bash ci/tests/python-unit.test.sh` 976 tests green.

**Rework 3 additions (2026-12-09, Rule 19; the DW-505 mutation was applied to the working tree and restored with `cp` from a scratchpad copy, `cmp` identical; the DW-506 mutation was made in the compiled class on the throwaway stack only, so the working tree never held it; one class per call):**
- `MinimumDaysTest.TestAChangeTo14IsAppliedLoggedAndEveryFigureFollows`: the version assertion (`number + 1` after the reconcile of the change has run, with the real decision cleared first).
  - mutation: `OcuDocket.Flow.Changes.Handle` made to call `State.Moved()` twice (the command moving the version twice itself; compiled onto `e16r5` through the class dictionary, the item restarted) -> the test is red on "the state version moved once, with that reconcile run: it changed nothing"; the stack was torn down afterwards, so nothing was restored in the tree.
  - mutation: the three added lines taken out again (`ClearDecision(+..Mark)`, `Settle()` before the send and `RecomputeTest.Settle(mark)` after it), which is the test as it was at `f4fc5e21` apart from the count's message -> red on "the state version moved once" in both orders on a fresh default stack (the lead's fresh check, `fresh-163r.out`, observed on that unchanged test; not re-run in this pass). With them: green alone, after a reload, and in both orders on a fresh stack.
- `ShippingRuleTest.TestClearDecisionAnswersAnErrorWhenAnIssueIsStillBeingAnalyzedAndOkWhenNothingIs` (new: nothing raised answers OK; an issue with no analysis, read after one check, answers an error that says it was still being analyzed, and the issue is cleared).
  - mutation: `ShippingRuleCase.ClearDecision` ending `Quit $$$OK` instead of `Quit sc` -> red on "the clearing that gave up with an issue still being analyzed is an error" and on the text assertion (`e16r5`, the other 7 methods green); `cmp` against the scratchpad copy identical after the restore.
  - not pinned: the `Settle` and unreadable-issues branches of `ClearDecision` (a give-up there needs a `Reconcile` header left unprocessed for 20 s, which a test could store with `FeedHealthTest.MakeHeader` at the cost of a fake header in the message store and a 20 s wait on every run, or a failing SQL read, which needs a fault seam; code review 4 kept both unpinned), and the callers' reporting (`OnAfterAllTests`, `Unstage`, the script's trap), which report a status and change no assertion of an AC.

**Shared surfaces:**
- the generated strings (adds `settings.view.*`, `settings.panel.*` and `press.notice.no-answer-yet`);
- "Other views" (adds Settings);
- the live-region structure that specs assert (`role=status` moves to `ocu-status`);
- the `PressView`/`ConfirmView` kinds (adds `no-answer-yet`);
- the `PressLock` API;
- the gallery harness union;
- the install-tier case roster;
- the `install-probes` steps, order and timeout;
- on the stack: the minimum days, the log entries and the press counters.

Every test added or changed passes on a fresh environment, in either order. Presses run only on the throwaway `e163` or in an install-tier stack, never on slot E.

**Mutations to record (Rule 19; apply, observe red, revert, confirm `git status --short` and `git diff --stat` are unchanged):**
- The area's entry order set to `dashboards`' value: `settings-panel.spec.ts` order red. (AC 1)
- The `Set at install` line dropped: `settings-panel.spec.ts` red. The row `min-height` removed: `components/settings.spec.ts` red. (AC 2)
- `unavailable` never set: the "Choose another value." case red. Segment `min-height` from `control-lg` to `touch-min`: the gallery 48 px case red. (AC 3)
- `SettingsPress` not taking the lock: the DW-353 case red. The notice passed the served `effect`: the "Done." text case red, and `browser/settings.spec.ts` red. (AC 4)
- `refused()` mapped to `failed`: the refused case red. "Try again" wired to `change`: the single-request case red. (AC 5)
- The `changesStopped` guard removed: the stopped case red. (AC 6)
- `PRESS_LIMIT_MS` set to 0, or the timer removed: the `press-lock.spec.ts` and Approve/Confirm/Settings 65 s cases red. (AC 7)
- `role` put back on `result-notice`'s host: `status-hosts.test.mjs` red and the node-identity cases red. (AC 8)
- `changed.answered` not called: `browser/settings.spec.ts` tile-mark red. The `--settings` case without `shippable-stock.spec.ts`: `install-tier` red, and its workflow step removed: `package-files.test.sh` mode red. (AC 9)
- (DW-470, with the grant) `:111` put back to `storm-warning-lookahead`: `web/tools/settings-example.test.mjs` red. (AC 10)
- (DW-418) `QueueReconcile` removed from `Approve.Fail`: `ApproveTest` red. (AC 11)

## Auto Run Result

Status: done
Blocking condition: none

DW-418 was delivered in rework pass 1 (below), after Epic 13 merged.

### Summary

Sam's screen has a Settings view (`web/src/app/settings/`: area entry, route, `SettingsPress`, `ocu-settings-panel`) that shows the served settings and changes the minimum days through a native radio group and one button, holding `PressLock`. `PressLock.run` carries the 65 s no-answer limit for Approve, Confirm and Settings (DW-370, DW-353). A shell `ocu-status` region replaces the role on the notice components, and every use site is wrapped (DW-371). The `--settings` install-tier case runs both browser specs on one fresh `1 2a` install, and `install-probes` runs it with the timeout raised from 122 to 127 minutes (DW-456). `contract/settings.json` line 111 carries `storm-look-ahead` (DW-470).

### Files changed

- Text: `src/OcuDocket/Text/Settings.cls` (the screen's five words), `src/OcuDocket/Text/Press.cls` (`press.notice.no-answer-yet`).
- Settings area: `web/src/app/settings/**` (area, routes, press, panel, spec), `web/src/app/settings/gallery/settings-harness.ts`.
- Shell: `shell/press-lock.ts` (the runner), the new `shell/status.component.*`, `result-notice`, `progress-line`, buttons, `root`, `in-place`, `sign-in`, gallery `main.ts`; the status wrap in `decisions/**`, `strip/**`, `decision-count/**`, `feeds`, `kpi`, `humidity`, `task-check` and `lots`.
- Tests: `settings-panel.spec.ts`, `press-lock.spec.ts`, `decisions/press-deadline.spec.ts`, `strip/press-deadline.spec.ts`, `shell/status-regions.spec.ts`, `web/components/settings.spec.ts`, `web/browser/settings.spec.ts`, `web/tools/status-hosts.test.mjs`, `web/tools/settings-example.test.mjs`; role-assertion edits in the existing specs the rulings name.
- CI: `ci/install-tier.sh`, `ci/install-tier/settings.sh`, `ci/tests/install-tier-cli.test.sh`, `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh`.
- Contract: `contract/settings.json` line 111 only.

### Review findings

- Review pass 2026-12-08: 33 findings (high 2, medium 4, low 23, false 4). Patched: Approve offered again on the opened decision after the no-answer-yet notice (high, two layers); node-identity and always-true assertions in `status-regions.spec.ts`, `settings-panel.spec.ts` and `components/settings.spec.ts`; `aria-describedby` from each radio to its readings; a trailing space; `Frame.stop()` moved to `afterEach`. Deferred (spec frontmatter `deferred:`): regions created with their content in the in-place region and the todo strip after a ready state (medium; the fix needs the specs the rulings bar), and identity coverage for eight templates (medium). Every rejected finding and its reason is in `## Review Triage Log`.
- Follow-up review recommended: true. Unverified risk: the patched high (Approve offered after a no-answer-yet) is pinned by a jsdom case on `DecisionDetailComponent` only; no browser or stack case produces a 65 s no-answer.

### Verification (final pass)

- Slot E compile of the Text classes: clean at the implement stage; the review pass changed no ObjectScript.
- `ci/catalogs.py check`, `ci/tests/catalogs.test.sh`, `npm run generate`, `npm run lint`: green.
- `ng test` on the settings, shell, decisions, strip and other-views areas: 17 files, 546 tests green; `node --test tools/`: 288 green.
- Gallery: `components/settings.spec.ts`, `shared-components.spec.ts`, `decision-detail.spec.ts`, `strip.spec.ts`: 260 passed.
- `e163` on a fresh `1 2a` release tree: `browser/settings.spec.ts` and `browser/shippable-stock.spec.ts`: 4 passed, none skipped; torn down.
- `ci/tests/install-tier-cli.test.sh`, `ci/tests/package-files.test.sh`: green. `ci/install-tier.sh --settings`: rc=0, `settings_seconds=108` (119 at the implement stage; both give the 5 minutes added to 122).
- `ci/tests/web.test.sh`, `ci/signature.py check`, `ci/readme.py check`, `ci/static-checks.sh`, `ci/tests/python-unit.test.sh` (890 tests), `ci/tests/contract-step-2a.test.sh`, `ci/tests/contract.test.sh`: green.
- Known reds not seen (not run): `ci/tests/tier2/status.test.sh` (DW-465) and the `ExecutorTest` timing method (Epic 12).

### Residual risks

- The live region of the in-place region and the todo strip is created with its notice when a failure follows a ready state (deferred above).
- The browser journey's pack-first assertions run only where `/v1/strip` serves the job (Epic 15).
- The progress-line-within-1 s check of the browser spec is timing based.

### Verification run (implement stage)

- Slot E (`ocudocket-slot-e`, SC; IRIS 2026.1, build 234U): the Text classes loaded and compiled clean.
- `python3 -I ci/catalogs.py check`, `ci/tests/catalogs.test.sh`: green. `npm run generate`, `npm run lint`: green.
- `npx ng test --watch=false` (whole suite): 28 files, 838 tests green; `node --test tools/`: 288 green (includes `status-hosts.test.mjs` and `settings-example.test.mjs`).
- Gallery: the whole `components/` suite green in Chromium (light and dark), `components/settings.spec.ts` included (20 tests).
- `e163` (fresh release tree, steps `1 2a`): `browser/shippable-stock.spec.ts` (2 tests) and `browser/settings.spec.ts` (2 tests) green, one spec per run, with a reset between a failed first attempt and the green runs. Torn down.
- `bash ci/install-tier.sh --tree <tree> --settings`: rc=0, `settings_seconds=119` (install 97 s). Timeout term: 119 x 2 = 238 s, next 5 minutes: 5, so `install-probes` 122 + 5 = 127.
- `ci/tests/install-tier-cli.test.sh`, `ci/tests/package-files.test.sh`, `ci/tests/web.test.sh`, `ci/static-checks.sh`, `ci/signature.py check`, `ci/readme.py check`, `ci/tests/python-unit.test.sh`, `ci/tests/contract-step-2a.test.sh`, `ci/tests/contract.test.sh`: green.
- Known reds on this base were not seen (`ci/tests/tier2/status.test.sh` and the `ExecutorTest` timing method were not run in this stage).

### Mutations (Rule 19: applied, red observed, reverted from a scratchpad backup, tree fingerprint unchanged)

- mutation: AC 1 (entry order): `area.ts` order set to `VIEW_ENTRY_ORDER.dashboards` -> `settings-panel.spec.ts` red (the area case and the order case).
- mutation: AC 2: the `Set at install` line dropped (`@if (false)`) -> `settings-panel.spec.ts` red (the fixed-rows case and the changes-stopped case). The row `min-height` removed -> `components/settings.spec.ts` red (the row and segment height case, light and dark).
- mutation: AC 3: `unavailable` never set for the current value -> `settings-panel.spec.ts` red (three cases, "Choose another value." among them). The segment `min-height` from `control-lg` to `touch-min` -> `components/settings.spec.ts` red (the 48 px case, light and dark).
- mutation: AC 4 (DW-353): the runner not taking the lock (`release` a no-op) -> the four lock cases of `settings-panel.spec.ts` and three `press-lock.spec.ts` cases red. The notice passed the served `effect` -> the "Done." text case of `settings-panel.spec.ts` red; the browser half of this mutation was not run (the exact-text assertion of `browser/settings.spec.ts` names the sentence only, and the unit case is the pin that was run).
- mutation: AC 5: `refused()` shown as `failed` -> both refusal cases red. "Try again" wired to `change` -> the failed-outcome case red (the list is not read again).
- mutation: AC 6: the `changesStopped` guard removed from the panel -> the changes-stopped case red.
- mutation: AC 7 (DW-370): `PRESS_LIMIT_MS` set to 0 -> nine cases red: `press-lock.spec.ts`, `settings-panel.spec.ts`, `decisions/press-deadline.spec.ts` and `strip/press-deadline.spec.ts`.
- mutation: AC 8 (DW-371): `role`/`aria-live` put back on `result-notice`'s host -> `status-hosts.test.mjs` red (no role outside the status component), and seven cases of `status-regions.spec.ts` and `shared-components.spec.ts` red.
- mutation: AC 9: `changed.answered` not called -> `settings-panel.spec.ts` red, and `browser/settings.spec.ts` red on a stack built from the mutated tree (`.kpi-tile-changed` count 0, expected 1). The `--settings` case without `shippable-stock.spec.ts` -> `install-tier-cli.test.sh` red (its pin of the case's two specs, in order). Its workflow step removed -> the `package-files.test.sh` mutant "the settings step removed from install-probes" fails the mode order check, as the test requires.
- mutation: AC 10 (DW-470): line 111 put back to `storm-warning-lookahead` -> `settings-example.test.mjs` red.

### Rework pass 1 (DW-418, 2026-12-08)

Status: done
Blocking condition: none

- Summary: a failed Approve now queues a reconcile as a failed Confirm does (AD-7). `Approve.Fail` is `Action.Failed` (sentence `items.failed.decision-action`) followed by `QueueReconcile`, and the three failed calls of `Approve.Run` (record unreadable, recheck or log-entry check, executor not done) go through it. The change is fitted to Epic 13's Approve (the reload after a plan is untouched).
- Files changed: `src/OcuDocket/Flow/Approve.cls` (`Fail`, three call sites, class doc); `src/OcuDocket/Test/Flow/ApproveTest.cls` (the reconcile assertion in the executor-failure test, the record-unreadable test and each recheck case); `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls` (the spent issue reads workflow action error or closed); this spec. No other path.
- Review findings (rework pass): 13 findings, patched 1 entry (medium: the reconcile assertion on the two other failed routes, two un-routing mutations recorded), deferred 1 (the first-run flake of `ApproveTest` after an `up` or `reload`, medium unverified, in the frontmatter), rejected 11 with their reasons in `## Review Triage Log`. No high.
- Follow-up review recommended: false (this pass patched no high).
- Verification: early runs before the change (Epic 13 retro heads-up U-146): `ApproveFlowTest` 4 methods green, `ConfirmFlowTest` 3 green, `CandidateReconcileTest` 17 green, `ApproveTest` 17 green. After the change on a fresh `e163` (steps `1 2a`): `ApproveTest` 17 methods, 298 asserts green (second run); `ci/tier3/approve.test.sh` `approve_fails=0`; `ApproveFlowTest` 4 methods, 150 asserts green; three mutations red then restored (`## Verification`, DW-418 additions). `Approve.cls` compiled clean on slot E (`ocudocket-slot-e`, SC) by the handoff. After the review patches: `bash ci/static-checks.sh` rc=0, `bash ci/tests/python-unit.test.sh` 976 tests green, `ci/catalogs.py check` ok. Web and contract checks were not re-run: nothing under `web/`, `contract/` or `ci/` changed in this pass. Known reds not seen: `ci/tests/tier2/status.test.sh` (DW-465) and the `ExecutorTest` timing method (Epic 12) were not run.
- Residual risks: the first `ApproveTest` run after a stack `up` or `reload` fails one or two unrelated methods (deferred). A hosted run should warm up or rerun before it trusts a first red. The slot E load of `Approve.cls` needed `allowStorageRegeneration` because the file carries no Storage block and slot E's copy had one (slot only).
- Footprint extension: `src/OcuDocket/Flow/Approve.cls` and the two Approve test classes, by the orchestrator's grant for this task only.

### Rework pass 2 (smoke S-1..S-4, 2026-12-08)

Pass outcome (superseded by pass 2b below): blocked on a Docker hang

- Summary: the one stack of this pass (`r2a`, lane `epic-16b`) never finished starting under a host load of 240 to 390: IRIS inside stayed at its start line for over 10 minutes, then `docker ps` answered in 18 to 20 s and a `down` timed out. Nothing was measured, so S-1 to S-4 and their proof stay unticked.
- Edited, not compiled or run: `src/OcuDocket/Test/Api/ShippingRuleCase.cls` (S-1: `SetMinimum` notes a change and `Restore` rebuilds the shippable-stock cube after the as-of date is put back, as `ShippableStockTest.Restore` does). This is a footprint extension by the orchestrator's S-1 ruling.
- Next: re-dispatch when the daemon answers within 10 s; measure `capture-time` and `reset-number` at class and script boundaries for S-2; helper scripts `r2-class.sh` and `r2-cap.sh` are in the session scratchpad.

### Rework pass 2b (smoke S-1..S-4, 2026-12-09)

Status: done
Blocking condition: none

- Summary: no product class is at fault; the four smoke reds were test-harness state, fixed in the helpers. S-1: `ShippingRuleCase.SetMinimum` builds the shippable-stock cube again after a write that changes the days (the hold of `CandidateKpiFixture` wrote 14 over a cube built at 21). S-2: a reset returns 21 (Story 16.2's AC holds); the 14 came from the fixture's hold in `ci/tier2/settings.test.sh` and `MinimumDaysFlowTest.Stage`, now released. S-3: linked to the same presses: `MinimumDaysTest` and `MinimumDaysFlowTest` left the real shipping rule decision's analysis running, which blocks the analysis item restart; `ShippingRuleCase.ClearDecision` clears it. S-4: not reproduced, green on three trees and in the full tier 3.
- Files changed (the test files are footprint extensions: Epic 13's helper by the orchestrator's S-1 ruling, the others by the S-2/S-3 findings): `src/OcuDocket/Test/Api/ShippingRuleCase.cls`, `src/OcuDocket/Test/Api/ShippingRuleTest.cls` (one new test), `src/OcuDocket/Test/Flow/MinimumDaysTest.cls`, `src/OcuDocket/Test/Tier3/Flow/MinimumDaysFlowTest.cls`, `ci/tier2/settings.test.sh`, this spec.
- Review findings: 21 findings, patched 2 (a rebuild in `Restore` that a mutation run showed to be a no-op, removed with its flag; an assertion that the two reference figures differ), none deferred, 19 rejected with their reasons in `## Review Triage Log`. No high.
- Follow-up review recommended: false (this pass patched no high).
- Verification: `bash ci/static-checks.sh` rc=0. Full `ci/tier.sh 2`: 91 classes, 881 methods, 16 scripts, green, `tier_seconds=1247` and, on the final tree, `1236`. Full `ci/tier.sh 3`: 11 classes, 71 methods, 7 scripts, green, `tier_seconds=3167` (the tree before the last patch; the patch touches code only tier 2 runs). Mutation lines under `## Verification` ("Rework 2b mutations", "Review 2b additions").
- Residual risks: `MinimumDaysTest` and `MinimumDaysFlowTest` take 50 to 100 s longer each; tier 2 at 20.6 minutes stays under its 30, tier 3 at 52.8 minutes under its 117. `MinimumDaysTest.TestAChangeTo14...` can fail on a first run right behind `ApproveTest` (also on HEAD; unchanged). Known, not this story's: the `ExecutorTest` timing method on hosted runners (Epic 12); DW-489. The finalize tree was not clean of the lead's own cycle-log line (`cycle-log-epic-16.md`, appended during the pass); it is not part of this commit.

### Rework iteration 3 (2026-12-09)

Status: done
Blocking condition: none

- Summary: DW-506 fixed in the test (`MinimumDaysTest.TestAChangeTo14...` clears the real shipping rule decision and settles first, then settles the queued reconcile before counting the version once); DW-505 done (`ShippingRuleCase.ClearDecision` returns a `%Status`, `Analyzing` and `RecomputeTest.Settle` report a status, and `MinimumDaysTest.OnAfterAllTests`, `MinimumDaysFlowTest.Unstage` and its test, and the script's cleanup trap report it). Test code and one CI script only; no product class.
- Files changed: `src/OcuDocket/Test/Api/ShippingRuleCase.cls`, `src/OcuDocket/Test/Api/ShippingRuleTest.cls` (one new test), `src/OcuDocket/Test/Flow/MinimumDaysTest.cls`, `src/OcuDocket/Test/Flow/RecomputeTest.cls`, `src/OcuDocket/Test/Tier3/Flow/MinimumDaysFlowTest.cls`, `ci/tier3/minimum-days.test.sh`.
- Review: 4 layers; patches applied 2 (low: the script header, the DW-506 mutation line); deferred none; every reject has its reason in `## Review Triage Log`. Follow-up review recommended: false (no `high` patched).
- Verification: fresh default stack `e16r5`: `ShippingRuleTest` 8 of 8, `AfterInstallTest` 15 of 15, `MinimumDaysTest` 11 of 11, forward and reversed; tier 3 stack `e16t3`: `MinimumDaysFlowTest` 1 of 1 and `ci/tier3/minimum-days.test.sh` `minimum_days_fails=0`; both stacks torn down; `bash ci/static-checks.sh` rc=0 after the review patches (comment-only). The full tiers are the lead's.
- Residual risk: `TestAChangeTo14...` now takes about 1 to 2 minutes longer (the clear waits for the analysis of the raised issue, up to 40 polls of 3 s); the tier 2 timeout margin is the lead's to check. The give-up branches and the callers' reporting are not pinned by a test.
