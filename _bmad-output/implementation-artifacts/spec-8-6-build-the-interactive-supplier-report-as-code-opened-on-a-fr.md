---
title: 'Story 8.6: Build the interactive supplier report as code, opened on a fresh install'
type: 'feature'
created: '2026-12-05'
status: 'done'
baseline_revision: 'ebcefe5b314a6c32a559f51245e72af17390fcdf'
baseline_commit: 'ebcefe5b314a6c32a559f51245e72af17390fcdf'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-8-context.md'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-8-5-run-superset-in-the-docker-install-connected-to-the-sco-data.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Story 8.5 runs Superset beside the instance with a read-only connection, `SCO data`, but Superset holds no report. FR-49 asks for a prebuilt interactive report on a fresh Docker install. In it Sam picks a supplier, sees that supplier's late shipments and decides whom to call. A reviewer must open it read-only, and its figures must agree with `expected/` and with Epic 5's on-time KPI.

**Approach:**
- The report is committed as a Superset dashboard bundle under `superset/report/`. It holds one SQL (virtual) dataset of late supplier shipments, three charts, one dashboard with a native supplier filter, and a short text block.
- The container's start script imports the bundle on every start, onto 8.5's `SCO data` connection (fixed UUID). Then it gives Superset's anonymous `Public` role exactly the read-only permissions the report needs.
- "Late" is the on-time KPI's rule (cube `OcuDocketOnTime`, `Timeliness`): delivered, and the date part of the arrival is after the date part of the requested arrival.
- The `--bi` install-tier case, on a step 1 stack, proves the report through Superset's REST API and in Chromium. It checks the figures against `expected/` and against the `OcuOnTime` tile of `GET /v1/kpis`. It also checks that an anonymous viewer can change nothing.

## Boundaries & Constraints

**Always:**
- **The bundle.**
  - It sits under `superset/report/` in Superset 6.1's export layout (`metadata.yaml`, `databases/`, `datasets/`, `charts/`, `dashboards/`). It is made by building the report through the REST API on a throwaway `--bi` stack, then exporting it (`GET /api/v1/dashboard/export/`) and unzipping the export.
  - Its one database file has the UUID of `superset/sco-data.uuid`. Its URI carries no password (Superset's masked `XXXXXXXXXX` is fine), and it has `allow_dml: false`.
  - It holds no secret and no 64-hex literal. Every UUID in it is fixed.
- **The dataset (DW-191).** The report's only dataset is a SQL (virtual) dataset on `SCO data`. It reads `SC_Data.SupplyShipment`, `SC_Data.Supplier` (the name) and `SC_Data.SupplyShipmentLine` (the shipment's purchase order, `MIN(purchaseOrderId)`; each shipment has exactly one in the supplied data). Its columns are:
  - `supplier`: the supplier's name, or the `supplierId` when the supplier has no row;
  - `purchaseOrder`;
  - `requestedDelivery`: `CAST(requestedTimeOfArrival AS DATE)`;
  - `delivered`: `CAST(actualTimeOfArrival AS DATE)`, marked temporal;
  - `daysLate`: `DATEDIFF('dd', requestedDelivery, delivered)`.
  - Its rows are the late shipments only: `actualTimeOfArrival IS NOT NULL` and either `requestedTimeOfArrival IS NULL` or the date part of the arrival is after the date part of the requested arrival. That is `OcuDocket.BI.OnTime.Timeliness` "Late". `hoursDelayed` is never read. No physical dataset is made.
- **The charts and the dashboard** (their text: Design Notes, Decided in-stage 3):
  - A ranked bar chart of late shipments by supplier. Its saved query sorts by the late count, descending, with a row limit, so it reaches IRIS as `TOP n` with `ORDER BY` and no `LIMIT`.
  - A bar chart of late shipments by week of delivery: `delivered` at grain `P1W`, time range "No filter".
  - A table of late shipments with the columns supplier, purchase order, requested delivery date, delivery date and days late, with dates as `%Y-%m-%d`.
  - A native select filter "Supplier" on `supplier`, with no default value. Its scope is the weekly chart and the table. The ranked chart is outside it, so all suppliers stay visible for comparison.
  - The slug is `late-shipments`, and the dashboard is published.
- **The start (safe to repeat; `superset/start.sh` and a new step `report` of `superset/database.py`).**
  - The order is: `db upgrade`, `admin`, `init`, `connection`, `report`, then the server.
  - `report` imports the bundle with Superset's own dashboard import (`ImportDashboardsCommand`, or `superset import-dashboards`), overwrite on, as `admin`. The existing `SCO data` keeps its password: the import does not overwrite an existing database.
  - Then it sets the `Public` role's permissions to exactly one fixed list in `database.py`, plus `datasource_access` on the report's dataset. Every repeat gives exactly one dashboard, three charts and one report dataset.
  - With `OCUDOCKET_BI_PASSWORD` empty it imports nothing and says so in one line, as `connection` does. It prints no secret, and a failure names only the error's class.
- **Reviewer access (V-2).**
  - `superset_config.py` sets `AUTH_ROLE_PUBLIC = "Public"` and `PUBLIC_ROLE_LIKE = None`.
  - The fixed list is the measured minimum for an anonymous viewer to open the dashboard, read its charts' data and apply the native filter.
  - The list holds none of these: `can_write`, `can_add`, `can_edit` or `can_delete` on Chart, Dashboard, Dataset or Database; any SQL Lab permission; `all_database_access`, `all_datasource_access` or `database_access`. A write permission on a filter-state or explore-state key-value API is allowed only if the measurement shows the native filter needs it, and the spec records it.
  - No account and no secret is added.
- **The read-only account (V-1).** `OcuDocket.Ops.BiReaderRole.Tables` becomes `SC_Data.SupplyShipment,SC_Data.Supplier,SC_Data.SupplyShipmentLine`. It grants nothing else, and the account and role are unchanged.
- **Time-range filters (DW-187).**
  - A chart-data request with a `TEMPORAL_RANGE` filter must return the instance's own counts for that range:
    - on the report's `delivered` column (DATE);
    - on `actualShipDate` (`%DateTime`) of 8.5's test dataset.
  - First measure Superset's default literal (`'YYYY-MM-DD HH:MM:SS.ffffff'`, used when `convert_dttm` returns None). Only if a count differs or IRIS refuses, add `IRISEngineSpec.convert_dttm` with literal forms that both sqlglot's Teradata dialect and IRIS accept. Pin them in `superset-python.test.sh`, and record the measurement either way.
- **Agreement.**
  - Every check works each supplier's late count as `on-time.<uid>.delivered − on-time.<uid>.on-time` from `expected/<dataset>/<as-of>/step-1-engine.json` of the tree under test.
  - Each check also compares it with `counts.total.value − counts.count.value` of that supplier's row in the `OcuOnTime` tile of `GET /ocudocket/api/v1/kpis`, signed in as `sam`.
  - No figure is typed into a test, a doc or the bundle (AD-21).
- **`--bi` stacks run step 1:** `ci/stack.sh up --bi --env OCUDOCKET_STEPS=1`. Every 8.5 row keeps passing on them.

