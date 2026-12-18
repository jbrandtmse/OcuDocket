---
title: 'Story 5.2: Check task 1 against the README from guide step 5'
type: 'feature'
created: '2026-12-05'
status: 'done'
baseline_revision: '4fb7f45d501efde75e98e7a0f484d0e1ab991765'
baseline_commit: '4fb7f45d501efde75e98e7a0f484d0e1ab991765'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-5-context.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** Task 1's KPI is served (Stories 5.1 and 5.3), but nothing lets a juror check it. `OnTimeKpi` names no task, so `GET /v1/kpis/task-checks` holds no task 1. No web area has task check 1 or guide step 5, and no README part gives task 1's answer. Epic 4's default `CheckRows` would also give keys that `step-1-engine.json` does not hold (DW-173). Its seam also carries only one README figure per row, while a task 1 row compares three: delivered, on time and share.

**Approach:** `OnTimeKpi` takes `Task 1` and overrides `CheckRows`: one row per supplier, whose `now` shows "94.4% (287 of 304)" and whose raw value holds all three figures. A new hook `KpiDeclaration.ExpectedOf(figures, key)` builds the README's answer for a row. It defaults to today's behaviour, and `Api.Kpi.TaskChecks` calls it. `OnTimeKpi` overrides it so the answer is read from the engine file's three keys. A new web area `web/src/app/on-time/` holds the routes file, the guide file (step 5, task 1) and a view. The view composes Epic 4's `ocu-task-check` with `kpiTaskCheck(api, 1)`, and shows the definition open under the rows. A README part `docs/readme/51-on-time.md` gives the step, the six suppliers' figures and the definition, all behind the README check's markers. The production-build browser test and the HTTP test run on the `--on-time` case's fresh installs, again after a reset, and on its Monday install (other data). No test builds the cube.

## Boundaries & Constraints

**Always:**
- The marks come only from `Api.Marks.Check`, and the README's figures only from `expected/` through `Marks.Expected` (AD-4, AD-21). A row compares all three figures in one raw value. Both sides are built by one helper of `OnTimeKpi`, so a match means all three agree.
- The figures come from the cube that the production path built: the install's recompute, or a `Recompute` sent through `Flow.Gate` to the change item. Nothing this story adds calls `Product.Cubes.Build`, `Recompute.BuildCubes`/`BuildOwnCubes`, `KpiFixture.Declared` or `KpiFixture.Load`. `ci/tier2/on-time.test.sh`'s fresh mode stays build-free (the 5.3 `rg` check below).
- The default behaviour of Epic 4's seam does not change. A declaration that does not override `ExpectedOf` gets the same `expected` as today, and `KpiAreaTest` tasks 901 and 902 stay green.
- These strings are Fixed wording (epics 5.2, UX EXPERIENCE.md L171, L521, L545): "Supplier performance KPI", "Check task 1: supplier performance KPI.", "Task 1: Supplier performance KPI", and "The contest asks for each supplier's on-time share, as a KPI over a cube that brings in purchase orders and supplier shipments." The table heading is `ontime.kpi.name`. The definition's words are the catalog's `ontime.kpi.counted|against|left-out`. Every screen string comes from the catalogs. The screen formats and computes nothing (AD-15).
- Task check 1, its way in, its route and step 5 exist only while the guide is on (`taskCheckRoute`). The on-time tile stays when the guide is hidden.
- Comments state the contract, never the history. Source is ASCII only (Rule 14). Before writing ObjectScript, follow `.claude/rules/iris-mcp-objectscript-pre-write.md`.

