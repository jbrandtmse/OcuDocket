---
title: 'Run the example call from task check 2 at guide step 6'
type: 'feature'
created: '2026-12-04'
status: 'done'
baseline_revision: '0ea084e5c3b615f8dd69ee3b4a6e425d41fc7205'
baseline_commit: '0ea084e5c3b615f8dd69ee3b4a6e425d41fc7205'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** Task 2 works over HTTP (Story 6.1), but nothing on the screen shows it. `GET /v1/lots/next-expiring/task-check` still answers `not-built`, no web area holds task check 2 or guide step 6, and the guide's `taskTwoAnswered` event carries no `CheckSummary`. Without that summary, the finish would count "3 of 4" (Epic 4 retro F-4).

**Approach:** `OcuDocket.Api.Lots` serves the task check: one row, the README's example answered now beside the README's answer, marked by `Api.Marks`. A new web area `web/src/app/lots/` holds the routes file, the guide file (step 6, task 2) and the task check 2 view. The view shows the request line, the address to copy (on the online demo, the full command), the 401 line and "Run the example". That button makes the real call, then shows the API's sentence, the marked row and the full response, and reports `taskTwoAnswered` with `checkSummary(check)`. The example's part is generated from `expected/` at build time, so no source file states it.

## Boundaries & Constraints

**Always:**
- The row's mark comes only from `Api.Marks.Check` (AD-4; `ci/tests/kpi-one-reader.test.sh` fails any other Api file that writes a mark). The README's answer comes only from `expected/` through `Marks.Expected` (AD-21). The task check compares only when `Marks.Compared(context)` holds.
- The example's part (`next-expiring.found.part`) is read from `expected/`. The server reads it through `Marks.Expected`, and the screen reads it through a generated file. No file under `python/`, `src/OcuDocket/`, `contract/` or `web/src/` (outside `src/generated/`) states it.
- Every screen string comes from the catalogs (`OcuDocket.Text.Lots` for the new ones). The screen shows the API's `sentence` and the row texts as they come and formats nothing (AD-15). The address and the command are text in a `code` box on `sunken` with a `line` border, never a link. The copy control is a `button-secondary` beside the box, and "Run the example" is a `button-primary`.
- The screen's own call goes through `ShellApi` with the token (AD-16). The command with the shared account is shown only when `Frame.demo()` is true, and only with the name and password of `sign-in.json`.
- Task check 2, its way in, its route and step 6 exist only while the guide is on (`taskCheckRoute`, `guideOnly`).
- Every event that completes a task step carries a `CheckSummary` as its detail, `taskTwoAnswered` included (A-4).
- Tests pin only Fixed wording word for word (AD-22). No task 2 string is Fixed, so tests build their expected text from catalog entries or from the API's own answer.

**Never:**
- Edit a contended path: `contract/**`, `expected/**`, `python/ocudocket/**`, `src/OcuDocket/BI/**`, `src/OcuDocket/Store/**`, `web/src/**/kpi*/**`, `demo/**`, `README.md`, `release/steps`, or another epic's area. Do not change `Api.Marks` or `Api.Kpi`.
- Rewrite `docs/readme/52-lots.md` (U-55). This story needs no README change (Design Notes 3).
- Show an internal identifier outside the full response. Format a figure or a date on the screen. Write any literal text in a template.
- Run a test, an install or a browser check on slot D. Grant any privilege or role.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Fresh install, step 1 on | `GET .../task-check` as `sam` | 200 envelope. `data` = `{task: 2, compared: true, rows: [one row]}`. `checked` = `lots.task.checked`. `now` and `expected` are Figures whose `value` is the lot's uid and whose `text` is `lots.task.lot` filled with the units (`Formatter.Count`) and the expiry (`Formatter.Date`). `expected.value` = `found.uid`, and `mark` = `matches`. Validates against `getNextExpiringTaskCheck` 200 | none |
| After a reset | `ci/stack.sh restore`, step 1 on again | Same as the fresh row: `matches` | none |
| A lot ships before the README's | A test lot of the part that qualifies and expires earlier, no action applied | `now.value` is that lot's uid and `mark` = `differs` | test removes the lot |
| Other data | Context with another as-of date or dataset | `compared: false`, `notCompared` from `Marks`, the row's `checked` and `now` only, no `expected`, no `mark` | none |
| Part not in this data | The README's part is no product of the context's data | The row's `now` = `{text: lots.task.no-lot, value: ""}`. No 404 | the `unknown-part` CodedError is caught for this case only |
| No lot qualifies | `Answer` gives `lot` null | `now` = `{text: lots.task.no-lot, value: ""}` | none |
| No sign-in | The task-check address with no credentials | Bare 401 | platform |
| Screen: run | Press "Run the example" | The progress line `lots.task.calling` shows within 1 s. Then `data.sentence`, the one row with its mark, and "Show the full response". The button stays. `Guide.report('task-two-answered', checkSummary(check))` | — |
| Screen: call or check fails | Either request rejects | `ocu-failure-notice`. Its "Try again" runs the example again. No sentence, no row, no report. The button stays | — |
| Screen: online demo | `Frame.demo()` and `sign-in.json` `{demo: true, name, password}` | The box holds `lots.task.command` (three lines, min-height 7rem). The copy control is "Copy the command", and the line under it is `lots.task.command-line` | — |

</intent-contract>

## Code Map