**Never:**
- Add a second on-time KPI, cube, KPI declaration or `expected/` figure, or read `hoursDelayed`.
- Make a physical dataset, a second database connection, or a Superset account. Grant `ocudocket_bi` more than the three tables.
- Give `Public` any write on charts, dashboards, datasets or databases, or SQL Lab.
- Run Superset on a dev slot. Edit `demo/**`, another epic's story block, `install.sh`'s output lines, `module.xml`, `contract/**`, `release/steps`, or Epic 5's on-time files.
- State an expected figure in the README part or the bundle's text.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Fresh install | `ci/stack.sh up --bi --env OCUDOCKET_STEPS=1` | With no sign-in, `GET /api/v1/dashboard/late-shipments` answers 200 with the dashboard. It has 3 charts, and its only dataset has non-empty `sql` (DW-191). `SCO data` is still the only database and lists exactly the 3 tables | Failure names the missing part |
| Ranked chart (Integration) | Anonymous `GET /api/v1/chart/<ranked id>/data/` (saved query) | Executed SQL has `TOP` and `ORDER BY … DESC`, and no `LIMIT`. Each of the 6 suppliers' counts equals expected and the KPI tile, in non-increasing order | Names the supplier and all three values |
| Sort before TOP | The ranked chart's saved query with `row_limit` 3 | The 3 highest late counts of expected | — |
| Pick a supplier | The weekly chart's and the table's saved queries, plus `filters: [{col: supplier, op: IN, val: [<name>]}]`, for each supplier | Weekly buckets sum to the supplier's late count. The table has that many rows, each of that supplier, with `daysLate ≥ 1` equal to the day difference of its two dates | Names the supplier |
| Filter scope | The dashboard's `native_filter_configuration` | One select filter on column `supplier` of the report dataset. The ranked chart is excluded, and the other two are in scope | — |
| Browser | Chromium on `<bi_url>superset/dashboard/late-shipments/`, no sign-in | The title, 3 chart titles and the filter show, with no sign-in form and no edit control. Picking the supplier with the most late shipments (from expected) and applying it shows that many table rows of that supplier. The ranked chart keeps all 6 bars | Spec fails with the step |
| Read-only viewer | Anonymous PUT chart, PUT dataset, PUT database, POST chart, DELETE dashboard, POST `/api/v1/sqllab/execute/`, GET `/api/v1/database/` | Each answers 401 or 403. The chart, dataset and database `changed_on` (read as admin) are unchanged. `Public`'s permissions equal the fixed list and hold no forbidden one | Prints the code per call |
| Repeat import | Run `database.py report` again in the container | Still 1 dashboard, 3 charts, 1 report dataset and 1 database. The connection still lists its tables | — |
| Time range (DW-187) | `TEMPORAL_RANGE` `2026-11-01 : 2026-12-01` on `delivered`, and on `actualShipDate` of the test dataset | Counts equal the instance's own SQL counts for `[2026-11-01, 2026-12-01)` | Prints the executed SQL's WHERE |
| No BI password | `database.py report` with `OCUDOCKET_BI_PASSWORD` empty (stand-in) | Imports nothing, prints one line, exit 0 | — |

</intent-contract>

## Code Map

- `superset/start.sh`, `superset/database.py` -- 8.5's start and its upserts (`make_admin`, `make_connection`, `main`'s step dispatch, `fail`). Add the step `report` here (Rule 2: extend).
- `superset/superset_config.py` -- add the public-role settings. The secret-key refusal stays first.
- `superset/Dockerfile` -- its ten instructions are pinned line for line by `ci/tests/superset-files.test.sh:91-101`. Add one `COPY report /app/ocudocket/report` and update the pin. The C-1 guard (no other `uv`/`pip`) still applies.
- `superset/ocudocket_superset/__init__.py` -- `IRISEngineSpec`, where `convert_dttm` would go (DW-187). The ORDER BY patch keeps TOP and ORDER BY together.
- `superset/sco-data.uuid` -- the connection's UUID, which the bundle's database file must carry.
- `ci/install-tier/bi.sh` -- 8.5's case. Things to change:
  - `bi_rest` is the REST driver (python3 -I, standard library, `say`, `call`, sign-in, CSRF).
  - The "exactly the two tables" row (`tables == ["Supplier", "SupplyShipment"]`) and the read-only row's table list.
  - The PASS floors: 14 for the first run, 7 after the restore.
  - The `up` line gains `--env OCUDOCKET_STEPS=1`.
  - Add a `bi_report` block (anonymous and admin sessions) and the Chromium run, before the restore. The pattern is `ci/install-tier/on-time.sh:56`: `node_modules/.bin/playwright test browser/<spec>`, failing when Playwright is missing.
