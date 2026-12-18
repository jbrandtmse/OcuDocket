---
title: 'Story 8.4: Check task 4 from guide step 8, and describe the KPIs in the README'
type: 'feature'
created: '2026-12-05'
status: 'done'
baseline_revision: '06ded97f8655ba2efd6fac09304bc216bfc2e106'
baseline_commit: '06ded97f8655ba2efd6fac09304bc216bfc2e106'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-8-context.md'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-8-3-open-iris-bi-dashboards-whose-figures-agree-with-the-tiles.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Task 4 has its five warehouse tiles and the dashboard "OcuDocket KPIs" (8.1 to 8.3), but no guide step 8, no task check 4 and no README part that covers all five KPIs. No declaration names a task. The expired row would compare only the units, and the revenue row would emit basket rows keyed by product name that `expected/` does not hold (DW-179). The README cannot state the other reading of late sales orders behind a marker, because `expected/` has no figure for it (DW-180). A compared task check with no rows counts as a match (Epic 5 retro, finding 1). The owner conditions U-56 and U-63 have no test.

**Approach:**
- Set `Task = 4` on the five declarations, so the existing `GET /v1/kpis/task-checks` serves task 4 with five rows. Each row's README answer comes through the declaration's `ExpectedOf` (Story 5.2's hook).
  - Expired stock overrides `CheckRows` and `ExpectedOf`, so one row compares lots and units together, as `OnTimeKpi` compares its three figures.
  - Revenue overrides `CheckRows`, so it gives one total row.
- Add the area's guide step 8 and the task check 4 view to `web/src/app/warehouse/`. Each row gets a "Definition" link; the late-sales-orders definition is open on arrival. Under the rows stand the dashboard link and its muted line.
- Make a compared check with no rows read as a mismatch, on the screen (`checkSummary`) and in the server's rule (`mark_rows`).
- Add the one ruled engine figure for the 113 reading (DW-180) and rewrite the README part.
- Prove the work in tier 1, tier 2, Chromium (fresh and after a reset) and the install tier. U-56 and U-63 get their tests.

## Boundaries & Constraints

**Always:**
- Task 4 is the task 4 entry of `GET /v1/kpis/task-checks`. Its values come only through the reader item (U-54), and each README answer only through `ExpectedOf(figures, key)`. `Api/Kpi.cls`, `Api/Marks.cls` and the contract stay as they are.
- Task 4 has exactly five rows, in grid order: stock expiring within 3 weeks (the share), expired stock (lots and units in one row), late sales orders, overdue shipments, and revenue by basket (the total). There are no basket rows (UX mockup `key-task-checks.html` section 4; review-judge-walk "as five rows").
- A compared task check with no rows does not match. `checkSummary` gives `matches: false`, and `mark_rows` gives `task_matches: false`. Tasks 1 and 2 keep their tests green.
- Every word comes from a catalog. The new task 4 and step 8 keys go in `OcuDocket.Text.Warehouse`, worded exactly as the AC and EXPERIENCE word them. The first column's heading reuses `kpis.grid.heading`. The link's name is `calls.dashboard.name`, and its address is `warehouse/area.ts` `dashboardAddress()`.
- With the guide hidden, the task check view, its way and step 8 are gone, and the tiles, their definitions and the "Dashboards" entry stay.
- No account line stands under the link (E-120, 8.3 Design Note 4), and the dashboard is not pre-checked.
- `python/ocudocket/engine/figures.py` only gains lines: `git diff` of it shows `+` lines only. `python/ocudocket/engine/sales.py` is untouched. Expected figures stay only in `expected/`.
- Browser and install checks run only on throwaway `ci/stack.sh` stacks. Slot B (`ocudocket-slot-b`, namespace `SC`) is used for load and compile only.

**Never:**
- Edit `contract/**`, `demo/**`, `mcp/**`, `src/OcuDocket/{Flow,Store}/**`, any role or web application, `Api/Lots.cls`, or any `python/ocudocket/engine/**` file but the additive `figures.py` entry.
- Add a KPI read path, a build loop, or any `%ExecDirectNoPriv` read.
- Write "every KPI" in the README, or public text beyond what Design Note 9 lists.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Fresh install | `OCUDOCKET_STEPS=1`, supplied data, as-of 2026-12-11 | Task 4: `compared` true; 5 rows, `checked` = the tiles' names in grid order; each `expected.text` = `now.text`, the values equal `expected/` (expired `<lots>|<units>`); each `mark` "matches" | No error expected |
| After a reset | `ci/stack.sh restore` on that stack | The same answer and the same screen | — |
| Other data | as-of 2026-12-14 | `compared` false, the other-data line, 5 rows with no expected value and no mark | — |
| Zero rows | `{compared:true, rows:[]}`; `mark_rows([], True, x)` | `checkSummary` → `{compared:true, matches:false}`; `task_matches` false; the finish counts it as not matching | — |
| Expired figure missing | `ExpectedOf` with `stock.expired.lots` or `.units` absent | `""` (no README answer) | Row then marks differs/changed as today |
| Guide hidden | home view | No way, no step 8; `#/warehouse-dashboard` falls to the shell's no-route path; tiles, definitions and the "Dashboards" entry stay | — |
| Revenue definition (DW-178) | Definition open, on the tile or in the check | The counted term shows the catalog sentence, then one line per basket | — |
| Hostile part (U-56) | `part` = `PART001';DROP%`, `%`, `PART001;` | `unknown-part` 404, contract-valid, with no SQL error | — |
| Demo command (U-63) | `OCUDOCKET_DEMO=1` stack, "Enter the demo", task check 2 | The box reads `curl -s -u "demo:` …; it never holds `ocudocket_service` or the local account | — |

</intent-contract>

## Code Map

- `src/OcuDocket/Api/Kpi.cls:39-81` -- `TaskChecks`: for each declaration with `Task` it calls `CheckRows`, then `ExpectedOf(figures, row.expectedKey)`, then `Marks.Check`. Read only.
- `src/OcuDocket/Ops/KpiDeclaration.cls:187-219` -- the default `CheckRows`: one row, plus a row per member when the KPI has a dimension. This is why revenue would emit basket rows. Also `ExpectedOf`, `ExpectedFigureOf`, `Plain`, `ShareOf` and `Say`.
- `src/OcuDocket/Ops/OnTimeKpi.cls:43-75` -- the model for one row that compares several figures: `CheckRows`, `ExpectedOf`, and `RowFigure` (value `a|b|c`).
- `src/OcuDocket/Ops/ExpiredStockKpi.cls:49-60` -- `Figure`: its text is `.figure` "{lots} · {units}" and its value is the units. `ExpectedFigure` is `stock.expired.units`. The file also holds `stock.expired.lots`.
- `src/OcuDocket/Ops/{ExpiringStock,LateSalesOrders,OverdueShipments,RevenueByBasket}Kpi.cls` -- `ExpectedFigure`s are `stock.expiring.21.share`, `sales.late-orders`, `shipments.overdue.shipments` and `sales.revenue.ordered`. Revenue has `DimensionName = "Basket"`.
- `python/ocudocket/marks.py:44-55` -- `mark_rows` gives `task_matches` true for `[]`. Only `test_marks.py:40` reads it; `Marks.cls:54` reads only `marks`.
- `web/src/app/task-check/check-summary.ts:13-15` -- the rule. Its callers are `task-check.component.ts:46` (tasks 1 and 4) and `lots/next-expiring-check.component.ts:90` (task 2). It is pinned at `task-check.spec.ts:310`, with copies at `web/browser/guide.spec.ts:225` and `next-expiring.spec.ts:81`.
- `web/src/app/guide/steps.ts:8-10,95-110` -- steps 1 to 8, sorted by number. A way is a step with a `task` and an `opens`. `progress.ts:85-93` -- the finish's `checksLine`. `events.ts` -- `taskCheckLoaded(n)`. No guide-order list exists.
- `web/src/app/on-time/{guide.ts,routes.ts,on-time-check.component.*,on-time-check.spec.ts}` -- the model for step 5 and task check 1. `web/tools/gen-areas.mjs` picks up `guide.ts` and `routes.ts` from a folder that has `area.ts`.
- `web/src/app/task-check/{task-check.component.*,task-check-table.component.*,task-check-route.ts,kpi-task-check.ts}` -- the view, the table (no per-row slot today), the guide-only route and the task lookup.
- `web/src/app/shell/in-place.component.ts:27-60` -- it has no open-on-arrival input. `web/src/app/kpi/kpi-tile.component.html:40-44` -- the tile's Definition in-place (`kpis.tile.definition`, `linkType="label"`). `kpi/kpi-definition.component.{html,css}` -- the `dd`s have the default `white-space` (DW-178).
- `web/src/app/warehouse/area.ts:9-10` -- `dashboardAddress()`. `other-views/view-entries.component.html:7-11` -- the look of a new-tab link (`external-link`).
- `src/OcuDocket/Text/Warehouse.cls` -- this epic's catalog; entries that contain "dashboard" need `{"text","allow":["dashboard"]}` (`ci/catalogs.py:22,156-164`). `Text/OnTime.cls:20-23` -- the key pattern for task 1. `Text/Kpis.cls` -- `kpis.grid.heading` "Warehouse KPIs" and `kpis.tile.definition`.
- `python/ocudocket/engine/figures.py:62-74,103-105` -- `_sales_figures` and the end of `figures()`. `engine/sales.py:87` -- `late_sales_orders(orders, unshipped, as_of)` with `as_of` "YYYY-MM-DD". There is no generator script for `expected/`: `test_reference_figures.py:88` proves each file equals `figures.worked`.
- `python/tests/test_engine_sales.py:154-168` -- `late_on` and the literal-113 test. `python/tests/test_sales_kpi_sources.py:61` -- asserts that `Task` is absent (it flips now).
- `docs/readme/58-warehouse-kpis.md` -- today it covers only expiring and expired. `ci/readme.py` -- figure and definition markers. A number of 3 or more significant digits that equals a reference figure needs its marker. `ci/tests/warehouse-readme.test.sh` pins the part (counts, phrases and mutants). `docs/readme/51-on-time.md:3` -- the wording model for "one step".
- `src/OcuDocket/Api/Lots.cls:97,141,155` -- `unknown-part` comes before the bridge. `IsProduct` uses `%ExecDirectNoPriv` with a literal and only `part` bound; `InventoryRows` uses a literal and binds nothing. Dates never reach SQL. `src/OcuDocket/Test/Api/LotsTest.cls:77-88` -- `CodeOf`; `:211`, `:308` -- unknown-part cases. `ci/tier2/lots.test.sh:319-345` -- the `(d)` error table.
- `%ExecDirectNoPriv` today (14 uses in product code): `Api/Lots.cls:141,155`, `Core/Context.cls:90`, `Product/Issues.cls:70,108,130,138`, `Product/Analysis.cls:42,64`, `Flow/Reconcile.cls:232`, `Flow/Shape.cls:193`, `Flow/CandidateWriter.cls:146,181,194`.
- `src/OcuDocket/Ops/DemoSetting.cls:12` -- `Name = "demo"`, the only name `Installer.cls:89-92` writes to `sign-in.json`. `ServiceAccount.cls:12` -- `ocudocket_service`. The local account is `sam` (`10-install.md:14`). `web/src/app/lots/next-expiring-check.component.ts:53-66` -- the demo command. `web/browser/demo.spec.ts` (run by `ci/install-tier/demo.sh:270`, job `install-refusals`, 33 min) does not open task check 2. `web/browser/next-expiring.spec.ts:264-275` mocks the demo file with `OCD_SCREEN_USER`.
- `web/browser/next-expiring.spec.ts:210-245` -- the run test (DW-162). Once step 6 is done, step 8 stays pending, so there is no finish, and the pill, `.summary` and `[n,total]` checks fail. Test 1 (`:115-132`) still holds.
- `ci/install-tier/dashboards.sh` -- 8.3's fresh step 1 case (tier 2 fresh mode, spec, restore, again). `ci/tier2/stock-kpis.test.sh` -- the model for a tier 2 HTTP script (`Ready` on a step 0 install, put back). `web/browser/on-time.spec.ts` -- the model for a task check spec. `.github/workflows/ci.yml:199-212` -- `install-probes` 75 min, with its arithmetic. `install-refusals` is 33 min. `ci/tests/package-files.test.sh` pins both.
- `src/OcuDocket/Test/BI/StepOneCase.cls`, `Reference.cls` -- the tier 2 base and helpers. `Test/Api/KpiAreaTest.cls:147-155,320-340` -- generic in tasks, so it is unaffected (F-12 checked: no test pins the task list).

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Ops/{ExpiringStock,ExpiredStock,LateSalesOrders,OverdueShipments,RevenueByBasket}Kpi.cls` -- add `Parameter Task = 4`.
- `src/OcuDocket/Ops/ExpiredStockKpi.cls`:
  - Add `Parameter ExpectedLotsFigure = "stock.expired.lots"`.
  - Factor the figure text of `Figure` into one method that `Figure` and the row both use.
  - `CheckRows`: one row. `checked` is `.name`. `now` has the tile's figure text and the value `<lots>|<units>`. `expectedKey` is `ExpectedFigure`.
  - `ExpectedOf`: the same text and value from the file's lots and units figures; `""` when either is missing.
  - The tile's `Figure` value stays the units.
- `src/OcuDocket/Ops/RevenueByBasketKpi.cls` -- `CheckRows` gives only the total row (`sales.revenue.ordered`), so no basket row is keyed by name (DW-179).
- `src/OcuDocket/Text/Warehouse.cls` -- add the keys below and extend the class comment. Each entry that contains "dashboard" carries `allow`.
  - `warehouse.task.title` "Task 4: Warehouse dashboard"
  - `warehouse.task.asks` "The contest asks for the warehouse KPIs, each defined over a cube, and a dashboard over the same cubes."
  - `warehouse.task.dashboard` "Open the dashboard \"{name}\""
  - `warehouse.task.dashboard-line` "The dashboard shows these figures as charts. This screen shows what to decide about them."
  - `warehouse.guide.label` "Warehouse dashboard"
  - `warehouse.guide.next` "Check task 4: warehouse dashboard."
- `python/ocudocket/marks.py`, `python/tests/test_marks.py` -- `task_matches` is false when compared with no rows; update the docstring. Flip `:40` and add a named test.
- `python/ocudocket/engine/figures.py` -- additive only:
  - Add one import line, `from datetime import date, timedelta`.
  - Add one new function after `_sales_figures`, which sets `found["sales.late-orders.on-or-before"]` to `len(sales.late_sales_orders(orders, unshipped, <as_of + 1 day>))`, with its own comment.
  - Add one call line in `figures()` before its `return`.
- `expected/supplied/2026-12-11/step-1-engine.json`, `.../2026-12-14/step-1-engine.json` -- add `sales.late-orders.on-or-before` after `sales.late-orders`. Use the value `figures.figures` works over the cached supplied dataset (there is no generator script). `test_reference_figures` pins it.
- `python/tests/test_engine_sales.py` -- rename the 113 test. For each date it must read the file's `sales.late-orders.on-or-before`, assert that `late_on(before=False)` equals it, and assert that it differs from `sales.late-orders`. No literal figure (DW-180).
- `python/tests/test_sales_kpi_sources.py` -- `Task` is `4` for the three sales KPIs.
- `python/tests/test_task_four_source.py` -- NEW. Exactly the five warehouse declarations declare `Task = 4`. Expired overrides `CheckRows` and `ExpectedOf`, and revenue overrides `CheckRows`. The six new catalog keys exist with the AC's words.
- `python/tests/test_lots_source.py` -- NEW (U-56).
  - Each `%ExecDirectNoPriv(` in `Api/Lots.cls` takes one string literal (no `_`, no variable) with `?` placeholders. The only bound argument is `part` for the count, and none for the inventory read.
  - The `%ExecDirectNoPriv` uses under `src/OcuDocket` outside `Test/` equal a fixed allow-list (Code Map), so a new read fails and names the veto rule.
- `src/OcuDocket/Test/Api/LotsTest.cls` -- add `TestAHostilePartAnswersUnknownPartWithNoSqlError`: `CodeOf` of `PART001';DROP%`, `%` and `PART001;` each equal `unknown-part` (U-56).
- `ci/tier2/lots.test.sh` -- add the `(d)` row `unknown-part 404 ?part=PART001%27%3BDROP%25` (U-56).
- `docs/readme/52-lots.md`, `python/tests/test_readme_lots.py` -- add the shared-account sentence (Design Note 9) (U-63). The test asserts that the account the README names equals `DemoSetting.Name` read from source, and differs from `ServiceAccount.Name` and from the README's local `sam`.
- `web/browser/demo.spec.ts` -- add a test (U-63). After "Enter the demo" it opens task check 2. The copy box's text starts with `curl -s -u "demo:`, its name equals the served `sign-in.json` `name`, and it holds neither `ocudocket_service` nor `OCD_SCREEN_USER` when that is set.
- `web/browser/next-expiring.spec.ts`:
  - The demo mock's name becomes `demo`.
  - DW-162: when the task 4 way exists, the run test completes step 8 too (open the way, wait for the table) and counts its match in `[n,total]`.
  - Align the copied rule at `:81` and update the header.
- `web/browser/guide.spec.ts:225` -- align its copy of the rule (`rows.length > 0 &&`).
- `web/src/app/task-check/check-summary.ts`, `task-check.spec.ts` -- `matches` requires `rows.length > 0`. Flip `:310` and add a named case.
- `web/src/app/shell/in-place.component.ts` (and its spec in `shared-components.spec.ts`) -- add `openOnArrival` (default false), which opens and loads once at start. Existing uses are unchanged.
- `web/src/app/task-check/task-check-table.component.{ts,html}`, `task-check.component.{ts,html}` -- add an optional `under` `TemplateRef` (context: the row and its index), shown in each row after the mark, or where the mark would stand. `TaskCheckComponent` passes it through. Absent, nothing changes. Test it in `task-check.spec.ts`.
- `web/src/app/kpi/kpi-definition.component.css`, `kpi.spec.ts` -- `dd { white-space: pre-line; }`, so each line feed starts a line (DW-178). The unit test asserts the rule is in the component's styles; Chromium asserts the rendering.
- `web/src/app/warehouse/guide.ts` -- NEW step 8: `{id:'warehouse-dashboard', number:8, label:'warehouse.guide.label', next:'warehouse.guide.next', event: taskCheckLoaded(4), opens:'/warehouse-dashboard', task:4}`.
- `web/src/app/warehouse/routes.ts` -- NEW: `taskCheckRoute({path:'warehouse-dashboard', loadComponent: …WarehouseCheckComponent})`.
- `web/src/app/warehouse/warehouse-check.component.{ts,html,css}` -- NEW, composing `ocu-task-check` with `warehouse.task.title`, `warehouse.task.asks` and `kpis.grid.heading`.
  - `load` reads `kpiTaskCheck(api, 4)` and `api.listKpis()` together. A failure of either is a failed load.
  - `under` holds an `ocu-in-place` "Definition" (`kpis.tile.definition`, `linkType="label"`) with the `ocu-kpi-definition` of the KPI whose `name` equals the row's `checked`; a row with no such KPI gets no link. Late sales orders' definition (`checked` = `warehouse.late.name`) has `openOnArrival`.
  - After the table: an `<a>` to `dashboardAddress()`, `target="_blank" rel="noopener noreferrer"`, `min-height: 2.75rem`. Its words are `warehouse.task.dashboard` filled with `calls.dashboard.name`, with the `external-link` icon. Then a muted `warehouse.task.dashboard-line`. Nothing else.
- `web/src/app/warehouse/warehouse-check.spec.ts` -- NEW, modelled on `on-time-check.spec.ts`. It covers:
  - loading;
  - the five rows and the heading;
  - the other-data line with no pill, with the Definition links still shown (the Matrix's "Other data" row);
  - a Definition per matched row, with late open on arrival;
  - the link's words, address, new tab and min-height, the muted line, and that nothing else follows;
  - the event `task-check-loaded-4` with its summary, a zero-rows answer reported as no match, and failure with "Try again";
  - the guide file: well formed, step 8, task 4, the route equals `opens`, and the Fixed words.
- `src/OcuDocket/Test/BI/TaskFourTest.cls` -- NEW tier 2 test, extends `StepOneCase`. It checks:
  - task 4 of `Api.Kpi`'s task-checks answer has five rows, the `.name`s in grid order, each `expected` text equal to `now` text, and each "matches";
  - expired `ExpectedOf` gives `""` without lots, and `<lots>|<units>` with both;
  - revenue `CheckRows` gives one row keyed `sales.revenue.ordered`;
  - exactly five loaded declarations declare task 4.
- `ci/tier2/task-four.test.sh` -- NEW, modelled on `stock-kpis.test.sh`. On a step 0 install it runs `Ready` and puts things back afterwards; `OCD_TASK_FOUR_FRESH=1` builds nothing. As `sam` with HTTP Basic, `GET /v1/kpis/task-checks` must be contract-valid, with task 4 compared and five rows. Each `checked` equals the tile's name from `GET /v1/kpis`, and each expected value equals `step-1-engine.json` (expired `<lots>|<units>`). Every mark is "matches". It prints `task_checks_seconds=` (A-8) and `task_four_fails=`.
- `web/browser/warehouse-task.spec.ts` -- NEW Chromium spec on `OCD_SCREEN_STACK`, 1024×768, models `on-time.spec.ts`. Its cases:
  - the way "Warehouse dashboard" and strip step 8; "Open it" opens the view;
  - the title and the line;
  - five rows equal to the API's answer, each "Matches the README", each with a "Definition" link;
  - late's definition open on arrival;
  - revenue's counted term has 1 + (basket count) lines in `innerText` (DW-178);
  - the link: its words, its `href` = the viewer address, `target=_blank`, a box height of at least 44 px, the muted line and nothing under it;
  - step 8 reads done;
  - guide hidden: the way, the step and the route are gone, and the tiles, their Definitions and the "Dashboards" entry stay.
- `ci/install-tier/dashboards.sh` -- after the dashboards checks, fresh and after the restore, run `task-four.test.sh` in fresh mode and `warehouse-task.spec.ts` with the same pass rules (spec named, none skipped). Update its header.
- `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh` -- raise `install-probes` by the measured extra of `--dashboards` and `--screen`, and `install-refusals` by the measured extra of `--demo`. Each extra is taken at twice the local time and rounded up to 5 minutes, with the arithmetic in the comment (DW-121). Update the pins and mutants.
- `docs/readme/58-warehouse-kpis.md` -- rewrite as the task 4 part (Design Note 9):
  - the five KPIs, each figure behind its marker;
  - every definition term behind a definition marker, 15 in all;
  - the revenue counted term followed by a table of the eight baskets (product name, and the figure behind `sales.revenue.ordered.<uid>`);
  - the 113 sentence behind `sales.late-orders.on-or-before`;
  - the dashboard name behind `<!-- definition: step-1-engine calls.dashboard.name -->`.
- `ci/tests/warehouse-readme.test.sh` -- re-pin it to the new part:
  - every marker compared, none skipped;
  - the 15 definition terms;
  - the phrases "the KPIs of the contest's tasks", "Warehouse dashboard" and "The four tasks", and no "every KPI";
  - the on-or-before marker;
  - mutants: a changed late, overdue or revenue figure; a changed 113 figure; the 113 marker removed (its number becomes unmarked); a changed late definition term.

**Acceptance Criteria:**
- Given the area's guide file, when the screen is built, then step 8 reads "Warehouse dashboard" with the Next line "Check task 4: warehouse dashboard.", "Open it" opens task check 4, and the step is done once the check is open and has loaded.
- Given task check 4 opens on a fresh install, when it loads, then it shows the title and line, five rows with the README's figures beside the figures now, each with the API's mark and a "Definition" link, and late sales orders' definition open. Under the rows stand the 44 px new-tab link "Open the dashboard "OcuDocket KPIs"" and the muted sentence, with no account line and no pre-check.
- Given a fresh install and the same install after `ci/stack.sh restore`, when `warehouse-task.spec.ts` and `task-four.test.sh` read task check 4, then every one of the five rows reads "Matches the README".
- Given the guide hidden, when the home view shows, then task check 4, its way and step 8 are gone, and the tiles with their definitions and the "Dashboards" entry stay.
- Given a compared check with no rows, when it is summarized (screen) or marked (server), then it is not a match. The task 1 and task 2 tests stay green.
- Given `58-warehouse-kpis.md`, when `ci/readme.py` and `warehouse-readme.test.sh` run, then the part gives the step, the five answers, the 15 definition terms in the catalog's words, 113 behind its marker, how the dashboards open (same session, no second sign-in) and "the KPIs of the contest's tasks", never "every KPI". Its figures equal `expected/` and its definitions equal the catalog.
- Given DW-180, when tier 1 runs, then `sales.late-orders.on-or-before` equals the engine's next-day reading on both dates, and `figures.py`'s diff adds lines only.
- Given a hostile part id, when the call runs (`LotsTest`, `lots.test.sh`), then it answers `unknown-part` 404 with no SQL error, and `test_lots_source.py` pins the constant SQL and the `%ExecDirectNoPriv` allow-list (U-56).
- Given a demo stack, when `demo.spec.ts` opens task check 2, then the command shows the account `demo`, which the README lists, and neither the service account nor the local account (U-63).

### Review Findings

Code review 2026-12-05, the story's first review (`06ded97` to the working tree; layers blind-hunter, edge-case-hunter, verification-gap and acceptance-auditor). Each entry gives severity | fix-risk | footprint | spec-status.

- [x] [Review][Patch] MED: AC6's "how the dashboards open" (a new tab, no second sign-in) has no assertion in `warehouse-readme.test.sh`; deleting the sentence leaves every check green [ci/tests/warehouse-readme.test.sh:119] -- med | low (one phrase check and its mutant) | in-story | clear (blind-hunter+acceptance-auditor)
- [x] [Review][Patch] MED: `warehouse-check.spec.ts` never reloads the view, so Design Note 15's rules are untested: a later failed load must take the link, the muted line and the Definitions away, and a load that a later one overtook must change nothing when it fails late (its model `on-time-check.spec.ts` tests both) [web/src/app/warehouse/warehouse-check.spec.ts:213] -- med | low (port the two on-time cases) | in-story | clear (blind-hunter+verification-gap)
- [x] [Review][Patch] MED: AC3's "after a reset" half passes when the restored stack compares nothing: `task-four.test.sh` and `warehouse-task.spec.ts` accept the other-data branch, and `dashboards.sh` checks the as-of date only before the fresh run [ci/install-tier/dashboards.sh:75] -- med | low (require the tier 2 script's compare line in both runs) | in-story | clear (verification-gap)
- [x] [Review][Patch] LOW: the README's revenue counted term ends "The baskets and their figures:", but the basket table stands after the two other terms [docs/readme/58-warehouse-kpis.md:49-62] -- low | low (move the table under the counted term; no word changes, U-86) | in-story | clear (blind-hunter)
- [x] [Review][Patch] LOW: `warehouse-readme.test.sh`'s header leaves out two mutants it runs (`m-basket`, `m-term`) [ci/tests/warehouse-readme.test.sh:2-13] -- low | low | in-story | clear (blind-hunter)
- [x] [Review][Patch] LOW: reference figures stated as literals in test text, against AD-21 and the header's own "no reference figure is written here": the other reading's figure in `warehouse-readme.test.sh`'s header and a mutant name, and the late and expired figures in a `warehouse-task.spec.ts` comment [ci/tests/warehouse-readme.test.sh:11-13,166; web/browser/warehouse-task.spec.ts:55] -- low | low | in-story | clear (blind-hunter+acceptance-auditor)
- [x] [Review][Patch] LOW: the `task-check.spec.ts` test "stands it where the mark would stand when nothing is compared, and adds nothing when no template is given" passes no template, so its first half is untested [web/src/app/task-check/task-check.spec.ts:507] -- low | low | in-story | clear (blind-hunter)
- [x] [Review][Patch] LOW: `RowDefinition.definition` is set and never read [web/src/app/warehouse/warehouse-check.component.ts:16-19] -- low | low | in-story | clear (blind-hunter)
- [x] [Review][Patch] LOW: `demo.sh`'s header and its step 3 comment still describe three demo tests and name neither `OCD_SCREEN_STACK` nor the step-list switch [ci/install-tier/demo.sh:9,267] -- low | low | in-story | clear (blind-hunter+acceptance-auditor)
- [x] [Review][Patch] LOW: the first line of the `install-probes` and `install-refusals` comments still gives 75 and 33 minutes [.github/workflows/ci.yml:199,266] -- low | low | in-story | clear (acceptance-auditor)
- [x] [Review][Patch] LOW: `expect(locals.has('sam')).toBe(true)` in the U-63 test cannot fail (Rule 19) [web/browser/demo.spec.ts:126] -- low | low (delete it) | in-story | clear (verification-gap)
- [x] [Review][Patch] LOW: `test_task_four_source.py` also pins `OnTimeKpi` as the only other declaration with a `Task`, beyond the spec's "exactly the five", so another epic's KPI that declares a task turns it red at merge (the DW-162 kind of break) [python/tests/test_task_four_source.py:41] -- low | low (delete the line) | in-story | clear (acceptance-auditor)
- [x] [Review][Patch] LOW (the lead's question): part 52 has no `readme.py` run with step 1 on. The shipped check skips its six step-1 markers, and `test_readme_lots.py` checks their values but not their keys (a wrong key on a too-soon row's units passes tier 1). No figure is wrong today (measured: 6 figures match, 0 skipped), and the release that switches step 1 on would catch one. Decided: an in-story LOW, because this story edits part 52, patched with a `test_readme_lots.py` test [python/tests/test_readme_lots.py] -- low | low | in-story | clear (reviewer)
- [x] [Review][Defer] LOW: `figures()`'s docstring lists the figure names and omits `sales.late-orders.on-or-before` [python/ocudocket/engine/figures.py:87] -- deferred: by-design (Design Note 13; the orchestrator's grant allows only the added entry in this file), DW-258 -- low | low | out-of-footprint | spec-bound (blind-hunter)

Rejected:
- low: the basket names in the README table are free text that no test compares (blind-hunter). Each matches PROD001 to PROD008 in the dataset cache today, nobody edits them in everyday work, and the fix is a new test.
- low: `TaskFourTest`'s skip keys on `FileFigures`, so a supplied install at 2026-12-14 fails rather than skips, and a failed bridge read skips with a dataset message (blind-hunter+edge-case-hunter+verification-gap). No tier 2 or install case runs the class on a Monday install (`ci/tier.sh` installs the default; `on-time.sh`'s Monday stack runs the on-time tests). The failure is loud, `task-four.test.sh` in the same tier fails on a broken read, and the fix adds a branch.
- low: `warehouse-task.spec.ts`'s `readInstall` throws when the install has no expected file (blind-hunter+edge-case-hunter). Only the supplied dataset installs today and both its dates have the file. `on-time.spec.ts` reads it the same way, and the fix adds a guard.
- low: the `--screen` and `--demo` timeout extras are inferences (blind-hunter). The comments say so, the 5-minute rounding covers several times the estimate, and measuring needs baseline runs.
- false: `next-expiring.spec.ts:301` asserts the test's own value (verification-gap). It fails when `lots.task.command` changes shape, which keeps the page check meaning "the box starts with the account `demo`".
- low: DW-178's tile half is not measured in Chromium (acceptance-auditor). The tile and the check render the same `ocu-kpi-definition`, whose `pre-line` rule `kpi.spec.ts` pins and test 3 measures; the fix is a new test.
- false: `mark_rows` and `checkSummary` differ on a check that compares nothing (acceptance-auditor note). That predates the story, `task_matches` has no reader on the wire, and the contract has no overall field (Design Note 3).
- false: an answer of fewer than five rows makes `row.checked` raise INVALID OREF in `TaskFourTest` (edge-case-hunter). The size assertion fails first, and the error fails a test that must fail anyway.
- false: a failed warehouse read now fails every task check (edge-case-hunter). `TaskChecks` gathered every declaration's read before this story (`Declarations(1)`), and one failing declaration failing the list and both KPI task checks is ruling U-78.
- low: `task-four.test.sh` with an empty install line reports a confusing compare failure (edge-case-hunter). It fails loudly and never passes falsely; the fix adds a guard.
- by-design: `task_matches` has no server reader, so the API answer does not change for zero rows (edge-case-hunter). Design Note 3 and the spine row "Task check rows": the answer keeps the contract's shape and every reader applies the rule (the screen now; Stories 18.6 and 18.9 per Consumed-by).

