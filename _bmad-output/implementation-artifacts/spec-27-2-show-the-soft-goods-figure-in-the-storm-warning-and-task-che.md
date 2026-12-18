---
title: 'Story 27.2: Show the soft goods figure in the storm warning and task check 3'
type: 'feature'
created: '2026-12-10'
status: 'done'
baseline_revision: 'eab95802a208cf67b4e9a5cabfed1730b567eacf'
baseline_commit: 'eab95802a208cf67b4e9a5cabfed1730b567eacf'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-27-context.md'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-27-1-work-the-shippable-stock-of-soft-goods-by-category.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred:
  - summary: >-
      No CI job runs web/browser/soft-goods.spec.ts: the install tier runs browser specs by name from ci/install-tier/*.sh, which
      Epic 17 holds, so the step-on and step-off views are checked only by this story's local run on a stack installed with
      OCUDOCKET_STEPS="1 2a soft-goods".
    evidence: |-
      ci/install-tier/{dashboards,decisions,demo,offline,screen,settings}.sh each name their spec; playwright.config.ts finds the new
      file (testDir browser) but no job runs a bare `playwright test`. Wiring it in is one install-tier case with the three steps on.
    location: >-
      ci/install-tier/ (Epic 17 held)
    severity: medium
---

<intent-contract>

## Intent

**Problem:** Story 27.1 built the soft goods block, its setting and its expected files, and its tests pin the block as the humidity call serves it. Nothing yet pins what a reader sees: the block in the strip call and in "To do and watch", task check 3's fourth row matching the README with the real block, the Settings row on the screen, the status call's `soft-goods` feature through its route, the views with the step off, and there is no README part for the step.

**Approach:** Verification and the README part only, with no product source change: a NEW README part with figure markers checked by `ci/readme.py` (after the granted `AREAS` edit) and its own tier 1 test; two NEW stack tests in 27.1's `SoftGoodsBlockTest` for task check 3's fourth row and the status call, through the router, step on and off; and ONE NEW Chromium spec (ruling U-185) for the `warning-row`, task check 3 and the Settings view on a stack installed with steps `1 2a soft-goods`, step on and step off.

## Boundaries & Constraints

**Always:**
- Every figure a test compares comes from `expected/<dataset>/<as-of>/soft-goods.json` (read at run time) and every text from the catalogs (`Text.Renderer` / `ci/catalogs.py dump`); no test, spec or source states a reference figure (AD-21). The README part states each figure only behind its `<!-- expected: ... -->` marker.
- The README part is public text: US spelling, claims only what the product does, names no other contest entry, makes no BI-bonus claim, pastes no InterSystems source.
- The browser spec runs only when `OCD_SCREEN_STACK` names a `ci/stack.sh` stack (skips otherwise, as its siblings do); it reads the account from `OCD_SCREEN_USER`/`OCD_SCREEN_PASSWORD` and never prints them; it puts the stack's step list back as it found it (`stack.ts` `readSteps`/`restoreSteps`, read back) after the step-off test, also when a test fails.
- Each ObjectScript test added restores `^OcuDocket.Config` (steps and `pluginFeatures`) as it found it (the class's existing `OnBeforeOneTest`/`OnAfterOneTest`).

**Never:**
- Edit any product source: no file of step 1 or step 2a (`Api/Humidity.cls`, `Api/Strip.cls`, `Api/Status.cls`, `Api/Settings.cls`, `Text/{Humidity,Strip,Settings,StormWarning,Checks}.cls`, `storm_warning.py`), no shared code (`contract/**`, `Flow/**`, `engine/**`, `ocudocket_io/{expected,tables}.py`), no 27.1 product file unless a test proves a defect (then stop with `## Clarification Needed` naming file and change).
- Edit any existing file under `web/` (Epic 17 holds `web/browser`, `web/components`, `web/src/app/{log,decisions,strip,shell}`); add any `web/` file other than `web/browser/soft-goods.spec.ts`. Import a helper from a held file; never edit it.
- Edit anything in `ci/readme.py` but the one `AREAS` line; edit `ci/install-tier/*`, `ci/tier.sh`, `release/steps`, `expected/**`, `FigureGateTest.cls` or any other held file.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| SERVED_ON | step `soft-goods` on, recorded storm warning listed | GET /v1/humidity's and GET /v1/strip's recorded-sample warning carry the same `softGoods` (deep-equal), its figures the file's | humidity: pinned by 27.1 `SoftGoodsBlockTest`; strip: browser spec |
| STATUS | step on / off, then `Bridge.RecordFeatures` | GET /v1/status `features` lists `soft-goods` exactly once / not at all | No error expected |
| WARNING_ROW | home view, "To do and watch", step on | the recorded warning's `.body` children in order: "Starts" clock time, the served sentence, the group line, "Recorded sample", the recorded time; `ocu-assumption-note` reads the catalog's assumption and stands beside the body; no button | No error expected |
| SENTENCES | step on | sentence = `soft-goods.block.sentence` filled with the file's units (`<n> units`, en-US grouping), the setting's names joined ("A and B") and the file's value (`$` with cents); group line = each group's `strip.soft-goods.group` with the file's figures, joined by a space | No error expected |
| TASK_CHECK_ON | task check 3, supplied data, default as-of | 4 rows; row 4 `checked` = `humidity.task.soft-goods` with `Joined(Names(Default))` ("Cookies and Candy exposed"); its `expected` = its `now` = the file's units and value (`<units>\|<money value>`); every mark `matches`; the screen shows 4 rows each "Matches the README" | No error expected |
| SETTINGS_ON | Settings view, step on | row "Soft goods categories": value = `Shown(Default)` ("Cookies and Candy"), "Set at install", affects line = catalog's, no control in the row | No error expected |
| STEP_OFF | steps without `soft-goods` | humidity and strip warnings have no `softGoods` and are otherwise deep-equal to step on; task check 3 has 3 rows equal to step on's first three; the Settings view lacks the row and its other rows are unchanged; the `warning-row` body is [Starts, "Recorded sample", recorded time]; no empty element | No error expected |
| README | `release/steps` with / without `soft-goods` | with: every marker of the part compared, 0 skipped, PASS; without: every marker skipped, PASS | a changed figure, a figure without its marker, a changed definition word, or `AREAS` without `soft-goods` FAILs naming the part |

</intent-contract>

## Code Map

- `ci/readme.py` L37-39 -- `AREAS = {"humidity": "1"}`: owner id → step; an area owner's markers are compared only when its step is in `release/steps`, and its figures join the unmarked-number check then. Granted edit: this line only.
- `ci/tests/shippable-readme.test.sh` -- the per-part README test to follow (copy of `expected python release src ci` + the part alone, steps written to the copy's `release/steps`, `check`, `change`, `mutant`, `*_readme_fails=` last line); `ci/tests/readme.test.sh` (repo-level; unaffected: the shipped `release/steps` is `0`).
- `docs/readme/53-humidity.md`, `60-shippable-stock.md` -- tone and marker style. Measured at plan time on a scratch copy: with `AREAS` edited and steps `0 1 2a soft-goods`, all existing parts still pass (104 figures, 27 definitions, 11 loaded owners) and a draft part like the one below adds 8 figures and 1 definition; with steps `0` its 9 markers are SKIP and the check passes.
- `expected/supplied/2026-12-11/soft-goods.json`, `2026-12-14/soft-goods.json` -- READ ONLY; names `soft-goods.units`, `.value`, `soft-goods.<cookies|candy>.units|.value`.
- `src/OcuDocket/Text/SoftGoods.cls` -- READ ONLY: `soft-goods.categories.name`, `.categories.affects`, `soft-goods.block.sentence`. `Text/Strip.cls` `strip.soft-goods.group`, `strip.warning.starts`, `.recorded-sample`, `.recorded`; `Text/StormWarning.cls` `storm-warning.warning.assumption`; `Text/Humidity.cls` `humidity.task.soft-goods`, `.and`, `.units`, `humidity.guide.label`; `Text/Checks.cls` `checks.mark.matches`; `Text/Settings.cls` `settings.row.fixed`, `settings.view.title`.
- `src/OcuDocket/Ops/SoftGoodsCategoriesSetting.cls` -- `Names(value)` L19, `Joined(names)` L29, `Shown(value)` L40, `#Default`.
- `src/OcuDocket/Test/Flow/SoftGoodsBlockTest.cls` -- 27.1's stack class (9 tests): `OnBeforeAllTests` (`IssueKpiFixture.LoadHeads`: steps `0 1`, recorded warning listed), per-test save/restore of `^OcuDocket.Config`, `Guard`, `StepOn`, `Loaded`, `Stated`, `UnitsText`, `AssertSettingsOfTheFile`, `TestRecordFeatures...` (L154, pins `Bridge.Features()`), the routed `Capture.Dispatch("/v1/humidity", ...)` pattern (L153). Already pins AC 1's humidity call, the server sentence and the block's figures.
- `src/OcuDocket/Test/Ops/SoftGoodsSettingTest.cls` L178-196 -- already pins the settings area row (name, value `Shown(Default)`, affects, not changeable, absent with the step off) through GET /v1/settings.
- `src/OcuDocket/Api/Humidity.cls` L60-131 -- READ ONLY: `TaskCheck`, `CheckRows` (4th row when the recorded warning has `softGoods`; expected from `soft-goods.json` via `ExposedFigure` = `Formatter.Figure(text, units _ "|" _ MoneyFigure(value).value)`), `Marks.Compared`.
- `src/OcuDocket/Test/Api/HumidityTaskCheckTest.cls` -- `TestTheCallAnswersTheTaskCheckInTheEnvelope` (L302, routed `/v1/humidity/task-check`); its (j) test uses a probe block (mark differs); this story adds the real block's `matches`.
- `src/OcuDocket/Test/Api/Capture.cls` L56 `Dispatch(url, method, .httpStatus, .contentType, body, channel)`; `Test/Core/ContextTest.cls` L151 routed `/v1/status`; `Api/Status.cls` L43-63 `features` = area prefixes + `Bridge.Features()`.
- `src/OcuDocket/Flow/Lists.cls` L175-202 `Strip` -- READ ONLY: warnings shaped by `Shape.WarningOf`, as Humidity's are (AD-28); `Listed()` L272 reads every loaded head object's table filtered by the features record.
- `web/browser/stack.ts` -- import: `address, user, password, root, stackName, session, readSteps, writeSteps, restoreSteps, signIn, quote`. `web/browser/watch.ts` -- `watchProblems`, `apartFromRefusals`. `web/tools/common.mjs` `runCi(root, 'catalogs.py', ['dump', root])`.
- `web/browser/humidity-task.spec.ts` (Epic 17 held, READ ONLY) -- patterns: `readInstall` (dataset and as-of through `session`), `openHome`, `expectQuiet`, `way(page)` = `ocu-task-ways a` with "Humidity alerts", rows `ocu-humidity-check ocu-task-check-table .check` with `.checked` and two `.answer`, pills `ocu-task-check-table ocu-status-pill`.
- `web/browser/settings.spec.ts` (READ ONLY) -- `read<T>(page, path)` with Basic auth through `page.request`; Settings entry `ocu-view-entries a` with `settings.view.title`, view rows `ocu-settings-panel .box > .row` (`.name`, `.affects`, `.value`, `.fixed`).
- `web/components/strip.spec.ts` L363-374 (READ ONLY) -- the gallery's body-children order check this spec repeats on a real stack.
- `web/src/app/strip/warning-row.component.html` -- READ ONLY: `.kind`, `.title`, `.body` (clock time `strip.warning.starts`, two `p` of the block, `p.source`, clock time), `ocu-assumption-note.note` in grid column 3.

## Tasks & Acceptance

**Execution:**
- `ci/readme.py` (EDIT, Epic 28 held, GRANTED by the orchestrator 2026-12-10) -- change exactly the line `AREAS = {"humidity": "1"}` to `AREAS = {"humidity": "1", "soft-goods": "soft-goods"}`; nothing else in the file.
- `docs/readme/56-soft-goods.md` (NEW) -- "## The storm warning's soft goods figure": with step `soft-goods` on, the storm warning also states the shippable stock (what can still ship under the current minimum days) of each soft goods category on the as-of date, in units and dollars, and their total; the categories are the setting "Soft goods categories", set at install to Cookies and Candy, shown in the Settings view with "Set at install" and the affects line behind `<!-- definition: soft-goods soft-goods.categories.affects -->`; the figure names no place in the warehouse and costs no option (the data has no zones, no humidity mark on goods and no reading from inside the warehouse); for the supplied data on Friday, December 11, 2026 with the minimum days at 21, the total units and value and each category's units and value, each behind its `supplied/2026-12-11/soft-goods/<figure>` marker; the December 14 total units and value behind theirs; task check 3 shows a fourth row, "Cookies and Candy exposed", marked "Matches the README". No fenced block.
- `ci/tests/soft-goods-readme.test.sh` (NEW, tier 1, `shippable-readme.test.sh` pattern) -- on a scratch copy holding the part alone: steps `0 1 2a soft-goods` -> PASS with every figure and definition marker of the part compared and 0 skipped, no FAIL/SKIP line; a marker for each of the 8 figures and the definition; the phrases "names no place in the warehouse" and "costs no option"; no fenced block; steps `0 1 2a` -> every marker of the part SKIP and PASS; mutants each FAIL naming the part: the total units +1, a category's value changed, the total units' marker removed, a definition word changed, the copy's `ci/readme.py` with the old `AREAS` line (run the copy's own script); and the whole `docs/readme/` with steps `0 1 2a soft-goods` has no FAIL line. Last line `soft_goods_readme_fails=<n>`; exit non-zero on any fail.
- `src/OcuDocket/Test/Flow/SoftGoodsBlockTest.cls` (EDIT, Epic 27's own) -- add `TestTaskCheckThreeShowsTheBlocksRowMatchingTheReadmeAndNoneWithTheStepOff`: Guard, `StepOn`, `AssertSettingsOfTheFile`; GET `/v1/humidity/task-check` through `Capture.Dispatch` is 200, `check.compared` true, 4 rows, row 4 `checked` = `Renderer.Render("humidity.task.soft-goods", {"groups": Joined(Names(#Default))})`, its `expected.value` = file units `_ "|" _` `Formatter.MoneyFigure(file value).value`, `expected` %ToJSON = `now` %ToJSON, every `mark` = `matches`; then the steps without `soft-goods` (the test's saved list): 3 rows whose %ToJSON equals the step-on rows 0-2. Add `TestTheStatusCallListsSoftGoodsOnceWithTheStepOnAndNotWithItOff`: `StepOn`, `Bridge.RecordFeatures()` OK, GET `/v1/status` 200 and `data.features` holds `soft-goods` exactly once; steps without it, `RecordFeatures()`, GET `/v1/status` lacks it. Update the class doc to name both (contract, not history).
- `web/browser/soft-goods.spec.ts` (NEW, ruling U-185, test only) -- header states what it pins and needs (a stack installed with `OCUDOCKET_STEPS="1 2a soft-goods"`, the default as-of, minimum days 21; it changes only the step list and puts it back). Serial, 1024x768, Chromium. Reads the install's dataset/as-of and the setting's Default (`$Parameter("OcuDocket.Ops.SoftGoodsCategoriesSetting","Default")`) through `session`, the file's figures from `expected/`, the texts from the catalog dump. Step on: (1) the API's recorded-sample warning of GET /v1/strip and of GET /v1/humidity carry deep-equal `softGoods` whose `units.value`/`value.value` and each group's figures equal the file's (group stem = name lowercased); signed in on the home view, the recorded warning's `ocu-warning-row` `.body > *` reads [clock time labeled `strip.warning.starts`, the SENTENCES sentence, the SENTENCES group line, `strip.warning.recorded-sample`, clock time labeled `strip.warning.recorded`], the page's sentence equals the API's; `ocu-assumption-note` text = `storm-warning.warning.assumption`, its box left >= the body's right and their vertical ranges overlap; `ocu-warning-row button` count 0; (2) task check 3 opened from the "Humidity alerts" way: 4 `.check` rows equal to the page's own GET /v1/humidity/task-check answer, row 4 `.checked` = `humidity.task.soft-goods` filled with the joined names, its two `.answer` texts equal the answer's expected and now texts, 4 pills `checks.mark.matches`; (3) the Settings view (entry "Settings"): the row named `soft-goods.categories.name` has `.value` = the Default's names joined with `humidity.task.and`, `.fixed` = `settings.row.fixed`, `.affects` = `soft-goods.categories.affects`, and no `input`, `button` or `fieldset`. Step off (`writeSteps` of the found list without `soft-goods`, restored in `finally` and in `afterAll`, read back): the strip and humidity warnings have no `softGoods` and otherwise deep-equal step on's; the row body is [Starts clock time, `strip.warning.recorded-sample`, recorded clock time]; task check 3 has 3 rows equal to step on's first three and 3 pills; the Settings view has no such row and its other rows' names in step on's order. Every test: no page/console error or policy violation (`apartFromRefusals`), no response >= 400 after sign-in, no other origin. Test-side figure text: `n.toLocaleString('en-US')` and `$` with two decimals.

**Review patch pass (mutation evidence only; no product source and no committed file changes except the spec's `Mutations observed` lines):** each mutation is applied to the named TEST file, red is observed, and the file is restored with `cp` from a backup under the scratchpad (never `git checkout` over the uncommitted new work); `git status --short` and `git diff --stat` are identical before and after. Record each as a `mutation:` line under `Mutations observed`, replacing the stale step-off line (the 500 line).
- `web/browser/soft-goods.spec.ts` on stack `e272b` (`OCUDOCKET_STEPS="1 2a soft-goods"`): (a) the step-off test writes the step list unchanged (soft-goods left on) instead of without it -> the step-off test red on its `softGoods` / row-count / body / Settings assertions (name which); (b) the group line expected joined by "," instead of a space -> step-on test 1 red; (c) a `button` count expectation of 1 instead of 0 for `ocu-warning-row button` -> step-on test 1 red. The spec's `afterAll` must still restore the stack's steps (check `^OcuDocket.Config("steps")` afterwards).
- `SoftGoodsBlockTest` on stack `e272` (step 0 install, restore first): (d) in `TestTaskCheckThreeShows...` the step-off half calls `..StepOn()` instead of removing the step -> red at "three rows"; (e) in `TestTheStatusCallListsSoftGoodsOnce...` the step-off half leaves the step on -> red at "does not list it". Then confirm the class runs 11 of 11 green on the unmutated file (one added assertion: `off.compared` is 1).
- Tear down each stack as soon as its runs are done; `docker compose ls -a | grep ocd-epic-27` empty at the end.

**Acceptance Criteria:**
- Given step `soft-goods` on, when the storm warning is served by the `humidity` and `strip` calls, then both carry the same soft goods block with the file's figures, and GET /v1/status lists `soft-goods` once (humidity: 27.1 `TestTheServedWarningCarriesTheContractsSoftGoodsWithTheFilesFigures`; strip: the browser spec; status: the new status test).
- Given this epic's catalog entries, when the block is rendered, then the screen reads the SENTENCES sentence and group line, built from the catalog and the file (browser spec; server sentence also pinned by 27.1).
- Given Chromium with the step on, when "To do and watch" shows the recorded storm warning, then the `warning-row` matches WARNING_ROW, and task check 3 matches TASK_CHECK_ON on screen and through its route.
- Given the step off, when the same views show, then they match STEP_OFF (no sentence, no fourth row, no Settings row, no empty element).
- Given the settings with the step on, when the Settings view lists them, then SETTINGS_ON holds; with the step off the row is absent (API: 27.1 `TestTheSettingsAreaListsTheRowNotChangeableAndOnlyWithTheStepOn`; screen: browser spec).
- Given the change set, when reviewed, then no product source and no existing `web/` file is edited; the only `web/` file added is `web/browser/soft-goods.spec.ts` (U-185).
- Given the README part, when `ci/readme.py check` runs with and without the step, then README holds, and the repository's own check passes.

### Review Findings

Code review 2026-12-12 (bmad-code-review, full; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; diff `eab95802..1e28cb54`).

- [x] [Review][Patch] The README test states reference figures as mutant text (AD-21 Rule, spec Always "no test ... states a reference figure"; HIGH by Rule 6; fix-risk low, in-story) [ci/tests/soft-goods-readme.test.sh:120] — fixed: the units and value mutant texts are worked from `expected/supplied/2026-12-11/soft-goods.json` at run time (a FAIL when they cannot be read); 22 PASS, `soft_goods_readme_fails=0`
- [x] [Review][Patch] The router helpers return a missing `check` / `features` as "" and the callers `Quit` with no failed assertion, so a 200 answer without its subject passes silently, step-off halves included (Rule 19; MED; fix-risk low, in-story) [src/OcuDocket/Test/Flow/SoftGoodsBlockTest.cls:132] — fixed: each helper asserts its subject is an object; slot A compile clean; 11 of 11 twice on stack cr272
- [x] [Review][Patch] The browser step-off test is not self-contained: it never asserts that step on's humidity warning carries `softGoods` or that step on's settings hold the row, so run alone its humidity and Settings halves compare two answers that may both lack them (Rule 19 hermeticity; MED; fix-risk low, in-story) [web/browser/soft-goods.spec.ts:359] — fixed: both asserted before the step goes off; the test passes run alone (`--grep "step off"`)
- [x] [Review][Patch] The README part leaves out the conditions of its claims: the warning row and the Settings view need steps 1 and 2a, and "Matches the README" holds only on the supplied data at the default as-of date (the part then quotes a December 14 total, where task check 3 compares nothing; AD-21) (LOW; two-way door) [docs/readme/56-soft-goods.md:3] — fixed: "The step needs steps 1 and 2a", and the row is marked "Matches the README" on the supplied data at the default as-of date with the minimum days at 21
- [x] [Review][Patch] The browser spec's header and doc comments claim more than the file does: "the install tier runs this file", "every test ... put back", "no figure or sentence is stated here" (the titles quote catalog words), and the `Install` doc names fields the interface lacks (LOW; comments only) [web/browser/soft-goods.spec.ts:11] — fixed: replaced with what the file does
- [x] [Review][Patch] Two assertions cannot fail: `names.length > 0` after `split(',')`, and `found` defined inside a test that runs only after `beforeAll` set it (LOW; deletion) [web/browser/soft-goods.spec.ts:105] — fixed: both removed (the blank-name check stays, with its message)
- [x] [Review][Patch] No test reads GET /v1/status on a real install with the step on (the tier 2 test records the features itself); step-on test 1 can read it on the `1 2a soft-goods` stack (LOW) [web/browser/soft-goods.spec.ts:261] — fixed: test 1 asserts the install's status call lists `soft-goods` once
- [x] [Review][Patch] Browser test 2 (task check 3 on screen) has no `mutation:` line (Rule 19; LOW, closed in this pass) [web/browser/soft-goods.spec.ts:300] — fixed: mutation (g) under Mutations observed
- [x] [Review][Defer] No CI job really runs `web/browser/soft-goods.spec.ts`: `ci/install-tier/default.sh` collects it in a bare `playwright test` with no `OCD_SCREEN_STACK`, so it is skipped and the step still passes; the wait for Epic 17 has ended at the feature head, but the spec forbids `ci/install-tier/*` here [ci/install-tier/default.sh:146] — deferred: DW-588 (occurrence appended; evidence correction for the decision sheet: "collected and skipped", not "not run")
- [x] [Review][Defer] The earlier per-part README test `shippable-readme.test.sh` states reference figures as mutant text in the same way (its `m-units`, `m-lots` and `m-fourteen` mutants; `warehouse-readme.test.sh` states none) [ci/tests/shippable-readme.test.sh:98] — deferred: pre-existing, out-of-footprint (AD-21), DW-637 routed owner=burndown
- [x] [Review][Defer] The descriptions of `AREAS` still name the Humidity area only: the comment above it in `ci/readme.py` and the name and docstring of the python pin; the soft goods pair is a literal [ci/readme.py:38] — deferred: outside the granted lines, LOW not a two-way door, DW-638 wontfix-accepted with reopen_if
- [x] [Review][Defer] `openHome`, `expectQuiet` and `read` are verbatim copies of the module-local helpers of `humidity-task.spec.ts` and `settings.spec.ts` (Rule 2; forced: only the new spec may be added under `web/` and no existing `web/` file may change) [web/browser/soft-goods.spec.ts:144] — deferred: LOW, unifying needs a shared helper in held `web/browser` files, DW-639 wontfix-accepted with reopen_if

Rejected:
- `false` The no-button check covers the recorded row only: on every stack the weather source is pinned to an unresolvable host, so the recorded row is the only `ocu-warning-row`, and the template has no button in any branch.
- `false` The browser step-off case is a mixed state (`pluginFeatures` not rewritten): the screen reads no `soft-goods` feature, so the views are those of a step-off install (Design Notes, decided in-stage); the status call's step off is pinned in tier 2.
- `false` The router status test cannot fail on "twice" (the call de-duplicates): it fails on zero, observed red (RecordFeatures without the provider rule).
- `false` The AC 1 strip half has no reaching mutation: `block` is the strip call's `softGoods`, and the observed `Shape` mutation went red at its sentence (line 274).
- `false` `SoftGoodsBlockTest` raises <INVALID OREF> at a non-default as-of date: a loud failure at a state tier 2 never installs (it installs the default as-of).
- `low` The browser spec does not read the install's minimum days and categories (also edge, gap): a changed setting fails as a wrong figure, never a false green; the stack recipe sets neither; the fix adds guards.
- `low` A group stem for a category name with spaces: the Default is `Cookies,Candy` and the file has only their keys; the test would fail loudly; the fix adds slug logic.
- `low` `ci/readme.py` floors a percent after a soft goods marker: no soft goods figure is a percent; the fix is outside the granted line.
- `low` A killed step-off run leaves the stack's step off, and a failing restore masks the test's error: stacks are throwaway per lane and the next `beforeAll` fails with a clear message; the fixes add state and branches.
- `low` No mutation reaches the on-screen step-off assertions: Rule 19 asks one demonstrated mutation per AC, and AC 4 has (a), (d), (e), AC 5 the `Shown` mutation.
- Spec-record items (footprint note against the cycle log, the triage log's counts, the patch pass wording, the frontmatter status against the tracker): the fix edits the spec under review; the 2026-12-12 ruling freed the python test, and `status:` is build-auto's state.

## Spec Change Log

## Review Triage Log

### 2026-12-10 - Review pass
- verdicts: 13 rows - high 0, medium 1, low 11, false 1, maybe-false 0 (grouped rows carry several layer findings)
- findings:
  - `[medium]` `patch` Blind/Edge/Gap: `python/tests/test_readme_humidity.py` pin weakened to a lookup (an extra or wrong `AREAS` owner would pass) - restored to an exact pin of both owners.
  - `[low]` `patch` Edge/Intent: the python test edit is outside the spec's footprint list - recorded under Design Notes footprint extensions.
  - `[low]` `patch` Gap: the step-off mutation was red on a 500, not on a step-off assertion - re-run test-side (step list left on): red on the step-off read-back and, with that neutralized, on `softGoods` toBeUndefined; stale line replaced.
  - `[low]` `patch` Gap: no mutation line for the group line, the button count; and none for the stack tests' step-off halves - lines (b) (c) (d) (e) added, each red observed and reverted.
  - `[low]` `patch` Edge: step-off task check 3 did not assert `compared` - assertion added, class 11 of 11 green on e272 twice.
  - `[low]` `reject` Blind: `ci/readme.py` comments say "the API's Humidity area" - the AC allows the one `AREAS` line only; no soft goods figure is a percent, so the percent rule is not reached.
  - `[low]` `reject` Blind/Edge: README prose (UI wording, "21", install default) not tied to a marker - the spec's own AD-21 scheme marks figures and one definition; a two-digit number is below the check's threshold by design.
  - `[low]` `reject` Blind: README does not say how to switch the step on - installer steps are described by the install docs; the part states only what the product does with the step on.
  - `[low]` `reject` Blind: router tests use only the Default categories - 27.1 pins other settings below the router.
  - `[low]` `reject` Blind: layout nit and eight copies in the README test - follows `shippable-readme.test.sh`; no named harm.
  - `[low]` `reject` Edge/Gap: mutant checks accept any FAIL line plus the part's name in the output - the copy holds that one part alone.
  - `[low]` `defer` Gap: `soft-goods.spec.ts` has no CI host - already in `deferred:` (Epic 17 holds `ci/install-tier/*`).
  - `[false]` `reject` Intent audit rows (readings, the diff implements the reader-surface reading; strip call checked in the browser only, status through the router only, formatting restated test-side) - descriptive, as the spec decided in-stage; no divergence from the spec.

## Design Notes

**Governing ADs:** AD-14 (status features include `soft-goods`; a later step adds and never changes a shipped surface), AD-15 (server texts; the screen fills only the catalog's group line), AD-21 (figures only in `expected/`; the README check compares them), AD-22 (tiers: tier 1 README test, tier 2 stack class, browser spec on a stack), AD-23 (steps switched through the instance's configuration; `release/steps` untouched; one stack per lane), AD-28 (one shape for the humidity and strip warnings; the step edits no step 1 file). No AC contradicts an AD.

**Decided in-stage (unattended):**
- README part number 56 (first free number after the humidity part; 54/55 are taken).
- The two route tests go into 27.1's `SoftGoodsBlockTest` (same fixture state, one `LoadHeads` in tier 2), not a new class. Reversible.
- The strip call is pinned by the browser spec on the `1 2a soft-goods` stack, not in tier 2: tier 2 installs step 0, and turning 2a on at run time makes `OcuCandidate` a head object whose table `Lists.Listed` reads (inference: absent on a step 0 install unless another class created it), while the 2a fixture `CandidateKpiFixture` holds the minimum days at 14, which changes the figure. Strip and Humidity both shape through `Shape.WarningOf` (AD-28), which 27.1 pins.
- The browser step-off case rewrites `^OcuDocket.Config("steps")` (the instance's configuration, AD-23) instead of a second install; the features record is not rewritten there (the screen reads no `soft-goods` feature; the status test covers it).
- The CI gap (no job runs the new spec) is in `deferred:` for the lead to route to the install-tier owner.

**Extend, don't copy (Rule 2):** the stack tests extend `SoftGoodsBlockTest` and reuse its helpers. The browser spec imports `stack.ts` and `watch.ts`; it repeats the small `readInstall`/`expectQuiet`/`read` shapes of `humidity-task.spec.ts` and `settings.spec.ts` because those are module-local functions of Epic 17's held files (not exported; editing them to export is forbidden). The README test follows `shippable-readme.test.sh` as a new file, the per-part pattern of the repository.

**Integration (Rules 1/2):** no service is introduced. **Consumes:** `Flow.SoftGoodsBlock` via Shape (27.1), `Ops.SoftGoodsCategoriesSetting`, `Text.SoftGoods`, `expected/*/soft-goods.json`, `Api.Humidity` task check, `Api.Strip`, `Api.Status`, `Api.Settings`, `warning-row`, the settings panel, `ci/readme.py`. Exercised against a real stack (tier 2 class, browser spec). **Consumed-by:** none in this epic.

**Footprint extensions:** `ci/readme.py` (granted `AREAS` line), `web/browser/soft-goods.spec.ts` (U-185), `docs/readme/56-soft-goods.md`, `ci/tests/soft-goods-readme.test.sh`, `src/OcuDocket/Test/Flow/SoftGoodsBlockTest.cls` (Epic 27's own), `python/tests/test_readme_humidity.py` (one assertion: the `AREAS` pin now names the humidity owner and the soft goods owner exactly; the granted `AREAS` edit made the old single-owner pin red; not held by another epic, not shared code).

## Verification

All stack commands run with `TMPDIR=<tmp>/claude-501/s/423686950931/scratchpad` exported (the Playwright run too: `stack.ts` finds the stack through `ci/stack.sh session`), one stack at a time, each downed by the session that started it. An `up` may pass 180 s and be backgrounded: wait for it, never start a second.

**Commands:**
- (loop) `bash ci/tests/soft-goods-readme.test.sh` -- expected: no FAIL, `soft_goods_readme_fails=0`.
- (loop) `python3 -I ci/readme.py check && bash ci/tests/readme.test.sh && python3 -I ci/catalogs.py check` -- expected: PASS each.
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`, IRIS 2026.1, web 52860), then `iris_doc_load` + `iris_doc_compile` (`namespace: "SC"`) of `OcuDocket.Test.Flow.SoftGoodsBlockTest` -- expected: clean compile.
- (loop) `bash ci/stack.sh up --name e272 --env OCUDOCKET_WEATHER_SOURCE= > "$TMPDIR/e272.log" 2>&1; echo rc=$?` (CI configuration; after edits `bash ci/stack.sh reload --name e272`), `bash ci/stack.sh restore --name e272`, then one `bash ci/stack.sh session --name e272 SC` running `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test", "OcuDocket.Test.Flow.SoftGoodsBlockTest", "/nodelete")` -- expected: 11 of 11 Test methods ran and passed; run it a second time with no restore: 11 of 11.
- (once) On `e272`, one class per call after a restore: `OcuDocket.Test.Api.HumidityTaskCheckTest`, `OcuDocket.Test.Api.StatusTest`, `OcuDocket.Test.Rules.BridgeTest`, `OcuDocket.Test.Ops.SoftGoodsSettingTest` -- expected: all pass. Then `bash ci/stack.sh down --name e272`.
- (loop) `bash ci/stack.sh up --name e272b --env 'OCUDOCKET_STEPS=1 2a soft-goods' > "$TMPDIR/e272b.log" 2>&1; echo rc=$?`; `bash ci/stack.sh info --name e272b` (its `port=`); once, if `web/node_modules/.bin/playwright` is missing: `(cd web && npm ci)`; then `cd web && OCD_SCREEN_STACK=e272b OCD_SCREEN_URL="http://127.0.0.1:<port>/ocudocket/" OCD_SCREEN_USER=sam OCD_SCREEN_PASSWORD=ocudocket node_modules/.bin/playwright test browser/soft-goods.spec.ts > "$TMPDIR/e272b-spec.log" 2>&1; echo rc=$?` -- expected: rc=0, every test passed, none skipped; run it a second time: rc=0; afterwards a session prints `$Get(^OcuDocket.Config("steps"))` unchanged from before the first run. Then `bash ci/stack.sh down --name e272b`; `docker compose ls -a | grep ocd-epic-27` is empty.
- (once) `bash ci/tests/python-unit.test.sh`, `bash ci/static-checks.sh` -- expected: PASS each.