- `src/OcuDocket/Api/Lots.cls` -- L14-17: routes `/` → `GetNextExpiring`, and `/task-check` → `NotBuilt`, which this story replaces. `Answer(part, asOf, minimumDays, context)` (L34) throws `CodedError` `unknown-part`. `Named` (L71) and `Sentence` (L52) are the pattern for catalog text. The doc comment L1-4 says `/task-check` is not built. Seams L157-159 in `ci/seams.txt` (Class, `Prefix`, `Step`) stay.
- `src/OcuDocket/Api/Kpi.cls` `TaskChecks` (L38-79) is the sibling to follow (do not edit it). Its order is: `Marks.Compared`, then `Marks.Expected(owners, context)` only when compared, then rows `{checked, now, expected?}`, then `Marks.Check(task, rows, context)`, then `..Reply`.
- `src/OcuDocket/Api/Marks.cls` (read only) -- `Compared` (L9) checks `Config.#DefaultDataset` "supplied" and `#DefaultAsOf` "2026-12-11". `Check` (L18) marks through `ocudocket.marks:mark_rows`, which compares `value` (or an Instant) and reads `Store.State.ActionApplied()`. `Expected(owners, context)` (L69) gives `{owner: {figure: value}}` for the context's dataset and as-of date, and leaves out an owner that has no file.
- `src/OcuDocket/Core/Context.cls` -- `%New()` with `Dataset` and `AsOf` set builds the README's context, as `LotsTest` L57 does. `Config` L9 and L27 hold the defaults.
- `src/OcuDocket/Text/Formatter.cls` -- `Count` (L38), `Date` (L80), `Figure(text, value)` (L101). `src/OcuDocket/Api/CodedError.cls` -- `CodeOf(status)` (L18).
- `src/OcuDocket/Text/Lots.cls` -- the catalog (prefix `lots`, Step 1). Keys have exactly three segments (`ci/catalogs.py` `KEY`). Write non-ASCII as `\u` escapes (Rule 14), for example `…`.
- `src/OcuDocket/Text/Calls.cls` L13-14 -- `calls.next-expiring.path` "/ocudocket/api/v1/lots/next-expiring" and `calls.next-expiring.part` "part". The screen builds the address from these through `strings`, because `lint-screen.mjs` forbids an `/ocudocket/api` literal outside `src/generated/`.
- `expected/supplied/2026-12-11/step-1-engine.json` (read only) -- `next-expiring.found.{part,uid,units,expiry,...}`. Exactly one `found` case exists across `expected/supplied/*/step-1-engine.json` (6.1 Design Note 14). `python/tests/test_reference_figures.py` L53-84 fails any part id or uid of these files that appears in `python/`, `src/OcuDocket/` or `contract/`.
- `contract/lots.json` L83-126 (read only) -- `getNextExpiringTaskCheck`: no parameters; 200 `data` is `kpis.json#/components/schemas/TaskCheck` (`kpis.json` L171-225: `additionalProperties: false`; row `{checked, expected?, now, mark?}`; `TaskValue` = Figure `{text, value}` or Instant). The generated client has `getNextExpiringLot(query)` and `getNextExpiringTaskCheck()`, and both answer the whole envelope.
- `web/src/app/shell/area.ts` -- `AreaInfo` (L39). An area folder holds `area.ts`, optional `routes.ts` (`routes`) and optional `guide.ts` (`guide`). `web/tools/gen-areas.mjs` gathers them (seams L242-248). The area's `feature` is the API prefix `lots/next-expiring`, which the gallery's `TEST_TASKS` (`task-check/gallery/task-harness.ts` L37-42) also uses.
- `web/src/app/task-check/` -- `taskCheckRoute` (task-check-route.ts L13). `checkSummary` (check-summary.ts L13). `ocu-task-check-table` (inputs `check`, `heading`) for task 2's flow (spec 4-3 L279). `TaskCheckComponent` (task-check.component.ts) is the sibling view: it loads on open and reports `taskCheckLoaded`, so task 2 composes `ocu-view` with the table instead (Design Notes 6).
- `web/src/app/guide/` -- `events.ts` L1-20: `GUIDE_EVENT.taskTwoAnswered`; `taskCheckLoaded`'s detail is documented and A-4's is not. `steps.ts`: `GuideFile` (L42), `live` (L48, called once in an injection context), private `isStep` (L67) and `isStripStep` (L75), `taskSteps` (L88), `stripSteps` (L93). `progress.ts` `checksLine` (L85) reads `detail.compared` and `detail.matches`. `guide-state.ts` `report(event, detail?)` (L149). `nextLine` (L108) takes `live().next`. The strip hides "Open it" while the URL equals `opens` (guide-strip.component.ts L69-72).
- `web/src/app/shell/` -- `button-primary` and `button-secondary` (`progress: ProgressWords | null` replaces the button with `ocu-progress-line`; `press` output). `ocu-failure-notice [read]`. `ocu-in-place` (`closed`, `open`, `load`, projected `ng-template`) for the full response, with `load` returning the held envelope. `ocu-view`. `Frame.demo` (frame.ts L65). `Session.signInFile()` (session.ts L117) gives `{demo: true, name, password}`. `TextPipe` and `fill` (text.pipe.ts). Tokens: `--color-sunken`, `.type-code`. No copy or clipboard component exists.
- `web/tools/` -- `generate.mjs` `GENERATORS` (L14; its doc and `ci/release-tree.sh` L5 say "four"). Patterns are `gen-strings.mjs` and `gen-areas.mjs`, plus `common.mjs` (`GeneratorError`, `GENERATED_HEADER`, `jsonAscii`, `writeAtomic`). Tests are in `generators.test.mjs`. `src/generated/` is gitignored and rebuilt by `prebuild`, `pretest` and `generate`. The release tree builds the screen from a `git archive`, so `expected/` is present.
- `web/browser/` -- `stack.ts`: `session`, `readSteps`, `writeSteps('0 1')`, `restoreSteps`, `signIn`, `root`, plus `OCD_SCREEN_STACK`, `OCD_SCREEN_URL`, `OCD_SCREEN_USER` and `OCD_SCREEN_PASSWORD`. A spec with no stack skips. `watch.ts`: `watchProblems`, `REFUSED_LINE`. `kpi-tiles.spec.ts` is the production-build pattern. `guide.spec.ts` L112-123 is the stand-in to drop for lots (L123); keep humidity's (L124). L248 presses `task-two-answered` in the gallery, whose `GUIDE_STEPS` is its own (guide-harness.ts L97), so it stays valid.
- `ci/install-tier/screen.sh` -- L212-226 runs `kpi-tiles.spec.ts` on its stack (exit 0 and none skipped). The new spec's row goes after it.
- `ci/tier2/lots.test.sh` -- 6.1's helpers (`session`, `set_steps`, `cleanup`, `call`, the case readers). `ci/tier2/status.test.sh` L48 is the restore pattern (`bash "$stack" restore --name "$stack_name"`). `ci/tier2/kpis.test.sh` L14-15 clears the action record first.
- Shared not-built surfaces:
  - `src/OcuDocket/Test/Api/StepOneAreasTest.cls`: doc L3-5, and L93-112 expects 501 for `/v1/lots/next-expiring/task-check`.
  - `ci/tier2/step-one.test.sh`: header L8-10, L31, and L138, which takes the 200 path only for kpis and `getNextExpiringLot`.
  - `ci/tests/contract-step-one.test.sh`: header L8, pin L119, mutants L330 and L333.
- `src/OcuDocket/Test/Api/LotsTest.cls` -- `ExpectedFigures()` (L32), step-list save and restore, and lots added and removed through `Product.DataApi`. `KpiAreaTest.cls` L36-67 saves, kills and restores `^OcuDocket.State("actionApplied")`.

## Tasks & Acceptance

**Execution:**
- [ ] `src/OcuDocket/Text/Lots.cls` -- add these keys and update the class doc:
  - `lots.task.title` "Task 2: Next-expiring lot API"
  - `lots.task.contest` "The contest asks for an API that returns the in-stock lot of a part that expires next, skipping expired stock and lots that expire too soon to ship."
  - `lots.task.request` "The example asks for the next-expiring lot of Candy Canes. It gives no minimum days, so the call uses 21, as the contest states the rule."
  - `lots.task.copy-address` "Copy the address"
  - `lots.task.copied` "Copied"
  - `lots.task.refused` "Opened by itself in a browser, this address is refused with status 401, because the call needs the account. The README has the full command."
  - `lots.task.copy-command` "Copy the command"
  - `lots.task.command-line` "This is the full command, with the demo's shared account. Opened by itself in a browser, the address is refused with status 401, because the call needs the account."
  - `lots.task.command` `curl -s -u "{name}:{password}" "{address}"`
  - `lots.task.run` "Run the example"
  - `lots.task.calling` "Calling the next-expiring-lot API…"
  - `lots.task.show` "Show the full response"
  - `lots.task.hide` "Hide the full response"
  - `lots.task.heading` "The example call"
  - `lots.task.checked` "Next-expiring lot of Candy Canes"
  - `lots.task.lot` "{units}, expires {expiry}"
  - `lots.task.no-lot` "No lot qualifies."
  - `lots.guide.label` "Next-expiring lot API"
  - `lots.guide.next` "Check task 2: next-expiring lot API."
  - `lots.guide.run` "Run the example."
- [ ] `src/OcuDocket/Api/Lots.cls` -- change the route `/task-check` to `GetTaskCheck()`, which returns `..Reply(..TaskCheck(..Context()))`. Add `Parameter Task = 2`. `TaskCheck(context) As %DynamicObject` (public seam for tests):
  1. Read the README's figures with `Marks.Expected(["step-1-engine"], readme)`, where `readme` is a `Core.Context` holding `Config`'s default dataset and as-of date. A missing file or figure throws `internal`.
  2. `part` = `next-expiring.found.part`.
  3. Answer the part with `..Answer(part, "", "", context)`. Catch `unknown-part` only, and treat it as no lot.
  4. Build the row as the matrix gives it. Add `expected` (Figure from `found.units`, `found.expiry` and `found.uid`) only when `Marks.Compared(context)`.
  5. Return `Marks.Check(..#Task, [row], context)`.

  Update the class doc. No `mark` literal (kpi-one-reader pin).