**Never:**
- Edit a contended path (common.md), `README.md`, `release/steps`, any `expected/` file, `src/OcuDocket/BI/**`, `src/OcuDocket/Flow/**`, or `web/src/**/guide/part1*`. Never change the KPI definitions' labels (DW-171), or what one failing KPI declaration does to an answer (retro A-5, ruled at U-78: the whole answer fails).
- Read `GET /v1/kpis` from the task 1 view. The definition comes from the generated strings, so task check 1 does not depend on the whole KPI list.
- Run a test on slot B or on a stack named `tier2` or `tier3`. Touch a stack this session did not start. `git commit`, `git push`, `git reset`, `git rebase`, or anything that mutates a remote or triggers CI.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Fresh install, default date | `--on-time` default stack, nothing run after the install. `GET /v1/kpis/task-checks` as sam | 200, valid against `listKpiTaskChecks`. Task 1 has `compared: true` and six rows in uid order. `checked` is the supplier's name. `expected.text` = `now.text` = `<share>% (<on-time> of <delivered>)`, from `step-1-engine.json` and `kpis.tile.counts` (for example "63.7% (186 of 292)"). Every `mark` is `matches` | any FAIL line fails the case |
| Same install after a reset | `ci/stack.sh restore` on that stack (cube kept: 1,777 facts, measured) | Same as the row above, over HTTP and in the browser | as above |
| Monday install (other data) | `--on-time` Monday stack | Task 1 has `compared: false` and `notCompared` (the catalog's other-data line). Six rows: `checked` plus `now` from the Monday file, with no `expected` and no `mark`. The browser shows the line, the Now figures, empty README cells and no pill | as above |
| One supplier differs | `CheckRows` over values with one on-time count +1; no action applied | That row is `differs`, the other five are `matches` | none |
| Differs after an action | Same values, `actionApplied` set | That row is `changed` | the test restores `actionApplied` |
| README lacks a figure | Figures with one of a supplier's three keys missing | `ExpectedOf` gives "", the row has no `expected`, and its mark is `differs` | none |
| Unknown supplier name | A member label that no `SC_Data.Supplier.name` holds | `expectedKey` is "", so no `expected` | none |
| Default hook | Declarations that do not override `ExpectedOf` (`KpiFixture` tasks 901, 902) | `expected` as before | none |
| Guide hidden | Header switch off | The way, step 5 and `#/supplier-kpi` are gone. An open check closes. The on-time tile stays | none |
| Integration: the task 1 view | Production build served by a fresh stack, Chromium | Ways and strip hold step 5. "Open it" opens `#/supplier-kpi`. Title, line and heading show, then the six API rows, each "Matches the README", then the definition, open. Step 5 reads done | spec fails or is skipped, and the case fails |

</intent-contract>

## Code Map

- `src/OcuDocket/Ops/KpiDeclaration.cls` -- `CheckRows` L188-199 (KPI row first, then `<ExpectedFigure>.<slug of label>`; DW-173). `ExpectedFigureOf` L202-209 (share: `Percent(raw)`, value without "%"). `Members` L254-281 (`{label, figure, counts:{share,count,total}}` in the order of the expanded read). `ShareOf` L226, `Plain` L235. Class doc L1-8 names the overridable methods.
- `src/OcuDocket/Api/Kpi.cls` `TaskChecks` L38-79. L65-67 is the only place `expected` is built: `figures.%IsDefined(row.expectedKey)` then `ExpectedFigureOf`. Epic 4 owns it; the seam change goes here (Design Notes, For the lead b).
- `src/OcuDocket/Ops/OnTimeKpi.cls` -- `ExpectedOwner "step-1-engine"`, `ExpectedFigure "on-time"`, no `Task`. `src/OcuDocket/Text/OnTime.cls` -- prefix `ontime`, Step "1", six `ontime.kpi.*` keys. Keys have three segments (`ci/catalogs.py`).
- `src/OcuDocket/Api/Marks.cls` -- `Compared` L9, `Check(task, rows, context)` L18 (compares `value` through `ocudocket.marks.same`: plain decimals as numbers, other text exactly), `Expected(owners, context)` L69. Read only.
- `src/OcuDocket/Text/Formatter.cls` -- `ShareFigure` L51 (value "94.4"), `Percent` L62, `Number` L29, `Figure` L101. `src/OcuDocket/Text/Kpis.cls` -- `kpis.tile.counts` "({count} of {total})". `Text/Checks.cls` -- `checks.task.other-data`, `checks.mark.*`, `checks.view.loading`.
- `expected/supplied/2026-12-11/step-1-engine.json` L106-123 -- `on-time.sup-000N.delivered|on-time|share` (uid in lower case; `SC_Data.Supplier.uid` is upper case). The 2026-12-14 file has the same figures. Read only.
- `src/OcuDocket/Test/Api/KpiAreaTest.cls` -- the shared-state pattern: save, clear and restore `actionApplied` (L36-67); `TaskOf`, `Ascending`, `Marks` helpers; task-check tests L307-335. `src/OcuDocket/Test/BI/OnTimeRecomputeTest.cls` -- the setup pattern: install guard, steps "0 1", `Ops.Installer.RunDeclarations()`, a `Recompute` through `Flow.Gate.Send(..., .outcome, 120)`, steps put back. `src/OcuDocket/Test/BI/OnTimeTest.cls` `Suppliers()` L68, `Engine()` L89. `src/OcuDocket/Test/Api/Capture.cls` `Call(target, method)` L8.
- `ci/tier2/on-time.test.sh` -- fresh mode L62-79 (session checks, no build). Tier 2 mode L83-97 (5.1's `Declared()`, which builds the cube). The list checks follow: validate at L115, then the rows. It reads `expected_file` for the install's dataset and as-of date. Prints `on_time_fails=`.
- `ci/install-tier/on-time.sh` -- `on_time_stack <label> <name> <as-of> [up args]` L32-88: up, status, tier 2 fresh mode, `on-time.spec.ts`, down. The default stack is called at L91 and the Monday stack at L92. The header L1-13 documents the case. `bash "$stack" restore --name` is the reset (`ci/tier2/lots.test.sh` L415 pattern).
- `web/src/app/task-check/` -- `TaskCheckComponent` (`title`, `asks`, `heading` StringKeys and `load`). It reports `taskCheckLoaded(task)` with `checkSummary` on each load, and projects other content after the table. `kpiTaskCheck(api, task)`, `taskCheckRoute(route)`. `ocu-task-check-table` shows `expected`/`now` texts and the marks. `web/src/app/kpi/kpi-definition.component.ts` (`name` string, `definition` KpiDefinition, `stacked`). Read only.
- `web/src/app/lots/{area,routes,guide}.ts` -- the sibling shapes (Rule 2). `web/src/app/guide/events.ts` `taskCheckLoaded(task)`. `web/src/app/guide/steps.ts` -- `GuideFile`, `guideStepFault`, `stripSteps`, `taskSteps`. `web/src/app/shell/area.ts` `AreaInfo`. `web/tools/gen-areas.mjs` finds the folder (no unique-feature rule). `web/src/generated/strings.ts` holds every catalog key.
- `web/browser/on-time.spec.ts` -- 5.3's one test (session reads L33-49, sign-in, tile rows). `strings` from `ci/catalogs.py dump`. `web/browser/next-expiring.spec.ts` -- test 1 L82-97 (Next line, "Open it") and the run test L175-200 (finish pill and checks line). Both assume step 6 is current (DW-162). The guide-off test is at L238-245. `web/browser/guide.spec.ts` L254 (`present(seen)` slice [901, 902]) and `task-check.spec.ts` read `/v1/kpis/task-checks`, which now also holds task 1 (gallery harness, its own `GUIDE_STEPS`).
- `docs/readme/52-lots.md` -- the sibling part. `ci/readme.py` -- markers `<!-- expected: <dataset>/<as-of>/<owner>/<figure> -->` and `<!-- definition: <owner> <key> -->text<!-- /definition -->`. The owner must be a plug-in id or `step-<n>-engine`. Markers of a step that `release/steps` leaves off are SKIPped (`release/steps` is "0"). Any number of three or more significant digits equal to a loaded figure needs a marker. `ci/tests/readme.test.sh` -- temporary-root pattern (L36-80). `python/tests/test_readme_lots.py` -- sibling tier 1 test (dataset names through `dataset_cache`).
- `.github/workflows/ci.yml` `install-probes` `timeout-minutes: 50` (comment states its basis). `ci/tests/package-files.test.sh` L20, L276, L442 pin 50.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Ops/KpiDeclaration.cls` -- add `ClassMethod ExpectedOf(figures As %DynamicObject, key As %String) As %DynamicObject`: "" when `figures` is not an object or does not define `key`, else `..ExpectedFigureOf(figures.%Get(key) _ "")`. State in the class doc that a KPI whose row compares more than one figure overrides `CheckRows` and `ExpectedOf`.
- `src/OcuDocket/Api/Kpi.cls` -- in `TaskChecks`, when `compared`, set `expected` from `$ClassMethod(class, "ExpectedOf", figures, row.expectedKey)` when it gives an object (replaces L65-67). Update the class doc. No other change.
- `src/OcuDocket/Test/Api/KpiAreaTest.cls` -- (orchestrator ruling, 2026-12-05) add one test that pins the hook's default: for the fixture's declarations, which do not override `ExpectedOf` (tasks 901 and 902), every task-check row's `expected` (text and value), and its absence for a key the README figures lack, equals what the lookup that `TaskChecks` made before this story gives: `KpiDeclaration.ExpectedFigureOf(figures.%Get(row.expectedKey) _ "")` over the same README figures, or none. A mutation of the default (for example, `ExpectedOf` returning "" always) turns it red.
- `src/OcuDocket/Ops/OnTimeKpi.cls` -- `Parameter Task = 1`. Overrides:
  - `CheckRows(values, context)`: one row per member of `..Members(values)` and no KPI row. `checked` is the label. `now` is `..RowFigure(member.counts.share, member.counts.count, member.counts.total)`. `expectedKey` is `<ExpectedFigure>.<uid in lower case>`, with the uid from `UidOf(label)`, or "" when none.
  - `ExpectedOf(figures, key)`: "" unless `key` is set and `<key>.share`, `<key>.on-time` and `<key>.delivered` are all defined. Otherwise `..RowFigure(..ExpectedFigureOf(share), ..Plain(on-time), ..Plain(delivered))`.
  - `RowFigure(share, count, total) As %DynamicObject` (three Figures): text `<share.text> <Render("kpis.tile.counts", {count: count.text, total: total.text})>`, value `<count.value>|<total.value>|<share.value>`.
  - `UidOf(name) As %String`: embedded SQL `SELECT uid FROM SC_Data.Supplier WHERE name = :name`, or "".

  Update the doc comment: task check 1, one row per supplier comparing three figures, DW-173's keys.
- `src/OcuDocket/Text/OnTime.cls` -- add `ontime.task.title` "Task 1: Supplier performance KPI", `ontime.task.asks` "The contest asks for each supplier's on-time share, as a KPI over a cube that brings in purchase orders and supplier shipments.", `ontime.guide.label` "Supplier performance KPI" and `ontime.guide.next` "Check task 1: supplier performance KPI.". Update the class doc.
- `src/OcuDocket/Test/Api/OnTimeCheckTest.cls` -- NEW tier 2 class. `OnBeforeAllTests`: install guard; save the step list and `actionApplied`; set steps "0 1"; `Ops.Installer.RunDeclarations()`; send one `Recompute` through `Flow.Gate.Send` and assert `applied`. `OnAfterAllTests` puts both back; `OnBeforeOneTest` clears `actionApplied`. Tests:
  - (a) `Capture.Call("OcuDocket.Api.Kpi", "TaskChecks")` holds task 1, compared, with six rows in uid order. The names equal `OnTimeTest.Suppliers()`. `now` and `expected` texts and values equal those built from `OnTimeTest.Engine()` and `kpis.tile.counts`. Every mark is `matches`.
  - (b) `CheckRows` over a values object the test builds (no cube): six rows, no KPI row, keys `on-time.sup-000N`.
  - (c) The differs and changed rows: `CheckRows` with one count +1, `ExpectedOf` from the engine figures, then `Marks.Check(1, rows, context)` without and with `actionApplied`.
  - (d) `ExpectedOf` with a key missing, and an unknown name: "" or no key.
  - (e) A context with as-of 2026-12-14: `Marks.Check` gives `compared` 0, `notCompared`, and no `expected` or `mark`.

  Header comment: what it pins; the cube comes only from the production recompute.
- `ci/tier2/on-time.test.sh` -- in the fresh mode only, after the list checks:
  - `GET /v1/kpis/task-checks` as sam answers 200 and validates against `listKpiTaskChecks` (`ci/contract.py validate`), and holds task 1.
  - When the dataset is `supplied` and the as-of date is 2026-12-11: compared true and six rows in uid order. `checked` is the name, `expected.text` = `now.text` = `<share>% <kpis.tile.counts filled>` from the expected file, and each mark is `matches`.
  - Otherwise: compared false, `notCompared` not empty, and six rows whose `now.text` equals the file's, with no `expected` and no `mark`.

  Prints a PASS line naming task check 1. The tier 2 mode is unchanged. Update the header.
- `ci/install-tier/on-time.sh` -- `on_time_stack` takes a `reset` flag (the default stack only). After the browser spec, `bash "$stack" restore --name "$name"` must exit 0 (pass line with seconds). Then the tier 2 fresh mode and `on-time.spec.ts` run again with labels "after a reset", same pass rules. Update the header (a reset is not a build or a command).
- `web/src/app/on-time/area.ts`, `routes.ts`, `guide.ts` (new):
  - `area` = `{feature: 'kpis'}`.
  - `routes` = `[taskCheckRoute({path: 'supplier-kpi', loadComponent: ...OnTimeCheckComponent})]`.
  - `guide` = `{id: 'supplier-kpi', number: 5, label: 'ontime.guide.label', next: 'ontime.guide.next', event: taskCheckLoaded(1), opens: '/supplier-kpi', task: 1}`.
- `web/src/app/on-time/on-time-check.component.{ts,html}` (new) -- `<ocu-task-check title="ontime.task.title" asks="ontime.task.asks" heading="ontime.kpi.name" [load]="load">`. `load` returns `kpiTaskCheck(api, 1)` and sets `loaded` once it resolves. With `loaded`, the projected content after the table is `ocu-kpi-definition` (not stacked). Its name is the text of `ontime.kpi.name`, and its definition is `{counted, against, leftOut}` from the `ontime.kpi.*` strings.
- `web/src/app/on-time/on-time-check.spec.ts` (new, Vitest, stub `ShellApi`) -- covers:
  - The guide file passes `guideStepFault`, `stripSteps` and `taskSteps`.
  - The route is guide-only, and the area's feature is `kpis`.
  - The view's title, line, heading and loading line.
  - After a load: the rows and the definition after the table, with the catalog's three terms.
  - `Guide.report('task-check-loaded-1', {compared, matches})`.
  - A rejected load gives the failure notice and no definition.
- `web/browser/on-time.spec.ts` -- add tests (same skip rule; they change nothing on the stack):
  - (1) Home view: the way "Supplier performance KPI" under "The four tasks", and strip step 5 with its Next line. "Open it" opens `#/supplier-kpi`.
  - (2) The view: title, line and heading. Six rows equal the page's own `GET /v1/kpis/task-checks` answer and the expected file of the install's dataset and as-of date. At 2026-12-11 each row is "Matches the README". Otherwise: the other-data line, empty README cells, and no pill. The definition shows open after the rows with the catalog's name and three terms. Step 5 reads done.
  - (3) Guide off: the way, the strip and the view are gone, and the tile stays. No page problems.

  Update the header.
- `web/browser/next-expiring.spec.ts` -- DW-162 shared-surface fix. Test 1 and the run test first open `#/supplier-kpi` and wait for its check to load, so step 6 is current. Their assertions stay. Update the header.
- `web/browser/guide.spec.ts`, `web/browser/task-check.spec.ts` -- run them with task 1 in the answers. Change only what fails because task 1 is present (for example, filter `present` to the harness's tasks). State why in the header.
- `docs/readme/51-on-time.md` (new) -- `## Task 1: the supplier performance KPI`, one step (Design Notes, For the lead a), then a table of the six suppliers in uid order. The table's columns are Supplier, Delivered, On time and On-time share, and each figure has its `<!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-000N.<figure> -->` marker. Then the three definition terms, each `<!-- definition: step-1-engine ontime.kpi.<term> -->` with the catalog's text.
- `ci/tests/readme.test.sh` -- add one block. In a temporary root with the repository's parts, catalogs, `expected/` and python packages, and `release/steps` "0" and "1", `ci/readme.py check` passes and reads all 18 figures and 3 definitions of `51-on-time.md`. A copy with one changed figure, and one with a changed definition word, each FAIL naming the marker. Update the header.
- `python/tests/test_readme_on_time.py` (new, tier 1, sibling of `test_readme_lots.py`) -- `51-on-time.md` has six table rows in uid order. Each row's name is the dataset's supplier of the uid that its three markers name (`delivered`, `on-time`, `share`). The three definition markers name `ontime.kpi.counted|against|left-out`.
- `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh` -- raise `install-probes` `timeout-minutes` from 50 by the measured added `--on-time` time, at twice its local value (E-126), rounded up to the next 5. State the basis in the comment, and move the three pins (DW-121 rule).

**Rework (iteration 1, from the lead's fresh-environment check):**
- [x] [Smoke] `ci/tests/python-unit.test.sh` fails: `tests.test_reference_figures` `test_no_source_file_states_a_figure_of_the_expected_files` reports `src/OcuDocket/Test/Api/OnTimeCheckQaTest.cls:5: 63.70` -- the class doc comment states an expected figure (AD-21: only `expected/` states one). Reword the comment without any figure of the expected files (for example "a share written with a trailing zero"); change no test logic. Then `bash ci/tests/python-unit.test.sh` exits 0 and the class still passes on a throwaway stack.

**Acceptance Criteria:**
- AC1: Given the screen built with the `on-time` area, when a fresh step 1 stack serves it with the guide on, then the ways under "The four tasks" hold "Supplier performance KPI", and strip step 5 reads "Supplier performance KPI" with "Check task 1: supplier performance KPI.". "Open it" opens task check 1, and step 5 reads done once the check has loaded.
- AC2: Given task check 1 opens on the default-date fresh install, when it loads, then it reads "Task 1: Supplier performance KPI" and the contest line. It has six supplier rows, each comparing the delivered count, the on-time count and the share with the README's answer from `expected/`, each marked by the `Kpi` area's task check call. The definition shows open under the rows.
- AC3: Given the default-date fresh install, and the same install just after `ci/stack.sh restore`, when the browser test and the tier 2 API test read task check 1, then every row reads "Matches the README". On the Monday install (other data), the check shows the figures, the one other-data line and no mark.
- AC4 (DW-173, Integration): Given consumer `Api.Kpi.TaskChecks`, when it reads `OnTimeKpi` on a real stack, then each supplier row's `expected` comes from `on-time.<uid>.delivered|on-time|share` through `ExpectedOf`. One changed figure marks that row `differs`, or `changed` after an action. Tasks 901 and 902 keep their marks (`KpiAreaTest`, `ci/tier2/kpis.test.sh`), and a test pins that a declaration which does not override `ExpectedOf` gets exactly the task-check rows it got before this story (the hook's default; orchestrator ruling 2026-12-05).
- AC5: Given the guide hidden, when the home view shows, then task check 1, its way and step 5 are gone, and the on-time tile stays.
- AC6: Given `docs/readme/51-on-time.md`, when the release assembles the README and the README check runs with step 1 on, then the part gives one step, the six suppliers' counts and shares and the definition in the catalog's words. Its 18 figures equal `expected/`, and its 3 definitions equal the catalog.

### Review Findings

Code review 2026-12-05 (first review; tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 20 raw findings: 8 entries kept (medium 3, low 5; 7 patch, 1 defer), 12 rejected (appendix).

- [x] [Review][Patch] (medium; fix-risk low: test-only, run on a stack; in-story; clear) The aborted-call test's guide assertions cannot fail now that step 5 stands before step 6: the finish pill never shows while step 5 is undone, so a lots view that reported its event on an aborted call stays green. Assert that step 6 itself is not done [web/browser/next-expiring.spec.ts:242]
- [x] [Review][Patch] (medium; fix-risk low: test-only; in-story; clear; Rule 19 shared surface) The run test's checks line `n >= 1` no longer singles out task check 2: with step 5 done first, task check 1's match alone gives n = 1. Assert n and total exactly, from task check 1's own answer and the ways present [web/browser/next-expiring.spec.ts:224]
- [x] [Review][Patch] (medium; fix-risk low: deletes one line and restores the ruled wording; in-story; clear) The README part's line "The KPI's definition, in the product's three terms:" is public text outside the wording ruled at U-80, and it claims that the three terms are Supply Chain Orchestrator's, where they are OcuDocket's own definition (contract `KpiDefinition`, catalog `ontime.kpi.*`) [docs/readme/51-on-time.md:16]
- [x] [Review][Patch] (low; fix-risk low: the same request guard as `versionedLoad`, with a Vitest case; in-story; clear) `OnTimeCheckComponent.loaded` follows the load that settles last, not the latest: an overtaken load that fails after a newer one answered hides the definition beside a ready table (or shows it under the failure notice), against the view's own rule [web/src/app/on-time/on-time-check.component.ts:37]
- [x] [Review][Patch] (low; fix-risk low: comments only; in-story plus one comment in ci/install-tier/screen.sh; clear) The header of `next-expiring.spec.ts` says its two tests "apply the loaded declarations" but not that `KpiFixture.Declared` also builds the cubes and leaves both on the stack, and it carries a note about a later story's step 8; `ci/install-tier/screen.sh` still says the spec only sets the step list and puts it back [web/browser/next-expiring.spec.ts:19] [ci/install-tier/screen.sh:228]
- [x] [Review][Patch] (low; fix-risk low: comment only; in-story; clear) The default-hook test's doc states history ("before the hook existed") instead of the contract it pins [src/OcuDocket/Test/Api/KpiAreaTest.cls:336]
- [x] [Review][Patch] (low; fix-risk low: comment only; in-story; clear) `OnTimeCheckTest`'s class doc says the figures are built from `Test.BI.OnTimeTest.Suppliers and Engine`; the class reads its engine figures through its own `DefaultEngine` (the file of the default dataset and as-of date) [src/OcuDocket/Test/Api/OnTimeCheckTest.cls:3]
- [x] [Review][Defer] (low; fix-risk low; out-of-footprint: `contract/**` is contended; spec-bound value) Task 1's served `now.value` and `expected.value` are `<on-time>|<delivered>|<share>`, and the contract describes `Figure.value` only as "its raw value", so a client of `listKpiTaskChecks` (the MCP server is a named consumer) cannot learn the encoding from the contract. AD-15 is not contradicted: both values are raw, unformatted and never parsed by the screen [src/OcuDocket/Ops/OnTimeKpi.cls:70] — deferred: DW-240, wontfix-accepted (reopen_if a client reads TaskCheckRow.value as one number, or a contract story edits TaskCheckRow)

Patches applied (all seven); verification under `## Verification`, "Code review stage". Footprint extension: `ci/install-tier/screen.sh` (one comment line, not contended).

**Rejected**
- `low` (Auditor, Blind) `next-expiring.spec.ts` calls `KpiFixture.Declared`, which the Boundaries' "Nothing this story adds calls ..." covers. Judged sound: the file asserts no task 1 figure (`completeStepFive` waits for the first row only); it never runs on an `--on-time` stack (only on `o52`-shaped stacks and in `--screen`, where `kpi-tiles.spec.ts` has already run `KpiFixture.Load`, and so `Declared`, on the same stack); `Declared` is how every KPI browser spec gets definitions and cubes on a step 0 stack; the production path the Boundaries name (`Ops.Installer.RunDeclarations` plus a gate `Recompute`) applies every declaration type, settings and production items included, moves the state version and may queue a reconcile on a shared browser stack, none of it measured there. The fix is a different mechanism with unmeasured side effects, or an edit of the spec's Boundaries line (the lead's to rule). Its stale comments are patched above.
- `false` (Blind) "as the other KPI specs do" is inaccurate -- `KpiFixture.Load` calls `Declared`, and `KpiFixture.Unload` keeps what `Declared` leaves, so the other KPI specs also leave the definitions and built cubes on the stack.
- `low` (Blind) `declared()` builds twice, once in each of the two tests -- each test sets up the state it needs (Rule 19); the cost is seconds on a 120 s test timeout.
- `low` (Auditor) The `readme.test.sh` block copies only `51-on-time.md`, not every part -- the spec's two wordings conflict ("the repository's parts" and "all 18 figures"); the Auditor measured all six parts passing with step 1 on (24 figures, 3 definitions); the repository check reads every part with step 1's figures once `release/steps` holds 1.
- `low` (Auditor, Blind) The timeout comments in `ci.yml` and `package-files.test.sh` read as a derivation and the 17 s delta is near run-to-run noise -- the spec asks the comment to state its basis; any delta under about 2.5 minutes at twice its value still rounds to 55. The tier 2 job's 20-minute cap is `false` as a risk: its hosted run took 4.8 to 5.0 min (Story 3.5), and the two new classes add about a minute locally (inference).
- `false` (Edge) A JSON null README share makes `Formatter` refuse and the whole answer fail -- `ExpectedOf` runs only when the check compares, that is on `supplied/2026-12-11`, whose file holds all three figures of every supplier as non-null values.
- `false` (Edge) The default `ExpectedOf` with a null figure -- identical to the pre-story lookup, which the orchestrator's ruling requires; unreachable for the same reason.
- `maybe-false` (Edge) An expanded read with no supplier member gives a compared check with no row, which `checkSummary` counts as a match -- settled by whether the product's KPI read can answer an empty member list on a compared install; if real it is low (a transient guide line), and the spec rules "no KPI row".
- `low` (Edge, Blind) `UidOf` treats an SQL error (SQLCODE < 0) as an unknown name -- an embedded SELECT on a product table that every install holds; the fix adds a branch for a state no path reaches.
- `false` (Blind) The QA record contradicts itself on the guide-off browser mutant -- the QA line names the assertion that went red (`toHaveCount(0)` after the switch) for the planned plain-route mutant; AC5 has its demonstrated mutations; the later `goto` lines are falsifiable by construction (a route without the guard keeps `#/supplier-kpi`).
- `low` (Blind) The README part's prose (the long as-of date, the quoted screen words) is not tested -- the date is owner-fixed and the words are Fixed wording; the fix is a new test, not a correction.

Code review 2026-12-05 (rework re-review, iteration 1 of 3; tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; diff `4fb7f45..a635cc0`). Checklist: the `[Smoke]` item is fixed. The doc comment of `OnTimeCheckQaTest.cls` states no figure of the expected files, `bash ci/tests/python-unit.test.sh` exits 0 (343 tests), and only `///` lines changed. 9 raw findings: 2 entries kept (low 2; 2 patch, 0 defer), 3 rejected (appendix); no high, no medium.

- [x] [Review][Patch] (low; fix-risk low: comment only; in-story; clear) The rework's reflow moved the over-long comment line down one line instead of closing it: line 6 was 153 characters against 122 to 132 for its neighbors, while the rework pass's triage log records it as closed. Rewrapped lines 6 to 9 (now 123 to 132) [src/OcuDocket/Test/Api/OnTimeCheckQaTest.cls:6]
- [x] [Review][Patch] (low; fix-risk low: runs only; in-story; clear) The `[Smoke]` item's last clause ("the class still passes on a throwaway stack") had evidence only from a run before the final comment text, and no rework entry under `## Verification` said whether the tier 1 run came after it. Ran `python-unit.test.sh`, the static checks and the class on a throwaway stack on the final text; recorded under `## Verification` [src/OcuDocket/Test/Api/OnTimeCheckQaTest.cls:1]

**Rejected (rework re-review)**
- `low` (Blind) The rework pass's verdict line reads "low 2" over three listed low entries -- the fix is an edit of the spec's own triage history; no instrument reads that line (the cycle log and the ledger carry the counts).
- `low` (Blind) No `adr_verifications_complete` was logged for the rework although its only item is an AD-21 violation, and no stage before the fresh check ran `python-unit.test.sh` (AD-21's `test_reference_figures`) after QA added the class -- the log line is the lead's to write (this stage writes no cycle-log entry), and the AD-21 evidence on the final text is under `## Verification`. The upstream gap lies outside the rework range and is not high, and its fix would be in `.claude/commands/epic-cycle.md` (owner-only); relayed to the lead.
- `low` (Blind) The rework's `dev_complete` entry omits `loc_added`, `loc_removed`, `nfr_tripwires` and `adr_violations_surfaced` -- the lead's cycle-log entry (Story 4.4's `report_error` line is the precedent for correcting one); relayed to the lead.

## Spec Change Log

- 2026-12-05, lead: rework iteration 1 (trigger smoke: the fresh-environment check's tier 1 run found an expected figure in a QA test's doc comment). Scope: the one `[Smoke]` item under Tasks & Acceptance.

- 2026-12-05, lead (decide, after code review): `web/browser/next-expiring.spec.ts` calls `KpiFixture.Declared()` so that task check 1 answers and step 5 completes on the `--screen` stack, a step 0 install where `kpi-tiles.spec.ts` has already run the fixture. This narrows the Boundaries line "nothing this story adds calls `KpiFixture.Declared`" to the proof of this story's own criteria: every test that proves task check 1 (AC2, AC3: `on-time.test.sh` fresh mode, `on-time.spec.ts`, `OnTimeCheckTest`, `OnTimeCheckQaTest`) reads a cube only the production path built, and the AD-5 `rg` check covers exactly those files. `next-expiring.spec.ts` asserts no task 1 figure.

- 2026-12-05, lead (orchestrator ruling, decide, on "For the lead (b)"): option 1. Add the backward-compatible hook `KpiDeclaration.ExpectedOf(figures, key)`, whose default gives exactly today's result, and have `Api.Kpi.TaskChecks` call it in place of the inline lookup; `OnTimeKpi` overrides `CheckRows` and `ExpectedOf`. Epic 4, the seam's owner, has merged; Story 3.2 is the precedent. Pin the default with a test comparing an unchanged declaration's task-check rows to today's (Tasks: `KpiAreaTest`; AC4). `Api/Kpi.cls` and `Ops/KpiDeclaration.cls` are footprint extensions. Epic 8's Story 8.4 will use this hook (the orchestrator tells Epic 8). Item (a), the README prose, is ruled by the lead: keep the proposed wording (veto U-80).

## Review Triage Log

### 2026-12-05 -- Review pass
- verdicts: 25 findings -- high 0, medium 4, low 16, false 4, maybe-false 1
- findings:
  - `low` `reject` (Blind) The timeout is rounded twice (50 to 55) -- the spec fixes the rule: the measured added `--on-time` time at twice its local value (34 s), added to the 50 and rounded up to the next 5.
  - `low` `reject` (Blind) `--screen` cost not re-measured -- the spec ties the timeout to `--on-time`; `--screen` passed its run (190 s) with 3 browser specs; no harm shown.
  - `low` `reject` (Blind) The counts are built without a thousands separator in the tier 2 and browser checks -- the supplied dataset's counts are all under 1,000; a fix adds a formatter to two checks for a case no dataset reaches.
  - `low` `reject` (Blind) Supplier-to-README mapping is by name -- `SC_Data.Supplier` holds six distinct names; the unknown-name case is pinned (d); duplicate names are not reachable in the datasets.
  - `medium` `patch` (Blind, Edge, Verification Gap, one group) The guide-off test's last `goto` is a hash-only change and `toHaveCount(0)` passes at once -- verified: fixed in `web/browser/on-time.spec.ts` by waiting for the redirect (`toHaveURL(/#\/$/)`, `ocu-home` present) before the count; the clean `--on-time` run passed.
  - `low` `reject` (Blind) `TestARowWhoseShareDiffersAlsoDiffers` changes the delivered count -- cosmetic name; its messages say what it changes.
  - `false` `reject` (Blind) `ExpectedOf` returns "" under a `%DynamicObject` type -- the spec defines it so ("" when there is no answer) and both callers guard with `$IsObject`.
  - `low` `reject` (Blind) The reset pass only re-reads -- the spec's reset case is a restore and the same checks; the new count guard (below) pins that the reset ran.
  - `maybe-false` `reject` (Edge) A supplier missing from the on-time read gives fewer rows -- `Members` is Epic 4's; six rows measured on both datasets; at most low if real.
  - `low` `reject` (Edge) `UidOf` takes the first of two same-named suppliers -- not reachable in the datasets (see above).
  - `medium` `patch` (Edge) Same group as the guide-off finding above.
  - `low` `reject` (Edge) `completeStepFive` waits for the first `.check` row, so a failed load shows a timeout -- the message is less direct; the tests are green; no behavior is wrong.
  - `false` `reject` (Edge) One failing `ExpectedOf` aborts the whole task-check answer -- the ruled rule (U-78, retro A-5): the whole answer fails.
  - `low` `reject` (Edge) The `+task` change goes beyond "no other change" -- the change is required (a string task failed the contract once task 1 sat beside 901 and 902), is pinned by `KpiAreaTest`, and its only fix is to edit the spec's wording (rejected).
  - `low` `reject` (Edge) `text()` uses `str()` for the counts -- same as the thousands-separator finding.
  - `medium` `patch` (Verification Gap) The reset and Monday paths have no demonstrated mutation, and skipping the reset left the case green -- verified: added `on_time_resets` and a case check that the reset ran once (FAIL otherwise); ran three mutants (reset flag 0, Monday compared, pill expectation) and each went red; lines recorded above.
  - `medium` `patch` (Verification Gap) The guide-off assertion can pass before navigation -- same group as the guide-off finding above.
  - `false` `reject` (Verification Gap) `rowsSeen > 0` in the default-hook test cannot fail -- the recorded mutation (`ExpectedOf` returning "" always) turns the test red.
  - `false` `reject` (Verification Gap) `test_readme_on_time.py` zip is vacuous when `suppliers()` is short -- the first test compares the full name lists, so a short list fails.
  - `low` `reject` (Verification Gap) The README test reads the dataset cache -- the same as its sibling `test_readme_lots.py`; it fails loudly and names the fill command.
  - `low` `reject` (Verification Gap) Matrix rows (d) and the timeout have no own mutation line -- Rule 19 asks one per AC, and each AC has a line; `package-files.test.sh` carries its own `cut_timeout` mutant.
  - `low` `reject` (Verification Gap) `OnTimeCheckTest` setup returns OK if the recompute is not applied -- the assertion fails and the tests fail with it; no wrong green.
  - `low` `reject` (Verification Gap) `canMatch` is counted, not identified -- the `routes.ts` plain-route mutant is red on the `data` assertion; naming the guard adds a dependency on the guard's identity.
  - `low` `reject` (Intent) `next-expiring.spec.ts` calls `KpiFixture.Declared` while "nothing this story adds" may call it -- decided in-stage (Design Notes): the call is in a spec of task 2, not in a test of task 1's figures or in the `--on-time` case, whose `rg` check stays at one line.
  - `low` `reject` (Intent) Surfaces beyond the text (`+task`, `OnTimeTest`'s `Task` assertion, the timeout) -- each is required by the change and recorded in Design Notes; the timeout is the spec's own task.

### 2026-12-05 -- Review pass (rework iteration 1, follow-up pass)
- verdicts: 3 findings -- high 0, medium 0, low 2, false 0, maybe-false 0 (one finding is a duplicate across two layers)
- findings:
  - `low` `patch` (Blind) The reworded comment line was about 170 characters against about 125 for its neighbors -- reflowed the sentence over two lines (comment only).
  - `low` `patch` (Verification gap) The same over-long line, style only -- closed by the same reflow.
  - `low` `reject` (Blind) "a share written with a trailing zero" is vaguer than the old example, and the sentence says "a different shape" -- the sentence says "for example", the example is exactly what `TestAReadmeFigureWithAnotherShapeOfTheSameNumberStillMatches` appends, and the spec item asks for this wording; no harm shown.
  - Edge Case Hunter: no findings. Intent Alignment Auditor: descriptive report, no findings (it notes the class run on a throwaway stack is evidence outside the diff; see Verification below).

## Design Notes

**Architecture decisions.**
- AD-2: the area folder holds routes and guide files, the README part is a file, and the catalog is the task's own.
- AD-4: one mark class, and the share is worked from two raw KPIs.
- AD-5: no build call; the cube comes from the recompute.
- AD-12: a reset restores the saved copy, which holds the built cube (measured).
- AD-14: the contract is unchanged.
- AD-15: every word comes from the catalog, and the screen formats nothing.
- AD-18: the screen is built outside the instance and served by it.
- AD-21: expected figures come only from `expected/`, the comparison runs only on the supplied default, and the definition lives in the catalog.
- AD-22: tier 1, tier 2, browser on the production build, and the install tier.
- AD-23: the step list is configured at install, and there is an owning-story question for Epic 4's seam (For the lead b).

Conventions: "Expected answers", "KPI read path", "Shares from raw KPIs" and "KPI grid places" (unchanged). No AC contradicts an AD.

**Integration ACs and linkage (Rules 1, 2).** AC4 and the matrix's last row are the integration ACs, both on real stacks.
- Consumes:
  - Story 5.1: `OnTimeKpi`, `Text.OnTime`, `OnTimeTest` helpers, and the engine files.
  - Story 5.3: the `--on-time` case, `on-time.test.sh`'s fresh mode and `on-time.spec.ts`.
  - Epic 4: `Api.Kpi`, `Marks`, `KpiDeclaration`, `TaskCheckComponent`, `kpiTaskCheck`, `taskCheckRoute`, `checkSummary`, `Guide` and `ocu-kpi-definition`.
  - Story 5.0: `guideStepFault` and `guide-files.spec.ts`.
  - Story 6.2: the sibling area shapes.
- Consumed-by:
  - Story 8.4 (task check 4): it uses the `ExpectedOf` hook's default or overrides it, and owns DW-162's step 8 half.
  - The guide's finish count (`checksLine`).
  - The MCP server may call `listKpiTaskChecks`.
- Extend, don't copy:
  - `OnTimeKpi` overrides two methods and reuses `Members`, `ShareOf`, `Plain` and `ExpectedFigureOf`.
  - The view composes `TaskCheckComponent` and `ocu-kpi-definition`. Unlike task 2's view, task 1 loads on open and reports `taskCheckLoaded`, which is what the component does.
  - The tests reuse `OnTimeTest`, `KpiAreaTest`'s state pattern, `on-time.test.sh`, `on-time.sh` and `on-time.spec.ts`. The README tests follow `readme.test.sh` and `test_readme_lots.py`.

**Measured on throwaway stack `p52` (`--env OCUDOCKET_STEPS=1`, 65 s up, taken down).** Fresh install: 1,777 facts. `afterInstall` passed. `/v1/kpis/task-checks` answers `[]`, since no declaration has a task yet. `ci/stack.sh restore`: 11.7 s, and afterwards 1,777 facts, steps "0 1", `actionApplied` 0. `/v1/kpis` gives the six rows. So a reset keeps the built cube with no recompute.

**Decided in-stage.**
- *One row per supplier, three figures in one value.* The mockup (`key-task-checks.html` section 1) and the AC show six rows of "94.4% (287 of 304)" with one mark each. The contract row has one `now`, one `expected` and one `mark`. So the raw value is `<on-time>|<delivered>|<share>`, and `marks.same` compares it as text. Both sides come from `RowFigure`, so the format cannot drift. There is no KPI total row: the mockup has none, and the tile's top figure is not task 1's answer.
- *A new hook, not only a `CheckRows` override (DW-173).* `TaskChecks` passes one raw README value per row to `ExpectedFigureOf`. A three-figure row cannot be built from it, and an 18-row check would contradict the AC and the mockup. `ExpectedOf(figures, key)` with Epic 4's behaviour as its default is the smallest widening, and DW-173 closes through it.
- *The uid comes from `SC_Data.Supplier` by name.* The expanded read gives labels only (`Product.Kpis.Entries`), and AD-1 allows a product table read by SQL in any layer.
- *The definition comes from the generated strings, not from `GET /v1/kpis`.* This is the same catalog the tile's definition and the README check use. It needs no second call, and task check 1 does not depend on the whole KPI list, which fails as a whole (retro A-5, kept at U-78).
- *The area is `web/src/app/on-time/`, with feature `kpis`, route and step id `supplier-kpi`, and a definition shown once the first load has answered.*
- *Where the proofs run.* The production-build browser test and the fresh, after-reset and other-data HTTP checks run in the `--on-time` case. Its stacks are fresh step 1 installs whose cube only the install built. CI's tier 2 stack is a step 0 install, so `OnTimeCheckTest` gets its cube from a `Recompute` through the gate. That is the production path, as in `OnTimeRecomputeTest`, not a test build. `on-time.test.sh`'s tier 2 mode builds the cube through 5.1's `Declared()`, so it does not read task check 1.
- *Retro A-6.* The new tests in `on-time.spec.ts` run on the production build served by the instance, with task number 1. A-6's stand-ins to drop are those for the lots and humidity checks. Lots went in 6.2, and humidity's is Epic 7's. The gallery harness's test tasks 901 and 902 prove Epic 4's seam with their own `GUIDE_STEPS` and stay.
- *DW-162* belongs to Story 8.4, but this story's step 5 turns `next-expiring.spec.ts` test 1 and the run test red here. Rule 19 makes the shared-surface fix part of this story: complete step 5 first. The lead appends an occurrence for 5.2.
- *F-5 / retro A-5* is not met as a new question. Setting `Task 1` makes `/v1/kpis/task-checks` read through `Gather`, under the rule kept at U-78. The only failing path is a missing definition after a run-time step switch, which every reader closes with `RunDeclarations` or `Declared()`. 5.1 and 5.3 measured it.
- *The `install-probes` timeout* follows the measurement (55: `--on-time` measured 152 s locally against the 135 s of Story 5.3, so 17 s were added; twice that is 34 s, and 50 plus it rounds up to 55).
- *`Api.Kpi.TaskChecks` passes `+task` to `Marks.Check`.* With task 1 beside tasks 901 and 902, the task numbers that come back from the subscript loop were written to JSON as strings, and `ci/tier2/kpis.test.sh` failed the contract's `integer` type for every task. The numeric form restores the contract's type. `KpiAreaTest` `TestTheTaskChecksHoldTheTasksInOrderWithTheirMarks` pins that every served task is a number. This is the one change to Epic 4's `Api/Kpi.cls` beyond the `ExpectedOf` call and the class doc.
- *`Test/BI/OnTimeTest` asserts that the KPI is the KPI of task 1* (it asserted that the KPI names no task, which this story ends). The class is Story 5.1's test, outside `src/OcuDocket/BI/`.
- *The README test block reads a copy that holds only `51-on-time.md`* (with the repository's `expected/`, catalogs and plug-ins, `release/steps` "0" and "1"), so that the count is the part's own 18 figures and 3 definitions.
- *`next-expiring.spec.ts` applies the loaded declarations first* (`KpiFixture.Declared` through `ci/stack.sh session`, in test 1 and the run test), as the other KPI specs do, so that task check 1 answers on a stack whose install ran no step 1 work. The `rg` check does not name this file.
- *`guide.spec.ts` and `task-check.spec.ts` are unchanged.* They pass with task 1 in the answers (their harness reads only its own tasks), so nothing in them failed because of task 1.
- *The `--on-time` case's pass line for the browser spec* now names task check 1 as well as the tile.
- *The fresh mode's task check 1 block* prints its own PASS lines (the contract check, the six rows and, on other data, the other-data line and the six now texts); the case's count of checks per stack is 29.

**Ledger.** Inbox: none. DW-173 is addressed by the `OnTimeKpi`, `KpiDeclaration` and `Api.Kpi` tasks and AC4. DW-171 is not touched.

**Footprint extensions (none contended):**
- Server: `src/OcuDocket/Ops/OnTimeKpi.cls`, `Ops/KpiDeclaration.cls`, `Api/Kpi.cls` (both by orchestrator ruling, 2026-12-05), `Text/OnTime.cls`, `Test/Api/OnTimeCheckTest.cls`, `Test/Api/KpiAreaTest.cls`.
- Shell: `ci/tier2/on-time.test.sh`, `ci/install-tier/on-time.sh`, `ci/tests/readme.test.sh`, `ci/tests/package-files.test.sh`, `.github/workflows/ci.yml`.
- Web: `web/src/app/on-time/**`, `web/browser/on-time.spec.ts`, `next-expiring.spec.ts`, and, only if red, `guide.spec.ts` and `task-check.spec.ts`.
- README: `docs/readme/51-on-time.md`, `python/tests/test_readme_on_time.py`.
- Also: `src/OcuDocket/Test/BI/OnTimeTest.cls` (Story 5.1's test asserted that `OnTimeKpi` names no task; it now asserts task 1).

**For the lead.** Ruled 2026-12-05: (a) keep the proposed wording (lead, veto U-80); (b) option 1, the hook, by the orchestrator (decide), with a test pinning its default (Spec Change Log).
- (a) Veto: public text not worded by UX or PRD (U-55's kind). This is the README part's prose around the Fixed strings and figures. Proposed wording, built from PRD FR-24 and UJ-3:
  - The heading: "## Task 1: the supplier performance KPI".
  - The step: "Each supplier's on-time share is a KPI of the product's KPI framework over OcuDocket's own cube, which brings in purchase orders and supplier shipments. With the guide on, open "Supplier performance KPI" under "The four tasks" on the home view: task check 1 sets each supplier's figures beside the ones below."
  - The lead-in: "For the supplied dataset as of Friday, December 11, 2026:".
  - The column heads: Supplier, Delivered, On time, On-time share.
  - The definition labels: the catalog's `kpis.definition.*`.

  A reversal rewords only that file.
- (b) Decide or escalate (AD-23 "only its owner edits it"): this story widens Epic 4's merged seam (`Api.Kpi.TaskChecks` and `KpiDeclaration.ExpectedOf`). The default is unchanged, so Epic 8's task 4 is unaffected. No smaller path exists (Decided in-stage). The alternative is a contract-style story of Epic 4's owner first.

## Verification

Run every command from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-5`, with `TMPDIR` set to the session scratchpad. Each command runs in its own foreground call with `timeout: 600000`. A call that the harness moves to the background is waited for, never started twice. Slot B (`ocudocket-slot-b`, namespace `SC`, after `iris_server_info` reports 2026.1 on port 1961) is for load and compile only. Runtime checks run on throwaway stacks that this session starts and takes down: `o52` (no `--env`, the shape of CI's tier 2) and the install tier's own stacks. No temporary folder or index file is deleted (Rule 22). The browser account is `sam`; the password is never printed.

Shared surfaces:
- `GET /v1/kpis/task-checks`, which now also holds task 1: `KpiAreaTest`, `ci/tier2/kpis.test.sh`, `step-one.test.sh`, `task-check.spec.ts`, `guide.spec.ts`.
- The generated `guideSteps` and `areaRoutes`, which gain step 5: `next-expiring.spec.ts` (DW-162), `kpi-tiles.spec.ts`, `guide.spec.ts`, `guide-files.spec.ts`.
- The `ontime.*` catalog keys (`ci/catalogs.py`, generated strings).
- The README parts (`readme.test.sh`, `release-tree.test.sh`).
- The `--on-time` case's checks and the `install-probes` timeout (`package-files.test.sh`).
- The default of the expected hook (`KpiAreaTest`).

Every test added or changed passes on a fresh environment, in either order.

**Commands:**
- (loop) `python3 -I ci/layers.py check && python3 -I ci/clock.py check && python3 -I ci/catalogs.py check && python3 -I ci/steps.py check && python3 -I ci/readme.py check && bash ci/static-checks.sh` -- expected: green.
- (loop) `cd web && npm test > "$TMPDIR/web-unit.log" 2>&1; echo rc=$?`, then `cd web && npm run lint` -- expected: rc=0. `on-time-check.spec.ts`, `guide-files.spec.ts` and `guide.spec.ts` run all their tests.
- (loop) `bash ci/tests/readme.test.sh`, then `cd python && PYTHONDONTWRITEBYTECODE=1 python3.12 -I -B -m unittest discover -s tests -t . -p 'test_readme_on_time.py'`, then `bash ci/tests/kpi-one-reader.test.sh`, one call each -- expected: green.
- (loop) Slot B: `iris_doc_load` and `iris_doc_compile` of `OcuDocket.Ops.KpiDeclaration`, `OcuDocket.Ops.OnTimeKpi`, `OcuDocket.Api.Kpi`, `OcuDocket.Text.OnTime` and `OcuDocket.Test.Api.OnTimeCheckTest` -- expected: clean.
- (loop) `bash ci/stack.sh up --name o52 > "$TMPDIR/o52.log" 2>&1; echo rc=$?` (after a change, `bash ci/stack.sh reload --name o52`) -- expected: rc=0.
- (loop) Run one class per call, in this order: `OcuDocket.Test.Api.OnTimeCheckTest`, `OcuDocket.Test.Api.KpiAreaTest`, `OcuDocket.Test.BI.OnTimeTest`, `OcuDocket.Test.Api.StepOneAreasTest`. Each call: `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")\n' | bash ci/stack.sh session --name o52 SC` -- expected: all pass, and the count equals the class's `Test` methods.
- (loop) `eval "$(bash ci/stack.sh info --name o52 | grep -E '^url=')"; OCD_TIER_STACK=o52 OCD_TIER_URL="$url" OCD_TIER_ROOT="$PWD" bash ci/tier2/kpis.test.sh` -- expected: 0 failures. Then the same for `on-time.test.sh` and `step-one.test.sh`, one call each.
- (loop) Get `port` from `ci/stack.sh info --name o52`. Then run `cd web && OCD_SCREEN_STACK=o52 OCD_SCREEN_URL="http://127.0.0.1:$port/ocudocket/" OCD_SCREEN_USER=sam OCD_SCREEN_PASSWORD=ocudocket node_modules/.bin/playwright test browser/next-expiring.spec.ts > "$TMPDIR/o52-ne.log" 2>&1; echo rc=$?` -- expected: rc=0, none skipped. Then the same with `kpi-tiles.spec.ts`, and, after `npm run gallery`, with `guide.spec.ts` and `task-check.spec.ts`, one call each.
- (loop) `bash ci/stack.sh down --name o52` -- expected: `ci/stack.sh ls` no longer lists it.
- (loop) Build a release tree of the working tree: `export GIT_INDEX_FILE="$TMPDIR/ocd52-<n>.idx"; git read-tree HEAD && git add -A && T=$(git write-tree); unset GIT_INDEX_FILE; bash ci/release-tree.sh "$TMPDIR/rt52-<n>" --ref "$T" > "$TMPDIR/rt52-<n>.log" 2>&1; echo rc=$?` -- expected: rc=0, `git status --short` unchanged, and the tree's `README.md` holds the task 1 part.
- (loop) `time bash ci/install-tier.sh --tree "$TMPDIR/rt52-<n>" --on-time > "$TMPDIR/it-on-time.log" 2>&1; echo rc=$?` -- expected: rc=0 and no FAIL line. The default stack's fresh and after-reset runs and the Monday run of `on-time.test.sh` and `on-time.spec.ts` pass with none skipped. The elapsed time sets the timeout.
- (loop) `rg -n 'Cubes\)\.Build|BuildOwnCubes|BuildCubes|Declared\(|KpiFixture\)\.Load' src/OcuDocket/Test/Api/OnTimeCheckTest.cls src/OcuDocket/Ops/OnTimeKpi.cls ci/tier2/on-time.test.sh ci/install-tier/on-time.sh web/browser/on-time.spec.ts web/src/app/on-time; echo rc=$?` -- expected: exactly one line, `on-time.test.sh`'s tier 2 mode `Declared()`.
- (loop) `bash ci/tests/package-files.test.sh`, then `bash ci/tests/install-tier-cli.test.sh` -- expected: green.
- (once) The four classes in reverse order on a fresh `o52`, then down -- expected: green (Rule 19).
- (once) `bash ci/install-tier.sh --tree "$TMPDIR/rt52-<n>" --screen > "$TMPDIR/it-screen.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (once) `bash ci/tests/web.test.sh`, `bash ci/tests/python-unit.test.sh`, then the other `ci/tests/*.test.sh` in two halves, one call each -- expected: green.

**Planned mutations (Rule 19).**
- AC1: `guide.ts` `number: 7` -> `on-time.spec.ts` (1) red (step 5 absent). `event: taskCheckLoaded(2)` -> `on-time-check.spec.ts` and `on-time.spec.ts` "step 5 reads done" red.
- AC2: the projected definition removed -> `on-time-check.spec.ts` and `on-time.spec.ts` (2) red. `RowFigure` text without the counts -> `OnTimeCheckTest` (a) and `on-time.test.sh` task-check block red.
- AC3: `ExpectedOf` override removed (default keys) -> no `expected`, rows `differs` -> `on-time.test.sh` fresh mode and `on-time.spec.ts` red on the default stack. The restore skipped in `on-time.sh` -> the "after a reset" pass line missing (case red).
- AC4: `RowFigure` value without the share -> `OnTimeCheckTest` (c) still red on a changed share. `Api.Kpi` back to `ExpectedFigureOf` inline -> `OnTimeCheckTest` (a) red, and `KpiAreaTest` stays green.
- AC5: `routes.ts` with a plain route in place of `taskCheckRoute` -> `on-time-check.spec.ts` guide-only test and `on-time.spec.ts` (3) red.
- AC6: one figure in `51-on-time.md` changed -> `readme.test.sh` block red. Two rows swapped -> `test_readme_on_time.py` red.

**Mutations run (Rule 19).** Each was applied, observed red, and reverted by copying the saved file back (byte-identical, checked with `cmp`).
- mutation: `guide.ts` `number: 7` -> `on-time-check.spec.ts` "is step 5 of task 1" red.
- mutation: `guide.ts` `event: taskCheckLoaded(2)` -> `on-time-check.spec.ts` "is step 5 of task 1" red.
- mutation: `routes.ts` with a plain route in place of `taskCheckRoute` -> `on-time-check.spec.ts` "routes the way to task check 1 only while the guide is on" red.
- mutation: the projected `ocu-kpi-definition` removed from the view -> four `on-time-check.spec.ts` tests red (the definition after the rows, with the other-data line, after "Try again", and taken away after a failed reload).
- mutation: `KpiDeclaration.ExpectedOf` returns "" always -> `KpiAreaTest:TestTheDefaultOfTheExpectedHookIsTheLookupOfTheTaskCheck` red (and `TestADifferingRowIsChangedOnceAnActionHasBeenApplied`).
- mutation: `Api.Kpi.TaskChecks` back to the inline `ExpectedFigureOf` lookup -> `OnTimeCheckTest:TestTheKpiAreaServesTaskOneComparedWithOneRowForEachSupplier` red, and `KpiAreaTest` stays green (all 19 pass).
- mutation: `Marks.Check(+task, ...)` back to `Marks.Check(task, ...)` -> `KpiAreaTest:TestTheTaskChecksHoldTheTasksInOrderWithTheirMarks` red ("every task is a number").
- mutation: `OnTimeKpi.RowFigure` text without the counts -> `OnTimeCheckTest:TestCheckRowsGivesOneRowForEachSupplierAndNoRowForTheKpi` (and test (a)) red.
- mutation: the `OnTimeKpi.ExpectedOf` override renamed away (default keys) -> `OnTimeCheckTest` (a), (c) red.
- mutation: two rows of `51-on-time.md` swapped -> `test_readme_on_time.py` red (3 failures).
- mutation: one figure and one word of a definition of `51-on-time.md` changed -> the `readme.test.sh` block red (the block's own mutants, which FAIL naming the marker).
- mutation: the default stack's call in `ci/install-tier/on-time.sh` with the reset flag 1 -> 0 -> the case's "the default stack was reset and checked again 0 times, not once" FAIL (rc 1).
- mutation: `ci/tier2/on-time.test.sh` task check 1 block with `compares = True` (the Monday stack compared) -> the Monday stack's fresh mode FAILs ("task check 1 compared False ...", six rows without `expected`/`mark`).
- mutation: `web/browser/on-time.spec.ts` test 3 with the pill expectation `matches` -> `differs` -> `on-time.spec.ts` on the default stack fails ("did not run, was skipped or failed"). The three mutants ran together in one `--on-time` run (default 137 s) with the working tree's `ci/` and `web/browser/`, and each file was copied back from its saved copy (`cmp` identical, `git status --short` and `git diff --stat` unchanged).
- Not run: the browser-side mutants of the guide-off assertion (`routes.ts` with a plain route -> `on-time.spec.ts` test 4 red) and of tests 1 and 2: each needs the production web build rebuilt in a release tree. `on-time-check.spec.ts` pins the same files (the `routes.ts` mutant above).
- Not run: "`RowFigure` value without the share -> `OnTimeCheckTest` (c) still red" (planned above). A changed on-time or delivered count changes the value whether or not the share is in it, so that mutant stays green on (c); `RowFigure`'s value is pinned in full by (a) and (b), which compare `<on-time>|<delivered>|<share>`. Not run on the browser or the install tier: the `on-time.sh` restore skipped, and the browser-side mutants of `on-time.spec.ts` (they need a fresh `--on-time` install each; the vitest mutants above cover the same files).

**QA stage (2026-12-05).**
- Tests added (QA): `src/OcuDocket/Test/Api/OnTimeCheckQaTest.cls` (tier 2, 6 tests: the README side of task check 1, each of the README's three figures changed in turn, `changed` after an action, and a figure of another spelling). It sets the step list "0 1", runs the declarations, builds no cube, and puts the step list and `actionApplied` back.
- mutation: `OnTimeKpi.ExpectedOf` takes the share from the README's two counts and ignores the README's `.share` figure -> `OnTimeCheckQaTest:TestAChangedReadmeShareDiffersForThatSupplierOnly` and `TestAReadmeRowThatDiffersIsChangedOnceAnActionHasBeenApplied` red; `OnTimeCheckTest` (all 7) stayed green, so this closes a gap of the implement stage's tests (the README's share was never moved on its own). (QA)
- mutation: `KpiDeclaration.ExpectedOf` returns "" always -> `KpiAreaTest:TestTheDefaultOfTheExpectedHookIsTheLookupOfTheTaskCheck` red on every row of tasks 901 and 902 (hook and route), and `TestTheTaskChecksHoldTheTasksInOrderWithTheirMarks` and `TestADifferingRowIsChangedOnceAnActionHasBeenApplied` red too; `OnTimeCheckTest` stays green because `OnTimeKpi` overrides the hook. Re-observed on stack `o52q`. (QA)
- mutation (closes the gap "Not run" above, one `--on-time` run on a release tree of the working tree with three web mutants, each in its own file): `routes.ts` with a plain route in place of `taskCheckRoute`, `guide.ts` with `next: 'ontime.guide.label'`, and the projected `ocu-kpi-definition` removed -> on the default stack, after the reset and on the Monday stack, `web/browser/on-time.spec.ts` ran 3 failed and 1 passed each time: the guide-off test (`toHaveCount(0)` of `ocu-on-time-check` after the switch: 1 found) red for the plain route, the Home view test (the strip's Next line, by design the `next` key) and the task check 1 view test (the definition, by design the missing one) red as well, each file's mutant touching only its own test's assertion; the install tier's log keeps the error text of the last failure only (the guide-off one, `Expected: 0, Received: 1`), so the first two are attributed by design, not by message; the tile test stayed green. The case failed (rc 1) as it should. The three files were copied back (`cmp` identical), `git status --short` shows only the QA files. (QA)
- Observed green on `o52q` after the mutants were reverted: `OnTimeCheckTest` 7, `OnTimeCheckQaTest` 6, `KpiAreaTest` 19, `OnTimeTest` 10; `bash ci/static-checks.sh` rc 0. Stack `o52q` was taken down.

**Code review stage (2026-12-05).** Each mutant was applied from a saved copy in the session scratchpad and copied back (`cmp` identical; `git status --short` and `git diff --stat` unchanged).
- mutation: `OnTimeCheckComponent.load` without its request guard (`loaded` set by every load that settles) -> `on-time-check.spec.ts` "keeps the definition beside the table when a load that a later one overtook fails after it" red (1 failed, 391 passed). (CR)
- mutation: the lots view reports `taskTwoAnswered` with `matches: false` after a run, and also on an aborted call (served build, `ci/stack.sh reload` of stack `o52r`) -> `next-expiring.spec.ts` the run test red on the exact checks line (n 1, not 2) and the aborted-call test red on step 6's `done` class; the aborted-call test's finish-pill assertion stayed green under it (the gap the patch closes). (CR)
- Green after the patches: `npm test` 392 and `npm run lint` rc 0; `ci/tests/readme.test.sh`, `test_readme_on_time.py` (5), the static checks, `package-files.test.sh` and `install-tier-cli.test.sh` rc 0; `next-expiring.spec.ts` 8 passed, none skipped, on stack `o52r` (a step 0 install of the working tree, up in 61 s, taken down); `ci/install-tier.sh --tree <release tree of the working tree> --on-time` rc 0, 17 PASS, 0 FAIL, `on_time_seconds=152` (fresh, after a reset and Monday). (CR)

**Code review stage, rework re-review (2026-12-05).** On the final comment text (after the rewrap under Review Findings): `bash ci/tests/python-unit.test.sh` rc 0, 343 tests, `test_no_source_file_states_a_figure_of_the_expected_files` among them (AD-21's check, seen red on the old comment by the lead's fresh check; also rc 0 on `a635cc0` before the rewrap); `bash ci/static-checks.sh` rc 0; `OcuDocket.Test.Api.OnTimeCheckQaTest` 6 of 6 passed (the class has 6 `Test` methods) on throwaway stack `o52cr` (`ci/stack.sh up` of the working tree, then `ci/stack.sh down`; `ci/stack.sh ls` no longer lists it). No test logic changed, so no `mutation:` line is due. (CR)

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Task check 1 is served and shown. `OnTimeKpi` takes `Task 1` and gives one row per supplier whose raw value holds the delivered count, the on-time count and the share. The new hook `KpiDeclaration.ExpectedOf(figures, key)` defaults to Epic 4's lookup and `Api.Kpi.TaskChecks` calls it. A new web area `web/src/app/on-time/` holds guide step 5, the route and the view (`ocu-task-check` plus the open KPI definition). `docs/readme/51-on-time.md` gives the step, the six suppliers' 18 figures and the 3 definition terms behind the README check's markers. The `--on-time` case reads task check 1 on the default install, again after `ci/stack.sh restore`, and on the Monday install; `install-probes` goes from 50 to 55 minutes (`--on-time` measured 152 s against 135 s).

**Files changed.**
- `src/OcuDocket/Ops/KpiDeclaration.cls`, `Api/Kpi.cls`: the `ExpectedOf` hook and its call; `Marks.Check(+task, ...)` so every served task is a number.
- `src/OcuDocket/Ops/OnTimeKpi.cls`, `Text/OnTime.cls`: `Task`, `CheckRows`, `ExpectedOf`, `RowFigure`, `UidOf`; four catalog strings.
- `src/OcuDocket/Test/Api/OnTimeCheckTest.cls` (new, 7 tests), `Test/Api/KpiAreaTest.cls` (default-hook test, task-is-a-number), `Test/BI/OnTimeTest.cls` (`Task` is 1).
- `web/src/app/on-time/**` (area, routes, guide, view, Vitest spec), `web/browser/on-time.spec.ts` (3 new tests), `web/browser/next-expiring.spec.ts` (DW-162, step-6 half).
- `docs/readme/51-on-time.md`, `python/tests/test_readme_on_time.py`, `ci/tests/readme.test.sh`.
- `ci/tier2/on-time.test.sh`, `ci/install-tier/on-time.sh`, `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh`.

**Review.** 25 findings: patches applied 2 groups (the guide-off browser assertion now waits for the redirect; the install-tier case now fails when the default stack's reset did not run, with three mutants demonstrated red), deferred 0, rejected 23 each with its reason in the Review Triage Log.

**Verification.** The (loop) and (once) commands passed: static checks, `npm test` and lint, readme, python and kpi-one-reader tests, slot B compile, the four unit classes on `o52` (7, 19, 10 and 6 tests; also in reverse order), tier 2 `kpis`, `on-time` and `step-one`, the five browser specs, the `rg` check (one line), `package-files` and `install-tier-cli`, the other `ci/tests` scripts. After the patches: static checks, `package-files`, `install-tier-cli`, lint, `--on-time` (152 s, rc 0) and `--screen` (193 s, rc 0) were run again.

**Follow-up review recommendation: true.** Two medium entries were patched. Unverified risk: the strengthened guide-off assertion in `web/browser/on-time.spec.ts` test 4 passed on a clean run but its red against a plain-route mutant was not demonstrated in the browser (it needs a rebuilt production web build).

**Residual risks.** `next-expiring.spec.ts` calls `KpiFixture.Declared` (decided in-stage; not in the `--on-time` case). `Api/Kpi.cls` carries one change beyond the spec's wording (`+task`). Footprint extensions: the paths listed under Design Notes, and `src/OcuDocket/Test/BI/OnTimeTest.cls`.

**Rework iteration 1 (this pass only).**
- Changed: `src/OcuDocket/Test/Api/OnTimeCheckQaTest.cls`, class doc comment only. The example figure is replaced by "a share written with a trailing zero", and the sentence is reflowed. No test logic changed, so no `mutation:` line is due.
- Review: 3 findings (2 low patched as one reflow, 1 low rejected with its reason in the triage log); the other two layers had none.
- Follow-up review recommendation: false (no high patched; the work has converged).
- Verification: `bash ci/tests/python-unit.test.sh` rc 0 (343 tests, including `test_no_source_file_states_a_figure_of_the_expected_files`); `bash ci/static-checks.sh` rc 0; `OcuDocket.Test.Api.OnTimeCheckQaTest` all 6 tests passed on throwaway stack `o52w` (started and taken down by the handoff subagent, `ci/stack.sh ls` empty afterward), before the reflow, which is whitespace in a comment.
- Residual risks: none.

Status: done
Blocking condition: none
