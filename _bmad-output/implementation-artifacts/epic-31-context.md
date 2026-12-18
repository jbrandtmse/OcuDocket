# Epic 31 Context: The Tableau workbook (the BI stretch)

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Sam opens a Tableau workbook from the repository against a local install, picks a supplier, sees that supplier's late shipments and the sales orders those shipments hold up, and decides whom to call. The build supplies three named read-only SQL views (suppliers, late shipments, orders at stake), a separate read-only IRIS SQL account that reads only them, the hand-written `.twb` workbook file and the README's BI part. The Contest Planner does the Tableau Desktop steps on the Mac (connect, open, filter, screenshots, clip). None of it needs the owner's time. This is the first stretch. It runs while the Planner confirms margin, never displaces a merge condition or the release path, and pauses first if the margin goes negative.

## Stories

- Story 31.1: Name the three read-only SQL views and the account that reads only them
- Story 31.2: Put the Tableau workbook file in the repository
- Story 31.3: Fix what the Tableau check finds, and write the BI evidence for the README

## Requirements & Constraints

- **Views.** Three named views in OcuDocket's own package and schema, never `%`, `SC`, `Ens` or `EnsLib`. Each view is defined in a class under `src/OcuDocket/` with constant SQL text only.
  - Late shipments: supplier, shipment, expected and actual dates, days late.
  - Orders at stake: the sales orders that the late shipments hold up.
- **"Late" is the on-time KPI's lateness.** The on-time KPI counts delivered shipments only, against the requested delivery date, at the install's as-of date. "Late" uses the same date fields and the same as-of date, never `hoursDelayed`, which is empty in the contest data. A test checks each supplier's late count against the on-time KPI's figures and `expected/`. Reference on-time figures: Golden Oven Bakery 186 of 292, Prairie Crunch Snacks 159 of 267, Ribbon & Box Packaging 262 of 269.
- **Orders at stake reuse the engine's rule.** The unshipped-line rule: a sales order line is unshipped when its order is open or part-shipped and it has no shipment line above 0. Sales shipment lines of quantity 0 are ignored everywhere. A lot of quantity 0 is not stock. Write the rule down in the spec, and test the view's rows against the engine's result for the same as-of date.
- **The read-only account.** The installer creates an IRIS SQL account with SELECT on exactly the three views, plus only what they need to resolve. It is never SuperUser and never the service account.
  - Its password is generated at install and kept only in the install's env files. It is never committed and never printed (logs, test output, specs, reports, inbox items).
  - A test, run as that account through the stack's superserver port on localhost, reads each view. IRIS must refuse an INSERT, an UPDATE, a DELETE and a read of a table outside the views.
- **The workbook.** One `.twb` under `bi/tableau/`: plain XML with no extract and no packaged data.
  - Connection: "Other Databases (JDBC)", `jdbc:IRIS://127.0.0.1:<port>/SC`, the read-only account, and the dialect Tableau Desktop itself writes for a generic JDBC connection: `genericjdbc`. Not SQL92: the Planner's check found that choosing SQL92 changed nothing.
  - It stores no password, no host other than 127.0.0.1 and no absolute machine path.
  - Content: one supplier filter drives two tables on one dashboard, the late shipments (shipment, expected and actual dates, days late) and the orders at stake.
  - A structural test checks that the file is well-formed XML, reads only the three views, applies the filter to both tables and holds no credential, host or path. A query test checks that the tables' implied queries return the rows in `expected/`.
- **The Planner's check.** At the end of 31.2, one local stack is left running. An inbox item gives the stack's name, its localhost superserver port and where the password is kept on this machine, never the password itself. In 31.3, a fault the Planner reports is fixed and tested, the check is asked for again on a running stack, and the stack is torn down when the story ends.
- **Open risk: the driver name.** The workbook names the driver `genericjdbc` in its connection customization. If Tableau Desktop ignores that customization, each table collapses to one row (an ordinal GROUP BY on IRIS). The Planner's check settles it. The fix either names the real driver or adjusts the customization.
- **README part (31.3).** A `docs/readme/*tableau*` part states:
  - the three views and the workbook path;
  - how a reviewer opens the workbook in Tableau Desktop against a local install: driver, URL, dialect, account;
  - the decision it helps Sam make.

  It names only our workbook and no other entry, and it never calls the Superset service the BI bonus. Only screenshots and clips that the Planner hands over are stored. Until the stretch ships, no README, tour or bonus text claims the BI bonus.
- **Superset is untouched.** Story 8.5's account `ocudocket_bi`, its role class `OcuDocket.Ops.BiReaderRole`, `superset/`, the compose service and `ci/install-tier/bi.sh` stay unchanged and still pass. No new Superset work.
- **Public text.** Every committed file is public. Use US spelling and UX vocabulary, name no other entry or entrant, never paste InterSystems reference source, and describe nothing about attacking an account.

