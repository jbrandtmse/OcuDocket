---
title: 'Story 31.1: Name the three read-only SQL views and the account that reads only them'
type: 'feature'
created: '2026-12-09'
status: 'done'
baseline_revision: '411856083dc812525dbd23ad020948ac3ee8a516'
review_loop_iteration: 0
followup_review_recommended: false
baseline_commit: '411856083dc812525dbd23ad020948ac3ee8a516'
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-31-context.md'
warnings: [oversized]
deferred:
  - summary: >-
      The Tableau install-tier case (--tableau) is not run by CI; adding a --tableau mode to .github/workflows/ci.yml (and the package-files pin) needs a contended file. The two Tableau tier 2 classes are listed by ci/tier.sh 2 --list and run with tier 2.
    evidence: |-
      .github/workflows/ci.yml lists install-tier modes up to --bi, --repeat, --decisions and --settings; D15 records the omission.
    location: >-
      .github/workflows/ci.yml
    severity: medium
---

<intent-contract>

## Intent

**Problem:** Tableau (FR-49) needs named SQL views of the suppliers, their late shipments and the sales orders those shipments hold up, and an IRIS SQL account that can read only those views. Neither exists. "Late" must be the on-time KPI's lateness and "unshipped" the engine's AR-31 rule (AD-4).

**Approach:** Add three class-defined views in the package `OcuDocket.BI.Tableau` (SQL schema `OcuDocket_BI_Tableau`), each with constant `ViewQuery` text. Add a role declaration `OcuDocket.Ops.TableauReaderRole` that subclasses `BiReaderRole`. It grants SELECT on exactly the three views, and it makes the account `ocudocket_tableau` when `OCUDOCKET_TABLEAU_PASSWORD` is set. The Tableau setup is an opt-in: with `OCUDOCKET_TABLEAU=1` in `.env`, `install.sh` generates the password and selects a compose override that publishes the superserver on 127.0.0.1 only. The expected rows go in `expected/supplied/2026-12-11/tableau-views.json`, and tests at tiers 1, 2 and install prove the views and the account.

## Boundaries & Constraints

**Always:**
- Views:
  - The three views are `OcuDocket_BI_Tableau.Suppliers`, `.LateShipments` and `.OrdersAtStake`.
  - Their classes are under `src/OcuDocket/BI/Tableau/`. Each has `ClassType = view`, `Owner = {_SYSTEM}` and one constant `ViewQuery`. They read `SC_Data` and write nothing.
  - Every string column is selected through `%EXACT`, so that a GROUP BY over it gives the stored value.
- "Late":
  - A shipment is late when an arrival is recorded and either no requested arrival is recorded or the date part of the arrival is after the date part of the requested arrival. This is `OcuDocket.BI.OnTime.Timeliness` = `Late`. Per supplier, the late count equals delivered minus on time.
  - DaysLate is the whole days between the two date parts. Neither the clock, the as-of date nor `hoursDelayed` is read.
- Orders at stake: use exactly the rule in Design Notes D3.
- Account and secret:
  - The account holds only `OcuDocket_TableauReader`. That role holds no resource and only SELECT on the three views.
  - The password is 64 hex characters, generated once by `install.sh` into `.env` (mode 600) when `OCUDOCKET_TABLEAU=1`. It is never printed, logged, put in an argument or committed.
  - Tests print SQLCODEs and counts only.
- The superserver port is published only through `bi/tableau/compose.yml`, on `127.0.0.1`, and only when `.env` selects that file.
- Every SQL statement is constant text, and values go in as `?`. A grouped or ranked query uses `TOP n`, never ORDER BY with LIMIT.
- Stacks and the slot:
  - Stacks run with `OCD_STACK_CAP=8` and `TMPDIR` set to the session scratchpad. Their names start `e311`, and the session that starts a stack tears it down.
  - Slot B (`ocudocket-slot-b`, `SC`) only loads and compiles classes. No role, user or grant is ever made there.

