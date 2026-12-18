---
title: "Story 19.1: Add Part 1's four steps and the item the guide names"
type: 'feature'
created: '2026-12-12'
status: 'done'
review_loop_iteration: 0
baseline_revision: '675807f6bce101b13055b13f60cba13abdafab60'
baseline_commit: '675807f6bce101b13055b13f60cba13abdafab60'
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-19-context.md'
  - '{project-root}/_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/EXPERIENCE.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** The guide's Part 1, "Try a decision · about 2 minutes", has no steps on the real screen: no guide file supplies steps 1 to 4, nothing names the open item to try, and `NEXT_STEP_UID` (the "Next step" marker) has no production writer. Epic 4's strip also overflows a 320 px page with the guide on (DW-346).

**Approach:** Four new guide files, one per step, in the four step 2a area folders (`decision-count`, `decisions`, `strip`, `log`), modeled on Part 2's guide files. Add one configuration list for the named-item order and a pure picker over the answers the screen already loaded. Add a new catalog class for Part 1's Fixed wording. Two small frame edits (FE-1: the strip shares its load, as the decision list does; FE-2: the strip's row wraps on a narrow page) are needed and wait on the lead's ruling.

## Boundaries & Constraints

**Always:**
- Fixed wording is used exactly as the ACs give it: labels "Open the largest decision", "Read the recommended option", "Approve it", "Open the decision log"; step 1 "Open the largest decision: Stop buying parts that are already covered." / "Open the next decision: {title}." / "Open the next job: {title}."; step 2 "Read the reason and the notes, then approve." / "Read the reason, then approve." / "Read what it will do, then confirm."; step 3 "Approve it." / "Confirm it."; step 4 "Open the decision log.". `{title}` is the served row or job title as the screen shows it.
- The named item is the first kind of `NAMED_ITEM_ORDER` = `stop-buying, short-today, order-short-parts, move-suppliers, remove-expired-stock, chase-overdue-shipments, shipping-rule` that the status lists in `features` and that has an open item. A decision row is open when `state === 'open'`; its kind is the uid's part before `__` (AD-27). A job is open when `state === 'open' && confirm === true && list !== true`. Failed, settled and confirmed items and the pack-first list are never named. A kind with no feature or no row is absent.
- The guide reads only answers the screen already holds: the decision list's shared load (`DecisionListAnswer`) and the strip's shared load (`StripAnswer`, FE-1). No Part 1 file calls `ShellApi`, uses `sessionStorage` or `localStorage`, or starts a load.
- Steps complete only from the existing step events (`events.ts`): 1 on `decision-open`, `job-rows-open` or `confirm-pressed`; 2 on `approve-pressed` or `confirm-pressed`; 3 on `approve-applied` or `confirm-applied`; 4 on `log-open`. Part 1's order is the frame's `applyEvent`.
- Steps 1 to 3 have no `opens`, so they get no "Open it" button and no label link. Step 4 has `opens: '/log'`.
- The marker names the named item's uid only while the current step is 1, 2 or 3. Otherwise it names none. Rows already hide it with the guide off.
- New catalog keys go in one new catalog class. The guide's lines carry no figure (DW-447).

**Never:**
- Edit any Epic 4, 11 or 17 file, or another epic's spec or test, except FE-1 and FE-2 once the lead grants them. Never edit a held file (`held-files.txt`).
- Use the frame's `waiting` in this story. The "nothing open" lines, Part 1 waiting and the finish's Part 1 sentences are Story 19.2's.
- Add a guide control that approves, confirms, agrees, selects or navigates other than opening `/log`.
- Change `contract/`, `OcuDocket.Api`, `expected/` or any ObjectScript other than the new catalog class.
- Pin a figure, a short-today part name or an option wording that Epic 32 may change.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Fresh list | `decisionLists.mustShip` and `stripAnswers.mustShip` published; features list `decisions`, `strip`, `log` and the kinds; no step done | Step 1 current; "Next" line `guide-part-one.open.first`; `NEXT_STEP_UID` = `stop-buying__all` | none |
| Later place, decision | `stop-buying` row absent; a `short-today` (or `shipping-rule`) row open | `guide-part-one.open.decision` with that row's served title; marker = its uid | none |
| Later place, job | No open decision of places 1–4; `remove-expired-stock` job open with `confirm` | `guide-part-one.open.job` with the served job title; marker = the job uid | none |
| Skipped items | Failed row; confirmed job; failed job; job with `confirm: false`; the pack-first list | Never named; the next open item in the order is named | none |
| Absent kind | A row whose kind is not in `features`; `move-suppliers`, `chase-overdue-shipments` with no feature | Skipped silently | none |
| No answer yet | Before sign-in, area absent, or home never shown in this page life | The file's own line (`open.first`); marker null; no API call | Hooks read only root signals |
| Off home | The list and strip have left the screen, so their answers are cleared | The last named item is kept | none |
| Answers in flux | Large-amount step open, a press running, frame paused, or only one of the two loads ready | Unchanged until both present loads are `ready` with a new answer | none |
| Named item gone | A new answer no longer lists it as open (settled elsewhere, failed, gone) | At step 1 the line names the next open item. At steps 2–3 the line is the step's own. The marker moves | none |
| Step 2 line | Step 1's record: `hasNotes: true` / `hasNotes: false` / a job detail (no `hasNotes`) | `read.notes` / `read.reason` / `read.job` | No record: the file's own line |
| Step 3 line | Step 2's record holds `option` / holds `rowsOpen` | `approve.approve` / `approve.confirm` | No record: the file's own line |
| Step 4 | Step 3 done | "Open the decision log." with "Open it" opening `/log`; label is a link to `/log` | none |
| Events | `confirm-pressed` with steps 1–2 open; `log-open` before step 3 | Steps 1 and 2 done together; `log-open` completes nothing | none |
| Marker scope | Current step 4, a Part 2 step, or finished | `NEXT_STEP_UID` null | none |
| Changes stopped | `changesStopped` true at step 2 | Line unchanged; no step waits; the labels of steps 5–8 still link | none |
| Fresh list mid-route | Steps 1–2 done; answers become `mustShip` again | Steps kept; step 3 current; marker on `stop-buying__all` | none |
| F-8 (1) | Part 2's four steps done, Part 1 at step 2 | Not finished; current is step 2 | none |
| 320 px (DW-346) | Guide on, step 1 or 4, page 320/375 px | No sideways scroll | FE-2 |

</intent-contract>

## Code Map

- `web/src/app/guide/steps.ts` -- `GuideFile` (L41-50): `number`, `label`, `next` (static key), `event` (string or list), `opens` (absent = no button, no link), `live()` (called once in `Guide`'s constructor, in injection context) and `finish`. Read only.
- `web/src/app/guide/guide-state.ts` -- `Guide`: `lives` set in the constructor (L123-132); `current` L104; `nextLine` L108 (live `next` wins over the file's key); `done()` holds each step's first `{detail, resetNumber}`; `report` L149. A live hook must not `inject(Guide)` (circular while constructing). Read it lazily through `Injector` inside a computed or effect. Read only.
- `web/src/app/guide/progress.ts` -- `applyEvent` (Part 1 in order, one event may complete 1 and 2), `waitingSteps`/`isFinished` (F-8 (1)). Read only.
- `web/src/app/guide/guide-strip.component.ts` L69 `opens` (button only when the current step has `opens`); `.html` labels are `<a>` only with `opens`. `.css` `.row` L19 is FE-2.
- `web/src/app/guide/events.ts` -- event names. Details: `decision-view.component.ts` L99-100 `{uid,title,state,hasNotes}`; `job-row.component.ts` L89 `{uid,title}`; `confirm-press.ts` L101 `{uid,title,rowsOpen}`, L125 applied `{uid,title,figure,before,after}`; `approve-press.ts` L112 `{uid,title,option}`, L144 applied; `log/decision-log.component.ts` L72 `log-open` (no detail).
- `web/tools/gen-areas.mjs` L51-53 -- one `guide.ts` per folder with `area.ts`. Folders and features: `decision-count` (`decisions`), `decisions` (`decisions`), `strip` (`strip`), `log` (`log`). All three API areas are step 2a (`Api/Decisions.cls`, `Strip.cls`, `Log.cls` `Step = "2a"`). `web/src/app/guide/` has no `area.ts`, so new non-`guide.ts` files there are ignored by the generator.
- `web/src/app/shell/next-step.ts` -- root `NEXT_STEP_UID` (the guide's files write it). Read by `decisions/decision-row.component.ts` L37 and `strip/job-row.component.ts` L65, both `guideOn && uid`.
- `web/src/app/decisions/decision-list-answer.ts` -- root `DecisionListAnswer.current` (the list's `VersionedLoad<DecisionList>`, set while the list is on screen, cleared on destroy). This is the precedent FE-1 copies.
- `web/src/app/strip/todo-strip.component.ts` -- private `loaded = versionedLoad(getStrip)`; constructor L63, `onDestroy` L75. FE-1.
- `contract/decisions.json` `DecisionRow` (no `kind`; `state` open|failed); `contract/strip.json` `Job` (`kind`, `state` open|confirmed|failed, `confirm`, `list`, `title`). Fixtures: `web/tools/contract-examples.mjs` `decisionLists(...)` (`mustShip`, `withFailed`, `noneLeft`, ...) and `stripAnswers(...)` (`mustShip`, `failedJob`, `confirmed`, `jobLeft`, ...).
- `web/src/app/{on-time,lots,humidity,warehouse}/guide.ts` -- siblings. `lots/guide.ts` is the `live()` precedent (an injection-context computed).
- `src/OcuDocket/Text/Guide.cls`, `OnTime.cls` -- catalog class pattern (`Prefix`, `Step`, `XData Entries`). `ci/catalogs.py` (unique prefix, `<prefix>.<thing>.<part>`, US spelling); `ci/steps.py` (a catalog's `Step` is a known step).
- `web/tools/lint-screen.mjs` L29-32 -- `sessionStorage` and `localStorage` are forbidden outside `guide-state.ts` (a spec too, except `guide.spec.ts`). Tests clear progress with `Guide.runAgain()`.
- `web/src/app/guide/gallery/guide-harness.ts` (`?guide`) and `web/components/guide.spec.ts` L308-380 -- the measured heights at 1024 (271 at a two-line step 1, 245 at one line, finish 185). The harness has its own test steps, so the real Part 1 lines are measured by putting the line's text into `.next-words`.
- `web/browser/stack.ts` `readSteps`/`writeSteps`/`restoreSteps`; `web/browser/pack-list.spec.ts` L104 switches `'0 1 2a 3'` on a stack. Both are precedents for the stack spec.

## Tasks & Acceptance

**Execution:**
- FE-1 (granted, lead ruling U-213) `web/src/app/strip/strip-answer.ts` (NEW, root `StripAnswer { current = signal<VersionedLoad<Strip> | undefined>(undefined) }`, a copy of `DecisionListAnswer`), plus `web/src/app/strip/todo-strip.component.ts` (EDIT, Epic 11): set `StripAnswer.current` to `this.loaded` in the constructor, and clear it in the existing `onDestroy` when it is still its own -- the one shared strip load the guide reads.
- FE-2 (granted, lead ruling U-213) `web/src/app/guide/guide-strip.component.css` (EDIT, Epic 4): in `.row`, add `flex-wrap: wrap;` and `row-gap: var(--spacing-8);` -- DW-346.
- FE-3 (granted, lead ruling U-213) `web/src/styles/print.css` (EDIT): hide the guide's "Next step" pill on a decision or job row (`ocu-decision-row ocu-status-pill[data-tone=guide]` and the job row's equivalent; read `decision-row.component.html` / `job-row` for the real selector) -- DW-492. Pin it with a tier 1 or gallery check that the print rules hide the pill (emulate print media in the gallery spec).
- `src/OcuDocket/Text/GuidePartOne.cls` -- NEW catalog `OcuDocket.Text.GuidePartOne`, `Prefix = "guide-part-one"`, `Step = "2a"`, with the 13 Fixed texts: `open.label`, `open.first`, `open.decision`, `open.job`, `read.label`, `read.notes`, `read.reason`, `read.job`, `approve.label`, `approve.approve`, `approve.confirm`, `log.label`, `log.next` (each `guide-part-one.<thing>.<part>`). These are Part 1's words.
- `web/src/app/guide/part1-order.ts` -- NEW: `NAMED_ITEM_ORDER` (the one configuration list, AD-18), and pure `namedItem(list, strip, features)` → `{uid, title, job: boolean, first: boolean} | null` and `stepOneLine(item)` → `GuideLine` (first → `open.first`; decision → `open.decision {title}`; job → `open.job {title}`). Pure, so tier 1 covers every place.
- `web/src/app/guide/part1-live.ts` -- NEW injection-context helpers: `namedItemNow()`, a `linkedSignal` over `DecisionListAnswer`, `StripAnswer` and `Frame.features()`. It gives a new pick only when every present load (`decisions`, `strip` by features) is `ready`, else the previous one (initially `undefined`). `recordOf(stepId)` reads `injector.get(Guide).done()[stepId]?.detail` lazily, in try/catch → null. `markNamedItem(named)` is an effect that writes `NEXT_STEP_UID` = named uid when `Guide.current()?.number` is 1 to 3, else null. It is written untracked.
- `web/src/app/decision-count/guide.ts` -- NEW step 1: `id 'try-open'`, `number 1`, `label open.label`, `next open.first`, `event [decisionOpen, jobRowsOpen, confirmPressed]`, no `opens`. `live()` starts `markNamedItem` and returns `{ next: stepOneLine(item) }`, or null when no item is known.
- `web/src/app/decisions/guide.ts` -- NEW step 2: `id 'try-read'`, `number 2`, `next read.notes`, `event [approvePressed, confirmPressed]`, no `opens`. `live()` is from `recordOf('try-open')`: `hasNotes === true` → notes, `false` → reason, no `hasNotes` → job, no record → null.
- `web/src/app/strip/guide.ts` -- NEW step 3: `id 'try-approve'`, `number 3`, `next approve.approve`, `event [approveApplied, confirmApplied]`, no `opens`. `live()` is from `recordOf('try-read')`: `option` → approve, `rowsOpen` → confirm.
- `web/src/app/log/guide.ts` -- NEW step 4: `id 'try-log'`, `number 4`, `label log.label`, `next log.next`, `event logOpen`, `opens '/log'`.
- `web/src/app/guide/part1-order.spec.ts` -- NEW tier 1: every place in the order (each of the seven kinds named in turn, built from the fixtures by removing earlier kinds), every skipped state, absent features, the job wordings, and `stepOneLine` per place. Titles come from the fixtures, never typed.
- `web/src/app/guide/part1-steps.spec.ts` -- NEW tier 1 with the real `Guide` and the real generated `guideSteps` (stub `Frame` signals and `Session` status; answers set on `DecisionListAnswer`/`StripAnswer` with fake `VersionedLoad`s; a `ShellApi` spy that must stay uncalled). It covers every Matrix row but 320 px. It also checks: the four Part 1 steps with their labels in order; each done condition through `Guide.report`; steps 1–3 without `opens` and step 4 with `/log`; each Part 1 Next text but `open.*` at most 45 characters; and DW-447 (no Part 1 text holds `$` or a digit). Progress is reset with `runAgain()`.
- `web/src/app/strip/strip-answer.spec.ts` -- NEW (with FE-1): the strip publishes its load while mounted and clears it on destroy (uses `strip.spec-setup.ts`).
- `web/components/guide-part1.spec.ts` -- NEW gallery spec on the `?guide` harness: at 1024, with each one-line Part 1 text (`read.*`, `approve.*`, `log.next`) put into `.next-words`, the words are one line (26) and the strip keeps its one-line height. `open.first` takes two lines (52) and the strip is 271. DW-346: at 320 and 375 px, with the guide on at step 1, at step 4 ("Open it") and at the finish, `scrollWidth <= clientWidth` and no element in `ocu-guide-strip` ends past the width.
- `web/browser/guide-part1.spec.ts` -- NEW stack spec (Rule 3). It reads the steps and writes `'0 1 2a'`, then restores and reads them back. It checks the four Part 1 labels; step 1 current with the Fixed line (catalog dump); exactly one "Next step" pill, on the row with the served `stop-buying` title; no "Open it" and no link on labels 1–3; the line two lines high at 1024; and no sideways scroll at 320. It then opens the marked row: no pill inside the view, step 1 done, and step 2's line chosen by the served decision's notes. It makes no Approve.

**Acceptance Criteria:**
- Given the four new guide files and a stack with step 2a on, when the home view loads with the guide on, then Part 1 "Try a decision · about 2 minutes" shows the four labels in order. Step 1 is current with "Open the largest decision: Stop buying parts that are already covered." on two lines at 1024. The marker is on that row only. No "Open it" and no label link show at steps 1–3.
- Given the named-item order and the steps' done conditions, when the tier 1 specs run, then they cover each place in the order, the job wordings, each done condition and each Matrix row. Every "Next" line but step 1's is at most 45 characters, and the gallery shows the strip keeping its measured height.
- Given step 4 is current, when "Open it" or step 4's label is pressed, then the decision log opens. Nothing approves, confirms, agrees or selects.
- Given the guide is on at 320 px (DW-346), when the strip renders at step 1, at step 4 and at the finish, then the page does not scroll sideways, and the 1024 heights (271, 245, 185) are unchanged.
- Given the Part 1 catalog and lines (DW-447), when they render, then they quote no figure. Every title shown is the served one.
- Given a printed home view with the marker on a row (DW-492), when print media applies, then the "Next step" pill does not show.
- Given this story's diff, when `git diff --name-only` is read against the epic base, then outside new files it touches only the files FE-1, FE-2 and FE-3 name.

### Review Findings

Code review 1 (2026-12-12, full: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). Each line: severity, fix-risk, footprint, spec-status.

- [x] [Review][Patch] The opened decision at 320 and 375 px with the guide on (DW-346's named symptom) is never measured: add a stack test that opens the marked decision (by its address, see DW-652) and checks no sideways scroll at step 2 -- med, fix-risk low (one new test in an own file), in-story, clear [web/browser/guide-part1.spec.ts:171]
- [x] [Review][Patch] The stack test "opening the decision log before step 3" asserts before the log has answered, so `log-open` may not have fired yet (Rule 19 readiness): wait for the log's answer and a drawn frame first -- med, fix-risk low, in-story, clear [web/browser/guide-part1.spec.ts:144]
- [x] [Review][Patch] No test runs the live hooks with the step 2a areas absent while answers are still published (Matrix "No answer yet", F-8 (4)) -- med, fix-risk low, in-story, clear [web/src/app/guide/part1-steps.spec.ts:194]
- [x] [Review][Patch] The "named item gone" test at steps 2 and 3 expects only lines equal to the files' own fallback lines, so a hook returning null would pass: add the no-notes, job and Confirm records -- med, fix-risk low, in-story, clear [web/src/app/guide/part1-steps.spec.ts:281]
- [x] [Review][Patch] The changes-stopped test checks the Part 2 files' static `opens` (cannot fail) and a line equal to the fallback: check the rendered strip (line from a no-notes record, step 2 current, steps 5 to 8 still label links) -- med, fix-risk low, in-story, clear [web/src/app/guide/part1-steps.spec.ts:390]
- [x] [Review][Patch] The step 4 test title says the label is pressed, but only its `href` is read: press the label too -- low, fix-risk low, in-story, clear [web/src/app/guide/part1-steps.spec.ts:463]
- [x] [Review][Patch] `strip-answer.spec.ts` "follows a new answer ... when the state version moves" calls `reload()` and never moves the version -- low, fix-risk low, in-story, clear [web/src/app/strip/strip-answer.spec.ts:28]
- [x] [Review][Patch] `part1-order.spec.ts` "reads the kind ... of a job from its kind" has no job assertion: title to what it asserts -- low, fix-risk low, in-story, clear [web/src/app/guide/part1-order.spec.ts:80]
- [x] [Review][Patch] Step 1's doc comment says "a job is confirmed"; the event is the Confirm press -- low, fix-risk low, in-story, clear [web/src/app/decision-count/guide.ts:21]
- [x] [Review][Patch] The stack spec's header says an install tier runs it (none does), and a stack started without steps `1 2a` fails with no hint of the start it needs -- low, fix-risk low, in-story, clear [web/browser/guide-part1.spec.ts:18]
- [x] [Review][Defer] No CI path runs `web/browser/guide-part1.spec.ts`: every other stack spec is named in an install-tier script, `default.sh` runs it without `OCD_SCREEN_STACK` so it skips, and no tier stack starts with steps `1 2a` but `--settings` -- med, fix-risk low, out-of-story (another epic's tier script; AC 7), clear [web/browser/guide-part1.spec.ts:58] -- deferred: DW-648, routed to 19-3 (its stack specs need the same `1 2a` start and a tier)
- [x] [Review][Defer] On a state version move both loads stay `ready` while they reload, so the pick can briefly mix the new list with the old strip (or the reverse) until the second answer; the "both ready" guard holds only for each load's first answer -- low, fix-risk med (tracking the version per answer adds timing cases), in-story, clear [web/src/app/guide/part1-live.ts:38] -- deferred: DW-649, wontfix-accepted
- [x] [Review][Defer] Steps 2 and 3 take their words from whatever step 1 and 2 recorded, so opening a settled or failed decision or a non-confirming job's rows first gives "then approve" or "then confirm" for an item without that control -- low, spec-bound (ruling R-2; "anything the reader opens counts") [web/src/app/decisions/guide.ts:16] -- deferred: DW-650, by-design
- [x] [Review][Defer] Test helpers copy siblings: the gallery `press()` is `components/guide.spec.ts`'s, the stack `read()` is the one in `pack-list.spec.ts` and three other stack specs (Rule 2) -- low, fix-risk med (a shared helper means editing other epics' specs; AC 7), out-of-story, clear [web/components/guide-part1.spec.ts:65] -- deferred: DW-651, wontfix-accepted
- [x] [Review][Defer] Found by this review's stack run: at 320 by 700 px the sticky app header is 671 px tall (227 px at 375), with the guide on or off, so it covers the home view's rows at every scroll position and a click on the marked row cannot land -- med, fix-risk med, out-of-footprint (the shell header; this story's CSS is scoped to the guide strip), clear [web/src/app/shell/app-header.component.css:4] -- deferred: DW-652, escalated

Rejected:
- low: step 1's filled line is never measured at 1024 (blind 4, edge 8) -- the longest served decision or job title is 42 characters, so "Open the next decision: {title}." is at most 67 characters, shorter than the two-line `open.first` (71). Real only if a title passes about 46 characters.
- low: the job-row print selector has no effect alone, and its test pins only the rule (blind 6, verification-gap other) -- FE-3's ruled wording names both rows; the test comment says so, and AC 6 has its mutation.
- low: with nothing open, step 1 keeps the file's line and Part 1 never ends (edge 1) -- spec-bound: Story 19.2's "nothing open" lines and waiting.
- low: no pick while a load's first answer failed or its slot is not on screen (edge 4) -- spec-bound: Matrix "Answers in flux".
- low: at steps 2 and 3 the marker stays on the named item, not on the item being acted on (edge 6) -- AC-bound: the marker is on the named item's row.
- false: a served title with a digit ("Keep or relax the 3-week shipping rule") quotes a figure (edge 7) -- AC 5 asks for the served title as the screen shows it; DW-447 forbids a hand-worked figure, not served text.
- false: the strip wraps between 375 and 1024 px untested (edge 9) -- the row wraps only where its items would otherwise overflow; the 1024 heights and the 320/375 fit are pinned.
- low: AC 7 has no pinning test (verification-gap R19) -- a file-list AC; `git diff --name-only 675807f6` shows only the three ruled frame files outside new files.
- low: three Matrix rows have no mutation line (verification-gap R19) -- Rule 19 asks one per AC; the two rows patched above get theirs.
- false: "is empty before the strip is on screen" cannot fail (verification-gap R19) -- it fails if `StripAnswer` starts holding a load, which the guide relies on not doing.
- low: the pack-first assertions pass whatever the `list` filter does (verification-gap R19) -- the kind is outside the order; the `list` filter has its own test.
- low: "no pill inside the view" cannot fail today (verification-gap R19) -- the AC holds by construction; the check guards a later change.
- low: the before-sign-in marker check cannot fail (verification-gap R19) -- the same test's no-API-call and no-step checks can.
- low: the chase job and a second order-short-parts row are typed in `part1-order.spec.ts` (acceptance 1) -- no contract fixture holds a chase job; the served-title pass-through is pinned at the fixture places.

## Spec Change Log

- 2026-12-12 (lead, spec gate): FE-1, FE-2 granted and FE-3 (DW-492) added under lead ruling U-213 (veto window); epics.md 19.1 AC 1 amended to allow exactly these three frame edits. Status reset from `blocked` to `ready-for-dev`. Steps 2 and 3 take their words from the reader's own records, as planned (ruling R-2, decide).

## Review Triage Log

### 2026-12-12 -- Review pass
- verdicts: 22 rows grouping every finding the four layers reported (intent-alignment reported no findings, only a descriptive account) -- high 0, medium 3 (2 patched, 1 rejected as by-design scope note), low 12, false 2, maybe-false 3 (the rest are grouped duplicates)
- findings:
  - `[medium]` `[patch]` 1024 strip heights never measured with the real labels (verification-gap 1) -- added a height check with the four real labels to `components/guide-part1.spec.ts`; mutation line written; gallery run green and red as recorded.
  - `[medium]` `[patch]` the before-sign-in test could not fail (no recording ShellApi, no assertion on a line) (verification-gap 2) -- the test now installs the recording proxy and asserts no current step, marker null, no API call; retitled to what it asserts.
  - `[low]` `[patch]` the 320 px stack check read widths before the strip had settled (verification-gap 3) -- it now waits for the one pill first.
  - `[low]` `[patch]` stray doc comment over `LABELS` (blind 8, verification-gap other) -- merged into one comment per constant.
  - `[low]` `[patch]` step 1 done-condition test title promised three events, ran two (blind 7, verification-gap 6) -- retitled; confirm press is covered by its own test.
  - `[low]` `[patch]` the AC 6 mutation label was misnumbered (verification-gap 5) -- relabeled AC 7 and AC 6 (FE-3); stack start line in `## Verification` now carries `--env 'OCUDOCKET_STEPS=1 2a'`.
  - `[low]` `[reject]` wrapped step layout and separator not looked at (blind 1) -- the 320, 375 and 1024 checks pin overflow and height; no named harm.
  - `[false]` `[reject]` `read()` hard-codes the API prefix (blind 2, edge 7) -- the stack serves the app under `ocudocket/` and the install tiers' specs use the same address.
  - `[low]` `[reject]` pixel heights hard-coded (blind 3) -- the sibling `guide.spec.ts` pins the same measured heights; not worth guards.
  - `[low]` `[reject]` print test uses hand-built markup (blind 4, edge 9, verification-gap 4) -- decision row and job row render the same `ocu-status-pill` with tone guide (`job-row.component.html`, `decision-row`); the stack spec matches the selector on a real decision row.
  - `[low]` `[reject]` `recordOf` and `currentNumber` swallow errors (blind 5, edge 3) -- the guide is made lazily by design (the live hook runs while the guide is being made); a failure leaves the file's own line, as `guide-state.ts` does for a hook that cannot start; no reachable failure shown.
  - `[false]` `[reject]` step 2 treats a record without `hasNotes` as a job (blind 6, edge 5) -- `decision-view.component.ts` always sets `hasNotes` to a boolean on `decision-open`; only job events carry none.
  - `[low]` `[reject]` Fixed first line copies the stop buying title (blind 9, edge 6, edge 12) -- the line is Fixed wording from the AC; the browser spec checks it against the served title.
  - `[low]` `[reject]` 320 px check walks hidden nodes (blind 10) -- a hidden node past the edge is the overflow the check means to find; no false failure seen.
  - `[maybe-false]` `[reject]` no pick when a feature's load never mounts or fails (edge 1) -- Matrix row "Answers in flux" says unchanged until both present loads are ready; the home view mounts both; would only be low.
  - `[maybe-false]` `[reject]` retained pick may be stale off home (edge 2) -- Matrix row "Off home" says the last named item is kept.
  - `[maybe-false]` `[reject]` `live()` run more than once (edge 4) -- the guide constructor runs each hook once per `Guide` instance (`guide-state.ts` constructor); one effect per instance.
  - `[low]` `[reject]` click on the marked row could open another (edge 8) -- the locator is scoped to the one marked row.
  - `[medium]` `[reject]` the `.step` `white-space: nowrap` removal goes beyond `.row` (edge 10, intent-alignment scope) -- same granted file `guide-strip.component.css` (U-213), required by AC 4 (332 px at 320 px otherwise), recorded under Design Notes; the lead confirms or reverts. Reported as a footprint extension.
  - `[low]` `[reject]` absolute 271, 245, 185 not asserted by the new gallery spec (edge 11) -- `components/guide.spec.ts` asserts them and ran green (full gallery 520 passed); the new real-label height check covers the label change.
  - `[low]` `[reject]` step 3 and step 2 static-line cases cannot distinguish `live` null (verification-gap 6) -- the confirm half and the job cases do; the static line equals the live line, so the mutant is equivalent.
  - `[low]` `[reject]` AC 3 "nothing approves" has no mutation (verification-gap 5) -- the steps carry no controls but "Open it" on step 4; pinned by the `opens` tests.
  - `[low]` `[reject]` intent-alignment divergence notes (D1/D2 strip, stack spec covers step 1 only, gallery uses injected text) -- descriptive: steps 3 and 4 and the later places are pinned by the tier 1 specs with the real `Guide` and the real generated steps; the stack spec covers step 1 and the first transition; DW-346 is the guide's own strip per the granted FE-2.

## Design Notes

**Governing ADs:** AD-2 (a guide step is a `guide` file in its screen area's folder, found by the generator; catalog entries are one class), AD-18 (the order is one list in the guide's configuration; progress in the browser), AD-14 (the guide reads the shell's loads, which refetch only when the version moves; an absent feature is absent), AD-27 (uid = `<kind>__<subject>`, which gives a list row's kind), AD-15 (titles as served), AD-22 (tiers; Fixed wording pinned).

**Lead rulings (2026-12-12, spec gate):**
- **R-1 (veto window, inbox U-213):** FE-1 and FE-2 are granted as written; FE-3 (DW-492, one print selector) is added. Story 19.1's AC 1 in `epics.md` is amended (marker `[AMENDED 2026-12-12, Story 19.1, unattended ruling U-213]`) to allow exactly these three edits to merged frame files; no other Epic 4, 11 or 17 file may change. None of the three is held by a live epic. Reason: FE-1's fallback would duplicate the strip's load and make the guide call the API, against Story 11.1's one-shared-load design and the guide's "calls no API" contract; FE-2 was routed here by the merge gate (DW-346); FE-3 is real once this story marks rows.
- **R-2 (decide):** the words of steps 2 and 3 follow the reader's own step 1 and step 2 records, as planned (the line stays unchanged after a failure, refusal or no answer).

**Needs frame edit** (as planned; ruled above):
- **FE-1** -- `web/src/app/strip/todo-strip.component.ts`, `constructor()`. Exact change: `const answer = inject(StripAnswer); answer.current.set(this.loaded);`, and in the existing `inject(DestroyRef).onDestroy(...)` add `if (answer.current() === this.loaded) answer.current.set(undefined);`. Also a NEW `strip/strip-answer.ts` (a copy of `decisions/decision-list-answer.ts` typed `Strip`). Why no new file can do it: the strip's one `getStrip` load is a private field. No root signal holds the jobs, and the guide must name `remove-expired-stock` (and later `chase-overdue-shipments`). The only route inside the frame is a second `getStrip` load in a guide file. That would duplicate the strip's call on every version move, against Story 11.1's design note (a) ("one load the slots share") and EXPERIENCE's "the guide reads the same API answers as the rest of the screen". It would make the guide call the API (`Guide`'s contract: "calls no API"). It would also put an unstubbed `getStrip` call into specs that construct the real `Guide` with stubbed `ShellApi`s (F-8 (4)). **Recommendation: grant FE-1** (4 lines plus one new file, no behavior change to the strip). Fallback if refused: `part1-live.ts` runs its own `versionedLoad`-style `getStrip`, only while `DecisionListAnswer.current()` is defined (home on screen, signed in) and `strip` is listed. The plan changes only in `part1-live.ts` and its spec.
- **FE-2 (DW-346)** -- `web/src/app/guide/guide-strip.component.css`, rule `.row` (L19). Exact change: add `flex-wrap: wrap;` and `row-gap: var(--spacing-8);`. Why no new file can do it: the overflow is the strip's own unwrapped flex row (Next line 327 px, push button 367 px, Story 11.4's measurement). Component styles are encapsulated, and a new global stylesheet needs an `angular.json` or `styles.css` edit, which is another frame file. (inference) At 1024 the row's items already fit, so wrapping changes nothing there and the 271/245/185 heights hold. The measurement method is in `web/components/guide-part1.spec.ts`: scrollWidth and right edges at 320/375 px; the existing height tests at 1024 stay green. **Recommendation: grant FE-2.** The merge gate already decided "Story 19.1 edits the guide; reflow the strip" (DW-346 trailer 2026-12-06).

**Epic 4 retro F-8 / A-7, settled:**
1. Waiting-step finish: no Part 1 file reports `waiting` in 19.1, so the finish cannot show mid-Part 1 (Matrix "F-8 (1)", pinned in `part1-steps.spec.ts`). **Recorded for 19.2:** when 19.2 makes Part 1 wait (nothing open) after steps 1–2 are done, `isFinished` becomes true with Part 2 done. `finishLines` then falls back to "No decision was open…" unless step 3's file gives `finish` lines. 19.2 decides that sentence for a partly done Part 1.
2. One step per folder: Part 1 uses four folders, all step 2a with the same presence. Step 1 goes in `decision-count` (the home view's head of the list, where the reader starts). Step 2 goes in `decisions` (the opened decision, where reason and notes are read). Step 3 goes in `strip` (the second press area: a job's Confirm). Step 4 goes in `log` (the decision log). The order list and helpers go in `web/src/app/guide/part1-*.ts` (paths_hint), which the generator ignores.
3. `opens`: steps 1–3 declare none, and step 4 `/log` only. Pinned (no `ocu-button-primary` and no `a.opens` while steps 1–3 are current).
4. Live hooks before sign-in or for absent areas read only root signals that are empty then. They make no API call (the `ShellApi` spy stays uncalled), and the marker stays null.

**Decided in-stage:**
- Place 1's line is the Fixed key with the title in its text, as EXPERIENCE's order table gives it. Places 2+ take the served title. It doubles as the file's static line before any answer. A tier 1 test checks that `open.first` equals `open.decision`'s shape with the fixture's served `stop-buying` title, so the two cannot drift.
- The words of steps 2 and 3 follow what the reader opened and pressed (the step 1 and step 2 records), not the named item. Records latch, so the line stays unchanged after a failure, refusal or no answer (UX-DR59 row 1). When the reader opens the named item, as the route does, this equals EXPERIENCE's "where the named item is a job". **Ruling invited (non-blocking):** the lead may prefer the named item instead. Then only the two `live()` hooks change.
- `decision-open` of any decision completes step 1, a settled one opened from the log included, because the frame matches events by name. EXPERIENCE: "anything the reader opens counts".
- Changes stopped needs no code: no step waits in the frame's sense (that would move "current" to Part 2), and Approve and Confirm are already hidden by Epic 11.
- With nothing open, 19.1 shows the file's line and no marker. **Waits for 19.2** (the "nothing open" lines).
- The named item changes only when both present loads have answered (`ready`), so a strip still loading never makes a later decision jump ahead of a job.
- **FE-2 reaches one more rule of the same file (implement stage).** With the real labels, step 2's "Read the recommended option" makes `.step` (`white-space: nowrap`) wider than a 320 px page (scrollWidth 332), whatever the `.row` does. The rule's `white-space: nowrap` is removed in `guide-strip.component.css`, so a step that is wider than the page wraps its words inside the page. At 1024 every step still fits as a flex item, so the 271, 245 and 185 heights hold (`components/guide.spec.ts` green). It is the same granted file and serves AC 4, but the lead's wording named only `.row`: **the lead should confirm or revert it** (reverting gives a 332 px scroll at 320 px at step 1).
- **The stack for `browser/guide-part1.spec.ts` is started with `--env 'OCUDOCKET_STEPS=1 2a'`** (`ci/stack.sh up --name <n> --env 'OCUDOCKET_STEPS=1 2a'`, as `ci/install-tier/settings.sh` does). The plug-in kinds (`stop-buying`, `remove-expired-stock`, `shipping-rule`) are listed in the status's features only when the install scanned them, so writing the step list to a stack that was installed with step 0 leaves the list empty (`GET /v1/decisions` answers `internal`). The spec still reads and writes `0 1 2a` and puts it back as the spec asks. Story 19.3 and 19.4's stacks need the same start.
- Steps 2 and 3 read the records through `recordOf(stepId)`, a computed over `Guide.done()` that reads the guide lazily; `namedItemNow()` and `markNamedItem()` are in `part1-live.ts` as planned.
- The gallery spec runs on the harness with only the `status` feature, so Part 2 is absent: the strip is 215 px at step 1 there instead of 271, and each one-line text is measured as 26 px less than the same strip with the two-line first line (the absolute 271, 245 and 185 stay in `guide.spec.ts`).

**Ledger inbox:** DW-346 is addressed by FE-2, the gallery spec's 320/375 px test and the stack spec's 320 px check (AC 4). DW-447 is addressed by the no-figure test, served titles and AC 5. Neither is declined.

**Waits for Epic 32:** none. Tests assert which uid is named, where the marker is and which step is current, never short-today part names, option wording or figures.

**Integration ACs (Rule 1/2).** Consumes: `DecisionListAnswer`, `NEXT_STEP_UID`, the step events and their details (Epic 11, 17), `Guide`/`GuideFile`/`applyEvent` (Epic 4), `StripAnswer` (FE-1). Consumer effect: `decision-row` and `job-row` show the marker for the uid that `markNamedItem` writes, which is exercised against the real rows on a stack (`guide-part1.spec.ts`). Consumed-by: 19.2 (`NAMED_ITEM_ORDER`, `namedItem`, `part1-live.ts`, the four files: nothing-open lines, waiting, the finish), 19.3 and 19.4 (the route tests).

**Extend, don't copy (Rule 2):** the four files extend the Part 2 siblings (`lots/guide.ts` for `live()`). `StripAnswer` copies `DecisionListAnswer` because a typed sibling root signal is the established pattern, and a generic one would mean editing 11.1's file.

**Footprint extensions:** new files in `web/src/app/{decision-count,decisions,strip,log}/`, `web/src/app/strip/strip-answer*.ts`, `src/OcuDocket/Text/GuidePartOne.cls`, `web/components/guide-part1.spec.ts`, `web/browser/guide-part1.spec.ts`; FE-1 and FE-2 files if granted. None is held.

**DW-492** (reopened and routed to this story at the spec gate): addressed by FE-3 and its AC.

## Verification

`$S` = `<tmp>/claude-501/s/251290080426/scratchpad`. Each command is its own foreground call with `timeout: 600000`, with output to `$S/<name>.log`. Stack: one at a time (`docker compose ls -a | grep ocd-epic-19` empty first), `TMPDIR=$S OCD_STACK_ROOT=$S`, add `OCD_STACK_CAP=8` only if refused at the cap. The password is never echoed.

**Commands:**
- (once, setup) `cd web && npm ci > $S/npm-ci.log 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `cd web && npm run generate && npm run lint` -- expected: clean. `areas.ts` lists four new `guideOf` lines.
- (loop) `python3 -I ci/catalogs.py check && bash ci/tests/catalogs.test.sh && bash ci/tests/steps.test.sh` -- expected: pass.
- (loop) `cd web && npx ng test --watch=false --include='src/app/guide/**/*.spec.ts' --include='src/app/strip/strip-answer.spec.ts' > $S/u-guide.log 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `cd web && node --test tools/ > $S/tools.log 2>&1; echo rc=$?` -- expected: rc=0 (generators, lint fixtures).
- (loop) `cd web && npm run gallery -- components/guide-part1.spec.ts components/guide.spec.ts > $S/g-guide.log 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `TMPDIR=$S OCD_STACK_ROOT=$S bash ci/stack.sh up --name e191 --env 'OCUDOCKET_STEPS=1 2a' > $S/up.log 2>&1; echo rc=$?`, then from `web/` with `OCD_STACK_ROOT=$S OCD_SCREEN_STACK=e191 OCD_SCREEN_URL=<printed URL>/ocudocket/ OCD_SCREEN_USER=sam OCD_SCREEN_PASSWORD=<from the stack>`: `npx playwright test browser/guide-part1.spec.ts > $S/b-part1.log 2>&1; echo rc=$?` -- expected: rc=0, none skipped. Then `TMPDIR=$S OCD_STACK_ROOT=$S bash ci/stack.sh down --name e191`. A successful install is also the compile check of `GuidePartOne.cls`.
- (once) `cd web && npx ng test --watch=false > $S/u-all.log 2>&1; echo rc=$?` -- expected: rc=0. A red in another epic's spec caused by the real Part 1 files is a stop (`## Clarification Needed`), never an edit.
- (once) `cd web && npm run gallery > $S/gallery.log 2>&1; echo rc=$?` and `cd web && npm run build > $S/build.log 2>&1; echo rc=$?` -- expected: rc=0.
- (once) `bash ci/static-checks.sh > $S/static.log 2>&1; echo rc=$?`; `bash ci/tests/python-unit.test.sh > $S/py.log 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' $S/py.log` -- expected: rc=0, no FAIL/ERROR.
- (once, stack down first; each its own call) `TMPDIR=$S bash ci/release-tree.sh $S/t191`, then `TMPDIR=$S bash ci/install-tier.sh --tree $S/t191 --decisions`, then `--log`, then `--screen` -- expected: 0 FAIL (the step 2a browser specs with the real marker and Part 1).

**Shared surfaces:** the generated `guideSteps` (`guide-files.spec.ts` "are all well formed", `guide.spec.ts` "the generated guide steps", `task-check.spec.ts` "reads the generated guide steps"); the guide strip's steps, Next line and finish on any step 2a page (`web/browser/{decisions-api,decision-log,pack-list,settings,shippable-stock,mcp-approve,demo,reset,screen}.spec.ts` through the install tiers); `NEXT_STEP_UID` (`decisions.spec.ts`, `strip-reading.spec.ts`, which set it without a real `Guide`); the strip heights (`web/components/guide.spec.ts`, `decision-list.spec.ts` harnesses with their own steps); the catalog dump (`ci/catalogs.py`, `generators.test.mjs`); the strip area's constructor (FE-1: `strip-*.spec.ts`, `web/components/strip.spec.ts`). No `expected/` file changes. Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; one per AC, each file backed up in `$S/mut`, restored with `cp`, `git status --short` and `git diff --stat` unchanged after; every line below was applied, observed red and reverted):**
- AC 1: mutation: `opens: '/try'` on step 1 (`decision-count/guide.ts`) -> `part1-steps.spec.ts` "give steps 1 to 3 no view to open" and the two strip tests red; on a stack, `browser/guide-part1.spec.ts` test 1 red ("no Open it": expected 0 buttons, received 1). mutation: `markNamedItem(named)` not called -> `part1-steps.spec.ts` 11 marker tests red; on a stack, test 1 red ("one pill": expected 1, received 0).
- AC 2: mutation: swap `remove-expired-stock` and `shipping-rule` in `NAMED_ITEM_ORDER` -> `part1-order.spec.ts` "is the seven kinds" and the place tests red. mutation: accept `state === 'failed'` in `namedItem` -> "skips a failed decision", "never names a failed row" and "moves to the next open item" red. mutation: `confirmPressed` removed from step 1's events -> "a confirm press with steps 1 and 2 open completes both together" red. mutation: `read.notes` text of 51 characters -> "keep every Next text but step 1's within 45 characters" red. mutation: step 3 reads `rowsOpen` in place of `option` -> "step 3 says Approve after an approve press" red. mutation: step 2 drops the notes branch -> "step 2 reads a decision with notes" red.
- AC 3: mutation: `opens: '/'` on step 4 (`log/guide.ts`) -> "give steps 1 to 3 no view to open, and step 4 the decision log" and "gives step 4 Open it and a label link" red.
- AC 4: mutation: `.row`'s `flex-wrap` and `row-gap` removed (FE-2 reverted) -> `components/guide-part1.spec.ts` 320 and 375 px red, and the stack spec's 320 px test red (scrollWidth 370 against 320). mutation: `white-space: nowrap` put back on `.step` -> the 320 px gallery test red (scrollWidth 332).
- AC 4 (1024 heights): mutation: `max-width: 120px` on `.step` -> `components/guide-part1.spec.ts` 1024 test red (strip height 319 against 293 with the four real labels); reverted, `git diff --stat` of the file unchanged.
- AC 5: mutation: `{title}` of `open.decision` fed from the kind id (`kindOfUid(item.uid)`) -> `part1-order.spec.ts` served-title tests red (12). mutation: a `$` added to `approve.approve` -> "quote no figure (DW-447)" red.
- AC 7: checked by `git diff --name-only` in the finalize step (no test); the only edits to merged files are `guide-strip.component.css`, `todo-strip.component.ts` and `print.css`.
- FE-1: mutation: the strip does not publish its load -> `strip-answer.spec.ts` 3 red. mutation: the strip does not clear it on destroy -> 2 red.
- AC 6 (FE-3, DW-492): mutation: the two print selectors removed from `print.css` -> `components/guide-part1.spec.ts` "the printed page" red.

**QA stage additions (QA, 2026-12-12; each mutation applied, observed red and reverted, `git status --short` identical after):**
- (QA) `web/components/guide-part1.spec.ts` (EDIT, own file): the print check (FE-3, AC 6) no longer uses hand-built markup. It opens the decisions harness (`?decisions`, the real list, strip and rows) with the marker on a real decision row (`stop-buying__all`) and on a real job row (`remove-expired-stock__all`), and checks that the pill is visible on screen media and `display: none` on print media. Note: the print rules also hide the whole `ocu-todo-strip`, so the job row's own selector is a second guard that no test can reach alone; the decision row's selector is the one that alone leaves the pill off. mutation (AC 6, FE-3): the `ocu-decision-row ocu-status-pill[data-tone='guide']` selector removed from `print.css` -> `components/guide-part1.spec.ts` "leaves off the \"Next step\" pill on a real decision row" red (the pill still shown on print media).
- (QA) `web/src/app/guide/part1-steps.spec.ts` (EDIT, own file): new test "at step 4 pressing \"Open it\" or the label only opens the decision log: no API call, no step done, no event reported" (AC 3): the click navigates to `/log` only, the label's `href` ends in `/log`, no strip control carries step 3's words, the done set is unchanged, `Guide.report` is not called and the recording `ShellApi` stays uncalled. mutation (AC 3): `opens: '/decisions'` on step 4 (`log/guide.ts`) -> that test red (the navigation went to `/decisions`), with the two existing `opens` tests.
- (QA) `web/browser/guide-part1.spec.ts` (EDIT, own file), two new stack tests on one throwaway stack (`ci/stack.sh up --name q191 --env 'OCUDOCKET_STEPS=1 2a'`, torn down; 6 passed, none skipped): "opening the decision log before step 3 completes nothing and writes nothing" (after opening the marked row, `#/log` opens the log; step 1 done, step 2 still current, step 4 not done, no "Open it", and no non-GET request to `/api/v1/` seen) and "the printed page leaves off the \"Next step\" pill of the real marked row, and the screen shows it (DW-492)". mutation (matrix "Events", `log-open` before step 3): `logOpen` added to step 2's events (`decisions/guide.ts`), stack rebuilt -> "opening the decision log before step 3 completes nothing and writes nothing" red (step 2 no longer current). mutation (AC 6 on a real build): the decision-row print selector removed from `print.css`, stack rebuilt -> "the printed page leaves off the \"Next step\" pill of the real marked row" red.
- (QA) Judged not a gap: the stack spec covers step 1 and the opened view only because steps 3 and 4 need an Approve or a Confirm on the stack (Stories 19.3 and 19.4's guide route); steps 3 and 4 and every later place are pinned by the tier 1 specs with the real `Guide` and the real generated steps.
- (QA) Runs after the additions: `ng test` over `src/app/guide/**` and `strip-answer.spec.ts` 171 passed (5 files); gallery `components/guide-part1.spec.ts` and `components/guide.spec.ts` 49 passed; stack spec 6 passed; `npm run lint` clean. `mutations_demonstrated=4` in the QA stage (print selector on the harness, step 4 `opens` click test, log-open on the stack, print selector on the stack).

**Code review 1 additions (CR, 2026-12-12; each mutation applied, observed red and reverted with `cp`, `git status --short` and `git diff --stat` identical after):**
- (CR) Matrix "No answer yet", area absent (F-8 (4)): `part1-steps.spec.ts` "with the step 2a areas absent has no Part 1 step, reads no answer still published, marks nothing and calls no API". mutation: the `present.length === 0 ||` guard dropped in `namedItemNow` (`part1-live.ts`) -> that test red.
- (CR) Matrix "Named item gone", steps 2 and 3: `part1-steps.spec.ts` "keeps the recorded line, not the step's own, when nothing is open any more: a decision without notes, a job, a Confirm". mutation: step 2's hook returns null while `namedItemNow()` is null (`decisions/guide.ts`) -> that test red.
- (CR) Matrix "Changes stopped": `part1-steps.spec.ts` "keeps every step and the recorded line while changes are stopped, and steps 5 to 8 still link to their checks" (the rendered strip; it replaces the static `opens` check). mutation: step 2's hook returns null while `Frame.changesStopped()` (`decisions/guide.ts`) -> that test red.
- (CR) AC 4 / DW-346, the opened decision: `browser/guide-part1.spec.ts` "the opened decision does not scroll sideways with the guide on at step 2 (DW-346)" at 320 and 375 px (the decision is opened by its address: at 320 px the sticky header covers the row, DW-652). mutation (applied at runtime, as the stack serves a built copy): `.step`'s removed `white-space: nowrap` put back with a style tag -> the 320 px test red (scrollWidth 337 against 320).
- (CR) The log-open stack test now waits for the log's answer and a drawn frame before it asserts; its QA mutation line above stands.
- (CR) Runs after the patches: `ng test` over `src/app/guide/**` and `strip-answer.spec.ts` 173 passed; full `ng test` 1011 passed (45 files); `npm run lint` clean; stack spec 8 passed, none skipped, on one throwaway stack (`ci/stack.sh up --name c191 --env 'OCUDOCKET_STEPS=1 2a'`, torn down); `ci/static-checks.sh` rc=0; `ci/tests/python-unit.test.sh` 1532 passed, no FAIL or ERROR.

## Auto Run Result

Status: done
Blocking condition: none

**Summary:** Part 1's four steps, the named-item order and the "Next step" marker are in. Four guide files (`decision-count`, `decisions`, `strip`, `log`), `NAMED_ITEM_ORDER` with a pure picker (`part1-order.ts`), the injection-context helpers (`part1-live.ts`), the new catalog `OcuDocket.Text.GuidePartOne`, and the root `StripAnswer` (FE-1). FE-2 wraps the guide strip's row (and drops `white-space: nowrap` on `.step`, see Design Notes); FE-3 hides the guide pill on print.

**Files changed:** new: `src/OcuDocket/Text/GuidePartOne.cls`, `web/src/app/{decision-count,decisions,strip,log}/guide.ts`, `web/src/app/guide/part1-{order,live}.ts`, `web/src/app/strip/strip-answer.ts`; tests `web/src/app/guide/part1-{order,steps}.spec.ts`, `web/src/app/strip/strip-answer.spec.ts`, `web/components/guide-part1.spec.ts`, `web/browser/guide-part1.spec.ts`. Edited (frame, granted U-213): `web/src/app/strip/todo-strip.component.ts` (FE-1), `web/src/app/guide/guide-strip.component.css` (FE-2, plus the `.step` rule), `web/src/styles/print.css` (FE-3).

**Review:** patches applied 6 (2 medium, 4 low: real-label height check, before-sign-in test, stack 320 px wait, comment, test title, AC labels and stack start flag); deferred 0; rejected findings are each recorded with their reason in the triage log. Follow-up review recommended: false.

**Verification (after the last patch):** generate and lint, catalog and step checks, `node --test tools/`, full `ng test` (1008 passed), full gallery (520 passed), `ci/static-checks.sh`, and the stack spec `browser/guide-part1.spec.ts` on one throwaway stack started with `--env 'OCUDOCKET_STEPS=1 2a'` (4 passed; stack down). The implement pass ran `npm run build`, `python-unit.test.sh` (1532, no FAIL or ERROR) and the install tiers `--decisions`, `--log`, `--screen` before review; the review patches touched only web spec files, so those four were not repeated.

**Residual risks:** the `.step` `white-space: nowrap` removal goes one rule beyond the lead's `.row` wording, in the same granted file; reverting it fails the 320 px acceptance (scrollWidth 332). The stack spec needs a stack installed with steps `1 2a` (the kind features are recorded at install).
