---
title: 'Story 31.2: Put the Tableau workbook file in the repository'
type: 'feature'
created: '2026-12-09'
status: 'done'
baseline_revision: 'e1259f8406a8025666f6c13a5e8136912e0c5ac7'
review_loop_iteration: 0
followup_review_recommended: false
baseline_commit: 'e1259f8406a8025666f6c13a5e8136912e0c5ac7'
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-31-context.md'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-31-1-name-the-three-read-only-sql-views-and-the-account-that-read.md'
warnings: [oversized]
deferred:
  - summary: >-
      The --tableau install-tier case, the only verifier of the workbook's implied queries (AC 3), is not run by CI.
    evidence: |-
      Already recorded as DW-528 (spec D8). The Java client mode and tableau_workbook_rows run only when --tableau is run by hand; the tier 1 tie test reads the client as text.
    location: >-
      ci/install-tier/tableau.sh
    severity: medium
---

<intent-contract>

## Intent

**Problem:** FR-49 needs a Tableau workbook in the repository in which Sam picks a supplier and sees that supplier's late shipments and the sales orders they hold up. Story 31.1 made the three read-only views and the account `ocudocket_tableau`; no workbook exists. Nobody in the pipeline can run Tableau, so the file is hand-written XML, and tests must carry the gate until the Contest Planner opens it (Story 31.3 fixes what that check finds).

**Approach:** Add one plain-XML workbook, `bi/tableau/OcuDocket.twb`. It has one "Other Databases (JDBC)" connection to `jdbc:IRIS://127.0.0.1:1972/SC` (SQL92 dialect, account `ocudocket_tableau`, no password) and one data source that relates the three views on the supplier. It has two table worksheets, one dashboard, and one supplier filter shared by both worksheets. A tier 1 Python test checks the file's structure and its forbidden content. A new mode of Story 31.1's JDBC client runs the queries that the two tables imply, as the Tableau account through the published port in the `--tableau` install-tier case, and compares them with `tableau-views.json`.

## Boundaries & Constraints

**Always:**
- File: exactly one workbook, `bi/tableau/OcuDocket.twb`, in UTF-8 with ASCII content only, LF line endings, and the XML declaration. `bi/tableau/` holds only `compose.yml` and that file.
- Connection:
  - One `named-connection` whose inner `<connection class='genericjdbc'>` has `jdbcurl='jdbc:IRIS://127.0.0.1:1972/SC'`, `server='127.0.0.1'`, `port='1972'`, `dbname='SC'`, `schema='OcuDocket_BI_Tableau'`, `username='ocudocket_tableau'` and `dialect='genericjdbc'` (SQL92, D2).
  - It holds the `connection-customization` of D3 (`enabled='true'`, `CAP_QUERY_GROUP_BY_DEGREE` = `no`).
- Data and sheets:
  - Exactly three `type='table'` relations: `[OcuDocket_BI_Tableau].[Suppliers]`, `[...].[LateShipments]` and `[...].[OrdersAtStake]`. Suppliers is related to each of the other two on SupplierId (D1).
  - Two worksheets, "Late shipments" and "Sales orders at stake", and one dashboard, "Late shipments and the sales orders they hold up", that holds both worksheets and the supplier filter.
  - The filter is one categorical filter on the Suppliers view's SupplierName (caption "Supplier"). It has the same `filter-group` in both worksheets. Its dashboard control is a single-value dropdown, and it opens on "Golden Oven Bakery" (D5).
- Labels (D4) are exactly: "Shipment", "Expected date", "Arrival date", "Days late"; "Sales order", "Customer", "Requested ship date"; "Supplier".
  - Every date field shown uses `default-format='*dddd, mmmm d, yyyy'`, the UX date format ("Friday, December 11, 2026").
  - All text uses US spelling and the UX vocabulary, with no emoji or hype, and nothing that presents OcuDocket as AI.
- Queries:
  - The query test's SQL is constant text. The supplier name goes in as `?`.
  - Its statements select exactly the fields the worksheets show, from the worksheet's view, joined to Suppliers on SupplierId and filtered on SupplierName, grouped by every selected field (a table of dimensions only).
- Secrets: the password goes to the JDBC client on standard input only. Output holds counts, ids, supplier names and SQLCODEs, never the password.
- Stacks: `OCD_STACK_CAP=8`, `TMPDIR` set to the session scratchpad, names starting `e312`, torn down by the session that started them. Slot B is not needed (no ObjectScript changes).