**Never:**
- Edit `src/OcuDocket/Ops/BiReaderRole.cls`, `superset/**`, the Superset compose service, `ci/install-tier/bi.sh`, `ci/tests/superset-*.test.sh`, any `python/ocudocket/engine/**` or `contract/**` file, `src/OcuDocket/Flow/**`, `Core/Clock.cls`, `ci/tier.sh` or `.github/**`.
- Edit `docker-compose.yml` or `ci/stack.sh`: neither is needed (see D6).
- Publish 1972 on a default install or a plain stack, or on `0.0.0.0` or `[::]`.
- Grant SuperUser, a resource, a base-table privilege, or anything but SELECT on the three views. Never use the service account for Tableau.
- Use `%` / `SC` / `Ens` / `EnsLib` names. Build SQL from input. Write the workbook (Story 31.2) or a README part (Story 31.3).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Late shipments match the KPI | Supplied dataset, as-of 2026-12-11 | For each supplier, the LateShipments row count = OcuOnTimeDelivered − OcuOnTime = `on-time.<sup>.delivered` − `on-time.<sup>.on-time` of step-1-engine.json = `late.<sup>.shipments` of tableau-views.json. Sum of DaysLate = `late.<sup>.days` | Tier 2 assertion names the supplier |
| Lateness edges | Arrival on the requested date; arrival the day after; no arrival; arrival with no requested date | Not late (on time); late with DaysLate 1; not in the view; late with ExpectedDate and DaysLate NULL | Tier 1 oracle cases; tier 2 checks DaysLate = DATEDIFF > 0 on every row |
| Unshipped edges (AR-31) | Order status `Open` / `PartialShip` (exact); shipment line of quantity 0; BOM row marked alternate | Open orders count. A line shipped only by quantity-0 lines is unshipped. An alternate BOM row links nothing | Tier 1 oracle cases |
| Date link edges | Order requested ship date = late shipment's requested arrival; = its actual arrival | At stake; not at stake | Tier 1 oracle cases |
| Orders at stake | Same instance | For each supplier, the sorted distinct SalesOrderId = `at-stake.<sup>.ids`, and the count = `at-stake.<sup>.orders` | Tier 2 names the first id that differs |
| Integration: reader through the port | Stack started with `--env OCUDOCKET_TABLEAU=1`. JDBC 3.10.5 (Tableau's driver) to `jdbc:IRIS://<host>:<published port>/SC` as `ocudocket_tableau` | Each view's COUNT(*) equals the stack's own count. The late count per supplier equals tableau-views.json | Only counts are printed |
| Refusals | Same connection | INSERT, UPDATE and DELETE on `LateShipments` and on `SC_Data.Supplier`; SELECT on `SC_Data.SupplyShipment` and `SC_Data.PurchaseOrder` | Each refused. The writes on the view are refused with -35 (-21 or -35 for an UPDATE), because the views are not updatable; the writes on `SC_Data.Supplier` and the outside-table reads with -99. That the role holds SELECT only on the views is pinned in `TableauReaderRoleTest`. Only SQLCODEs are printed |
| No opt-in | `.env` without `OCUDOCKET_TABLEAU=1`, or an IPM install | Views and role exist. No account, no COMPOSE_FILE line, no Tableau port, no 1972 mapping | — |

</intent-contract>

## Code Map

- `src/OcuDocket/Ops/BiReaderRole.cls`: the sibling, which stays unchanged. Its `Apply` (super, `GrantTables`, `Ensure`), `GrantTables` (constant `GRANT SELECT ON <Tables> TO <RoleName>`), `Ensure` (empty password makes nothing; `Installer.EnsureAccount`) and `Remove` read only `..#` parameters. That is why a subclass that overrides parameters reuses all of it.
- `src/OcuDocket/Ops/RoleDeclaration.cls` (Rank 1) and `src/OcuDocket/Core/Declaration.cls` (`Ordered` through `Core.Subclasses.Found`, a SubclassOf query with a step filter): a new concrete subclass is found by convention (AD-2) and runs at `Installer.Roles()` (module.xml Compile After) and in `RunDeclarations`.
- `src/OcuDocket/Ops/Installer.cls:375` `EnsureAccount`, `:404` `HoldsOnly`: account creation and the conflict rule.
- `src/OcuDocket/BI/OnTime.cls` `Timeliness`/`Delivery`: the lateness rule the views must equal. `src/OcuDocket/BI/SalesOrders.cls` `IsOpen` (exact) and `Work` (`quantityShipped > 0`): the IRIS form of AR-31.
- `python/ocudocket/engine/deliveries.py` `supply_shipments`, `on_time_share`; `sales.py` `sales_orders`, `sales_lines`, `shipped_line_uids`, `unshipped_lines`; `need.py` `bill_of_materials`: the oracle's parts. Read only (deliveries.py is HELD).
- Product columns (irislib `SC.Core.Data.*`):
  - SupplyShipment: `uid`, `supplierId`, `requestedTimeOfArrival`, `actualTimeOfArrival` (all `%DateTime`).
  - SupplyShipmentLine: `supplyShipmentId`, `productId`.
  - Supplier: `uid`, `name`.
  - BOM: `productId` (the basket), `itemId` (the part), `isAlternate` (`%Boolean`; NULL means not alternate).
  - SalesOrder: `uid`, `customerId`, `orderStatus`, `requestedShipDate`.
  - SalesOrderLine: `uid`, `salesOrderId`, `productId`.
  - SalesShipmentLine: `salesOrderLineId`, `quantityShipped`.
- `install.sh`:
  - `env_value` :89, `env_append` :208, `pin_port` :220, `new_secret` :249.
  - The Superset block :268-296 (sed of the default port from the compose file, `chmod 600`, secret loop) is the pattern to follow.
  - The closing lines are around :380-397.
- `docker-compose.yml`: `iris` has `env_file: .env`, so every `.env` line, the Tableau password included, reaches the installer. Only 52773 is published.
- `.env.example`: the Superset comment block is the place to add Tableau's commented lines.
- `ci/stack.sh`: `up --env NAME=VALUE` already accepts `OCUDOCKET_TABLEAU=1`. Compose calls run in the stack folder, so the folder's `.env` `COMPOSE_FILE` applies (measured, D6).
- `ci/install-tier.sh` (case flags; `tier_case` → `ci/install-tier/<case>.sh`); `ci/install-tier/lib.sh` (`env_value`, `session_lines`, `stack_field`, `pass`/`fail`); `ci/install-tier/bi.sh` (model only: `masked`, `leaked`, the `grep -F -f` value file, SQLCODE-only refusal rows).
- `ci/tests/install-sh.test.sh` (fake-docker harness; Superset cases: secrets, mode 600, no value in the output) and `ci/tests/install-tier-cli.test.sh:51` (pins the usage line).
- `src/OcuDocket/Test/Ops/BiReaderRoleTest.cls` (`Holds`, `RoleResourcesOf`, the skip-when-the-env-holds-the-password pattern) and `src/OcuDocket/Test/BI/OnTimeTest.cls` (`OnBeforeAllTests` with `KpiFixture.Declared`, `Values()` through `Product.KpiGate`, `Engine()`).
- `src/OcuDocket/Test/BI/Reference.cls` `FileFigures`: expected/ is read through `OcuDocket.Rules.Bridge.Call("ocudocket_io.expected:read", [folder, dataset, asOf, [owner]])`.
- `python/ocudocket_io/expected.py`: the file grammar (names `[a-z0-9]+([.-][a-z0-9]+)*`, int or string values). A file whose owner is no plug-in is never compared at install (precedent: `humidity.json`). `python/tests/dataset_cache.py`: the CSV tables of the supplied dataset.
- `ci/layers.py` rule (c): no product write in `src/` outside Product. Plain SELECT is fine, so view text and tests contain no `INSERT/UPDATE/DELETE ... SC_`.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/BI/Tableau/Suppliers.cls`, `LateShipments.cls`, `OrdersAtStake.cls`: three class-defined views (`ClassType = view`, `DdlAllowed`, `Owner = {_SYSTEM}`, `Not ProcedureBlock`, `SqlTableName`, constant `ViewQuery`, `CompileAfter` where one reads another).
  - Columns:
    - Suppliers: SupplierId, SupplierName.
    - LateShipments: SupplierId, SupplierName (the name, or the uid when there is none), ShipmentId, ExpectedDate and ActualDate (`CAST(... AS DATE)`), DaysLate (`DATEDIFF('dd', ...)`).
    - OrdersAtStake: SupplierId, SupplierName, SalesOrderId, CustomerId, RequestedShipDate, DISTINCT. It reads `OcuDocket_BI_Tableau.LateShipments`, so "late" is defined once.
  - Each class has a doc comment that states the rule.
- `src/OcuDocket/Ops/TableauReaderRole.cls`: `Extends OcuDocket.Ops.BiReaderRole`, with only parameter overrides:
  - `RoleName = "OcuDocket_TableauReader"`, `AccountName = "ocudocket_tableau"`, `PasswordVariable = "OCUDOCKET_TABLEAU_PASSWORD"`.
  - `Tables` = the three view names.
  - `FullName` and `Description` in plain words.
  - It has no methods.
- `expected/supplied/2026-12-11/tableau-views.json`: for each supplier `<sup>` (lowercase uid), the figures `late.<sup>.shipments`, `late.<sup>.days`, `at-stake.<sup>.orders`, and `at-stake.<sup>.ids` (the sorted uids, separated by spaces). Generate it with the tier 1 oracle and never edit it by hand.
- `python/tests/test_tableau_views.py` (tier 1):
  - An oracle built only from the engine functions in the Code Map, plus D3's date link.
  - Assert the late count = delivered − on time from `on_time_share`, and = step-1-engine.json.
  - Assert that the oracle's rows equal tableau-views.json.
  - Add synthetic-table cases for every edge row of the I/O matrix.
- `src/OcuDocket/Test/BI/TableauViewsTest.cls` (tier 2, on a stack):
  - Setup like `OnTimeTest`: steps "0 1", `KpiFixture.Declared`, restore after.
  - INFORMATION_SCHEMA lists exactly the three views in `OcuDocket_BI_Tableau`, and their classes are views under `OcuDocket.BI.Tableau`.
  - Assert the matrix's KPI and expected agreement, with the KPI read through `OnTimeTest.Values()` (reused, not copied).
  - Every row has DaysLate = DATEDIFF > 0.
  - The orders at stake equal the expected ids.
  - `SELECT TOP 3 SupplierId, COUNT(*) ... GROUP BY SupplierId ORDER BY 2 DESC` gives the 3 highest of expected.
  - A GROUP BY on SupplierName gives the names exactly as `SC_Data.Supplier` stores them.
  - The install is required to be the supplied dataset at 2026-12-11; otherwise the test fails with a plain message.
  - The edge rows of the I/O matrix are written by `src/OcuDocket/Test/Product/TableauEdgeFixture.cls` inside a transaction that the test rolls back (D16).
- `src/OcuDocket/Test/Ops/TableauReaderRoleTest.cls` (tier 2, on a stack, never on the slot):
  - The role holds no resource.
  - `Holds` (copied from BiReaderRoleTest, reason D5) shows SELECT on each view and no I/U/D/A on any view, and no SELECT on `SC_Data.SupplyShipment` or `SC_Data.PurchaseOrder`.
  - `Ensure(password)` makes the account holding only the role.
  - `Ensure("")` makes nothing.
  - A second `Apply` changes nothing.
  - A foreign account with that name is refused.
  - It skips when the environment holds the password, like the sibling.
- `bi/tableau/compose.yml`: an override holding only `services.iris.ports: ["127.0.0.1:${OCUDOCKET_TABLEAU_PORT:-1972}:1972"]`, with a comment saying how it is selected.
- `install.sh` (additive): a Tableau block after the Superset block, plus header and closing lines. When `env_value OCUDOCKET_TABLEAU` = `1`:
  - `chmod 600 .env`.
  - Pin `COMPOSE_FILE=docker-compose.yml:bi/tableau/compose.yml` once. An existing COMPOSE_FILE that does not name the override stops with a plain message, and nothing else is changed.
  - `pin_port OCUDOCKET_TABLEAU_PORT <default sed from bi/tableau/compose.yml> +99 Tableau`.
  - Generate `OCUDOCKET_TABLEAU_PASSWORD` once with `new_secret`.
  - Print `  Tableau:  jdbc:IRIS://127.0.0.1:<port>/SC` and `  Tableau account:  ocudocket_tableau (its password is OCUDOCKET_TABLEAU_PASSWORD in .env)`.
  - The Superset lines stay byte-identical.
- `.env.example` (additive): commented `#OCUDOCKET_TABLEAU=1` and `#OCUDOCKET_TABLEAU_PORT=1972`, with one comment saying that it must be set before the first install.
- `ci/install-tier/tableau.sh` and `ci/install-tier/tableau-reader.java`, plus the additive `--tableau` flag in `ci/install-tier.sh` and its usage line in `ci/tests/install-tier-cli.test.sh`.
  - The case runs `ci/stack.sh up --env OCUDOCKET_TABLEAU=1 --name tab$$ --from "$tree"` under a scratch `OCD_STACK_ROOT` and always tears it down.
  - It checks the `.env` lines and mode 600, and that `docker compose ps` shows `127.0.0.1:<port>->1972/tcp` and no other 1972 mapping.
  - The JDBC client is Java 11 source-file mode with `/usr/irissys/dev/java/lib/1.8/intersystems-jdbc-3.10.5.jar`, in a one-off `docker run --rm -i` of the Dockerfile's `FROM` image. The password goes on stdin. The host is `host.docker.internal` under Docker Desktop and `--network host` with 127.0.0.1 elsewhere.
  - It runs the integration and refusal rows, then `ci/stack.sh restore` and a second `./install.sh` in the stack folder, each followed by the read and refusal rows again.
  - Leak counts (`grep -F -f`) cover the up output, the second install's output, the compose logs and `/durable/ocudocket/log`.
  - It prints `tableau_seconds=`.
- `ci/tests/install-sh.test.sh` (additive cases):
  - With `OCUDOCKET_TABLEAU=1`: the three lines are pinned once, the port is the default or the next free one, the password is 64 hex characters, `.env` is mode 600, a second run changes nothing, the value is never in the output, and the closing lines are printed.
  - A conflicting COMPOSE_FILE stops the install.
  - Without the opt-in, no Tableau or COMPOSE_FILE line is written.
- `ci/tests/tableau-files.test.sh` (tier 1):
  - The override publishes exactly that one 127.0.0.1 mapping.
  - `docker-compose.yml` names no `1972`.
  - Each view class has `ClassType = view`, one `ViewQuery`, `Owner = {_SYSTEM}`, and no `$`, `_ ` concatenation or `hoursDelayed`.
  - No `LIMIT` appears in `src/OcuDocket/BI/Tableau/`, the two tests, `bi/tableau/` or `ci/install-tier/tableau*`.
  - `TableauReaderRole.Tables` names exactly the three views.

**Acceptance Criteria:**
- Given an install (Docker, stack or IPM), when it ends, then the three views exist in schema `OcuDocket_BI_Tableau`, each defined by a class under `src/OcuDocket/BI/Tableau/` with constant SQL. They are still there and readable after `ci/stack.sh restore` and after a second `./install.sh`.
- Given the supplied dataset at as-of 2026-12-11, when LateShipments is read, then each supplier's late count agrees with the on-time KPI's raw values, step-1-engine.json and tableau-views.json, and no row derives from `hoursDelayed`.
- Given the same instance, when OrdersAtStake is read, then its rows per supplier equal the engine oracle's result recorded in tableau-views.json.
- Given `OCUDOCKET_TABLEAU=1` before the first install:
  - When `install.sh` ends, the account `ocudocket_tableau` exists, holding only `OcuDocket_TableauReader` (no resource, SELECT on exactly the three views).
  - Its password is only in `.env` (mode 600), never printed and never in a log.
  - Through the published 127.0.0.1 port, as that account over JDBC, each view is read and IRIS refuses the INSERT, UPDATE and DELETE on the view (-35, or -21 or -35 for an UPDATE: the views are not updatable), and the writes on `SC_Data.Supplier` and the outside-table reads with -99.
- Given no opt-in (a default install, a plain stack or IPM), when it ends, then there is no Tableau account, no 1972 mapping and no new `.env` line, and `bi.sh`'s "port 1972 is not published" row passes unchanged.
- Given Story 8.5's account and checks, when this story ends, then `BiReaderRole.cls`, `bi.sh`, `superset/**` and `ci/tests/superset-*.test.sh` are byte-identical to `0dc94695`, and `bi.sh` and the superset tests pass.
- Given a grouped or ranked query on the views, when it runs on IRIS 2026.1, then it uses TOP n and returns the expected highest rows.

- [x] [Smoke] Full tier 2 on the epic head merged with the feature branch (f9007e73; log e31-final-tier2) fails one method: `OcuDocket.Test.Ops.FigureGateTest:TestThePackageHoldsNoExpectedFileButTheEngineFiles` — `src/OcuDocket/Test/Ops/FigureGateTest.cls:47` — the package's expected folder for 2026-12-11 now also holds `tableau-views.json`, which this story added, and the test pins the folder's file list ("A later file has to be named here, so that it is not added by accident"). The fix must name `tableau-views.json` in that assertion and its message, and in the method's doc comment (what it is: the Tableau views' reference figures, read by `ci/install-tier/tableau.sh` and the Tableau tests from the tree, never by the figure gate, since no plug-in or engine owner is named tableau-views). Change nothing else; verify with that one class on a fresh stack.