- [ ] `src/OcuDocket/Test/Api/LotsTest.cls` -- add tests, saving, clearing and restoring `actionApplied` as `KpiAreaTest` does:
  - On a fresh instance: task 2, compared, one row whose `expected.value` and `now.value` equal `found.uid`, whose texts equal `Render("lots.task.lot", ...)` with units and a date the test formats through `Formatter` from the figures, and whose mark is `matches`.
  - An added earlier qualifying lot of the part: `now.value` is its uid and the mark is `differs`. The lot is removed in teardown and cleaned before the test.
  - Another as-of date: `compared` 0, `notCompared` present, the row has no `expected` and no `mark`.
  - A part that is no product (exercised through a seam that takes the part, or a context whose data lacks it): the no-lot `now`.
- [ ] `src/OcuDocket/Test/Api/StepOneAreasTest.cls`, `ci/tier2/step-one.test.sh`, `ci/tests/contract-step-one.test.sh` -- Lots is fully built. Drop `/v1/lots/next-expiring/task-check` from the not-built expectations, so that only Humidity stays. Take the 200 path for `getNextExpiringTaskCheck`. Pin (b) requires Lots to route `/task-check` to a method of its own, and its mutant flips it back to `NotBuilt` and goes red. Update the headers.
- [ ] `ci/tier2/lots.test.sh` -- add:
  - (f) the task-check address bare gets 401.
  - (g) as `sam`, it validates as `getNextExpiringTaskCheck` 200, with task 2, compared true, one row, `expected.value` = `found.uid` and mark `matches`.
  - (h) after `ci/stack.sh restore --name "$OCD_TIER_STACK"` and step 1 switched on again, (g) holds again.

  Clear the action record first. Update the header.
- [ ] `web/tools/gen-examples.mjs` (new), `web/tools/generate.mjs`, `web/tools/generators.test.mjs` -- a fifth generator writes `src/generated/examples.ts` (`export const nextExpiringExample = { part: "<found.part>" } as const;`). It takes the part from the one `next-expiring.found.part` across `expected/supplied/*/step-1-engine.json`. It throws a `GeneratorError` when there is none, more than one, or a value that is not text. Add it to `GENERATORS` and `--check`. Add tests on fixtures for the good case and each refusal. Change "four" to "five" in the docs of `generate.mjs` and `ci/release-tree.sh`.
- [ ] `web/src/app/guide/events.ts`, `web/src/app/guide/steps.ts` -- doc only (A-4): every event that completes a task step carries `checkSummary(check)` as its detail. That includes `taskTwoAnswered`, which the task 2 view reports once its check has loaded. State it on `GUIDE_EVENT` and on `GuideFile.event`.
- [ ] `web/src/app/lots/area.ts`, `routes.ts`, `guide.ts` (new) -- the files hold:
  - `area` = `{feature: 'lots/next-expiring'}`.
  - `routes` = `[taskCheckRoute({path: 'next-expiring-lot', loadComponent: ...})]`.
  - `guide` = `{id: 'next-expiring-lot', number: 6, label: 'lots.guide.label', next: 'lots.guide.next', event: GUIDE_EVENT.taskTwoAnswered, opens: '/next-expiring-lot', task: 2, live}`. `live` injects `Router` and gives `{next: {key: 'lots.guide.run'}}` while the URL path equals `opens`, else null.
- [ ] `web/src/app/lots/copy-box.component.{ts,html,css}` (new) -- inputs: `text` (string), `copy` and `copied` (StringKeys), and `tall` (boolean, min-height 7rem). It shows the text in a `type-code` box on `--color-sunken` with a line border (wrapping, never scrolling or ellipsis), with a `button-secondary` beside it. A press runs `navigator.clipboard.writeText(text)`. Once it resolves, the label reads `copied` for the rest of the view's life. A rejection leaves the label unchanged.
- [ ] `web/src/app/lots/next-expiring-check.component.{ts,html,css}` (new) -- inside `ocu-view`, in this order:
  - the title `lots.task.title`, then `lots.task.contest` and `lots.task.request`
  - the copy box. On a local install it holds `{origin}{calls.next-expiring.path}?{calls.next-expiring.part}={nextExpiringExample.part}`, with `lots.task.copy-address` and then the muted `lots.task.refused`. With `Frame.demo()` and a demo `sign-in.json`, it holds `lots.task.command` filled with the name, password and that address (tall), with `lots.task.copy-command` and the muted `lots.task.command-line`.
  - `button-primary` `lots.task.run`. A press sets `progress` to `lots.task.calling`, calls `getNextExpiringLot({part})`, then `getNextExpiringTaskCheck()`, and keeps both answers.
  - when both have answered: `data.sentence`, `ocu-task-check-table [check] heading="lots.task.heading"`, and `ocu-in-place` (`lots.task.show`/`lots.task.hide`) showing `JSON.stringify(envelope, null, 2)` of the call in the code box style. It also reports `GUIDE_EVENT.taskTwoAnswered` with `checkSummary(check)`.
  - on any rejection, `ocu-failure-notice [read]` set to run again.

  A new press replaces the earlier answer.