**Mutations (Rule 19, one per AC; record each as `mutation: <change> -> <test red>`):** `soft-goods.json` (2026-12-11) units +1 -> the task-check test red (row 4 mark not `matches`); `Bridge.RecordFeatures` without the provider rule -> the status test red; `SoftGoodsBlock` sentence groups from `Names` joined by ", " -> the browser sentence assertion red; `SoftGoodsCategoriesSetting.Shown` returning the raw value -> the browser Settings row red; `SoftGoodsBlock` `Step "1"` together with the adapter's step check removed (the step-off layers; one alone cannot show a block, as 27.1 recorded) -> the browser step-off test red; README mutants -> `soft-goods-readme.test.sh` red (built into the test); old `AREAS` line in the repository's `ci/readme.py` -> `soft-goods-readme.test.sh` red. Restore each by `cp` and confirm `git status --short` unchanged.

**Mutations observed (Rule 19; applied, red seen, reverted by cp, tree byte-identical):**
- mutation: `expected/supplied/2026-12-11/soft-goods.json` units 16823 -> 16824 (stack e272, one reload with the next) -> `SoftGoodsBlockTest` `TestTaskCheckThreeShowsTheBlocksRowMatchingTheReadmeAndNoneWithTheStepOff` red ("the answer and the figure read alike", "row 4 matches the README").
- mutation: `Bridge.RecordFeatures` without the loaded-provider rule (stack e272) -> `TestTheStatusCallListsSoftGoodsOnceWithTheStepOnAndNotWithItOff` red ("the status call lists soft-goods once").
- mutation: `SoftGoodsBlock.Shape` writing the sentence's groups as the names joined by a comma without "and" (stack e272b) -> `soft-goods.spec.ts` step-on test 1 red (the API sentence "Cookies,Candy").
- mutation: `SoftGoodsCategoriesSetting.Shown` returning the raw value (stack e272b, same reload) -> `soft-goods.spec.ts` Settings test red (value "Cookies,Candy" for "Cookies and Candy").
- mutation (a): `soft-goods.spec.ts` step-off test writes the step list unchanged (`writeSteps` of the found list, soft-goods left on; stack e272b) -> the step-off test red at its read-back `expect(off[1].split(/\s+/)).not.toContain(SOFT_GOODS)` (received `["0","1","2a","soft-goods"]`), before the content assertions; with that read-back line also neutralized, the step-off test is red at `expect(offStrip.softGoods).toBeUndefined()` (the block's sentence, units and groups received). Steps afterwards `0 1 2a soft-goods`, as found.
- mutation (b): `soft-goods.spec.ts` group line expected joined by "," instead of a space (stack e272b) -> step-on test 1 red at the `bodyOf` deep-equal of the row body (the group line differs).
- mutation (c): `soft-goods.spec.ts` `ocu-warning-row button` count expected 1 instead of 0 (stack e272b) -> step-on test 1 red at the button count (expected 1, received 0).
- mutation (d): `SoftGoodsBlockTest` `TestTaskCheckThreeShows...` step-off half calls `..StepOn()` instead of removing the step (stack e272) -> that test red at "with the step off the check has three rows".
- mutation (e): `SoftGoodsBlockTest` `TestTheStatusCallListsSoftGoodsOnce...` step-off half leaves the step on (`..StepOn()` instead of removing it; stack e272) -> that test red at "with the step off the status call does not list it".
- unmutated `SoftGoodsBlockTest` on stack e272 after a restore: 11 of 11 Test methods passed, and 11 of 11 again on a second run with no restore (the step-off half of the task check test asserts `off.compared` is 1); `soft-goods.spec.ts` on stack e272b: 4 of 4 passed. Each mutated test file was restored with `cp` from a backup, `cmp` byte-identical, and `git status --short` was unchanged.
- mutation: the old `AREAS` line in the copy's `ci/readme.py`, and the README mutants (total units +1, a category's value changed, the total units' marker removed, a definition word changed) -> `ci/tests/soft-goods-readme.test.sh` red for each, built into the test (it passes only when each fails, naming the part). Since the code review of 2026-12-12 the units and value mutant texts are worked from `soft-goods.json` at run time, and the test FAILs when they cannot be read.
- Code review 2026-12-12 (stacks cr272: step 0, CI weather; cr272b: `OCUDOCKET_STEPS=1 2a soft-goods`; each downed after its runs):
- mutation (f0): `SoftGoodsBlockTest` helpers reading `data.checks` / `data.featuresx` (a 200 answer without its subject; a mutated copy loaded into stack cr272 only, the worktree untouched) -> `TestTaskCheckThreeShows...` red at "the task check answer holds its check" and `TestTheStatusCallListsSoftGoodsOnce...` red at "the status answer lists its features" (before the patch both ended green). The unmutated file loaded back (no `data.checks` in the compiled method), a restore, then 11 of 11 passed, as on the first run.
- mutation (h): on stack cr272b the features record made with the step list `0 1 2a` (`Bridge.RecordFeatures`) and the steps put back -> `soft-goods.spec.ts` step-on test 1 red at "the status call lists soft-goods once" (length 0); the record made again with the steps on and read back equal to before.
- mutation (f1): `soft-goods.spec.ts` step-off test deleting `softGoods` from step on's humidity warning -> that test, run alone (`--grep "step off"`), red at "step on gives the humidity call the same block".
- mutation (f2): `soft-goods.spec.ts` step-off test dropping the soft goods row from step on's settings -> that test, run alone, red at "step on lists the soft goods row".
- mutation (g): `expected/supplied/2026-12-11/soft-goods.json` `soft-goods.units` +1 in the worktree only (the stack's copy unchanged) -> `soft-goods.spec.ts` step-on test 2 (task check 3 on screen) red at the fourth row's README answer against the file (`(fourth.expected as Figure).value`).
- unmutated, after the review patches: `soft-goods.spec.ts` 4 of 4 passed twice on cr272b, none skipped, and `^OcuDocket.Config("steps")` read back unchanged (`0 1 2a soft-goods`). Each mutated file was restored by `cp` from a scratchpad backup, `cmp` byte-identical, and `git status --short` and `git diff --stat` were unchanged.

**Shared surfaces:** the README parts read by `ci/readme.py` (`readme.test.sh` "the repository passes"; the part is SKIP under the shipped `release/steps`) and `AREAS`' owners; `SoftGoodsBlockTest`'s method count (tier 2 counts from source); `^OcuDocket.Config` steps and `pluginFeatures` (restored per test); the browser stack's step list (restored by the spec); with the step on, the Settings view's row count (`settings.spec.ts` runs on a `1 2a` install, unaffected). Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

Summary: README part `docs/readme/56-soft-goods.md` (8 figure markers, 1 definition marker) checked by `ci/readme.py` after the granted `AREAS` edit and by the new tier 1 test; two stack tests in `SoftGoodsBlockTest` (task check 3's fourth row and the status call, step on and off); one Chromium spec on a `1 2a soft-goods` stack. No product source and no existing `web/` file changed.

Files changed:
- `ci/readme.py`: the `AREAS` line only.
- `docs/readme/56-soft-goods.md`: new README part.
- `ci/tests/soft-goods-readme.test.sh`: new tier 1 test (on/off, five mutants, whole folder).
- `src/OcuDocket/Test/Flow/SoftGoodsBlockTest.cls`: two new tests (now 11).
- `web/browser/soft-goods.spec.ts`: new, 4 serial Chromium tests.
- `python/tests/test_readme_humidity.py`: the `AREAS` pin names both owners (footprint extension).

Review: patches applied 5 (1 medium, 4 low), deferred 1 (already listed: no CI host for the new spec), rejected 7 low and the descriptive intent rows, each with its reason in the triage log. Follow-up review recommended: false (one medium patched, none high).

Verification: `soft-goods-readme.test.sh` 0 fails; `ci/readme.py check`, `readme.test.sh`, `catalogs.py check` pass; `python-unit.test.sh` 1256 tests pass; `static-checks.sh` 0 FAIL; slot A compile clean; `SoftGoodsBlockTest` 11 of 11 twice on a step 0 stack; `HumidityTaskCheckTest`, `StatusTest`, `BridgeTest`, `SoftGoodsSettingTest` pass; browser spec 4 of 4 on `1 2a soft-goods` stacks (several runs, steps unchanged afterwards); mutations (a) to (e) and the earlier ones red then reverted. Both stacks down; no `ocd-epic-27` compose project left.

Residual risks: no CI job runs the browser spec (deferred to Epic 17's install tier); the spec's step-off case rewrites the stack's step list and puts it back.
