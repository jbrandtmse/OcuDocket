---
title: 'Story 10.4: Serve the decision list, one decision, its rows and the strip'
type: 'feature'
created: '2026-12-06'
status: 'done'
baseline_revision: 'f421cbbca7e6baebf95284d4e6218f2e5b99e440'
baseline_commit: 'f421cbbca7e6baebf95284d4e6218f2e5b99e440'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-4 L149-160, AD-6 L173-184, AD-14 L305-321, AD-15 L323-335, AD-19 L390-399, AD-21 L414-425, AD-22 L426-444, AD-27 L492-506, AD-28 L508-517, Conventions row L581 only)'
warnings: [oversized]
deferred:
  - summary: >-
      Lists.ResultRows writes an empty-string cell as JSON null, so a plug-in may see None where the SQL reader of the rules core gives an empty string.
    evidence: |-
      ResultRows sets the JSON type to null when the text is empty, and agreement.lists_differences compares None and the empty string as equal, so ListsReaderTest cannot see the difference. It matters only if a dataset table holds an empty-string cell and a plug-in tells None from an empty string; unverified.
    location: >-
      src/OcuDocket/Flow/Lists.cls ResultRows; python/ocudocket_io/agreement.py
    severity: medium (unverified)
---

# Story 10.4: Serve the decision list, one decision, its rows and the strip

<intent-contract>

## Intent

**Problem:** The `decisions` and `strip` areas of the contract have no server. Epic 11's screens (merged) were built and tested only against the contract's examples, so no one has read a real decision list, decision, rows or strip, and the optional `hideLabel` (ruling U-102) is never served.

**Approach:** Add two areas, `OcuDocket.Api.Decisions` and `OcuDocket.Api.Strip`, over one new read class, `OcuDocket.Flow.Lists`. It selects the listed records of every head object for the kinds whose feature is present and shapes each through `Flow.Shape` (AD-28). It groups decisions through `engine/deadlines.py`. It serves a settled decision from the decision log's copy, and it works rows at read time by running the item's plug-in `detect` through the bridge. Approve and Confirm stay `not-built` (10.5, 10.6). Prove it in tier 2 (in-process and HTTP), and with a new install-tier case in which Epic 11's real screens read this API on a throwaway stack.

## Boundaries & Constraints

**Always:**
- Reads only. No call writes a record, the log, a press record, the state, or anything in the product. The state version does not move.
- Shape every item with `Flow.Shape` (`ItemOf`, `DecisionRowOf`, `RowsOf`, `WarningOf`). Every word comes from a catalog through `Text.Renderer`, and every figure from `Text.Formatter` (AD-15).
- Serve only listed records (`listedAt` set) of kinds whose id is in `Rules.Bridge.Features()`. Read them from every head object (`AfterInstall.HeadObjects`). The object's `CandidateGroups` says which groups it holds: `kinds`, `jobs` or `warnings`.
- Error answers go through `CodedError` and the router. A uid that is unknown, withdrawn, not listed, of an absent feature, or of the other group answers `not-found` (404). A settled or failed item has no rows call: its rows answer `not-found`.
- Read the rows from the rules core at read time, never from KPI listings (AD-4). The tables are read by ObjectScript and handed to Python. `sam` has no SQL privilege on `SC_Data` (Story 1.12), so Python's `iris.sql.exec` would fail in an API process (inference).
- Read no clock (`ci/clock.py`). No `$ZH` in tests: time on HTTP with `curl -w '%{time_total}'`.
- Use tier 2 and 3, browser and install checks only on throwaway `ci/stack.sh` stacks. Slot B is for load and compile only.

**Never:**
- Edit the eight Epic 7 Flow classes, `Api/Feeds*`, `Api/Humidity*`, `python/ocudocket_io/weather*`, `data/**sample*`, `demo/**`, `web/src/**/decision*/**`, `web/src/**/feeds/**` or `web/src/**/strip/**`. Calling `Recompute.Readings()` (public) is reading, not editing. If Epic 11's screens need a change to work against the real API, HALT with `## Clarification Needed` naming the path and the change.
- Build Approve or Confirm. Their routes answer `not-built` (`Area.NotBuilt`).
- Serve `record` with a settled decision. `SettledDecision` has no such field until Epic 22's contract story adds it.
- Add a `%ExecDirectNoPriv` read beyond the one listed under Design Notes ("For classification").
- Commit a test-only plug-in under `python/ocudocket/`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| List | Listed open and failed `zz-test-decision` records, features present | `DecisionList`: `count` counts the open decisions only ("1 decision", "{n} decisions"). `groups` come in the order and membership `deadlines.groups(rows, asOf)` gives. Each row is `Shape.DecisionRowOf`, and a failed row carries `state: failed`. `noneLeft` is null | A bridge or shaping error answers `internal`, and nothing is written |
| List exclusions | A job, a warning, an unlisted record, a settled or withdrawn decision, a decision whose kind is not in the features | None of them is served, and none is counted | — |
| Empty Today | No decision is due today | Today is still first, with `decisions: []` and `empty`: "Nothing is due today." When the this-week group holds n open decisions, it adds " {n} decisions are due this week." ("1 decision is due" for one) | — |
| None left | No open decision is listed (a failed one may be) | `count` is {"No decisions","0"}. `noneLeft` is `decision-list.none-left.demo` when `Config.Demo()`, else `.local` | — |
| One decision, open | A listed open uid | `OpenDecision` from `Shape.ItemOf`. Its rows link is `{label, hideLabel, path}` and its weeks are `{label, hideLabel, columns, weeks}`. `hideLabel` is served only when the kind's catalog has `<kind>.rows.hide` or `<kind>.weeks.hide` | — |
| One decision, settled | A settled uid with a log copy | The copy from `DecisionLog.Settled`, as stored. It is unchanged after the record's detail is rewritten. No `record` | A settled uid with no copy answers `internal` |
| One decision, failed | A failed uid | `FailedDecision`: its cause, the sentence `items.failed.decision-<cause>`, no rows link | — |
| Not found | An unknown, withdrawn or unlisted uid, a job uid, or a kind that is absent | 404 `not-found` | — |
| Decision rows | A listed open decision | `Rows` worked now. The total is first, a left-out row is last with `kind: left-out` and its note, and the rows add up to the total (`items._Check.rows`). It carries `asOf` and `asOfText` | The plug-in returns no candidate with that subject now: `not-found` |
| Rows refused | A settled or failed decision, a job uid on `/decisions/{uid}/rows`, a decision uid on `/strip/{uid}/rows` | 404 `not-found` | — |
| Strip | Listed jobs (open, confirmed, failed) and warnings (open, failed), features present | `jobs` come first in the order `remove-expired-stock`, `pack-first-list`, `chase-overdue-shipments`, then the other job kinds by uid. Each is `Shape.ItemOf` (Confirm only on an open job with a plan; a failed job has no rows link). Then `warnings` (`Shape.WarningOf`): `weather-source` before `recorded-sample`, then by uid | Withdrawn or unlisted: not served |
| Job rows | A listed open or confirmed job | `Rows` with its left-out row last and marked | Failed: `not-found` |
| DW-242 | A listed decision whose subject holds `/`, a space and `é` | The `rows.path` that `LinkOf` serves (UTF-8 percent-encoded, `/` as `%2F`) reaches the rows route as one segment over HTTP on a stack (200). `/v1/decisions/<encoded uid>` does too | See Design Notes (f) |
| A read changes nothing | Any of the five GET calls | The state version, the candidate rows, the log entries and the press records are unchanged | — |
| Budget | `/v1/decisions` and `/v1/strip` on a stack holding the test records | Of 5 reads after the first, each has `time_total` ≤ 1.0 s. The first read is printed | — |
| No sign-in | Any call without credentials | A bare 401 | — |

</intent-contract>

## Code Map

- `src/OcuDocket/Api/Area.cls`: the base, with `Prefix`, `Step`, `Context()`, `Reply()`, `NotBuilt()` and `Prefixes()` (L50, read by `Api/Status.Features` L48, so the new prefixes turn the screens on). `ci/steps.py` L10-12 requires `Step`.
- `src/OcuDocket/Api/Log.cls`: the pattern for a 2a area (UrlMap, `List` → `Reply(Answer())`).
- `src/OcuDocket/Api/Router.cls` `OnPreDispatch`: resolves the area and dispatches the remainder. Its handling of `%2F` is what DW-242 measures.
- `src/OcuDocket/Api/Lots.cls` `InventoryRows` L151-169: the existing literal read in ODBC mode (`%SQL.Statement.%New(1)`) whose row loop (column name → text, `""` → JSON null) the new `Lists.ResultRows` takes over (Rule 2). Its two reads stay as `LotsSqlTest` pins them.
- `src/OcuDocket/Flow/Shape.cls`:
  - `Item` L271, `ItemOf` L298 (decision or job by group and state; not-found for states not served), `DecisionRowOf` L362, `RowsOf` L386 (takes what `items.rows` returns), `WarningOf` L133, `JobOf` L477, `DecisionOf` L444.
  - `WeeksOf` L612 and `LinkOf` L643 (uid `$ZConvert` URL plus `%2F`: not UTF-8 for a uid above ASCII, per the DW-242 occurrence).
  - The class doc lists a kind's catalog keys (L48-58).