## Spec Change Log

## Review Triage Log

### 2026-12-05 — Review pass
- verdicts: 32 findings — high 0, medium 0, low 29, false 3, maybe-false 0
- findings:
  - `[low]` `[reject]` Blind: some mutation halves (AC1 stack, AC2/AC4 Chromium, AC3 instance, AC9) not run — each is labelled "inference" or "not run" in `## Verification`; the pinning tests exist and read as able to fail; the work to run each is large and the label states the gap. Same claim from verification-gap (AC1-4, AC8, AC9).
  - `[low]` `[reject]` Blind: CI timeout extras for `--screen` and `--demo` are inferences — the spec and the `ci.yml` arithmetic say so; the margin is the DW-121 rule (twice the local time, rounded up).
  - `[low]` `[reject]` Blind: `demo.spec.ts` fails without `OCD_SCREEN_STACK` — the header names the variable and the only caller (`demo.sh`) passes it; the file already runs only under `OCD_SCREEN_DEMO`.
  - `[false]` `[reject]` Blind: the demo test sets step list `0 1` and skips the page-problem check — Decided in-stage (the 500 is a known state of step 1 with no declarations), restored in a `finally`.
  - `[low]` `[reject]` Blind: `mark_rows` gives `task_matches` true when not compared while `checkSummary` gives `matches` false — pre-existing, outside the story; the contract has no overall field (Design Note 3).
  - `[low]` `[reject]` Blind: `figures()` docstring omits the new figure — Design Note 13 keeps the grant additive (changing the docstring removes a line).
  - `[false]` `[reject]` Blind: `kpi-definition.component.css` has two `dd` rules — the first is a shared `margin: 0` group, the second is the pre-line rule; one purpose each.
  - `[low]` `[reject]` Blind: the check couples to the KPI list — Design Note 4 (reversal named); the load fails together by design.
  - `[low]` `[reject]` Blind: README basket names are not behind markers — Design Note 9 (e) fixes the table form; the figures are behind markers.
  - `[low]` `[patch]` Blind and Edge: `test_lots_source.py` matches `%ExecDirectNoPriv(` only in exact case with no space — patched: `CALL` is `%ExecDirectNoPriv\s*\(` and case-insensitive; the 394 unit tests pass.
  - `[low]` `[reject]` Blind and Edge: the call parser ignores comments and unbalanced quotes — the counts match all seven files today; a comment that breaks it fails the test loudly, so no false pass is shown.
  - `[low]` `[reject]` Blind: `task_checks_seconds=` printed when curl fails, and `dashboards.sh` password `sed` — a failed curl already counts a fail through the empty code; the `sed` form follows the file's existing pattern.
  - `[low]` `[reject]` Edge: `warehouse-task.spec.ts` reads the expected file unguarded — models `on-time.spec.ts`; both supplied dates have the file.
  - `[low]` `[reject]` Edge, claims, verification-gap: `OCD_SCREEN_USER` is unset on the install tier, so the local-account exclusion is not asserted there — `startsWith('curl -s -u "demo:')` plus the served name already exclude any other account.
  - `[low]` `[reject]` Edge: `waitForResponse` for `sign-in.json` waits the default 30 s if cached — a hang ends in a red test, not a false green.
  - `[low]` `[reject]` Edge: the allow-list misses other file kinds and a `Test` folder deeper down — product code has only `.cls` here; the rule scope is `Test/` at the top.
  - `[low]` `[reject]` Edge: `task-four.test.sh` cleanup does not check its restore — the script's own pass count shows the state; the existing `stock-kpis.test.sh` pattern.
  - `[low]` `[reject]` Edge: `%IsDefined` is true for a JSON null in `ExpectedOf` — the files hold integers only; theoretical.
  - `[low]` `[patch]` Edge and verification-gap: `demo.sh` `grep -q '4 passed'` also matches `14 passed` — patched: `grep -qE '(^|[^0-9])4 passed'`; the `--demo` case was run again and passes.
  - `[low]` `[reject]` Verification-gap: the `task-check.spec.ts` title claims placement for a not-compared row with a template — the placement is covered in `warehouse-check.spec.ts`'s other-data case; the title is loose, not wrong in outcome.
  - `[low]` `[reject]` Verification-gap: one bounding-box read in `warehouse-task.spec.ts` could race a late definition — the definition's load is already resolved; no flake seen in the observed runs.
  - `[low]` `[reject]` Verification-gap: `dashboards.sh` does not count passed tests; `lots.test.sh` does not check `found_part`; CSS has no mutation line — each is covered by another assertion or by Chromium's measured layout.
  - `[false]` `[reject]` Intent: `task_matches` has no reader on the wire — the descriptive report; the intent names `mark_rows` as the server rule and keeps `Api/Marks.cls` unchanged.
  - `[low]` `[reject]` Intent: the readings the diff implements (A, B, C, E, G) diverge from D only where the intent excludes the change (Design Note 3).
  - `[low]` `[reject]` Intent: items beyond the list (CI timeouts, CSS, allow-list test) — each is in the spec's Tasks.
  - `[low]` `[reject]` Intent: Task 4 values asserted against the live answer in tier 2 and Chromium — descriptive, no divergence.
  - `[low]` `[reject]` Intent: the zero-rows case is tested at unit levels, not on a stack — the five declarations always give a row (Design Note 3).
  - `[low]` `[reject]` Intent: U-56 and U-63 have source-level layers beside the live ones — descriptive.
  - `[low]` `[reject]` Intent: the `sign-in.json` mock in `next-expiring.spec.ts` is a mock — by design, it stays.
  - `[low]` `[reject]` Intent: revenue `Answer` and `calls.dashboard.name` are not in the diff — existing.
  - `[low]` `[reject]` Intent: mutation notes mark some runs as inference — as above.
  - `[low]` `[reject]` Verification-gap: AC1 to AC9 each have a mutation line — no gap.

