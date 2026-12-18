---
title: 'Story 8.3: Open IRIS BI dashboards whose figures agree with the tiles'
type: 'feature'
created: '2026-12-05'
status: 'done'
baseline_revision: 'd154faf456a56359991bae7f9c7dcbdaf31e05e6'
baseline_commit: 'd154faf456a56359991bae7f9c7dcbdaf31e05e6'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-8-context.md'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-8-2-show-late-sales-orders-revenue-by-basket-and-overdue-shipmen.md'
  - '{project-root}/ci/install-tier/on-time.sh'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Task 4 and FR-29 ask for IRIS BI dashboards over OcuDocket's own cubes, opened from Sam's screen, whose figures agree with the KPI tiles. No dashboard, pivot or way in exists yet. No browser has rendered a named dashboard or counted its license units, and DW-55 is untested. The KPI reader item (U-54) refuses nothing on its own.

**Approach:**
- One container class in `OcuDocket.BI` holds the dashboard named by `calls.dashboard.name` ("OcuDocket KPIs") and one pivot for each warehouse tile, over the five own cubes. The supplier figures come from Epic 5's `OcuDocketOnTime`. Compiling the package loads them, so a fresh install and a reset need no manual step.
- A new area folder `web/src/app/warehouse/` adds the "Dashboards" view entry. It opens the dashboard viewer under `/csp/sc` in a new tab.
- Tier 2 tests read each pivot's query and find its cells equal to the tiles. A new install-tier case runs them on a fresh step 1 stack, together with a Chromium spec. The spec renders the dashboard, records its license units, runs the DW-55 sequence, and repeats after a reset.
- The KPI reader refuses any message other than a well-formed KPI read.

## Boundaries & Constraints