- `src/OcuDocket/Flow/CandidateWriter.cls` `Held` L157 (private; `SELECT uid, <declared attributes> FROM SC_Data.<object> WHERE kind IN (...)`; in `NOT_CONSTANT`, ruled by U-109 item 2). `WorkObject` L100 shows how the declaration's `Attributes` feed it.
- `src/OcuDocket/Flow/Recompute.cls` (Epic 10's again since Epic 7 merged): `Apply` L32-52 builds the args of `ocudocket_io.recompute:run` (`Product.Dataset.Folder(context.Dataset)`, `Config.StepList()`, `context.Plain()`, `Readings()` or JSON null). `Readings()` L59 gives `{table: "SC_Data.OcuHumidityReading", columns}` only when `Ops/OcuHumidityReadingObject` is loaded (step 1).
- `src/OcuDocket/Ops/OcuHumidityReadingObject.cls`: `ObjectName` and `XData Attributes` (`source, readingHour, humidity, readingType, dataTime`), the readings statement's source.
- `src/OcuDocket/Ops/AfterInstall.cls` `HeadObjects` L254. `Ops/OcuCandidateObject.cls` (`CandidateGroups = "kinds jobs"`). `Ops/OcuHumidPeriodObject.cls` (`"warnings"`; `source` is `weather-source` or `recorded-sample`; Epic 7's real `storm-warning` kind lives here too).
- `src/OcuDocket/Store/DecisionLog.cls` `Settled(uid, .copy, .record, .id)` L152.
- `src/OcuDocket/Rules/Bridge.cls`: `Call(target, args, .result)` L23, `Features()` L53. Arguments travel as one JSON `%String` (`ArgumentsJson` L73, `Invoke` returns a `%String`), so one call carries at most the long-string limit (about 3.6 MB). A process that loaded the package before plug-in files were planted refuses with `RestartMessage` (`Stale` L103).
- `src/OcuDocket/Core/Config.cls`: `Demo()` L95, `StepList()` L162, `RecordPluginFeatures()` L329, `PluginFeatures()` L336 (tests save and restore it).
- `src/OcuDocket/Text/`: `DecisionList.cls` (the `none-left.local|local-hidden|demo` keys; its doc says the count and the group names are the API's words, which are not there), `Items.cls` (failure sentences), `Renderer.Has` L53, `Formatter.Count(count, singular, plural)` L38.
- `data/supplied/manifest.json`: the one dataset manifest today, 17 tables (`Carrier`, `Customer`, `DemandPlan`, `InventoryThreshold`, `Location`, `ProductInventory`, `Product`, `PurchaseOrderLine`, `PurchaseOrder`, `SalesOrderLine`, `SalesOrder`, `SalesShipmentLine`, `SalesShipment`, `Supplier`, `SupplyShipmentLine`, `SupplyShipment`, `BOM`, each `SC_Data.`). Measured from the cached dataset: their rows as JSON are about 4.9 MB in all, the largest table (`SalesOrderLine`) about 1.2 MB.
- Python:
  - `python/ocudocket/engine/deadlines.py`: `groups(decisions, as_of)` L52 takes `[{uid, deadline, moneyAtRisk}]` and returns `[{id, decisions}]`. Today is always present, and inside a group the order is money descending, then deadline, then uid.
  - `python/ocudocket/items.py` `rows(kind, group, candidate)` L440 needs the raw candidate that `detect` returned (the record does not store the rows).
  - `python/ocudocket/plugins.py`: `scan` L106, `detect` L158 (checks each candidate, then returns `fields` and not the raw candidate).
  - `python/ocudocket_io/tables.py`: `COLUMNS`, `_iris_query` L47, `_statement` L57 (the SELECT of a table: its COLUMNS, else `*`), `_rows` L63, `read(manifest, query=None)` L69.
  - `python/ocudocket_io/recompute.py`: `_readings(readings, run)` L15 (name checks, then the readings SELECT), `run(..., query=None)` L31.
  - `python/ocudocket_io/agreement.py` `differences` (seam, unchanged) and `_same_cell` (230 and 230.0 are one number; a date equals the same date at midnight). `src/OcuDocket/Test/Rules/ReadersTest.cls` calls it through the bridge.
  - `python/tests/test_lots_source.py`: `ALLOWED` L19 (U-56), `NOT_CONSTANT` L117 (frozen U-96 list), `ConstantSqlTest` L195, `ExecDirectNoPrivAllowListTest` L237; helpers `calls`, `arguments`, `reads`, `constant`, `parameters`.
- Fixtures:
  - `src/OcuDocket/Test/Product/CandidateKpiFixture.cls`: the catalog keys `zz-test-decision.rows.label` L61 and `.weeks.label` L62, and `zz-test-job.rows.label` L130. `XData DecisionItem` L144 (rows: total, row, left-out with note) and `JobItem` L294. `DecisionPlugin` L340 and `JobPlugin` L371. Methods: `RecordItem` L422, `PluginSource` L444, `Plant` L453, `Unplant` L462, `Attach` L485, `Detach` L495.
  - `src/OcuDocket/Test/Flow/ShapeTest.cls` helpers: `Make` L169 (warning rows), `Context` L218, `DecisionUid` L228, `JobUid` L233, `WriteDecision` L240, and listed via `CandidateWriter.RecordListed` L205.
  - `src/OcuDocket/Test/Product/IssueKpiFixture.cls`: the test warning kind on `OcuHumidPeriod`; `LoadHeads` L71 (step 1 on as `"0 1"`, the installer's declarations run, the recorded storm warning listed), `UnloadHeads` L193 (process-private saved copy), `Record` L522.
  - `src/OcuDocket/Test/Rules/BridgeTest.cls` `Worker` L268: run bridge calls in a job started after a plant. This is the 10.3 (m) pattern.
- Tests to copy:
  - `src/OcuDocket/Test/Api/Capture.cls`: `Call` L8 and `Dispatch(url, method, ...)` L55, which goes through the router.
  - `src/OcuDocket/Test/Api/LogAreaTest.cls` L60-131, with key order checked by `ShapeTest.Keys`.
  - `src/OcuDocket/Test/Store/DecisionLogTest.cls` `Sample()` L421.
- Area and feature lists asserted today: `Test/Api/StepOneAreasTest.cls` L20-66, `Test/Api/LogAreaTest.cls` L34, `Test/Api/StatusTest.cls` L111, `ci/tier2/step-one.test.sh`, `ci/tests/contract-step-one.test.sh`, `web/browser/guide.spec.ts`.
- HTTP and stack:
  - `ci/tier2/log.test.sh`, the pattern for the new script: `curl -s -m 20 -u sam:ocudocket`, `ci/contract.py validate contract/<f>.json <operationId> <status> <file> <root>`, sessions printing `RES` lines.
  - `ci/tier2/humidity-task.test.sh` L1-30: how a tier 2 script brings a stack not installed with step 1 to step 1's state (`IssueKpiFixture.LoadHeads` in one session, the install record saved in a global of its own and put back on exit).
  - `ci/tier2/lots.test.sh` L271-282 runs a README block. `ci/tier2/stock-kpis.test.sh` L88-93 shows the `time_total` timing.
  - `ci/install-tier.sh`: usage L5 and L16, flags L55-96, the one-case check L135, dispatch L154-175. `ci/install-tier/rules.sh` and `screen.sh` are the patterns for a case with its own stack: tree copy, `stack.sh up`, Playwright with `OCD_SCREEN_*`, the password scrubbed, `pass`/`fail` from `lib.sh`. `ci/tests/install-tier-cli.test.sh` `cases` L41, usage L51, per-flag lines L91-97, refusals L122.
  - `.github/workflows/ci.yml` install-probes L252 (`timeout-minutes: 109`), its steps L283-301 (`--rules` … `--repeat`). `ci/tests/package-files.test.sh` header L19-21 (the timeout reasoning), L282 (timeouts), L320 (`modes`), L461-462 (the 109 mutant), L473-474 (the order mutant).
- Web (READ ONLY):
  - `web/src/generated/api.ts` paths: list L178, one decision L182, its rows L190, strip L234, job rows L242.
  - `web/src/app/shell/figure-rows.component.html:1`: `hideLabel || label` while the rows are open.
  - `web/browser/stack.ts` (`session`, sign-in). `web/browser/next-expiring.spec.ts` is the pattern for a spec that runs on the production build the stack serves.
- README: `docs/readme/52-lots.md` (structure, `<!-- ci-run: name -->` blocks). `ci/static-checks.sh` (every sh fence has a marker). `ci/release-tree.sh` L45-58 (order by name).

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Flow/Shape.cls`:
  - `LinkOf`: after `label`, set `hideLabel` from `<kind>.rows.hide` when `Renderer.Has` it. Write the uid as UTF-8 percent-encoding (`$ZConvert($ZConvert(uid,"O","UTF8"),"O","URL")`, then `/` → `%2F`).
  - `WeeksOf`: set `hideLabel` from `<kind>.weeks.hide` the same way, after `label`.
  - Add both optional keys to the class doc.
  - Why: U-102 and DW-242.
- `src/OcuDocket/Flow/CandidateWriter.cls` -- add a public `Records(objectName, kinds As %DynamicArray, Output rows As %DynamicArray) As %Status`. It resolves the object's declaration and its `Attributes`, as `WorkObject` does, and calls `Held`. Why: the one read of an object's records; no new `%ExecDirectNoPriv` (Rule 2; U-109 item 2).
- `src/OcuDocket/Flow/Recompute.cls` -- extract `Apply`'s argument list into a public `Arguments(context) As %DynamicArray` (`[dataset folder, steps, plain context, Readings() or JSON null]`); `Apply` calls it and is otherwise unchanged. Why: the rows call passes the same inputs as the recompute (Rule 2).
- `src/OcuDocket/Text/Decisions.cls` (new catalog; prefix `decisions`, step 2a) -- the API's own list words, as EXPERIENCE gives them:
  - `decisions.count.one` "decision", `.count.many` "decisions", `.count.none` "No decisions";
  - `decisions.group.today` "Today", `.group.this-week` "This week", `.group.later` "Later";
  - `decisions.today.none` "Nothing is due today.", `.today.week-one` "Nothing is due today. 1 decision is due this week.", `.today.week-many` "Nothing is due today. {count} decisions are due this week.".
  - Why: AD-15.
- `python/ocudocket/plugins.py` -- add `candidate(item, tables, context, readings, subject, groups=GROUPS)`: the raw candidate with that subject from that one plug-in's `detect`, or None. It applies `detect`'s checks through one shared helper that `detect` also uses (Rule 2: not copied).
- `python/ocudocket_io/tables.py` -- U-109's Python half; no SQL text leaves Python:
  - `read(manifest, query=None, table_rows=None)`: when `table_rows` is given, each table's rows come from `table_rows(table)` (the table name only; the rows are those of the table's `_statement`), and no statement is built or run. The TABLE check and `_rows` are unchanged and shared.
  - `lists_rows(table)`: the instance reader through ObjectScript: `iris.cls("OcuDocket.Flow.Lists").TableRows(table)`, the stream read in chunks of 1,000,000 characters, then `json.loads`. Why: one bridge argument cannot carry the 4.9 MB of rows (Code Map), so Python asks for one table at a time, by name.
- `python/ocudocket_io/recompute.py`:
  - `_readings(readings, run=None, table_rows=None)`: the same name checks; with `table_rows` the rows come from `table_rows(table)` and only the declared columns are kept.
  - `rows(dataset_folder, steps, context, readings, kind, subject, table_rows=None, groups=plugins.GROUPS)`: scans the steps and keeps the one listed plug-in whose id is `kind` (kinds or jobs group); with none, `{"found": false, "rows": null}` and nothing is read. Otherwise it reads the readings and the manifest's tables through `table_rows` (default `tables.lists_rows`), calls `plugins.candidate`, and returns `{"found": bool, "rows": items.rows(...) or null}`.
- `python/ocudocket_io/agreement.py` -- add `lists_differences(dataset_folder, readings=None)`: reads every manifest table, and the readings when given, through the SQL reader (`tables.read(manifest)`, `_readings(readings, _iris_query)`) and through the Lists reader (`table_rows=tables.lists_rows`), and compares them row by row in the order each gives, every cell with `_same_cell`. It returns `{"tables": n, "rows": n, "differences": [text]}`. `differences` (a seam) is unchanged.
- `src/OcuDocket/Flow/Lists.cls` (new; reads only, no clock):
  - `DecisionList(context) As %DynamicObject`.
  - `Decision(uid, context, Output item) As %Status`.
  - `Strip(context) As %DynamicObject`.
  - `Rows(uid, group, context, Output rows) As %Status`, where group is `kinds` or `jobs`.
  - `JobOrder(jobs As %DynamicArray) As %DynamicArray` (public, for StripAreaTest).
  - Records come from `CandidateWriter.Records` over the head objects, with the feature filter. A uid is matched in ObjectScript against those rows: no request value reaches any SQL statement. Kind and subject come from the stored record, never from parsing the uid. Grouping calls `Bridge.Call("ocudocket.engine.deadlines:groups", [rows, asOf])`. The settled copy comes from `DecisionLog.Settled`.
  - `Rows`: check the item (listed, open or, for a job, confirmed, the right group, kind present), then `Bridge.Call("ocudocket_io.recompute:rows", Recompute.Arguments(context) + [kind, subject])`, then `Shape.RowsOf`. `found: false` answers `not-found`.
  - `TableRows(table As %String) As %Stream.TmpCharacter` (public: Python calls it): one `If`/`ElseIf` branch per table, `table = "SC_Data.<Name>"`, each running `%ExecDirectNoPriv(.statement, "<literal>")` with `statement = ##class(%SQL.Statement).%New(1)` (ODBC, as Lots). The literals are exactly `tables._statement(table)` for each of the 17 manifest tables, plus `"SELECT source, readingHour, humidity, readingType, dataTime FROM SC_Data.OcuHumidityReading"`: 18 calls, no `?`, no argument after the SQL text, no concatenation. Any other name throws a status naming it; a negative SQLCODE throws. The rows (`ResultRows`) are written with `%ToJSON(stream)`.
  - `ResultRows(result) As %DynamicArray`: the row loop of `Lots.InventoryRows`, moved here.
  - Coded errors are as in the matrix.
- `src/OcuDocket/Api/Lots.cls` -- `InventoryRows` calls `Lists.ResultRows(result)` instead of its own loop; its read is unchanged (footprint extension).
- `src/OcuDocket/Api/Decisions.cls` (new; `Prefix = "decisions"`, `Step = "2a"`): GET `/` List, GET `/:uid` One, GET `/:uid/rows` Rows, POST `/:uid/approve` `NotBuilt`. Each read answers `Reply(...)` from `Flow.Lists`. The class doc names the contract file.
- `src/OcuDocket/Api/Strip.cls` (new; `Prefix = "strip"`, `Step = "2a"`): GET `/` Strip, GET `/:uid/rows` Rows (group `jobs`), POST `/:uid/confirm` `NotBuilt`.
- `python/tests/test_lots_source.py`:
  - `ALLOWED` gets `"Flow/Lists.cls": 18`, with a comment naming U-109. `NOT_CONSTANT` is unchanged; `ConstantSqlTest` covers the 18.
  - New `ListsSqlTest`: (1) every call in `Flow/Lists.cls` takes one string literal as its SQL text, holds no `?` and passes nothing after it; (2) for every table of every `data/*/manifest.json`, a Lists literal equals `tables._statement(table)`, and a failure names the table; (3) the readings literal equals `"SELECT <names> FROM SC_Data.<ObjectName>"` built from `Ops/OcuHumidityReadingObject.cls`'s parameter and XData, as `_readings` builds it; (4) no other literal exists, and their number equals `ALLOWED["Flow/Lists.cls"]`; (5) the nearest `table = "SC_Data.<Name>"` condition before each call names the literal's FROM table.
- `python/tests/test_recompute_rows.py` (new, tier 1, fake `table_rows`):
  - `rows` runs only the named plug-in, and an unknown kind reads nothing.
  - The found candidate gives the total first and the left-out row last.
  - An absent subject gives `found: false`.
  - The fake is asked each manifest table once, by name only (each name fits `manifest.TABLE`), and the readings table when readings are given; a readings name or column that does not fit is refused before any read.
  - `tables.read(..., table_rows=...)` gives the rows `read(..., query=...)` gives for the same rows, and calls no query.
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls`:
  - Add the catalog keys `zz-test-decision.rows.hide` "Hide the lines", `.weeks.hide` "Hide the weeks", and `zz-test-job.rows.hide` "Hide the lots".
  - Change `Plant(subjects As %String = "")` so the decision plug-in also returns one copy of its item for each extra subject (comma-separated). This is for DW-242. The default is unchanged.
- `src/OcuDocket/Test/Flow/ShapeTest.cls` -- add tests:
  - `hideLabel` is served after `label` when the key exists, and is absent when it does not (a kind without the key).
  - `WeeksOf` does the same.
  - `LinkOf` of `zz-test-decision__zz/te st é` is `.../zz-test-decision__zz%2Fte%20st%20%C3%A9/rows`. In source, write `é` as `$Char(233)` (Rule 14), and take the space's encoding from what the platform writes, as measured.
- `src/OcuDocket/Test/Api/DecisionsAreaTest.cls` (new, tier 2; through `Capture.Dispatch`; makes and removes its records; saves and restores the recorded features):
  - Every list, one-decision and not-found row of the matrix.
  - Key order checked against the contract.
  - `Dispatch("/v1/decisions/<uid with %2F>")` reaches the decision.
  - A settled copy stays as stored after the record's detail is changed.
  - Hostile uid (U-109): `zz-test-decision__a'b;c%d/e`, percent-encoded, on `/v1/decisions/<uid>`, `/v1/decisions/<uid>/rows` and `/v1/strip/<uid>/rows` answers 404 `not-found` (never `internal`); `/v1/decisions?uid=<the same text>` answers the same body as `/v1/decisions`.
  - "A read changes nothing": `State.ChangeNumber`, `Records` of every head object, `DecisionLog.Entries().%Size()` and the press-record count are equal before and after all five calls.
- `src/OcuDocket/Test/Api/StripAreaTest.cls` (new, tier 2):
  - The strip rows of the matrix, warnings included (`IssueKpiFixture`'s test warning, one live and one recorded). Assertions name only this test's items and their relative order, because Epic 7's `storm-warning` may be listed on the stack too.
  - The job order through `Lists.JobOrder(jobs)` given plain `{kind, uid}` objects (the fixed kinds have no catalog yet).
  - Rows refusals that need no plant.
- `src/OcuDocket/Test/Flow/ListsRowsTest.cls` (new, tier 2):
  - Plant, then call `Lists.Rows` in a worker job (`BridgeTest.Worker` pattern) for the decision and the job.
  - Assert the total first, rows that sum to it, the left-out row last with its note, the as-of date, and `not-found` for a subject no longer detected.
  - Unplant in `OnAfterAllTests` too.
- `src/OcuDocket/Test/Flow/ListsReaderTest.cls` (new, tier 2; stacks only, like `ReadersTest`): `OnBeforeAllTests` runs `IssueKpiFixture.LoadHeads` (so `Recompute.Readings()` is an object), `OnAfterAllTests` `UnloadHeads`. One test: `Bridge.Call("ocudocket_io.agreement:lists_differences", [Dataset.Folder(Config.Dataset()), Recompute.Readings()])` answers no difference, `tables` equals the manifest's table count plus 1, and `rows` is at least the sum of the manifest's `rows`. Why: the 18 literals read what the recompute reads.
- Existing tests that assert the area prefixes or the features (Code Map list) -- add `decisions` and `strip` where they assert the whole list. Change no other expectation.
- `ci/tier2/decisions.test.sh` (new; HTTP on the tier stack; no plant):
  - On a stack not installed with step 1, first bring it to step 1's state as `humidity-task.test.sh` does (`LoadHeads`, the install record saved in a global of its own and put back on exit), because the test warnings live on `OcuHumidPeriod`.
  - Seed by session: test decision records (open, failed, unlisted, the slash uid), a test job, and live and recorded test warnings, plus their features. Restore everything at the end.
  - Validate each 200 with `ci/contract.py validate` (`listDecisions`, `getDecision`, `getStrip`).
  - Check 404 `not-found` bodies for an unknown uid, for the rows of a failed decision, and for the hostile uid on the three uid routes (U-109).
  - Check the bare 401.
  - DW-242: `/v1/decisions/<uid with %2F>` answers that decision.
  - Budget: print `decisions_first_seconds=` and `strip_first_seconds=`, then assert 5 reads of each at ≤ 1.0 s.
  - Check `stateVersion` and a session digest of the head objects' records are unchanged across all reads.
  - Run the README's four blocks word for word with the port replaced. Each answers its contract shape; the one-decision block may answer the `not-found` error.
- `ci/install-tier/decisions.sh` (new case `--decisions`), with `ci/install-tier.sh` (flag, both usage lines, the one-case sum, dispatch) and `ci/tests/install-tier-cli.test.sh` (`cases`, usage, a per-flag line, a refusal with another case):
  1. Start its own stack from a tree copy.
  2. As the first act after `up`, before any API call but status, plant the test plug-ins with the slash subject and compile the test catalogs. Seed listed records with no issue KPI attached, so no reconcile raises an issue. Run `Bridge.RecordFeatures`.
  3. Over HTTP as `sam`: `getDecisionRows` and `getJobRows` validate against the contract (total first, left-out last). The slash-uid decision's served `rows.path` answers 200 with its rows (DW-242). The hostile uid's rows answer 404 `not-found`. Print `rows_seconds=`.
  4. Run `web/browser/decisions-api.spec.ts`.
  5. Check that the records are unchanged, take the stack down, and print `decisions_seconds=`.
- `web/browser/decisions-api.spec.ts` (new; the production build the stack serves; changes nothing). Sign in through the form. Then:
  - The home view's count and the test decision's row show the served texts (compared with `GET /v1/decisions` read in the spec).
  - The row opens the decision with its served title and options.
  - "See the lines" opens the served rows with their total first and shows "Hide the lines".
  - "To do and watch" shows the test job, and its link opens the served job rows.
  - The decision list is visible within 3 s of the home view's navigation (printed and asserted).
  - Integration AC.
- `docs/readme/35-decisions.md` (new): one `##` section for the decision list, one decision (a uid from the list, for example `stop-buying__all`), the strip, and the decision log. Each is a marked one-command `curl -s -u sam:ocudocket http://localhost:52773/ocudocket/api/v1/...` block, followed by the port line. It points to `contract/ocudocket-api.json` for the rest and states that rows open from the `rows.path` a decision or job carries.
- `ci/seams.txt` -- add the seams of the new public methods (`Lists`, `CandidateWriter.Records`, `Recompute.Arguments`, the area routes, `recompute.rows`, `agreement.lists_differences`), as `ci/signature.py check` asks.
- `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh` -- add the `--decisions` step to install-probes after `--repeat`, and `--decisions` at the end of the `modes` list for install-probes. Raise install-probes' `timeout-minutes` (109) by twice the case's measured minutes, rounded up to 5, and add the reason to the header comment and the 109 mutant (DW-121; footprint extension). Record both numbers in this spec.

**Acceptance Criteria:**
- Given the test-only kind and job of Story 10.3, listed, when a signed-in caller reads the decision list, then it holds the listed open and failed decisions of kinds whose feature is present, grouped and ordered by `deadlines.groups`, with failed decisions marked and not counted. Jobs, warnings and unlisted candidates never appear (DecisionsAreaTest; decisions.test.sh validates it).
- Given a decision's uid, when a caller reads one decision, then the answer follows the state:
  - open comes from `Shape` with facts, options, notes and the recommended option;
  - settled comes from the log's copy, never worked again;
  - failed comes from its record as it stood, without rows, with its cause sentence;
  - an unknown or withdrawn uid answers `not-found`.
  (DecisionsAreaTest)
- Given a decision or job with a main number, when a caller reads its rows, then they are worked at read time from the rules core with the as-of date: the total row first, the rows adding up to it, and a left-out row last, marked, with its note and outside the total. A settled or failed item has no rows call (ListsRowsTest; the `--decisions` case over HTTP).
- Given the rows read in an API process (U-109), when its source is checked, then every statement it runs is a literal in `Flow/Lists.cls`, one per table that any `data/*/manifest.json` names plus the readings, with no request value bound or concatenated, and the allow list is exact (`test_lots_source.py` `ListsSqlTest`, `ConstantSqlTest`, `ExecDirectNoPrivAllowListTest`); and when those literals are run on a stack, they give the rows the recompute's SQL reader gives, cell for cell (ListsReaderTest).
- Given a hostile uid holding a quote, a semicolon, a percent sign and a slash, when it is sent to the one-decision call, the decision rows call and the job rows call, then each answers 404 `not-found` with no SQL error, and the list read with it as a query value answers as without it (DecisionsAreaTest; decisions.test.sh; `--decisions`) -- U-109.
- Given the `Strip` area, when a caller reads the strip, then the jobs come in the fixed order (`remove-expired-stock`, `pack-first-list`, `chase-overdue-shipments` once loaded, then the others), then the warnings of every head object, live before recorded. A job is served open, confirmed or failed, and only an open job with a plan carries Confirm (StripAreaTest).
- Given the decision list and the strip on a stack of the test configuration, when they are read, then each answers within 1.0 s (5 reads) and no read changes data (decisions.test.sh, DecisionsAreaTest; tier 2).
- Given an open decision or job whose kind's catalog has the hide key, when it is served, then its `RowsLink` and `WeekTable` carry `hideLabel` after `label`, and the screen shows those words while the rows are open (ShapeTest; decisions-api.spec.ts) -- U-102.
- Given a uid holding `/`, a space and `é`, when a caller follows the `rows.path` it was served, and requests `/v1/decisions/<encoded uid>`, then each reaches its route as one segment (decisions.test.sh, `--decisions`) -- DW-242.
- Integration: given Epic 11's decision list, opened decision, rows and "To do and watch" strip on the production build of a throwaway stack, when they read this story's real API, then they show the served list, decision, rows (with the hide words) and job rows, and the list is visible within 3 s (`ci/install-tier.sh --decisions`).
- Given `docs/readme/35-decisions.md`, when `ci/tier2/decisions.test.sh` runs its four blocks word for word, then each answers its contract shape, and `ci/static-checks.sh` passes.

- [x] [U-114] DW-242's slash part is measured and recorded, not required: keep `LinkOf`'s `%2F` and its ShapeTest pin; keep the HTTP checks printing `encoded_slash_status` unjudged; add the addendum row for the measurement (`ci/tests/addendum.test.sh` green); then finish the story as planned (verification `(once)` lines, review layers, finalize).

### Review Findings

Code review 2026-12-06 (stage `cr`, review tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, all on the Epic 10 worktree, none changed the tree). U-109 and U-112 hold: `Flow/Lists.TableRows` runs 18 one-literal `%ExecDirectNoPriv` statements, Python passes a table name only, `ALLOWED["Flow/Lists.cls"] = 18`, and a hostile uid answers `not-found`. U-114's accepted slash gap is not a finding. Each finding: severity, fix-risk, footprint, disposition.

- [x] [Review][Patch] The spec lost its Design Notes (rulings U-109 and U-114, decisions (a) to (x)), the plan's Verification and the implement stage's mutation lines in 2b374727; the triage log stops mid-entry and `## Auto Run Result` was fused into a bullet [this spec] — med, low, in-story: restored from f421cbbc and the heading repaired; the re-dispatch's own lines are not recoverable.
- [x] [Review][Patch] DW-401, measured: the lists reader gives a NULL as None where the SQL reader gives "" (991 cells of the five `SELECT *` tables of the supplied dataset; an empty string is `\x00` in both, and numbers differ only as "7.0" against "7", inside `_same_cell`'s decimal rule), and `lists_differences` hid it [python/ocudocket_io/tables.py `lists_rows`; python/ocudocket_io/agreement.py `_same_rows`] — med, low, in-story: `lists_rows` gives a NULL as "", the agreement tells None from text; pinned by two tier-1 tests and ListsReaderTest.
- [x] [Review][Patch] The rows call's `internal` answer (a bridge or plug-in failure) had no test: making it `not-found` stayed green [src/OcuDocket/Flow/Lists.cls:210] — med, low, in-story: `ListsRowsTest.TestAPlugInThatBreaksItsInterfaceMakesTheRowsInternalNotNotFound`.
- [x] [Review][Patch] Tests relied on install settings they did not set: the as-of date their deadlines are written for, and the demo setting (`Kill` falls back to `OCUDOCKET_DEMO`) [src/OcuDocket/Test/Api/ListsCase.cls; DecisionsAreaTest.cls:111; ci/tier2/decisions.test.sh seed] — med, low, in-story: ListsCase pins and restores `asOf`, the demo test sets 0, the tier 2 seed sets `asOf` (its exit restores the config).
- [x] [Review][Patch] `CandidateKpiFixture.SubjectsJson` repeated `ShapeTest.Ascii`'s escape loop (Rule 2) [src/OcuDocket/Test/Product/CandidateKpiFixture.cls] — med, low, in-story: now `%ToJSON` then `ShapeTest.Ascii`.
- [x] [Review][Patch] `Shape.Failure` and `Shape.TextOf` became public seams but were not pinned (decision (w)) [ci/signature.py; ci/seams.txt] — low, low, in-story.
- [x] [Review][Patch] `rows_check` hard-coded 343457.50 (a figure of `expected/`) and 19302.50; ListsRowsTest hard-coded the job's amount [ci/install-tier/decisions.sh; ListsRowsTest.cls:101] — low, low, in-story: the served money at risk and job amount, and the fixture's `JobItem.amount`.
- [x] [Review][Patch] The README said the rows "are not read by a uid you write", which the contract contradicts [docs/readme/35-decisions.md] — low, low, in-story.
- [x] [Review][Patch] The tier 2 state-version check passed when both status reads failed [ci/tier2/decisions.test.sh step 7] — low, low, in-story.
- [x] [Review][Patch] The tier 2 budget passed on fast error answers [ci/tier2/decisions.test.sh step 6] — low, low, in-story.
- [x] [Review][Patch] The tier 2 seed overwrote a failed `StopItem` status [ci/tier2/decisions.test.sh step 0] — low, low, in-story.
- [x] [Review][Patch] The tier 2 seed reported ok when `ListsCase.Seed` threw [ci/tier2/decisions.test.sh step 0] — low, low, in-story.
- [x] [Review][Patch] `decisions-api.spec.ts` opened whichever decision came first, of any kind or state [web/browser/decisions-api.spec.ts:81] — low, low, in-story: the first open `zz-test-decision`.
- [x] [Review][Patch] Doc comments that said what the code does not do: `Lists` "throw CodedError internal", `StripAreaTest.Uids` "among the test's own", and `ListsRowsTest` "outside the total" [Flow/Lists.cls; StripAreaTest.cls; ListsRowsTest.cls] — low, low, in-story.
- [x] [Review][Patch] The singular count "1 decision" was unpinned [DecisionsAreaTest.cls `TestAnUidWithASpace...`] — low, low, in-story.
- [x] [Review][Patch] Two assertions that could not fail: a segment count of a path the line above pins whole, and a query-value comparison with no positive control [DecisionsAreaTest.cls:234, :254] — low, low, in-story.
- [x] [Review][Patch] Acceptance criteria clauses with no `mutation:` line in the current Verification [this spec] — low, low, in-story: closed in this pass (the first pass's observed lines restored, this review's lines added; every AC has a QA line).
- [x] [Review][Defer] The rows AC and matrix say the rows add up to the total with the left-out row outside it; `items._Check.rows` does not sum, the fixture's left-out row is inside the total, and note (s) dropped the clause without a ruling [python/ocudocket/items.py `_Check.rows`; CandidateKpiFixture `DecisionItem`] — deferred: med, high (a check in the plug-in interface binds every kind, or the AC is amended), in-story; DW-402 `escalated owner=burndown`.
- [x] [Review][Defer] `Product.DataApi.Address` writes a uid without the UTF-8 step, so a write keyed by a uid above ASCII misses its record [src/OcuDocket/Product/DataApi.cls:45] — deferred: med, med, out-of-footprint, pre-existing; DW-403 `wontfix-theoretical` (real when a dataset uid or a plug-in subject holds a character above ASCII).
- [x] [Review][Defer] `CandidateWriter.DeclarationOf` repeats `Product.Analysis.HeadClass`'s lookup (Rule 2, weak reason: another layer, another filter) [Flow/CandidateWriter.cls; Product/Analysis.cls:236] — deferred: low, low, in-epic; DW-404 `wontfix-accepted` (reopen if a third method resolves a declaration by ObjectName).

Rejected:
- low: the uid URL-encoding is written three times (`Shape.LinkOf`, `ListsCase.Encoded`, `DataApi.Address`); the test helper's one line copies `LinkOf`'s expression, and reusing it needs a new public method.
- low: `ResultRows` answers `internal` with no table name, and `TableRows`'s two error branches have no runtime test; a failing fetch of a constant statement is unlikely, and naming the table adds a parameter.
- low: the `--decisions` seed does not check its SELECT's SQLCODE; the list check right after fails on a missing record anyway.
- low: the open decision's key order is pinned as served (`weeks` before `rows`) while the contract lists `rows` first; JSON key order changes no consumer, the order is Story 10.3's `Shape`, and aligning it changes a pinned seam.
- low: the Never list still names the eight Epic 7 Flow classes although `Recompute` is edited; U-109 item 3 and the task authorize it, and the fix is an edit of this spec.
- low: the HTTP query-value check sends the hostile text without its slash; `List` reads no request value, and the slash is covered in-process.
- low: `TestNoReadChanges...` reads rows with no plug-in planted; the `--decisions` case's fingerprint covers the rows reads with the plug-ins planted.

## Spec Change Log

- 2026-12-06 (lead, after the implement stage's intent-gap HALT): veto U-114 relaxes DW-242's slash case to measured and recorded (the web server refuses `%2F` with its own 404). Status set to `in-progress`; the stage's uncommitted work stays in the tree for the re-dispatch.
- 2026-12-06 (implement, U-114): the slash case is measured and recorded as addendum row E-142 (458 characters, under the 500 cap), taken on a throwaway stack `s104u` (taken down after): `%2F` and `%2f` on the decision and rows paths answer the web server's HTML 404, as does `/v1/status%2Fx`; a bare `/` gets OcuDocket's JSON `not-found`; `%20` and `%C3%A9` answer 200. No uid holding `/` was planted, so that a real one is refused alike is marked (inference). `LinkOf`, its ShapeTest pin and the two HTTP checks printing `encoded_slash_status` are unchanged; no escape, no server change. `ci/tests/addendum.test.sh` passes.

- 2026-12-06 (lead, spec validation): the two "For classification" items were ruled (veto U-109). Item 1 is KEPT only with constant SQL text (U-56 and U-96, reaffirmed by U-108): the design that passes `tables._statement` text from Python into `%ExecDirectNoPriv` does not meet it. Item 2 needs no item. The epic branch was also integrated forward with Epic 7 (the eight Flow classes are no longer contended). Status reset to `draft` for a re-plan on the spec path.
- 2026-12-06 (re-plan, cycle 2, under U-109): the rows read now runs 18 literal statements in `Flow/Lists.TableRows` (the 17 tables of the supplied manifest, each exactly `tables._statement`, plus the readings), and Python asks for each table by name (`tables.lists_rows`) instead of passing SQL text; `recompute.statements` and the `Answers` method are dropped. Added: `ListsSqlTest` (a manifest table with no literal fails), `ListsReaderTest` with `agreement.lists_differences` (the literals give the recompute's rows), the hostile-uid AC, `Recompute.Arguments` and `Lists.ResultRows` (Rule 2), `decisions.test.sh` reaching step 1's state first, and `--decisions` placed after `--repeat` against the merged pins (install-probes 109). Intent contract unchanged.

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 27 findings — high 0, medium 1, low 22, false 2, maybe-false 2 (the intent-alignment layer's one divergence counted as one low)
- findings:
  - `[low]` `[patch]` (blind 1) The teardown of `ListsCase`, `ListsReaderTest` runs without a setup when no install has ended — patched: both teardowns act only when `Ready`.
  - `[low]` `[reject]` (blind 2, edge 1) One listed record with an empty or malformed detail makes `Listed` throw, and every read answers `internal` — the writer always stores a JSON detail with its group, so no product path makes such a record; `Listed` documents that it throws, loudly, on an unreadable record.
  - `[low]` `[reject]` (blind 3, edge 9, verification-gap 7) A uid holding `/` has a rows link the web server refuses, and the hostile-uid HTTP checks use no slash — the accepted U-114 residual, measured in E-142; the lead ledgers it.
  - `[low]` `[reject]` (blind 4) The README's decision example is only checked as `not-found` — the README names a placeholder uid by design; the success shape is pinned on planted kinds in the same script and in `--decisions`.
  - `[low]` `[reject]` (blind 5) The rows read has no time budget — no acceptance criterion budgets it; `--decisions` records `rows_seconds` (0.33 s).
  - `[low]` `[reject]` (blind 6) The password scrub also rewrites the product name in the Playwright log — cosmetic; the scrub is a defensive extra and the password is the public demo one.
  - `[low]` `[reject]` (blind 7) `recompute._readings` and `tables.read` take loose argument pairs — called only from `recompute.py` and `Flow.Lists` with exactly one of them set; a guard adds branches for no reachable failure.
  - `[low]` `[reject]` (blind 8) Count words repeated in `Text/Decisions.cls` — catalog sentences that read differently per count; composing them is a wording change, not a defect.
  - `[low]` `[reject]` (blind 9) `JobOrder` is pinned on hand-made objects, not on real `ItemOf` output — the fixed kinds have no catalog until their stories land (their own tests will pin it); `ItemOf` output order is pinned for the test kinds.
  - `[false]` `[reject]` (edge 2) `Shape.WarningOf` may return a non-object that `Strip` pushes — `WarningOf` always ends in `Quit warning` with an object, and an error is thrown, which `Strip`'s caller turns into `internal`.
  - `[false]` `[reject]` (edge 3) A head object naming warnings with kinds or jobs has all its records treated as warnings — no object declares such a combination (`OcuCandidateObject` is `kinds jobs`, `OcuHumidPeriodObject` is `warnings`); the group is per object by design (spec).
  - `[maybe-false]` `[defer]` (edge 4, 5) `ResultRows` writes an empty string cell as JSON null and `lists_differences` equates None and the empty string, so a plug-in could see None where the SQL reader gives "" — would need a dataset table holding an empty-string cell and a plug-in that tells None from "" to settle it; recorded unverified, medium.
  - `[low]` `[reject]` (edge 6) The same plug-in id in kinds and jobs picks the first by scan order — plug-in ids are unique per module (the plug-in pairing check of `ci/steps.py` and the group of an id is fixed by its module).
  - `[low]` `[reject]` (edge 7) A malformed sibling candidate fails the rows of every subject of that kind — a plug-in that returns a malformed candidate is already refused whole by `detect` checks in the recompute; failing loudly is the contract.
  - `[low]` `[reject]` (edge 8) A module with no `detect` now raises `PluginError` instead of `AttributeError` — still an error, now a named one; no behavior callers rely on.
  - `[low]` `[patch]` (edge 10) The change log said E-142 is 470 characters; the cell is 458 — corrected in the change log.
  - `[medium]` `[patch]` (verification-gap 1) No test pinned the refusal of rows for a settled or failed decision or a failed job when the plug-in still returns the subject — patched: `ListsRowsTest.TestASettledOrFailedDecisionAndAFailedJobHaveNoRowsWhileThePlugInStillReturnsTheirSubject`, red when the state check is made unreachable (mutation line added).
  - `[low]` `[patch]` (verification-gap 2) Pinning tests without a `mutation:` line — four lines added (the state check, the kinds filter of the list, the week table's hide words, Confirm only on an open job); the other behaviors listed sit in code whose mutations are already recorded or are shapes pinned by the contract validation, and a line for each is more than a direct correction.
  - `[low]` `[reject]` (verification-gap 3) The query-value half of the hostile-uid test calls `List` directly — `List` reads no request value; the real-path comparison (`?uid=...` against the list without it) runs in `decisions.test.sh` and `--decisions`.
  - `[low]` `[reject]` (verification-gap 4) `TestASettledDecisionIsTheLogsCopy` leaves a log entry if it fails midway — a test-only effect on a failure path, and the entry belongs to a `zz-test` uid.
  - `[low]` `[patch]` (verification-gap 5) The [the entry is cut off here, and the entries after it are lost: the implement stage's write of this log in 2b374727 also removed the Design Notes and the Verification of the plan; code review restored both from f421cbbc below]

## Design Notes

_Restored by code review from f421cbbc (lost in 2b374727); the re-dispatched implement pass's own additions are not recoverable. Ruling U-114 governs the slash part of (f) and (q)._

**Lead ruling U-114 (veto window, 2026-12-06) on the implement stage's intent gap (DW-242's slash). Binding; it supersedes the slash part of the I/O matrix row DW-242 and of the acceptance criterion "a uid holding `/`, a space and `é` ... reaches its route as one segment":**
- Measured by the implement stage: the instance's own web server answers any request path holding `%2F` with its HTML 404 before OcuDocket sees it; a bare `/` splits the path (OcuDocket's JSON not-found); `%20` and `%C3%A9` arrive decoded and answer 200.
- Keep `LinkOf`'s encoding (UTF-8 percent-encoding, `/` as `%2F`) and its ShapeTest pin. Do not add a custom slash escape, and do not change the web server's configuration.
- The slash case is **measured and recorded**, not required to reach its route: the HTTP checks keep printing `encoded_slash_status=<code>` without judging it; the space-and-`é` uid must reach its routes (as now).
- Record the measurement as a new addendum row (next free E-row; run `ci/tests/addendum.test.sh`).
- The residual (a uid holding `/` cannot be reached over HTTP) is ledgered by the lead at adjudication as `wontfix-accepted`, reopen if any plug-in subject or dataset uid holds `/`.

**Lead ruling U-109 (veto window, 2026-12-06) on the two items "For classification" below. Binding for the re-plan:**
1. **The new `%ExecDirectNoPriv` read in `OcuDocket.Flow.Lists` is kept, under U-56's and U-96's conditions** (U-96 as read by U-108: every allow-listed call takes constant SQL text):
   - Every statement the read runs is constant SQL text written as a literal in the ObjectScript source. No SQL text is built in Python (`tables._statement`) or concatenated and then passed in. Where the rows need several tables, keep one literal statement per table the manifest can name, and a test fails when a manifest table has no literal statement.
   - No request value (uid, kind, path segment) is bound into or concatenated with SQL text; the uid only selects the plug-in and subject.
   - `python/tests/test_lots_source.py`'s allow list stays exact (file and count), and its constant-text test (merged from Epic 7, Story 7.11) covers this read.
   - A test sends a hostile uid (quote, semicolon, percent, slash) to the list, one-decision and rows calls and gets `not-found` with no SQL error.
   Rejected: a SQL grant to an OcuDocket role (rejected in 6.1); a read through the change item (serializes reads behind presses); Python's `iris.sql.exec` (fails on privilege).
2. **`CandidateWriter.Held` called from API processes:** an existing read with no count change; decided without an item. Its constant-text fix is DW-363 (Story 10.7), not this story's.
3. **Epic 7 is merged** and the branch has been integrated forward: the eight Flow classes (`Changes`, `Command`, `Feed`, `Outcome`, `Reconcile`, `Reconciler`, `Weather`, `Recompute`) are no longer contended. Re-read the merged `Product/Issues.cls`, `ci/static-checks.sh`, `ci/install-tier.sh`, `ci/install-tier/ipm.sh` and `python/tests/test_lots_source.py` before planning against them.

**How the re-plan meets U-109, point by point:**
- Constant literals: `Lists.TableRows` holds one `%ExecDirectNoPriv` per statement, each with one string literal as its SQL text (18: the 17 tables of `data/supplied/manifest.json`, each exactly the text `tables._statement` gives so the rows equal the recompute's, plus the readings SELECT). Python never builds SQL text for this read; it passes a table name, which only picks a branch.
- A manifest table with no literal fails `ListsSqlTest` (2), naming it, for every `data/*/manifest.json`, so a second dataset that names a new table must add its literal (and its allow-list count) in its own story.
- No request value: the uid is matched against rows already read (`CandidateWriter.Records`); kind and subject come from the stored record; the 18 statements bind nothing. `Held` binds only kind ids from the features (U-109 item 2).
- Allow list exact: `ALLOWED["Flow/Lists.cls"] = 18`, equal to the literal count (`ListsSqlTest` (4)); `ConstantSqlTest` keeps `NOT_CONSTANT` frozen, so a concatenated Lists call fails it.
- Hostile uid: its AC and tests (DecisionsAreaTest, decisions.test.sh, `--decisions`). The list takes no uid, so "to the list" is the list called with the text as a query value.
- Agreement: `ListsReaderTest` proves the literals give the SQL reader's rows on a stack, so a literal that drifts from `_statement` or a wrong select mode is caught at run time as well as in source.

**Governing ADs:**
- AD-28: one shape class; the areas add no shape.
- AD-6: list and strip from every head object, for present features; listed only.
- AD-4: rows from the rules core, one function per quantity (`deadlines.groups`); never KPI listings.
- AD-21: one rules core over two readers; the Lists reader is proved equal to the SQL reader (`agreement.lists_differences`).
- AD-27: states served; failed items as they stood, without rows.
- AD-9: the settled copy, never worked again.
- AD-14: envelope, one error shape, all rows (no paging), and features from area prefixes.
- AD-15: every word from catalogs.
- AD-19: only an open job with a plan has Confirm.
- AD-3: no clock.
- AD-22 and AD-23: tiers and throwaway stacks.
- AD-1 (layers): no `SC.` class and no product call outside `Product/`; reading `SC_Data` tables is a read, as in `Api/Lots` and `CandidateWriter` (rule (c) flags writes only), and `iris.cls("OcuDocket.Flow.Lists")` is not a product class.
- AD-16: HTTP Basic as `sam`.
- No AC contradicts an AD.

**For classification (ruled U-109; the first pass's design of item 1 is replaced by the one above):**
1. **New `%ExecDirectNoPriv` read: `Flow/Lists.TableRows`, 18 literal calls.** First pass: one `Answers` call running Python-built `tables._statement` text. Ruled: kept only with constant literals; re-planned as described under "How the re-plan meets U-109".
2. **New caller of an existing read: `CandidateWriter.Held` via `Records` from an API process.** Ruled: no item needed (DW-363 is Story 10.7's).

**Decided in-stage:**
- (a) **API words.** The API's list words go in a new server catalog `Text.Decisions`, because `Text.DecisionList` holds the screen's words and its doc says these are not there. The words are EXPERIENCE L401, L658-664. "1 decision is due this week." is the singular of the specified line.
- (b) **Which none-left sentence.** `noneLeft` is the `demo` sentence when `Config.Demo()` is set, else `local`. The server cannot see the screen's guide switch, and the screen picks its own words anyway (spec 11.1 (b)).
- (c) **Not-found cases.** An unlisted uid, a kind that is absent, the other group's uid, and a decision the plug-in no longer returns all answer `not-found`, as a withdrawn one does. Rows of a settled or failed item answer `not-found` ("no rows call").
- (d) **No copy.** A settled decision with no log copy answers `internal`. Until 10.5, 10.3's stopgap Approve settles without a log entry; once 10.5 lands, a copy always exists.
- (e) **hideLabel.** It is optional per kind (`Renderer.Has`), as the contract and the Conventions row (L581) allow. Kind stories add `<kind>.rows.hide` and `<kind>.weeks.hide` to their catalogs.
- (f) **DW-242, decided routes.** The work is measured before any fix:
  - The in-process router path is checked by `Dispatch`, and the gateway path by HTTP on a stack.
  - If the uid arrives split, the two uid routes take the whole remainder before `/rows` (a `%CSP.REST` regex Url) and the check is re-measured.
  - If the web server refuses `%2F` before IRIS, stop with `## Clarification Needed` and the measurement, because the gateway's configuration is outside this story.
  - The UTF-8 encoding of `LinkOf` matches the generated client's `encodeURIComponent`.
- (g) **Budget.** It is 1.0 s per call at the server for each of the list and the strip, which with status and render fits the 3 s NFR. The first read of a process imports Python, so it is printed, not asserted. The browser case asserts the 3 s end to end. The rows call has no budget of its own in the PRD; `rows_seconds` is printed.
- (h) **Strip order.** The strip order beyond the three fixed kinds is the other job kinds by uid. Warnings follow, `weather-source` before `recorded-sample`, then by uid. Only open and failed warnings are served.
- (i) **The plug-in digest.** Planting plug-ins makes any process that loaded Python before the plant refuse bridge calls while the files exist (`Bridge.RestartMessage`). So:
  - Tier 2 in-process rows run in a worker job.
  - The HTTP tier 2 script plants nothing (list, one decision and strip need no plug-in).
  - The HTTP rows checks and the screens run in their own case, `--decisions`, which plants before any API process loads Python.
  - If an API process is still stale there (the list answers `internal` and the restart message is in the event log), restart the stack's IRIS once in the case and record it.
- (j) **The README example uid.** The one-decision example uses `stop-buying__all` (the contract's sample, the first kind's uid). On a build without that kind it answers `not-found`, which the run accepts, and the text says the uid comes from the list.
- (k) **Approve and Confirm.** Their routes are declared now and answer `not-built`, so 10.5 and 10.6 fill a method and add no route.
- (l) **One table per callback (measured).** The supplied tables are about 4.9 MB of JSON, above the long-string limit a bridge argument has, so the rows cannot cross in one call. Python calls `Lists.TableRows` once per table (the largest about 1.2 MB), and the answer is a stream so no table hits that limit. Calling ObjectScript from the bridge's Python in the same process is an inference until ListsRowsTest runs it.
- (m) **Select mode.** `TableRows` uses ODBC mode, as `Lots.InventoryRows`. `ListsReaderTest` decides: if a cell differs from the SQL reader beyond `_same_cell`, the implementer changes the mode (or the cell conversion in `ResultRows`) until it agrees, and records the measurement here.
- (n) **Readings.** The readings literal names the five declared columns. When step 1 is off, `Recompute.Readings()` is empty and the literal never runs (the table may not exist).
- (o) **Hostile uid text.** `zz-test-decision__a'b;c%d/e`, sent percent-encoded (`'` `%27`, `;` `%3B`, `%` `%25`, `/` `%2F`).
- (p) **Epic 7's warnings in the strip.** The real `storm-warning` kind lives on `OcuHumidPeriod` and is served by the strip when listed and present (AD-6). Tests assert only their own items.

- (q) **DW-242 measured: an encoded slash cannot reach the call.** The instance's private web server answers a path that holds `%2F` with its own HTML 404 before the call reaches OcuDocket (`/v1/decisions/zz-test-decision__sl%2Fash`, `.../zz%2Fte%20st%20%C3%A9`, and the hostile uid with its `%2F`), and a `/` written as it is splits the path (OcuDocket's JSON not-found). A space (`%20`) and an e acute (`%C3%A9`) arrive decoded, and the decision with them answers 200. So the slash part of the DW-242 AC cannot hold over HTTP, and decision (f)'s stop applies: the gateway's configuration is outside this story, and an intent gap is reported to the lead. What was built meanwhile: `LinkOf` still writes the uid as UTF-8 percent-encoding with `/` as `%2F` (ShapeTest pins `zz%2Fte%20st%20%C3%A9`); the tier 2 script and `--decisions` use a subject with a space and an e acute and no slash, and print `encoded_slash_status=` (404), which they do not judge; the hostile uid is sent over HTTP without its `%2F` (a quote, a semicolon and a percent sign) and with all of it to the reads in DecisionsAreaTest.
- (r) **The router takes the uid as the web server hands it over.** `Capture.Dispatch` is given the decoded path, as the gateway gives it (`%request.URL` is decoded): an encoded `%20` in a dispatched URL is a literal `%20` in the uid.
- (s) **Rows that add up.** The interface (`items._Check.rows`) checks that the first row is the total and that its main cell equals the item's main number; it does not sum the other rows, and the fixture's rows do not sum to the total. ListsRowsTest and the `--decisions` case assert the total first, the main number equal to the money at risk (the amount of a job), the left-out row last with its note and, for a row, the option that changes it.
- (t) **Order in `--decisions`.** The install's own recompute loads the Python package in the change item's process, so after the plant (the first act after `up`) the instance is restarted once (`restart_seconds=7`), and then one session runs `LoadHeads` (its recompute writes the test plug-ins' candidates), compiles the three test catalogs (`CandidateKpiFixture.LoadCatalogs`), runs `Bridge.RecordFeatures` and lists the three candidates (`ListsCase.ListNow`: the data API's own `Update` writes a character above ASCII as `%E9`, which the product does not find).
- (u) **Select mode.** ODBC mode (`%New(1)`) as `Lots.InventoryRows`: `ListsReaderTest` found no difference beyond `_same_cell`, so the mode and `ResultRows` stay as they are.
- (v) **The bridge callback, measured first.** Python's `iris.cls("OcuDocket.Flow.Lists").TableRows(table)` runs in the same process as the bridge call that started it: `ocudocket_io.tables:lists_rows("SC_Data.SalesOrderLine")` (7,161 rows, the largest table) returned in 0.28 s on a stack, its first call included. The design of U-109 works as ruled.
- (w) **Seams of the shared reads.** `Shape.Failure` and `Shape.TextOf` are public (Lists answers its refusals with them), and `CandidateWriter.DeclarationOf` is public (`Records` and `Lists` both resolve a head object's declaration through it); `ci/signature.py` pins them with the other new public methods as the seam `lists`.
- (x) **Test helpers.** `OcuDocket.Test.Api.ListsCase` is the shared base of DecisionsAreaTest, StripAreaTest and ListsRowsTest (fixtures, the record writers, `Seed` for the HTTP checks); `CandidateKpiFixture.LoadCatalogs`/`UnloadCatalogs` compile the three test catalogs with no issue KPI, and `RecordItem` takes `listedAt` and `cause` so a record is created listed. A test never states the figures of `expected/` (`test_reference_figures`): the money at risk is read from the fixture's item.
- Measured (this machine): `decisions_first_seconds=0.059`, `strip_first_seconds=0.015`, five reads of each 0.014 to 0.019 s; `rows_seconds=0.26`; `decision_list_visible_ms=119`; `--decisions` `decisions_seconds=105` (144 on its first run and 110 on the last, about 60 of them the stack's `up`), whence install-probes' `timeout-minutes` 109 + 5 (twice 105 s is 3.5 minutes, rounded up to 5) = 114, with the pins in `ci/tests/package-files.test.sh` in step.

**Rule 2 (extend, don't copy):**
- `LinkOf`/`WeeksOf` are extended.
- `CandidateWriter.Records` wraps `Held`.
- `Recompute.Arguments` is extracted from `Apply` and shared with the rows call.
- `Lists.ResultRows` is `Lots.InventoryRows`'s loop, moved; Lots calls it.
- `plugins.candidate` shares `detect`'s checks.
- `tables.read` and `recompute._readings` gain a `table_rows` source; `_rows`, `_statement` and the name checks are shared. `recompute.rows` reuses `scan`, `manifest.load` and `items.rows`.
- `agreement.lists_differences` reuses `_same_cell`.
- The areas follow `Api.Log`.
- The tests follow `LogAreaTest`, `ShapeTest`, `ReadersTest`, `log.test.sh`, `humidity-task.test.sh`, and `rules.sh`/`screen.sh`/`next-expiring.spec.ts`.
- `Flow.Lists` is a new class because selection, grouping and ordering are not shaping. It keeps Shape's one-record contract and serves the MCP server later (AD-21).

**Integration ACs:** Epic 11's screens are the consumer, tested on a real stack (`--decisions`). The tier 2 HTTP script is the API consumer. The rows call is the consumer of `Lists.TableRows`, tested in a real process (ListsRowsTest, `--decisions`).

**Consumed-by:**
- 10.5: the Approve route in `Api/Decisions`, and `Lists.Decision` for its open and listed checks.
- 10.6: the Confirm route in `Api/Strip`.
- 10.7: the whole loop.
- Epic 17: the log views, next to the decision list.
- Epics 12-15: kinds and jobs served with no API change.
- The second dataset: a new manifest table adds its literal in `Lists.TableRows` (ListsSqlTest fails until it does).
- The MCP server (AD-25): the same `Flow.Lists`.
- 19.3: the end-to-end run.

**Consumes:**
- `Flow.Shape`, `CandidateWriter.Held`, `DecisionLog.Settled`, `Rules.Bridge`, `Recompute.Readings`, `engine/deadlines.groups`, `items.rows`, `plugins`, `tables`, `manifest`, `agreement._same_cell`, `Config.Demo`/`PluginFeatures`, `AfterInstall.HeadObjects`.
- The fixtures `CandidateKpiFixture`, `IssueKpiFixture`, `ShapeTest`, `DecisionLogTest`, `BridgeTest.Worker`.
- Epic 11's web build. The integration ACs run against a real stack.

**Ledger inbox:**
- DW-242 is addressed: the matrix row, the ShapeTest encoding test, `Dispatch` in DecisionsAreaTest, the HTTP checks in `decisions.test.sh` and `--decisions`, and decision (f).
- The U-102 `hideLabel` bullet is addressed by the `LinkOf`/`WeeksOf` task and its AC.

**Platform leads applied:**
- No GROUP BY, no TIMESTAMP DDL, no KPI call.
- No `GetKpiValue`.
- Epic 3 retrospective A-11 does not apply (reads only); "a read changes nothing" is pinned.
- A step 1 recompute reads the readings object: `decisions.test.sh` and `ListsReaderTest` reach step 1's state through `LoadHeads` (the installer's declarations) before relying on it.
- DW-121: an install-tier case is added, so install-probes' timeout is raised.

**Footprint:**
- In: `Api/Decisions*`, `Api/Strip` (named by the story), `Flow/Lists`, `Flow/Shape`, `Flow/CandidateWriter`, `Flow/Recompute` (Epic 10's since the Epic 7 merge), `Test/**`, `python/ocudocket/plugins.py`, `ci/` checks, `docs/readme/`.
- Extensions to report:
  - `src/OcuDocket/Text/Decisions.cls`, `src/OcuDocket/Api/Lots.cls` (`InventoryRows` calls `Lists.ResultRows`);
  - `python/ocudocket_io/tables.py`, `recompute.py`, `agreement.py`; `python/tests/test_recompute_rows.py`, `python/tests/test_lots_source.py` (ruled U-109);
  - `web/browser/decisions-api.spec.ts` (not contended; Epic 11 has merged);
  - `.github/workflows/ci.yml`;
  - any generated catalog file under `web/src/generated/` that the generators' check requires.
- Not touched: every contended path.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The `decisions` and `strip` areas are served over the new read class `Flow.Lists` (Epic 11's screens read them on a throwaway stack). The rows read runs 18 literal statements in `Lists.TableRows` (U-109). Under U-114 the slash case of DW-242 is measured and recorded (addendum row E-142), not required: `LinkOf` keeps `%2F`, and the HTTP checks print `encoded_slash_status` (404) unjudged. The review pass patched the teardown of `ListsCase` and `ListsReaderTest`, added the rows-refusal test for a settled or failed decision and a failed job, added four mutation lines, and corrected the change log's E-142 length.

**Files changed (by area).**
- `src/OcuDocket/Api/Decisions.cls`, `Api/Strip.cls`: the two areas. `Flow/Lists.cls`: the read (list, one decision, strip, rows, `TableRows`). `Flow/Shape.cls`: `hideLabel`, UTF-8 percent-encoded rows link, `Failure` and `TextOf` public. `Flow/Recompute.cls`, `Flow/CandidateWriter.cls`, `Api/Lots.cls`, `Text/Decisions.cls`: arguments, shared row reading, texts.
- `python/ocudocket/plugins.py`, `python/ocudocket_io/{agreement,recompute,tables}.py`: rows for one named plug-in, table reader by name, agreement check of the two readers. Tests: `python/tests/test_recompute_rows.py`, `test_lots_source.py` (allow list `Flow/Lists.cls`: 18).
- Tests: `Test/Api/{DecisionsAreaTest,StripAreaTest,ListsCase}.cls`, `Test/Flow/{ListsRowsTest,ListsReaderTest,ShapeTest}.cls`, `Test/Product/CandidateKpiFixture.cls`, `ci/tier2/decisions.test.sh`, `ci/install-tier/decisions.sh` (`--decisions`), `web/browser/decisions-api.spec.ts`.
- `ci/install-tier.sh`, `ci/seams.txt`, `ci/signature.py`, `ci/tests/{install-tier-cli,package-files,signature}.test.sh`, `.github/workflows/ci.yml` (install-probes `timeout-minutes` 114), `docs/readme/35-decisions.md`, the addendum row E-142, and this spec.
- Footprint extensions: `python/ocudocket/**`, `python/ocudocket_io/**` (not contended), `ci/`, `docs/readme/`, `src/OcuDocket/Text/`, `Api/Lots.cls` (reads only), `web/browser/` (a new spec; no contended web path edited).

**Review.** 27 findings from four layers: patches applied 5 (one medium, four low), 1 deferred (medium, unverified: an empty-string cell read as JSON null), 2 false, 19 rejected as low or accepted residual (reasons in the Review Triage Log).

**Verification performed (all green).** The static checks and `ci/layers|signature|clock|catalogs|steps|contract` checks; the Python unit tests (844); on a throwaway stack the ten test classes (ShapeTest, DecisionsAreaTest, StripAreaTest, ListsRowsTest, ListsReaderTest, ReadersTest, LotsTest, StepOneAreasTest, LogAreaTest, StatusTest) and the tier 2 scripts `decisions`, `step-one`, `status`, `lots`; `ci/install-tier.sh --decisions` (rc 0, `decisions_seconds=150`, `rows_seconds=0.33`); once after the last patch: `--screen` (245 s), `ci/tier.sh 2` (81 classes, 711 methods, 13 scripts, 826 s), and every `ci/tests/*.test.sh` (no red). Times: `decisions_first_seconds=0.079`, `strip_first_seconds=0.018`, five reads of each at 0.018 to 0.021 s. Four mutations were observed red and restored (lines under Verification). The slot-B compile-only step was not repeated: the stack compiles every class, and the first pass reported slot B's loader refusing the Storage of `Recompute` and `Reconcile`.

**Residual risks.** A uid holding `/` cannot be reached over HTTP (E-142; the lead ledgers it as `wontfix-accepted`). The fixture's rows do not add up to the total (a first-pass note; the rows tests assert the total first and the left-out row last). The deferred medium above. The install-probes timeout of 114 minutes stays: the case took 150 s here against the 210 s it was sized for.

Follow-up review recommended: false (no high patched; one medium patched).

## Verification

Plan and first implement pass (restored by code review from f421cbbc; lost in 2b374727, together with the lines the re-dispatched implement pass added):

**Setup:**
- Every call exports `TMPDIR` as the session scratchpad.
- Destructive checks run only on stack `s104` (or the case's own stack), never on slot B.
- Fresh tree: `idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-104; bash ci/release-tree.sh --ref "$t" "$D"`.
- Class call (C is the class): `printf '%s\n' 'Set ^UnitTestRoot="/tmp/ocd-unit"' 'Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")' 'Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","C","/nodelete")' Halt | bash ci/stack.sh session --name s104 SC > "$TMPDIR/C.log" 2>&1`.

**Commands:**
- (loop) `python3 -I ci/layers.py check && python3 -I ci/signature.py check && python3 -I ci/clock.py check && python3 -I ci/catalogs.py check && python3 -I ci/steps.py check && python3 -I ci/contract.py check && bash ci/static-checks.sh`. Expected: PASS, exit 0.
- (loop) `bash ci/tests/python-unit.test.sh > "$TMPDIR/py.log" 2>&1; echo rc=$?`. Expected: rc=0, with `test_recompute_rows`, `test_lots_source` (`ListsSqlTest`, `ConstantSqlTest`, `ExecDirectNoPrivAllowListTest`), `test_recompute` and `test_agreement` included.
- (loop) Slot B, compile only:
  - `iris_server_info` (`ocudocket-slot-b`): IRIS 2026.1, web 52861.
  - `iris_doc_load` and `iris_doc_compile` (namespace `SC`) of each new or changed class. Expected: each compiles clean.
- (loop) `bash ci/stack.sh up --name s104 --from "$D" > "$TMPDIR/s104.log" 2>&1; echo rc=$?`. Expected: rc=0; note `url=`.
- (loop) On `s104`, one class per call: `OcuDocket.Test.Flow.ShapeTest`, `OcuDocket.Test.Api.DecisionsAreaTest`, `OcuDocket.Test.Api.StripAreaTest`, `OcuDocket.Test.Flow.ListsRowsTest`, `OcuDocket.Test.Flow.ListsReaderTest`, `OcuDocket.Test.Rules.ReadersTest`, `OcuDocket.Test.Api.LotsTest`, `OcuDocket.Test.Api.StepOneAreasTest`, `OcuDocket.Test.Api.LogAreaTest`, `OcuDocket.Test.Api.StatusTest`. Expected: all pass; each count equals its `Test` methods.
- (loop) `OCD_TIER_STACK=s104 OCD_TIER_URL=<url> OCD_TIER_ROOT="$D" bash ci/tier2/decisions.test.sh > "$TMPDIR/dec.log" 2>&1; echo rc=$?`, then the same, one per call, for `ci/tier2/step-one.test.sh`, `ci/tier2/status.test.sh` and `ci/tier2/lots.test.sh`. Expected: rc=0; record `decisions_first_seconds`, `strip_first_seconds` and the 5 read times.
- (loop) `bash ci/stack.sh down --name s104`. Expected: gone from `ci/stack.sh ls`.
- (loop) `bash ci/install-tier.sh --tree "$D" --decisions > "$TMPDIR/it-dec.log" 2>&1; echo rc=$?`. It may move to the background; wait for its completion. Expected: rc=0, no FAIL line; record `rows_seconds` and `decisions_seconds`.
- (loop) `bash ci/tests/install-tier-cli.test.sh && bash ci/tests/package-files.test.sh && bash ci/tests/contract-step-one.test.sh && bash ci/tests/contract-step-2a.test.sh`. Expected: rc 0.
- (once) `bash ci/install-tier.sh --tree "$D" --screen > "$TMPDIR/it-screen.log" 2>&1; echo rc=$?`. Expected: rc=0. The home view now reads the real list and strip on every stack spec. A red in `web/browser/` is in scope; a needed change under a contended web path is a HALT.
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?`. It may move to the background; wait. Expected: rc=0.
- (once) `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done`, then the same for `[n-z]*`. Expected: no RED line.

**Planned mutations (Rule 19).** Apply each on `s104` (or a copy for a script or Python file), observe red, revert, and check that `git status --short` is unchanged.

| Mutation | Red test |
| --- | --- |
| The list counts failed decisions | DecisionsAreaTest (count) |
| The list skips `deadlines.groups` (record order) | DecisionsAreaTest (order) |
| The `listedAt` filter is removed | DecisionsAreaTest (unlisted absent) |
| The feature filter is removed | DecisionsAreaTest, StripAreaTest |
| The settled decision is shaped from its record (not the copy) | DecisionsAreaTest (copy unchanged) |
| `hideLabel` is not set in `LinkOf` | ShapeTest; decisions-api.spec.ts |
| `LinkOf` without the UTF-8 step | ShapeTest (`%C3%A9`) |
| `JobOrder` sorts by uid only | StripAreaTest (order) |
| Warnings recorded before live | StripAreaTest |
| Rows drop the left-out row's note | ListsRowsTest |
| A read moves the change number (`State.Moved()` in `List`) | DecisionsAreaTest (nothing changed); decisions.test.sh (`stateVersion`) |
| `rows` runs every plug-in | test_recompute_rows |
| The `SC_Data.Carrier` branch of `TableRows` is removed | test_lots_source `ListsSqlTest` (names `SC_Data.Carrier`) |
| A Lists literal concatenates a variable (`"SELECT * FROM " _ table`) | test_lots_source `ConstantSqlTest` |
| The `Customer` and `Carrier` branches swap literals | `ListsSqlTest` (5); ListsReaderTest |
| `Lists.Decision` finds the uid with `"... WHERE uid = '" _ uid _ "'"` | DecisionsAreaTest (hostile uid answers `internal`) |
| `TableRows` drops the readings branch | `ListsSqlTest` (3); ListsReaderTest |
| The budget assertion inverted on a slowed answer (`Hang 1.5` in `Strip`) | decisions.test.sh |

**Mutations observed (Rule 19).** Each was applied, the red test observed, and the tree put back byte-identical (`git status --short`, `git diff --stat` and the files' checksums unchanged).
- mutation: the list counts failed decisions (`open` counts every shaped row) -> DecisionsAreaTest "the count is the open decisions, the failed one not counted".
- mutation: the decisions of a group are put in reverse of the engine's order -> DecisionsAreaTest "the largest money first inside Today ...".
- mutation: the `listedAt` filter is removed from `Listed` -> DecisionsAreaTest "... unlisted is not served" and StripAreaTest "... unlisted is not served".
- mutation: the feature filter is replaced by the three test kinds -> DecisionsAreaTest "the list does not hold the decision of an absent kind" and StripAreaTest "with no feature present the strip is empty".
- mutation: a settled decision is shaped from its record -> DecisionsAreaTest "it is the log's copy".
- mutation: `LinkOf` leaves the `hideLabel` out -> ShapeTest "the rows link has its hideLabel between its label and its path", DecisionsAreaTest, and `--decisions` (`decisions-api.spec.ts`, "the kind has the hide key").
- mutation: `LinkOf` without the UTF-8 step -> ShapeTest "the slash is %2F, the space %20 and the e acute its two UTF-8 bytes" and DecisionsAreaTest (the odd uid's path).
- mutation: `JobOrder` sorts by uid only -> StripAreaTest "the fixed kinds in their order, then the others by uid".
- mutation: warnings ranked recorded before live -> StripAreaTest "the live warning first, then the recorded ones by uid".
- mutation: `Shape.RowsOf` drops the left-out row's note -> ListsRowsTest "the left-out row carries its note" (and the job's).
- mutation: `Api.Decisions.List` calls `State.Moved()` -> DecisionsAreaTest "the change number, the records ... are as they were", and `ci/tier2/decisions.test.sh` "the state version moved" and "the fingerprint of the records changed".
- mutation: `recompute.rows` keeps every plug-in of the groups, not the one named -> `python/tests/test_recompute_rows.py` "test_only_the_named_plug_in_runs_and_an_unknown_kind_reads_nothing".
- mutation: the `SC_Data.Carrier` branch of `TableRows` is removed -> `ListsSqlTest` (2), naming `SC_Data.Carrier`, and `ExecDirectNoPrivAllowListTest`.
- mutation: a Lists literal concatenates a variable (`"SELECT * FROM " _ table`) -> `ConstantSqlTest` and `ListsSqlTest` (1).
- mutation: the `Carrier` branch runs the `Customer` literal -> `ListsReaderTest` ("no difference": `SC_Data.Carrier` has 10 rows, not 3) and `ListsSqlTest` (2), (4) and (5).
- mutation: `Lists.Decision` reads the uid with `"... WHERE uid = '" _ uid _ "'"` -> DecisionsAreaTest "/v1/decisions/zz-test-decision__a'b;c%d answers not-found, not internal".
- mutation: `TableRows` drops the readings branch -> `ListsSqlTest` (3) and (4), and `ExecDirectNoPrivAllowListTest`.
- mutation: `Hang 1.5` in `Lists.Strip` -> `ci/tier2/decisions.test.sh` "a read of /v1/strip took more than 1.0 second".

**Shared surfaces:**
- The area prefixes and the status features (now with `decisions`, `strip`): `StepOneAreasTest`, `LogAreaTest`, `StatusTest`, `step-one.test.sh`, `contract-step-one.test.sh`, `status.test.sh`, and the web stack specs.
- The home view on every stack spec (the real list and strip now load).
- `python/tests/test_lots_source.py` `ALLOWED` (`Flow/Lists.cls`: 18).
- `Recompute.Apply`'s arguments (now from `Arguments`): every recompute test.
- `Lots.InventoryRows` (now through `Lists.ResultRows`): `LotsTest`, `lots.test.sh`.
- `ci/seams.txt`.
- The catalog dump (`ci/catalogs.py dump`) and any generated screen strings.
- The recorded plug-in features (tests save and restore them).
- The install record (`^OcuDocket.Config`) changed by `LoadHeads` (saved and put back).
- `OcuCandidate` and `OcuHumidPeriod` `zz-test-` records.
- `CandidateKpiFixture.Plant`'s plug-in sources.
- The install-tier case list, CI job steps, `modes` and the install-probes timeout and its pins.
- The README part order.

Every test added or changed passes on a fresh environment, in either order.

QA stage (2026-12-06; throwaway stack `q104` from `ci/stack.sh`, taken down; one mutation per acceptance criterion, each applied to a copy loaded into the stack or to the tree and then restored with git, tree byte-identical after):

- (QA) `src/OcuDocket/Test/Flow/ListsRowsTest.cls`: new `TestAnUnlistedWithdrawnOrAbsentKindDecisionAndARecordOfTheOtherGroupHaveNoRowsWhileThePlugInStillReturnsTheirSubject` (the rows refusals that the plug-in cannot hide: unlisted, withdrawn, a kind whose feature is absent, a job uid under `kinds`, a decision uid under `jobs`).
- mutation (AC list): the count also counts a failed decision (`Lists.DecisionList`, `If shown.state = "open"` removed) → `DecisionsAreaTest` `TestTheListHoldsTheOpenAndFailedDecisions...` and `TestWithNoOpenDecision...` red.
- mutation (AC one decision): the settled branch of `Lists.Decision` switched off (the record is served, not the log's copy) → `DecisionsAreaTest.TestASettledDecisionIsTheLogsCopyAsStoredWhateverBecomesOfTheRecord` red.
- mutation (AC rows): `Lists.Listed` no longer skips an unlisted record (`listedAt` check removed) → `ListsRowsTest.TestAnUnlistedWithdrawnOrAbsentKind...` (QA) red. A second probe, `Lists.Find` ignoring the group → the new test and `...AnotherGroupAndAnUnknownUidAreNotFound` red.
- mutation (AC U-109 source): the literal of `SC_Data.Carrier` in `Lists.TableRows` given an `ORDER BY 1` → `python/tests/test_lots_source.py` `ListsSqlTest` (literal equals `tables._statement`; allow-list count) red.
- mutation (AC hostile uid): an unknown decision answers `internal` instead of `not-found` (`Lists.Decision`) → `DecisionsAreaTest.TestAHostileUidIsNotFoundOnEveryUidRouteAndAQueryValueChangesNothing`, `TestWhatIsNotServedIsNotFound` and `TestAKindWhoseFeatureIsAbsent...` red.
- mutation (AC strip order): `Lists.JobOrder` ranks no kind as fixed (`rank = 0`) → `StripAreaTest.TestTheJobOrderPutsTheFixedKindsFirstThenTheOthersByUid` red.
- mutation (AC budget): `Lists.Strip` starts with `Hang 1.2` → `ci/tier2/decisions.test.sh` red ("a read of /v1/strip took more than 1.0 second", `strip_read_seconds` 1.22 to 1.24).
- mutation (AC hideLabel): `Shape.LinkOf` never sets `hideLabel` (`If 0`) → `ShapeTest.TestTheRowsLinkAndTheWeekTableServeTheirHideWordsAfterTheLabelWhenTheCatalogHasThem` red.
- mutation (AC DW-242 encoding): `Shape.LinkOf` writes the uid without the UTF-8 step → `ShapeTest.TestTheRowsLinkWritesAUidAboveAsciiAsUtf8PercentEncoding` red. (The slash is measured and recorded under U-114, not required.)
- mutation (AC integration): the same `hideLabel` removal in a release-tree copy under `ci/install-tier.sh --tree <copy> --decisions --down` → `web/browser/decisions-api.spec.ts` "a row opens its decision with the served title and options, and its rows open with the served hide words" red (the case exited 1; `decisions_seconds=104`).
- mutation (AC README): the `api-strip` command of `docs/readme/35-decisions.md` pointed at `/v1/strip/x` → `ci/tier2/decisions.test.sh` "the README command api-strip does not answer its contract shape" red.
- mutation (tier 1, rows for one plug-in): `recompute.rows` keeps every plug-in of the groups, not the one named → `python/tests/test_recompute_rows.py` `test_only_the_named_plug_in_runs_and_an_unknown_kind_reads_nothing` and `test_a_plug_in_of_the_warnings_group_has_no_rows` red.

Code review (2026-12-06; own stack `cr104` from `ci/stack.sh`, reloaded with the review's patches and taken down; the `--decisions` case on its own stack; each mutation applied to a copy, never to the tree, which `git status --short` shows unchanged):

- mutation (DW-401, tier 1): `tables.lists_rows` returns the JSON rows as read (a NULL stays None) → `python/tests/test_recompute_rows.py` `ListsCellsTest.test_lists_rows_gives_a_null_as_the_empty_text_of_the_sql_reader_and_reads_the_stream_in_chunks` red.
- mutation (DW-401, the agreement): `agreement._same_rows` without its None check → `ListsCellsTest.test_the_agreement_of_the_two_readers_tells_a_null_from_the_empty_text` red.
- mutation (AC U-109, run-time half): on `cr104`, `tables.lists_rows` replaced in-process by the unmapped reader, then `agreement.lists_differences` → 991 differences ("SC_Data.Carrier row 1 primaryContact: the SQL reader gives '' and the lists reader None"), so `ListsReaderTest` "no difference" is red; with the patch, 0.
- mutation (rows internal): `Lists.Rows` answers a bridge failure `not-found` (line 211), loaded into `cr104` → `ListsRowsTest.TestAPlugInThatBreaksItsInterfaceMakesTheRowsInternalNotNotFound` red ("coded error: not-found"); the original class loaded back.
- Re-run green on `cr104` after the patches: ListsRowsTest (6 of 6), DecisionsAreaTest (14 of 14), StripAreaTest (5 of 5), ListsReaderTest (1 of 1), `ci/tier2/decisions.test.sh` (34 PASS, `decisions_first_seconds=0.055`, `strip_first_seconds=0.018`, five reads of each 0.014 to 0.017 s); `ci/install-tier.sh --tree <release tree of the patched tree> --decisions` rc 0 (`rows_seconds=0.26`, `decision_list_visible_ms=113`, `decisions_seconds=131`); `bash ci/tests/python-unit.test.sh` (846); the `ci/` checks, `ci/static-checks.sh` and `ci/tests/signature.test.sh`.