### Review Findings

Code review 2026-12-09 (bmad-code-review, full mode, all four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 38 rows; after triage and grouping, 18 entries (0 high, 3 medium, 15 low): 0 decision-needed, 14 patch (all applied and verified), 4 defer (ledger, terminal), and 18 rows rejected (appendix). DW-528 (CI does not run `--tableau`) was raised again by two layers and is not re-filed.

- [x] [Review][Patch] (medium) The exact order status of OrdersAtStake was not pinned in SQL: no edge row had a status that differs only in letter case [src/OcuDocket/Test/Product/TableauEdgeFixture.cls] — added ZZ-SO-LOWER (status `open`), not at stake.
- [x] [Review][Patch] (medium) The CustomerId, RequestedShipDate and SupplierName values of OrdersAtStake were never asserted [src/OcuDocket/Test/BI/TableauViewsTest.cls] — the edge test checks each at-stake row's customer, requested ship date and supplier name.
- [x] [Review][Patch] (medium) tableau-files.test.sh ran `docker compose config` with the caller's environment (an exported COMPOSE_FILE or port turned the rows red) and printed a skip as PASS [ci/tests/tableau-files.test.sh] — `env -i` as in superset-compose.test.sh, and a SKIP line.
- [x] [Review][Patch] (low) The Suppliers view showed an empty name where LateShipments and OrdersAtStake show the uid [src/OcuDocket/BI/Tableau/Suppliers.cls] — the same name-or-uid rule; the edge test checks it.
- [x] [Review][Patch] (low) LateShipments' uid fallback for a supplier with no row (a NULL name) was not pinned [src/OcuDocket/Test/Product/TableauEdgeFixture.cls] — shipment ZZ-SH-NOROW of a supplier with no row.
- [x] [Review][Patch] (low) OrdersAtStake selected its supplier columns without `%EXACT`, and no GROUP BY over OrdersAtStake.SupplierName was tested [src/OcuDocket/BI/Tableau/OrdersAtStake.cls] — wrapped, and the GROUP BY test covers OrdersAtStake (measured: the unwrapped text already gave the stored names).
- [x] [Review][Patch] (low) AC4 "only in .env": nothing checked that the Tableau password is in no other file of the folder [ci/tests/install-sh.test.sh] — added to `tabfirst`.
- [x] [Review][Patch] (low) install.sh appended COMPOSE_FILE before it pinned the port and made the password, so a failure there left the override selected [install.sh] — COMPOSE_FILE is pinned last; the `tabod-*` cases check it.
- [x] [Review][Patch] (low) install.sh's header said the opt-in acts only before the first install; it acts on every run [install.sh] — header corrected (the account is made only on a new volume).
- [x] [Review][Patch] (low) TableauReaderRoleTest's class comment said only the tests that make the account skip; the skip in OnBeforeOneTest skips every test [src/OcuDocket/Test/Ops/TableauReaderRoleTest.cls] — comment corrected.
- [x] [Review][Patch] (low) TableauReaderRole stated no Step of its own (ci/steps.py checks direct parents only) [src/OcuDocket/Ops/TableauReaderRole.cls] — `Parameter Step = "0"`, pinned by tableau-files.test.sh.
- [x] [Review][Patch] (low) TableauReaderRoleTest did not check the four other tables the views read [src/OcuDocket/Test/Ops/TableauReaderRoleTest.cls] — no SELECT on each of the seven tables the views read and on SC_Data.PurchaseOrder.
- [x] [Review][Patch] (low) tableau.sh built one SQL statement by concatenation (U-130) [ci/install-tier/tableau.sh] — three constant statements.
- [x] [Review][Patch] (low) An oracle assertion could not fail (`stake(world) == []` after a shipment that is not late: the window is empty either way) [python/tests/test_tableau_views.py] — removed; the test keeps its real check and its name says so.
- [x] [Review][Defer] (low) TableauReaderRoleTest repeats eight members of BiReaderRoleTest; D5 names two [src/OcuDocket/Test/Ops/TableauReaderRoleTest.cls] — deferred: DW-529 wontfix-accepted (the sibling's helpers are Private and bound to BiReaderRole by name; Story 8.5's files stay unchanged).
- [x] [Review][Defer] (low) The 94 late sales orders and the six suppliers are literals beside expected/ [src/OcuDocket/Test/BI/TableauViewsTest.cls] — deferred: DW-530 by-design (the owner's U-162 check, and Rule 19 size guards).
- [x] [Review][Defer] (low) The views and the oracle restate Timeliness and AR-31 rather than call them [src/OcuDocket/BI/Tableau/] — deferred: DW-531 by-design (D1, D2, D14 and the lead's AD-4 ruling; pinned equal row by row).
- [x] [Review][Defer] (low) `deliveries.on_time_share` raises on a delivered shipment with no requested date, where Timeliness and the view say Late [python/ocudocket/engine/deliveries.py] — deferred: DW-532 wontfix-theoretical (pre-existing; the supplied data has no such shipment; the file is held by Epic 12).

Rejected:
- low: the `tableau-views` owner fits no owner kind of the spine's "Expected answers" row — the row's third kind is "read by tests and checks, never by the install", which is D8; a wording change of that row is the lead's (Rule 20), not a code fix.
- low: a pre-set OCUDOCKET_TABLEAU_PORT that is taken fails compose up — the user's own pin, the same as the web and Superset ports; a guard adds a branch.
- low: a Superset port pinned by hand inside 1972-2071 can collide — hand-made; a guard in the shared `pin_port` adds a condition.
- low: a COMPOSE_FILE naming only the override — carried from the earlier triage (hand-made, outside the supported path).
- low: a later opt-in prints an account line for an account not made — carried (`.env.example` and now the header say so; detecting the volume is install logic, AD-17).
- low: values other than 1 leave Tableau off silently — carried (the Superset opt-in's rule).
- low: two Tableau stacks racing for 1972 — ci/stack.sh is not edited here; nothing runs two at once.
- low: JDBC rows for suppliers missing from the file — carried (tier 2 compares the whole set).
- false: the dataset line of tableau.sh is read once — the dataset and as-of are set at install only and a restore returns the same install's copy, so no later point can differ.
- low: the wrong-password row accepts any refusal — carried (the sign-in just before it proves the port).
- low: a supplier uid that is not upper case — comparisons run only on the supplied dataset, whose uids are upper case; the file grammar is lower case by design.
- low: NULL quantity or a missing sales order is lenient in the view where the engine raises — the loader writes numbers and keys; a rule for bad data adds branches.
- low: other processes can read the uncommitted edge rows (READ UNCOMMITTED) — a window of under a second on a throwaway stack; stopping the production and the product tasks adds complexity. Probe: a ZZ- uid in a cube, decision or issue after a tier 2 run.
- low: the JDBC jar path is fixed and Java's errors are hidden — carried (a missing jar fails loudly at the sign-in row).
- low: an empty `COMPOSE_FILE=` line gets a second line — carried (hand-made).
- low: `DdlAllowed` on the view classes — the spec's Execution list asks for it; removing it edits the spec.
- dup: no CI job runs `--tableau` (blind-hunter, verification-gap) — DW-528. The verification-gap layer's other two claims are false under Rule 19 (one mutation per AC; AC1 and AC4 have theirs).
- sub-claims rejected inside kept rows: shipments whose supplier has no row never appear in Suppliers (low, a UNION for data the product's key forbids); "grants made to the account directly are not checked" (false: CheckPrivilege is asked for the account, which covers its own grants and its roles').

Code review 2026-12-10, rework 1 re-review (bmad-code-review, full mode, all four layers; diff `411856083dc8..HEAD`: `src/OcuDocket/Test/Ops/FigureGateTest.cls` and this spec). 13 rows; after triage and grouping, 2 entries (0 high, 0 medium, 2 low): 0 decision-needed, 2 patch (applied and verified), 0 defer, 8 rows rejected (appendix). The [Smoke] item is confirmed fixed:
- The asserted list equals the eight files of `expected/supplied/2026-12-11/` at HEAD and in a merge with the feature head `43ed1185` (tree `5f17cc42`), in the `$Order` order the test builds.
- The figure gate (`Figures.CheckFigures` and `CompareFigures`; `expected.owners`, `read` and `compare_steps`) opens only `<owner>.json` for the plug-in ids the scan lists (shipping-rule, stop-buying, pack-first-list, remove-expired-stock, storm-warning) and for `step-<n>-engine`, so it never reads `tableau-views.json`.
- `freshcls.sh 31.1c OcuDocket.Test.Ops.FigureGateTest` on the patched tree: 3 passed, 0 failed, both forward and reversed; the stack was removed.

- [x] [Review][Patch] (low) The doc comment said `ci/install-tier/tableau.sh` and "the Tableau tests" read `tableau-views.json` from the tree. `OcuDocket.Test.BI.TableauViewsTest` reads the installed copy instead (`OcuDocket.Api.Marks.Expected`, `PackageFolder() _ "expected/"`), and that is why the package this test pins holds the file [src/OcuDocket/Test/Ops/FigureGateTest.cls:30]. The comment now names each reader and where it reads. Found by all four layers.
- [x] [Review][Patch] (low) The rewrap left one 157-character line and broke "With the shipped steps (0) the" / "scan lists no plug-in" across two lines [src/OcuDocket/Test/Ops/FigureGateTest.cls:31-33]. The paragraph is rewrapped, at most 131 characters per line.

Rejected (rework 1 re-review):
- low: `baseline_commit` and `baseline_revision` are now equal, which contradicts the reason in the rework-1 triage log (blind-hunter, acceptance-auditor). The lead's spawn commit `152ee7f4` set `baseline_commit` to this review's diff base, and the fix would edit the spec under review.
- low: the spec's footprint-extension lines omit `FigureGateTest.cls`. This is a spec edit; the cycle log's `dev_complete` line records `footprint_extensions=src/OcuDocket/Test/Ops/FigureGateTest.cls`.
- low: the rework's `mutation:` bullet sits under "Decided in-stage", and its red was "reasoned, not re-applied". This is a spec edit, and the red was observed: log `e31-final-tier2` holds the `RES assert` failure of `TestThePackageHoldsNoExpectedFileButTheEngineFiles` with the seven-file list, the exact mutated state.
- low: the doc comment's count ("eight") must change with every new file (a sub-claim of the rewrap row). The count is true, and it sits beside the list it counts, so a later file edits both in one place.
- low: the method name `TestThePackageHoldsNoExpectedFileButTheEngineFiles` no longer fits. It has not fit since humidity.json was added, it lies outside the rework's range and is not HIGH, and a rename changes a tier 2 method name.
- low: the pinned list holds only for the as-of date 2026-12-11 (edge-case-hunter, verification-gap). Carried from the rework-1 triage: the gap is pre-existing, tier 2 stacks install at the default date, and a guard adds a branch.
- low: the assertion message calls the new file "the Tableau views'" rather than `tableau-views.json`. The message names every file by its owner, and the assertion names the file.

## Spec Change Log

- 2026-12-10 (lead, rework iteration 1, trigger smoke): the merged-tree full tier 2 found FigureGateTest's pinned expected-file list missing this story's `tableau-views.json`; one [Smoke] item added. Footprint extension of this rework: `src/OcuDocket/Test/Ops/FigureGateTest.cls` (not contended; reported in the Epic 31 contract).

- 2026-12-09, lead, re-dispatch after the implement stage's review-step intent gap (D11): the "Refusals" matrix row and its acceptance item now say the view writes are refused with -35 (or -21 or -35 for an UPDATE: the views are not updatable, for every account), and the writes on `SC_Data.Supplier` and the outside-table reads with -99. The refusal and the SELECT-only privilege are unchanged (ruling: decide, the intent is unchanged). The Verification line for `test_tableau_views` drops `-I` (it cannot import `tests` without the working directory). The saved patch `spec-31-1-attempted-change.patch` is applied again and the story resumes at review.

## Review Triage Log

### 2026-12-09 - Review pass
- verdicts: 34 findings - high 0, medium 14, low 18, false 0, maybe-false 2
- routing: one entry is an intent_gap, so every other entry is moot for this run (cascading order). Entries marked `carry` are patch or defer items for the re-dispatch; they were not applied because the tree is reverted.
- findings:
  - `[medium]` `[intent_gap]` Intent layer: the "Refusals" matrix row and the AC ask for SQLCODE -99 on INSERT, UPDATE and DELETE on LateShipments; the stack answers -35 / -21 (non-updatable view) for every account before a privilege check, so the case accepts those codes - evidence: measured by the implement stage (D11), and the views are joins with %EXACT and CAST columns; the matrix cannot be met as worded and the contract is read-only to this stage.
  - `[medium]` `[intent_gap]` Blind hunter: the JDBC refusal rows for the three view writes would pass even if the account held INSERT, UPDATE or DELETE on the views; the pass message overstates - same root as the first entry; only TableauReaderRoleTest (CheckPrivilege) pins the privilege.
  - `[low]` `[patch]` carry. Blind hunter: `.env.example` says the opt-in set after the first install "has no effect", but install.sh reads it on every run, and removing it later leaves COMPOSE_FILE, the port, the password and the published port pinned - comment-only fix.
  - `[low]` `[reject]` Blind hunter: only the value 1 turns Tableau on, silently - same rule as the Superset opt-in; a guard adds a branch and a test for a value nobody is told to use.
  - `[low]` `[reject]` Blind hunter: a COMPOSE_FILE exported in the shell beats .env, so the override may not apply and install.sh would still print the JDBC address - unlikely in everyday use, and the fix adds a post-start probe.
  - `[medium]` `[patch]` carry. Blind hunter: JDBC reads are checked by count only, and a stack that is not the supplied dataset at 2026-12-11 reports "not compared" as a pass - evidence in ci/install-tier/tableau.sh; the case must fail when the figures were not compared (same root as the next four).
  - `[low]` `[reject]` Blind hunter: the Java client and its launch hide their errors (first FROM line, jar path, 2>/dev/null, null password) - the harness always supplies the password and the image; a failure shows as a failed sign-in row.
  - `[medium]` `[defer]` Blind hunter: the install-tier case, TableauViewsTest and TableauReaderRoleTest are not run by CI - the wiring is a mode in .github/workflows/ci.yml, a contended file (D15); recorded in `deferred`.
  - `[low]` `[patch]` carry. Blind hunter: the top-3 test has no tie-break in its ORDER BY; add `, SupplierId`.
  - `[medium]` `[patch]` carry. Edge hunter: tableau-views.json missing from the tree under test makes the case print PASS with nothing compared - same root as the fourth patch entry.
  - `[medium]` `[patch]` carry. Edge hunter: the python helper printing no rows leaves late_ok and stake_ok at 1, so "equal" passes with zero rows compared - same root.
  - `[low]` `[reject]` Edge hunter: an empty line in the password value file makes `grep -F -f` match everything - the file holds one 64-character value that the case reads from .env just before, and a missing password fails an earlier row.
  - `[low]` `[reject]` Edge hunter: a supplier in the views but not in the expected file goes unnoticed in the install tier - the supplied dataset has six suppliers, and tier 2 compares the whole set.
  - `[maybe-false]` `[patch]` carry. Edge hunter: CAST of an empty requested arrival to DATE may not give NULL - would need a tier 2 run with a row whose requested arrival is empty (same root as the SQL edge-case entry below).
  - `[low]` `[reject]` Edge hunter: a malformed date part or a NULL supplierId aborts the read or adds a NULL group - the loader writes ISO dates and every shipment has a supplier in the supplied data.
  - `[medium]` `[patch]` carry. Edge hunter: the supplied data has no late shipment with an empty requested date, so the NULL-DaysLate assertion is vacuous - same root as the SQL edge-case entry below.
  - `[low]` `[reject]` Edge hunter: COMPOSE_FILE naming only the override, or set in the shell, leaves the base file or the mapping out - same as the shell COMPOSE_FILE entry; a hand-made COMPOSE_FILE is outside the supported path.
  - `[low]` `[patch]` carry. Edge hunter: a later run without the opt-in leaves the port published with nothing printed - same root as the `.env.example` comment entry; document it there.
  - `[maybe-false]` `[patch]` carry. Edge hunter: the opt-in set after the first install pins the lines but the account may never be made - what would settle it: an install with the opt-in added to a stack that already ended; D6 says a new volume is needed; the comment entry covers the wording.
  - `[low]` `[patch]` carry. Edge hunter: the `.env.example` "no effect" claim - same root as the `.env.example` comment entry.
  - `[medium]` `[intent_gap]` Edge hunter: the AC's -99 on the view writes is not what the case checks (-35, -21 or -35) - same root as the first entry.
  - `[low]` `[reject]` Edge hunter: the install-tier-cli test's file listing filters out the Java client, so "exactly nineteen case files" is a filter claim - the Java client is checked separately and the count is pinned.
  - `[medium]` `[defer]` Verification gap: the --tableau case is the only test of the .env -> env_file -> Apply -> account chain, and it is not in CI; PasswordVariable, AccountName and RoleName are not pinned by tableau-files.test.sh - the CI step is contended (D15, `deferred`); the cheap literal pin is a `carry` patch (low) for tableau-files.test.sh.
  - `[medium]` `[patch]` carry. Verification gap: no test runs the SQL on the edge rows (alternate BOM row, empty requested arrival, empty supplier name); the supplied data has none, and the matrix edges are oracle-only - add a rollback-wrapped tier 2 method.
  - `[low]` `[patch]` carry. Verification gap: no `mutation:` line for AC1 (views survive restore and a second install), AC4 (only the role; mode 600 and 64 hex; no log leak), AC5 (no opt-in) and AC7 (TOP 3 gives the highest rows).
  - `[medium]` `[patch]` carry. Verification gap: `test_an_order_is_counted_once...` cannot fail (a set is returned, so the expected value is the only possible one).
  - `[medium]` `[patch]` carry. Verification gap: `test_a_shipment_that_is_not_late_holds_up_no_order` builds a shipment whose date window is empty either way, so the late filter is not what it tests.
  - `[low]` `[patch]` carry. Verification gap: the "no order twice" assertion in TableauViewsTest compares a COUNT(*) with itself.
  - `[medium]` `[intent_gap]` Verification gap: the view-write refusals (-35, -21) do not test the privilege - same root as the first entry.
  - `[medium]` `[patch]` carry. Verification gap: the "comparison of nothing" paths in tableau.sh (empty python output, dataset not the supplied one) and the skipped compose-config rows - same root as the fourth patch entry.
  - `[low]` `[patch]` carry. Verification gap: the LIMIT guard in tableau-files.test.sh is case-sensitive; use a case-insensitive match.
  - `[low]` `[reject]` Verification gap: the wrong-password row accepts any login refusal - a successful login on the same port a few lines earlier rules out an unreachable port.
  - `[low]` `[reject]` Verification gap: the port-taken case of install-sh.test.sh can flake if the next port is taken meanwhile - rare, and it fails loudly rather than passing falsely.
  - `[low]` `[reject]` Verification gap: `tabwithbi` counts secrets without the Tableau password - the `tabfirst` case covers it.

### 2026-12-09 - Review pass (re-dispatch, cycle 2)
- verdicts: 34 findings - high 0, medium 4, low 29, false 1, maybe-false 0
- context: the amended spec (Spec Change Log) and the applied patch; the carried patch items of the first pass were applied before the layers ran, so the layers saw them. The intent layer reported no prescriptive finding (it only described the readings; the surfaces it names are covered by TableauViewsTest, TableauReaderRoleTest and the --tableau case).
- findings:
  - `[low]` `[reject]` Blind: only the value 1 turns Tableau on, silently - carried: same rule as the Superset opt-in.
  - `[low]` `[patch]` Blind: the "Tableau account" line is printed on a later opt-in where no account was made - carried: `.env.example` now says the account is made only on a new volume.
  - `[low]` `[patch]` Blind: removing the opt-in leaves the port published - same root as the row above: `.env.example` says so and how to close the port.
  - `[low]` `[patch]` Blind: a Tableau port exported in the shell beats .env in compose - `OCUDOCKET_TABLEAU_PORT` joins the unset line of install.sh; case `tabshellport` pins it (the fake docker logs the variable `up` sees).
  - `[low]` `[reject]` Blind: the published superserver port exposes every account's JDBC sign-in on 127.0.0.1 - D6 is the ruling (U-164, veto window of the lead), loopback only.
  - `[low]` `[reject]` Blind: the JDBC client hides its errors and prints an absolute error code - carried: a failure shows as a failed row; D12 decides the code form.
  - `[low]` `[reject]` Blind: the comparison loops only over suppliers of the file - carried: six suppliers, and tier 2 compares the whole set.
  - `[medium]` `[defer]` Blind: the install-tier case is not wired into CI - carried: the existing `deferred` item (contended `.github/workflows/ci.yml`, D15).
  - `[low]` `[patch]` Blind: header wording of the refusal codes in tableau.sh, and the role test class comment says each test skips - both comments corrected (two role-test methods assert static facts and need no skip; the "eighteen/nineteen" claim reads correctly).
  - `[low]` `[reject]` Blind: no README part - Story 31.3 owns it (the spec forbids it here).
  - `[low]` `[reject]` Edge: a COMPOSE_FILE exported in the shell - carried (same as the unset row for the port; a hand-made COMPOSE_FILE is outside the supported path).
  - `[low]` `[patch]` Edge: a later opt-in pins the lines without an account - same root as the account-line row.
  - `[low]` `[reject]` Edge: only the value 1 - carried, same as the first row.
  - `[low]` `[reject]` Edge: an empty `COMPOSE_FILE=` or password line already in .env gets a second line - a hand-made empty line is outside the supported path and the install still stops on a bad COMPOSE_FILE.
  - `[low]` `[reject]` Edge: the override named as ./bi/tableau/compose.yml is refused - the line install.sh pins is the supported form.
  - `[low]` `[reject]` Edge: one-sided supplier comparison - carried (same as the Blind row).
  - `[low]` `[reject]` Edge: the wrong-password row accepts any refusal - carried: the sign-in just before it rules out an unreachable port.
  - `[low]` `[reject]` Edge: a NULL supplierId - carried: every shipment of the supplied data has a supplier.
  - `[low]` `[reject]` Edge: a malformed date text aborts a view read - carried: the loader writes ISO dates.
  - `[low]` `[patch]` Edge: the edge test rolls back to level 0, not to the level before its TSTART - it records `$TLevel` first and rolls back to it.
  - `[medium]` `[defer]` Edge: the --tableau case is not run by CI - the same `deferred` item.
  - `[low]` `[patch]` Verification gap: no `mutation:` line for AC1, AC4, AC5, AC7 and the edge method - recorded below (each run and reverted).
  - `[medium]` `[defer]` Verification gap: the --tableau case has no executed test host in CI - the same `deferred` item.
  - `[low]` `[reject]` Verification gap: the JDBC refusals of view writes cannot fail on a privilege - D11 and the amended matrix row: the privilege is pinned by TableauReaderRoleTest (`CheckPrivilege`), and the installed account holds only that role.
  - `[medium]` `[patch]` Verification gap: no test for a failed secret in the Tableau block (removing `|| die` leaves an empty password and an install that goes on) - cases `tabod-short`, `tabod-text` and `tabod-none` added; removing `|| die` makes all three red.
  - `[false]` `[reject]` Verification gap: `test_an_order_is_counted_once...` cannot fail - it also asserts the raw link count (3), and returning a list instead of a set from `orders_at_stake` turns it red (run).
  - `[low]` `[reject]` Verification gap: tableau-files.test.sh pins view text by grep - the spec asks for it; behavior is pinned in tier 2.
  - `[low]` `[reject]` Verification gap: the docker compose rows skip without docker compose - the header states the reason; CI has it.
  - `[low]` `[patch]` Verification gap: the days-late test has no size assertion on the suppliers - added (six); the `<> DATEDIFF` clause stays, the `<= 0` clause and the per-supplier sum are the real checks.
  - `[low]` `[reject]` Verification gap: the wrong-password row accepts any refusal - carried.
  - `[low]` `[reject]` Verification gap: the edge fixture's fixed uids have no pre-clean - a killed process rolls its transaction back, and the test checks the rollback.
  - `[low]` `[reject]` Verification gap: the JDBC client does not wait for port 1972 - the same instance answered the status call just before; no flake seen in the runs.
  - `[low]` `[patch]` Verification gap: tableau-files.test.sh is mode 644 beside 755 siblings - mode set to 755.
  - `[low]` `[reject]` Verification gap: a COMPOSE_FILE naming only the override passes the guard - carried.

### 2026-12-10 - Review pass (rework 1, follow-up)
- verdicts: 4 findings - high 0, medium 0, low 3, false 1, maybe-false 0 (edge-case hunter: none; intent-alignment auditor: descriptive, none)
- findings:
  - `[low]` `[patch]` Blind: the doc comment of `FigureGateTest` said "seven" for eight listed files - corrected to "eight".
  - `[low]` `[reject]` Blind: the [Smoke] checkbox and a verification note were missing - the item is ticked at finalize and the run is recorded under Verification; a spec edit is not a finding.
  - `[false]` `[reject]` Blind: `baseline_commit` against `baseline_revision` disagree - `baseline_commit` is the story's first base and `baseline_revision` this pass's diff base; they differ by design.
  - `[low]` `[reject]` Verification gap: the test builds its folder from the instance's as-of date and does not pin it - pre-existing, the class runs on install-tier stacks whose as-of date is the default; the fix is more than a direct correction.

## Design Notes

**Governing ADs:**
- AD-1: the oracle is in tests and the core stays pure; layers rule (c) applies.
- AD-2: the role declaration is found by subclass query, and the expected file by its path.
- AD-4: one lateness rule (Timeliness) and one unshipped rule (AR-31).
- AD-12: the views and the account are in the saved copy, and a restore keeps them.
- AD-13: the views read product business data and write nothing.
- AD-17: `install.sh` pins ports and generates secrets, holding no install logic.
- AD-21: expected/ is the only place for these figures. Tier 1 shows engine = expected, and tier 2 shows view = expected.
- AD-22 and AD-23: tiers, and stacks only through `ci/stack.sh`.
- AD-24 is not touched.
- **Spine update for the lead (Rule 20):** AD-17's `install.sh` sentence names the web and Superset ports and Superset's secrets. Add "with `OCUDOCKET_TABLEAU=1`, the Tableau superserver port on 127.0.0.1 through `bi/tableau/compose.yml`, and the Tableau reader's password". This extends the rule and contradicts nothing.

**Decided in-stage** (the security-posture, privilege, secret and public-text items are veto-window items for the lead):
- **D1 Mechanism:** class-defined views (`ClassType = view` with `ViewQuery`, as IRIS's own `INFORMATION.SCHEMA` views are written). They compile with the package on both paths, the text is constant, they are in the saved copy, and a recompile is idempotent (`Roles()` grants again after Compile). DDL run by the installer would be state that lives outside the class files.
- **D2 "Late"** = `OnTime.Timeliness` `Late` (Boundaries). The as-of date is read by neither the KPI nor the views; it selects the expected folder. In the supplied data every recorded arrival is on or before 2026-12-11 (measured). The 23 shipments still on the way past their requested date at that date are the overdue KPI's, not this view's.
- **D3 Orders at stake:** order O is at stake for supplier X when all of these hold:
  - a late shipment S of X has a line for part P;
  - a BOM row that is not alternate puts P in basket B;
  - O has an unshipped line (AR-31: `%EXACT(orderStatus)` is `Open` or `PartialShip`, and no sales shipment line with `quantityShipped > 0` ships the line) for basket B;
  - O's requested ship date (date part) is on or after S's requested arrival date and before S's actual arrival date. In plain words, the part was due in time for the order and arrived after the order was due to ship.

  Measured on the supplied data at 2026-12-11, SUP-0001 to SUP-0006 hold up 1, 87, 35, 49, 73 and 12 orders. Their union is 94, which is the engine's `late_sales_orders`. The simpler product-only link (no dates) gave the same 504 orders for every supplier, which cannot tell Sam whom to call. The rule changes no product figure and contradicts no AD.
- **D4 Privileges (measured 2026-12-09 on the throwaway bare stack `e311p`, since torn down):**
  - A role with no resource, granted SELECT on a view only, read the view, and a view over that view, over JDBC 3.10.5 at 127.0.0.1:1972.
  - IRIS refused, with code -99, SELECT on the base table, INSERT, UPDATE and DELETE on the view, UPDATE on the base table, and SELECT on another table.
  - So the grants are SELECT on the three views and nothing else.
- **D5 Names and Rule 2:** `TableauReaderRole` extends the sibling `BiReaderRole` by subclass with parameter overrides only, so no code is copied and the sibling is unchanged. `TableauReaderRoleTest` copies the sibling test's `Holds`/`RoleResourcesOf` helpers, because `BiReaderRoleTest` is bound to `BiReaderRole` by literal names and must stay unchanged.
- **D6 Port opt-in (security posture):**
  - `OCUDOCKET_TABLEAU=1` in `.env` makes `install.sh` pin `COMPOSE_FILE=docker-compose.yml:bi/tableau/compose.yml`, `OCUDOCKET_TABLEAU_PORT` (1972 or the next free one up to 2071) and the password.
  - Measured with `docker compose config`: a `.env` `COMPOSE_FILE` line adds `127.0.0.1:<port>->1972` and nothing else; without the line, the config is unchanged.
  - Default installs and plain stacks are untouched, so no existing test changes its expectation. `docker-compose.yml` needs no line, because `env_file: .env` carries the password. `ci/stack.sh` needs no option, because `--env OCUDOCKET_TABLEAU=1` exists.
  - The opt-in must come before the first install. A later opt-in needs a new volume, like Superset's profile (AD-12: nothing is created after capture).
  - Story 31.2's stack for the Planner is `ci/stack.sh up --env OCUDOCKET_TABLEAU=1 ...`.
- **D7 Test route:** the Tableau driver, run in a one-off container of the pinned image, reaches the stack's published 127.0.0.1 port through `host.docker.internal`. Measured: a one-off container reached slot B's 127.0.0.1:1961 that way. This proves the port, the account and the driver Tableau uses. The host has no Java, and the jar is never committed.
- **D8 Expected owner** `tableau-views` (not a plug-in, so the install never compares it). Its figure names are listed under Execution.
- **D9:** string columns go through `%EXACT` (GROUP BY collation trap). That a column's collation carries through the view is an (inference); the tier 2 GROUP BY assertion pins it.
- **D10 Public text:** the two `install.sh` closing lines and the `.env.example` comment are written in the style of the Superset lines.

- **D16 Edge rows by SQL (review pass):** `src/OcuDocket/Test/Product/TableauEdgeFixture.cls` (a test helper under Test/Product, where product SQL is allowed by layers rule (c)) writes the matrix's edge rows inside the caller's transaction, and `TableauViewsTest.TestTheEdgeRowsOfTheMatrixGiveTheirViewRows` rolls them back. A `%DateTime` column refuses an empty string by SQL (-104), so the missing requested arrival is NULL; the required columns are uid and lineNumber (-108 otherwise).

**Lead notes at spec validation (2026-12-09):**
- Rulings: D3 veto U-162, D4 veto U-163, D6 veto U-164, D10 veto U-165 (all kept as planned unless the owner reverses them); D1, D2, D5, D7, D8, D9 decided.
- Slot B is compile-only for this story: load and compile the classes there, run nothing, and create no role, user or grant on the slot. If compiling a class there would make a role, account or SQL grant (for example a projection or a `Roles()` call run by compile), compile that class only on a throwaway stack instead.
- AD-17: the Tableau port and password pinning are the same kinds of action AD-17 already allows `install.sh` (pin ports, generate secrets once, never print them, no install logic). Bringing the AD-17 text up to date is put to the orchestrator by the lead. It does not block this story, and no stage edits the spine.
- The Tableau password must appear in no test output, log, report or spec: tests print only SQLCODEs and PASS/FAIL lines.

**Consumed-by:**
- Story 31.2: the `.twb` connects as `ocudocket_tableau` and reads the three views, and its query test compares them with tableau-views.json. It also uses the stack recipe in D6.
- Story 31.3: the README part names the views, the account and the opt-in.

**Consumes:** `OcuDocket.Ops.BiReaderRole` (Story 8.5, by subclass), `Installer.EnsureAccount`, the on-time KPI and cube (Epic 8: `OnTimeTest.Values`, `KpiFixture.Declared`), and the engine functions in the Code Map. The integration row of the I/O matrix exercises a real reader (JDBC) against a real stack.

**Footprint extensions to report:** `install.sh`, `.env.example`, `ci/install-tier.sh`, `ci/tests/install-sh.test.sh`, `ci/tests/install-tier-cli.test.sh`, `python/tests/test_tableau_views.py`, `src/OcuDocket/Test/BI/TableauViewsTest.cls`, `src/OcuDocket/Test/Ops/TableauReaderRoleTest.cls`, and `ci/tests/tableau-files.test.sh` (in the footprint). Search `ci/tests/` for other pins of the install-tier usage line or the tier 2 class list, and update them additively.

## Verification

Run from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-31` with `export TMPDIR=<tmp>/claude-501/s/910604696282/scratchpad OCD_STACK_CAP=8`. One command per foreground call, with `timeout: 600000`.

Fresh tree (built once per pass):

```sh
idx=$(mktemp -u "$TMPDIR/idx.XXXXXX")
t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree)
D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-311
bash ci/release-tree.sh --ref "$t" "$D"
```

To run class C on stack S:

```sh
printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","C","/nodelete")\n' | bash ci/stack.sh session --name S SC
```

**Commands:**
- `(loop)` `(cd python && python3 -B -m unittest tests.test_tableau_views)` -- expected: OK
- `(loop)` `bash ci/tests/tableau-files.test.sh` -- expected: every line PASS
- `(loop)` `bash ci/tests/install-sh.test.sh` -- expected: every line PASS
- `(loop)` `bash ci/tests/install-tier-cli.test.sh` -- expected: every line PASS
- `(loop)` `bash ci/static-checks.sh` -- expected: exit 0 (layers, hermetic, signature included)
- `(loop)` Load and compile the 3 view classes, `TableauReaderRole` and the 2 test classes on slot B (`iris_doc_load` + `iris_doc_compile`, `server: ocudocket-slot-b`, `namespace: SC`) -- expected: clean compile; nothing is run there
- `(loop)` `bash ci/stack.sh up --name e311k --from "$D"` -- expected: `attempt=1`
- `(loop)` `TableauViewsTest` on `e311k` -- expected: every method passes; the total equals its Test methods
- `(loop)` `TableauReaderRoleTest` on `e311k`, then `bash ci/stack.sh down --name e311k` -- expected: every method passes; the stack is removed
- `(loop)` `bash ci/install-tier.sh --tree "$D" --tableau` -- expected: every line PASS, `tableau_seconds=` printed, the stack removed. The harness may background it; wait for it
- `(once)` `bash ci/install-tier.sh --tree "$D" --bi` -- expected: every line PASS, including "port 1972 of the instance is not published" (`bi.sh` unchanged; about 75 s locally)
- `(once)` `bash ci/install-tier.sh --tree "$D" --stack` -- expected: PASS (plain stacks unchanged)
- `(once)` `bash ci/install-tier.sh --tree "$D" --ipm clean` -- expected: PASS (the views compile on the IPM path, the role exists, no account)
- `(once)` `OnTimeTest`, then `BiReaderRoleTest`, then `StepOneDeclarationsTest`, each in its own call on a fresh `e311n` stack, then `down` -- expected: all pass
- `(once)` `bash ci/tests/python-unit.test.sh` -- expected: PASS
- `(once)` `git diff --stat 0dc94695 -- src/OcuDocket/Ops/BiReaderRole.cls superset ci/install-tier/bi.sh ci/tests/superset-compose.test.sh ci/tests/superset-files.test.sh ci/tests/superset-python.test.sh ci/tests/superset-report.test.sh docker-compose.yml ci/stack.sh` -- expected: empty output (Story 8.5's files byte-identical; a one-time check, never a committed test)
- `(once)` `for t in ci/tests/superset-*.test.sh ci/tests/package-files.test.sh ci/tests/signature.test.sh ci/tests/layers.test.sh ci/tests/stack-sh.test.sh; do bash "$t" >/dev/null || echo "FAILED $t"; done` -- expected: no FAILED line

**Shared surfaces:**
- `install.sh`'s `.env` lines and closing lines (`install-sh.test.sh`).
- The install-tier usage line (`install-tier-cli.test.sh`).
- The rank-1 declaration list (relative-order tests).
- The tier 2 class list (`ci/tier.sh 2 --list`).
- The SQL schemas and tables that INFORMATION_SCHEMA lists.
- `expected/supplied/2026-12-11/`'s file set.

Every test added or changed passes on a fresh environment, in either order.

**Manual checks (if no CLI):**
- Record one `mutation:` line per AC. Examples:
  - LateShipments with `>=` for `>` → `TableauViewsTest` red.
  - D3 with `<=` on the actual arrival → `TableauViewsTest` and `test_tableau_views` red.
  - `Tables` with `SC_Data.SupplyShipment` added → `TableauReaderRoleTest` red.
  - `install.sh` echoing the password → `install-sh.test.sh` red.
  - The override bound to `0.0.0.0` → `tableau-files` red.
  - `ORDER BY ... LIMIT 3` in a test query → `tableau-files` red.
- Record `tableau_seconds=` and the measured answer of D9.

**Recorded by the implement stage (2026-12-09):**
- `tableau_seconds=86` (up 60 s; the case ran with the Tableau port 1973 because the host's 1972 is held by another container). `--stack` 28 PASS, `--ipm clean` 40 PASS, `--tableau` all PASS.
- D9 measured: a `GROUP BY SupplierName` over `LateShipments` gives the six names exactly as `SC_Data.Supplier` stores them (`TestAGroupByOnTheSupplierNameGivesTheNameAsTheSupplierTableStoresIt`): the `%EXACT` collation carries through the class-defined view.
- Measured on the supplied data at 2026-12-11: `LateShipments` 286 rows (17, 106, 29, 19, 108, 7 for SUP-0001 to SUP-0006), `OrdersAtStake` 257 pairs (1, 87, 35, 49, 73, 12); `tableau-views.json` was written by `python/tests/test_tableau_views.py` `write()` from the oracle, and the union of its ids is the engine's `late_sales_orders` (94) (a tier 1 test).
- The `--bi` case ran in the review pass (see below): 96 PASS, including "bi: port 1972 of the instance is not published"; `bi.sh` is byte-identical to `0dc94695`.
- mutation: `>` to `>=` on the arrival date in `LateShipments` (applied on a stack, then restored) -> `TableauViewsTest` red in 4 methods (late count, days late, Timeliness equality, top 3); reverted, all 8 pass.
- mutation: `<` to `<=` on the actual arrival in `OrdersAtStake` -> `TableauViewsTest.TestTheOrdersAtStakeOfEachSupplierAreTheFilesIds` red; the same `<=` in the oracle of `test_tableau_views.py` -> 3 tests red; reverted.
- mutation: `SC_Data.SupplyShipment` added to `TableauReaderRole.Tables` -> `TableauReaderRoleTest` red (`TestTheRoleReadsTheThreeViewsAndWritesNothing`, `TestASecondApplyChangesNothing`); the grant was revoked on the stack and the class restored. `SC_Data.PurchaseOrder` added in the tree under test -> `--tableau` red (select-orders ran, and "1 statement(s) that must be refused ran"), before and after the restore.
- mutation: `install.sh` echoing the password -> `install-sh.test.sh` red ("Tableau first run: the closing lines ... the password is printed"); restored.
- mutation: the override bound to `0.0.0.0` -> `tableau-files.test.sh` red (two rows); restored.
- mutation: `LIMIT 3` appended to the ranked query of `TableauViewsTest` -> `tableau-files.test.sh` red ("LIMIT stands in"); restored.

**Recorded by the review pass (2026-12-09, re-dispatch):**
- mutation (AC1, views survive restore and a second install): `SqlTableName = Suppliers` renamed to `SuppliersX` in the tree under test -> `--tableau` red at `ci/stack.sh up` (the install cannot grant on `OcuDocket_BI_Tableau.Suppliers`); the unmutated tree passes the schema row and the count rows after the install, after the restore and after the second install (30 PASS).
- mutation (AC4, mode and secret): the `chmod 600 .env` line removed from the Tableau block of `install.sh` -> `install-sh.test.sh` red ("Tableau first run: .env is -rw-r--r--"); `|| die` removed from the Tableau secret -> `tabod-short`, `tabod-text` and `tabod-none` red; restored with cp.
- mutation (AC5, no opt-in): the opt-in test of `install.sh` changed to `!= 7` -> `install-sh.test.sh` red (the three "no Tableau opt-in" cases and the port case); restored with cp.
- mutation (AC7, ranked read): `ORDER BY 2 DESC, 1` changed to `ASC` in `TableauViewsTest` -> `TestTheTopThreeSuppliersByLateShipmentsAreTheHighestOfTheFile` red; restored, 9 of 9 pass.
- mutation (matrix edges): the `isAlternate` condition removed from `OrdersAtStake` (on a stack) -> `TestTheEdgeRowsOfTheMatrixGiveTheirViewRows` red; restored. `>` to `>=` on the arrival date -> also red in that method (an arrival on the due date would be late).
- mutation (shell port): `OCUDOCKET_TABLEAU_PORT` removed from the unset line of `install.sh` -> case `tabshellport` red; restored with cp.
- mutation (oracle): `days <= 0` changed to `days < 0` -> 7 tests red including the on-time-date test; `orders_at_stake` returning a list -> 3 tests red including `test_an_order_is_counted_once...`; both restored with cp.
- Final loop (fresh tree `ocd-311` from the patched tree): tier 1 `test_tableau_views` 23 OK; `tableau-files.test.sh` 15 PASS; `install-sh.test.sh` 67 PASS; `install-tier-cli.test.sh` PASS; `static-checks.sh` exit 0; slot B compile clean (nothing run there); `TableauViewsTest` 9 of 9 and `TableauReaderRoleTest` 7 of 7 on `e311k`; `--tableau` 30 PASS, `tableau_seconds=86` (Tableau port 1973: the host's 1972 is held by another container); `--bi` 96 PASS ("bi: port 1972 of the instance is not published (the listing holds the web port ...)"); `--stack` 28 PASS; `--ipm clean` 40 PASS; `OnTimeTest` 11, `BiReaderRoleTest` 6 and `StepOneDeclarationsTest` 9 pass on `e311n`; `python-unit.test.sh` PASS (1025 tests); the one-time `git diff --stat 0dc94695` over Story 8.5's files is empty; the Superset, package-files, signature, layers and (with `OCD_STACK_CAP` unset: the cap case counts stacks) stack-sh tests pass.

**Decided in-stage (implement):**
- **D11 View writes:** IRIS answers an INSERT, UPDATE or DELETE on the three views with SQLCODE -35 (or -21 for an UPDATE, -35 on a repeat): the views are not updatable (a join, `%EXACT` and `CAST` columns), for every account, `_SYSTEM` included, before IRIS looks at a privilege. The matrix row asked for -99. `ci/install-tier/tableau.sh` therefore pins -35 / -21 or -35 / -35 for the view writes and -99 for the writes on `SC_Data.Supplier` and the two base-table reads; `TableauReaderRoleTest` pins the privilege itself (no I, U, D or A on a view, SELECT on each; type 3 of `CheckPrivilege`).
- **D12 The JDBC refusal codes** are printed as SQLCODEs (negative) by `tableau-reader.java`; the driver's `getErrorCode()` is the magnitude.
- **D13 Existing-test edit (footprint extension):** `python/tests/test_dashboards_source.py` `cubes_defined()` listed `src/OcuDocket/BI/` and opened every entry, so the new `Tableau/` folder made two tests fail with IsADirectoryError. It now skips entries that are not files (two lines).
- **D14 Late shipments with no requested arrival** are late (Timeliness) with `ExpectedDate` and `DaysLate` NULL and hold up no order (the date window needs both dates); the oracle and `tableau-views.json` agree.
- **D15 CI wiring** of `--tableau` (a mode in `.github/workflows/ci.yml`, whose job lists `package-files.test.sh` pins) is not done: the workflow is a contended file. The lead decides.
- mutation (rework 1, FigureGateTest): `tableau-views.json` dropped from the expected list of `TestThePackageHoldsNoExpectedFileButTheEngineFiles` (the state of the list in the failing run, log e31-final-tier2) -> that method red on the stack, the folder holding `tableau-views.json`; reasoned from that run's `RES assert` line, not re-applied. `freshcls.sh 31.1r OcuDocket.Test.Ops.FigureGateTest` on the fixed tree: `result=pass`, forward and reversed 3 passed 0 failed.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Three class-defined, read-only views in `OcuDocket_BI_Tableau` (Suppliers, LateShipments, OrdersAtStake), each with one constant `ViewQuery`; the role `OcuDocket_TableauReader` and the account `ocudocket_tableau` (`TableauReaderRole`, a parameter-only subclass of `BiReaderRole`); the `OCUDOCKET_TABLEAU=1` opt-in in `install.sh` (override `bi/tableau/compose.yml`, the port pinned once, the 64-hex password generated once into `.env` mode 600); `expected/supplied/2026-12-11/tableau-views.json`; tests at tier 1, tier 2 and the install tier (`--tableau`). This pass resumed at review after the lead's amendment of the Refusals row (-35 / -21 for the view writes, -99 for the outside tables), applied the carried items of the first review and ran the four review layers again.

**Files changed.**
- New: `src/OcuDocket/BI/Tableau/{Suppliers,LateShipments,OrdersAtStake}.cls`; `src/OcuDocket/Ops/TableauReaderRole.cls`; `bi/tableau/compose.yml`; `expected/supplied/2026-12-11/tableau-views.json`; `python/tests/test_tableau_views.py`; `src/OcuDocket/Test/BI/TableauViewsTest.cls`; `src/OcuDocket/Test/Ops/TableauReaderRoleTest.cls`; `src/OcuDocket/Test/Product/TableauEdgeFixture.cls`; `ci/tests/tableau-files.test.sh`; `ci/install-tier/tableau.sh`; `ci/install-tier/tableau-reader.java`.
- Changed (additive): `install.sh`, `.env.example`, `ci/install-tier.sh` (`--tableau`), `ci/tests/install-sh.test.sh`, `ci/tests/install-tier-cli.test.sh`, `python/tests/test_dashboards_source.py` (skips folders in `cubes_defined()`).

**Review findings.** Patches applied this pass: the Tableau port exported in the shell (unset line plus case `tabshellport`), the failed-secret path (`tabod-*` cases), `.env.example` wording, the transaction level in the edge test, a size assertion in the days-late test, comment corrections, the file mode of `tableau-files.test.sh`, and the mutation lines. Carried items of the first pass, applied before the layers ran: the --tableau case fails when nothing was compared; the SQL edge-row test and its fixture; two oracle tests made falsifiable; the top-3 tie-break; the case-insensitive LIMIT guard; the literal pins of the role names. Deferred: the CI wiring of `--tableau` (the existing `deferred` item, contended `.github/workflows/ci.yml`). Rejected rows carry their reasons in the triage log.

**Follow-up review recommended:** false. This pass patched one medium (the failed-secret path); the other patches are low.

**Verification performed.** See "Recorded by the review pass": every `(loop)` and `(once)` line ran on the final tree and passed (tier 1: 23 oracle tests, 15 + 67 file and install rows; tier 2: `TableauViewsTest` 9 of 9, `TableauReaderRoleTest` 7 of 7; install tier: `--tableau` 30 PASS with `tableau_seconds=86`, `--bi` 96 PASS including "port 1972 of the instance is not published", `--stack` 28, `--ipm clean` 40). Stacks `e311k`, `e311n` and the `--tableau`, `--bi`, `--stack` and `--ipm` stacks were torn down by this session. Slot B only loaded and compiled classes.

**Residual risks.** The `--tableau` case is not run by CI until the lead adds the mode to `.github/workflows/ci.yml` (D15); the two tier 2 classes and the tier 1 tests run with their tiers. The opt-in must be set before the first install (documented in `.env.example`). The JDBC refusal rows for view writes accept -35 / -21 because the views are not updatable; only `TableauReaderRoleTest` pins the privilege.

**Footprint extensions:** `install.sh`, `.env.example`, `ci/install-tier.sh`, `ci/tests/install-sh.test.sh`, `ci/tests/install-tier-cli.test.sh`, `python/tests/test_dashboards_source.py`, `python/tests/test_tableau_views.py`, `src/OcuDocket/Test/BI/TableauViewsTest.cls`, `src/OcuDocket/Test/Ops/TableauReaderRoleTest.cls`, `src/OcuDocket/Test/Product/TableauEdgeFixture.cls`, `ci/tests/tableau-files.test.sh`, `expected/supplied/2026-12-11/tableau-views.json`.

**Recorded by the QA stage (2026-12-10):**
- (QA) Gap filled: `src/OcuDocket/Test/BI/TableauViewsTest.cls` gains `TestTheOrdersAtStakeOfAllSuppliersTogetherAreTheEnginesLateSalesOrders` (U-162 keep): the engine owner's `sales.late-orders` is 94, the union of the file's ids is 94, and the distinct `SalesOrderId` of the VIEW over all suppliers equals that set (no extra, none missing, same count). The class now has 10 Test methods; all 10 pass on stack `e311q1` (tier 2).
- (QA) Test files created: none new; one existing test class extended (above).
- mutation (AC3 and U-162, tier 2): the `NOT EXISTS` (unshipped) clause removed from `OrdersAtStake` on stack `e311q1` (distinct orders 107, not 94) -> `TestTheOrdersAtStakeOfAllSuppliersTogetherAreTheEnginesLateSalesOrders` red, with `TestTheOrdersAtStakeOfEachSupplierAreTheFilesIds` and `TestTheEdgeRowsOfTheMatrixGiveTheirViewRows`; restored, distinct 94 again.
- mutation (U-162, tier 1): one id held by only one supplier removed from `tableau-views.json` -> `test_the_orders_at_stake_of_all_suppliers_are_the_engines_late_sales_orders` red (with three file tests); restored with cp.
- mutation (AC2, tier 1): `days <= 0` to `days < 0` in the oracle -> 7 tests red; restored with cp.
- mutation (AC3, tier 1): `<=` to `<` on the requested arrival in `stake_links` -> 3 tests red; the unshipped rule widened to all order lines -> 4 tests red; restored with cp.
- mutation (AC1, constant text, no `hoursDelayed`): `hoursDelayed` added to the LateShipments query -> `tableau-files.test.sh` red (two rows); restored with cp.
- mutation (AC4, role): `SC_Data.SupplyShipment` added to `TableauReaderRole.Tables` on `e311q1`, `Apply` run -> `TableauReaderRoleTest` red (`TestTheRoleReadsTheThreeViewsAndWritesNothing`, `TestASecondApplyChangesNothing`).
- mutation (AC4, secret): `install.sh` printing the generated value -> `install-sh.test.sh` red ("Tableau first run: closing lines missing ... or the password is printed"); restored with cp.
- mutation (AC5, no opt-in): the opt-in test of `install.sh` (line 324) turned to `!= 1` -> `install-sh.test.sh` red (15 rows); restored with cp.
- mutation (AC6, Story 8.5 untouched): one line appended to `BiReaderRole.cls` -> the one-time `git diff --stat 0dc94695` check shows 1 insertion; restored with `git checkout`, the check is empty again.
- mutation (AC7, TOP not LIMIT): `limit 3` appended to the ranked query of `TableauViewsTest` -> `tableau-files.test.sh` ("LIMIT stands in") red; restored with cp.
- QA runs on the final tree: tier 1 `test_tableau_views` 23 OK; `tableau-files.test.sh` all PASS; `install-sh.test.sh` 67 PASS; `static-checks.sh` exit 0; `TableauViewsTest` 10 of 10 and `TableauReaderRoleTest` 7 of 7 on `e311q1`; `--tableau` 30 PASS, `tableau_seconds=80`, no 64-hex string in its output; slot B: the changed test class loaded and compiled only. Stack `e311q1` and the `--tableau` stack are removed.

**Recorded by the code review (2026-12-09):**
- mutation (Suppliers name, review patch): SupplierName of `Suppliers` back to `%EXACT(sp.name)` on stack `e311r1` -> `TestTheEdgeRowsOfTheMatrixGiveTheirViewRows` red ("and Suppliers shows its uid as its name"); restored.
- mutation (LateShipments NULL name): `sp.name IS NULL OR` removed -> the same method red ("it shows the supplier's uid as its name, and two days late"); restored.
- mutation (exact order status): `%EXACT(so.orderStatus)` changed to `so.orderStatus` -> the same method red (the at-stake list holds ZZ-SO-LOWER); restored.
- mutation (OrdersAtStake columns): CustomerId taken from `ol.uid` -> the same method red on each at-stake row, and `TestTheOrdersAtStakeOfEachSupplierAreTheFilesIds` red; restored. (These four were applied in one compile; each went red on its own assertion.)
- mutation (GROUP BY over OrdersAtStake): SupplierName of `OrdersAtStake` as `%SQLUPPER(late.SupplierName)` -> `TestAGroupByOnTheSupplierNameGivesTheNameAsTheSupplierTableStoresIt` red (six upper-case groups). Measured: the text without the `%EXACT` wrap passes it (10 of 10), so the collation carries through LateShipments (D9 for OrdersAtStake); the wrap matches the Boundaries line. Restored; the stack's three view texts were compared equal to the files, and 10 of 10 pass.
- mutation (role, the tables the views read): `GRANT SELECT ON SC_Data.BOM TO OcuDocket_TableauReader` on `e311r1` -> `TestTheRoleReadsTheThreeViewsAndWritesNothing` red ("no SELECT on SC_Data.BOM"); revoked, 7 of 7.
- mutation (own Step): `Parameter Step = "0";` removed from `TableauReaderRole` -> `tableau-files.test.sh` red; restored with cp.
- mutation (COMPOSE_FILE last): install.sh as reviewed (COMPOSE_FILE pinned before the port and the password) -> `tabod-short`, `tabod-text`, `tabod-none` red ("COMPOSE_FILE lines 1"); restored with cp.
- mutation (AC4, only in .env): install.sh also writing the password to `.tableau-copy` -> "Tableau first run: the password is in 1 other file(s) of the folder" red; restored with cp.
- hermeticity: with `COMPOSE_FILE` and `OCUDOCKET_TABLEAU_PORT` exported, the reviewed `tableau-files.test.sh` fails both config rows; the patched one passes them.
- Final runs on the patched tree (fresh tree `ocd-311`): `test_tableau_views` 23 OK; `tableau-files.test.sh` 15 PASS; `install-sh.test.sh` 68 PASS; `install-tier-cli.test.sh` PASS; `static-checks.sh` exit 0; `python-unit.test.sh` PASS (1025 tests); slot B: the three views, `TableauReaderRole`, `TableauEdgeFixture` and the two test classes loaded and compiled clean, nothing run; `e311r1`: `TableauViewsTest` 10 of 10 and `TableauReaderRoleTest` 7 of 7, then torn down; `--tableau` 30 PASS, `tableau_seconds=87` (Tableau port 1973), no 64-hex string in its output, its stack removed. Before the patches: the Superset, package-files, signature, layers and (with `OCD_STACK_CAP` unset) stack-sh tests passed, and Story 8.5's files are byte-identical to `0dc94695`.

**Rework 1 (smoke, FigureGateTest).** Changed `src/OcuDocket/Test/Ops/FigureGateTest.cls` only (outside the epic footprint, uncontended): `TestThePackageHoldsNoExpectedFileButTheEngineFiles` names `tableau-views.json` in its assertion, message and doc comment. Review: 4 findings, 1 low patched (the doc comment's file count), 3 rejected with reasons in the triage log. Follow-up review recommended: false (no high patched). Verification: `freshcls.sh 31.1r OcuDocket.Test.Ops.FigureGateTest` `result=pass`; `bash ci/static-checks.sh` rc 0.