- `ci/install-tier/default.sh` -- the README install with Superset. Add one row: anonymous `GET /api/v1/dashboard/late-shipments` answers 200 there too. Its whole-dir Playwright run at line 135 must skip the new spec, which skips when `OCD_BI_URL` is unset.
- `ci/tier2/on-time.test.sh:146-175` -- how the `OcuOnTime` tile's rows read (`name`, `counts.count.value`, `counts.total.value`).
- `src/OcuDocket/BI/OnTime.cls` -- `Timeliness`: the "Late" rule the dataset must match. Read-only (Epic 5's).
- `src/OcuDocket/Ops/BiReaderRole.cls` -- the parameter `Tables`. `GrantTables` is additive, which is fine for an added table (DW-186 is closed).
- `src/OcuDocket/Test/Ops/BiReaderRoleTest.cls:100-115` -- `TestTheRoleReadsTheTwoTablesAndWritesNothing` asserts 2 tables. Make it 3, and rename the method to say three.
- `ci/tests/superset-files.test.sh` -- the static pins: the start order (lines 151-168), the Dockerfile instructions, and no 64-hex under `superset/`. `ci/tests/superset-python.test.sh` -- stand-ins for `database.py` and the spec.
- `ci/tests/package-files.test.sh:278` -- pins the install-probes timeout at 80. `.github/workflows/ci.yml:199-215` -- the install-probes job's comment and its `--bi` step name.
- `docs/readme/15-superset.md` -- 8.5's README part. Add the report to it.
- `web/browser/dashboards.spec.ts`, `web/browser/stack.ts` -- the style and environment pattern for the new spec (env names, never printing secrets).
- `expected/supplied/2026-12-11/step-1-engine.json` -- `on-time.sup-000N.{delivered,on-time}`. Uids are lower case there; `supplierId` and `Supplier.uid` are upper case (`SUP-0001`).
- Data facts (host dataset cache, supplied dataset):
  - 1777 supply shipments, with no purchase order on the header (`Shipment.purchaseOrder` is empty). There is exactly one `purchaseOrderId` per shipment in `SupplyShipmentLine`.
  - 286 late shipments, delivered in 2026-11 and 2026-12, 1 to 6 days late.
  - Every `actualShipDate` is at 09:00.
- Superset 6.1 facts (read in the image, 2026-12-05):
  - `ImportDashboardsCommand` imports databases, datasets and charts with `overwrite=False` and only the dashboard with `overwrite`. An existing `SCO data` is returned untouched, and the bundle's later chart or dataset edits do not replace existing ones (fresh installs only; see Design Notes).
  - `superset import-dashboards` takes `--path <zip> --username <user>`.
  - `WTF_CSRF_EXEMPT_LIST` holds `superset.charts.data.api.data`.
  - `dttm_sql_literal` falls back to `'%Y-%m-%d %H:%M:%S.%f'` when `convert_dttm` returns None.
  - `PUBLIC_ROLE_LIKE` defaults to None.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Ops/BiReaderRole.cls` -- `Tables` gains `SC_Data.SupplyShipmentLine` (V-1). Its doc comment says the role reads three tables.
- `src/OcuDocket/Test/Ops/BiReaderRoleTest.cls` -- assert three tables, still not `SC_Data.SalesOrder`. Rename the method to match.
- `superset/report/**` -- NEW: the bundle, made as Boundaries says (build via REST on a throwaway `--bi` stack, export, unzip, commit). Keep the export's own YAML.
- `superset/database.py` -- step `report`: the import, then `Public`'s exact permission list (a module constant) plus the dataset's `datasource_access`. Update the module doc.
- `superset/start.sh` -- run `report` after `connection`. Update the header.
- `superset/superset_config.py` -- `AUTH_ROLE_PUBLIC = "Public"`, `PUBLIC_ROLE_LIKE = None`.
- `superset/Dockerfile` -- `COPY report /app/ocudocket/report`.
- `superset/ocudocket_superset/__init__.py` -- `convert_dttm` only if DW-187's measurement needs it. Update the doc's promises either way.
- `ci/tests/superset-report.test.sh` -- NEW tier 1 test, using `ruby -ryaml` for the bundle. It pins:
  - every dataset has non-empty `sql` and the `SCO data` UUID (DW-191);
  - the database file's UUID equals `sco-data.uuid`, it has no password and `allow_dml` is false;
  - the slug, `published`, one native filter on `supplier` excluding the ranked chart;
  - the late rule in the dataset SQL (no `hoursDelayed`);
  - the public text equals the Decided in-stage 3 list;
  - no 64-hex and no secret name's value;
  - `docs/readme/15-superset.md` gives the report's address with the slug, says it opens with no sign-in, names the decision, and states no figure (no number other than the default port 8088).
- `ci/tests/superset-files.test.sh` -- update the Dockerfile and start-order pins, and the header.
- `ci/tests/superset-python.test.sh` -- stand-in cases for `report`:
  - it imports with overwrite as admin;
  - with no password it imports nothing and prints one line;
  - it sets `Public` to exactly the list (an extra permission is removed on a repeat);
  - it prints no secret, and a failure prints the class name only;
  - plus `convert_dttm` if added.
- `web/browser/supplier-report.spec.ts` -- NEW. It reads `OCD_BI_URL`, `OCD_BI_SUPPLIER` and `OCD_BI_LATE` (from `bi.sh`) and skips when `OCD_BI_URL` is unset. It runs the matrix row "Browser". Its header states what it pins.
- `ci/install-tier/bi.sh` -- `--env OCUDOCKET_STEPS=1`. Three tables in the two rows. Then a `bi_report` block with every matrix row from "Fresh install" to "Time range", the KPI tile read as `sam`, and the browser spec. Then raise the PASS floors to the new counts, and update the header and `bi_seconds=`.
- `ci/install-tier/default.sh` -- the anonymous dashboard row on the README install.
- `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh` -- raise `install-probes` by the measured share: twice the local `bi_seconds` delta, rounded up to the next 5 minutes (expected 80 → 85). Add the arithmetic to the comment, and rename the `--bi` step to name the report (DW-121).
- `docs/readme/15-superset.md` -- add the report (Decided in-stage 3, V-3):
  - its address, `http://localhost:<BI port>/superset/dashboard/late-shipments/`, opened with no sign-in and read-only;
  - what it shows and what "late" means;
  - the decision it supports: which supplier to call about late deliveries.
  - No figure. This is what Story 30.1 and Story 18.10 take.

**Acceptance Criteria:**
- Given a fresh Docker install with Superset, when Superset has started, then the committed bundle has been imported with no manual step, and `/superset/dashboard/late-shipments/` opens.
- Given the dashboard, when Sam picks a supplier with its native filter, then the weekly late-shipment chart and the table show only that supplier's late shipments, with purchase order, requested delivery date, delivery date and days late. The ranked chart still ranks every supplier, sorted before `TOP` is applied.
- Given the supplied dataset at the default as-of date, when the report's figures are compared, then every supplier's late count equals `delivered − on-time` from `expected/` and from the `OcuOnTime` tile.
- Given a reviewer with no account, when they open the report, then they see it read-only. Every attempt to change a chart, dataset, dashboard or connection, or to reach SQL Lab, is refused.
- Given the report's datasets, when Superset reads them, then each is a SQL (virtual) dataset, and `ocudocket_bi` reads exactly three tables (DW-191).
- Given a time-range filter on a date or datetime column, when a chart-data request applies it, then the counts equal the instance's own (DW-187).
- Given `docs/readme/15-superset.md`, when Stories 30.1 and 18.10 read it, then it gives how to open the report and the decision it supports, in US spelling and the UX vocabulary.

### Review Findings

Code review, 2026-12-05 (the story's first; tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, none failed). Diff `ebcefe5` to the working tree (QA's uncommitted `bi.sh` and `ci.yml` included), `_bmad-output/` left out. 52 rows (51 from the layers, 1 from this pass's own Rule 2 check): 31 rows in 15 entries (high 1, med 2, low 11, maybe-false 1, settled by a new pin) and 21 rows rejected (two more in part). The lead's QA FINDING is the high entry.

Patches, applied in this pass:
- [x] [Review][Patch] A viewer with no account could read the three tables `ocudocket_bi` reads beyond the report's dataset, through SQL written into a chart-data request (the QA FINDING). U-89's "limited to this report" did not hold, and README part 15's "cannot run SQL of their own" was untrue. `superset_config.py` now refuses (403), for a caller who is not signed in, a chart-data request that asks no table dataset, holds a SQL expression that is not a column name of its dataset, or holds WHERE or HAVING text of its own. A tier 1 row and a `--bi` row pin it [superset/superset_config.py, ci/tests/superset-report.test.sh, ci/install-tier/bi.sh deny block]
- [x] [Review][Patch] Committed text gave a request shape that works on an unpatched Superset (the repo goes public). The `deny` row now sends plain SQL expressions with no table in them, and the QA paragraph below names no shape [ci/install-tier/bi.sh deny block; this spec's QA stage]
- [x] [Review][Patch] The repeat-import row counted through the dashboard's own lists, so a duplicate chart, dataset or dashboard could not show. Admin's lists are now counted by title, slug and table name [ci/install-tier/bi.sh repeat mode]
- [x] [Review][Patch] Two strings outside the ruled public text (U-90): the weekly chart's x-axis title and the dataset's description. Both are removed, and `superset-report.test.sh` pins that they stay empty [superset/report/charts/Late_shipments_by_week_of_delivery_2.yaml, superset/report/datasets/SCO_data/late_supplier_shipments_1.yaml]
- [x] [Review][Patch] The browser spec's header named a viewport the spec does not set [web/browser/supplier-report.spec.ts:3]
- [x] [Review][Patch] `OCD_BI_SUPPLIERS` counted every supplier of `expected/`, not those with a late shipment as documented [ci/install-tier/bi.sh all mode]
- [x] [Review][Patch] Tier 1 never checked that the `report` step saves Public's permissions (`merge`, `commit`) [ci/tests/superset-python.test.sh]
- [x] [Review][Patch] (maybe-false, settled here) The rendered format of the table's two date columns was not checked. The browser spec now requires `YYYY-MM-DD` in both [web/browser/supplier-report.spec.ts]
- [x] [Review][Patch] A stale comment: the session block reads more than "the row counts of the two tables" [ci/install-tier/bi.sh:136]
- [x] [Review][Patch] A missing Playwright was found only after the whole `--bi` run. The case now checks first and exits 2, as `on-time.sh` and `dashboards.sh` do [ci/install-tier/bi.sh]
- [x] [Review][Patch] The SQL Lab DML row's "the shipments stay" clause could not fail (no statement could change that count). The clause is removed, and the IRIS row still pins the row counts [ci/install-tier/bi.sh deny block]
- [x] [Review][Patch] The `deny` and `qa` rows passed with no subject when the report dataset or the expected list was missing [ci/install-tier/bi.sh]
- [x] [Review][Patch] The browser spec read the charts' answers once, before waiting for the ranked chart's [web/browser/supplier-report.spec.ts]
- [x] [Review][Patch] `report_contents` read every file under `report/`, so a stray dotfile (a Finder `.DS_Store` in a clone) failed the start and Superset never came up. Dotfiles are skipped, and tier 1 pins it [superset/database.py, ci/tests/superset-python.test.sh]
- [x] [Review][Patch] Rule 2: the scrape of the sign-in page's CSRF token was written three times in the REST driver. It is now one helper [ci/install-tier/bi.sh]

Deferred (ledger, Rule 15):
- [x] [Review][Defer] Whether to report to the Apache Superset project how 6.1 handles SQL written into a chart-data request. OcuDocket now refuses it for a caller who is not signed in; reporting it is outward-facing, so it is the owner's call [superset/superset_config.py] — deferred: DW-264 `decision-pending`, `note=human=`.

Rejected:
- `false` (VG): the "no edit control" locator was never shown to match. `[data-test="edit-dashboard-button"]` is in Superset 6.1's frontend bundle (checked in the pinned image), so the count-0 assertion can fail. AC 4's pins are the REST and exact-list rows, which have recorded mutations.
- `false` (VG): the bearer-only row "depends on a defect". It records how the pinned image treats a token on an endpoint Public may use (Design Notes 12). If an image bump changes that, the row flags it.
- `false` (AA): most rows compare with `expected/` only. The ranked row requires Superset, `expected/` and the tile to agree for every supplier, so the other rows' comparisons with `expected/` hold for the tile too.
- `false` (ECH): the natural-order precondition sorts by upper case, while IRIS groups by `%EXACT`. QA's mutation (the ORDER BY patch made a no-op) went red at limit 1 on the supplied data, so the precondition holds there.
- `false` (ECH): an import that leaves the dashboard with no charts or dataset. The import is all or nothing, `superset-report.test.sh` pins every chart's `dataset_uuid`, and `bi.sh` requires three charts and one dataset.
- `false` (AA, part): the note on bearer tokens (Design Notes 12, `bi.sh` section 4) is not an attack detail. It describes a token getting less, not more.
- `reject` (BH): the month range `2026-11-01 : 2026-12-01` is typed in. The matrix row "Time range" names it, so the fix would edit the spec.
- `reject` (AA): the measurements are not in the architecture addendum. The spec's Manual checks say "Record here", and they are recorded in this spec; lifting them into the addendum (without request shapes) is the lead's.
- `reject` (BH): `BiReaderRoleTest` counts the tables. The spec's Execution asks for exactly that, and `bi.sh`'s exact three-table rows catch a swapped table.
- `low` (BH): an error of a few hours in the `%DateTime` literal would not show (every time in the data is 09:00). The fix adds rows; reopen_if a chart or filter applies a time of day to a `%DateTime` column.
- `low` (VG): the `report` cases of `superset-python.test.sh` share state. They are scenario steps of one driver, as Story 8.5's review ruled.
- `low` (VG): `deny` reads what `scratch` wrote, and the modes run in order. They are phases of one case on one throwaway stack, each with its own floor.
- `low` (ECH): a NULL requested date would make `daysLate` None and stop the per-supplier row. The supplied data has no such row, and the run fails loudly (the earlier review's ruling).
- `low` (ECH): a supplier with no late shipment breaks the ranked rows. The case runs the supplied dataset, where all six have one (Decided 1). `OCD_BI_SUPPLIERS` itself is patched above.
- `low` (ECH): suppliers with no name or a shared name. The dataset's supplier column is fixed by the spec.
- `low` (ECH): more than 10 suppliers, or more than 1,000 late shipments, cut the ranked chart or the table. The data has 6 and far fewer; reopen_if either limit is reached on a shipped dataset.
- `low` (ECH): `GET /v1/kpis` failing, a refused form sign-in, or a missing chart in `all` or `qa` mode raises before DONE. Each fails the run loudly through its floor row (the earlier review's ruling).
- `low` (ECH): the filter option is picked by substring. The supplied names do not nest (the earlier review's ruling).
- `low` (ECH): a later bundle's chart or dataset changes reach only a new volume. Decided 4 records it (by design).

Rule 3: the real-runtime evidence is `ci/install-tier/bi.sh` (Superset's REST API as a viewer with no account and as admin) and `web/browser/supplier-report.spec.ts` (Chromium), both run on the patched tree in this pass, and `default.sh` (the README install, run at implement; this pass changed nothing it reads). Rule 1: the Integration rows (Ranked chart, Browser) hold. Rule 6: AD-1 (as amended), AD-4, AD-5, AD-12, AD-16, AD-17, AD-21, AD-22, AD-23 and AD-24 hold; U-88, U-89 (now at the table level too) and U-90 (no text outside the ruled list) are met.

## Spec Change Log

## Review Triage Log

### 2026-12-05 — Review pass
- verdicts: 26 findings — high 0, medium 1, low 23, false 2, maybe-false 0
- findings:
  - `[low]` `[reject]` blind: dashboard/README "late" wording omits the no-requested-date case — the rule is the KPI's (spec boundary, U-90 ruled text); the supplied data has no such row (counts agree with expected), so `daysLate` is never null there.
  - `[low]` `[patch]` blind: `BI_SETTLED` exported to `bi_rest` and read nowhere — line removed from `ci/install-tier/bi.sh`.
  - `[low]` `[reject]` blind: README does not say a restart re-imports — the import keeps existing charts and datasets (Decided 4); a README sentence is not worth the claim risk.
  - `[low]` `[reject]` blind: bearer-token note (Design Notes 12) not in the README — a developer note recorded in the spec, no reviewer path meets it in the UI.
  - `[low]` `[reject]` blind: the form sign-in in `bi_rest` is never checked — a failed sign-in already fails the admin rows loudly.
  - `[low]` `[reject]` blind: the per-supplier loop raises on a non-200 — the run still fails, through the floor row.
  - `[low]` `[reject]` blind: the restore check does not cover the report — the matrix has no restore row for the report.
  - `[low]` `[reject]` blind: ranked chart `row_limit` 10 against "all suppliers" — the supplied data has 6 suppliers and the spec asks for a row limit; reopen_if more than 10 suppliers.
  - `[low]` `[reject]` blind: `MIN(purchaseOrderId)` and name-keyed supplier — spec-fixed dataset (each shipment has one purchase order in the supplied data).
  - `[false]` `[reject]` blind: spec status contradicts Auto Run Result — finalize writes both.
  - `[low]` `[reject]` edge: no admin account with a BI password set — both come from the install's one `.env`; theoretical.
  - `[low]` `[reject]` edge: empty BI password on restart keeps Public's grants — the stored connection works and the spec says the step imports nothing.
  - `[low]` `[reject]` edge: row limits 10 and 1000 truncate on larger data — same as the row limit row above.
  - `[low]` `[reject]` edge: duplicate or NULL supplier names merge — spec-fixed dataset (supplier name column).
  - `[low]` `[reject]` edge: `daysLate` NULL in the table check — no such row in the supplied data (see first row).
  - `[low]` `[reject]` edge: a supplier with zero late shipments in expected — every supplier has late rows in the supplied data.
  - `[low]` `[reject]` edge: `/v1/kpis` failure raises at module level — the run fails loudly either way.
  - `[low]` `[reject]` edge: a non-JSON chart response rejects inside the browser spec — the spec still fails.
  - `[low]` `[reject]` edge: option picked by substring — supplier names in the supplied data do not nest.
  - `[low]` `[patch]` edge: README "cannot run a query of their own" is wider than the product (an anonymous chart-data request is answered) — now "cannot run SQL of their own".
  - `[low]` `[reject]` edge: an old volume keeps old charts on upgrade — recorded in Decided 4.
  - `[medium]` `[patch]` verification-gap: Public's list is pinned only against itself and a deny-list — `superset-report.test.sh` now pins the literal three permissions; mutation line added.
  - `[low]` `[patch]` verification-gap: `len(Dashboard.rows) == 1` in `superset-python.test.sh` cannot fail — clause removed.
  - `[low]` `[reject]` verification-gap: the ranked-chart negative uses a fixed 1.5 s wait — its recorded mutation turned it red; a bounded negative check.
  - `[low]` `[reject]` verification-gap: the browser spec does not count the weekly chart's buckets — `bi.sh` pins the weekly narrowing.
  - `[false]` `[reject]` verification-gap: spec status contradicts Auto Run Result — finalize writes both.
- intent-alignment: descriptive only; no divergence from the matrix (expectations live at Superset's anonymous HTTP surface and Chromium, and the tests exercise those).

## Design Notes

**Governing ADs:**
- AD-1: Superset only reads; the one pip exception is unchanged.
- AD-4 and AD-21: late from the on-time KPI's fields; expected only from `expected/`; no second quantity.
- AD-5: no new cube or KPI.
- AD-12: the grant is made at install, before capture; a restore keeps it.
- AD-16: no new account.
- AD-17: as amended by U-64; `install.sh` is unchanged.
- AD-22 and AD-23: tiers and `ci/stack.sh` stacks.
- AD-24: the demo is Story 18.10's.
- AD-15 governs the server's sentences and the screen. The report's text lives in the bundle, because Superset reads nothing else. It is not a catalog entry, and that is no conflict with AD-15.
- Conventions: Stacks (`up --bi`), Configuration, Public text, Third-party licenses (no new dependency).

**Decided in-stage:**
1. **One late-only dataset.** All three charts and the filter share it, so the filter needs no column mapping. The rule is the cube's `Timeliness` "Late", which counts a delivered shipment with no requested date as late, so the report agrees with the KPI by construction. A supplier with no late shipment does not appear in the filter: all six have one in the supplied data.
2. **The ranked chart is outside the filter's scope.** Sam compares suppliers there and picks one; the other two narrow to the pick.
3. **Public text (veto: text not fixed in UX/PRD).**
   - Dashboard: "Late supplier shipments".
   - Filter: "Supplier".
   - Charts: "Late shipments by supplier", "Late shipments by week of delivery", "Late shipments".
   - Metric: "Late shipments". Columns: "Supplier", "Purchase order", "Requested delivery date", "Delivery date", "Days late".
   - Text block: "Pick a supplier to see its late shipments and decide whom to call. A shipment is late when it was delivered after its requested delivery date, the rule of OcuDocket's on-time share."
   - README part 15: a paragraph with the address, read-only with no sign-in, the decision, and the late rule.
   - These follow the UX words ("delivered", "requested delivery date"; no "in transit", "alert" or "AI") and US spelling.
4. **The import runs on every start** (overwrite on for the dashboard). A changed chart or dataset in a later bundle reaches only a new Superset volume, because Superset never overwrites those on a dashboard import. Every install and every demo day uses a new volume.
5. **`--bi` runs on a step 1 stack**, so the `OcuOnTime` tile is there to compare. The README install (`release/steps` = 0) still gets the report: it reads tables, not KPIs.
6. **The DW-187 literal is measured, not assumed.** The rows decide whether `convert_dttm` is added. The report's own charts use "No filter".
7. **The browser spec gets its supplier and count from `bi.sh`**, which reads `expected/` and the instance's supplier names. The spec types no figure.
8. **CI time (measured):** on one development machine, the same day, the Story 8.5 case (HEAD's tree and script) took `bi_seconds=80` (`bi_up_seconds=55`), and this story's case on step 1 took `bi_seconds=109`, 110 and 115 (`bi_up_seconds=59` to 66) in three runs: 29 to 35 s more. Taken at twice the most (70 s) and rounded up to the next 5 minutes, `install-probes` goes 80 → 85. `.github/workflows/ci.yml` carries the arithmetic and `ci/tests/package-files.test.sh` pins 85.
9. **The supplier column is `%EXACT(COALESCE(s.name, sh.supplierId))`.** A grouped query on a string returns IRIS's upper-case collated value (platform lead), so the first chart read "PRAIRIE CRUNCH SNACKS". `%EXACT` in the dataset's SELECT keeps the name as the supplier table holds it, and Superset's sqlglot (Teradata mapping) parses it. The filter's options, the bars and the table then agree in case.
10. **Public's list is three permissions, measured by leave-one-out.** With `datasource_access` on the report's dataset, an anonymous viewer opened the dashboard, saw all three charts, read the filter's six options, applied one and got the table and weekly chart narrowed, with no request answered 4xx, on these three: `can_read` on `Dashboard`, `can_read` on `Chart`, `can_dashboard` on `Superset`. Taking out any one of them, or the dataset's access, broke the page (login page, or 401 on the dashboard, chart or chart-data calls). `can_read` on `Dataset` was tried and is not needed. No write permission and no filter-state or explore-state key-value permission is needed: the native filter applies through chart-data calls only.
11. **Anonymous mutations cannot discriminate Public's list, so the list itself is pinned.** A token-less PUT answers 400 (CSRF); with the CSRF token that Superset's own sign-in page hands to anyone, every attempt answers 401 ("Missing Authorization Header"), and with `can_write` on Chart and Dataset added to Public a PUT chart or dataset still answered 403 and nothing changed. So `bi.sh` sends the sign-in page's token (so that each attempt reaches the permission check), requires 401 or 403 and unchanged `changed_on` (read in Superset's metadata, as a bonus), and pins `Public`'s permissions to the list exactly (the mutation row below shows the exact-list row catching what the REST attempts do not).
12. **With Public holding `can_read` on `Chart` and `Dashboard`, Superset serves those calls as the anonymous role even when the call carries a valid Bearer token** (the call's endpoint is open to Public, so the token is never read). Measured: admin's `POST /api/v1/chart/data` on a dataset that Public cannot read answered 403 until the case also signed in with the login form (a cookie session is admin's on every call). `bi.sh` therefore signs in with the form after the token, so the Story 8.5 rows still run as admin. A reviewer who uses the REST API with a token alone will meet the same thing; the UI is unaffected (it uses the session).
13. **DW-187 (measured): no `convert_dttm`.** Superset's default literal `'YYYY-MM-DD HH:MM:SS.ffffff'` is accepted by IRIS and gives the instance's own counts: `TEMPORAL_RANGE 2026-11-01 : 2026-12-01` on `delivered` (DATE) counted 138 against 138 by the instance's SQL, on `actualShipDate` (`%DateTime`) 1231 against 1231, and one day (2026-11-25, 136 shipments) 136 against 136. The executed WHERE was `delivered >= '2026-11-01 00:00:00.000000' AND delivered < '2026-12-01 00:00:00.000000'`. The engine spec's doc says so, and two `bi.sh` rows pin it (the mutation below).
14. **The browser spec reads one more variable, `OCD_BI_SUPPLIERS`,** the number of suppliers with a late shipment (from the same expected file as the others), so that it can require one bar for each supplier without typing a number. The ranked chart's bars are read from its chart-data answer (a canvas has no bars in the DOM): one answer of that many rows when the page opens, and no further request for that chart after the filter is applied (its scope leaves it out).
15. **The ranked chart's x axis shows every label, turned 45 degrees, with no axis title** (the six names overlapped the axis title otherwise). The chart's other settings are Superset's.
16. **The dashboard title, the charts' ids and the filter's id inside the bundle are Superset's export of a report built through the REST API on a throwaway stack** (a script in the session scratchpad, not committed; the bundle is the source). The export files keep their own names (`Late_shipments_3.yaml` and so on), whose numbers are the throwaway stack's ids and do not matter to the import (it matches by UUID).

**Veto-window items (lead rulings at spec validation: keep each, category veto; inbox V-1 = U-88, V-2 = U-89, V-3 = U-90):**
- V-1 (privilege): `OcuDocket_BiReader` gains SELECT on `SC_Data.SupplyShipmentLine`, for the table's purchase order (the shipment header has none). The alternative is showing the shipment id instead of the order, which falls short of the AC's "order".
- V-2 (access; a role's privileges): reviewers open the report as Superset's anonymous `Public` role, read-only and limited to this report, with no account or secret added. On a local install it is reachable only on 127.0.0.1, and on the demo Story 18.10's proxy and gate sit in front ("a read-only public role" is one of its AC's options).
  - Alternative (b): a documented login, `viewer`, which adds a fourth generated secret to `install.sh` and `.env`, or a published password.
  - Alternative (c): admin only, which fails the AC.
- V-3 (public text): Decided in-stage 3.

**Extend, don't copy (Rule 2):**
- `report` is a third step of `database.py` (shared `fail`, `main`).
- The REST rows extend `bi.sh`'s `bi_rest` helpers (`call`, `say`, the expected late counts).
- The spec follows `dashboards.spec.ts`.
- The tier 1 YAML checks follow `package-files.test.sh`'s `ruby -ryaml`.

**Integration (Rules 1, 2):** the consumer is a viewer with no account. In Chromium and through Superset's chart-data API, it reads the report over `SCO data` and gets late counts equal to the `OcuOnTime` tile and `expected/` (matrix rows "Ranked chart" and "Browser", real instance).
- Consumes: 8.5 (Superset, `SCO data`, `ocudocket_bi`, engine spec, `--bi`); 5.1 (`OcuOnTime`, the late rule); 2.2 (the on-time figures in `expected/`).
- Consumed-by: 18.10 (the report on the demo, read-only: Public role, slug); 30.1 (README part 15: how to open it, the decision).

**Ledger inbox:** DW-187 (matrix row "Time range", AC 6); DW-191 (Boundaries "The dataset", AC 5). Both are addressed. Epic 4 retro F-12 and A-6 do not apply (no KPI declaration, guide file or task check), and neither does A-8 (no new KPI).

**Footprint extensions** (none contended):
- `superset/**`;
- `src/OcuDocket/Ops/BiReaderRole.cls`, `src/OcuDocket/Test/Ops/BiReaderRoleTest.cls`;
- `ci/install-tier/{bi,default}.sh`;
- `ci/tests/{superset-report,superset-files,superset-python,package-files}.test.sh`;
- `web/browser/supplier-report.spec.ts`;
- `.github/workflows/ci.yml`;
- `docs/readme/15-superset.md`.

## Verification

Run from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-8` with `TMPDIR` set to the session scratchpad.
- **The tree under test `D`** is built from the working tree without touching the real index:
  1. `I="$TMPDIR/idx"; cp "$(git rev-parse --git-path index)" "$I"`
  2. `T=$(GIT_INDEX_FILE="$I" sh -c 'git add -A && git write-tree')`
  3. `bash ci/release-tree.sh "$(mktemp -d "$TMPDIR/rt.XXXXXX")/t" --ref "$T"`
  - Build it once per pass.
- Superset and every install run only on throwaway `ci/stack.sh` stacks, torn down by the session that started them.
- Slot B (`ocudocket-slot-b`, namespace `SC`) only loads and compiles the two classes, and never runs them.

**Commands:**
- `(loop)` `bash ci/tests/superset-report.test.sh` -- expected: every line PASS
- `(loop)` `bash ci/tests/superset-files.test.sh` and `bash ci/tests/superset-python.test.sh` -- expected: every line PASS
- `(loop)` `bash ci/tests/package-files.test.sh` -- expected: every line PASS
- `(loop)` `bash ci/static-checks.sh` -- expected: exit 0
- `(loop)` Compile `OcuDocket.Ops.BiReaderRole` and `OcuDocket.Test.Ops.BiReaderRoleTest` on slot B (`iris_doc_load` + `iris_doc_compile`, `server: ocudocket-slot-b`, `namespace: SC`, after `iris_server_info` shows 2026.1) -- expected: clean compile
- `(loop)` `bash ci/install-tier.sh --tree "$D" --bi` -- expected:
  - every line PASS, the new floors met, and `bi_seconds=` printed;
  - the stack removed.
  - It runs several minutes, and the harness may background it: wait for the notice and start nothing stateful meanwhile.
- `(loop)` `BiReaderRoleTest` on a plain stack from `ci/stack.sh up --name k86 --from "$D"`, one class in one session as `ci/tier.sh` runs a class, then `ci/stack.sh down --name k86` -- expected: every Test method passes
- `(once)` `bash ci/install-tier.sh --tree "$D" --down` -- expected: PASS, including the anonymous report row
- `(once)` `bash ci/tier.sh 2 --from "$D"` -- expected: PASS
- `(once)` `for t in ci/tests/*.test.sh; do bash "$t" || echo "FAILED $t"; done` -- expected: no FAILED line

**Shared surfaces:**
- `BiReaderRole.Tables`: `BiReaderRoleTest`, and `bi.sh`'s table-list and read-only rows.
- The start script's step order and the Dockerfile's instructions (`superset-files.test.sh`).
- `bi.sh`'s PASS floors, and its stack's steps (now step 1).
- The install-probes timeout (`package-files.test.sh`).
- `default.sh`'s whole-dir Playwright run: the new spec must skip there.
- Superset's `Public` role.

Every test added or changed passes on a fresh environment, in either order.

**Manual checks:**
- Record here:
  - `Public`'s measured permission list;
  - DW-187's measured literal and its outcome;
  - `bi_seconds=` before and after, and the CI arithmetic;
  - Superset's start time with the import.
- Record one `mutation:` line per AC. Examples:
  - the dataset's late rule `>=` → bi.sh ranked/KPI rows red;
  - the filter's scope including the ranked chart → `superset-report.test.sh` and the browser spec red;
  - `can_write` on Chart added to the list → bi.sh read-only row red;
  - the import step removed from `start.sh` → bi.sh "Fresh install" red;
  - a physical dataset → `superset-report.test.sh` red;
  - `SupplyShipmentLine` removed from `Tables` → bi.sh table rows red;
  - the README part without the address → `superset-report.test.sh` red.

**Measured and run (implement stage, 2026-12-05, one development machine; every stack throwaway and torn down by this session):**
- `Public`'s measured permission list (Design Notes 10): `can_read` on `Dashboard`, `can_read` on `Chart`, `can_dashboard` on `Superset`, plus `datasource_access` on the report's dataset. Leave-one-out: each of the four removed alone broke the page; `can_read` on `Dataset` was not needed; no write or key-value permission is needed. Public holds exactly these four on a stack (`bi.sh` row).
- DW-187's measured literal and outcome (Design Notes 13): the default literal `'YYYY-MM-DD HH:MM:SS.ffffff'` works, so no `convert_dttm` was added. Month on `delivered` 138 = 138, month on `actualShipDate` 1231 = 1231, one day 136 = 136.
- `bi_seconds=` before and after: the Story 8.5 case on HEAD, 80 (`bi_up_seconds=55`); this story's case, 109, 110 and 115 (`bi_up_seconds=59` to 66), 63 PASS lines. The CI arithmetic: twice the largest delta (35 s, so 70 s), rounded up to the next 5 minutes: `install-probes` 80 → 85 (Design Notes 8).
- Superset's start with the import, on a fresh volume, from the container's start: the account at +10 s, the connection at +18 s, the report at +23 s (the import step took 5.4 s), the server listening at +24 s. On a repeat start the report step took 3.3 s. The Story 8.5 note put the whole `up --bi` at 49 s.
- The Chromium spec took 4 s alone against a stack (`supplier-report.spec.ts`, 1 test).
- `BiReaderRoleTest` on a plain stack, one class in one session: 6 methods in source, 6 ran, 0 failed. The same class on a tree whose `Tables` lacks `SC_Data.SupplyShipmentLine`: 1 failed (`TestTheRoleReadsTheThreeTablesAndWritesNothing`). `OcuDocket.Ops.BiReaderRole` and `OcuDocket.Test.Ops.BiReaderRoleTest` loaded and compiled clean on slot B (`ocudocket-slot-b`, SC, IRIS 2026.1 by `iris_server_info`); neither was run there.
- `ci/install-tier.sh --down` (the README install): 103 PASS lines, including the anonymous report row (102 before this story), `install_seconds=50`; the whole-directory Playwright run there skipped the new spec (`OCD_BI_URL` unset). `ci/tier.sh 2 --from` the tree: 57 classes, 490 methods, 9 scripts, PASS.
- Tier 1: every `ci/tests/*.test.sh` (including the new `superset-report.test.sh`, 12 PASS lines, and `superset-python.test.sh`, now 45) with no FAILED line; `ci/static-checks.sh` exit 0.

**Mutations (Rule 19; each applied to a copy of the release tree under the session scratchpad, observed red, and never to the working tree, which stayed as written):**
- mutation: the dataset's late rule `>` written `>=` (AC 3, the figures agree) -> `bi.sh` red on the ranked/KPI row (Cocoa Ridge 74 against expected, got 138, 137, 74 for the top 3), the row-limit-3 row and the per-supplier row; `superset-report.test.sh` red ("no late test"). `hoursDelayed` added to the SQL -> `superset-report.test.sh` red.
- mutation: the filter's scope `excluded: [<ranked>]` written `excluded: []` (AC 2, the ranked chart keeps all suppliers) -> `bi.sh` native-filter row red and `supplier-report.spec.ts` red (the ranked chart asked again after the filter); `superset-report.test.sh` red. The ranked chart sorted ascending, and the weekly chart's "No filter" changed -> `superset-report.test.sh` red.
- mutation: `("can_write", "Chart")` added to `PUBLIC_PERMISSIONS` (AC 4, read-only) -> `bi.sh` "Public holds exactly" row red (and the attempts row red: a POST chart answered 500); `superset-report.test.sh` red for `can_write` on Dashboard and for a SQL Lab permission; `PUBLIC_ROLE_LIKE = "Gamma"` -> `superset-report.test.sh` red. (Design Notes 11: a REST attempt alone is refused either way.)
- mutation: the `report` line removed from `start.sh` (AC 1, imported at start with no manual step) -> `bi.sh` "Fresh install" row red (401 on the dashboard) and the rows after it; `superset-files.test.sh` red (the start order).
- mutation: a physical dataset (`sql` removed from the dataset file) (AC 5, SQL datasets, DW-191) -> `superset-report.test.sh` red.
- mutation: `("can_read", "Dataset")` added to `PUBLIC_PERMISSIONS` (AC 4, exactly the measured list; a permission outside the deny-list) -> `superset-report.test.sh` red on the literal three-permission row (review pass); `bi.sh`'s exact-list row alone stays green because it reads the tuple from the same file.
- mutation: `SC_Data.SupplyShipmentLine` removed from `BiReaderRole.Tables` (AC 5, three tables) -> `bi.sh` red on the three-table rows (2 listed), the read-only row (`lines sqlcode -99`), the ranked, per-supplier and time-range rows (HTTP 400), and `BiReaderRoleTest` red (1 failed).
- mutation: `IRISEngineSpec.convert_dttm` returning `'1970-01-01 00:00:00'` (AC 6, time ranges, DW-187) -> `bi.sh` red on exactly the two time-range rows (Superset 0 against 138 and 0 against 1231, with the executed WHERE printed).
- mutation: the README part with the address `/superset/dashboard/late-shipments/` changed (AC 7) -> `superset-report.test.sh` red ("lacks: address").
- mutation: `overwrite=True` written `overwrite=False`, `role.permissions = wanted` written as an append, and the early return for an empty password removed (the `report` step) -> `superset-python.test.sh` red on one case each (`superset-files.test.sh` red on the first two); the Dockerfile without `COPY report` -> `superset-files.test.sh` red (the pinned instructions); `install-probes` back at 80 -> `package-files.test.sh` red.

### QA stage (2026-12-05)

Tests (QA): `ci/install-tier/bi.sh` gains three modes of its REST driver, run in the `--bi` case on the step 1 stack (no new file; the case is what `install-probes` runs). Run: `bash ci/install-tier.sh --tree "$D" --bi`, 96 PASS lines (63 before; 15 of the 33 new lines repeat the driver's sign-in and connection rows), `bi_seconds=115` and 116, against 111 for the case without the new rows on the same machine the same day (10 s at twice the delta: inside the 5 minutes already added, so `install-probes` stays 85; the arithmetic is in `.github/workflows/ci.yml`).
- `qa` (10 PASS): the data lets the sort show (by supplier name the first late count is neither the largest nor the smallest); the ranked chart's saved query with every row limit from 1 to the supplier count answers the highest counts of expected with `TOP n` and `ORDER BY ... DESC`; the same query turned ascending, at 1 and 3, answers the lowest; `TEMPORAL_RANGE` on the busiest single day on `delivered` and on `actualShipDate` equals the instance's own count (the instance's late-delivery days come from a new SQL in the case's session block).
- `scratch` (6 PASS): as admin, a SQL dataset over `SC_Data.SupplyShipmentLine` and a chart on it (outside the report; Public has no access to either).
- `deny` (17 PASS): with no account, the chart and dashboard lists hold only the report's own objects, the scratch chart answers 404, the scratch dataset 401; chart data of two other datasets in five result types answers 403 with no result; SQL Lab, the explorer and the database and dataset lists land on the sign-in page and the report's page does not; a sub-query in a metric, a column, a filter or WHERE and a column the dataset lacks are refused; SQL that names a table outside the three (`SalesOrder`, `Issue`, `Product`) is refused by IRIS (SQLCODE -99) with no row (the code review replaced this row with the row of `superset_config.py`'s rule: SQL of the viewer's own is refused with 403 before it reaches IRIS); 15 changing or reading calls (datasets, dashboards, databases, import, export, SQL Lab execute and estimate, connection test, table list) answer 401 or 403 with the sign-in page's CSRF token; admin's bearer token alone on the scratch dataset is answered as Public (403, no result); a garbled bearer token is refused on the same 15 calls (422); admin's token with no CSRF token is refused on every changing call (400); admin's SQL Lab refuses an UPDATE, DELETE, INSERT and a batch (the connection allows no DML; the code review dropped the clause "the shipments stay", which no statement sent could fail); the dashboard, chart, dataset and database ids are the same after it all (and `changed_on` of the existing row, which spans this block).
- The IRIS write row now also tries INSERT, DELETE and UPDATE on the lines, DROP, TRUNCATE, ALTER and CREATE (each -99) and GRANT (-112) as `ocudocket_bi`, and the three row counts are unchanged after.

Measured (QA, throwaway stacks only, every one removed):
- Admin's bearer token alone is served as the role Public on endpoints that Public may use (chart data on a dataset Public cannot read: 403), and as admin on an endpoint Public may not use (the database list: 200). So a token-only call cannot do through Public what Public cannot do, and a token-only call to a changing endpoint is admin's own call (with the CSRF token it would change things: expected, admin). A call with a CSRF-less body is answered 400 (an error page or a redirect when it has no JSON content type, which is why the case sends one).
- Public's page shells `/chart/list/` and `/dashboard/list/` answer 200 to a viewer with no account; the data behind them is the API's (only the report's own charts and dashboard).
- FINDING (the QA stage did not fix it; the code review did, see Review Findings): a viewer with no account could run SQL of their own over the three tables `ocudocket_bi` reads, through the report's dataset. `can_read` on Chart plus `datasource_access` on the dataset let `POST /api/v1/chart/data` take SQL written by the caller; Superset refused a sub-query in it, but other SQL that named a table was run and answered (200), and it could read a column the dataset lacks. IRIS stops every other table (SQLCODE -99) and every write (-99), so the reach was read-only and limited to the three tables (suppliers, shipments, shipment lines), but it was wider than "the report's dataset", and V-2's "limited to this report" did not hold at the table level. (This record names no request shape: the repository goes public.)

Mutations (QA; each applied to a copy of the release tree under the session scratchpad, never to the working tree; each run is a whole `--bi` case on a throwaway stack):
- mutation: `("can_write", "Dashboard")` added to `PUBLIC_PERMISSIONS` (AC 4, read-only for reviewers) -> `deny` red on the 15-call row (POST dashboard answered 500: the anonymous call reached the create; PUT and DELETE of a dashboard answered 404 past the permission check) and on the garbled-token row (POST dashboard 500: Superset serves a Public endpoint as Public whatever the token says), and the older attempts row (DELETE dashboard 404) and the exact-list row red. The census and `changed_on` rows stayed green (nothing was created).
- mutation: `SC_Data.SalesOrder` added to `BiReaderRole.Tables` (AC 5, the account reads the three tables and writes nothing; and "cannot read a table outside the report") -> `deny` red on its row on a table outside the three (`SalesOrder: HTTP 200`: a viewer with no account read it), the IRIS row (`RES salesorder rows 3620`) and the three-table rows. (The code review replaced that `deny` row; the IRIS row and the three-table rows still catch this mutation.)
- mutation: the `IRISCompiler.order_by_clause` patch of the engine spec made a no-op (AC 2, sorted before TOP) -> `qa` red on the every-row-limit row (limit 1 answered 29, the first supplier by name, not 108) and the ascending row; the ranked, row-limit-3, per-limit, series-limit and as-saved rows of the older block red too.
- mutation: `IRISEngineSpec.convert_dttm` returning the literal one day late (AC 6, DW-187) -> `bi.sh` red on the month rows (152 against 138; 1370 against 1231) and on the new day rows (14 against 29; 139 against 140), each with the executed WHERE printed. (The implement stage's mutation, a constant 1970 literal, went red on the month rows; the day rows catch an off-by-one-day literal that a month's total can hide in part.)

### Code review pass (2026-12-05)

Run on the patched tree (throwaway stacks only, every one removed; tree `D` built by the recipe above):
- `bash ci/install-tier.sh --tree "$D" --bi`: the first run had 91 PASS and 6 FAIL, every FAIL an HTTP 429 in the `deny` block. Superset limits one address to 50 requests a second (`RATELIMIT_APPLICATION`, on in the image). The new rule answers a refused request at once, so the block's burst now crossed that limit. Before, the same requests waited on IRIS. The driver's `call` now waits out a 429 and sends the request again. Second run: 96 PASS, no FAIL, `bi_seconds=121` (`bi_up_seconds=66`), the stack removed. The CI arithmetic: 5 s more than QA's 116 s, 10 s at twice that, 90 s in all, inside the 5 minutes already added: `install-probes` stays 85 (`.github/workflows/ci.yml` carries it).
- Tier 1: `superset-report.test.sh` 15 PASS, `superset-python.test.sh` 47, `superset-files.test.sh` 20, `package-files.test.sh` 23; `ci/static-checks.sh` exit 0 (`ci/install-tier/bi.sh` at 998 lines); every `ci/tests/*.test.sh` with no FAILED line (671 s). A third `--bi` run on the final tree (with the rule's refusal of an expression that is not text): 96 PASS, `bi_seconds=121`.
- Measured: the dashboard's own requests in Chromium (the three charts, the filter's options, the picked supplier) all pass the new rule (the browser spec's "no request answered with an error" row stays green). The table's requested delivery date and delivery date render `YYYY-MM-DD`.

Mutations (code review; each applied to a copy of the release tree or to one file with a copy kept in the session scratchpad, observed red, and restored byte-identical):
- mutation: `app.before_request(names_only)` removed from `superset/superset_config.py` (AC 4 and U-89: a viewer with no account reads the report's dataset and nothing else) -> `bi.sh` red on the row of SQL of the viewer's own (a SQL metric, a SQL column, a WHERE clause and a HAVING clause each answered HTTP 200) and on the `deny` floor row; `chart_data_refusal` returning None -> `superset-report.test.sh` red (each refused case let through).
- mutation: the table chart's `table_timestamp_format` `%Y-%m-%d` written `%d/%m/%Y` (AC 2, the table's dates) -> `supplier-report.spec.ts` red at its YYYY-MM-DD assertion (the same mutant run as the line above; the two mutations touch different rows).
- mutation: the dotfile skip removed from `report_contents` -> `superset-python.test.sh` red (the driver ends on the `.DS_Store`'s decode error); the `report` step's `db.session.commit()` removed -> `superset-python.test.sh` red on "it saves the role Public"; the weekly chart's x-axis title put back -> `superset-report.test.sh` red on the public-text row.
- The repeat-import census was not mutated on its own: Rule 19 asks one mutation per AC, and AC 1's is the "Fresh install" row above.

## Auto Run Result

Status: done
Blocking condition: none

- Summary: the supplier report is committed as a Superset bundle (`superset/report/`: one SQL dataset, three charts, the `late-shipments` dashboard with a native Supplier filter, a text block) and imported at every container start by the new `report` step of `superset/database.py`. The step sets the anonymous `Public` role to three read-only permissions plus access to the report's dataset. `BiReaderRole.Tables` gains `SC_Data.SupplyShipmentLine` (U-88). The `--bi` install-tier case proves the report through Superset's REST API and Chromium against `expected/` and the `OcuOnTime` tile, and `--down` proves the anonymous read on the README install.
- Files changed: `superset/{Dockerfile,database.py,start.sh,superset_config.py,ocudocket_superset/__init__.py}` and `superset/report/**`; `src/OcuDocket/Ops/BiReaderRole.cls` and `src/OcuDocket/Test/Ops/BiReaderRoleTest.cls`; `ci/install-tier/{bi,default}.sh`; `ci/tests/{superset-report,superset-files,superset-python,package-files}.test.sh`; `web/browser/supplier-report.spec.ts`; `.github/workflows/ci.yml` (`install-probes` 80 to 85); `docs/readme/15-superset.md`. Outside `src/OcuDocket/BI/**`, none contended (footprint extensions for the lead).
- Review: 26 findings (high 0, medium 1, low 23, false 2). Patches applied: 4 (one medium: the literal three-permission pin of `Public`'s list; three low: dead `BI_SETTLED`, an always-true clause in `superset-python.test.sh`, and the README's "query of their own" wording). Deferred: 0. Rejected: 22, each with its reason in the triage log.
- Follow-up review recommended: false (one medium patched, no high).
- Verification: tier-1 scripts all PASS (`superset-report` 13, `superset-files` 20, `superset-python` 45, `package-files` 23), `ci/static-checks.sh` exit 0; `install-tier.sh --bi` 63 PASS, `bi_seconds=111`; `--down` 103 PASS; `ci/tier.sh 2` 57 classes, 490 methods, 9 scripts PASS; slot B compile of the two classes clean; every `ci/tests/*.test.sh` with no FAILED line. The `BiReaderRoleTest` run on a plain stack ran in-session (6 methods, per tier 2's count check).
- Residual risks: admin REST calls with only a bearer token are served as the anonymous role on this stack (Design Notes 12); later chart or dataset edits reach only a new Superset volume (Decided 4); the ranked chart's limit is 10 suppliers.