**Always:**
- Every pivot names an `OcuDocket*` cube of `src/OcuDocket/BI/`. The supplier pivot reads `OcuDocketOnTime`. The level members and measures are exactly those the KPI declarations read (8.2 Code Map, Epic 5's `OnTimeKpi`).
- Each pivot is in manual mode (`userMDX`), so the viewer runs exactly the query the tests run.
- The dashboard's full name is `OcuDocket/` + the catalog value of `calls.dashboard.name` + `.dashboard`.
- Widget titles and pivot names are the tiles' existing catalog `.name` texts. No new sentence is written into a dashboard.
- The screen builds the viewer address only from catalog strings. The viewer path and the label "Dashboards" go in `OcuDocket.Text.Warehouse`, and the name comes from `calls.dashboard.name`, URL-encoded.
- The entry shows with the guide on and hidden, under the area feature `kpis`.
- The sign-in group test passed (E-120), so no account line stands under the entry (UX-DR83, upstream-changes.md:137).
- Dashboards open as `sam` (only `OcuDocket_User`) with no second sign-in after the screen's token sign-in. The Analyzer, the Architect, `EnsPortal.ProductionConfig.zen` and the system pages answer 403.
- The KPI reader answers only `OcuDocket.Product.KpiReadRequest` whose `Reads` is a JSON array of objects, each with exactly the string keys `name` and `dimension`, the name `Ocu` and letters and the dimension letters and digits. Any other message or shape is refused with one fixed text, and nothing is sent to the product.
- Browser and install checks run only on throwaway `ci/stack.sh` stacks.

**Never:**
- Edit any role, any web application, `module.xml`'s applications or `Ops/UserRole.cls`. If an AC needs such a change, HALT with `intent gap` naming the AC.
- Use a shipped cube, or define a second on-time cube or KPI.
- Use KPI listings, the Analyzer or the Architect (Workbench) at run time, or a pivot that opens in the Analyzer.
- Edit `src/OcuDocket/Flow/**`, `Store/**`, `contract/**`, `release/steps`, `ci/seams.txt`, `Api/Kpi.cls`, `Product/Kpis.cls`, `Ops/KpiDeclaration.cls` or Epic 5's on-time files.
- Set `Task`, add task check 4, the guide step or README text (Story 8.4), or touch Superset (8.5, 8.6).
- Add a build loop: the cubes are built only by the install's recompute and by `DeclaredKpis.Ready` in tests.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Fresh install | `OCUDOCKET_STEPS=1`, supplied data, as-of 2026-12-11 | The dashboard and its 6 pivots exist. Each pivot's cells equal the `GET /v1/kpis` tile as `sam`: expiring 64,569 of 122,783 (52.6%); expired 8 lots, 5,091 units; late 94; overdue 18; revenue $361,968.39 and each basket line; each supplier's on-time and delivered counts and share | No error expected |
| Open from screen | `sam` signed in by token, home view, guide on, then hidden | "Dashboards" in Other views, with "Opens in a new tab." and `external-link`, and nothing under it. It opens the viewer for `OcuDocket/OcuDocket KPIs.dashboard` in a new tab, with no sign-in form, and every widget renders | No error expected |
| Portal 403s | `sam` signed in on `/csp/sc` | Viewer with the dashboard named 200; Analyzer, Architect, production configuration, `/csp/sys/` pages 403 | — |
| License units | Before and after opening the dashboard tab | Units read, settled with a control (E-122), with holders: the page session's unit held by `sam@<address>` is recorded in the addendum | Unread units fail the row |
| DW-55 | Dashboard open; then a Bearer `GET /v1/status` as `sam` from the same address; then HTTP Basic as `sam` | After each call: units and holders recorded, and the dashboard reloaded in its tab still renders with no sign-in form | If it asks for a sign-in, record the measurement, then stop with `## Clarification Needed` |
| After a reset | `ci/stack.sh restore` on the same stack | The same pivot checks and spec pass again | — |
| Reader refuses | `Ens.StringRequest` to the reader; `Reads` = `"x"`, `{}`, `[1]`, `[{"name":"OcuX","dimension":"","extra":1}]`, `[{"name":"Plain","dimension":""}]` | An error status with the reader's fixed refusal; no `scbi/v1` call is made | — |
| Reader reads | A valid read through `KpiGate.Read`, and `GET /v1/kpis` as `sam` over HTTP | The same values as before; `kpis.test.sh` passes | — |

</intent-contract>

## Code Map

- `src/OcuDocket/BI/OnTime.cls` -- Epic 5's cube `OcuDocketOnTime`: `[Supplier].[H1].[Supplier]` (Name property), `[OnTime].[H1].[OnTime].&[OnTime]`, `[Delivery].[H1].[Delivered].&[Delivered]`, measure `Shipments`. Read only.
- `src/OcuDocket/BI/Inventory.cls`, `SalesOrders.cls`, `SalesLines.cls`, `SupplyShipments.cls` -- the four Epic 8 cubes. Members and measures are listed in the 8.2 Code Map (`Expiry.H1.Status` Within21/Expired/Later/None, with `Units` and `Lots`; `Late.H1.Status`, `Orders`; `Basket.H1.Basket`, `Revenue`; `Overdue.H1.Status`, `Shipments`). None sets a `resource`.
- `src/OcuDocket/Ops/{ExpiringStock,ExpiredStock,LateSalesOrders,OverdueShipments,RevenueByBasket,OnTime}Kpi.cls` -- the `Conditions`, `Measure` and dimension of each pivot to mirror. The KPI names are `OcuExpiringUnits`/`OcuStockUnits`, `OcuExpiredUnits`/`OcuExpiredLots`, `OcuLateSalesOrders`, `OcuOverdueShipments`, `OcuOrderedRevenue` (`Basket`) and `OcuOnTime`/`OcuOnTimeDelivered` (`supplier`).
- `irislib/%DeepSee/UserLibrary/Container.cls:11-58` -- `XData Contents` (namespace `http://www.intersystems.com/deepsee/library`). Compiling it calls `%DeepSee.UserLibrary.Utils.%ProcessContainer(class,1)`, which replaces items. It catches an error on one item, prints it and counts it, and the compile still succeeds (`Utils.cls:1101-1108`), so a test must check that every item exists. Nothing removes the items on uncompile (unconfirmed).
- `irislib/%DeepSee/Dashboard/Pivot.cls` -- `pivot` element: `cubeName`, `manualMode`/`userMDX` (:184-188; child-element spelling unconfirmed), `%GetBaseMDX()` (:851). `PUBLIC=0`. Folder items: `irislib/%DeepSee/UserLibrary/FolderItem.cls` (`name`, `folderName`, `title`, `shared`, `public`, `resource`; full name `folder/name.type`).
- `irislib/%DeepSee/Dashboard/Definition.cls`, `Widget.cls`, `irislib/%DeepSee/Component/Widget/pivot.cls:69` -- `dashboard` with `widget type="pivot" subtype="barChart|columnChart|pivot" dataSource="OcuDocket/<pivot>.pivot"`.
- `irislib/%DeepSee/UserLibrary/Utils.cls` -- `%OpenFolderItem` (:213), `%FolderItemExists` (:232: 1 visible, 2 not visible to this user).
- `irislib/%DeepSee/ResultSet.cls` -- `%ExecuteDirect` (:127), `%GetOrdinalValue` (:2371), `%GetOrdinalLabel` (:2445), `%GetRowCount`/`%GetColumnCount`. Precedent: `src/OcuDocket/Test/Product/KpiFixture.cls:263-273` `MdxValue`.
- `irislib/%DeepSee/UserPortal/standardPage.cls:23` (viewer `RESOURCE` `%DeepSee_Portal`), `irislib/%DeepSee/UI/Analyzer.cls:10`, `Architect.cls:17`, `irislib/EnsPortal/ProductionConfig.cls:25` -- `irislib/%ZEN/Controller.cls:25-62` answers 403 on a missing resource. E-106 measured 200 on the viewer for `sam` (`%Ens_Portal:U` only) with no dashboard named. With one named, this story confirms it.
- `src/OcuDocket/Text/Calls.cls:30` -- `calls.dashboard.name` "OcuDocket KPIs" (Story 2.4's catalog; read, not edited). `src/OcuDocket/Text/Views.cls` -- `views.entry.new-tab` already holds "Opens in a new tab.".
- `src/OcuDocket/Text/Warehouse.cls` -- this epic's catalog (`Step 1`); the tile `.name` entries live here, and in `OcuDocket.Text.OnTime` for on-time.
- `web/src/app/shell/area.ts:17-33,50` -- `VIEW_ENTRY_ORDER.dashboards` 30, `ViewEntry {order, label: StringKey, opens: {newTab}, under?}`. `web/tools/gen-areas.mjs` picks up any `web/src/app/<folder>/area.ts`. `web/src/app/other-views/view-entries.component.html:7-11` already draws the new-tab note and `external-link`. No area declares an entry yet. Precedent for an address built from catalog strings: `web/src/app/lots/next-expiring-check.component.ts:60`; `fill` is in `web/src/app/shell/text.pipe.ts:9`.
- `web/browser/stack.ts` -- `session()` (stack session lines `RES ...`) and `signIn(page)`. `web/browser/on-time.spec.ts` and `guide.spec.ts` are the models (guide hide: `guide.strip.hide`). No spec opens `/csp/sc` yet.
- `ci/install-tier/lib.sh:113-215` -- `lu_sample`, `lu_settle`, `lu_control_account`, `lu_control`, `lu_holders`, `portal_sign_in`, `portal_page`. `ci/install-tier/adapter.sh:167-183` -- the existing 403 list (no dashboard named).
- `ci/install-tier/on-time.sh` -- the model for a fresh step 1 case: tier 2 fresh mode, browser spec, `ci/stack.sh restore`, again, down, `*_seconds`. `ci/install-tier.sh:5,15,25,71,119,146` -- case flags. `ci/tests/install-tier-cli.test.sh:28,38` and `ci/tests/package-files.test.sh:19-21,308` pin the cases and the `install-probes` timeout. `.github/workflows/ci.yml:195-253` -- `install-probes` (65 min, arithmetic in its comment).
- `src/OcuDocket/Product/KpiReader.cls` -- MessageMap maps only `KpiReadRequest` to `Read`, there is no `OnMessage`, and a bad `Reads` throws inside `Read`. `KpiReadRequest.cls` (`Reads` JSON text), `KpiGate.cls` (`Read`, `OnProcessInput`; `Production.CreateService` gives a service whose `SendRequestSync` can send another message type in a test).
- `ci/tier2/kpis.test.sh:99,148-161` -- the real HTTP test as `sam` (Basic) of `GET /v1/kpis`, and the reader's jobs as `_Ensemble`. `ci/tests/kpi-one-reader.test.sh` -- the tier 1 pins of the one reader.
- `src/OcuDocket/Test/BI/StepOneCase.cls`, `Reference.cls` (`Raw`, `Members`, `Tile`, `FileFigures`) -- the tier 2 base and helpers. `ci/tier2/stock-kpis.test.sh` / `on-time.test.sh` -- the HTTP models (fresh mode `OCD_ON_TIME_FRESH`).
- `python/tests/test_sales_kpi_sources.py` -- the model for a tier 1 source pin.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- §2 "Sign-in, roles and license units" (E-24, E-67, E-106, E-120, E-122); §3 "Not tested" (:256-257, :263); the last E-id is E-131.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/BI/Dashboards.cls` -- NEW. Extends `%DeepSee.UserLibrary.Container`, with `DependsOn` the five cube classes.
  - `XData Contents` holds folder `OcuDocket`, and the dashboard `OcuDocket KPIs` (shared, public, no owner, no resource) with 6 pivot widgets, each a chart subtype.
  - It holds 6 pivots in manual mode, one per tile, each named and titled with the tile's catalog `.name`:
    - expiring: `Units` by `Expiry` member, with the total;
    - expired: `Lots` and `Units` of `&[Expired]`;
    - late: `Orders` by `Late` member;
    - overdue: `Shipments` by `Overdue` member;
    - revenue: `Revenue` by `Basket`, with the total;
    - on-time: on `OcuDocketOnTime`, `Shipments` of `&[OnTime]` and of `&[Delivered]` by `Supplier`.
  - Class methods: `FullName()` (from `calls.dashboard.name`) and `Pivots()` (the full pivot names).
- `src/OcuDocket/Text/Warehouse.cls` -- add `warehouse.dashboards.entry` "Dashboards" (UX-DR83) and `warehouse.dashboards.viewer` "/csp/sc/_DeepSee.UserPortal.DashboardViewer.zen?DASHBOARD=OcuDocket/{name}.dashboard". There is no figure literal.
- `web/src/app/warehouse/area.ts` -- NEW area with feature `kpis` and `entry {order: VIEW_ENTRY_ORDER.dashboards, label: 'warehouse.dashboards.entry', opens: {newTab}}`. The address is `fill` of the viewer entry with the URL-encoded `calls.dashboard.name`. There is no `under`.
- `web/src/app/warehouse/area.spec.ts` -- NEW unit test. It checks the entry's order, label key, the new-tab address equal to the catalog-built one, and no `under`.
- `src/OcuDocket/Product/KpiReader.cls` -- add `OnMessage`, which refuses every message the map does not route, with `Parameter NotTheReadMessage`. In `Read`, check the `Reads` shape (Always) before `Kpis.Read`, so a bad shape is refused, never thrown.
- `src/OcuDocket/Test/Product/KpiReaderTest.cls` -- NEW tier 2 test, one method per Matrix "Reader refuses" input. It also checks that a valid read through the gate equals `Kpis.Read`. The refusal is sent through the running item.
- `src/OcuDocket/Test/BI/Pivots.cls` -- NEW helper (not `*Test`). `Cells(fullName)` opens the pivot (`%OpenFolderItem`), runs the query the viewer runs, and returns `{columns, rows:[{label, values}]}`.
- `src/OcuDocket/Test/BI/DashboardsTest.cls` -- NEW tier 2 test, extending `StepOneCase`. It checks:
  - the dashboard and every pivot exist (`%FolderItemExists` = 1), and each widget's `dataSource` is one of `Pivots()`;
  - each pivot's cube is an own cube, and the supplier pivot is `OcuDocketOnTime`;
  - the cells equal `Reference.Raw`/`Members`;
  - each tile's figure from `Reference.Tile` equals the `Formatter` form of the cells, including the share and each basket and supplier row.
- `ci/tier2/dashboards.test.sh` -- NEW tier 2 script. As `sam`, it calls `GET /v1/kpis` and reads `Pivots.Cells` in a session, and compares as the Matrix says. It signs in on `/csp/sc` as `sam` (curl form, as `lib.sh portal_sign_in`) and checks the 200 and 403 list with the dashboard named. With `OCD_DASHBOARDS_FRESH=1`, it builds nothing and calls no `Ready`.
- `web/browser/dashboards.spec.ts` -- NEW Chromium spec:
  - the entry with the guide on, then hidden, with no line under it;
  - click, then the new tab is the viewer with the named dashboard: no `IRISPassword` field, and every widget title shows;
  - license units and holders before and after (`session()` with `$SYSTEM.License.LUConsumed()` and `%SYSTEM.License:UserList`, settled, with the control from E-122);
  - **DW-55:** after the dashboard renders, a Bearer `GET /ocudocket/api/v1/status` as `sam` (the tab's token) and then one with HTTP Basic, both from the same address. After each call it reads the units and holders and reloads the dashboard tab, which must render again with no sign-in form.
  - It prints `dashboard_units_before=`, `_open=`, `_after_bearer=`, `_after_basic=` and the holders.
- `ci/install-tier/dashboards.sh` -- NEW case `--dashboards`, modelled on `on-time.sh`. On one fresh stack with `--env OCUDOCKET_STEPS=1`, it runs:
  1. the status as `sam`;
  2. `dashboards.test.sh` in fresh mode;
  3. `dashboards.spec.ts`;
  4. `ci/stack.sh restore`, then steps 2 and 3 again;
  5. down.
  It prints `dashboards_seconds=` (and to `$GITHUB_STEP_SUMMARY`).
- `ci/install-tier.sh`, `ci/tests/install-tier-cli.test.sh` -- add the flag `--dashboards`, its usage text and its case.
- `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh` -- add the `--dashboards` step to `install-probes` and raise `timeout-minutes` by its measured share (DW-121, the comment's arithmetic). Update the pins.
- `ci/tests/kpi-one-reader.test.sh` -- add a pin: `ci/tier2/kpis.test.sh` exists, calls `/v1/kpis` with `-u sam:`, and checks the reader's `_Ensemble` jobs (U-54 regression test). Add a mutant.
- `python/tests/test_dashboards_source.py` -- NEW tier 1 test. It reads `Dashboards.cls` and checks:
  - the dashboard name equals `calls.dashboard.name`;
  - every pivot `cubeName` is an `OcuDocket*` cube defined in `src/OcuDocket/BI/` (none shipped);
  - widget titles and pivot names are catalog `.name` texts;
  - exactly one cube is over on-time, and one `OcuOnTime` declaration exists;
  - no file under `src/` or `web/src/` names `_DeepSee.UI.Analyzer`, `_DeepSee.UI.Architect` or the Workbench.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- add the next free E-ids under §2:
  - the dashboard rendered in Chromium, with its units, holders and seconds;
  - the DW-55 result;
  - the 200 and 403 list with the dashboard named.
  Strike the two §3 lines this story tests and add a §6 row for the Confirm item's step 1 part. The proxy parts stay with step 2a.

**Acceptance Criteria:**
- Given the container, when the package compiles on a fresh install, then the dashboard named by `calls.dashboard.name` and its 6 pivots exist over own cubes only. The supplier figures come from `OcuDocketOnTime`, with no second on-time cube or KPI, and nothing runs the Workbench, the Analyzer or the Architect.
- Given a fresh step 1 install, when `dashboards.test.sh` runs in fresh mode, then every pivot cell for the as-of date equals the `GET /v1/kpis` tile figures as `sam` (the Matrix's fresh row), and `DashboardsTest` passes on a `Ready` stack.
- Given `sam` (only `OcuDocket_User`), when it opens the named dashboard under `/csp/sc`, then the viewer answers 200, and the Analyzer, the Architect, production configuration and system pages answer 403. No role, application or `module.xml` application changed.
- Given the home view, guide on or hidden, when it loads, then "Dashboards" stands in Other views with "Opens in a new tab." and `external-link`, with nothing under it, and opens the named dashboard in a new tab.
- Given Chromium on a fresh stack, when `dashboards.spec.ts` runs, then the dashboard renders, its license units and holders are printed, and they are recorded in the addendum with the DW-55 result.
- Given `ci/stack.sh restore`, when the screen answers again, then the fresh-mode checks and the spec pass as before the reset.
- Given the KPI reader (U-54), when it receives any request other than the fixed KPI read, then it refuses it (`KpiReaderTest`). `ci/tier2/kpis.test.sh` still passes as `sam` over HTTP, and `kpi-one-reader.test.sh` pins it.

### Review Findings

Code review of 2026-12-05 (`bmad-code-review`, full mode, baseline `d154faf`, committed diff plus QA's working-tree change). Each entry: severity, fix-risk, footprint, spec-status.

- [x] [Review][Patch] HIGH: the BI container calls the Text layer, which the spine's layer graph does not allow (Design Paradigm: "A call against an arrow is a defect"; AD-1). `FullName()` and `Pivots()` render catalog keys through `OcuDocket.Text.Renderer`, and only tests call them. Fix: move both into the test helper `OcuDocket.Test.BI.Pivots` (as `DashboardName()` and `Names()`); the container keeps `Parameter Folder`. Applied, with a tier 1 pin (`test_the_container_calls_no_layer_but_bi_and_core`), since `ci/layers.py` checks only AD-1's crossings, not the graph. Fix-risk low (two test-only methods move); in-story; clear (the Tasks line placed them on the container, but no AC names them, and a spec line cannot override the spine). [src/OcuDocket/BI/Dashboards.cls:33-46]
- [x] [Review][Patch] MED: the six `svg` elements that `expectRendered` counts are the viewer's hidden PREVIEW watermarks, one per widget, not charts (QA). So "each widget draws its chart" could not fail on a missing chart, the chart figures were read once with no wait, and the render after the Bearer reload rested on the titles alone. E-132 and E-133 record "six charts (six `svg` elements)". Fix: `expectRendered` polls the viewer's chart components until six hold a series of values (labelled as that, not as a drawn chart); the figures are read after the open and after each reload and compared with the tiles at the end; the addendum's wording is corrected. Fix-risk low; in-story; clear. Lead question answered: the svg assertion goes. [web/browser/dashboards.spec.ts:98]
- [x] [Review][Patch] MED (Rule 2): `kpi-one-reader.test.sh`'s new `mutant_replace` and `mutant_rename` repeat `mutant`'s copy, run, assert and clean-up body; Design Note 16 says they extend it. Fix: one shared copy step and one shared verdict step. Fix-risk low; in-story; clear. [ci/tests/kpi-one-reader.test.sh:88-122]
- [x] [Review][Patch] MED (Rule 19): AC5's "its license units and holders are printed" had no check: `dashboards.sh` passed the spec without any `dashboard_units_` line. Fix: each pass requires the four `dashboard_units_<state>=<digits>` lines. Fix-risk low; in-story; clear. [ci/install-tier/dashboards.sh:55-63]
- [x] [Review][Defer] MED: license units of dashboard sessions are unexplained: about six `sam` sign-ins from one address exhausted the license (viewer 503, "License limit exceeded", QA), E-132 saw no `sam` unit for the tab, E-120 saw one for a page session, and AD-16 says one unit per account and address. Product-reachable on the demo, where every visitor comes from the proxy's one address. [addendum.md E-132] -- deferred: DW-251 `routed owner=18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo` (out-of-footprint: the demo's session counts and the AD-16 sentence; fix-risk med)
- [x] [Review][Patch] LOW: QA's results never reached the addendum: the tab's own session refused the five pages with 403, the chart figures equal the tiles, and the 503 (DW-251). Fix: E-132 and E-134 carry them and section 3 lists the 503. Fix-risk low; in-story; clear. [addendum.md E-132, E-134, section 3]
- [x] [Review][Patch] LOW: section 3's DW-55 line was struck, but E-133 says the case it asks about (a call that takes a held unit away) was not observed, because the tab held no unit. Fix: reword it and keep it open. Fix-risk low; in-story; clear. [addendum.md section 3]
- [x] [Review][Patch] LOW: the supplier chart check compared the on-time and delivered pairs as a sorted set, so counts drawn under the wrong supplier passed. Fix: each supplier's pair is read at its own label. Applied: the supplier chart is a pivoted bar chart, whose `getXLabelText` answers the positions 0 to 5, so `chartsOf` reads the category labels of a pivoted chart with `getYLabelText` (the names, cut with "..."), which is why the earlier check sorted the pairs. Fix-risk low; in-story; clear. [web/browser/dashboards.spec.ts:197-200]
- [x] [Review][Patch] LOW: `dashboards.test.sh` claims that every cell the reference file names equals the file, but it skips the units on hand and the suppliers; `DashboardsTest` skips the units on hand and the revenue. Fix: both compare the units on hand, `DashboardsTest` also the revenue, and the script's header names what it compares. Fix-risk low; in-story; clear. [ci/tier2/dashboards.test.sh:10-12, src/OcuDocket/Test/BI/DashboardsTest.cls:220-235]
- [x] [Review][Patch] LOW: the tier 2 viewer row passes on any 200 page with no sign-in form, and the viewer answers 200 for a missing dashboard too (it renders its own error), yet the row says "with the named dashboard". Fix: the row also requires the six widget titles in the page. Applied: measured on a stack as `sam`, the viewer's page holds each title 6 times for the named dashboard and 0 times for a missing one, both 200. Fix-risk low; in-story; clear. [ci/tier2/dashboards.test.sh:274-277]
- [x] [Review][Patch] LOW: no tier 1 pin ties the folder in the catalog's viewer address to the container's `Folder`, or the dashboard's `title` to `calls.dashboard.name`. Fix: two assertions in `test_dashboards_source.py`. Fix-risk low; in-story; clear. [python/tests/test_dashboards_source.py:96-101,178-183]
- [x] [Review][Patch] LOW: the tier 2 checker would stop on an empty cell (a supplier with no on-time shipment in another dataset): `Decimal("")` raises. Fix: an empty cell is 0, as `DashboardsTest` reads it. Fix-risk low; in-story; clear. [ci/tier2/dashboards.test.sh:115-116]
- [x] [Review][Patch] LOW: `test_dashboards_source.py`'s `Parameter` pattern misses a typed parameter (`Parameter KpiName As STRING = ...`), so such a second `OcuOnTime` declaration would escape the one-declaration check. Fix: allow an optional `As <type>`. Fix-risk low; in-story; clear. [python/tests/test_dashboards_source.py:37-39,154]
- [x] [Review][Patch] LOW: `area.spec.ts` asserts that the address built by replacing `{name}` with the encoded name contains the encoded name, which holds by construction. Fix: drop the line. Fix-risk low; in-story; clear. [web/src/app/warehouse/area.spec.ts:28]

**Rejected** (one line each):
- Blind Hunter, Edge Case Hunter, Verification Gap, Acceptance Auditor: the spec's Auto Run Result, Design Note 19 and the earlier triage row still describe the svg count and the residual risks before QA -- the fix is an edit of the spec under review; the patches above supersede Design Note 19's svg sentence.
- Blind Hunter: a step 0 install also loads the dashboard -- by-design, Design Note 1 (no screen entry leads to it on step 0).
- Acceptance Auditor: a subclass of `KpiReadRequest` would reach `Read` -- theoretical: no subclass exists, and `Read` checks its `Reads` all the same; real only if one is added.
- Edge Case Hunter: an empty MDX axis gives a phantom row in `Pivots.Cells` -- low and unlikely: every pivot lists members that the data has; the fix is a guard.
- Edge Case Hunter: two chart categories cut to the same prefix -- low: the six suppliers' cut labels differ (read on a stack), a wrong match compares another category's value and turns the spec red, not green, and the fix is a guard.
- Edge Case Hunter: a revenue cell with more than two decimals -- low: the summed values have cents only, and the spec was green; the fix is rounding logic.
- Edge Case Hunter: a sub-folder under `src/OcuDocket/BI/` makes the source test error -- it fails loudly; the fix is a guard.
- Edge Case Hunter: a `mutant_replace` whose text is absent is reported as "did not go red" -- it still fails loudly.
- Edge Case Hunter: `addendum.test.sh` counts skeleton rows by E-id -- a later story that re-answers a skeleton row with new E-ids only would see a loud "14 rows" red; the robust form (from the spine's table) failed 6 rows in the implement review.
- Edge Case Hunter: commit f831ea7 says the units are pinned -- merged into the AC5 patch above (a commit message is not edited).
- Verification Gap: `KpiReaderTest` exercises the code the running item loaded -- no project path loads code into a running stack without recreating its container (`ci/stack.sh reload`), the tier installs fresh, and no test of this story recompiles the reader; QA's manual mutation restarted the item (lead question answered).
- Verification Gap: the AC1 existence clause and the AC3 200 clause have no mutation line of their own -- Rule 19 asks one per AC, and AC1 and AC3 each have theirs; the AC5 clause is the AC5 patch above.
- Verification Gap: the dimension rule `[A-Za-z0-9]*` is written in both `KpiReader` and `Kpis.Read` -- low: unifying it edits `Product/Kpis.cls`, which this spec's Never list forbids, and the rule is not expected to change.
- Verification Gap: the spec depends on license headroom left by earlier steps on one stack -- its header already requires a stack with nothing run after the install or a reset; the root cause is DW-251.

## Spec Change Log

## Review Triage Log

### 2026-12-05 -- Review pass
- verdicts: 35 findings -- high 0, medium 3, low 31, false 1, maybe-false 0
- findings:
  - `[medium]` `[patch]` Blind Hunter, Edge Case Hunter and Verification Gap (one root cause): the Chromium spec counts every `svg` of the page with `>=`, so it was never seen red on a blank chart -- the count is now exactly six (measured on the page: six charts and no other svg), and with the expired pivot's measure broken in a release-tree copy the spec went red (5 of 6), which is the AC5 mutation line added to `## Verification`; `--dashboards` then passed on the patched tree (`dashboards_seconds=258`).
  - `[low]` `[patch]` Blind Hunter, Edge Case Hunter (two rows): `WellFormedRead` used the pattern codes `A` and `AN`, which match letters outside A to Z, so such a name passed the shape check and got the product-side text -- it now uses `Kpis.NamePattern` and `[A-Za-z0-9]*` through `$Match` as `Kpis.Read` does (this also ties the two rules together, the Verification Gap's duplicate-rules note), and two asserts with a U+00E9 name and dimension were added to existing methods of `KpiReaderTest` (11 methods, unchanged; tier 2 green).
  - `[low]` `[patch]` Blind Hunter: the DW-55 conclusion read as if a call was seen to take a unit away -- E-133 and the section 3 line now say that the tab held no unit, so a unit taken away was not observable.
  - `[low]` `[patch]` Verification Gap: AC1's two source-pin clauses had no mutation line -- both applied and observed red, lines added; and a stale comment in `ci/tests/addendum.test.sh` ("a row after E-130") now says "after the last E-id".
  - `[low]` `[reject]` Blind Hunter: `dashboards.sh` scrubs the password with sed, which also hides the product name in the output -- the same scrub as `default.sh`; not worth a different mechanism.
  - `[low]` `[reject]` Blind Hunter, Edge Case Hunter: `dashboards.test.sh` leaves its scratch folder and the sign-out is the last step -- the same shape as `stock-kpis.test.sh`; the scratch is under `TMPDIR`; a killed run keeps a held unit only until the grace ends.
  - `[low]` `[reject]` Blind Hunter, Edge Case Hunter, Verification Gap: `Cell()` and the reference compare read a missing row, column or key as 0 -- the row counts and the supplier rows are asserted beside them, the reference file and the tile come from the same engine owner, and the tier 2 script fails on a missing key; no figure of the supplied data is 0.
  - `[low]` `[reject]` Blind Hunter: the 403 list lacks other dashboards, the BI portal home and the REST endpoints -- the list is the Matrix's own (the Analyzer, the Architect, production configuration, system pages); other dashboards of the product are not in the intent.
  - `[low]` `[reject]` Blind Hunter, Edge Case Hunter, Verification Gap: the `kpi-one-reader` pin is a text match (a comment would satisfy it) and tests `[]`, `null` and nested arrays are missing -- the pin follows the file's other pins; `[]` is a read of nothing and the nested forms are refused by the object check, which `TestReadsOfAnObjectIsRefused` and `TestAnArrayOfANumberIsRefused` exercise.
  - `[low]` `[reject]` Blind Hunter: `addendum.test.sh` hard-codes E-131 as the boundary of the skeleton rows -- deriving the set from the spine's Confirm table failed 6 rows of the test (the spine moved settled rows out), so the cutoff stays.
  - `[false]` `[reject]` Blind Hunter: the spec's Auto Run Result still read `ready-for-dev` -- the finalize step of this run rewrites it.
  - `[low]` `[reject]` Edge Case Hunter: no size limit on `Reads` -- the reader is reached only through the product's own API with fixed names; no user can send a long list.
  - `[low]` `[reject]` Edge Case Hunter: an empty `CellsOf` result raises <INVALID OREF> in `DashboardsTest` -- the test fails either way and names the pivot in the earlier assertions.
  - `[low]` `[reject]` Edge Case Hunter: the holders can change between settled samples -- they are printed for the addendum and no assertion rests on them.
  - `[low]` `[reject]` Edge Case Hunter: an empty session token is reported as a viewer mismatch -- the mismatch still fails the row.
  - `[low]` `[reject]` Edge Case Hunter: `grep -qi skipped` over the whole output may match other text -- the same line as `on-time.sh`.
  - `[low]` `[reject]` Verification Gap: AC3's "no role, application or `module.xml` application changed" has no test -- the observable is pinned by the 403 row with a mutation (the Analyzer granted), and the sentence is a negative that the diff shows (no such file is in it).
  - `[low]` `[reject]` Verification Gap: the substring compare of formatted numbers, `if counts is None: continue`, and a skipped reference check -- each passes today and fails on the AC2 mutation; the fresh script fails on a missing reference file.
  - `[low]` `[reject]` Verification Gap: the redundant `known` flag, and AC7's joint mutation of `OnMessage` and the shape check -- an equivalent branch and a mutation line that names both; each is also pinned by its own tests.
  - `[low]` `[reject]` Intent Alignment (three rows, descriptive): the figures are compared as the saved pivots' query and not read from the rendered widgets; the 200 and 403 list uses a portal-form session and not the screen's token cookie; the reader's refusal is shown through the running item and "nothing sent to the product" is inferred from the answer's text -- the spec's AC 2, 3 and 7 define these surfaces; they are residual risks, listed in the Auto Run Result.

## Design Notes

**Governing ADs:**
- AD-1: only `Product` calls the product; the BI container names cubes.
- AD-4: one KPI reader, raw values.
- AD-5: own cubes only, no shipped cube for any dashboard, built only by the recompute.
- AD-8: documented calls; dashboards under the product's application.
- AD-15: every word from a catalog.
- AD-16: dashboards under `/csp/sc` with IRIS BI on, `OcuDocket_User` holds the portal resource, no role or application edited, one unit per account and address, the sign-in group.
- AD-18: a screen area by folder.
- AD-21: `expected/` single source.
- AD-22: tier 2, browser and install tiers.
- AD-23: owners, stacks and the step switch.

Conventions: KPI read path (U-54), Step 1 calls (the dashboard name from `OcuDocket.Text.Calls`), Catalogs, Screen, Shared screen components, Service account (`OcuDocket_User` `%Ens_Portal:U`), Stacks, Test tiers and seams, KPI grid places. No AC contradicts an AD's Rule.

**Decided in-stage:**
1. **Container compiled with the package, not a step 1 declaration.** Cube classes compile on every install too, and the step switch acts on declarations. On a step 0 release no screen entry leads to the dashboards (the entry carries the feature `kpis`). A reset restores the saved copy, which holds the folder items. Reversal: move the XData to a step 1 declaration that calls `%ProcessContainer`.
2. **Manual-mode pivots.** The viewer runs `userMDX`, and the tests run the same text (through `%GetBaseMDX()` if it returns it outside a page, else `userMDX`; record which). An automatic pivot would let the levels and a stored `mdx` disagree.
3. **No new public text in IRIS BI.** Widget titles and pivot names reuse the tiles' catalog names. Member labels are the cubes' existing ones. The only new screen word is "Dashboards", which UX-DR83 fixes. The viewer path is in this epic's catalog, because the Screen convention allows no string outside a catalog. `OcuDocket.Text.Calls` (Story 2.4's) is read, not edited.
4. **No account line.** E-120 passed, so the AC's condition is false. A test asserts that nothing stands under the entry.
5. **U-54, read as written** (lead ruling at spec validation, category veto, inbox U-84; reversal: narrow `KpiReader.Read` to the loaded declarations' names in a follow-up story)**:** "only the fixed KPI read request".** The reader refuses any other message type and any `Reads` not of the exact shape. It does not narrow to the names of loaded declarations: `Product` would then read `Ops` classes, and fixture KPIs of tests read with other dimensions. Every `Ocu` KPI is OcuDocket's own read-only value, and `kpi/values` stays the only call (`kpi-one-reader.test.sh`). Reversal: add a declared-name check in `KpiReader.Read`.
6. **One new install-tier case, not an extension of `--on-time` or `--adapter`.** Each file keeps one owner. Its time goes into `install-probes` (DW-121).
7. **A-8.** `KpiReader.Read` changes, so record `kpis_seconds` from `stock-kpis.test.sh` on `k83`.
8. **If the named dashboard does not open for `sam`** (the viewer requires `%DeepSee_Portal` in source; E-106 measured 200 with none named), or a pivot needs SELECT or a resource, the implement stage HALTs `intent gap` on AC 3, per the Never rule.
9. **Slot.** Load and compile run on slot B (`ocudocket-slot-b`, namespace `SC`, web 52861), per Rule 21 and the 2026-12-05 re-dispatch. The `ocudocket-slot-c` in one line of the stage prompt conflicts with its own slot-B rule and is not used.
10. **E-ids.** The addendum gets the next free id at implement time. Another epic may add the same id, and the merge gate renumbers.
11. **Implemented as E-132 (the dashboard in Chromium, its units, holders and seconds), E-133 (DW-55) and E-134 (the 200 and 403 list)**, after E-131. The two §3 lines for the browser rendering and for the page session after a token or Basic call are struck, and one §6 row records the step 1 part of the Confirm item (the proxy parts stay with step 2a). The first §3 line (units through a proxy and the time a unit stays) stays, because no proxy was tried and a control's unit still stood 60 s after its sign-out.
12. **The container's XML.** `userMDX` and `manualMode` are attributes of the pivot element (a child element fails the import with "Unexpected tag in XML input" while the compile still succeeds, which is why `DashboardsTest` checks every item). `%GetBaseMDX()` answers `userMDX` outside a page, so `Pivots.Cells` and the viewer run the same text (Design Note 2). The items are `shared`, `public`, owner and resource empty; the dashboard has `canResize` and `canModify` false, and six chart widgets laid out two by three with `homeRowL`, `homeColL`, `colSpanL` and `rowSpanL` (`barChart` for the supplier pivot, `columnChart` for the others).
13. **The pivots' rows.** The expiring and revenue pivots list the members of the level and the All member, addressed by the cube's `allDisplayName` (`[Expiry].[H1].[All stock]`, `[Basket].[H1].[All baskets]`; `[ALL]` answers a row "No Member" with no value). The late and overdue pivots list the members only, the expired pivot names `&[Expired]` with `Lots` and `Units`, and the on-time pivot has two tuple columns (`[OnTime]...&[OnTime]` and `[Delivery]...&[Delivered]`, each with `Shipments`) by `Supplier`. `ci/tier2/dashboards.test.sh` and `DashboardsTest` find the All row as the one row that is not a member.
14. **The catalog entries carry the allow word `dashboard`** (`ci/catalogs.py` refuses the word in an entry that does not allow it). Both entries are `{"text", "allow": ["dashboard"]}`.
15. **The reader's shape check.** `Reads` is an array (an empty array passes, and the product answers it as before) of objects with exactly `name` and `dimension`, both strings; the name matches `Kpis.NamePattern` (`Ocu` and one or more letters A to Z) and the dimension is empty or letters A to Z and digits, both tested with `$Match` as `Kpis.Read` tests them, so a letter outside A to Z is refused with the fixed text. Every other message, including an `Ens.StringRequest`, gets `OnMessage`'s refusal; every other `Reads` gets `Read`'s, with the same fixed text (`NotTheReadMessage`). The check is the class method `KpiReader.WellFormed`, run first in `Read`, before `Kpis.Read`.
16. **Rule 2.** `ci/tier2/dashboards.test.sh` repeats the preamble of `stock-kpis.test.sh` (the session helper, the step-list read and the exit trap) because every tier 2 script is standalone by the tier's convention and no shell library exists for them. `KpiReaderTest` and `DashboardsTest` extend `StepOneCase`, `Pivots.Cells` generalizes `KpiFixture.MdxValue`, and the three `kpi-one-reader.test.sh` mutant helpers extend its `mutant` function.
17. **The sign-out.** `dashboards.test.sh` signs `sam` out of its curl page session at the end (`IRISLogout=end`), so no `sam` unit stays held for the spec's samples.
18. **`install-probes` is 75 minutes** (was 65): `--dashboards` took 253 s locally (`dashboards_seconds`), taken at twice that and rounded up to 10 minutes (DW-121). `ci/tests/package-files.test.sh` pins 75 and its mutant sets the timeout back to 20.
19. **The spec for the Chromium run** checks the entry's cell (one child, no line under the link), the tab's address, no `IRISPassword` field, the six titles and exactly six `svg` charts (the viewer draws each chart as an SVG and the page has no other), and prints the units and holders; it does not assert how many units a page session takes, because that depends on the sign-in group and the control's grace unit (E-132).
20. **`ci/tests/addendum.test.sh` counts only skeleton rows in section 6, and its later-story case adds the row after the last E-id.** It pinned 15 rows in section 6 and inserted its own `E-132`; this story adds E-132 to E-134 and a section 6 row, so the count leaves out rows whose E-ids are all above E-131 and the later-story case takes the next free number. The mutants of the count still say "14 rows".

**DW-55** is addressed by the `dashboards.spec.ts` task and the Matrix row "DW-55".

**Extend, don't copy (Rule 2):**
- The container is new: no sibling exists.
- `Pivots.Cells` generalizes `KpiFixture.MdxValue` to a whole result. It does not copy it, because `MdxValue` returns one cell.
- `DashboardsTest` extends `StepOneCase` and reuses `Reference`.
- `dashboards.sh` follows `on-time.sh` and reuses `lib.sh` (`lu_*`, `portal_*`, `http`, `wait_status`).
- `dashboards.test.sh` follows `stock-kpis.test.sh`.
- The browser spec reuses `stack.ts`.

**Integration (Rules 1, 2):** the consumer `web/src/app/other-views` (Story 1.x shell) reads the new area's entry and shows the "Dashboards" link (browser spec). The IRIS BI viewer reads the container's items and renders the dashboard as `sam` (browser spec, install case).

Consumes:
- 8.1, 8.2: four cubes, `Warehouse`, test helpers
- 5.1/5.3: `OcuDocketOnTime`, `OcuOnTime` and `OcuOnTimeDelivered`, `on-time.sh`
- 4.1: the read path and `kpis.test.sh`
- 2.4: `calls.dashboard.name`
- 1.13: the samplers and E-120

Consumed-by:
- 8.4: the dashboard's name and address for the task check 4 link, and the README's "how the dashboards open"
- 18.x: the demo's proxy allow-list and the 10- and 30-session counts (the Confirm item's step 2a part)

**Footprint extensions** (outside `src/OcuDocket/BI/**`):
- `src/OcuDocket/Text/Warehouse.cls`
- `src/OcuDocket/Product/KpiReader.cls`
- `src/OcuDocket/Test/{BI,Product}/*`
- `web/src/app/warehouse/**`, `web/browser/dashboards.spec.ts`
- `ci/tier2/dashboards.test.sh`, `ci/install-tier/dashboards.sh`, `ci/install-tier.sh`
- `ci/tests/{install-tier-cli,package-files,kpi-one-reader,addendum}.test.sh`
- `.github/workflows/ci.yml`
- `python/tests/test_dashboards_source.py`
- the addendum

None is contended.

## Verification

Run from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-8` with `export TMPDIR=<session scratchpad>`.
- `D` is a release tree built from a temporary index (8.1 Design Note 20).
- `U` is 8.1's unit-test line.
- Slot B is only for loading and compiling.
- Stacks start one at a time, from this session, and come down.

**Shared surfaces:**
- the "Other views" entry list: the first real entry on step 1 stacks (`view-entries.spec.ts`, the gallery harnesses, `guide.spec.ts`, `kpi-tiles.spec.ts`, `on-time.spec.ts`, `screen.spec.ts`; search `views.list.heading` and `ocu-view-entries`);
- the `^DeepSee.Folder*` items in `SC`;
- the install-tier case list and the `install-probes` timeout (`install-tier-cli.test.sh`, `package-files.test.sh`);
- `KpiReader`'s answers (`KpisTest`, `KpiAreaTest`, `kpis.test.sh`);
- the tier 2 class and script counts.

Every test added or changed passes on a fresh environment, in either order.

**Commands:**
- (loop) `bash ci/static-checks.sh && python3 -I ci/catalogs.py check && python3 -I ci/layers.py check && python3 -I ci/clock.py check` -- expected: green.
- (loop) `bash ci/tests/python-unit.test.sh` -- expected: PASS, including `test_dashboards_source`.
- (loop) `bash ci/tests/kpi-one-reader.test.sh`, then `bash ci/tests/install-tier-cli.test.sh`, then `bash ci/tests/package-files.test.sh`, one call each -- expected: exit 0.
- (loop) `bash ci/tests/web.test.sh` -- expected: exit 0, with `warehouse/area.spec.ts` run.
- (loop) `bash ci/stack.sh up --name k83 --from "$D" --env OCUDOCKET_STEPS=1 > "$TMPDIR/k83.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `U` on `k83`, one call each: `OcuDocket.Test.BI.DashboardsTest`, `OcuDocket.Test.Product.KpiReaderTest`, `OcuDocket.Test.Product.KpisTest`, `OcuDocket.Test.Api.KpiAreaTest` -- expected: all pass, with counts equal to the `Test` methods.
- (loop) On `k83`, one call each (8.1's `OCD_TIER_*` line): `OCD_DASHBOARDS_FRESH=1 ci/tier2/dashboards.test.sh`, `kpis.test.sh`, `stock-kpis.test.sh` -- expected: 0 fails each; record `kpis_seconds` (A-8).
- (loop) `bash ci/stack.sh down --name k83` -- expected: gone.
- (loop) `bash ci/install-tier.sh --tree "$D" --dashboards > "$TMPDIR/it-dash.log" 2>&1; echo rc=$?` -- expected: rc=0, `dashboards_seconds=` and the `dashboard_units_*` lines printed, with the DW-55 rows passing. If the harness moves it to the background, wait for its notification.
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: rc=0, with `DashboardsTest`, `KpiReaderTest` and `dashboards.test.sh` counted; record `tier_seconds`.
- (once) `bash ci/install-tier.sh --tree "$D" --on-time`, then `--screen`, then `--adapter`, one call each -- expected: rc=0 (the new entry on the home view, the reader change).
- (once) the `ci/tests/*.test.sh` files in two halves, one call each -- expected: green.

**Mutations to record (Rule 19, one per AC; restore each by copy, and confirm `git status --short` and the `git diff` hash are unchanged):**
- AC1: one pivot's `cubeName` changed to a shipped cube -- `test_dashboards_source` and `DashboardsTest` go red.
- AC2: the on-time pivot's `&[OnTime]` changed to `&[Late]` -- `DashboardsTest` and `dashboards.test.sh` go red.
- AC3: on a scratch stack only, `%DeepSee_Analyzer` granted to `OcuDocket_User` -- the 403 row goes red.
- AC4: the area's dashboard name or label key changed -- `area.spec.ts` and the spec go red.
- AC5: the spec's dashboard address pointed at a missing name -- the render assertion goes red.
- AC6: the restore removed from `dashboards.sh` -- its reset count check goes red.
- AC7: `OnMessage` or the shape check removed -- `KpiReaderTest` goes red; the `-u sam` call removed from a scratch copy of `kpis.test.sh` -- `kpi-one-reader.test.sh` goes red.

**Mutation lines (Rule 19; each applied, red observed, reverted by copy; `git status --short` and the `git diff` hash unchanged afterwards; the mutations of the data on `k83` were put back with `OcuDocket.BI.Dashboards.%Process(0, 1)` or the role's two resources, and `k83` was then reloaded and taken down):**
- mutation: AC1, the cube of the revenue pivot changed to the shipped `SupplyShipmentCube` (in `Dashboards.cls`) -- `test_every_pivot_is_in_manual_mode_over_an_own_cube_that_the_bi_folder_defines` and `test_each_pivot_names_the_levels_members_and_measures_of_its_kpi_declaration` red; on `k83` the same change to the saved pivot's `cubeName` -- `TestEveryPivotIsOverAnOwnCubeInManualMode` red (three assertions).
- mutation: AC2, the on-time pivot's `&[OnTime]` changed to `&[Late]` (the saved pivot on `k83`) -- `TestTheOnTimePivotEqualsEachSuppliersCountsAndShare` red (the column label, each supplier's count and each tile row) and `dashboards.test.sh` red (six suppliers' share and counts, `dashboards_fails=6`).
- mutation: AC3, `%DeepSee_Analyzer:U` added to `OcuDocket_User` on `k83` (a scratch stack) -- `dashboards.test.sh` red on "not refused: ..._DeepSee.UI.Analyzer.zen...=200"; the role put back to `%Ens_Portal:U,OcuDocket_Api:U` and the row green.
- mutation: AC4, the area's label key changed to `views.entry.new-tab` -- `area.spec.ts` red (the label key test) and, on a reload of `k83` with that build, both tests of `dashboards.spec.ts` red (the entry's cell and words).
- mutation: AC5, the dashboard deleted from `k83` (the viewer's address then names a missing dashboard) -- the render assertion of `dashboards.spec.ts` red ("the widget "Stock expiring within 3 weeks" shows").
- mutation: AC6, the `ci/stack.sh restore` call removed from `dashboards.sh` (the condition replaced by `false`) -- the case went red on "ci/stack.sh restore did not exit 0 ..." and "the stack was not reset and checked again" (`install-tier: 2 check(s) failed`); the script put back by copy.
- mutation: AC1 (the clause "no second on-time cube or KPI"), a copy of `OnTimeKpi.cls` under another class name added to `src/OcuDocket/Ops/` -- `test_exactly_one_cube_is_over_on_time_and_one_declaration_reads_ocuontime` red; the copy moved away (review pass).
- mutation: AC1 (the clause "nothing runs the Workbench, the Analyzer or the Architect"), a class under `src/OcuDocket/Ops/` with a comment naming the Analyzer's page class -- `test_nothing_in_src_or_web_src_opens_the_analyzer_the_architect_or_the_workbench` red; the file moved away (review pass; `git status --short` and the `git diff` hash unchanged).
- mutation: AC5 (the chart count), the measure `Lots` of the expired pivot changed to a missing measure in a copy of the release tree -- `dashboards.spec.ts` red on "each widget draws its chart" (expected 6 svg, received 5) fresh and after the reset, with `dashboards.test.sh` red on "a pivot gave no cells" (review pass; the source tree was not changed). Superseded by code review: that svg count is gone (the six svg are watermarks); see the chart-components line under `### Code review stage`.
- mutation: AC7 (the letters), the shape check's `$Match` patterns replaced by the pattern codes `1"Ocu"1.A` and `1.AN` -- on slot B the name `Ocu` followed by U+00E9 and the dimension `a` followed by U+00E9 both pass the old patterns (1) and fail the new ones (0), which are the inputs that `TestAnOcuNameWithADigitOrNoLettersIsRefused` and `TestADimensionThatIsNotLettersAndDigitsIsRefused` now send (review pass; the class run was not mutated, so this line is the input check, not a red test).
- mutation: AC7, `OnMessage` and the shape check in `Read` both removed -- all of `KpiReaderTest`'s refusal tests red except the valid read and the reader item's own check (11 methods ran, 9 failed); the `-u sam:` call removed from the copy of `kpis.test.sh`, and the `_Ensemble` check removed, and the file moved away -- the three new `kpi-one-reader.test.sh` mutants pass because the pin goes red for each.

**Verification results (implement pass, 2026-12-05; release trees from a scratch index, `k83` for the loop lines, scripts run with `OCD_TIER_ROOT` set to the worktree):**
- (loop) static checks, `catalogs.py`, `layers.py` and `clock.py` green; `python-unit.test.sh` 382 tests green, with `test_dashboards_source` (8 tests); `kpi-one-reader`, `install-tier-cli`, `package-files` and `web.test.sh` green, with `warehouse/area.spec.ts` (4 tests) run.
- (loop) `k83` up with `OCUDOCKET_STEPS=1` (the dashboard and its 6 pivots were there after the install); on it `DashboardsTest` 8 of 8, `KpiReaderTest` 11 of 11, `KpisTest` 11 of 11 and `KpiAreaTest` 19 of 19 pass (counts equal the `Test` methods); `OCD_DASHBOARDS_FRESH=1 ci/tier2/dashboards.test.sh` `dashboards_fails=0`, `kpis.test.sh` `kpis_fails=0`, `stock-kpis.test.sh` `stock_kpis_fails=0` with `kpis_seconds=0.09` (A-8: one `GET /v1/kpis` with the 6 real tiles through the reader, which now checks the shape of `Reads`); `dashboards.spec.ts` 2 of 2.
- (loop) `ci/install-tier.sh --dashboards`: rc 0, `dashboards_seconds=253`; fresh and after `ci/stack.sh restore` (12 s) the units and holders were `dashboard_units_before=2`, `_open=2`, `_after_bearer=2`, `_after_basic=2` with the holders `00 1` and `ocdcontrol@<address> 1` each time (no `sam@...` holder), and the tab rendered again after the Bearer call and after the HTTP Basic call (DW-55 passed: no sign-in form, no clarification needed). Addendum E-132 to E-134.
- (once) `ci/tier.sh 2 --from D`: rc 0, 56 classes, 485 methods, 8 scripts, `tier_seconds=313`, with `DashboardsTest`, `KpiReaderTest` and `dashboards.test.sh` counted; `--on-time` rc 0 (`on_time_seconds=153`), `--screen` rc 0 (`screen_seconds=204`) and `--adapter` rc 0 (`adapter_seconds=130`); the `ci/tests/*.test.sh` files in two halves green (`addendum.test.sh` needed the edit of Design Note 20).

### QA stage (2026-12-05)

Run on a throwaway stack `q83` (step 1, from a release tree of a scratch index) and then on the install tier's own stack. The gaps the implement report listed were three: the figures were compared through the saved pivots, not through the rendered widgets; the 200 and 403 list ran on a portal-form session; the AC7 letters mutation was an input check. Each is now pinned and was seen red.

**Test changed (QA):** `web/browser/dashboards.spec.ts`, the DW-55 test, after its last reload:
- The figures the six charts draw are read from the viewer's chart components (`chartsOf`: each chart's series names, category labels and values, which the bars are drawn from) and compared with the tiles of `GET /v1/kpis` read with the tab's token (`expectFiguresOfTiles`): the expiring units and units on hand, the expired lots and units, the late and overdue counts, the revenue total and each basket, and each supplier's on-time and delivered counts. No figure is written in the spec. The chart is in a frame of its own, so the chart objects are read from the page's `zenPage`, not from the frames. Reading tooltips with the mouse was tried and dropped: the tooltip of the top bar of a chart did not show on every path of the mouse.
- The tab's own session (the one the screen's token sign-in gave `sam`, in the browser context) is refused the Analyzer, the Architect, the production configuration and two system pages with 403 (`context.request`, no redirect).
- The page's `svg` count of six, which `expectRendered` asserts, counts hidden PREVIEW watermark graphics of the viewer page, one for each widget, and not the bars (the charts' bars are in the six frames); the new check reads the charts.

**Mutation lines (Rule 19; each applied on `q83` only, red observed, put back; the source tree was not changed, `git status --short` shows only the spec file):**
- mutation: AC2/AC4/AC5 (the rendered figures), the dashboard's third widget (Late sales orders) pointed at the saved Overdue pivot on `q83` (the pivots, their cells and the widget titles stay right, so `DashboardsTest` and `dashboards.test.sh` stay green) -- `dashboards.spec.ts` red on `a chart draws "Late" with Orders`; put back and the spec green.
- mutation: AC3 (the tab's own session), `%DeepSee_Analyzer:U` added to `OcuDocket_User` on `q83` -- `dashboards.spec.ts` red on `the tab's own session is refused /csp/sc/_DeepSee.UI.Analyzer.zen...` (expected 403, received 200); the role put back to `%Ens_Portal:U,OcuDocket_Api:U`.
- mutation: AC7 (the letters), in `KpiReader.WellFormedRead` on `q83` the `$Match` patterns replaced by the pattern codes `1"Ocu"1.A` and `.AN` (method recompiled, the reader item disabled and enabled so that it runs the new code) -- `KpiReaderTest` red: `TestAnOcuNameWithADigitOrNoLettersIsRefused` and `TestADimensionThatIsNotLettersAndDigitsIsRefused` (the other 9 pass); the method put back, the item restarted, `KpiReaderTest` all passed. A running reader item keeps the code it loaded, so a recompile alone does not change what `KpiReaderTest` exercises.
- mutations_demonstrated=3 (AC1, AC6 and the others keep the implement stage's lines).

**Verification results (QA):** the spec passes on `q83` (2 of 2; the DW-55 test about 21 s with the new checks); `bash ci/static-checks.sh` rc 0; `bash ci/install-tier.sh --tree <release tree> --dashboards` rc 0 with `dashboards_seconds=205` (fresh and after `ci/stack.sh restore`: units 2, holders `00 1` and `ocdcontrol@<address> 1`, as E-132). The new checks add about 2 s to a pass of the spec, so `install-probes` stays at 75 minutes (DW-121). One note for the demo (E-132): after about six sign-ins of `sam` from one address in a short time, the viewer answered 503 "Service Unavailable" (the instance logged "License limit exceeded"); `ci/stack.sh restore` cleared it. The measurement is recorded here and not in the addendum.

### Code review stage (2026-12-05)

Run on a throwaway stack `r83` (`ci/stack.sh up --name r83 --env OCUDOCKET_STEPS=1` from the patched working tree, restored between the mutations, taken down) and on the install tier's own stack. Every mutation was applied on `r83` or on a copy, red observed, put back (`ci/stack.sh restore`, or a copy of the file; `git diff` hash unchanged afterwards).

**Mutation lines (Rule 19):**
- mutation: AC5 (the viewer's chart components hold the values of six charts, after the open and after each reload; replaces the svg count), the expired pivot's `[Measures].[Lots]` replaced by `[Measures].[ZzMissing]` in the saved pivot on `r83` -- `dashboards.spec.ts` red on "the viewer's chart components hold the values of six charts" (expected 6, received 5); restored.
- mutation: AC3 (the tier 2 viewer row), the dashboard deleted on `r83` (`%DeleteFolderItem`) -- `ci/tier2/dashboards.test.sh` red on "the viewer answered 200 ... without the widget titles: ..." (`dashboards_fails=1`); before this pass the row passed on the 200 alone; restored.
- mutation: AC5 (the printed units and holders), the spec's output without its `dashboard_units_` and `dashboard_holders_` lines (as when the `record` calls are removed), fed to the new check of `dashboards.sh` (its five lines, run as they stand) -- red: "the spec printed 0 of the 4 dashboard_units_ lines with a number and 0 of the 4 dashboard_holders_ lines"; the real output passes.
- mutation: AC1 (own cubes; the layer graph), a `FullName()` method that calls `OcuDocket.Text.Renderer` put back into `Dashboards.cls` -- `test_the_container_calls_no_layer_but_bi_and_core` red; the file restored by copy.

**Verification results (code review):** `python-unit.test.sh` green (`test_dashboards_source` 9 tests); `kpi-one-reader.test.sh` green (10 mutants, the three new ones through the shared body); `web.test.sh`, `addendum.test.sh`, `static-checks.sh`, `catalogs.py`, `layers.py` and `clock.py` green. On `r83`: `OCD_DASHBOARDS_FRESH=1 ci/tier2/dashboards.test.sh` 7 passes and `dashboards_fails=0`; `dashboards.spec.ts` 2 of 2 (the DW-55 test 21 s, the three readings of the charts equal the tiles, each supplier at its own label); `DashboardsTest` 8 of 8 (with the units on hand and the ordered revenue against the file). `ci/install-tier.sh --tree <release tree> --dashboards` rc 0, `dashboards_seconds=253` (install-probes stays at 75 minutes), with the new printed-lines row passing fresh and after the reset (units 2, holders `00 1` and `ocdcontrol@<address> 1`, as E-132). After the reset, the control's details listed `sam@<address> type=Grace grace=234`: the tier 2 script's portal session, signed out with `IRISLogout=end`, still held a grace unit (evidence for DW-251).

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The container `OcuDocket.BI.Dashboards` loads the dashboard "OcuDocket KPIs" and six manual-mode pivots over the five own cubes when the package compiles. The new area `web/src/app/warehouse/` adds the "Dashboards" entry, which opens the viewer in a new tab. `KpiReader` refuses every message and every shape of `Reads` other than the fixed read. Tier 2, the Chromium spec and the install-tier case `--dashboards` show that the cells equal the tiles, that `sam` opens the named dashboard with no second sign-in, and that the Analyzer, the Architect, production configuration and system pages answer 403. DW-55 passed on a direct address (addendum E-132 to E-134).

**Files changed.** `src/OcuDocket/BI/Dashboards.cls` (the container), `src/OcuDocket/Product/KpiReader.cls` (the refusals), `src/OcuDocket/Text/Warehouse.cls` (the entry and the viewer address), `web/src/app/warehouse/{area.ts,area.spec.ts}` (the entry), `src/OcuDocket/Test/BI/{Pivots,DashboardsTest}.cls` and `src/OcuDocket/Test/Product/KpiReaderTest.cls` (tier 2), `ci/tier2/dashboards.test.sh`, `web/browser/dashboards.spec.ts`, `ci/install-tier/dashboards.sh`, `ci/install-tier.sh`, `python/tests/test_dashboards_source.py`, `.github/workflows/ci.yml` (`install-probes` 65 to 75 minutes), `ci/tests/{install-tier-cli,package-files,kpi-one-reader,addendum}.test.sh` (pins and the `addendum.test.sh` count, not listed in the spec's task list), and the addendum (E-132 to E-134, two section 3 lines struck, one section 6 row). Outside `src/OcuDocket/BI/**`; none is contended.

**Review.** 35 findings: 3 medium, 31 low, 1 false. Patched: 1 medium entry (the svg count, three findings) and 3 low entries (the letters outside A to Z, the DW-55 wording, the AC1 mutation lines with a stale comment). Deferred: none. Rejected: 27 rows, each with its reason in the triage log. Follow-up review recommended: false (one medium entry patched, no high).

**Verification.** Loop: static checks, `catalogs.py`, `layers.py`, `clock.py` and `python-unit.test.sh` (382 tests) green after the patches; `addendum.test.sh` green. The implement pass ran the other loop lines on `k83` (`DashboardsTest` 8, `KpiReaderTest` 11, `KpisTest` 11, `KpiAreaTest` 19; `kpis_seconds=0.09`; `dashboards_seconds=253`). After the patches: `ci/tier.sh 2` green (56 classes, 485 methods, 8 scripts, `tier_seconds=309`) and `ci/install-tier.sh --dashboards` green (`dashboards_seconds=258`; units 2 and holders as in E-132; DW-55 rows pass fresh and after the reset). Once-lines (`--on-time`, `--screen`, `--adapter`, the `ci/tests` halves) ran green in the implement pass; the review patches touch none of them but `ci/tests/addendum.test.sh` (green) and the reader's two patterns (tier 2 green).

**Residual risks.** The figures are checked through the saved pivot's query and the chart count, not read from the rendered widgets. The 200 and 403 list runs on a portal-form session, and the screen's own tab is checked for rendering only. The license units of a plain page session, the proxy and visitors on other addresses stay untested (section 3, step 2a). `ci/tests/kpi-one-reader.test.sh` pins the text of `kpis.test.sh`.
