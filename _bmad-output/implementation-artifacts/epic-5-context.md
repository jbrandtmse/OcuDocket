# Epic 5 Context: Task 1, supplier performance KPI

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Sam, or a contest juror, sees each supplier's on-time share as a KPI in the product's KPI framework over OcuDocket's own cube (purchase orders with supplier shipments), with its two counts and its definition, and guide step 5 opens task check 1, which shows that the figures match the README. This is the first real lane on Epic 4's machinery: the first real KPI declaration, cube, `expected/` owner file, guide file and README part. A cleanup story first made the guide-file seam fail loudly and gave the hosted CI jobs room. The work that needs a production cube build was split into its own story, which runs now that Epic 3's recompute has been integrated forward.

## Stories

- Story 5.0: Epic 4 deferred cleanup: the guide-file seam and the CI time limits (done)
- Story 5.1: Count each supplier's on-time deliveries in a KPI over OcuDocket's own cube (done)
- Story 5.3: Show the on-time figures on a fresh install, rebuilt by every recompute
- Story 5.2: Check task 1 against the README from guide step 5

## Requirements & Constraints

- **Task 1 figures:** delivered supplier shipments only, on time when delivered on or before the **requested** delivery date. Shipments on the way are not counted (a shipped cube buckets them as "Early"). The committed date and the ETA field are wrong bases. Shares are to one decimal, worked by OcuDocket from the two counts. At the default as-of date (Friday, December 11, 2026): North Pole Confections 287/304 94.4%, Golden Oven Bakery 186/292 63.7%, Cocoa Ridge Chocolatiers 247/276 89.5%, Harvest Hollow Nut Co. 240/259 92.7%, Prairie Crunch Snacks 159/267 59.6%, Ribbon & Box Packaging 262/269 97.4%. An install set to the Monday date (December 14) gets its figures from the same cube and KPI, and an `expected/` file for that date holds them (5.3).
- **Tile (home, Fixed wording):** "On-time share by supplier"; six rows of the form "Golden Oven Bakery 63.7% (186 of 292)"; the muted line "Delivered shipments only, against the requested delivery date."; "Definition". The wide tile spanning two columns, after overdue shipments and before revenue by basket. No setting line, never says "unreliable", identical at every build step, and stays when the guide is hidden. On a fresh install its rows come with no test building the cube.
- **Definition:** three terms (what is counted, against which date, what is left out) live in this task's catalog class only (`OcuDocket.Text.OnTime`, wording set by orchestrator rulings U-65 and U-69); the README check compares the README with the catalog.
- **Task check 1 (guide on only):** title "Task 1: Supplier performance KPI"; line "The contest asks for each supplier's on-time share, as a KPI over a cube that brings in purchase orders and supplier shipments."; one row per supplier comparing delivered count, on-time count and share with the README's answer, each with its server-worked mark ("Matches the README", "Changed since the last reset", "Differs from the README"); the definition open under the rows without a tap. Fresh install and after a reset: every row "Matches the README". Other data: figures plus the one other-data line, no marks. Loading reads "Loading the check…".
- **Guide step 5:** label "Supplier performance KPI"; "Next" line "Check task 1: supplier performance KPI."; "Open it" opens task check 1; done when task check 1 is open and has loaded. The `task-way` "Supplier performance KPI" sits under "The four tasks". Guide hidden: the check, its way in and its step are gone; no contest wording shows.
- **README:** one file under `docs/readme/` with one step, the expected answer (six suppliers' counts and shares) and the definition in the catalog's words; the README check finds figures equal to `expected/` and the definition equal to the catalog. Never edit `README.md`.
- **Contest:** task 1 must use a cube and a business KPI of the product. Code freeze 2026-12-20, 11:59 PM Eastern.
- **Tests:** run on throwaway stacks from `ci/stack.sh`, never on a dev slot or port 52773.

## Technical Decisions

- **Own cube and KPI:** the cube lives in `OcuDocket.BI` with its cube and KPI declarations in `OcuDocket.Ops`. No shipped cube (their shipment levels read the wall clock). No level reads the clock; as-of-dependent levels are worked at build time from the context through source expressions. A cube never calls the rules core. A purchase-order-line cube cannot be synchronized (change tracking is off), so it gets a full build.
- **Cube builds:** `OcuDocket.Product.Cubes.Build` is the one full build, and only the change item calls it, in every command that recomputes, after the recompute. Cubes over candidate records are the exception (only the reconcile builds them); the on-time cube is not one. 5.3 relies on the recompute's own-cube build (`OcuDocket.Flow.Recompute`), with no build call of its own. Name the seam statements you rely on from Epic 3 before planning.
- **Shares from raw KPIs:** no KPI is defined as a percentage and the product's rounded percentage is never served. A share comes from two raw KPIs (count and total) or one raw KPI expanded over a dimension; a share's declaration names its total's KPI. A zero denominator answers a 500 and must be handled. One member key per KPI condition. KPI listings answer a 500 for KPIs on purchase-order lines, so rows never come from listings.
- **KPI read path:** the Kpi area reads through one synchronous hop to a read-only production item running as `_Ensemble`, which calls the one reader `OcuDocket.Product.Kpis` using only the product's documented KPI REST calls. The hop adds no store, no privilege and no edit under `OcuDocket.Flow` or `OcuDocket.Store`. A KPI read serves the install's as-of date only.
- **KPI grid places:** `GridPlace` orders the `Api.Kpi` list (then class name), fixed for the release: 1 expiring stock, 2 expired stock, 3 late sales orders, 4 overdue shipments, **5 on-time share** (wide tile), 6 revenue by basket, 7 humidity, 8 shippable stock.
- **One owner per figure:** the on-time share has one engine function (Story 2.2); check (b), tier 2 on a live instance, asserts the cube's counts equal the engine's for every supplier. Task-check marks come from the one marking class the Kpi, Lots and Humidity areas call.
- **Expected answers:** only at `expected/<dataset>/<as-of>/<owner>.json` as `{"figures": {...}}`, for the snapshot date and the Monday date; ObjectScript reads them only through `Rules.Bridge` and works no figure. Task checks compare only on the supplied dataset at the default as-of date.
- **Server writes every word:** sentences and figures come from the catalog, renderer and formatter; the screen never formats, computes or parses a sentence.
- **Plug-ins by convention:** a story adds files (area folder under `web/src/app/` with routes and `guide` file, `expected/` file, `docs/readme/` file) and edits no shared list. Only a contract story edits `contract/**` or `ci/seams.txt`. This cube and KPI are Epic 5's alone; Epic 8 reuses them and redefines neither.
- **Guide events:** every event that completes a task step carries a `CheckSummary`; a task view reports the event its guide step names, with the check summary as the detail. A malformed guide step fails the build naming the folder and field (5.0).
- **Tests:** tier 1 for generators and node checks; tier 2 for API reads and the cube-against-engine check; browser tests in Chromium against the production build served by the instance, with the real task numbers. A test names a state, not its sentence, except Fixed wording.

## Cross-Story Dependencies

- Order: 5.0 and 5.1 done; 5.3 next, then 5.2. 5.3 consumed Epic 3's Story 3.1 recompute (`src/OcuDocket/Flow/**` is contended; add nothing there). Epic 3's retro asks the orchestrator to unify the recompute's and the reconcile's cube-build helpers; do not rename them in this epic.
- 5.3 consumes 5.1's cube, cube declaration and KPI declaration; 5.2 consumes 5.1's KPI, catalog definition and `expected/` file, and 5.3's fresh-install figures.
- DW-173 (5.2): Epic 4's default `CheckRows` would give the on-time KPI keys that `step-1-engine.json` does not hold (it holds per-supplier keys); 5.2 overrides `CheckRows` on the on-time KPI declaration.
- DW-162 (5.2): `web/browser/next-expiring.spec.ts` test 1 and its run test hold only while guide step 6 is the only task step; adding step 5 turns them red, so 5.2 must keep them green.
- Retro A-6 (5.2): add a stack browser test on the production build with the real task numbers and drop the guide spec's stand-ins for task 1.
- DW-171 (open, owner's decision sheet): the product's KPI definitions label both raw counts with the tile's name and describe the delivered-count KPI by the on-time rule. Do not fix it in this epic unless ruled.
- Retro A-5 is still the orchestrator's open decision: one failing KPI declaration fails the whole `/v1/kpis` and task-check answers. If a story runs into it, raise a clarification and do not change the rule.
- Epic 8 takes grid places 1 to 4 and 6, reuses this cube and KPI, and its Story 8.3 dashboards wait for Epic 5. Epic 7 adds the humidity tile at place 7. The external BI report (FR-49) works "late" from the same date fields as this KPI.