## Technical Decisions

- **One rule per quantity (AD-4).** The views reuse the on-time KPI's date fields and as-of date and the engine's unshipped-line rule. Never write a second rule.
  - The Python side is `python/ocudocket/engine/deliveries.py` `on_time_share` and `python/ocudocket/engine/sales.py`.
  - The IRIS side is `src/OcuDocket/BI/OnTime.cls` and `src/OcuDocket/BI/SupplyShipments.cls`.
  - Work late figures from the as-of date, never from a shipped cube: the shipped supply shipment cube's late level is stale.
- **As-of date.** Set at install only; the default is Friday, December 11, 2026. Nothing computed from the dataset reads the clock. An instant comes only from `OcuDocket.Core.Clock.Now()`.
- **Account and role.** Make a separate role and account for Tableau in a new class, `src/OcuDocket/Ops/TableauReader*`, following `BiReaderRole`'s pattern. Name that sibling under Design Notes. Roles are named `OcuDocket_<Name>`. Granting privileges is a veto-window topic, so record the exact grants in the spec.
- **Install.** `install.sh` holds no install logic. It generates secrets once into `.env` and never prints them. Additive lines are allowed in `install.sh`, `docker-compose.yml`, `.env.example` and the install-tier runner: the Tableau password goes beside `OCUDOCKET_BI_PASSWORD`, and the Superset lines are never changed. Report every such path as a footprint extension.
- **SQL on IRIS 2026.1.**
  - A grouped query with both ORDER BY and LIMIT n fails with SQLCODE -400, so use TOP n.
  - GROUP BY on a string returns the upper-case collated value unless it uses `%EXACT`. GROUP BY on SalesShipment status or SalesOrder orderStatus fails with `<FRAMESTACK>`, and `%EXACT` avoids it.
  - A DDL `TIMESTAMP` column stores PosixTime, so a string comparison silently matches nothing.
  - Values go in as `?` parameters. Nothing goes on the old NOT_CONSTANT list.
- **JDBC driver.** `intersystems-jdbc-3.10.5.jar` is never committed. A test that needs JDBC finds the jar inside the IRIS container or skips with a stated reason. The structural and SQL tests carry the gate.
- **Footprint.**
  - Epic 31's own paths: `src/OcuDocket/BI/Tableau/**`, `src/OcuDocket/Ops/TableauReader*`, `bi/tableau/**`, `docs/readme/*tableau*`, `ci/tests/tableau*`, `ci/install-tier/tableau*`, `src/OcuDocket/Test/Tableau*.cls` and the epic's `expected/` additions.
  - Shared paths, readable but not editable: `python/ocudocket/engine/**`, `contract/**` and `src/OcuDocket/Flow/**`. New files beside them are allowed. Editing an existing file there needs a `## Clarification Needed`.
  - Held by Epic 12 or contended, never edited: `deliveries.py`, `python/ocudocket_io/tables.py`, `src/OcuDocket/Flow/**`, `src/OcuDocket/Core/Clock.cls`, `ci/tier.sh`, `ci/clock.py`, `.github/workflows/ci.yml` and `demo/**`.
- **Tests and runtimes.**
  - Dev slot B only: `c50-slot-b`, MCP profile `ocudocket-slot-b`. Never create security objects on the slot.
  - Account, grant and install tests run on a throwaway `ci/stack.sh` stack with `OCD_STACK_CAP=8` and `TMPDIR` set to the scratchpad. The session that starts a stack tears it down.
  - Test classes are `OcuDocket.Test.<Layer>.<Name>Test`, and tier 2 runs them.

## UX & Interaction Patterns

- Workbook titles and labels use the product's plain vocabulary and US spelling: no internal identifiers, emoji or hype, and nothing that presents OcuDocket as AI.
- Keep the workbook minimal: one JDBC connection, one data source or relation per view, two worksheets, one dashboard and one supplier filter applied to both worksheets.
- The workbook is for a local install only. The online demo proxy (AD-24) is not touched.

## Cross-Story Dependencies

- 31.2 needs 31.1's views and account. 31.3 needs the Planner's answer to 31.2's inbox item and the stack left running by 31.2.
- The epic builds on Epic 8's on-time KPI and its Superset read-only account pattern. The views and the reader class sit beside them and change neither.
- 31.3's `docs/readme/` part is assembled into the README by Story 30.1.
- Epic 12 runs beside this epic in slot A and holds `deliveries.py`, `tables.py`, `Flow/**` and `Clock.cls` until it merges.