## Design Notes

**Governing ADs:** AD-1 (`Api` reads the bridge; marks in Python), AD-4 (one owner per figure; one marks class; three marks), AD-5 (own cubes), AD-14 (the contract is unchanged; the HTTP Basic examples; `sign-in.json`), AD-15 (catalog words, formatter figures), AD-16 (the dashboard in the same session; the shared account `demo`), AD-18 (area folder, generators), AD-21 (`expected/` single source; README check), AD-22 (tiers), AD-23 (stacks; `figures.py` under Epic 9's ownership, edited additively by grant), AD-24 (`sign-in.json` public by design).

Conventions: KPI read path (U-54), Shares from raw KPIs, KPI grid places, Catalogs, Expected answers, README parts, Shared screen components, Demo setting, Errors on the wire (`unknown-part` 404), Stacks. No AC contradicts an AD's Rule.

**Decided in-stage:**
1. **Five rows.** The AC lists five figures, and the mockup and the judge walk show five rows. Expired compares lots and units in one row (value `<lots>|<units>`, the `OnTimeKpi.RowFigure` pattern). 8.1's note of a "two-row" expired `CheckRows` is superseded. Revenue gives its total only.
2. **DW-179 addressed by dropping the basket rows.** No basket row is keyed by name, so no lookup from name to uid, and no new SQL, is needed. The basket figures stay pinned by `stock-kpis.test.sh` and the README's markers. Reversal: add basket rows keyed by uid.
3. **Zero rows, "in the API's answer"** (written into the spine as the Conventions row "Task check rows" by the lead, Rule 20)**.** The answer's shape is the contract's, which this story may not edit, and it has no overall field. The server's rule is `mark_rows`'s `task_matches`, which becomes false. The answer stays `{compared:true, rows:[]}`, and every reader applies the same rule. For task 4, zero rows cannot happen (the five declarations always give a row), so the tests use synthetic answers. **For the lead (Rule 20):** this refines AD-4's marks rule for every task; a Conventions row may be warranted.
4. **The definitions come from `GET /v1/kpis`, not the catalog.** Revenue's counted term (its baskets) and expiring's left-out term are worked by the server; from the catalog, revenue would end on a colon. A row is matched to its KPI by `checked` = `name`, both rendered from `<CatalogKeys>.name`. This is one more read through the same reader item. Reversal: catalog terms, as task check 1 uses.
5. **The heading reuses `kpis.grid.heading` ("Warehouse KPIs").** The mockup calls its heading composed. Reusing existing text adds no new public text.
6. **No generator script for `expected/` exists.** The engine's `figures()` is the generator. The added values are what it works over the cached supplied dataset, and `test_the_engine_equals_the_expected_file_of_each_date` proves them.
7. **U-56: "only the part id and dates bound".** Dates never reach SQL (they are parsed in Python), so the part id is the only bound value. The allow-list pin makes the veto rule for a new `%ExecDirectNoPriv` read fail loudly. This story adds none.
8. **Install tier: extend `--dashboards`**, which is Epic 8's own case, rather than add a case. That reuses its fresh stack and reset (saving one install, about 4 hosted minutes). U-63's browser test goes in `demo.spec.ts` (the `--demo` case).
9. **Public text (lead ruling at spec validation: keep, category veto, inbox U-86; reversal: edit the two README parts; every other word is the AC's, EXPERIENCE's, or an existing catalog or README text):**
   - (a) `58-warehouse-kpis.md`, first paragraph: "Task 4 asks for the warehouse KPIs, each defined over a cube. This part covers the KPIs of the contest's tasks that task 4 checks: stock expiring within 3 weeks, expired stock, late sales orders, overdue shipments and revenue by basket. They are tiles under the decision list, …" (the rest as today).
   - (b) "With the guide on, open "Warehouse dashboard" under "The four tasks" on the home view: task check 4 sets each KPI's figure below beside the figure now."
   - (c) "The same figures are on the IRIS BI dashboard "OcuDocket KPIs". "Dashboards" under "Other views", and the link under the rows of task check 4, open it in a new tab, signed in with the account you use, with no second sign-in."
   - (d) "Another reading of late sales orders, which also counts an order whose requested ship date is the as-of date, gives 113."
   - (e) The section headings (the tiles' names), the figure sentences in the form "<name> reads <figure>." as the part has today, and the basket table's heading "| Basket | Ordered |".
   - (f) `52-lots.md`: "On the online demo, task check 2 shows the whole command with the demo's shared account, `demo`."
10. **Owner text conditions.** No account line, because E-120 passed (8.3 Design Note 4). The README's "when a sign-in stands between" clause therefore does not apply, and the part says so: no second sign-in.
11. **A-8:** record `task_checks_seconds` from `task-four.test.sh` on `k84`. The task-checks call now reads six declarations through the reader.
12. **E-ids:** none expected. No new platform behavior is measured.
13. **`figures.py`'s docstring stays as it is.** The grant is additive only, and a changed docstring line would show as a removed line. The new figure's name and meaning are in the new function's comment and in the README part.
14. **`under` stands as an own `role="cell"` element with the class `under`** after the mark (or after the answers, where the mark would stand), across the whole row (`grid-column: 1 / -1`). `RowUnder` (the row as `$implicit`, and `index`) is exported by the table component.
15. **`WarehouseCheckComponent` keeps the definitions in a map by KPI name** (set only by the latest load, emptied by a failed latest load). The link and the muted line show only while a load has answered, as task check 1's definition does, so a failed load shows the failure notice alone.
16. **`next-expiring.spec.ts`'s demo test** has the mock file name the stack's own account while the page signs in (the sign-in uses the file's name and password), and `demo` once the home view stands, because task check 2 reads the file again when it opens. `demo.sh` now expects 4 passed tests.
17. **`warehouse-task.spec.ts`'s first test** does steps 5 and 6 first (task check 1 opens, task check 2 runs its call), so that step 8 is the current step when "Open it" is pressed.
18. **README part:** 19 figure markers and 16 definition markers (the 15 terms and the dashboard's name). The revenue term's marker ends at the catalog's sentence ("The baskets and their figures:"), and the table of eight baskets follows it with each figure behind its own marker. The `bump` helper of `warehouse-readme.test.sh` reads a figure that starts with `$`.
19. **U-56 tests keep clear of the figure scan.** `LotsTest` builds its hostile ids from the found case's part (`ExpectedFigures()`), and the `(d)` row of `lots.test.sh` from `$found_part`, because a literal `PART001` is a reference figure that `test_reference_figures` refuses in a source file. `TaskFourTest` uses numbers that are no reference figure for the missing-figure cases.
20. **Measured (k84 and the install tier, local):**
   - `task_checks_seconds` 0.30 s for the first call on `k84`, then 0.08 s; 0.15 s in `--dashboards`, fresh and after the reset (A-8: the call reads six declarations through the one reader, with no cache).
   - `dashboards_seconds=267` (8.3 measured 253: 14 s more for the tier 2 script and the Chromium spec of task check 4, fresh and after the reset); `screen_seconds=147`; `on_time_seconds=153`; `demo_seconds=191` (with the U-63 test run twice, in the screen run and in the reload run).
   - The extras by case are 14 s (`--dashboards`, measured), about 5 s (`--screen`, inference: the run test opens one more view; no baseline was run) and about 20 s (`--demo`, inference: two runs of a test of about 10 s, four stack sessions each; no baseline was run).
21. **CI timeouts (DW-121):** `install-probes` 75 to 80: (14 + 5) s at twice, 38 s, rounded up to 5 minutes. `install-refusals` 33 to 38: 20 s at twice, 40 s, rounded up to 5 minutes. The arithmetic stands in the comments of `.github/workflows/ci.yml`, and `package-files.test.sh` pins 80 and 38 with its mutants. `static` is unchanged: the story adds a Vitest spec of about 17 tests and no gallery harness.
22. **The U-63 test needs step 1 on the demo stack.** A step 0 install lists no `lots/next-expiring` feature, so the home view has no way to task check 2. The test (`demo.spec.ts`) switches the step list to "0 1" for itself through the stack's session (`OCD_SCREEN_STACK`, which `demo.sh` now passes), and puts it back in a `finally`. It does not assert the page's problems, because with step 1 on and no declaration applied the KPI list answers 500.

**Ledger inbox:** DW-162 (the `next-expiring.spec.ts` task), DW-178 (the `kpi-definition` CSS and the Chromium line count), DW-179 (Decided 2, revenue `CheckRows`, `TaskFourTest`), and DW-180 (`figures.py`, the `expected/` files, `test_engine_sales.py`, the README's 113 marker) are each addressed above.

**Extend, don't copy (Rule 2):**
- Expired's `CheckRows`, `ExpectedOf` and row figure follow `OnTimeKpi`.
- The view extends `TaskCheckComponent` and `TaskCheckTableComponent` through the `under` slot. `InPlaceComponent` gains `openOnArrival`.
- `task-four.test.sh` copies `stock-kpis.test.sh`'s standalone preamble, as each tier 2 script does (8.3 Design Note 16).
- `TaskFourTest` extends `StepOneCase`. `warehouse-task.spec.ts` reuses `stack.ts`.
- The new figure function reuses `sales.late_sales_orders`.

**Integration (Rules 1, 2):**
- The guide (the strip, the four ways and the finish's checks line) reads step 8 and task 4's summary: `warehouse-task.spec.ts` checks the way and the step done, and `next-expiring.spec.ts` checks the finish counts.
- The screen reads task 4 of the KPI task-check call: the browser spec and `task-four.test.sh`.

Consumes:
- 8.1, 8.2: the declarations, `Warehouse`, `stock-kpis.test.sh`
- 8.3: `calls.dashboard.name`, `dashboardAddress()`, `--dashboards`
- 5.2: `ExpectedOf`, `taskCheckLoaded`, the task-check view
- 6.1, 6.2: the lots call, task check 2
- 1.13: the demo setting

Consumed-by:
- Story 18.6 and Story 18.9: the demo's scheduled job reads the four task checks and alerts on a mismatch (AD-24, AR-92), including a compared check with no rows (Decided 3)
- Story 30.1: assembles the README, including this part

**Footprint extensions** (outside `src/OcuDocket/BI/**`; none is contended):
- `src/OcuDocket/Ops/*Kpi.cls` (five), `Text/Warehouse.cls`
- `src/OcuDocket/Test/BI/TaskFourTest.cls`, `Test/Api/LotsTest.cls`
- `python/ocudocket/marks.py`, `python/ocudocket/engine/figures.py` (additive grant)
- `expected/supplied/*/step-1-engine.json`
- `python/tests/{test_marks,test_engine_sales,test_sales_kpi_sources,test_task_four_source,test_lots_source,test_readme_lots}.py`
- `web/src/app/{task-check,warehouse}/**`, `web/src/app/shell/in-place.component.ts`, `shared-components.spec.ts`, `web/src/app/kpi/{kpi-definition.component.css,kpi.spec.ts}`
- `web/browser/{warehouse-task,next-expiring,guide,demo}.spec.ts`
- `ci/tier2/{task-four,lots}.test.sh`, `ci/install-tier/{dashboards,demo}.sh` (`demo.sh` expects the fourth test and passes `OCD_SCREEN_STACK`), `.github/workflows/ci.yml`, `ci/tests/{warehouse-readme,package-files}.test.sh`
- `docs/readme/{58-warehouse-kpis,52-lots}.md`

## Verification

Run from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-8` with `export TMPDIR=<session scratchpad>`.
- `D` is a release tree from a temporary index (8.1 Design Note 20).
- `U` is 8.1's unit-test line on the stack.
- Stacks start one at a time, from this session, and come down. If the harness moves a long call to the background, wait for its notification.

**Shared surfaces:**
- the guide's steps and the four ways (`warehouse-task.spec.ts`, `next-expiring.spec.ts`, `on-time.spec.ts`, the gallery harnesses);
- the task-check list of `GET /v1/kpis/task-checks` (`KpiAreaTest`, `kpis.test.sh`, `on-time.test.sh`, `OnTimeCheckTest`);
- the `checkSummary` and `task_matches` rules (`task-check.spec.ts`, `test_marks.py`, the copies in `guide.spec.ts` and `next-expiring.spec.ts`);
- `step-1-engine.json` (`test_reference_figures`, `readme.py`, `test_engine_sales`);
- the README part's counts (`warehouse-readme.test.sh`, `readme.test.sh`);
- the `install-probes` and `install-refusals` timeouts (`package-files.test.sh`);
- the lots `(d)` table.

Every test added or changed passes on a fresh environment, in either order.

**Commands:**
- (loop) `bash ci/static-checks.sh && python3 -I ci/catalogs.py check && python3 -I ci/layers.py check && python3 -I ci/clock.py check` -- expected: green.
- (loop) `bash ci/tests/python-unit.test.sh` -- expected: PASS, including the new and changed `test_*` files.
- (loop) `python3 -I ci/readme.py check`, then `bash ci/tests/warehouse-readme.test.sh`, then `bash ci/tests/readme.test.sh`, one call each -- expected: exit 0.
- (loop) `bash ci/tests/web.test.sh` -- expected: exit 0, with `warehouse-check.spec.ts`, `task-check.spec.ts` and `kpi.spec.ts` run.
- (loop) `bash ci/tests/kpi-one-reader.test.sh`, then `bash ci/tests/package-files.test.sh`, one call each -- expected: exit 0.
- (loop) `bash ci/stack.sh up --name k84 --from "$D" --env OCUDOCKET_STEPS=1 > "$TMPDIR/k84.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `U` on `k84`, one call each: `OcuDocket.Test.BI.TaskFourTest`, `OcuDocket.Test.Api.LotsTest`, `OcuDocket.Test.Api.KpiAreaTest`, `OcuDocket.Test.Api.OnTimeCheckTest` -- expected: all pass; counts equal the `Test` methods.
- (loop) On `k84`, one call each: `OCD_TASK_FOUR_FRESH=1 ci/tier2/task-four.test.sh`, `ci/tier2/lots.test.sh`, `ci/tier2/on-time.test.sh`, `ci/tier2/stock-kpis.test.sh` -- expected: 0 fails each; record `task_checks_seconds`.
- (loop) `bash ci/stack.sh down --name k84` -- expected: gone.
- (loop) `bash ci/install-tier.sh --tree "$D" --dashboards > "$TMPDIR/it-dash.log" 2>&1; echo rc=$?` -- expected: rc=0; `task-four.test.sh` and `warehouse-task.spec.ts` pass fresh and after the reset; record `dashboards_seconds`.
- (loop) `bash ci/install-tier.sh --tree "$D" --demo > "$TMPDIR/it-demo.log" 2>&1; echo rc=$?` -- expected: rc=0, with the U-63 test run; record the case's seconds.
- (loop) `bash ci/install-tier.sh --tree "$D" --screen > "$TMPDIR/it-screen.log" 2>&1; echo rc=$?` -- expected: rc=0 (`next-expiring.spec.ts` DW-162, `guide.spec.ts`).
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: rc=0, with `TaskFourTest` and `task-four.test.sh` counted.
- (once) `bash ci/install-tier.sh --tree "$D" --on-time` -- expected: rc=0 (task 1 with the new summary rule).
- (once) the `ci/tests/*.test.sh` files in two halves, one call each -- expected: green.

**Mutations to record (Rule 19; one per AC; restore by copy; `git status --short` and the `git diff` hash unchanged afterwards):**
- AC1: the step's `event` set to `taskCheckLoaded(3)` -- `warehouse-check.spec.ts` (guide file) red, and on the stack the step stays undone.
  - mutation: `guide.ts` `event: taskCheckLoaded(4)` to `(3)` -- observed red: `warehouse-check.spec.ts` "is step 8 of task 4" (1 failed of 17). The stack half (the strip's step 8 staying undone) was not run (inference: `warehouse-task.spec.ts` reads step 8 done after the check loads).
- AC2: `openOnArrival` removed from the late row, or the link's `target` dropped -- `warehouse-check.spec.ts` and `warehouse-task.spec.ts` red.
  - mutation: `[openOnArrival]="row.checked === openName"` removed from `warehouse-check.component.html` -- observed red: `warehouse-check.spec.ts` (1 failed of 17); `target="_blank"` removed -- observed red: `warehouse-check.spec.ts` (1 failed of 17). The `openOnArrival` input has its own test, `ocu-in-place open on arrival` in `shared-components.spec.ts`. The `warehouse-task.spec.ts` half was not run (inference).
- AC3: `ExpectedLotsFigure` repointed to `stock.expired.units` -- `TaskFourTest`, `task-four.test.sh` and the spec red (expired differs).
  - mutation: `ExpectedLotsFigure = "stock.expired.units"` -- observed red: `python/tests/test_task_four_source.py` (source pin, 1 failed). `TaskFourTest`, `task-four.test.sh` and the spec were not run on the mutated source (a stack takes the classes only from a rebuilt image; inference: the README answer `<units>|<units>` differs from the live `<lots>|<units>`).
- AC4: `taskCheckRoute` replaced by a plain route -- the guide-hidden test red.
  - mutation: `routes.ts` `taskCheckRoute({` to `({` -- observed red: `warehouse-check.spec.ts` (the route's `guideOnly` data and `canMatch`, 1 failed of 17). The Chromium guide-hidden test was not run on the mutated build (inference).
- AC5: `rows.length > 0` removed -- the new `task-check.spec.ts` case red; the `task_matches` change reverted -- the new `test_marks.py` test red.
  - mutation: `check-summary.ts` without `check.rows.length > 0 &&` -- observed red: `task-check.spec.ts` "says no match for a compared check with no rows" (1 failed of 38); `marks.py` `len(rows) > 0 and DIFFERS not in marks` to `DIFFERS not in marks` -- observed red: `test_marks.py` `test_a_compared_check_with_no_rows_does_not_match`.
- AC6: the README's 113 marker removed -- `readme.py` and `warehouse-readme.test.sh` red.
  - mutation: the marker `sales.late-orders.on-or-before` removed (the `m-other-marker` mutant, named `m-113` until the review) -- observed red: `warehouse-readme.test.sh` PASS for "the marker of the other reading gone ... fails the check", the check naming the part. A changed 113 figure (`m-other`) is red too, and so are a changed late, overdue, revenue and basket figure and a changed late definition term.
- AC7: the new `figures()` call line removed -- `test_reference_figures` and `test_engine_sales` red.
  - mutation: `_late_orders_on_or_before(found, tables, as_of)` removed from `figures()` -- observed red: `test_reference_figures` (3 failures) and `test_engine_sales` (2 errors). `git diff` of `figures.py` shows `+` lines only (0 removed lines).
- AC8: a `_ part` concatenation added to `IsProduct`'s SQL in a scratch copy -- `test_lots_source.py` red. A new `%ExecDirectNoPriv` added in a scratch class -- the allow-list test red.
  - mutation: `IsProduct`'s `= ?", part)` to `= '" _ part _ "')` -- observed red: `test_lots_source.py` (2 failed of 4). A `%ExecDirectNoPriv` call added to `Core/Config.cls` -- observed red: the allow-list test, which says that a new read is a veto item (U-56). Both were applied to the file and restored by copy.
- AC9: the README's account changed to `sam` -- `test_readme_lots.py` red. The spec's expected name changed -- the demo test red.
  - mutation: `52-lots.md` account `demo` to `sam` -- observed red: `test_readme_lots.py` (1 failed of 7). The demo test's expected name was not changed in a run (inference).

### QA stage (2026-12-05)

Run on throwaway stacks `q84` (step 1, as-of 2026-12-11), `q84d` (demo on) and `q84m` (step 1, as-of 2026-12-14), all taken down; the install tier's own demo stack removed itself. Mutations to the instance were made by loading a mutated copy of one class (or the rebuilt screen, in a scratch copy of the release tree) into the stack's container, never in this tree; the stack was then put back (class reloaded from the tree, or `ci/stack.sh restore`). `git status --short` showed only the one QA edit (`web/browser/demo.spec.ts`) afterwards. The mutation lines below complete the halves the implement report marked as inference or not run.

- (QA) `web/browser/demo.spec.ts` -- the local-account half of U-63 now asserts on the install tier: the command is checked against the local account `sam` whether or not `OCD_SCREEN_USER` is set (it is unset on the install tier), and against the caller's account when that is another one. `demo.sh` ran it (`--demo`, rc 0, `demo_seconds=186`, 4 passed, in the screen run and in the reload run).
- Tasks 1 and 2 on a fresh stack: `on-time.spec.ts` 4 of 4 (every row "Matches the README"), `next-expiring.spec.ts` 8 of 8 (the run test reads "Matches the README" and counts task 1, 2 and 4 matches), `guide.spec.ts` 3 of 3, after the zero-rows rule.
- Other data (as-of 2026-12-14, Matrix row "Other data"): `task-four.test.sh` fresh mode 0 fails (compares nothing, five rows with no expected value and no mark) and `warehouse-task.spec.ts` 5 of 5, on `q84m`.
- Instance units on `q84`: `TaskFourTest` 4/4, `KpiAreaTest` 19/19, `OnTimeCheckTest` 7/7, `LotsTest` 14/14. Tier 1: `python-unit` 394, `web.test.sh` rc 0, `warehouse-readme.test.sh` 0 fails.
- "The README check": `python3 -I ci/readme.py check` as `static-checks.sh` runs it reads `release/steps`, which holds `0` by rule, so it SKIPs all 62 step-1 markers (parts 51, 52 and 58 alike) and exits 0 whatever they state. The check that holds the figures of the step-1 parts is the same program on a copy with step 1 on, which `ci/tests/warehouse-readme.test.sh` runs (every `ci/tests/*.test.sh` runs in CI tier 1). Observed: the 113 marker value changed to 112 in the real part makes that test red (its base copy FAILs naming `sales.late-orders.on-or-before`, states 112, file says 113) and `readme.py check` on a copy with step 1 on exit 1, while the shipped invocation stays exit 0 with 62 SKIP lines. Nothing to fix in this story's tests; see Issues in the QA report.
- mutation (AC1, stack half): `guide.ts` `event: taskCheckLoaded(4)` to `(3)`, rebuilt screen on `q84` -- observed red: `warehouse-task.spec.ts` test 2 (step 8 not `done`: `toHaveClass`), 4 passed.
- mutation (AC2, Chromium half): `[openOnArrival]="row.checked === openName"` removed from `warehouse-check.component.html`, rebuilt screen -- observed red: `warehouse-task.spec.ts` test 2 (the late definition open on arrival), 4 passed.
- mutation (AC3, instance half): `ExpiredStockKpi` `ExpectedLotsFigure` to `stock.expired.units`, class loaded into `q84` -- observed red: `TaskFourTest` 2 of 4 failed (`TestTaskFourHasFiveRowsInGridOrderEachMatchingTheReadme`, `TestTheExpiredAnswerNeedsBothFigures`) and `task-four.test.sh` (`Expired stock ... README 5091|5091 ... the file says 8|5091`); reloaded, 4/4 and 0 fails.
- mutation (AC4, Chromium half): `routes.ts` `taskCheckRoute({` to `({`, rebuilt screen -- observed red: `warehouse-task.spec.ts` test 5 (guide hidden: `toHaveCount`), 4 passed.
- mutation (AC6, the real part): `58-warehouse-kpis.md` 113 to 112 -- observed red: `warehouse-readme.test.sh` (4 FAIL lines) and `readme.py check` with step 1 on; restored by copy.
- mutation (AC8, live half): `Lots.IsProduct` joined with `_ part _` in the loaded class on `q84` -- observed red: `LotsTest` `TestAHostilePartAnswersUnknownPartWithNoSqlError` (13 of 14 pass) and `lots.test.sh` row `(d)` (answered 500 `internal`); reloaded, 14/14 and 0 fails.
- mutation (AC9): `DemoSetting.Name` `demo` to `guest` -- observed red: `test_readme_lots.py` (1 failure; the README's `demo` no longer equals the source); the demo test's expected name `demo` to `sam` -- observed red: `demo.spec.ts` (`expect(served.name).toBe`, Expected sam, Received demo, on `q84d`); a command that still starts with `demo:` but also shows `"sam:` (`next-expiring-check.component.ts`, rebuilt screen, `OCD_SCREEN_USER` unset) -- observed red: `demo.spec.ts` "the command shows the local account sam"; the command showing `sam` as its account -- observed red on the first assertion.
- AC5 and AC7 keep the implement report's observed mutations (no inference was recorded for them).
- Platform notes: a restore of a stack failed after a root-owned file was copied into its volume with `docker cp` (`before-start.sh` could not remove `/durable/iris.old`); that is a test-method artifact, cleared with a literal `rm -rf` as root in the container, and the restore then passed. Use `chown` after a `docker cp` into a stack's volume.

### Review stage (2026-12-05)

Each mutation was applied to the file in this tree, run, and restored by copy; the `git diff` hash was unchanged afterwards.
- mutation (AC6, the review's new assertion): `58-warehouse-kpis.md` ", with no second sign-in." to ", with a second sign-in." -- observed red: `warehouse-readme.test.sh` "the part does not say how the dashboards open" (rc 1).
- mutation (AC3, the review's after-reset guard in `dashboards.sh`): simulated, not run on a stack. The tier 2 script's other-data PASS line, fed to the new `grep`, does not match, so the case FAILs. On the review's `--dashboards` run the line matched fresh and after the reset.
- mutation (Design Note 15, `warehouse-check.spec.ts`): `this.loaded.set(false)` removed from the catch of `load` -- observed red: "takes the Definitions, the link and the muted line away when a later load fails" (1 failed); the catch's `request === this.requests` guard removed -- observed red: "keeps the Definitions, the link and the muted line when a load that a later one overtook fails after it" (1 failed).
- mutation (the `under` slot on a check that compares nothing): the table shows `under` only beside a mark -- observed red: `task-check.spec.ts` "stands it where the mark would stand when nothing is compared: after the two answers" (1 failed).
- mutation (part 52 with step 1 on): the marker key of a too-soon row's units in `52-lots.md` changed to another skipped lot's -- observed red: `test_readme_lots.py` `ReadmeLotsMarkers` only (the other 7 tests stay green).
- Runs after the patches:
  - Tier 1: `python-unit` 395 tests; `npm run lint`; `npm test` (421 Vitest tests); `static-checks.sh`; `readme.py check`; `readme.test.sh`; `warehouse-readme.test.sh` (43 PASS, 0 fails); `package-files.test.sh`; `kpi-one-reader.test.sh`.
  - `ci/install-tier.sh --tree <release tree of the patched working tree> --dashboards`: rc 0. Task check 4 compared, fresh and after the reset; `warehouse-task.spec.ts` passed both times; `task_checks_seconds` 0.13 s after the reset; `dashboards_seconds=267`; its stack was removed.

## Auto Run Result

Status: done
Blocking condition: none

**Implemented.** Task 4 of `GET /v1/kpis/task-checks` serves five rows (expiring share, expired lots and units in one row, late sales orders, overdue shipments, revenue total). Guide step 8 and task check 4 are in `web/src/app/warehouse/`, with a "Definition" per row (late open on arrival) and the dashboard link and muted line under the rows. A compared check with no rows is a mismatch on the screen and in `mark_rows`. The ruled figure `sales.late-orders.on-or-before` is added (113 and 149), and the README part is rewritten. U-56 and U-63 have their tests.

**Files changed.**
- `src/OcuDocket/Ops/*Kpi.cls` (five), `Text/Warehouse.cls`: `Task = 4`, expired `CheckRows` and `ExpectedOf`, revenue `CheckRows`, six catalog keys.
- `python/ocudocket/{marks.py,engine/figures.py}`, `expected/supplied/*/step-1-engine.json`: the zero-rows rule; the additive figure (`+` lines only).
- `web/src/app/{warehouse,task-check,shell,kpi}/**`: step 8, the view, `under` slot, `openOnArrival`, `pre-line`, `checkSummary`.
- Tests: `TaskFourTest`, `LotsTest`, `task-four.test.sh`, `lots.test.sh`, `warehouse-task.spec.ts`, `demo.spec.ts`, `next-expiring.spec.ts`, `guide.spec.ts`, the Vitest specs, and the Python tests (`test_task_four_source`, `test_lots_source`, `test_readme_lots`, `test_marks`, `test_engine_sales`, `test_sales_kpi_sources`).
- `docs/readme/{58-warehouse-kpis,52-lots}.md`, `ci/tests/{warehouse-readme,package-files}.test.sh`, `ci/install-tier/{dashboards,demo}.sh`, `.github/workflows/ci.yml`.
- Footprint extension beyond the spec's list: `ci/install-tier/demo.sh` (the fourth demo test and `OCD_SCREEN_STACK`).

**Review.** Four layers, 32 findings: patches applied 2 (the allow-list regex now allows a space and any case; the demo count grep is anchored), deferred 0, rejected 30 with their reasons in the Triage Log. No high or medium finding.
- Follow-up review recommended: false (no patched high, fewer than two patched medium).

**Verification performed.**
- Static, catalogs, layers and clock checks pass; `python-unit` 394 tests; `readme.py check`, `warehouse-readme`, `readme`, `web` (418 Vitest tests, generators, lint), `kpi-one-reader`, `package-files` pass.
- On stack `k84` (implementation pass): `TaskFourTest` 4/4, `LotsTest` 14/14, `KpiAreaTest` 19/19, `OnTimeCheckTest` 7/7; `task-four`, `lots`, `on-time`, `stock-kpis` and `kpis` tier 2 scripts 0 fails; `warehouse-task.spec.ts` 5/5; `next-expiring.spec.ts` 8/8; `k84` taken down.
- `tier.sh 2` passes (57 classes, 490 methods, 9 scripts); install tier `--dashboards`, `--demo`, `--screen`, `--on-time` all rc 0. After the two review patches, tier 1 and `--demo` were run again and pass.
- A-8: `task_checks_seconds` 0.30 s first call, 0.08 to 0.15 s after.

**Residual risks.**
- Some Rule 19 mutation halves are labelled inference or not run (the AC1 stack half, AC2 and AC4 Chromium halves, AC3 instance half, AC9 expected name); the `## Verification` lines say which.
- The `--screen` extra (about 5 s) and `--demo` extra (about 20 s) behind the `install-probes` 80 and `install-refusals` 38 minute timeouts are inferences (no baseline run).
- The U-63 test turns step 1 on for itself and restores the step list; the `OCD_SCREEN_USER` local-account half is not asserted on the install tier.