**Never:**
- A password, `password=` attribute, 64-hex value or credential of any kind in the workbook.
- A host other than `127.0.0.1` (no `localhost`, no `host.docker.internal`, no other address or name). The one exception is the `xmlns:user` namespace URI Tableau requires.
- An absolute machine path (`/Users/`, `/home/`, `/private/`, `/tmp/`, `C:\`, `\\`, `file:`, `~/`).
- An extract, packaged data, `.twbx`, `.hyper`, `.tde`, a thumbnail image or a custom SQL relation (`type='text'`).
- Any relation other than the three views.
- Editing the three view classes, `TableauReaderRole`, `install.sh`, `docker-compose.yml`, `.env.example`, `ci/stack.sh`, `tableau-views.json` or any Story 8.5 (Superset) file, or any contended path (common.md). Committing a JDBC jar.
- The word LIMIT (any case, as a word) in `bi/tableau/` or `ci/install-tier/tableau*`: `tableau-files.test.sh` guards it.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Workbook shape | `bi/tableau/OcuDocket.twb` | Well-formed XML; one genericjdbc connection with the URL, dialect, user and customization above; the three relations and two relationships; two worksheets, one dashboard, the shared filter in both worksheets and on the dashboard; the labels and date format | Each tier 1 assertion names the element or the attribute |
| Forbidden content | The workbook text with one injected item: `password='x'`; a 64-hex string; `localhost`; `10.0.0.5`; `~`; `C:\x`; `file:`; `<extract`; `.hyper`; a `type='text'` relation; a fourth relation `[SC_Data].[Supplier]` | The checker the test uses flags each injection, and flags nothing in the real file | Tier 1 cases on in-memory copies, never on the file |
| Integration: one supplier pick | `--tableau` stack (supplied dataset, 2026-12-11), JDBC 3.10.5 as `ocudocket_tableau` through the published 127.0.0.1 port, the workbook's default pick "Golden Oven Bakery" (read from the tree's `.twb`) | The pick resolves to one SupplierId. The late table query gives its `late.<sup>.shipments` rows (106) with SUM(DaysLate) = `late.<sup>.days` (294). The orders query gives `at-stake.<sup>.orders` rows (87) whose sorted SalesOrderIds = `at-stake.<sup>.ids` | A FAIL line names the supplier and the figure; only ids, counts and names are printed |
| Integration: each supplier | Same stack; each row of the Suppliers view, the name bound as `?` | The same four comparisons for all six suppliers of `tableau-views.json`, "Ribbon & Box Packaging" included | Missing or extra supplier fails |
| No row lost by the relationship | Same | The sum of the late rows over all picks = COUNT(*) of LateShipments (286), and of the orders rows = COUNT(*) of OrdersAtStake (257) | FAIL names both counts |
| A pick that matches nothing | Name "No such supplier" bound | Both queries answer 0 rows and no error | FAIL prints the SQLCODE |
| Ordinal GROUP BY | IRIS 2026.1 | The workbook disables `CAP_QUERY_GROUP_BY_DEGREE` (D3): IRIS reads `GROUP BY 1` as a constant and returns one row | Tier 1 pins the customization |

</intent-contract>

## Code Map

- `src/OcuDocket/BI/Tableau/{Suppliers,LateShipments,OrdersAtStake}.cls` (read only). Their columns:
  - Suppliers: SupplierId, SupplierName.
  - LateShipments: SupplierId, SupplierName, ShipmentId, ExpectedDate (DATE), ActualDate (DATE), DaysLate (integer).
  - OrdersAtStake: SupplierId, SupplierName, SalesOrderId, CustomerId, RequestedShipDate (DATE).
  - Every string column goes through `%EXACT`, so a GROUP BY gives the stored value (31.1 D9, measured). Ids are UUIDs (shipments, sales orders). Customers are `CUST007`-style ids.
- `ci/install-tier/tableau-reader.java`: Story 31.1's JDBC client (modes `login`, `read`; password on stdin; prints counts and codes). Add the mode `workbook` here (Rule 2: one client).
- `ci/install-tier/tableau.sh`:
  - `tableau_client <mode>` runs the client in a one-off container of the Dockerfile's `FROM` image.
  - `tableau_rows` runs once per point (after the install, the restore and the second install).
  - `tableau_expected` (defined inside `tableau_rows`; hoist it to top level to reuse it) reads `late`/`at-stake` figures by supplier.
  - `dataset_line` gates the comparison on `supplied 2026-12-11`.
  - Add the workbook rows once, after `tableau_rows "after the install"`.
- `ci/install-tier/lib.sh` (`pass`, `fail`, `env_value`, `stack_field`) and `ci/install-tier.sh --tableau`: unchanged.
- `ci/tests/tableau-files.test.sh`: its case-insensitive `-w LIMIT` guard already scans `bi/tableau/` and `ci/install-tier/tableau*`. Unchanged.
- `python/tests/test_tableau_views.py`: `EXPECTED`, `DATASET`, `AS_OF`, `FILE` constants and `dataset_cache.ROOT` (repo root). The new test imports these instead of re-deriving paths. Unchanged.
- `expected/supplied/2026-12-11/tableau-views.json`: per supplier, `late.<sup>.shipments`, `late.<sup>.days`, `at-stake.<sup>.orders` and `at-stake.<sup>.ids` (sorted, space-separated). SUP-0002 is Golden Oven Bakery: 106, 294, 87. Read only.
- `ci/tests/python-unit.test.sh`: `unittest discover -s tests` under `python/`, with `-I`. The new module is discovered by its `test_` name.
- `ci/static-checks.sh`: LF line endings, no absolute path in `docs/readme/`, and similar checks. Run it once.
- Public reference workbooks (structure only; never copy their files): a Tableau 2026.1 workbook with a genericjdbc connection, a relationship data source (`relation type='collection'` plus `object-graph`) and filters shared by `filter-group`. It is GitHub `Joe-Cao/Options-Data-Pipeline-Development-and-Visualization`, `results/Options Data Visualization.twb`. MySQL/Postgres genericjdbc workbooks show `dialect='mysql'` / `'postgres'`.

## Tasks & Acceptance

**Execution:**
- `bi/tableau/OcuDocket.twb` -- write the workbook by hand (outline in D6) -- the deliverable.
  - Use fixed ids: datasource `federated.<fixed lowercase id>`, named-connection `genericjdbc.<fixed id>`, object ids `<View>_<32 hex>`, worksheet and dashboard `simple-id` GUIDs.
  - Give each column a `<metadata-record>` (remote-name, remote-type, local-type string/date/integer, parent-name, ordinal) and a `cols` map.
  - Name the duplicate SupplierId/SupplierName columns `[SupplierId (LateShipments)]` and so on, and mark them `hidden='true'`.
  - Add a `<windows>` entry per sheet. Add no `<thumbnails>`.
- `python/tests/test_tableau_workbook.py` -- the tier 1 structural test, stdlib `xml.etree.ElementTree` only. It reads the file through `test_tableau_views`' root constant. It holds:
  - a pure checker `forbidden(text) -> [findings]` for the Never list, with one case per Forbidden-content row (injected copies) and one case that the real file has no findings;
  - the shape assertions of the matrix's first row and the Always list. These are: the connection attributes and the URL shape `^jdbc:IRIS://127\.0\.0\.1:\d+/SC$` with `port` equal to the URL's port; the three relations and nothing else, with no `type='text'`; the two relationships on SupplierId; each worksheet's rows fields (exact list, from its own view) and a filter on `[none:SupplierName:nk]` of Suppliers with one shared `filter-group`; the dashboard holding both worksheet zones and one `type-v2='filter'` zone on that field with `mode='dropdown'`; the default member "Golden Oven Bakery"; the captions and `default-format` of D4; `CAP_QUERY_GROUP_BY_DEGREE` = `no` under `enabled='true'`; ASCII only; and `bi/tableau/` holding exactly `compose.yml` and `OcuDocket.twb`;
  - a tie test: it reads the two `workbook` statements of `ci/install-tier/tableau-reader.java` (constants `LATE_TABLE` and `STAKE_TABLE`). It asserts that each selects exactly its worksheet's fields from its worksheet's view, joins Suppliers on SupplierId, filters `SupplierName = ?` and groups by the same fields.
- `ci/install-tier/tableau-reader.java` -- add the mode `workbook` -- the query test's client (Rule 2: extends the 31.1 client).
  - Constant statements `LATE_TABLE` (`SELECT ls.ShipmentId, ls.ExpectedDate, ls.ActualDate, ls.DaysLate FROM OcuDocket_BI_Tableau.LateShipments ls INNER JOIN OcuDocket_BI_Tableau.Suppliers s ON s.SupplierId = ls.SupplierId WHERE s.SupplierName = ? GROUP BY ls.ShipmentId, ls.ExpectedDate, ls.ActualDate, ls.DaysLate`) and `STAKE_TABLE` (the same form over OrdersAtStake's SalesOrderId, CustomerId and RequestedShipDate).
  - For each row of `SELECT SupplierId, SupplierName FROM OcuDocket_BI_Tableau.Suppliers` it binds the name and prints:
    - `workbook name <SupplierId> <SupplierName>`;
    - `workbook late <SupplierId> <rows> <sum of DaysLate>`;
    - `workbook stake <SupplierId> <rows> <sorted SalesOrderIds, space-separated>`.
  - Then it prints `workbook none <late rows> <stake rows>` for the name "No such supplier", and `workbook all <LateShipments count> <OrdersAtStake count>`. A failed statement prints `workbook failed <label> <sqlcode>`.
  - It must not contain the word LIMIT.
- `ci/install-tier/tableau.sh` -- add the workbook rows after `tableau_rows "after the install"`, and update the header comment -- the integration AC.
  - Read the default pick from `$tree/bi/tableau/OcuDocket.twb` with `python3 -I` (ElementTree; the filter's member).
  - Run `tableau_client workbook`.
  - PASS/FAIL rows: the pick resolves to a supplier, and its four figures equal `tableau-views.json`. Each supplier's four figures equal the file. The supplier sets are equal. The sums equal the `all` counts. `none` is `0 0`. There is no `failed` line.
  - Gate the rows on `dataset_line` like the existing rows, and fail when nothing was compared.

**Acceptance Criteria:**
- Given the repository, when `bi/` is listed, then `bi/tableau/` holds one `.twb` with the connection, dialect, account, relations, sheets, filter, labels and date format of the Boundaries, and `test_tableau_workbook` passes.
- Given the workbook text with any one forbidden item injected (password, other host, absolute path, extract, custom SQL, a fourth relation), when the test's checker reads it, then it reports that item. On the real file it reports nothing.
- Given a `--tableau` stack of the supplied dataset at 2026-12-11, when the workbook's implied queries run as `ocudocket_tableau` over JDBC 3.10.5 through the published port, then for the default pick and for every supplier the rows give `tableau-views.json`'s figures. No row is lost through the relationship, a pick matching nothing gives 0 rows, and the password is printed nowhere (the case's existing leak rows still pass).
- Given the worksheets and the query test, when either one's fields change without the other, then `test_tableau_workbook`'s tie test fails.
- Given Story 31.1's files, when this story ends, then the view classes, `TableauReaderRole.cls`, `tableau-views.json`, `install.sh`, `.env.example`, `docker-compose.yml`, `bi/tableau/compose.yml` and the Story 8.5 files are byte-identical to the story base, and `tableau-files.test.sh` and the existing `--tableau` rows pass.

### Review Findings

Code review (stage `code-review`, 2026-12-09, full tier, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 14 entries after grouping (0 high, 3 medium, 11 low) from 31 rows; 12 patched in this pass, 2 filed in the ledger (DW-534 routed to Story 31.3, DW-535 `wontfix-accepted`), 12 rows rejected. The structure was checked against the reference workbook the Code Map cites (Tableau 2026.1, read only).

- [x] [Review][Patch] (medium; acceptance-auditor+blind-hunter) The dashboard's filter zone named no worksheet, and the dashboard declared no data source fields. Every filter zone in the cited 2026.1 reference carries `name='<worksheet>'`, and every dashboard with a filter zone declares `<datasources>` and `<datasource-dependencies>` (the column and column-instance behind the zone's `param`). Two tests required the old shape. The zone now names "Late shipments", and the dashboard declares `[SupplierName]` / `[none:SupplierName:nk]`. Worksheet zones are now the named zones with no `type-v2`, and the new `test_the_dashboard_declares_the_field_of_its_filter` pins the declaration [bi/tableau/OcuDocket.twb:384-405; python/tests/test_tableau_workbook.py DashboardTest, ReferenceTest]
- [x] [Review][Patch] (medium; verification-gap+edge-case-hunter+blind-hunter) AC 4's tie test read only the Rows shelf. A field put on Columns or a mark encoding, with its column and column-instance declared, changed the worksheet's query, and all 43 tests stayed green (shown by verification-gap). The new `test_each_worksheet_uses_only_its_rows_fields_and_the_supplier_filter` requires every `[derivation:Field:suffix]` reference in a worksheet's table to be a Rows field or SupplierName, and pins `<aggregation value='true'>` [python/tests/test_tableau_workbook.py TieTest]
- [x] [Review][Patch] (low; verification-gap+acceptance-auditor) `test_the_statements_are_constant_text` could not see concatenation, because its extraction captures only single-literal constants. It now fails on any SQL literal of the reader joined with `+`, on `String.format`, `.formatted(` or `StringBuilder`, and keeps the one-`?` check on `LATE_TABLE` and `STAKE_TABLE` [python/tests/test_tableau_workbook.py TieTest]
- [x] [Review][Patch] (low; verification-gap) The checker's exception for the `xmlns:user` URI was untested: deleting its count check left every test green. Added `test_another_url_on_the_namespace_host_is_found` [python/tests/test_tableau_workbook.py ForbiddenContentTest]
- [x] [Review][Patch] (low; acceptance-auditor+blind-hunter) The id test accepted only lower-case hex, while Tableau 2026.1 saves `simple-id` GUIDs and object ids in upper case. A file re-saved in Story 31.3 would have failed on Tableau's own output. Both patterns now accept either case [python/tests/test_tableau_workbook.py ReferenceTest]
- [x] [Review][Patch] (low; acceptance-auditor) Some assertions named no element: the file's CR check would print the whole file, and the metadata-record checks did not name the record. They now name the line-ending check, the declaration, the final LF and `metadata-record <local-name>/<child>` [python/tests/test_tableau_workbook.py FileTest, RelationTest]
- [x] [Review][Patch] (low; acceptance-auditor) Suppliers' `[SupplierId]` showed in the Data pane as a raw field. It is now `hidden='true'`, like the two duplicates, and only the relationships use it; pinned in `test_the_duplicate_supplier_columns_are_named_and_hidden` [bi/tableau/OcuDocket.twb:251]
- [x] [Review][Patch] (low; edge-case-hunter+blind-hunter) The default-pick check was circular: `pick_uid` came from the line it then counted, so two suppliers with the pick's name passed. It now counts the supplier names equal to the pick. The rows compare only the supplied dataset, whose six names differ, so no run can show the old fault. The pick's own four figures stay FAIL rows of the per-supplier loop [ci/install-tier/tableau.sh tableau_workbook_rows]
- [x] [Review][Patch] (low; edge-case-hunter) `late_days_want` and `stake_ids_want` were declared `local` without a value and were set only when `tableau-views.json` exists. Under bash 4 or later with `set -u`, a missing file printed "unbound variable" in the FAIL line. Both now start empty [ci/install-tier/tableau.sh tableau_workbook_rows]
- [x] [Review][Patch] (low; blind-hunter) Two comments said the client prints "only counts and SQL codes". The mode workbook also prints supplier ids and names and sales order ids. Corrected in the client's class comment and `tableau_client`'s comment [ci/install-tier/tableau-reader.java:16; ci/install-tier/tableau.sh tableau_client]
- [x] [Review][Patch] (low; blind-hunter+edge-case-hunter) The header bullet said the client runs the statements for the default pick. It runs them for each Suppliers row, and the shell matches the pick's name. The bullet now says that, and that the client comes from the script's folder while the workbook and `tableau-views.json` come from `--tree` [ci/install-tier/tableau.sh:18-24]
- [x] [Review][Patch] (low; reviewer) `ReferenceTest`'s doc began with "(QA)", which names its author, not its contract (Rule 14). Removed [python/tests/test_tableau_workbook.py ReferenceTest]
- [x] [Review][Defer] (medium, unverified; acceptance-auditor) `<driver name='genericjdbc' />` in the connection customization. Tableau's help says that for a built-in connector the vendor and driver names match the class name (`genericjdbc`), but the cited reference saved `<driver name='sqlite' />` for `jdbc:sqlite`. If Tableau does not apply the customization, D3's guard is lost and each table collapses to one row [bi/tableau/OcuDocket.twb:13] — deferred: DW-534 `routed` to Story 31.3. The Planner's check settles it: a table of one row means the customization did not apply.
- [x] [Review][Defer] (low; acceptance-auditor) The Data pane names the logical tables `LateShipments` and `OrdersAtStake`, the view names. The dashboard shows only D4's captions, and plain table names would be public text outside U-168 [bi/tableau/OcuDocket.twb:271,276] — deferred: DW-535 `wontfix-accepted`, reopen_if the Planner's check reports these names or the owner asks for plain table names.

Rejected:
- `known` (verification-gap) CI does not run `--tableau`: this is DW-528, and this story's occurrence is already in the ledger. Not re-filed.
- `low` (edge-case-hunter) The checker does not flag Initial SQL (`one-time-sql`) or `RAWSQL_*`: the Never list names custom SQL relations; a hand-added Initial SQL is unlikely, and the fix adds a branch.
- `low` (edge-case-hunter) A look-alike host such as `www.tableausoftware.com.example` is reported twice: the file is still flagged, and the fix adds a guard.
- `low` (edge-case-hunter) Other path roots (`/Volumes/`, `/opt/`, `/var/`, `/mnt/`, `D:\`) are not flagged: the spec lists the forbidden paths, nothing writes those roots into a JDBC workbook, and the fix adds branches.
- `false` (edge-case-hunter) A missing `.twb` under `--tree` passes: it fails with "nothing to compare". The checkout-against-tree point is now in the header (patch above).
- `false` (edge-case-hunter) sed metacharacters in a SupplierId: the rows compare only the supplied dataset, whose ids are `SUP-000n`.
- `low` (edge-case-hunter) No JDBC query timeout in the mode workbook: 31.1's read mode has none either, no hang has been seen in any run, and the fix adds timeouts.
- `reject: edits the spec` (edge-case-hunter, blind-hunter) The Auto Run Result's counts (38 tests, "patched 9 entries", `tableau_seconds=87`) predate QA and the implement review log. The QA results record 43 tests, and this review records its own run below.
- `low, maybe-false` (acceptance-auditor) The data source name is 30 characters where Tableau writes 28: no source says Tableau checks the length, and a Tableau save rewrites it.
- `reject: edits the spec` (blind-hunter) The residual-risk lists leave out the `document-format-change-manifest` that D7 omits on purpose. D7 decided it. Story 31.3's check should look there first if Tableau will not read the relationship data source.

## Spec Change Log

## Review Triage Log

### 2026-12-09 - Review pass
- verdicts: 27 findings - high 0, medium 2, low 23, false 2, maybe-false 0 (the intent-alignment layer is descriptive and filed no finding: the diff implements the hybrid of structure and data-path checks; Tableau's own rendering stays with Story 31.3)
- findings:
  - `[low]` `[reject]` blind: never opened in Tableau, suggests a schema check - spec-stated inference until the Planner's check (Story 31.3); no XSD is shipped here.
  - `[low]` `[reject]` blind: the tie proves the data, not the workbook - decided in D8; the spec says the stand-in is the query rows.
  - `[false]` `[reject]` blind: spec baseline hash contradicts the base in the diff-stat line - the Verification list names the story base dc6d682e on purpose; the frontmatter baseline is the dispatch HEAD.
  - `[low]` `[patch]` blind: default-pick check builds a regex from the supplier name - now `grep -Fxc "workbook name <uid> <name>"`.
  - `[low]` `[patch]` blind: supplier set compared only with the late figures - now also compared with the at-stake figures.
  - `[false]` `[reject]` blind: folder test is brittle - the spec requires exactly these two files (the hidden-file case is the patched edge row below).
  - `[low]` `[reject]` blind: port 1972 pinned by the test - D6 decides it; changing the port is a deliberate edit of both.
  - `[low]` `[reject]` blind: add a port and password comment to the workbook - public text for Story 31.3's README part.
  - `[low]` `[reject]` blind: `pick()` is overloaded - no named harm; the statement's column order is tied by the tie test and by the days comparison (mutation recorded).
  - `[low]` `[reject]` blind: checker misses passwd, pwd or a join relation - the relation set and the connection attributes are pinned elsewhere in the file.
  - `[low]` `[patch]` blind: failed-line labels undocumented - the client's comment now lists them.
  - `[low]` `[reject]` edge: a bare host name in an attribute passes the checker - ConnectionTest pins `server`; unlikely in everyday use.
  - `[low]` `[reject]` edge: `file:` substring may match harmless text - the spec lists `file:`; the real file has none.
  - `[low]` `[patch]` edge: a hidden file such as .DS_Store breaks the folder test - hidden names are skipped.
  - `[low]` `[patch]` edge: `want` not local in tableau_workbook_rows - declared local, unused `want_lines` removed.
  - `[low]` `[patch]` edge: supplier set checked against the late ids only - same fix as the blind row.
  - `[low]` `[reject]` edge: six type='table' elements in the file - decided in-stage; the object-graph repeats each relation; tests pin the table set everywhere.
  - `[low]` `[reject]` edge: checker does not flag other bare names - same as the first edge row.
  - `[medium]` `[defer]` verification-gap: CI does not run --tableau - known as DW-528 (D8), pre-existing; listed in `deferred:`.
  - `[medium]` `[patch]` verification-gap: the client output is not run through the leak check - `leaked "$got"` added at the top of tableau_workbook_rows; mutation recorded.
  - `[low]` `[patch]` verification-gap: AC 5 has no mutation line - a line is recorded (a diff check).
  - `[low]` `[patch]` verification-gap: .tde, .twbx and thumbnail alternatives have no injection test - test added; mutation recorded.
  - `[low]` `[patch]` verification-gap: worksheet captions not compared with the data source - test added; mutation recorded.
  - `[low]` `[patch]` verification-gap: AC 3 comparisons have no mutation - four mutations run on --tableau and recorded; the stake supplier set is now compared.
  - `[low]` `[reject]` verification-gap: the constant-text test only sees single-literal constants - the two statements that matter are such constants and the tie test pins them.
  - `[low]` `[reject]` verification-gap: default pick read from the first member filter - SheetTest pins both worksheets to the same member.
  - `[low]` `[reject]` verification-gap: Tableau compatibility is inference only - spec-stated; Story 31.3's check.

## Design Notes

**Governing ADs:**
- AD-4 (one rule): the workbook only reads the views, which carry 31.1's single lateness and AR-31 rules. It computes nothing and adds no calculated field.
- AD-21: `tableau-views.json` is the only place for the figures, and the query test compares with it.
- AD-22 and AD-23: tier 1 for structure; the install tier (`--tableau`, `ci/stack.sh`) for the queries.
- AD-17 untouched (no `install.sh` change). AD-24 untouched (local install only).
- AD-15 binds the screen, the API, MCP and product records, not Tableau. Tableau formats the DATE values itself, and the workbook's format string matches EXPERIENCE "Dates", so nothing contradicts it.

**Decided in-stage** (D4's titles and labels, and D6's reviewer steps, are public text: veto-window items for the lead, as 31.1's D10 was):
- **D1 One data source with three related views** (Tableau's relationship model: a `relation type='collection'` and an `object-graph`). Suppliers is the root, related to LateShipments and to OrdersAtStake on SupplierId. The filter is the Suppliers view's SupplierName, the column Story 31.1 made "for the supplier filter". The two worksheets share it through one `filter-group` ("apply to selected worksheets"), the form the 2026.1 reference uses.
  - Rejected: three data sources and a cross-source filter, whose XML form no public example showed; a parameter with a hard-coded list.
  - (inference) Tableau joins Suppliers into each table's query, so a late shipment whose supplier has no Suppliers row would drop out. The supplied data has none, and the query test's "no row lost" row pins it.
- **D2 Dialect** `dialect='genericjdbc'` is SQL92. Public genericjdbc workbooks store `'mysql'` and `'postgres'` for those two choices, and `'genericjdbc'` for a SQLite connection (which can only be SQL92). (inference) until the Planner opens the file.
- **D3 Ordinal GROUP BY is off.** Measured on slot B (IRIS 2026.1 Build 234U, read-only queries, 2026-12-09):
  - `SELECT s, COUNT(*) ... GROUP BY 1` returned one row (the constant 1), where `GROUP BY "t"."TABLE_SCHEMA"` returned 32. A table of dimensions only would collapse to one row.
  - `GROUP BY <alias>`, `ORDER BY 2 DESC`, `TOP 3`, double-quoted identifiers and the LATE_TABLE form all worked.
  - Tableau probes capabilities it is not told about, and this probe would not fail. So the workbook carries `<connection-customization class='genericjdbc' enabled='true'>` with `CAP_QUERY_GROUP_BY_DEGREE` = `no`, plus `CAP_QUERY_TOPSTYLE_TOP` = `yes` and `CAP_QUERY_TOPSTYLE_LIMIT` = `no` (TOP n, common.md).
  - Tableau's help says a workbook's enabled customization section is used in place of a TDC file. (inference) that it applies on the Planner's Mac.
- **D4 Labels:**
  - Worksheet "Late shipments": "Shipment", "Expected date", "Arrival date", "Days late".
  - Worksheet "Sales orders at stake": "Sales order", "Customer", "Requested ship date". UX uses "sales order", never "store order".
  - Filter: "Supplier". Dashboard: "Late shipments and the sales orders they hold up". Data source caption: "OcuDocket views".
  - All shown fields are discrete dimensions on Rows (exact dates, `derivation='None'`, ordinal), so the query is a GROUP BY of every field, which the tie test mirrors.
  - Shipment and sales order show their uid: the views carry no other identifier, and 31.1 is done. (inference) Tableau shows an "Abc" placeholder column in a dimension-only table. Story 31.3 may polish it after the check.
- **D5 Default pick** "Golden Oven Bakery" (SUP-0002: 106 late shipments, 87 sales orders at stake, the most). The dashboard opens on filled tables. The UX's on-time tile already names it ("63.7% (186 of 292)").
- **D6 Port 1972** in the URL and in `port`: it is `install.sh`'s default and the compose override's default. A reviewer whose install pinned another port (install.sh prints `Tableau:  jdbc:IRIS://127.0.0.1:<port>/SC` and keeps `OCUDOCKET_TABLEAU_PORT` in `.env`) edits it in Tableau Desktop: open the workbook, cancel the sign-in, go to the Data Source tab, use the connection's Edit Connection, change the port in the URL, and sign in as `ocudocket_tableau` with the password from `.env`. Story 31.3's README part states this. On this machine 1972 may be taken (31.1 measured 1973), so the lead's inbox item gives the stack's real port.
- **D7 Workbook outline** (inference in every element until the Planner opens it; the structure follows the reference workbook):
  - `<workbook version='18.1' original-version='18.1' source-platform='mac' xmlns:user=...>`.
  - `<datasources>` with one `federated` datasource. It holds the named-connection, the collection of three relations, `cols`, `metadata-records`, `column` captions and formats, and `object-graph` objects with two relationships.
  - `<worksheets>` with two `<worksheet>`. Each has `view` (datasources, datasource-dependencies, the shared filter, slices), `panes` (Text mark) and `rows`.
  - `<dashboards>` with one `<dashboard>`: size, a `layout-basic` zone holding a title zone, the two worksheet zones and the filter zone.
  - `<windows>`.
  - Left out on purpose: `source-build`, `document-format-change-manifest`, `thumbnails`, `semantic-values`.
- **D8 Query test route:** the `--tableau` case, because it uses the same driver, account and published port as Tableau. No new tier 2 class. CI does not run `--tableau` (DW-528, known, not this story's).
- **Rule 2:** the Java client and `tableau.sh` are extended, not copied. The structural test imports `test_tableau_views`' path constants. Its `forbidden` checker is new: no sibling checks XML attributes; `tableau.sh`'s `leaked` greps one value and does not apply.
- **Sources** (read 2026-12-09):
  - help.tableau.com `examples_otherdatabases_jdbc.htm` (URL, Dialect SQL92/MySQL/PostgreSQL, username).
  - `connect_customize.htm` (class "genericjdbc"; a workbook's enabled customization section is used in place of a TDC file).
  - `jdbc_capabilities.htm` (CAP_QUERY_GROUP_BY_DEGREE, TOPSTYLE; undefined capabilities are probed).
  - The GitHub workbooks named in the Code Map (structure only).
  - The `default-format='*dddd, mmmm d, yyyy'` form is seen in public workbooks.

**Integration ACs and linkage (Rules 1 and 2):** consumer Tableau Desktop (the Contest Planner's check, Story 31.3) opens the workbook and sees the two tables filtered by supplier. Its stand-in in this story is the `--tableau` query rows (JDBC 3.10.5, the real account and port, a real stack).
- **Lead notes at spec validation (2026-12-10):** D4 and D6 (public text, the stored port and the default pick) are veto U-168, kept as planned unless the owner reverses them. D1, D2, D3, D5, D7 and D8 are decided. Slot B is compile-only and read-only: no role, account or grant there. The Tableau password appears in no output. The Planner's stack (AC 5) is the lead's step after the story's commit: no stage starts or keeps it.
- **Consumed-by:** Story 31.3, which uses the Planner's check, the README part naming `bi/tableau/OcuDocket.twb`, and D6's port steps.
- **Consumes:** Story 31.1's views, account and opt-in, `tableau-views.json`, `tableau-reader.java` and `tableau.sh`.

**Footprint extensions to report:** `python/tests/test_tableau_workbook.py` (new, beside 31.1's tier 1 test). The rest is in the footprint: `bi/tableau/OcuDocket.twb`, `ci/install-tier/tableau.sh`, `ci/install-tier/tableau-reader.java`.

## Verification

Run from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-31` with `export TMPDIR=<tmp>/claude-501/s/910604696282/scratchpad OCD_STACK_CAP=8`. Use one command per foreground call with `timeout: 600000`. Python tests run without `-I`.

Fresh tree (built once per pass, as in Story 31.1):

```sh
idx=$(mktemp -u "$TMPDIR/idx.XXXXXX")
t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree)
D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-312
bash ci/release-tree.sh --ref "$t" "$D"
```

**Commands:**
- `(loop)` `(cd python && python3 -B -m unittest tests.test_tableau_workbook)` -- expected: OK
- `(loop)` `xmllint --noout bi/tableau/OcuDocket.twb` -- expected: no output, exit 0
- `(loop)` `bash ci/tests/tableau-files.test.sh` -- expected: every line PASS (the LIMIT guard now covers the workbook and the new Java mode)
- `(loop)` `bash ci/install-tier.sh --tree "$D" --tableau` -- expected: every line PASS, including the new workbook rows; `tableau_seconds=` printed; the stack removed. The harness may background it: wait for it
- `(once)` `(cd python && python3 -B -m unittest tests.test_tableau_views)` -- expected: OK (unchanged)
- `(once)` `bash ci/tests/python-unit.test.sh` -- expected: PASS
- `(once)` `bash ci/static-checks.sh` -- expected: exit 0
- `(once)` `bash ci/tests/install-tier-cli.test.sh` -- expected: PASS (no new flag)
- `(once)` `git diff --stat dc6d682ecf63127a7cfe08a5772e5282dc41d27a -- src/OcuDocket/BI/Tableau src/OcuDocket/Ops/TableauReaderRole.cls src/OcuDocket/Ops/BiReaderRole.cls expected install.sh .env.example docker-compose.yml bi/tableau/compose.yml superset ci/install-tier/bi.sh ci/stack.sh` -- expected: empty

**Shared surfaces:** `bi/tableau/`'s file set (`tableau-files.test.sh` scans it; the new test pins it); the output grammar of `tableau-reader.java` (only `tableau.sh` reads it; the existing `login`/`read` lines are unchanged). Every test added or changed passes on a fresh environment, in either order.

**Manual checks:**
- Record one `mutation:` line per AC. Examples:
  - `jdbcurl` host to `localhost` → `test_tableau_workbook` red.
  - The `filter-group` filter removed from "Sales orders at stake" → red.
  - `CAP_QUERY_GROUP_BY_DEGREE` to `yes` → red.
  - "Days late" caption changed → red.
  - `CustomerId` dropped from `STAKE_TABLE` → the tie test red.
  - `LATE_TABLE` filter changed to `<> ?` in the tree under test → `--tableau` workbook rows red.
  - The default pick changed to a name that is not a supplier → `--tableau` red.
- **The lead's step after the commit (AC 5, not run by the implement stage).** Start `ci/stack.sh up --env OCUDOCKET_TABLEAU=1 --name e312planner` and leave it running. Let `dir` be the `dir=` line of the up output, `port` be `sed -n 's/^OCUDOCKET_TABLEAU_PORT=//p' "$dir/.env"` and `image` be `sed -n 's/^FROM \([^ ]*\).*/\1/p' Dockerfile | head -n 1`. Check the stack with the 31.1 client: `sed -n 's/^OCUDOCKET_TABLEAU_PASSWORD=//p' "$dir/.env" | docker run --rm -i -v "$PWD/ci/install-tier/tableau-reader.java:/work/TableauReader.java:ro" --entrypoint java "$image" -cp /usr/irissys/dev/java/lib/1.8/intersystems-jdbc-3.10.5.jar /work/TableauReader.java host.docker.internal "$port" ocudocket_tableau workbook`. Expected: `login ok`, six `workbook late` lines and no `failed` line. The password goes only through the pipe.
  - The inbox item gives the stack name, the port, and "the password is `OCUDOCKET_TABLEAU_PASSWORD` in the stack folder's `.env`" (the folder path), never the value. It also says to change the URL's port per D6 if the port is not 1972.

### Implementation results (2026-12-09)

- Run: `test_tableau_workbook` 36 tests OK; `xmllint --noout` clean; `tableau-files.test.sh` all PASS; `ci/install-tier.sh --tree "$D" --tableau` rc 0 with the five new `workbook` rows PASS (six suppliers; default pick Golden Oven Bakery = SUP-0002, 106 / 294 / 87; 286 and 257 over all picks; "No such supplier" gives 0 and 0), `tableau_seconds=87`, stack removed; `test_tableau_views` OK; `python-unit.test.sh` PASS (1061 tests); `static-checks.sh` exit 0; `install-tier-cli.test.sh` no FAIL; the `git diff --stat` against dc6d682e is empty.
- Measured: the case's JDBC client file comes from the running checkout's `ci/install-tier/` (`reader_java` is taken from the script's own folder), not from `--tree`. A mutation of the client therefore goes in the checkout, and one of the workbook goes in the tree.
- mutation (AC 1, connection): `jdbcurl` host to `localhost` -> `test_tableau_workbook` red (18 failures); restored.
- mutation (AC 1, filter): the `filter` removed from "Sales orders at stake" -> red (1 failure, 1 error); restored.
- mutation (AC 1, D3): `CAP_QUERY_GROUP_BY_DEGREE` to `yes` -> red; restored.
- mutation (AC 1, label): "Days late" caption to "Days Late" -> red; restored.
- mutation (AC 2, checker): the checker's password pattern changed to `passwordx\s*=` -> `test_a_password_attribute_is_found` red; restored.
- mutation (AC 4, tie): `CustomerId` dropped from `STAKE_TABLE` -> the tie test red; restored.
- mutation (AC 3, query): `LATE_TABLE` filter changed to `<> ?` (in the checkout's client) -> `--tableau` workbook rows red (each supplier shows the other suppliers' rows, e.g. 180 against 106); restored, files compared equal.
- mutation (AC 3, default pick): the workbook's default member changed to "Not A Supplier" in the tree under test -> `--tableau` red ("the default pick 'Not A Supplier' is not the name of exactly one supplier"); the tree's copy restored.
- mutation (AC 2, alternatives): `.tde|.twbx|<thumbnail` dropped from `forbidden()` -> `test_a_tde_a_packaged_workbook_and_a_thumbnail_are_found` red; restored.
- mutation (AC 1, worksheet captions): "Days late" changed to "Days Late" in the "Late shipments" worksheet's dependencies only -> `test_each_worksheet_repeats_the_captions_of_the_data_source` red; restored.
- mutation (AC 3, comparisons): in the checkout's client the days sum made +1, an id suffixed, the no-match name made "Golden Oven Bakery" and the OrdersAtStake count read from LateShipments -> `--tableau` red on the days row, the order-ids row, the "all picks" row and the "no match" row; restored, files compared equal.
- mutation (AC 3, password): the client printing the password it read before the workbook rows -> `--tableau` red ("the password stands in 1 lines of the client output"; counts only); restored.
- mutation (AC 5): a change to any listed Story 8.5 or 31.1 file makes the `git diff --stat` non-empty; it is a diff check, not a test, so the mutation is the diff itself.
- AC 5: the `git diff --stat` of the Verification list against the story base is empty.
- Footprint extensions: `python/tests/test_tableau_workbook.py` (new). Nothing was edited outside `bi/tableau/**`, `ci/install-tier/tableau*` and that file (plus this spec's Verification section).
- Decided in-stage: the workbook was generated once by a scratchpad script and is committed as plain hand-editable XML; "exactly three `type='table'` relations" is read as the three in the collection (the object-graph repeats each, as Tableau stores it), and the tests pin the table set everywhere; `tableau_expected` was hoisted to a top-level function taking the file.
- Inference (until the Planner opens the file in Tableau): the element order, `version='18.1'`, the filter member quoting (`&quot;...&quot;`), the `/` nesting on Rows, `dialect='genericjdbc'` as SQL92, and the dashboard zone layout.

### QA results (2026-12-09)

- Tests added (QA): `python/tests/test_tableau_workbook.py` gains class `ReferenceTest` (5 tests; the module now has 43): every datasource reference is the one data source; every field a worksheet uses has a column-instance and a column; simple-id uuids and object ids are unique and well formed; the dashboard's viewpoints are its worksheet zones; the visible text and comments have US spelling, no AI or hype wording and no "store order". No new test file.
- Run: `test_tableau_workbook` 43 OK; `ci/tests/tableau-files.test.sh` no FAIL; `python-unit.test.sh` PASS (1068 tests); `static-checks.sh` exit 0; `ci/install-tier.sh --tree "$D" --tableau` on a fresh release tree rc 0, no FAIL, five `workbook` rows PASS, `tableau_seconds=109`, stack removed.
- mutation (AC 1, QA): the worksheet's `datasource-dependencies` pointing to another data source name -> `test_every_datasource_reference_is_the_one_datasource` red; restored (`cmp` equal).
- mutation (AC 2, QA): the checker's custom SQL pattern changed to `type='textx'` -> `test_a_custom_sql_relation_is_found` red; restored (`cmp` equal).
- mutation (AC 3, QA): `STAKE_TABLE`'s join key changed to `s.SupplierId = os.CustomerId` in the checkout's client -> `--tableau` red on 13 rows (each supplier's sales order count and ids, and "the rows over all picks are '286 0'"; the late rows stayed PASS); restored (`cmp` equal), then a green `--tableau` run.
- mutation (AC 4, QA): `ActualDate` dropped from "Late shipments" Rows in the workbook (the worksheet side of the tie) -> `test_each_statement_is_its_worksheets_query` and the Rows-fields test red; restored.
- mutation (AC 5, QA): the word `limit` added to the workbook's comment -> `tableau-files.test.sh` FAIL ("LIMIT stands in: bi/tableau"); and an appended line in `.env.example` makes the story-base `git diff --stat` non-empty; both restored, the diff empty again.
- Tree after each mutation: `git status --short` shows only `python/tests/test_tableau_workbook.py`.

### Code review results (2026-12-09)

- Run after the review's patches: `test_tableau_workbook` 46 tests OK; `xmllint --noout` clean; `tableau-files.test.sh` 15 PASS, no FAIL; `ci/install-tier.sh --tree "$D" --tableau` on a fresh release tree rc 0, 35 PASS, no FAIL, the five `workbook` rows PASS, `tableau_seconds=94`, stack removed; `python-unit.test.sh` PASS (1071 tests); `static-checks.sh` exit 0; the story-base `git diff --stat` of the protected paths is empty.
- mutation (AC 1, dashboard filter): `name='Late shipments'` removed from the filter zone -> `test_the_dashboard_holds_both_worksheets_and_one_single_value_supplier_filter` red; restored.
- mutation (AC 1, dashboard dependencies): the dashboard's `datasource-dependencies` removed -> `test_the_dashboard_declares_the_field_of_its_filter` red; restored.
- mutation (AC 1, Data pane): `hidden='true'` removed from `[SupplierId]` -> `test_the_duplicate_supplier_columns_are_named_and_hidden` red; restored.
- mutation (AC 4, every shelf): "Late shipments" given a declared `[CustomerId]` column and column-instance and `[none:CustomerId:nk]` on Columns -> `test_each_worksheet_uses_only_its_rows_fields_and_the_supplier_filter` red, the only red (before this review the whole module stayed green on this change); and the first worksheet's `<aggregation value='false' />` -> the same test red; restored.
- mutation (constant text, U-130): `single(statement, "SELECT COUNT(*) FROM " + "OcuDocket_BI_Tableau.LateShipments")` in the client -> `test_the_statements_are_constant_text` red; restored.
- mutation (AC 2, namespace host): the checker's `xmlns:user` count check deleted -> `test_another_url_on_the_namespace_host_is_found` red; restored.
- The default-pick count (`tableau.sh`) has no mutation run: the rows compare only the supplied dataset, whose six supplier names differ, so two suppliers with one name cannot be staged; the AC 3 default-pick mutation above ("Not A Supplier") still stands.
- Tree after each mutation: `cmp` equal with the backups, `git status --short` and `git diff --stat` unchanged.

## Auto Run Result

Status: done
Blocking condition: none

Summary: `bi/tableau/OcuDocket.twb` (one genericjdbc connection to 127.0.0.1:1972/SC as `ocudocket_tableau`, one data source relating the three views on SupplierId, two table worksheets, one dashboard, one supplier filter shared by both worksheets, default "Golden Oven Bakery"), a tier 1 structural and forbidden-content test with a tie test to the JDBC client, and a `workbook` mode of the 31.1 client with `--tableau` rows that compare the implied queries with `tableau-views.json`. Not yet opened in Tableau (Story 31.3).

Files changed:
- `bi/tableau/OcuDocket.twb` (new): the workbook.
- `python/tests/test_tableau_workbook.py` (new): 38 tier 1 tests (footprint extension).
- `ci/install-tier/tableau-reader.java`: mode `workbook`, constants `LATE_TABLE` and `STAKE_TABLE`.
- `ci/install-tier/tableau.sh`: `tableau_expected` hoisted; `tableau_workbook_rows` after the install rows; header comment.

Review: 27 findings (high 0, medium 2, low 23, false 2). Patched 9 entries (1 medium, the leak check on the client output; 8 low). Deferred 1 (CI does not run --tableau, DW-528). Rejected: the rest, with reasons in the Review Triage Log. followup_review_recommended false (no high and one medium patched).

Verification: `test_tableau_workbook` 38 OK; xmllint clean; `tableau-files.test.sh` all PASS; `--tableau` on a fresh release tree rc 0, 35 PASS, no FAIL, tableau_seconds=87, stack removed; `test_tableau_views` OK; `python-unit.test.sh` PASS (1063 tests); `static-checks.sh` exit 0; `install-tier-cli.test.sh` no FAIL; the story-base `git diff --stat` empty.

Residual risks: the XML is hand-written and unverified in Tableau (element order, version, quoting, Rows nesting, dialect, zone layout); `--tableau` is not in CI (DW-528).