- [ ] `web/src/app/lots/lots.spec.ts` (new, Vitest) -- with a stub `ShellApi`, a stub `Session`/`Frame` and a stub clipboard, cover:
  - the order and keys of the view before a run
  - the address, which ends with the generated part
  - copy, after which the label reads `lots.task.copied`, and a rejected copy, after which it does not
  - progress shown on press, then the sentence (the API's text), the row and the mark, then the full response toggling with the uid in it
  - `report` called once with `task-two-answered` and `{compared, matches}`
  - failure of either call, which shows the notice, keeps the button and reports nothing
  - the demo variant
  - the guide file, which passes both `taskSteps` and `stripSteps` (F-3), and `live`, which gives the run line only on `/next-expiring-lot`
- [ ] `web/src/app/guide/guide.spec.ts` -- add a test (A-3's check, F-3): with every feature listed, every step of the generated `guideSteps` is kept by `stripSteps`, and every one that declares `task` is kept by `taskSteps`.
- [ ] `web/browser/next-expiring.spec.ts` (new, stack, production build) -- skips with no `OCD_SCREEN_STACK`. It sets steps "0 1" and restores them, signs in through the form and runs the checks below. It reads the part and uid from `expected/` and the words from `ci/catalogs.py dump`.
  - The way "Next-expiring lot API" and strip step 6 show. "Open it" opens `#/next-expiring-lot`, and the strip's Next reads `lots.guide.run` with no "Open it".
  - The view's lines are in order. The box holds the address with the part and is no link. With clipboard permission granted, "Copy the address" puts exactly that address on the clipboard and then reads "Copied".
  - With the call's response held 1.5 s by a route, the progress line is visible within 1,000 ms of the press.
  - The shown sentence equals the response's `data.sentence`. The row's texts equal the task-check response. The mark reads `checks.mark.matches`. Step 6 shows done. "Show the full response" shows JSON holding `found.uid` and reads "Hide the full response". The button is still there.
  - A route that aborts the call gives the failure notice and keeps the button.
  - With `sign-in.json` routed to `{demo: true, name: <user>, password: <password>}` and "Enter the demo", the box holds the command with that account and "Copy the command".
  - The guide switch off closes the view, and the way and the strip are gone.
  - No page or console problem besides `REFUSED_LINE`.
- [ ] `web/browser/guide.spec.ts` -- remove the lots stand-in (L123) and update the comment (L112-114) and the header (L16) to name humidity only (A-6).
- [ ] `ci/install-tier/screen.sh` -- after the kpi-tiles row, run `browser/next-expiring.spec.ts` on the same stack. It passes only with exit 0, the spec in the output and nothing skipped. Update the header.

**Acceptance Criteria:**
- Given a fresh stack with step 1 on and the guide on, when the production build that the instance serves opens, then the home view's ways and the strip hold "Next-expiring lot API" as step 6 with "Check task 2: next-expiring lot API." Then, when "Open it" is pressed, task check 2 opens and the Next line reads "Run the example." with no button (`next-expiring.spec.ts`).
- Given task check 2 open on a local install, when it loads, then it shows, in order, the title, the contest line, the request line, the address as code text with the README's part (no link), "Copy the address" (which then reads "Copied" and has copied that address), the 401 line and "Run the example".
- Given the reader presses "Run the example", when the call runs, then the progress line shows within 1 second. Then the API's sentence shows, followed by the one row from `getNextExpiringTaskCheck` marked "Matches the README", with "Show the full response" opening the raw JSON with the lot's `uid` and then reading "Hide the full response". The button stays, and step 6 is done. A failed call shows the failure notice and the button stays.
- Given consumer `next-expiring-check.component` (Integration AC), when it reads `GET /v1/lots/next-expiring/task-check` on a real stack, then the row it shows is the API's row with the `Lots` area's mark through `Api.Marks`. That row is `matches` on a fresh install and after `ci/stack.sh restore` (`lots.test.sh` (g) and (h)), and `differs` when an earlier lot is added (`LotsTest`).
- Given the guide's finish after step 6, when `taskTwoAnswered` was reported, then its record holds `compared: true, matches: true`, so `checksLine` counts it as matching (Vitest). On other data it holds `compared: false`.
- Given `sign-in.json` says the online demo, when task check 2 loads, then the box holds the full command with that account, "Copy the command" and the demo's line (Design Notes 2: the recorded test E-121 selects this branch).
- Given the guide switched off, when the home view shows, then task check 2, its way and step 6 are gone, and an open check closes.

### Review Findings

Code review 2026-12-04 (full review, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 37 raw findings: 17 kept, grouped into 15 entries; 20 rejected, plus 2 rejected sub-claims of kept findings).

- [x] [Review][Patch] (med) Tier 2 (h) restores a stack that nothing had changed, so a restore that undoes nothing still passes, and the "after a restore" half of AC4 had no observed red [ci/tier2/lots.test.sh:387] — fix-risk med (tier-2 script, verified on a throwaway stack)
- [x] [Review][Patch] (med) No test pins the Always line that no file under web/src/ outside src/generated/ states the example's part (AD-21): `stated_figures` scans python/, src/OcuDocket/ and contract/ only [web/tools/generators.test.mjs] — fix-risk low
- [x] [Review][Patch] (low) The headers of guide.spec.ts and task-check.spec.ts say the production build holds no guide step and no task area, which this story made false [web/browser/guide.spec.ts:12, web/browser/task-check.spec.ts:12] — fix-risk low (comments)
- [x] [Review][Patch] (low) The code box pads 12 by 16 where DESIGN gives `task-check.rawPadding: {spacing.16}` [web/src/app/lots/code-box.css:6] — fix-risk low
- [x] [Review][Patch] (low) `finishLines(...).length > 0` cannot fail: `finishLines` falls back to `guide.finish.part-two` when no step gives a line [web/src/app/lots/lots.spec.ts:354] — fix-risk low
- [x] [Review][Patch] (low) The StepOneAreasTest doc says Humidity answers 501 for "its task-check path"; both Humidity paths do, and the rewrap left a short line [src/OcuDocket/Test/Api/StepOneAreasTest.cls:3] — fix-risk low (doc)
- [x] [Review][Patch] (low) The `exampleParts` doc claims the none, several and not-text refusals, which `examplesSource` makes [web/tools/gen-examples.mjs:15] — fix-risk low (doc)
- [x] [Review][Patch] (low) The next-expiring.spec.ts header and the screen.sh PASS line leave out the QA look checks (sunken box, line border, wrap, copy control beside it, the demo box's 7rem) [web/browser/next-expiring.spec.ts:12, ci/install-tier/screen.sh:234] — fix-risk low (text)
- [x] [Review][Patch] (low) LotsTest.cls lost its final newline [src/OcuDocket/Test/Api/LotsTest.cls:394] — fix-risk low
- [x] [Review][Patch] (low) Browser test 2 reads the view's lines with a one-shot `allTextContents()` right after the host element appears (zoneless change detection may not have bound the text yet), and the QA look test measures the box before its text is bound [web/browser/next-expiring.spec.ts:109,127] — fix-risk low
- [x] [Review][Patch] (low, Rule 2) `foundCase()` in next-expiring.spec.ts re-implements `exampleParts()` of gen-examples.mjs; the stated reason (a tools/browser boundary) is weak, since browser specs already import generator readers (frame.spec.ts from gen-tokens.mjs) [web/browser/next-expiring.spec.ts:23] — fix-risk low
- [x] [Review][Patch] (low, Rule 19) AC3's full-response and failure-path clauses have pinning tests with no observed mutation [spec ## Verification] — closed in this pass
- [x] [Review][Defer] (med) AD-18's Rule ("Four generators run before every build"), the spine's seams row ("the four generators") and addendum E-109 still say four; this story added a fifth (examples, read from expected/) without a spine amendment (Rule 20) [web/tools/generate.mjs:16] — deferred: DW-161, escalated to the lead; amending an AD's Rule is the lead's (Rule 20 light path) and a veto item
- [x] [Review][Defer] (med) next-expiring.spec.ts test 1 (the strip's Next line and "Open it") and the run test (the strip's finish pill and checks line) hold only while step 6 is the only task step; the merge that puts guide step 5 (Story 5.2) or step 8 (Story 8.4) beside it turns them red [web/browser/next-expiring.spec.ts:89,195] — deferred: DW-162, escalated for the merge gate; the fix needs the other epic's steps, which this worktree does not hold
- [x] [Review][Defer] (low, Rule 2) The next-expiring block of ci/install-tier/screen.sh is a near-copy of the kpi-tiles block, the fourth of the file's per-spec blocks; a shared helper means rewriting the three earlier blocks and an install-tier run [ci/install-tier/screen.sh:228] — deferred: DW-163, wontfix-accepted, reopen_if a fifth browser spec row is added there or a change to the pass rule has to be made in more than one block

Rejected:
- `false` Edge: the browser spec does not isolate the action record, so "matches" can fail — `ocudocket.marks.mark_rows` marks a row whose now equals expected as matches whatever the action record says.
- `false` Edge: a shell character in the demo account breaks the command — the installer's password is Base64 (`ServiceAccount.NewPassword`), inert inside the command's double quotes.
- `false` Edge: a step-1-engine file that parses to null escapes as a TypeError — the property read is inside the `try`, so it is rethrown as a GeneratorError naming the file.
- `false` Verification (other): the `Compared` guard in `TaskCheck` is redundant — the spec's task step 4 asks for it, and `Kpi.TaskChecks` has the same guard; no defect.
- `false` Acceptance: the aborted-call test also filters `net::ERR_FAILED` — the test's own `route.abort()` causes it.
- `low` Edge: `String.replace` in the demo test expands `$` patterns — the test account's password is fixed; unlikely.
- `low` Edge: contract pin (b) accepts `/task-check` routed to `GetNextExpiring` — `StepOneAreasTest` (200 with an object) and tier 2 (g) fail that route.
- `low` Edge: the part is not URL-encoded in the address — the README's part is plain text; a guard adds code for a case the fixed files do not reach.
- `low` Edge: the state can move between the call and the check — two requests milliseconds apart; a guard adds a branch for a race no reader meets.
- `low` Edge (and earlier Blind 11): the view reports after it is left — the answer did arrive; a guard adds code (earlier adjudication stands).
- `low` Edge: a found case in another date folder — `expected/` is fixed, and both sides fail loudly.
- `low` Edge: "Candy Canes" in the catalog for whatever part — lead ruling U-63.
- `low` Verification: the matches checks rely on no leftover earlier lot — only a halted LotsTest leaves one, CI's stacks are fresh, and the next LotsTest run removes it first.
- `low` Verification: the QA test's `scrolls` check holds for a short address whatever the CSS — the `whiteSpace` and `overflowX` checks and the demo test's long command do the work (its readiness half is patched above).
- `low` Acceptance: the view does not refetch when the state version moves (AD-14) — Design Notes 7 makes the answer a snapshot of a press, as the shell's `ocu-in-place` does with what it loads on a press; the view loads nothing on open.
- `low` Acceptance: entries added to shared lists (AD-2) — named in the spec's tasks and accepted under lead ruling (c); generators and CI rows are not AD-2 plug-ins.
- `low` Acceptance (and earlier Edge 12): the earlier lot is removed inline, not in teardown — the same for every path but a halted process, which a teardown does not cover either.
- `low` Acceptance: the copy label follows the copied text, not "the rest of the view's life" — the earlier review's patch; the fix would edit the spec.
- `low` Acceptance: `web/tools/fixture.mjs` is not on ruling (c)'s list — Design Notes 14 and the Auto Run Result name it; not contended.
- `low` Blind: the mark compares the uid only — Design Notes 4 decides it; the fix would edit the spec.
- `low` Blind: the generator test reads the 2026-12-11 folder — that is the default as-of date, where the server also reads the found case.
- `low` Blind: the copy box is a `<p>`, the mockup a `<pre>` — DESIGN names no element; the box wraps as `pre-wrap`.

## Spec Change Log

## Review Triage Log

### 2026-12-04 — Review pass
- verdicts: 31 findings — high 0, medium 2, low 28, false 1, maybe-false 0
- findings:
  - `[low]` `[patch]` Blind: the copy label reads "Copied" for a command never copied once the box swaps from the address to the demo command (same as Edge 1) — patched: `done` is true only while the box holds the text that was copied; `lots.spec.ts` test added, mutation observed red.
  - `[false]` `[reject]` Blind: the browser spec does not isolate the action record, so the matches mark can fail — `python/ocudocket/marks.py` `mark_rows` turns only a differing row into changed; a matching row stays matches.
  - `[low]` `[patch]` Blind: the "local variant" test does not run the case frame demo with a file that is not demo, and has a stray `resetTestingModule` (same as Gap 1) — patched: the test is split, the missing case added, the stray call dropped; mutation observed red.
  - `[low]` `[reject]` Blind: the part name and the 21 days are in catalog prose — the wording is the mockup's, kept by lead ruling U-63; the part itself is not stated.
  - `[low]` `[reject]` Blind: a failed demo assertion prints the shared password — the password is the throwaway stack's test account; `screen.sh` masks it; a fix adds code to a test for a local failure path.
  - `[low]` `[reject]` Blind: the one-found-case scan exists in three places — each reads a different consumer (build, browser spec, tier 2); a shared helper crosses the tools, browser and shell boundaries for a file set that is fixed.
  - `[medium]` `[patch]` Blind (with Gap 2): two mutants were not applied — closed in-pass: the AC7 and sentence mutants were applied through `lots.spec.ts`, which pins both, observed red, and recorded in `## Verification`.
  - `[low]` `[reject]` Blind: the events doc says "once" while the component reports on every run — Design Notes 10 states that `Guide.report` keeps the first record; the comment's claim holds at the guide.
  - `[low]` `[reject]` Blind: long doc-comment lines in `steps.ts` and `screen.sh` — cosmetic.
  - `[low]` `[reject]` Blind: `screen.sh` names `lots_rc` for the next-expiring spec and copies the kpi block — the sibling blocks are copies of each other by pattern; renaming is cosmetic.
  - `[low]` `[reject]` Blind (with Edge 4): the view reports to the guide if the reader leaves while the call is in flight — the answer did arrive and the check matched, so the step is truly done; no wrong state results.
  - `[low]` `[reject]` Blind: `lots.task.refused` points to the README with no test tying them — the sentence is spec-fixed (Decided 3); `test_readme_lots` pins the README's full command.
  - `[low]` `[patch]` Edge 1 (copied label after the text changes) — patched with Blind 1.
  - `[low]` `[reject]` Edge 2: a quote or `$` in the demo's name or password breaks the command — the command form is spec-fixed (`lots.task.command`), and the shared account's name and password are plain; a quoting scheme is new behavior.
  - `[low]` `[reject]` Edge 3: a throw from `guide.report` or `checkSummary` after the answer is set shows the answer and the notice together — no reachable throw: `checkSummary` reads a contract-validated check.
  - `[low]` `[reject]` Edge 4 — see Blind 11.
  - `[low]` `[reject]` Edge 5: a null or empty `found.*` figure passes `%IsDefined` — the recorded files are fixed and checked by `test_reference_figures.py`; theoretical.
  - `[low]` `[reject]` Edge 6: a numeric-looking uid serializes as a number — the uid is the contract's string and reaches `Figure` as text in both paths; no numeric uid exists in the data.
  - `[low]` `[reject]` Edge 7: the contract pin (b) passes a route to the lot call's method — `lots.test.sh` (g) fails that route on the stack, and its mutant is a different pin.
  - `[low]` `[reject]` Edge 8: `next-expiring.spec.ts` assumes a `figures` key and a text part — the files are fixed and the generator guards the same inputs at build time.
  - `[low]` `[reject]` Edge 9: `fixture.mjs` throws if `expected/supplied` is absent — the folder is tracked; theoretical.
  - `[low]` `[reject]` Edge 10: the `screen.sh` row checks the file name and exit 0, not the pass count — it is the same check as the kpi-tiles and guide rows beside it, and a skipped test fails it.
  - `[low]` `[reject]` Edge 11 (claim): the first record stays — Design Notes 10; the guide's behavior is Epic 4's.
  - `[low]` `[reject]` Edge 12 (claim): the added lot is cleaned inline, not in teardown — the test removes it before and after inside Try/Catch, and `OnAfterOneTest` restores the shared state; only a halted process leaves it, and the next run's clean-first step removes it.
  - `[low]` `[patch]` Gap 1: the demo test never runs the file-does-not-say-so half — patched with Blind 3.
  - `[medium]` `[patch]` Gap 2: AC7, the sentence and the reset half have no observed mutation — AC7 and the sentence closed in-pass (Blind 7); (h)'s reset half is covered by the tier-2 run after a real `restore` and its mutation line says (g) catches the route mutant.
  - `[low]` `[reject]` Gap 3: the `internal` throws and the rethrow of other coded errors are untested — the paths are not reachable on the recorded data; the rethrow is the unchanged default.
  - `[low]` `[reject]` Gap other: the stray `resetTestingModule` — patched with Blind 3.
  - `[low]` `[reject]` Gap other: `navigator.clipboard` is redefined and never restored — each spec file runs in its own environment.
  - `[low]` `[reject]` Gap other: pin (b) accepts any method of its own — same as Edge 7.
  - `[low]` `[reject]` Gap other: the comments overstate why the action record is cleared — cosmetic; the clear matters for the differs test.
  - Intent alignment: descriptive report, no finding. The readings it lists are A, B, C and D together, all implemented; the stack's browser spec and tier 2 hold the intent's own surface and ran green on a throwaway stack.

## Design Notes

**Governing ADs:**
- AD-2: an area folder holds its routes and guide files, and the README part is the area's.
- AD-4: one mark class, which the Lots area calls.
- AD-14: contract and envelope.
- AD-15: the server writes every sentence, and the screen strings are catalog strings.
- AD-16: the screen uses tokens only; on the demo, the full HTTP Basic command shows with the shared account from `sign-in.json`.
- AD-18: the screen and its addresses.
- AD-21: only `expected/` states an expected figure, and task checks compare only on the supplied dataset at the default date.
- AD-22: browser tier; tests pin only Fixed wording.
- AD-23: no `release/steps` edit; tests use the step list; stacks, not the slot.
- AD-24: the demo proxy is the demo story's.

**Decided in-stage:**
1. *The example's part comes from `expected/` at build time.* The screen needs `PART001` before any call. No contract field can carry it (contended, `additionalProperties: false`). A literal in screen source or a catalog would state an expected figure against AD-21 and the `stated_figures` pin. A fifth generator reads it, which follows the pattern of the other four.
2. *License unit (the "skeleton's recorded test").* Recorded result: an HTTP Basic call takes no license unit. The local install tier measured 20 calls as `sam`: `lu_basic_peak` 2 = before, no holder, 0 s held. Evidence: `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md:239` (E-121) and spec 1-13 L438. The ACs' "no more than a moment" branch therefore applies. The demo shows the full command, and the README keeps Story 6.1's full local command. The measurement through the demo's proxy is still open and belongs to Story 18.8 (`epics.md:4693-4696`; spine L795, addendum L338). See For the lead (b).
3. *No README edit.* `docs/readme/52-lots.md` L5-8 already gives the full local command with the install's account. That is what the README AC requires under branch 2, and "The README has the full command." is true of it. `test_readme_lots` and `lots.test.sh` (b) already pin it.
4. *The row compares the lot's uid.* The README's answer is one inventory row. Its `text` (units and expiry) is what the table shows, so the uid shows only in the full response (FR-3's exception).
5. *The task check always reads the README's part from the default file,* so that on other data the row still answers the README's example. A part absent from the data answers the no-lot row, not 404.
6. *Task 2 view composes `ocu-view` and `ocu-task-check-table`, not `TaskCheckComponent`* (Rule 2). The sibling loads on open and reports `taskCheckLoaded`, while task 2 loads after the run and reports `taskTwoAnswered`. `ocu-in-place` is reused for the full response. The copy box is new: no sibling exists, and it lives in the area because only task 2 has raw text. `Lots.TaskCheck` follows `Kpi.TaskChecks`.
7. *One run is the call and then the check.* Either failing shows one failure notice. The answer is a snapshot: it does not reload when the state version moves, and pressing again runs it again. "Copied" stays for the view's life (no timer; the progress line is the only timer, per the shell).
8. *Route `next-expiring-lot`, step id `next-expiring-lot`, feature `lots/next-expiring`.* No production path existed.
9. *Size.* This is one cross-layer story. Splitting it would move ACs between stories, which is a veto item, so it is not split.

10. *The guide's `taskTwoAnswered` is reported once per answered run.* `Guide.report` keeps the first record of a step, so a later run leaves the record as it was.
11. *`Lots.NowOf(part, context)` is the seam for the no-lot rows.* `TaskCheck` reads the README's part from the default dataset and calls `NowOf` with it; the tests call `NowOf` with a part that no product has, and with a product that has no inventory row.
12. *Finish after step 6.* With step 6 the only task step present, the strip is at its finish once the check has answered: `next-expiring.spec.ts` reads step 6 as done from the strip's "Done" pill and its checks line (`guide.finish.checks`, n at least 1), not from a list item.
13. *The API's sentence has its own class (`api-sentence`).* `ocu-failure-notice` already uses `sentence`.
14. *`web/tools/fixture.mjs` copies the recorded engine answers into the generators' test root,* because the fifth generator reads `expected/supplied/*/step-1-engine.json`.

**Lead rulings at spec validation (2026-12-04):**
- For the lead (a): veto item U-63 -- keep the mockup wording for `lots.task.checked`, `lots.task.heading`, `lots.task.lot`, `lots.task.no-lot` and `lots.task.command`; build as planned (a reversal rewords the five catalog strings only).
- For the lead (b): decided -- ship the full-command demo variant now. The AC names the condition and the recorded test E-121 meets it; the shared account is already shown by the demo's sign-in; Story 18.8's proxy measurement confirms or withdraws it (Consumed-by). Keep the switch a single expression so a withdrawal is one line.
- For the lead (c): footprint extensions accepted (none is contended); the lead reports them.

**Consumes:**
- Story 6.1's `Lots.Answer`, catalog and README part.
- Epic 4's `Marks` (4.1), `ocu-task-check-table`, `taskCheckRoute` and `checkSummary` (4.3), and `Guide.report`, `GUIDE_EVENT` and `GuideFile` (4.4).
- Story 1.6's shared components.
- `Frame.demo` and `Session.signInFile` (Stories 1.7 and 1.13).
- E-121 (Story 1.13).

**Consumed-by:**
- Story 18.8: its proxy measurement confirms or withdraws the demo variant.
- The guide's finish count (`checksLine`) and the four ways, in this story.
- The MCP server may call `getNextExpiringTaskCheck`.

The Integration AC is above.

**Action items:**
- A-4: addressed by the events/steps doc task and the report with `checkSummary` (AC 5).
- A-6: addressed by `next-expiring.spec.ts` on the production build with task 2, the `screen.sh` row and the dropped stand-in.
- F-3: addressed by the lots spec pin and the generated-steps check in `guide.spec.ts`. A-3's other half (building the ways from `stripSteps`) stays with the lead's Epic 4 fix.

Ledger inbox: none.

**For the lead:**
- (a) Veto items, public text not worded by EXPERIENCE (U-55's kind). These are composed from the mockup `key-task-checks.html` section 3: `lots.task.checked`, `lots.task.heading`, `lots.task.lot`, `lots.task.no-lot`, and the exact command form `lots.task.command`.
- (b) Classify the demo branch (Decided 2). The skeleton's recorded test (E-121, local) selects the full-command variant, but the demo proxy has not been measured (Story 18.8). The ruling is whether to ship the variant now, or to keep the local variant until 18.8 reports. If kept, the view shows the local variant on the demo, a one-line change.
- (c) Footprint extensions:
  - `web/src/app/lots/**`, `web/tools/gen-examples.mjs`, `web/tools/generate.mjs`, `web/tools/generators.test.mjs`, `ci/release-tree.sh` (doc line)
  - `web/browser/next-expiring.spec.ts`, `web/browser/guide.spec.ts`, `ci/install-tier/screen.sh`
  - `web/src/app/guide/events.ts`, `steps.ts` (doc), `guide.spec.ts` (Epic 4's, extended)
  - the three shared not-built test files
- (d) On a second dataset without the README's part, "Run the example" answers 404 and shows the failure notice (that dataset's epic decides).

## Verification

Shared surfaces:
- the generated `areaRoutes` and `guideSteps`, which get their first real entry, so the strip and the ways show whenever step 1 is on, as in `kpi-tiles.spec.ts`
- the generators list (five)
- the `lots.*` catalog keys
- the not-built expectations in `StepOneAreasTest`, `step-one.test.sh` and `contract-step-one.test.sh`
- `guide.spec.ts`'s stand-ins
- `screen.sh`'s browser rows

Every test added or changed passes on a fresh environment, in either order. Every stack check runs on a throwaway `ci/stack.sh` stack this stage starts and takes down, never on slot D.

**Commands:** (`$SCRATCH` is the stage's session scratchpad; every command runs from the worktree root with `TMPDIR="$SCRATCH"`.)
- (loop) `cd web && npm test > "$SCRATCH/web-unit.log" 2>&1; echo rc=$?` -- expected: rc=0. `lots.spec.ts`, `guide.spec.ts` and `generators.test.mjs` run all their tests.
- (loop) `cd web && npm run lint && cd .. && python3 -I ci/catalogs.py check && python3 -I ci/signature.py check && python3 -I ci/contract.py check && bash ci/static-checks.sh` -- expected: green.
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 python3.12 -I -B -m unittest discover -s tests -t . -p 'test_reference_figures.py'` and the same with `test_readme_lots.py` -- expected: OK.
- (loop) `bash ci/tests/contract-step-one.test.sh` and then `bash ci/tests/kpi-one-reader.test.sh`, one call each -- expected: all PASS.
- (loop) Slot D compile only: `iris_server_info` (`server: "ocudocket-slot-d"`) reports 2026.1 on port 1963. Then `iris_doc_load` and `iris_doc_compile` of `OcuDocket.Api.Lots`, `OcuDocket.Text.Lots`, `OcuDocket.Test.Api.LotsTest` and `OcuDocket.Test.Api.StepOneAreasTest`, `namespace: "SC"` -- expected: clean. No test runs on the slot.
- (loop) `bash ci/stack.sh up --name t62 > "$SCRATCH/t62.log" 2>&1; echo rc=$?` -- expected: rc=0. If the harness backgrounds it, wait for its notification.
- (loop) `OcuDocket.Test.Api.LotsTest`, then `OcuDocket.Test.Api.StepOneAreasTest`, one call each on `t62` through `ci/stack.sh session --name t62 SC` with `%UnitTest.Manager.DebugRunTestCase` -- expected: all pass, with a count equal to each class's `Test` methods.
- (loop) `port=$(bash ci/stack.sh info --name t62 | sed -n 's/^port=//p'); cd web && OCD_SCREEN_STACK=t62 OCD_SCREEN_URL="http://127.0.0.1:$port/ocudocket/" OCD_SCREEN_USER=sam OCD_SCREEN_PASSWORD=ocudocket node_modules/.bin/playwright test browser/next-expiring.spec.ts > "$SCRATCH/t62-lots.log" 2>&1; echo rc=$?` -- expected: rc=0, all passed, none skipped.
- (loop) The same with `browser/kpi-tiles.spec.ts` -- expected: rc=0, none skipped (it now runs with the strip present).
- (loop) `cd web && npm run gallery > "$SCRATCH/gallery.log" 2>&1; echo rc=$?`, then the same stack command with `browser/guide.spec.ts`, then with `browser/task-check.spec.ts`, one call each -- expected: rc=0 each, none skipped, and the lots check is served by the stack.
- (loop) `bash ci/stack.sh down --name t62` -- expected: `ci/stack.sh ls` no longer lists it.
- (loop) `bash ci/tier.sh 2 > "$SCRATCH/tier2.log" 2>&1; echo rc=$?` -- expected: rc=0, `lots_fails=0`, `step_one_fails=0`. Wait for it if backgrounded.
- (once) `cd web && node_modules/.bin/playwright test browser/next-expiring.spec.ts; echo rc=$?` with no `OCD_SCREEN_STACK` -- expected: all skipped.
- (once) `bash ci/tests/web.test.sh` and `bash ci/tests/python-unit.test.sh`, one call each -- expected: green.
- (once) A fresh release tree `D2` (`bash ci/release-tree.sh "$SCRATCH/d2"`), then `bash ci/install-tier.sh --tree "$SCRATCH/d2" --screen > "$SCRATCH/it-screen.log" 2>&1; echo rc=$?` -- expected: rc=0, with the next-expiring row passing and not skipped.
- (once) The other `ci/tests/*.test.sh`, in two halves, one call each -- expected: green.

Mutations (Rule 19), applied, observed red and reverted (tree byte-identical):
- mutation: AC1 (step and Next line): `guide.ts` without `live` -> `lots.spec.ts` "says the run line only while the router is on the view" red (observed). The browser check of the Next line (`next-expiring.spec.ts` test 1) reads the same line.
- mutation: AC2 (address): the address built without the part -> `lots.spec.ts` (order and keys, the address, copy: 6 tests) red (observed).
- mutation: AC3 (row and mark): `Lots.TaskCheck` setting `expected` from `now` -> `LotsTest` `TestAnEarlierQualifyingLotMakesTheTaskCheckDiffer` red, 12 others green (observed on a throwaway stack, class loaded over the stack's copy and then put back).
- mutation: AC4 (route and reset): the task-check route back on `NotBuilt` -> `lots.test.sh` (g) red with 501 (observed); `contract-step-one.test.sh` pin (b) "Lots answers /task-check with a method of its own" red through its own mutant (observed, in the suite). (h) restores the stack first, which puts the shipped class back, so (g) is the line that catches this mutant.
- mutation: AC5 (A-4): the report without its detail -> `lots.spec.ts` (the run, compared false, the retry) red, 3 tests (observed).
- mutation: AC6 (demo): the variant keyed on `!Frame.demo()` -> `lots.spec.ts` demo tests red, 2 tests (observed).
- mutation: F-3: the guide file with `id: ''` -> `guide.spec.ts` "the generated guide steps" and `lots.spec.ts` guide-file tests red (observed).
- mutation: Generator: the refusal of two `found` parts removed -> `generators.test.mjs` "two files hold a part" red (observed).
- mutation: AC7 (guide off): `routes.ts` with a plain route in place of `taskCheckRoute` -> `lots.spec.ts` "lists the lots/next-expiring feature and routes the way to task check 2 only while the guide is on" red (observed). `next-expiring.spec.ts` test 7 pins the behavior on the stack.
- mutation: AC3 (the API's sentence): the view's template showing its own text in place of `data.sentence` -> `lots.spec.ts` (the run, a new press, both failure retries: 4 tests) red (observed). `next-expiring.spec.ts` test 4 pins it on the stack.
- mutation: AC6 (the demo's guard, both halves of the condition): `account` built from the frame alone, with the file cast -> `lots.spec.ts` "shows the local variant when the frame is the demo but sign-in.json does not say so" red (observed). Dropping the `file.demo` test itself does not compile, so the type system pins it too.
- mutation: copy label tied to the copied text: `done` true after any copy -> `lots.spec.ts` "reads Copied only for the text that was copied" red (observed).

QA stage (fresh mutations, each applied, observed red and reverted with the tree byte-identical; Vitest ones with `ng test --include src/app/lots/lots.spec.ts`, the rest on throwaway stack `qa62`):
- mutation (QA) AC1 (Next line asks for the run): `guide.ts` `live` keyed on `!== OPENS` -> `lots.spec.ts` "says the run line only while the router is on the view" red (1 of 19).
- mutation (QA) AC2 (copy puts the address on the clipboard): `copy-box.component.ts` writes `text + ' '` -> `lots.spec.ts` "copies the address, after which the label reads Copied" and the two demo copy tests red (3 of 19).
- mutation (QA) AC3 (progress within 1 s): the view's `progress.set({text: 'lots.task.calling'})` line removed -> `lots.spec.ts` "shows the progress line at once, then the API's sentence, the row with its mark ..." red (1 of 19).
- mutation (QA) AC4 (row marked through Api.Marks, fresh and after a restore): `Lots.TaskCheck` returning its rows without `Marks.Check` (class loaded over the stack's copy, then put back) -> `LotsTest` `TestTheTaskCheckOnAFreshInstanceMatchesTheReadmesLot`, `TestAnEarlierQualifyingLotMakesTheTaskCheckDiffer` and `TestTheTaskCheckOnAnotherAsOfDateComparesNothing` red (3 of 13), and `lots.test.sh` (g) red ("compared: expected boolean, found 1"); (h) passes only because it restores the stack first.
- mutation (QA) AC5 (A-4, the report carries the check's summary): `checkSummary(check.data)` replaced by `{compared: false, matches: false}` -> `lots.spec.ts` the run and both failure-retry tests red (3 of 19).
- mutation (QA) AC6 (demo command): the command filled with the name in place of the password -> `lots.spec.ts` "shows the whole command with the shared account ..." and the "Copied only for the text that was copied" test red (2 of 19).
- mutation (QA) AC7 (guide off): `routes.ts` with a plain route in place of `taskCheckRoute` -> `lots.spec.ts` "lists the lots/next-expiring feature and routes the way to task check 2 only while the guide is on" red (1 of 19).
- mutation (QA) Generator: the "no file holds the part" refusal disabled in `gen-examples.mjs` -> `generators.test.mjs` "examples: no file holds the part, so the generator fails and names the cause" red (1 of 29).
- mutation (QA) the look of the box (new browser test, production build rebuilt with `ci/stack.sh reload`): `code-box.css` `background-color: transparent` in place of `var(--color-sunken)` -> `next-expiring.spec.ts` "(QA) the address box is code text on the sunken ground ..." red (expected rgb(232, 237, 243), received rgba(0, 0, 0, 0)); `.tall` `min-height: 1rem` in place of `7rem` -> "on the online demo the box holds the full command ..." red (height 104, wanted at least 111). Both reverted and the stack rebuilt from the clean tree: `next-expiring.spec.ts` 8 of 8 and `guide.spec.ts` green, none skipped.

Code review (2026-12-04; each mutation applied, observed red and reverted with the tree byte-identical; Vitest with `ng test --include src/app/lots/lots.spec.ts`, the rest on throwaway stack `cr62`, reloaded from the patched tree and taken down):
- mutation (CR) AC4 (matches again after a restore): `lots.test.sh` (h) with the restore skipped (`if true; then`) -> (h) red after its differs half passed ("the row's lots are not the ones wanted": the added lot was still the lot now); the exit removed the added lot (0 left). The unmutated run: (f), (g), (h) differs and (h) matches all PASS, `lots_fails=0`.
- mutation (CR) Always line, no web source states the example's part (AD-21): `// The example is PART001.` appended to `web/src/app/lots/area.ts` -> `generators.test.mjs` "examples: no file of web/src outside src/generated, and no browser spec, states the example's part or its lot uid (AD-21)" red (1 of 30).
- mutation (CR) AC5 (the finish, the closing line): `guide.ts` given `finish: () => [{ key: 'lots.guide.run' }]` -> `lots.spec.ts` "counts the task as matching in the finish ..." red (1 of 19), the assertion that replaced the one that could not fail.
- mutation (CR) AC3 (the full response is the call's): `full` returning `answered()?.check` -> `lots.spec.ts` "shows the full response of the call ..." red (1 of 19).
- mutation (CR) AC3 (a failed call shows the failure notice): `this.failed.set(true)` removed -> `lots.spec.ts` both failure tests red (2 of 19).
- After the patches: `npm test` (344 Vitest, 216 node tests), `npm run lint`, `generate.mjs --check`, `ci/static-checks.sh` green; `next-expiring.spec.ts` 8 of 8 on `cr62` and all skipped with no stack; `StepOneAreasTest` and `LotsTest` compiled clean on slot D (compile only).

Tests added by QA:
- (QA) `web/browser/next-expiring.spec.ts`: one new test (the box is code text on `sunken` with a `line` border, wraps without scrolling, the copy control sits beside it) and three assertions in the demo test (the tall box is at least 7rem high and does not scroll). They close the "Always" line on the code box and the 7rem minimum, which no jsdom test can see and no earlier browser check read.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `GET /v1/lots/next-expiring/task-check` now answers task 2's one row (the README's example answered now, beside the README's answer, marked through `Api.Marks`). The new web area `web/src/app/lots/` holds step 6 of the guide, the task check 2 view with its copy box, and "Run the example", which reports `taskTwoAnswered` with `checkSummary(check)` (A-4). The example's part comes from `expected/` through a fifth generator.

**Files changed.**
- `src/OcuDocket/Api/Lots.cls`, `Text/Lots.cls`: the task-check route, `TaskCheck`, `NowOf`, and the `lots.task.*` and `lots.guide.*` strings.
- `src/OcuDocket/Test/Api/LotsTest.cls`, `StepOneAreasTest.cls`, `ci/tier2/lots.test.sh`, `ci/tier2/step-one.test.sh`, `ci/tests/contract-step-one.test.sh`: the task check pinned, and only Humidity left as not built.
- `web/tools/gen-examples.mjs`, `generate.mjs`, `generators.test.mjs`, `fixture.mjs`, `ci/release-tree.sh`: the fifth generator and its tests.
- `web/src/app/lots/*`: area, routes, guide file, copy box, task check 2 view, `lots.spec.ts` (19 tests).
- `web/src/app/guide/events.ts`, `steps.ts`, `guide.spec.ts`: A-4 doc and the F-3 generated-steps check.
- `web/browser/next-expiring.spec.ts`, `guide.spec.ts`, `ci/install-tier/screen.sh`: the browser spec (7 tests) on the production build, the dropped stand-in and the install-tier row.

**Review.** 31 findings from three layers (the intent-alignment layer reported no findings): patches applied 6 rows in 3 entries (the copy label tied to the copied text, the demo guard's missing test case, and the unapplied AC7 and sentence mutants, now applied through `lots.spec.ts` and recorded); deferred 0; 1 false and 24 low rejected, each with its reason in the Review Triage Log.

**Follow-up review recommended:** false. Patched entries: 1 medium (the unapplied mutants, one root cause), 2 low; no high.

**Verification.** `npm test` (342 Vitest, 215 node tests), `npm run lint`, `ci/catalogs.py`, `signature.py`, `contract.py` and `ci/static-checks.sh`, `contract-step-one` and `kpi-one-reader` tests, `test_reference_figures.py` and `test_readme_lots.py`: green after the patches. Before the patches, on throwaway stack `t62`: `LotsTest` 13 of 13, `StepOneAreasTest` 6 of 6, `kpi-tiles`, `guide` and `task-check` browser specs, `npm run gallery` (174), `lots.test.sh`, `step-one.test.sh` and `ci/tier.sh 2` (`lots_fails=0`, `step_one_fails=0`), the other `ci/tests/*.test.sh`, and `install-tier.sh --screen` on a fresh release tree. After the patches, on stack `t62r`: `next-expiring.spec.ts` 7 of 7, and 7 skipped without a stack. Both stacks are taken down. Slot D was used for compiling only.

**Residual risks.**
- The demo variant shows the shared account's command on the strength of E-121 (local); Story 18.8's proxy measurement confirms or withdraws it, one expression to change.
- Step 6 reads done in the browser spec from the strip's finish state; a later task step changes that selector.
- Footprint extensions (none contended): `web/src/app/lots/**`, `web/tools/gen-examples.mjs`, `generate.mjs`, `generators.test.mjs`, `fixture.mjs`, `ci/release-tree.sh`, `web/browser/next-expiring.spec.ts`, `guide.spec.ts`, `ci/install-tier/screen.sh`, `web/src/app/guide/events.ts`, `steps.ts`, `guide.spec.ts`, and the three shared not-built test files.
