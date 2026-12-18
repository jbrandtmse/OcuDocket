---
title: "Story 19.2: Go on to the four tasks when nothing is open, and finish with what was seen"
type: 'feature'
created: '2026-12-12'
status: 'done'
baseline_revision: '518bb43a283a67e8daf1e8be43ac3c292fa5772c'
baseline_commit: '518bb43a283a67e8daf1e8be43ac3c292fa5772c'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-19-context.md'
  - '{project-root}/_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/EXPERIENCE.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** With nothing in the guide's order open, Part 1 shows step 1's own line forever and the route stalls; the finish has no Part 1 sentence at all, so it always says "No decision was open to try on this visit." even after an Approve or a Confirm.

**Approach:** Steps 1 to 3 report the frame's `waiting` with the "nothing open" line (demo or local) whenever the picker knows nothing is open, so the frame moves to Part 2 and resumes Part 1 when an item opens again. Step 3's file supplies the frame's `finish` from its recorded applied result, with the fresh-list sentence when the reset number has moved. The leave-as-is and no-figure variants need two fields the applied events do not carry today (frame edits FE-4, FE-5, below).

## Boundaries & Constraints

**Always:**
- Fixed wording exactly as the AC gives it. New keys in `OcuDocket.Text.GuidePartOne` (19.1's catalog, Epic 19's own file): `nothing.demo` "Everything has been decided."; `nothing.local` "Everything has been decided. The README says how to reset."; `finish.approved` "You approved \"{title}\". {figure} went from {before} to {after}."; `finish.kept` "You approved \"{title}\" and kept things as they are."; `finish.approved-said` "You approved \"{title}\". {sentence}"; `finish.confirmed` "You confirmed \"{title}\". {figure} went from {before} to {after}."; `finish.confirmed-said` "You confirmed \"{title}\". {sentence}"; `finish.log-choice` "The choice is in the decision log."; `finish.log-job` "It is in the decision log."; `finish.fresh` "The list has started fresh since then." (each `guide-part-one.<thing>.<part>`).
- "Nothing open" means `namedItemNow()` is `null`: both present loads answered and no kind of `NAMED_ITEM_ORDER` has an open item (19.1's rule: failed, settled, confirmed items and the pack-first list are not open). `undefined` (no answer yet) is not "nothing open".
- On the demo (`Frame.demo()`, from `sign-in.json`) the waiting line is `{ key: nothing.demo, startsFresh: true }`; the strip adds "List starts fresh" and `Frame.startsFreshAt()` (or "Not due"). On a local install it is `{ key: nothing.local }`. Never read the demo host, `demo/` or `DemoSetting.cls`.
- Only steps 1 to 3 wait. Step 4 ("Open the decision log") never waits: it needs no open item.
- Finish figures, titles and sentences are the applied event's detail as the screen showed them (DW-447, U-134, AD-15): never typed or PRD figures. Tests read them from contract fixtures (`pressAnswers`, `confirmAnswers`, `decisionLists`, `stripAnswers`) or `expected/`.
- The rules sentence stays the frame's one `guide.finish.rules`; Part 1 lines never repeat it.

**Never:**
- Edit any Epic 4, 11 or 17 file except FE-4 and FE-5 (granted, U-218; FE-6 declined); never a held file (`held-files.txt`).
- Use `sessionStorage`/`localStorage`, call `ShellApi`, or start a load in a Part 1 file.
- Clear or change the guide's progress on a fresh list or on "nothing open".
- Change `contract/`, `OcuDocket.Api`, `expected/` or any ObjectScript other than `GuidePartOne.cls`.
- Pin a short-today part name, the order-short-parts cautious option, the chase wording or a figure Epic 32 may change: assert which variant and which step, reading served text from fixtures.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Nothing open, demo | `Frame.demo()` true; answers `noneLeft` list + `confirmed`/`jobLeft` strip; steps 1–3 not done | Next line "Everything has been decided." + "List starts fresh" with the formatted `startsFreshAt` (or "Not due"); current = first Part 2 step not done; "Open it" opens its view; `NEXT_STEP_UID` null | none |
| Nothing open, local | Same, `Frame.demo()` false | Next line "Everything has been decided. The README says how to reset."; no field; the rest as above | none |
| Reached step kept | Steps 1–2 done (or 1 done), then nothing open; reader completes Part 2 steps in any order | Done set unchanged for steps 1–4; current always the first Part 2 step not done; step 3 (or 2) shown upcoming | none |
| Resume | Waiting as above, then an answer lists an open item | Waiting ends; current = the Part 1 step reached; its line (step 1: the named item; steps 2–3: the recorded line); marker on the named item | none |
| Step 3 done, nothing open | Approve applied on the last open item | Step 4 current, "Open the decision log." with "Open it"; no waiting line | none |
| No answer yet | Home never shown (pick `undefined`) | No waiting; 19.1's behavior | none |
| Fresh list off home | Waiting with a kept `null`; status `resetNumber` moves before a new pick | The kept `null` becomes `undefined`: Part 1 resumes at its step with the file's line until the answers come | none |
| Fresh list on route | Step 2 current, `resetNumber` moves, answers `mustShip` again | Stays on step 2; marker on `stop-buying`; done set unchanged | none |
| Finish: approved | Steps 1–8 done; step 3 record `{action:'approve', leaveAsIs:false, figure, before, after, sentence}` from `pressAnswers.applied` | "You approved "{title}". {figure} went from {before} to {after}. The choice is in the decision log." then the frame's checks, rules, more | none |
| Finish: kept | `leaveAsIs: true` (from `pressAnswers.recorded`) | "You approved "{title}" and kept things as they are. The choice is in the decision log." | none |
| Finish: confirmed | `{action:'confirm', figure…}` from `confirmAnswers.withMoved` | "You confirmed "{title}". {figure} went from {before} to {after}. It is in the decision log." | none |
| Finish: no figure | `figure` null, `sentence` served (approve: a no-effect answer; confirm: `confirmAnswers.applied` with effect emptied) | "You approved/confirmed "{title}". {sentence}" + the log sentence | none |
| Finish: fresh list | Record `resetNumber` 1, status now 2 (both numbers) | The log sentence is replaced by "The list has started fresh since then." | Either number null: the log sentence |
| Finish: nothing tried (F-8 (1)) | Part 2 done, Part 1 waiting with steps 1–2 done (or none done), step 3 not done | Finished; Part 1 gives no line; the frame's "No decision was open to try on this visit. You checked the four tasks." | none |
| Not finished | Part 2 done, Part 1 at step 2 with an item open | Not finished; current step 2 (19.1's F-8 test stays green) | none |
| Unreadable record | Step 3 record without `action`, or with no figure and no sentence | No Part 1 line (frame fallback) | `finish` returns `[]` |
| Rules once | Any finish | "Every recommendation here comes from stated rules, with no AI model." appears exactly once | none |

</intent-contract>

## Code Map

- `web/src/app/guide/steps.ts` L28-32 `GuideLive { next?, waiting? }`; L21-26 `GuideLine.startsFresh`; L51 `finish(record, now)` gets only its own step's record and `{resetNumber}`. Read only.
- `web/src/app/guide/progress.ts` L34-43 `waitingSteps` (Part 1 holds every not-done step after the first waiting one), L46 `currentStep`, L51 `waitingBefore`, L57 `isFinished` (done or waiting), L66-78 `finishLines` (fallback `guide.finish.part-two` when no step gives a line). Read only: the seams 19.2 needs for waiting and the finish already exist.
- `web/src/app/guide/guide-state.ts` L99-101 waiting set from `liveOf(step)?.waiting`; L108-114 `nextLine` (the waiting step's line stands before the current one); L116-121 `finish` = Part lines + checks + `guide.finish.rules` + `guide.finish.more`; L149-155 `report` stores `{detail, resetNumber}`; L173 `resetNumber()` from `Session.status()`. Read only.
- `web/src/app/guide/guide-strip.component.ts` L59-63 `startsFresh` (field only when `Frame.demo()`), L69-72 `opens` from `current()`; L66 `summary` joins finish lines with a space. Read only.
- `web/src/app/shell/frame.ts` L66 `startsFreshAt`, L70 `demo` (from `sign-in.json`, L96), L64 `features`. Tests set demo through `demoState` as `guide.spec.ts` L820 does. Read only.
- `web/src/app/guide/part1-live.ts` (19.1, Epic 19) -- `namedItemNow()` L29-45 (`linkedSignal`, `undefined` until a pick), `recordOf`, `markNamedItem` (null when current is not 1–3). Extend here.
- `web/src/app/guide/part1-order.ts` (19.1) -- `namedItem`, `stepOneLine`. Pure helpers go beside them.
- `web/src/app/{decision-count,decisions,strip}/guide.ts` (19.1) -- steps 1–3 live hooks; `strip/guide.ts` gets `finish`. `log/guide.ts` unchanged.
- `src/OcuDocket/Text/GuidePartOne.cls` (19.1) -- add the ten keys. `src/OcuDocket/Text/Guide.cls` L27 `guide.finish.part-two`, L31 `guide.finish.rules` (read only).
- `web/src/app/decisions/approve-press.ts` L143-150 and `web/src/app/strip/confirm-press.ts` L124-131 -- the applied details `{uid, title, figure, before, after}`; `answer.sentence` and `option.labels` are in scope there and nowhere else. FE-4/FE-5.
- `web/src/app/decisions/home-notice.ts` -- holds the Approve's sentence only until the next action or a reset, in memory; never the Confirm's. Not a usable source (see Design Notes).
- `web/tools/contract-examples.mjs` L193 `pressAnswers` (`applied`, `recorded` = leave-as-is sentence with no effect), L219 `confirmAnswers` (`applied`, `withMoved`), `decisionLists(...).noneLeft`, `stripAnswers(...).confirmed`/`jobLeft`.
- `web/src/app/guide/part1-steps.spec.ts` (19.1) -- L131 45-character test (iterates every `guide-part-one.*` key but `open.*` and labels: must exempt `nothing.*` and `finish.*`), L138 no-figure test (new keys hold no digit or `$`), L291 and L305 assert 19.1's "nothing open keeps the recorded line" -- superseded by this story's AC 3, rewrite them, L416 F-8 test stays.
- `web/components/guide-part1.spec.ts` (19.1) -- gallery measuring by putting text into `.next-words` / `.summary` on the `?guide` harness (`guide-harness.ts`, step 4 has `opens`).
- `web/browser/guide-part1.spec.ts` (19.1) and `web/browser/decision-log.spec.ts` (Epic 17: settles items through the API, then runs `reset.sh` via `OCD_SCREEN_RESET_DIR`) -- the stack spec's siblings. `ci/stack.sh up` prints `dir=` (the folder holding `reset.sh`).
- `web/tools/lint-screen.mjs` L29-32 -- storage only in `guide-state.ts`.

## Tasks & Acceptance

**Execution:**
- FE-4, FE-5 (granted, U-218; FE-6 declined) -- exactly as ruled under Design Notes "Needs frame edit"; update the Epic 11 spec expectations named there.
- `src/OcuDocket/Text/GuidePartOne.cls` -- add the ten Fixed texts; update the class doc comment to name the "nothing open" lines and the finish sentences.
- `web/src/app/guide/part1-order.ts` -- add pure `nothingOpenLine(demo: boolean): GuideLine`.
- `web/src/app/guide/part1-finish.ts` -- NEW pure `partOneFinish(record: GuideRecord, now: {resetNumber}): GuideLine[]` per the Matrix finish rows: by `action` (`approve`/`confirm`), `leaveAsIs`, then `figure`/`before`/`after` all strings, else a non-empty `sentence`; then `finish.fresh` when both reset numbers are numbers and differ, else `log-choice` (approve) or `log-job` (confirm); `[]` for anything else.
- `web/src/app/guide/part1-live.ts` -- `namedItemNow()`: also track `Session.status()?.data?.resetNumber`; when it differs from the number at the last pick and no new pick is ready, a kept `null` becomes `undefined` (a kept item stays). Add `nothingOpenNow()`: a computed giving `nothingOpenLine(frame.demo())` while the pick is `null`, else null.
- `web/src/app/decision-count/guide.ts`, `web/src/app/decisions/guide.ts`, `web/src/app/strip/guide.ts` -- each `live()` returns `{ waiting: line }` (plus its `next` where it has one) while `nothingOpenNow()` gives a line; `strip/guide.ts` adds `finish: partOneFinish`. Doc comments updated.
- `web/src/app/guide/part1-finish.spec.ts` -- NEW tier 1: every finish variant with records built as the senders build them from the fixtures; fresh-list with both, one and no numbers; `[]` for an unreadable record; no figure typed.
- `web/src/app/guide/part1-steps.spec.ts` -- EDIT (own file): both "nothing open" lines (demo with the rendered field and "Not due"; local), marker null, "Open it" navigates to the first Part 2 step not done; reached step kept while Part 2 steps complete in any order; resume at the reached step; step 4 never waits; fresh list on route and off home; finish shown for "Part 2 done with nothing open" with the `part-two` sentence; all-eight finish through the rendered strip (rules sentence exactly once); rewrite L291/L305 to this story's behavior; exempt `nothing.*`/`finish.*` from the 45-character test; no ShellApi call.
- `web/src/app/guide/part1-order.spec.ts` -- EDIT: `nothingOpenLine` both ways.
- `web/src/app/guide/part1-integration.spec.ts` -- NEW (Rule 1): the real `ApprovePress` and `ConfirmPress` (stubbed `ShellApi` answering `pressAnswers.applied`/`recorded` and `confirmAnswers.withMoved`/`applied`) report into the real `Guide` with the real generated steps; the finish paragraph shows the matching variant.
- `web/components/guide-part1.spec.ts` -- EDIT: at 1024 with "Open it" shown, each "nothing open" text (local; demo text plus "List starts fresh" and a formatted time) is at most two lines and the strip no taller than with `open.first`; the longest real finish paragraphs (no-figure + fresh, figure + log, built from catalog + fixtures, with checks, rules, more) keep the finish's 185 height; at 320 and 375 no sideways scroll for both.
- `web/browser/guide-part1-nothing-open.spec.ts` -- NEW stack spec (Rule 3), skipped unless `OCD_SCREEN_STACK` and `OCD_SCREEN_RESET_DIR` are set: settle every open item of the order through the API (as `decision-log.spec.ts` does), open home: local line, no pill, Part 1 labels unchanged, "Open it" opens task check 1's view, no sideways scroll at 320; then `reset.sh` with the page open: Part 1 back at step 1 with `open.first` and the pill on the `stop-buying` row, progress kept. Always ends with a restore (also on failure).

**Acceptance Criteria:**
- Given nothing in the order is open on the demo, when the guide renders, then the line is "Everything has been decided." with "List starts fresh" and the status's time, no marker shows, and "Open it" opens the first task check not yet done.
- Given nothing is open on a local install, when the guide renders, then the line is "Everything has been decided. The README says how to reset." (tier 1 and the stack spec).
- Given nothing is open, when steps 5 to 8 complete, then steps 1 to 4 keep their states, current is the first Part 2 step not done, and when an item opens again Part 1 goes on from the step it had reached.
- Given a fresh list during the route, when the guide renders, then it stays on its step, names `stop-buying` at steps 1–3, and clears nothing.
- Given all eight steps done, or Part 2 done with nothing open, when the finish shows, then its Part 1 sentence is the variant the recorded result selects (approved, kept, confirmed, no-figure, nothing tried), the fresh-list sentence replaces the log sentence after a reset since the action, and the rules sentence shows once.
- Given this story's diff, when `git diff --name-only` is read against the story base, then outside Epic 19's files it touches only the files FE-4, FE-5 (FE-6) name.
- Given the tier 1 specs, when they run, then they cover both "nothing open" lines, the resume, every finish variant and the fresh-list sentence.

### Review Findings

Code review 1 (2026-12-12, full: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 34 raw rows, 15 entries kept). Each line gives severity / fix-risk / footprint / spec-status.

- [x] [Review][Patch] A Confirm whose result names no figure repeats the job: "You confirmed "X". You confirmed "X". It is in the decision log." The served Confirm sentence already names the job (`items.confirmed.job`, and Story 26.2's notice "Done. You confirmed "Chase overdue shipments". 18 shipments are marked as chased." needs its result sentence to do the same), so the AC's "the result's own sentence" and EXPERIENCE's example give that sentence alone; the tests asserted the doubled text. medium / low / in-story / clear (AC 5 and EXPERIENCE L239 over the plan's template) [src/OcuDocket/Text/GuidePartOne.cls:37, web/src/app/guide/part1-finish.ts:32]
- [x] [Review][Patch] A fresh list seen off the home view keeps the old named item, so step 1 names it instead of "stop buying" until the list loads again (AC 4). A kept pick of any kind is now dropped when the reset number moves and no new pick is ready; step 1 then shows its own line, which names stop buying. medium / low / in-story / clear (AC 4 over the Tasks' "a kept item stays") [web/src/app/guide/part1-live.ts:66]
- [x] [Review][Patch] The stack spec needs a clean list at its start that it does not create (it throws when stop buying is not open), and its cleanup then resets a stack it never changed (Rule 19 hermeticity; AD-22 "a test file that needs a clean state starts from a restore"). It now settles whatever is open, and reads stop buying from the API after its own reset. medium / low / in-story / clear [web/browser/guide-part1-nothing-open.spec.ts:121]
- [x] [Review][Patch] The added detail fields are not named in Part 1's own files, as the U-218 ruling asked when it declined FE-6. low / low / in-story / clear [web/src/app/guide/part1-finish.ts:6]
- [x] [Review][Patch] A 169-character doc line in `partOneFinish`. low / low / in-story / clear [web/src/app/guide/part1-finish.ts:10]
- [x] [Review][Patch] The gallery's "longest" finish paragraphs leave out the longest: a figure with the fresh-list sentence, and the task-checks line with no data. low / low / in-story / clear [web/components/guide-part1.spec.ts:103]
- [x] [Review][Patch] The gallery formats the demo's time and fills the catalog by hand instead of with `formatInstant` and `fill`, as `components/task-check.spec.ts` and `components/humidity-tile.spec.ts` do (Rule 2). low / low / in-story / clear [web/components/guide-part1.spec.ts:76, :96]
- [x] [Review][Patch] `part1-finish.spec.ts` types the two titles and uids instead of reading them from the fixtures (Boundaries: "Tests read them from contract fixtures"). low / low / in-story / clear [web/src/app/guide/part1-finish.spec.ts:21]
- [x] [Review][Patch] No test covers the "nothing tried" finish with steps 1 and 2 done (Matrix row F-8 (1)). low / low / in-story / clear [web/src/app/guide/part1-steps.spec.ts:743]
- [x] [Review][Patch] The Confirm fresh-list test types its sentence as 'x' and asserts only the title, so it would pass on the sentence branch. low / low / in-story / clear [web/src/app/guide/part1-steps.spec.ts:799]
- [x] [Review][Patch] AC 4's on-route clause has no recorded mutation, and AC 6 and AC 7 have no `mutation:` line (Rule 19). low / low / in-story / clear [## Verification]
- [x] [Review][Patch] At 320 and 375 the gallery measures the nothing-open texts without Part 1's real labels (the press re-renders them; the sibling step-4 test labels again). low / low / in-story / clear [web/components/guide-part1.spec.ts:197]
- [x] [Review][Patch] The stack spec's GET of a decision does not encode the uid, as its POST does. low / low / in-story / clear [web/browser/guide-part1-nothing-open.spec.ts:83]
- [x] [Review][Defer] No CI path runs `web/browser/guide-part1-nothing-open.spec.ts` (skipped without OCD_SCREEN_STACK; no install tier names it) [web/browser/guide-part1-nothing-open.spec.ts:109] — deferred: DW-648 (same root cause): occurrence appended, routed to Story 19.3, which wires it with 19.1's spec. medium / low / out-of-footprint (ci/) / clear
- [x] [Review][Defer] The stack spec copies `read`, `words` and the reset runner from `decision-log.spec.ts` (and `reset.spec.ts`); the spec forces the copy (another epic's files, AC 6) [web/browser/guide-part1-nothing-open.spec.ts:50, :94] — deferred: DW-654, routed to Story 19.4 (Rule 2), which adds the next reset specs and can export one Epic 19 helper. low / low / in-epic / spec-bound

**Rejected** (verdict and reason):
- `low` A stale "ready" list read just after a reset stamps the kept pick with the new number, so a reader who leaves the home view during the reload keeps the old pick until the next home view: a window of one list load, which corrects itself; the fix is an identity guard on the answers.
- `low` With nothing open and no Part 2 step present, the guide is finished at once: no shipped step set has step 2a without step 1; the guard would be in Epic 4's frame.
- `low` After a failed Approve on the last open item, the finish says "No decision was open to try on this visit.": the spec settled this as Epic 4 retro item F-8 (1) (no applied result), and another sentence would be new public text.
- `low` A reset error in the stack spec's `finally` hides the first failure: a diagnostic only; the step list is still put back.
- `low` One press in the stack spec's settle loop could settle another listed item: no Approve or Confirm of steps 1 and 2a does that.
- `false` The 320 px width check passes on an empty strip: the line is asserted on the strip just before.
- `low` The stack spec's problem filter drops 401, 403, 404 and 50x lines for the whole test: the sibling specs filter the same way, and the visible-state checks catch a failed load.
- `low` The commit message says leave-as-is rides on both events: the code matches U-218 (Approve only); history is not rewritten.
- `low` The Auto Run Result's residual risks and the earlier triage row are out of date: QA did run the AC 2 mutation on a rebuilt stack (`q192`, red), and `docs/readme/20-reset.md` already has "## Reset" (Epic 1), so the local line is true now. Recorded here; the fix would edit the spec's own sections.
- `low` The cycle log's `qa_complete` says `mutations_demonstrated=4`; QA's rows show three mutations and one file-list check. The cycle log is the lead's.
- `low` The stack spec's cleanup does not check that stop buying is open again after its reset: `reset.sh` exits non-zero when the restore fails.

**Outcome:** all 13 patches applied in the review; 2 deferred with owners (DW-648, DW-654); 11 rejected; no high finding; no medium left open. Two patches follow the AC and EXPERIENCE over the plan's wording, for the lead to see: `finish.confirmed-said` is now "{sentence}" (the Boundaries line and the Matrix "no figure" row give "You confirmed \"{title}\". {sentence}"), and a kept item is dropped on a fresh list like a kept "nothing open" (the Tasks line said "a kept item stays").

## Spec Change Log

- 2026-12-12 (lead, spec gate): FE-4 and FE-5 granted under lead ruling U-218 (veto window); FE-6 declined (19.2 edits no Epic 4 file, as its AC says; the comment in `events.ts` stays). Status reset from `blocked` to `ready-for-dev`.
- 2026-12-13 (lead, after code review 1): the review's two patches stand (ruling, decide): a Confirm finish with no figure is the served sentence alone (`finish.confirmed-said` = `{sentence}`), and a kept named item is dropped on a fresh list seen away from the home view (AC 4). The Boundaries line and the Matrix "no figure" row that show the old template are superseded. QA did run the AC 2 mutation on the stack; `docs/readme/20-reset.md` holds the README's reset part.

## Review Triage Log

### 2026-12-12 - Review pass
- verdicts: 31 findings - high 0, medium 1, low 21, false 7, maybe-false 2 (the intent-alignment layer was descriptive and reported no finding)
- findings:
  - Blind Hunter
    - `[low]` `[reject]` Local line points to a README section that is not there yet - the line is the AC's fixed wording; README text is Epic 19's later docs part and Epic 32/33's, noted as a release-readiness item.
    - `[low]` `[reject]` Demo line layout measured with stand-in text - the harness puts the demo text, label and time into the words node, as 19.1's gallery does; fix is more than a correction.
    - `[low]` `[reject]` Magic numbers 52, 4 * 26, 185 - the same measured figures `guide.spec.ts` uses (271, 245, 185).
    - `[low]` `[reject]` "Longest" paragraphs are first-of-fixture - a naming claim only; the heights hold with margin.
    - `[low]` `[patch]` Header comment says no title is typed - reworded: only the two record labels are typed.
    - `[false]` `[reject]` Private `demoState` set through a cast - the spec's Code Map names this as the way `guide.spec.ts` L820 sets demo.
    - `[false]` `[reject]` 45-character exemption of `nothing.*` and `finish.*` is too broad - the spec's Tasks order exactly this exemption.
    - `[low]` `[patch]` Stack spec `finally` can mask the first error and skip `restoreSteps` - cleanup wrapped so `restoreSteps` always runs; `reset` set only after `runReset()` resolves.
    - `[maybe-false]` `[reject]` First null pick with an unknown reset number is never dropped - the features, hence the picks, come from the same status that holds the number, so a pick with answers has a number; low if true.
    - `[false]` `[reject]` Stack spec never run - it was run: `guide-part1` 8 passed, `guide-part1-nothing-open` 1 passed, `guide-part1` again 8 passed (below).
    - `[false]` `[reject]` Served sentence not shown as text - the strip renders it by interpolation, which Angular escapes.
  - Edge Case Hunter
    - `[maybe-false]` `[reject]` Same as the first-null-pick finding above.
    - `[false]` `[reject]` Stale baseline on a kept item - a kept item is replaced only by a new pick, which stamps the current number.
    - `[low]` `[reject]` Demo flag false before `sign-in.json` is read - the signed-in views load after it; fix adds a guard and a new Frame signal.
    - `[low]` `[reject]` Confirm record carrying `leaveAsIs` is read as a normal confirm - theoretical, the sender never sends it.
    - `[low]` `[patch]` Doc comment of `partOneFinish` says one sentence for a kept Approve - corrected to the kept sentence plus the log or fresh-list sentence.
    - `[low]` `[reject]` Stack spec: empty options array gives a TypeError - a helper in a test; the failure is loud.
    - `[low]` `[reject]` Stack spec: non-applied outcome and the 4-pass cap - a loud failure with a generic message.
    - `[low]` `[patch]` `runReset()` rejecting in `finally` skips `restoreSteps` - same patch as the Blind Hunter row.
    - `[low]` `[patch]` `reset` set before the reset ran - same patch.
    - `[low]` `[reject]` Literal 185 in the gallery spec - same as the magic-numbers row.
  - Verification Gap
    - `[medium]` `[patch]` "Fresh list on route" had no assertion between the status change and the new answers - `part1-steps.spec.ts` now flushes after `status.set` and asserts the current step and the marker on the named item before the new list arrives.
    - `[low]` `[patch]` Stack spec run not recorded - recorded under Verification below.
    - `[low]` `[reject]` AC 6 and AC 7 have no `mutation:` line - AC 6 is a diff-name check by the spec, AC 7 is covered by AC 1 to 5.
    - `[low]` `[reject]` AC 3, 4, 5 mutations cover part of the AC - the other parts are pinned by named tests; not worth more than a line.
    - `[low]` `[reject]` "Clears nothing" test cannot go red from this story's code - it pins the Never boundary; the story touches no progress code.
    - `[low]` `[reject]` Unreadable-record fallback test would pass without the wiring - the integration spec pins the wiring.
    - `[low]` `[patch]` "Types no figure" could pass on an empty key list - now asserts the eight finish keys.
    - `[low]` `[reject]` Strip height assertion follows from the summary one - the 185 line is the independent check.
    - `[false]` `[reject]` Verification commands not recorded as run - recorded below.
    - `[false]` `[reject]` Import order in `strip/guide.ts` - `npm run lint` is clean.

## Design Notes

**Governing ADs:** AD-2 (guide files in their area folders; catalog entries in one class), AD-12 (the reset number moves on each restore: the fresh-list signal), AD-14 (the guide reads the shell's loads and status only), AD-15 (served sentences and figures shown as served; the screen never parses a sentence), AD-18 (the fixed order and browser-kept progress, untouched by a restore), AD-22 (tiers; Fixed wording pinned).

**Lead ruling (2026-12-12, spec gate, veto window U-218):** FE-4 and FE-5 are granted exactly as written below, with the expected records in `strip-confirm.spec.ts` and `decision-detail-approve.spec.ts` updated to match. FE-6 is declined: this story edits no Epic 4 file (AC), so `web/src/app/guide/events.ts` stays unchanged; document the added detail fields in Part 1's own files instead. No other Epic 4, 11 or 17 file may change.

**Needs frame edit** (as planned; ruled above):
- **FE-4** -- `web/src/app/strip/confirm-press.ts`, `send()`, the `confirm-applied` detail (L125-131). Exact change: add `action: 'confirm'` and `sentence: answer.sentence`. Spec updates (Epic 11): `web/src/app/strip/strip-confirm.spec.ts` L322, L786, L795 expected records gain the two fields (the sentence from the same fixture answer).
- **FE-5** -- `web/src/app/decisions/approve-press.ts`, `send()`, the `approve-applied` detail (L144-150). Exact change: add `action: 'approve'`, `leaveAsIs: option.labels.includes('leave-as-is')` and `sentence: answer.sentence`. Spec updates (Epic 11): `web/src/app/decisions/decision-detail-approve.spec.ts` L415-418 and L446 expected objects gain the three fields.
- **FE-6 (optional, comment only)** -- `web/src/app/guide/events.ts` L4 doc comment: name the added fields (`action`, `sentence`, and `leaveAsIs` on an Approve). The current text stays true without it; recommend granting only if the lead wants the event contract complete in one place.
- **Why no new file can do it:** the finish receives only step 3's own record (`steps.ts` L51), which is exactly the detail the sender reported (`guide-state.ts` L149-155), kept in `sessionStorage` by `guide-state.ts` alone (`lint-screen.mjs` forbids storage elsewhere). Whether the option was leave-as-is (`Option.labels`) and the result's own sentence (`PressAnswer.sentence`) are known only inside `ApprovePress.send` / `ConfirmPress.send`. List rows carry no option labels (`contract/decisions.json` `DecisionRow`). `HomeNotice` holds the Approve's sentence only in memory and only until the next action or a reset (its epoch), never the Confirm's, so the AC's "no-figure + fresh list" case (a reset has cleared it) and any page reload would lose it. Approve and Confirm details have the same shape, and step 2's record (which tells them apart) is not passed to step 3's `finish`; `action` makes the record say which it was.
- **Recommendation: grant FE-4 and FE-5** (5 added keys in two object literals, plus 5 expected objects in two specs; no behavior change to either press or its notice). A smaller variant drops `action` and reads an Approve from `typeof leaveAsIs === 'boolean'`; not recommended (implicit). **If refused**, the kept and no-figure variants of AC 5 cannot be met and the AC needs amending (owner-visible text): the finish would have only the figure variants and the nothing-tried fallback.

**Epic 4 retro F-8, settled:**
1. (1) Waiting-step finish: with Part 2 done and Part 1 waiting short of an applied step 3, the finish shows with the frame's "No decision was open to try on this visit. You checked the four tasks." This matches the AC's "Part 2 is done with nothing open" and its "nothing tried" variant: no Approve or Confirm was applied, so there is no result to restate. Pinned in `part1-steps.spec.ts`; 19.1's "Part 1 at step 2 with an item open is not finished" test stays.
2. (2) One step per folder: unchanged; the finish lives on step 3's file, whose record is the applied result.
3. (3) `opens`: steps 1–3 still declare none; "Open it" in the nothing-open state is the current Part 2 step's.
4. (4) Live hooks before sign-in: `nothingOpenNow()` is null while the pick is `undefined`, so nothing waits before any answer.

**Decided in-stage:**
- Only steps 1–3 wait; step 4 never does. After an Approve on the last open item, the route goes on to the log (its own step and "The choice is in the decision log."), as EXPERIENCE's states table scopes the open-item rows to steps 1 to 3.
- A failed item is not open (19.1's rule), so a failure on the last open item leads to the nothing-open line once the list answers, per EXPERIENCE's "it failed" row followed by the "nothing open" row.
- A kept "nothing open" is dropped to "not known" when the reset number moves before new answers arrive, so a fresh list seen off the home view resumes Part 1 at once instead of keeping "Everything has been decided." beside "Not due".
- The finish's `{figure}` is the served effect name as shown (already capitalized by the server); the catalog uses `{figure}`.
- A record with no `action`, or with neither a figure nor a sentence, gives no Part 1 line (theoretical: a record written before FE-4/FE-5 in the same tab).
- The stack spec settles items through the API (not the guide) and restores at the end; the guided nothing-open route is 19.4's.

**Ledger inbox:** none.

**Waits for Epic 32:** none. Tests assert the variant and step; served titles, sentences and figures come from fixtures.

**Integration ACs (Rule 1/2).** Consumes: `namedItemNow`, `recordOf`, `markNamedItem`, the four guide files (19.1); `Guide`, `GuideLive.waiting`, `GuideLine.startsFresh`, `finishLines` (Epic 4); `Frame.demo`, `Frame.startsFreshAt`, `Session.status` (Epic 1/11); the applied details from `ApprovePress`/`ConfirmPress` (Epic 11, FE-4/FE-5). Consumer effect: `part1-integration.spec.ts` drives the real presses into the real `Guide` and reads the rendered finish; the stack spec reads the real nothing-open line. Consumed-by: 19.3 (clean and used-list route, the finish), 19.4 (reset with a browser open, nothing open, demo setting).

**Extend, don't copy (Rule 2):** helpers extend `part1-order.ts`/`part1-live.ts`; `part1-finish.ts` is new because the finish is a pure function of one record. The stack spec reuses `stack.ts` and copies `decision-log.spec.ts`'s settle-through-the-API steps only if they are not exported (the reason: another epic's spec, AC 6).

**Footprint extensions:** FE-4/FE-5 files and their two Epic 11 specs (once granted); new `web/src/app/guide/part1-{finish,integration}*.ts`, `web/browser/guide-part1-nothing-open.spec.ts`.

## Verification

`$S` = `<tmp>/claude-501/s/251290080426/scratchpad`. Each command is its own foreground call, `timeout: 600000`, output to `$S/<name>.log`. Stack: one at a time (`docker compose ls -a | grep ocd-epic-19` empty first), `TMPDIR=$S OCD_STACK_ROOT=$S`, `OCD_STACK_CAP=8` only if refused at the cap. The password is never echoed.

**Commands:**
- (once, setup) `cd web && npm ci > $S/npm-ci.log 2>&1; echo rc=$?` -- rc=0.
- (loop) `cd web && npm run generate && npm run lint` -- clean.
- (loop) `python3 -I ci/catalogs.py check && bash ci/tests/catalogs.test.sh && bash ci/tests/steps.test.sh` -- pass.
- (loop) `cd web && npx ng test --watch=false --include='src/app/guide/**/*.spec.ts' > $S/u-guide.log 2>&1; echo rc=$?` -- rc=0.
- (loop) `cd web && npx ng test --watch=false --include='src/app/decisions/decision-detail-approve.spec.ts' --include='src/app/strip/strip-confirm.spec.ts' > $S/u-press.log 2>&1; echo rc=$?` -- rc=0 (FE-4/FE-5).
- (loop) `cd web && node --test tools/ > $S/tools.log 2>&1; echo rc=$?` -- rc=0.
- (loop) `cd web && npm run gallery -- components/guide-part1.spec.ts components/guide.spec.ts > $S/g-guide.log 2>&1; echo rc=$?` -- rc=0.
- (loop) `TMPDIR=$S OCD_STACK_ROOT=$S bash ci/stack.sh up --name e192 --env 'OCUDOCKET_STEPS=1 2a' > $S/up.log 2>&1; echo rc=$?`; then from `web/`, with `OCD_STACK_ROOT=$S OCD_SCREEN_STACK=e192 OCD_SCREEN_URL=<url>/ocudocket/ OCD_SCREEN_USER=sam OCD_SCREEN_PASSWORD=<from the stack> OCD_SCREEN_RESET_DIR=<dir= from up.log>`: `npx playwright test browser/guide-part1.spec.ts > $S/b-part1.log 2>&1; echo rc=$?`, then (its own call) `npx playwright test browser/guide-part1-nothing-open.spec.ts > $S/b-none.log 2>&1; echo rc=$?`, then the first spec again (it must pass after the restore); then `TMPDIR=$S OCD_STACK_ROOT=$S bash ci/stack.sh down --name e192`. Expected: rc=0, none skipped.
- (once) `cd web && npx ng test --watch=false > $S/u-all.log 2>&1; echo rc=$?` -- rc=0.
- (once) `cd web && npm run gallery > $S/gallery.log 2>&1; echo rc=$?`; `cd web && npm run build > $S/build.log 2>&1; echo rc=$?` -- rc=0.
- (once) `bash ci/static-checks.sh > $S/static.log 2>&1; echo rc=$?`; `bash ci/tests/python-unit.test.sh > $S/py.log 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' $S/py.log` -- rc=0, no FAIL/ERROR.

**Shared surfaces:** the generated `guideSteps` (step 3 gains `finish`: `guide-files.spec.ts`, `guide.spec.ts`, `task-check.spec.ts`); 19.1's `part1-steps.spec.ts` (45-character and DW-447 key sweeps; the two "nothing open" tests rewritten), `part1-order.spec.ts`, `components/guide-part1.spec.ts`, `browser/guide-part1.spec.ts` (run before and after the new stack spec); the applied-event details pinned in `decision-detail-approve.spec.ts` and `strip-confirm.spec.ts` (FE); the strip heights (`components/guide.spec.ts`: 271, 245, 185); the catalog dump (`ci/catalogs.py`, `generators.test.mjs`); `NEXT_STEP_UID` readers (`decisions.spec.ts`, `strip-reading.spec.ts`). No `expected/` file changes. Every test added or changed passes on a fresh environment, in either order (the stack spec restores the stack it changed).

**Mutations to apply (Rule 19; one per AC; back up to `$S/mut`, restore with `cp`, `git status --short` and `git diff --stat` unchanged):**
- AC 1: `startsFresh` dropped from `nothingOpenLine(true)` -> the demo-field test red.
  mutation: applied, red: `part1-order.spec.ts` "is the demo's Fixed line with the starts-fresh field" and `part1-steps.spec.ts` "on the demo is the decided line, then the \"List starts fresh\" field"; restored.
- AC 2: `nothingOpenLine` ignores `demo` -> the local-line test red (tier 1) and the stack spec's line check.
  mutation: applied (always the demo's line), red: `part1-order.spec.ts` local line, and in `part1-steps.spec.ts` the local-line test and four tests that read the local line; restored. The stack spec's line check was not re-run against the mutation (the stack serves a production build and was not rebuilt); it reads the same line through the real strip.
- AC 3: step 2's hook never waits -> the "reached step kept" test red (current is step 2, not Part 2).
  mutation: applied (`decisions/guide.ts` returns only its own line), red: "goes on from the reached step when an item opens again: step 2", "goes on to Part 2 when nothing is open, keeps the done steps..." and "shows for Part 2 alone when Part 2 is done with nothing open"; restored.
- AC 4: the `resetNumber` drop removed in `namedItemNow` -> the "fresh list off home" test red.
  mutation: applied (the drop never taken, in `part1-live.ts`), red: "drops a kept \"nothing open\" when the list starts fresh while the answers are off the screen"; restored.
- AC 5: `leaveAsIs` ignored in `partOneFinish` -> the kept-variant test red; `finish.fresh` never chosen -> the fresh-list test red.
  mutation: applied both. `leaveAsIs` ignored: red in `part1-finish.spec.ts` (kept variant, kept before figure, kept after a fresh list) and `part1-integration.spec.ts` (leave-as-is through the real `ApprovePress`). `finish.fresh` never chosen: red in `part1-finish.spec.ts` (four tests), `part1-integration.spec.ts` and `part1-steps.spec.ts` (Confirm after a reset). Both restored (`cmp` against the backup).
- AC 6: `git diff --name-only` at finalize (no test).
- (QA, 2026-12-12) AC 2, stack: `nothingOpenLine` always returns the demo's line, production build rebuilt on a throwaway stack (`q192`).
  mutation: `nothingOpenLine` ignores `demo` (stack rebuilt) -> `browser/guide-part1-nothing-open.spec.ts` red (expected the README line, received "Everything has been decided."); restored by `cp`, tree unchanged; the stack was taken down. The same spec was green on the unmutated build.
- (QA) AC 5, rules once: `partOneFinish` also returns the frame's rules line.
  mutation: `partOneFinish` appends `guide.finish.rules` -> `part1-steps.spec.ts` "states the rules sentence once after all eight steps..." red (with the finish-variant tests in `part1-finish.spec.ts` and `part1-integration.spec.ts`, 12 red in all); restored by `cp`.
- (QA) AC 5, fresh-list guard: `fresh` true when either reset number is null.
  mutation: `fresh = then !== now.resetNumber` -> `part1-finish.spec.ts` "keeps the log sentence when either number is not known" red (1 red); restored by `cp`.
- (QA) AC 6: `git diff --name-only 518bb43a..32364f06` outside `_bmad-output` lists only Epic 19 files plus `web/src/app/decisions/approve-press.ts`, `web/src/app/decisions/decision-detail-approve.spec.ts`, `web/src/app/strip/confirm-press.ts`, `web/src/app/strip/strip-confirm.spec.ts` (FE-5, FE-4 and their Epic 11 specs, granted U-218) and `web/src/app/{decision-count,decisions,strip}/guide.ts`: no held file, no Epic 4 or 17 file.
- AC 7: covered by the AC 1–5 mutations.
- (Review, 2026-12-12) AC 4, on the route: after a reset, the pick keeps its earlier item even when fresh answers are ready.
  mutation: `part1-live.ts` computation returns the kept pick when it holds an item and the reset number moved, before re-picking -> `part1-steps.spec.ts` "stays on its step and names stop buying again when the list starts fresh on the route" red (1 red, at the marker on stop buying); restored by `cp`, tree unchanged.
- (Review) AC 4, off the home view, re-run after the review's drop of any kept pick: the drop never taken.
  mutation: `return moved && false ? … : last` in `part1-live.ts` -> `part1-steps.spec.ts` "drops a kept \"nothing open\" when the list starts fresh while the answers are off the screen…" and "drops a kept item when the list starts fresh while the answers are off the screen…" red (2 red); restored by `cp`.
- (Review) AC 5, Confirm with no figure: the doubled template put back (`finish.confirmed-said` "You confirmed \"{title}\". {sentence}" with `title` passed).
  mutation: catalog and `partOneFinish` changed, strings regenerated -> `part1-finish.spec.ts` "gives the result's own sentence alone for a Confirm…" and `part1-integration.spec.ts` "says a confirmed job whose result names no figure…" red (2 red); restored by `cp`, strings regenerated, tree unchanged.
- (Review) AC 6: no mutation applies; it is a diff-name check (`git diff --name-only 518bb43a..HEAD`), re-read at review: Epic 19 files plus FE-4/FE-5 and their two Epic 11 specs only.
- (Review) AC 7: no mutation of its own; it holds when the tier 1 pins of AC 1 to AC 5 above go red under their mutations.

**Run record (implement stage, 2026-12-12):** stack `e192` (`OCUDOCKET_STEPS=1 2a`): `browser/guide-part1.spec.ts` 8 passed, `browser/guide-part1-nothing-open.spec.ts` 1 passed, `browser/guide-part1.spec.ts` again 8 passed; none skipped; the stack was taken down. `ng test` guide specs 211, press specs 98, full 1054 in 47 files; gallery 525; `npm run build`, lint, catalogs, `ci/static-checks.sh` and `python-unit.test.sh` green (the last two re-run after the review patches).

**QA run record (2026-12-12):** no test file was added or changed: every Matrix row and AC already has a pinning test (tier 1 `part1-finish.spec.ts`, `part1-integration.spec.ts`, `part1-steps.spec.ts`, `part1-order.spec.ts`; gallery `components/guide-part1.spec.ts`; stack `browser/guide-part1-nothing-open.spec.ts`). Re-run green: `ng test` guide specs 211, press specs 98, gallery (`guide-part1` and `guide` specs together) 53 passed; stack `q192` (`OCUDOCKET_STEPS=1 2a`): `browser/guide-part1.spec.ts` 8 passed, `browser/guide-part1-nothing-open.spec.ts` 1 passed; stack taken down.

**Review run record (2026-12-12, after the review's patches):** `npm run generate`, `npm run lint`, `ci/catalogs.py check`, `catalogs.test.sh`, `steps.test.sh` clean; `ng test` full 1054 in 47 files (guide specs 211, unchanged count); `node --test tools/` 288; gallery `guide-part1` and `guide` 53 passed; `npm run build` rc=0. Stack `e192r` (`OCUDOCKET_STEPS=1 2a`, built from the working tree): `browser/guide-part1.spec.ts` 8 passed, `browser/guide-part1-nothing-open.spec.ts` 1 passed, `browser/guide-part1.spec.ts` again 8 passed; then stop buying settled through the API (a used list) and `browser/guide-part1-nothing-open.spec.ts` 1 passed from it and restored the stack; stack taken down. F-14: `ci/static-checks.sh` rc=0 (0 FAIL), `python-unit.test.sh` rc=0 (1532 tests, no FAIL or ERROR).

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** With nothing open, steps 1 to 3 wait with the "Everything has been decided." line (demo, with "List starts fresh"; local, with the README sentence), the route goes on to Part 2 and resumes Part 1 when an item opens again, and a kept "nothing open" is dropped when the reset number moves. Step 3 supplies Part 1's finish from the recorded Approve or Confirm: approved, kept, confirmed, result sentence, and the fresh-list sentence in place of the log sentence. FE-4 and FE-5 add `action`, `sentence` and (Approve) `leaveAsIs` to the applied details.

**Files changed.** `src/OcuDocket/Text/GuidePartOne.cls` (ten keys); `web/src/app/guide/part1-order.ts` (`nothingOpenLine`); `web/src/app/guide/part1-finish.ts` (new, `partOneFinish`); `web/src/app/guide/part1-live.ts` (root pick with reset tracking, `nothingOpenNow`); `web/src/app/{decision-count,decisions,strip}/guide.ts` (waiting, step 3 finish); `web/src/app/decisions/approve-press.ts` and `web/src/app/strip/confirm-press.ts` (FE-5, FE-4, outside Epic 19, granted U-218) with `decision-detail-approve.spec.ts` and `strip-confirm.spec.ts`; tier 1: `part1-finish.spec.ts`, `part1-integration.spec.ts` (new), `part1-steps.spec.ts`, `part1-order.spec.ts`; gallery `web/components/guide-part1.spec.ts`; stack spec `web/browser/guide-part1-nothing-open.spec.ts` (new).

**Review.** 31 findings: patches applied 8 rows (one medium, seven low: the on-route fresh-list assertion, the stack spec cleanup, two comment corrections, the finish-key count, the run record); deferred none; every rejected finding has its reason in the triage log. Follow-up review recommended: false (patched: medium 1, high 0).

**Verification.** See the run record under Verification.

**Residual risks.** The local line names a README section that Epic 19's docs part and Epic 32/33 supply (release-readiness note). The AC 2 mutation was not re-run against the stack spec (needs a rebuilt production build); tier 1 went red for it.
