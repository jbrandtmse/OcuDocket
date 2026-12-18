---
title: 'Story 4.1: Serve KPI tiles and task-check marks from the product''s KPI framework'
type: 'feature'
created: '2026-12-03'
status: 'done'
baseline_revision: '71cb69b208130fd4dcf13f628ed08d975179687d'
baseline_commit: '71cb69b208130fd4dcf13f628ed08d975179687d'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/../.coordination/platform-leads.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** The step 1 calls `GET /v1/kpis` and `GET /v1/kpis/task-checks` answer `not-built`, and a KPI declaration stops the install. Task lanes (Epics 5 to 8) cannot add a KPI tile or a task check without writing their own route, reader or comparison.

**Approach:** Make `OcuDocket.Ops.KpiDeclaration` create a raw KPI definition through the product's documented KPI definition call. Add the one KPI reader in `OcuDocket.Product`, which returns raw values for the install's as-of date and handles the product's zero-denominator 500. Make the `Kpi` area serve every loaded KPI declaration, and its task checks, from declarations, catalogs and `expected/` files alone. Add the one mark class that the `Kpi`, `Lots` and `Humidity` areas call. The mark cases are tested at tier 1 as a pure function of the rules core.

## Boundaries & Constraints

**Always:**
- Every KPI definition is `valueType: raw`, named `Ocu<Name>` (letters only), over a cube in `OcuDocket.BI`.
- A share is worked by OcuDocket from two raw values and formatted to one decimal by `OcuDocket.Text.Formatter`. The product's rounded percentage is never read or served.
- A KPI read serves the install's as-of date only.
- KPI read path (orchestrator ruling U-54, option E; spine Conventions "KPI read path"): the Kpi area sends a synchronous read request to a read-only production item that runs as `_Ensemble`; that item calls the one reader `OcuDocket.Product.Kpis`, which uses only the product's documented KPI REST calls, and replies. No new store, no new privilege, no edit under `Flow/**` or `Store/**`. The implement stage MUST measure it with a real HTTP `GET /v1/kpis` as `sam` on a throwaway stack; if that measurement fails, the story stops and reports (`blocked`, intent gap) and does NOT fall back to storing values or an in-process product call.
- Shares (orchestrator ruling U-54; spine Conventions "Shares from raw KPIs"): AD-4's "the KPI's two raw values" means two raw KPIs, one for the count and one for the total (or one raw KPI expanded over a dimension). No KPI is defined as a percentage; the product's rounded percentage is never served; a share's KPI declaration names its total's KPI.
- `/v1/kpis` and `/v1/kpis/task-checks` answer exactly `contract/kpis.json` as it stands, in the envelope (`Area.Reply`). Errors go only through `ErrorWriter`.
- Product calls (`/api/SC/`, `##class(SC.`) only in `OcuDocket.Product` (`ci/layers.py`).
- A KPI listing is never called.
- Every sentence and figure comes from a catalog class and the formatter.
- A task check compares only on dataset `supplied` at as-of `2026-12-11` (`Config.#DefaultDataset`, `#DefaultAsOf`). On other data it sets `compared: false`, gives the one `notCompared` line, and gives rows without `expected` or `mark`.
- The "action applied since the saved copy" fact is `OcuDocket.Store.State.ActionApplied()`, read only.

**Never:**
- No edit to `contract/**`, `src/OcuDocket/Api/Lots*`, `Flow/**`, `Store/**`, `python/ocudocket/engine/**` or any other contended path.
- No real KPI, cube or `expected/` figure; Epics 5, 7 and 8 own those.
- No screen work; that is Stories 4.2 and 4.3.
- No `ci/seams.txt` edit: the pinned `KpiDeclaration` and `Kpi` lines stay as they are.
- No committed test-only plug-in. The test KPI, cube, declaration and catalog are compiled at test time by `ClassFixture` and removed afterwards.
- No expected figure stated in a test, catalog or source file.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| KPI list | Step 1 on; the test KPI declaration and cube loaded and built | 200 envelope. `data` holds one `Kpi` per loaded declaration in grid order: `figure {text, value}` equal to the cube's value, `units`, the optional `setting` and `rows`, and `definition {counted, against, leftOut}` | none |
| No KPI declared | Step 1 on, no KPI declaration loaded | 200, `data: []` | none |
| Zero denominator | A share whose total is 0 (the product answers 500) | The reader returns a "no value" result. The area serves the share's figure from a catalog "no value" text and never answers 500 | handled in the reader |
| Matches | supplied / 2026-12-11; figure value numerically or textually equal to the expected one | `mark: "matches"` | none |
| Changed | supplied / 2026-12-11; differs; `ActionApplied()` = 1 | `mark: "changed"` | none |
| Differs | supplied / 2026-12-11; differs; `ActionApplied()` = 0 | `mark: "differs"` | none |
| Other data | any other dataset or as-of date | `compared: false`, `notCompared` = the catalog line, rows without `expected` or `mark` | none |
| No expected file | supplied default, the owner's file missing | The row compares against nothing: `mark: "differs"` (the README answer is absent) | none |
| Task match | Rows of one task | The task matches when no row is `differs` | none |

</intent-contract>

## Code Map

**Declarations and the production (extend):**
- `src/OcuDocket/Ops/KpiDeclaration.cls` -- The KPI type base, rank 6. `Apply` refuses today (`RefusalMessage`). `ci/seams.txt:29-32` pins the class line, `Rank`, `TypeName` and the `Apply` signature, not the body.
- `src/OcuDocket/Ops/CubeDeclaration.cls` -- The sibling to follow: `Apply` only delegates to `Product` (AD-1 (c)).
- `src/OcuDocket/Ops/ProductionItemDeclaration.cls` -- Type base, rank 4: `ItemName`, `ItemClass`, `PoolSize`, `Enabled`, XData `Settings`. `Apply` calls `Product.Production.EnsureItem`.
- `src/OcuDocket/Ops/GateItem.cls`, `ChangesItem.cls` -- The two existing items, both `Step "0"`. Gate: an adapterless service, pool 0, enabled. Changes: pool 1, declared disabled and started by `AfterInstall` after IPM's transaction (spec 1.17, "Item enabled late").
- `src/OcuDocket/Flow/Gate.cls` -- READ ONLY (contended). The precedent: `Send` → `Dispatch` → `Production.CreateService(item)` → `service.ProcessInput(request, .output, .hint)` → `OnProcessInput` → `SendRequestSync(target, request, .response, timeout)`.
  - Its doc says it holds "the only senders outside the production". After this story that is no longer true. It is a Flow edit, so it is left for the Flow owner (see Design Notes).
- `src/OcuDocket/Product/Production.cls` -- `EnsureItem`, `HasItem`, `StartItem`, `IsItemRunning`, `CreateService`. `Ens.Director` is called only here.
- `src/OcuDocket/Ops/AfterInstall.cls` -- `Run` (:45-66): refusals, then `StartChanges`, then `SendInstallCommands`, then `WaitListed`. `StartChanges` (:95-115) holds the `ChangesWait` polling loop.
- Facts measured in spec 1.17:
  - `CreateBusinessService` makes no resource check. It needs a registered, enabled, adapterless item and a running production.
  - Production jobs run as `_Ensemble` (`%All`).
  - The queue, message headers and bodies are in `SC`, which the API process may write through `OcuDocket_App` (`%DB_SC:RW`).
  - The service password is in `SCSECONDARY`, which `sam` cannot read.
  - A press over HTTP as `sam` already sends synchronously through the gate (the full-name lookup): the same mechanism, measured in `--changes`.

**Product KPI REST (base `/api/SC/scbi/v1/`):**
- Definitions: `GET|POST kpi/definitions`, `GET|PUT|DELETE kpi/definitions/{name}`.
- Values: `GET kpi/values/{name}[?expandDimension=<kpiDimension name>]`. A raw answer is `{"kpiName","values":[{"label","value"}]}`, with one entry per member when expanded.
- Body: `irislib/SC/Core/Analytics/KPI/KpiDefinition.cls` (`name`, `label`, `description`, `type`, `deepseeKpiSpec`). `DeepseeKpiSpec.cls` has `cube`, `kpiMeasure`, `valueType` (raw|percentage), `kpiConditions` (its doc says "required"), `baseConditions`, `kpiDimensions`. In `KpiDimension.cls`, `name` is also the `expandDimension` parameter, and `cubeDimension` is MDX.
- `irislib/SC/Core/API/KPI/KpiApiImpl.cls` is a stub. A percentage KPI's zero denominator answers 500 (E-34). A listing (`GetKpiListing`) is never called.
- `irislib/%DeepSee/Utils.cls` -- `%CubeExists` (:3230) and `%GetCubeClass` (:3270), used to check that a declared cube is ours.
- `src/OcuDocket/Product/Client.cls:20` -- `Send(method, path, body, .reply, .httpCode)`. `httpCode` is set before a non-2xx answer becomes `internal`, so a 500 can be told apart. The doc names GET/POST/PATCH/DELETE; `%Net.HttpRequest.Send` takes PUT too.
- `src/OcuDocket/Product/DataApi.cls` -- The shape the new reader follows: `Parameter Root`, plus thin methods over `Client.Send`.

**API, text, marks:**
- `src/OcuDocket/Api/Kpi.cls` -- Prefix `kpis`, Step `1`. Both routes call `NotBuilt`.
- `src/OcuDocket/Api/Area.cls` -- `Context()` (:30), `Reply(data)` (:42). Errors are thrown as `CodedError` and written by `ErrorWriter`.
- `src/OcuDocket/Core/Context.cls` -- `Dataset`, `AsOf`, `Settings` (setting uid to text). `Config.cls`: `#DefaultAsOf` (:9) "2026-12-11", `#DefaultDataset` (:27) "supplied", `PackageFolder()` (:116).
- `src/OcuDocket/Core/Subclasses.cls:32` -- `Loaded(base)`: the loaded subclasses for the steps that are on.
- `src/OcuDocket/Ops/Figures.cls:51-56` -- The one expected read: `Bridge.Call("ocudocket_io.expected:read", [PackageFolder()_"expected/", dataset, asOf, owners], .found)` gives `[{owner, file, figures}]`. An owner with no file is left out, and an owner must match `plugins.PLUGIN_ID`.
- `src/OcuDocket/Store/State.cls:60` -- `ActionApplied()`. Read only (contended). Its global is `^OcuDocket.State("actionApplied")`.
- `src/OcuDocket/Text/Formatter.cls` -- `Share(part, whole)` gives "62.5% (5 of 8)" and refuses a whole of 0. Also `Number`, `MoneyFigure`, `Figure(text, value)`. There is no percent-only form.
- `src/OcuDocket/Text/Calls.cls` -- The catalog shape: `Prefix`, `Step`, XData `Entries`. `ci/catalogs.py` KEY needs exactly three segments, `<prefix>.<area>.<name>`, and bans the listed words.
- `src/OcuDocket/Rules/Bridge.cls:20` -- `Call(target, args, .result)`. A float must not cross it, so values cross as strings.
- `python/ocudocket/` -- The pure core (`ci/layers.py` (a)). `plain.py` and `plugins.py` sit at its top level, outside the contended `engine/`, `jobs/`, `kinds/` and `warnings/`. Tests are `python/tests/test_*.py`, run by `ci/tests/python-unit.test.sh`.

**Test precedent and tests that pin shapes this story changes:**
- `src/OcuDocket/Test/Core/ClassFixture.cls` (`Source`, `Create`, `Remove`) and `src/OcuDocket/Test/Product/CubesTest.cls:7-53`: a test cube and declaration from XData, compiled and removed. `sourceClass="SC.` is allowed only in files under `Test/Product` (`ci/layers.py` (c)). `Test/Api/Capture.cls` calls an area with its own `%request` and `%response`.
- `src/OcuDocket/Test/Api/StepOneAreasTest.cls:91-102` `TestADispatchThroughTheRouterAnswersNotBuilt` (all six paths 501).
- `src/OcuDocket/Test/Product/ServiceAccountTest.cls:13-21,101-115`: its failing probe relies on "declares a KPI".
- `src/OcuDocket/Test/Ops/InstallerTest.cls:217-249`: probes `StartChanges` for `For tries = 1:1:..#ChangesWait {`, and `Run` for the order of its parts. `AfterInstallTest.cls:184-190` covers "STEP changes already running".
- `ci/tests/contract-step-one.test.sh` (b) :103-114: "no method of its own" and "every route calling NotBuilt". Mutants at :322 and :341.
- `ci/tier2/step-one.test.sh:132-140`: with step 1 on, every path answers 501.
- `ci/install-tier/changes.sh:244-270`: "9 items, ours 2". The STEP greps in `changes.sh:235` and `default.sh:72` match only `changes|install-commands|listed`.
- Watch `src/OcuDocket/Test/Core/DeclarationTest.cls:74` (probe F, an empty `KpiDeclaration` used for ordering only): `Apply` must validate at run time, never at compile time.

## Tasks & Acceptance

**Execution:**
- `python/ocudocket/marks.py` -- Add `mark_rows(rows, compared, action_applied)`. Each row is `{"now": str, "expected": str|None}`. It returns `{"marks": [...], "task_matches": bool}`.
  - Not compared: every mark is `None`.
  - A row matches on numeric equality when both are plain decimal numbers ("52.6" = "52.60", "94" = "94.0"), else on exact text.
  - A missing expected value never matches.
  - A differing row is `changed` when `action_applied`, else `differs`.
  - `task_matches` is true when no mark is `differs`.
  - Standard library only, no `STEP`: it is not a plug-in. -- AD-1 and AD-4: one implementation, tier 1.
- `python/tests/test_marks.py` -- Cover every mark row of the matrix (Matches, Changed, Differs, Other data, No expected file, Task match), plus numeric against text equality. -- The tier 1 test the AC asks for.
- `src/OcuDocket/Text/Formatter.cls` -- Add `ShareFigure(part, whole)`, which gives `{text:"52.6%", value:"52.6"}` with the same rounding and refusals as `Share`. Add `Percent(value)`, which gives "52.6%" from a one-decimal string. -- A share's figure and an expected share, formatted in the one place (AD-15).
- `src/OcuDocket/Text/Checks.cls` (new; prefix `checks`, Step `1`) -- `checks.task.other-data`: "The README's answers are for the supplied dataset as of {date}. This screen is on other data, so nothing is compared." (UX-DR95). -- Text for the mark class, which three areas share.
- `src/OcuDocket/Text/Kpis.cls` (new; prefix `kpis`, Step `1`) -- `kpis.share.no-value`: "No share: the total is 0." -- The intent's catalog "no value" text (a veto item, see Design Notes).
- `src/OcuDocket/Product/Client.cls` -- Correct the doc of `Send` to name PUT. No behavior change.
- `src/OcuDocket/Product/Kpis.cls` (new; `Root` "scbi/v1/") -- The one KPI reader and definition writer.
  - `Define(definition)`: refuses unless `deepseeKpiSpec.valueType` is "raw" and the name matches `^Ocu[A-Za-z]+$`. Then GET; POST on `not-found`; PUT otherwise.
  - `Remove(name)`: DELETE. A missing name is OK.
  - `Read(reads, .values)`: `reads` is `[{name, dimension}]`, and `values` is `{"<name>|<dimension>": [{label, value}]}`, the values as canonical numeric strings.
  - A 500 on a values call gives `{"noValue": true}` for that read. Any other failure is the error status.
  - It never calls a listing.
- `src/OcuDocket/Product/KpiReadRequest.cls` (`Ens.Request`, `Reads` as JSON text) and `KpiReadReply.cls` (`Ens.Response`, `Values` as JSON text) -- The hop's messages, with `%String(MAXLEN="")` properties.
- `src/OcuDocket/Product/KpiReader.cls` (`Ens.BusinessOperation`, no adapter, MessageMap to `Read`) -- Runs as `_Ensemble`. It calls `Kpis.Read` and replies. It writes nothing.
- `src/OcuDocket/Product/KpiGate.cls` (`Ens.BusinessService`, no adapter) -- `Read(reads, .values, timeout=30)`: `Production.CreateService` on the gate item, then `ProcessInput`. `OnProcessInput` sends `SendRequestSync` to the reader item. No reply in time, or the item missing, is an error status. A copy of `Flow.Gate`'s shape: reason in Design Notes.
- `src/OcuDocket/Ops/KpiGateItem.cls` (new; "OcuDocket Kpi Gate", class `Product.KpiGate`, pool 0, enabled, Step `"0"`) and `src/OcuDocket/Ops/KpiReaderItem.cls` (new; "OcuDocket Kpi Reader", class `Product.KpiReader`, pool 2, `Enabled` 0, Step `"0"`) -- Declared like `GateItem` and `ChangesItem`.
- `src/OcuDocket/Ops/AfterInstall.cls` -- Move `StartChanges`'s polling loop into one private helper `StartItem(itemName, label, .report)` that both use. Add `StartKpiReader(.report)`, which reports "STEP kpi-reader started" or "STEP kpi-reader already running", and call it in `Run` right after `StartChanges`. -- Nothing starts inside IPM's transaction (AD-17, spec 1.17).
- `src/OcuDocket/Ops/KpiDeclaration.cls` -- Replace the refusal. Keep `Rank`, `TypeName` and the `Apply` signature.
  - Parameters:
    - `KpiName`, `CubeName`, `Measure` (default "%COUNT"), `Conditions` (MDX filter list, separated by `;`).
    - `DimensionName` and `DimensionLevel` (optional, used together).
    - `TotalKpiName` and `TotalConditions` (a share: the total's raw KPI, same cube and measure).
    - `Format` (`count`, `number` or `money`; a share ignores it).
    - `CatalogKeys` (`<prefix>.<area>`; keys `.name`, `.units`, optional `.line`, `.counted`, `.against`, `.left-out`).
    - `GridPlace`, `Task` (optional), `ExpectedOwner`, `ExpectedFigure` (default `KpiName`).
  - `Apply`: refuses (naming the class) a name outside `^Ocu[A-Za-z]+$` and a cube whose class is not in `OcuDocket.BI` (`%GetCubeClass`). Then it calls `Kpis.Define` for the KPI, and for its total when there is one, both `raw`, the dimension on both.
  - `Reads()`: `[{name, dimension}]`, each KPI unexpanded, and expanded too when it has a dimension.
  - `Answer(values, context)`: builds the contract's `Kpi`:
    - `id` = `KpiName`.
    - The figure through `Formatter`: a share is `ShareFigure(count, total)`. A total of 0, or `noValue`, gives `{text: kpis.share.no-value, value: ""}`.
    - `units` from the catalog.
    - `setting` = `.line` rendered with the context's settings, only when the catalog has `.line`.
    - `rows`, one per member, when there is a dimension. With a total, each row carries `counts` (`TwoCounts`).
    - `definition` from the catalog.
  - `CheckRows(values, context)`: `[{checked, now, expectedKey}]`, a dimension row keyed `<ExpectedFigure>.<member label>`.
  - `ExpectedFigureOf(raw)`: formats an expected value like `now`.
  - A subclass may override `Reads`, `Answer` or `CheckRows` (AD-2: adds a file).
- `src/OcuDocket/Api/Marks.cls` (new) -- The one mark class, for `Kpi` now and `Lots` and `Humidity` later.
  - `Check(task, rows, context) As %DynamicObject`:
    - `compared` = (`context.Dataset` = `#DefaultDataset`) and (`context.AsOf` = `#DefaultAsOf`).
    - When compared, reads `ActionApplied()` and calls `ocudocket.marks:mark_rows` through `Bridge`.
    - Returns a `TaskCheck`. When not compared, it carries `notCompared` rendered with `Formatter.Date(#DefaultAsOf)`, and its rows have no `expected` or `mark`.
  - `Expected(owners, context)`: the owners' figures, through the same `expected:read` call as `Ops.Figures`.
- `src/OcuDocket/Api/Kpi.cls` -- Map `/` to `List` and `/task-checks` to `TaskChecks`.
  - Both take every loaded `KpiDeclaration` (`Subclasses.Loaded`), ordered by `GridPlace`, then class name.
  - They gather every `Reads()` into ONE `KpiGate.Read` call. A failure of that call throws `CodedError("internal")`.
  - `List` maps to `Answer`.
  - `TaskChecks` groups by `Task` in ascending order, builds rows from `CheckRows`, and fills `expected` from `Marks.Expected` (only when compared), formatted with `ExpectedFigureOf`. It marks the rows through `Marks.Check`.
  - A Kpi area that reads nothing (no declaration) sends nothing and answers `data: []`.
- `src/OcuDocket/Test/Product/KpiFixture.cls` (new helper, not a test) -- Holds the XData of:
  - a test cube `OcuDocket.BI.ZzKpiCube` (cube `OcuZzKpi`) over `SC.Data.ProductInventory`, with a dimension;
  - three test declarations (`Step "1"`): a count with a dimension, a share whose total matches rows, and a share whose total matches none;
  - a test catalog (prefix `zzkpi`).
  - `Load()` compiles them with `ClassFixture`, applies the declarations, builds the cube (`Cubes.Build`) and writes `expected/supplied/2026-12-11/zz-kpi.json` from MDX answers. One value is changed so that a row differs.
  - `Unload()` removes the file, the KPI definitions (`Kpis.Remove`) and the classes.
  - `MdxValue(...)` returns a cube value. -- One fixture for the tests and the HTTP script (CubesTest pattern). No figure is written in source.
- `src/OcuDocket/Test/Product/KpisTest.cls` (new, tier 2) -- After `Load`:
  - each definition exists, is `raw` and named as declared;
  - a second `Apply` leaves the definitions equal;
  - `Read` equals `MdxValue`, unexpanded and per member;
  - the zero-total share gives the no-value figure, not an error;
  - a non-raw definition and a bad name are refused;
  - `KpiGate.Read` from the test process gives the same values as `Kpis.Read`.
  - `Unload` runs in `OnAfterAllTests`.
- `src/OcuDocket/Test/Api/KpiAreaTest.cls` (new, tier 2; steps "0 1", put back after) -- Through `Capture`:
  - with no fixture, `/v1/kpis` and `/task-checks` give `data: []`;
  - after `Load`, the list is in grid order, each `Kpi` valid against the contract's fields, the figure equal to `MdxValue`, and the share's `rows[].counts` correct;
  - the task check gives `matches` and `differs`, then `changed` with `^OcuDocket.State("actionApplied")` set (and put back as it was);
  - `Marks.Check` with a context of dataset `other` gives `compared: false`, the catalog line, and no `expected` or `mark`.
- `ci/tier2/kpis.test.sh` (new, tier 2 script) -- On the tier stack:
  - set steps "0 1", then `KpiFixture.Load()` in a session;
  - `curl -u sam:ocudocket` `/v1/kpis` and `/v1/kpis/task-checks`: 200, each valid (`ci/contract.py validate`), the test figure equal to the session's `MdxValue`;
  - the `OcuDocket Kpi Reader` job's user is `_Ensemble` (via `%SYS.ProcessQuery`);
  - `Unload` and the steps put back on exit.
  - It prints `kpis_fails=<n>`. -- The real HTTP-as-`sam` measurement U-54 requires.
- Update the shape pins, keeping each test's own intent:
  - `StepOneAreasTest`: kpis paths answer 200 enveloped, the other four 501.
  - `ServiceAccountTest`: the probe becomes a KPI declaration with a bad name; assert its refusal text.
  - `InstallerTest`: probe the loop in the helper; `StartKpiReader` after `StartChanges` in `Run`.
  - `ci/tests/contract-step-one.test.sh`: Kpi may have methods and calls `List`/`TaskChecks`; Lots and Humidity keep the `NotBuilt` pins; header and mutants follow.
  - `ci/tier2/step-one.test.sh`: kpis answer 200 and validate against `200`.
  - `ci/install-tier/changes.sh`: 11 items, ours 4, the reader with 2 jobs.

**Acceptance Criteria:**
- Given a test KPI declaration, when its `Apply` runs (the installer's rank 6), then a raw KPI definition named `Ocu<Name>` (and its total's, for a share) exists in the product, a second run leaves it equal, a declaration with a bad name or a non-BI cube is refused naming its class, and no definition is `percentage`.
- Given step 1 on and the test KPIs loaded and built on a throwaway stack, when `GET /ocudocket/api/v1/kpis` and `/v1/kpis/task-checks` are called over HTTP as `sam` (`ci/tier2/kpis.test.sh`), then both answer 200 and validate against `contract/kpis.json`, the test figure equals the cube's MDX value, and the reader item's job runs as `_Ensemble`. If this cannot be made to pass, the implement stage HALTs `blocked` with an intent gap naming AD-4/AD-8 and U-54, and does NOT fall back to stored values, an in-process product call or a privilege grant.
- Given the tree, when it is searched, then only `src/OcuDocket/Product/Kpis.cls` contains `kpi/values` or `kpi/definitions`, no source contains a listing call, and only `Api/Marks.cls` (and `ocudocket/marks.py`) works a mark.
- Given a task KPI declaration and its expected owner's file, when `/v1/kpis/task-checks` is called, then that task's rows carry `checked`, `now`, `expected` and `mark` with no route added (KpiAreaTest).
- Given a fresh install (`ci/install-tier.sh --changes`), when it ends, then the production holds `OcuDocket Kpi Gate` and `OcuDocket Kpi Reader`, and the reader has its jobs after the capture's restart.

### Review Findings

Code review 2026-12-03 (bmad-code-review, full tier at the session's model; layers blind-hunter, edge-case-hunter, verification-gap and acceptance-auditor, all completed). 53 rows were grouped into 44 entries: 28 kept (high 1, medium 6, low 21) and 16 rejected. Each line gives severity, fix-risk, footprint and spec status (Rule 15).

- [x] [Review][Patch] (high; fix-risk low, one count and its doc; non-contended; clear) `nothing_remains` still wants exactly 14 RES lines, but `remains` now prints 15 (`kpijobs`), so every `ipm.sh` case that calls it (the path cases, manifest, other, unchecked and figures) and `stops.sh` figures fail [ci/install-tier/lib.sh:762]
- [x] [Review][Patch] (medium; low; in-story; clear) A product value between -1 and 1 crosses as ObjectScript's canonical ".5". `Formatter.Scaled` refuses that form, so `/v1/kpis` and `/task-checks` answer internal, and `marks.same` would compare it as text [src/OcuDocket/Product/Kpis.cls:91]
- [x] [Review][Patch] (medium; low; non-contended footprint extension; clear) `install.sh`'s 1080 s ceiling no longer covers the installer's own waits, because `StartKpiReader` adds a second `ChangesWait`. The DW-73 tripwire in `install-sh.test.sh` counts `ChangesWait` once, so it stays green [install.sh:46, ci/tests/install-sh.test.sh:350]
- [x] [Review][Patch] (medium; low; in-story plus a non-contended footprint extension; clear) Rule 2: `ocudocket.marks.same` is a near-copy of `ocudocket_io.expected.same`, the install's reference-figure comparison, with no stated reason. The task checks and the install's check could drift apart [python/ocudocket/marks.py:29, python/ocudocket_io/expected.py:107]
- [x] [Review][Patch] (medium; low; in-story; clear) Rule 2: `Formatter.ShareFigure` repeats `Share`'s refusals and its rounding with no stated reason [src/OcuDocket/Text/Formatter.cls:53]
- [x] [Review][Patch] (medium; low; in-story; clear) No test exercises `TaskChecks`' grouping by task or its ascending task order: each fixture task has one declaration, and grid order equals task order [src/OcuDocket/Api/Kpi.cls:55]
- [x] [Review][Patch] (medium; low; in-story; clear) Rule 19: `ci/tier2/kpis.test.sh` assumes `^OcuDocket.State("actionApplied")` is unset on the stack. An applied press left by another tier 2 test turns task 902's differing row into `changed` [ci/tier2/kpis.test.sh:114]
- [x] [Review][Patch] (low; low; in-story; clear) `Kpis.Get` checks no name, so `Get("")` sends a GET of the definitions collection, which is a listing [src/OcuDocket/Product/Kpis.cls:42]
- [x] [Review][Patch] (low; low; in-story; clear) AC3's listing pin misses a GET whose path is held in a variable [ci/tests/kpi-one-reader.test.sh:31]
- [x] [Review][Patch] (low; low; in-story; clear) AC3's pin scans only `src`, `python` and `ci/tier2`, not `mcp` or `web/src` [ci/tests/kpi-one-reader.test.sh:34]
- [x] [Review][Patch] (low; low; in-story; clear) AC3's one-mark pin sees only `mark_rows`, so an area that writes its own mark literal passes [ci/tests/kpi-one-reader.test.sh:32]
- [x] [Review][Patch] (low; low; in-story; clear) `ci/tests/kpi-one-reader.test.sh` has mode 100644, while every other `ci/tests/*.test.sh` is 100755
- [x] [Review][Patch] (low; low; in-story; clear) The `ExpectedFigure` default, `KpiName`, starts with a capital O and so can never be a README figure name. A task declaration that relies on it marks every row differs [src/OcuDocket/Ops/KpiDeclaration.cls:166]
- [x] [Review][Patch] (low; low; in-story; clear) No test covers the refusal of a dimension with only one of its two parts, or of a bad `TotalKpiName` [src/OcuDocket/Test/Product/KpisTest.cls:191]
- [x] [Review][Patch] (low; low; in-story; clear) The "no request reached the KPI reader" assertion runs only while no declaration is loaded [src/OcuDocket/Test/Api/KpiAreaTest.cls:151]
- [x] [Review][Patch] (low; low; in-story; clear) Nothing pins one reader request per GET (U-54: one message pair for each call) [src/OcuDocket/Test/Api/KpiAreaTest.cls]
- [x] [Review][Patch] (low; low; in-story; clear) The content type of the two kpis paths is no longer asserted [src/OcuDocket/Test/Api/StepOneAreasTest.cls:99]. Fixed over HTTP in `ci/tier2/kpis.test.sh`: the capture never reports a 200 answer's content type
- [x] [Review][Patch] (low; low; in-story; clear) `kpis.test.sh` checks only the set of task 902's marks, not that exactly one row differs [ci/tier2/kpis.test.sh:118]
- [x] [Review][Patch] (low; low; in-story; clear) `KpiAreaTest`'s count of differing rows never looks at row 0 [src/OcuDocket/Test/Api/KpiAreaTest.cls:291]
- [x] [Review][Patch] (low; low; in-story; clear) The hyphen and trim rules of `KpiDeclaration.Slug` never run, because the fixture writes its own keys with `Slug` [src/OcuDocket/Ops/KpiDeclaration.cls:274]
- [x] [Review][Patch] (low; low; in-story; clear) A Kpi's `name` and `definition` are checked for presence only [src/OcuDocket/Test/Api/KpiAreaTest.cls:174]
- [x] [Review][Patch] (low; low; in-story; clear) AD-22: a test asserts the no-value sentence word for word instead of rendering the catalog key [src/OcuDocket/Test/Api/KpiAreaTest.cls:218]
- [x] [Review][Patch] (low; low; in-story; clear) Under `set -u`, the fail line for the kpis paths in `step-one.test.sh` reads `out` before anything assigns it [ci/tier2/step-one.test.sh:142]
- [x] [Review][Patch] (low; low; in-story; clear) AC5: `changes.sh` checks the KPI gate item by count, not by name [ci/install-tier/changes.sh:254]
- [x] [Review][Patch] (low; low; tracking; clear) Rule 19: AC2's "figure equals the cube's MDX value" has had no observed red since QA looks each KPI up by id (the grid-order mutant no longer reaches it): close it with a mutation line
- [x] [Review][Patch] (low; low; tracking; clear) Rule 19: AC5's `changes.sh` checks have no mutation line: close it with a mutation line
- [x] [Review][Defer] (low; med, a purge is a retention change; out-of-footprint; spec-bound) Each KPI read leaves a request and a reply in the production's message tables, and nothing purges them [src/OcuDocket/Product/KpiGate.cls:33]. Deferred: DW-139 `wontfix-accepted`, reopened if the reader's message headers exceed 100,000 between two restores
- [x] [Review][Defer] (low; low; out-of-footprint, `Flow/**` is contended; clear) `Flow/Gate.cls`'s doc still says it holds the only senders outside the production [src/OcuDocket/Flow/Gate.cls:1]. Deferred: DW-140 `wontfix-accepted`, reopened if a story that edits `Flow/Gate.cls` reaches review with that sentence still in its doc

Checked with no finding: Rule 2 for `Product.KpiGate` against `Flow.Gate`. The copy's stated reasons hold: a subclass would inherit `Send` and `Queue` to the change item, and a shared helper would need a `Flow/**` edit. Rule 3: `ci/tier2/kpis.test.sh` makes a real HTTP call as `sam`, with status, body and job-user assertions. Rule 1: the HTTP-as-`sam` Integration AC is present. Rule 5: no NFR is worked around. Rule 6: AD-1, 2, 3, 4, 5, 8, 13, 14, 15, 17 and 21 and the two U-54 Conventions rows all match. The `kpis.share.no-value` text is the logged veto ruling U-57, not a finding.

Rejected (16):
- false: "nothing required the `ci/seams.txt` edit". `ci/tests/signature.test.sh` ("print writes exactly what ci/seams.txt holds") fails without the two lines, because `print` lists every public Formatter method. The Never clause's stated purpose, keeping the `KpiDeclaration` and `Kpi` pins as they are, still holds. The spec's Never clause conflicts with its own Formatter task, and the implementation chose the reading that keeps the suite green.
- false: "the tests rely on the install's dataset and as-of date being the defaults". Both are set at install only (AD-12, AD-17 and an owner-fixed value), so they belong to the tier's environment, not to another test's leftovers. A stack with other values fails loudly; it never passes falsely.
- false: "the `none.id` assertion cannot fail". `KpiOf` returns "" when the KPI is missing, and `"".id` raises, so the test fails when the KPI is absent.
- false: "`list.%Size() = declared` is structural". A `List` that drops, repeats or adds a Kpi fails it.
- low: the no-value text names a zero total on the 500 path, and `counts.total` reads 0 when the total read had no value. The text is the ruled catalog text (U-57), the spec sends every share with no value to it, and the counts path needs a misconfigured total.
- low: a misconfigured KPI that is not a share makes the whole list answer internal. This is spec-bound (Design Notes, Decided in-stage: "Any other failure is the error status").
- low: `Kpis.Define` does not enforce the BI cube rule. Only `KpiDeclaration.Apply` calls it, after its own BI check, so a guard would add a branch for no caller.
- low: a README value is rounded before it is compared (a count of 120.4, a share of 62.45). README files state counts as integers and shares to one decimal, and they are reviewed. The share rounding was decided in the implement review.
- low: `Check` does not confirm that the measure and the level exist in the cube. The misconfiguration shows at the first read, and the guard would add calls for cube metadata.
- low: two member labels share one slug, or a label has no letter or digit. Members are part ids, and the guards would add branches.
- low: a catalog lacks a key that only `Answer` renders. The misconfiguration shows at the first GET, and the guards would add branches.
- low: `TotalKpiName` equals `KpiName`. This is a misconfiguration, and the fix adds a guard.
- low: `GridPlace` at or above 1000000. Grid places are small whole numbers.
- low: a share's row counts follow `Format`. A share leaves `Format` at its default, and the fix needs a new helper.
- low: the Auto Run Result's patch counts differ from the Review Triage Log. The fix would edit the spec under review.
- low: the spec was not brought up to date after QA ("four tests", the residual-risk text, the verification counts). The fix would edit the spec under review.

## Spec Change Log

- 2026-12-04, lead: plan round 1 halted `blocked` (intent gap Q1 AD-4 vs AD-8 for a KPI read as `sam`; Q2 share wording). Orchestrator ruling U-54 applied to Boundaries (two bullets) and Design Notes; status reset to `draft` for re-plan round 2.

## Review Triage Log

### 2026-12-03 -- Review pass
- verdicts: 31 rows for 34 layer findings (three findings were reported by two layers and share a row) -- high 0, medium 5, low 26, false 0, maybe-false 0
- findings:
  - `[low]` `[reject]` Blind: any 500 on a share's read is served as "No share: the total is 0." (misconfigured cube reads as a zero total) -- the spec says a 500 on a values call is no value and the product answers 500 for a bad cube or measure too; the addendum measured that a raw KPI never answers 500 for a zero total, so the share's zero case is OcuDocket's own check. Not patched: spec-bound; a non-share KPI that has no value already answers internal.
  - `[low]` `[reject]` Blind: `Check` leaves Task, GridPlace, ExpectedOwner, duplicate KPI names and Format unvalidated -- declarations are authored by lanes and reviewed; no user-reachable failure, and a guard per parameter is more than a direct correction.
  - `[medium]` `[patch]` Blind and Edge: a share's README value with more than one decimal is marked differs while its text matches the tile -- fixed: `ExpectedFigureOf` rounds the value as the text is; pinned by `TestAShareAnswerOfTheREADMEIsRoundedLikeTheTile` (mutation recorded).
  - `[low]` `[reject]` Blind: Python `compared=False` branch unused by the real caller -- spec-bound (Tasks: `mark_rows(rows, compared, action_applied)` with the not-compared case at tier 1); `Marks.Compared` decides, and Python stays a pure function.
  - `[low]` `[reject]` Blind: the tier-2 script does not prove a message reached the reader -- the only path from the area to the product is `KpiGate` to the reader item, and the gate-target mutant turns the script red; a message count adds no discrimination.
  - `[low]` `[reject]` Blind: changes.sh and ipm.sh checks for the reader are thinner than for the change item -- `--changes` asserts the item count, the reader's two jobs and the STEP line, and `ipm.sh` now asserts the reader's two jobs after the IPM install; a step-order assertion is a new check, not a correction.
  - `[low]` `[patch]` Blind: stale "nine items" wording in changes.sh -- reworded to eleven.
  - `[low]` `[reject]` Blind: AfterInstall's shared helper uses the ChangesWait name -- naming only; the two waits run in turn and the doc says so.
  - `[medium]` `[patch]` Blind and Verification-gap: KpiFixture assumes PART002 and three parts without checking -- fixed: `KpiFixture.CheckData` fails the load with a plain message when the cube is empty, the test part has no lot, or fewer than three parts exist.
  - `[low]` `[reject]` Blind: the gate's timeout and a stalled or stopped reader are untested -- the gate returns an error status on no reply (spec) and nothing in an AC pins a slow reader; reopen_if a reader-down answer is observed to hang past 30 s.
  - `[low]` `[reject]` Blind: every request repeats the product reads -- by design (U-54: one request carries every read of one call; nothing is cached).
  - `[medium]` `[patch]` Edge and Blind: a dimension name outside letters and digits installs, then every read fails internal -- fixed: `KpiDeclaration.Check` refuses it naming the class (new `BadDimensionMessage`); pinned in `KpisTest` (mutation recorded).
  - `[low]` `[reject]` Edge: two declarations with the same KPI name overwrite each other -- lane-authored declarations; no reachable failure in this story.
  - `[low]` `[reject]` Edge: an empty member label or a null/odd value from the product raises -- the product's answers are measured (labels are member names, values JSON numbers); theoretical until observed.
  - `[low]` `[reject]` Edge: a non-share KPI with no value turns the whole list into internal -- spec-bound ("Any other failure is the error status"; `Figure` answers internal for a non-share with no value).
  - `[low]` `[reject]` Edge: a malformed README figure or ExpectedOwner fails every task check -- the README files are owner-authored in `expected/`, checked by the reference-figure tests.
  - `[low]` `[reject]` Edge: a timeout of "" or negative passed to `KpiGate.Read` -- the only caller passes the default.
  - `[low]` `[reject]` Edge: `marks.py` given a JSON number instead of text -- values cross the bridge as strings (platform lead: no float crosses).
  - `[low]` `[reject]` Edge claim: `Measure` has no default though the spec says `%COUNT` -- measured on the stack: `%COUNT` makes the product answer 500; recorded under Design Notes and the Addendum.
  - `[low]` `[reject]` Edge claim: Format `number` rounds to a whole number like `count` -- the Formatter has one whole-number form (`Number`); a decimal form would be a new Formatter method no planned KPI needs.
  - `[low]` `[reject]` Edge claim: a non-share KPI with no value throws internal, which the spec does not say -- same as the row above, spec-bound.
  - `[medium]` `[patch]` Verification-gap AC3: nothing pinned "one reader, one mark class, no listing" -- fixed: new `ci/tests/kpi-one-reader.test.sh` with four mutants (picked up by the CI loop over `ci/tests/*.test.sh`).
  - `[medium]` `[patch]` Verification-gap AC5: `StartKpiReader` was pinned by source text only -- fixed: `AfterInstallTest.TestAKpiReaderThatRunsAlreadyIsNotStartedAgain`; mutation recorded; `ipm.sh` now asserts the reader's two jobs.
  - `[low]` `[patch]` Verification-gap: AC1, AC2 and AC4 pins lack `mutation:` lines -- eight lines added to `## Verification`; the two script checks left unmutated are named there.
  - `[low]` `[patch]` Verification-gap: no precondition assertion (cube non-empty, three parts) -- covered by `CheckData` (row above).
  - `[low]` `[reject]` Verification-gap: tests assume no other Step 1 KPI declaration is loaded -- real once Epics 5, 7 and 8 land real declarations; `wontfix-accepted`, reopen_if=a real Step 1 `KpiDeclaration` subclass is merged and `KpiAreaTest` or `ci/tier2/kpis.test.sh` goes red on the id list.
  - `[low]` `[patch]` Verification-gap: the "nothing was sent" check compared the last header id of the whole production (racy) -- fixed: it counts the headers addressed to the KPI reader item.
  - `[low]` `[patch]` Verification-gap: `[ minimum-days` assertion passes when the setting is absent -- fixed: the setting is asserted non-empty first.
  - `[low]` `[reject]` Verification-gap: InstallerTest source-text asserts do not count -- they pin the shape of `Run`; the behavior is now pinned by the AfterInstallTest case above.
  - `[low]` `[patch]` Verification-gap other: `Kpis.Remove` accepts any name (could delete a non-Ocu definition or hit the collection path) -- fixed: refused unless `Ocu` and letters; pinned in `KpisTest` (mutation recorded).
  - `[low]` `[patch]` Verification-gap other: the spec's python test command cannot import under `-I` -- the command in `## Verification` now reads the discover form.
  - Intent alignment audit: descriptive, no findings. It noted that no real KPI ships (`data: []` on a plain install, by the spec) and that the as-of date is the cube's, built for the install's as-of date (AD-5); both are as specified.

## Design Notes

**Governing ADs:**
- AD-1: crossings; product calls only in `Product`; the core is pure.
- AD-2: plug-ins by convention; rank 6; items by declaration.
- AD-3: context passed down.
- AD-4: one KPI reader; one mark class; shares by OcuDocket.
- AD-5: own cubes in `OcuDocket.BI`; as-of only.
- AD-8: documented REST only; items through the configuration.
- AD-13: one writer; `State` read only.
- AD-14: contract and envelope.
- AD-15: text and figures from the server.
- AD-17: nothing started inside IPM's transaction.
- AD-21: `expected/` is the only home; compare only on the supplied default.
- AD-22: tiers.
- AD-23: contended paths.
- Conventions: "KPI read path", "Shares from raw KPIs", "Product adapter", "Catalogs", "Expected answers", "Step 1 calls", "Stacks".

No AC contradicts an AD.

**Orchestrator ruling U-54 (2026-12-04; resolves the plan round 1 blocking questions Q1 and Q2):** both are ruled as compliance with AD-4 and AD-8 as written (doctrine U7 step 1); no AD Rule, Binds or Prevents changes. Q1 → option E: one hop through the production (a read-only item running as `_Ensemble` calls `Product.Kpis` over REST and replies to the Kpi area's synchronous request); options A (stored values), B (in-process `GetKpiValue`), C and D (privilege grants) are rejected and are not fallbacks. Precedent for a synchronous send from outside the production: `OcuDocket.Flow.Gate` (read only; do not edit `Flow/**` — the new service and item live under `OcuDocket.Ops` / `OcuDocket.Product`). Q2 → two raw KPIs (count and total, or one raw KPI over a dimension); the declaration names its total's KPI. Both readings are spine Conventions rows marked `[ADDED 2026-12-04, Story 4.1, orchestrator ruling U-54]`. Stories 5.1 and 8.1 read the same.

**The hop, concretely.** A business service created by `CreateBusinessService` runs in the caller's process, here `sam`. So the read needs two items: an adapterless service (pool 0, the sender) and an operation with its own jobs (`_Ensemble`, the reader).
- One request carries every read of one API call: one message pair for each GET.
- The reply carries raw values only. Every sentence and figure is made in the API process (AD-15).
- The item stores nothing and adds no privilege. The production's own message tables are not an OcuDocket store.

**Decided in-stage:**
- Both items are `Step "0"`, like `GateItem` and `ChangesItem`. Every install, the tier 2 stacks included (which install step 0), then holds the read path, so tests measure it with no test-time production edits. An idle item is not a screen surface, so the absence rule does not apply.
- The reader is declared disabled and started by `AfterInstall` (the 1.17 pattern). Its STEP line, `kpi-reader`, does not match the `changes|install-commands|listed` greps, so `default.sh` and `changes.sh`'s lines stay as they are.
- Reader pool 2, gate wait 30 s (inference; implement records one GET's time).
- A share declaration defines both raw KPIs: its count (`KpiName`) and the total it names (`TotalKpiName`). So the list keeps "one `Kpi` per loaded declaration".
- The convention's other form (one KPI over a dimension) is met by `DimensionName`. No declaration parameter for a member-over-sum share is built, because no planned KPI needs one; a lane that does overrides `Answer` (AD-2).
- The share figure is `{text:"52.6%", value:"52.6"}`, as `expected/` states shares. The counts sit in `rows[].counts`.
- The contract's one optional sentence field is `setting`, so the catalog's optional one-line text goes there.
- `id` is the KPI name. A dimension row's expected key is `<ExpectedFigure>.<member label>`.
- Marks: numeric equality for plain numbers, else exact text. A missing expected value is `differs`. Marking is done in pure Python behind `Api.Marks`, because tier 1 runs no ObjectScript.
- New text goes in two new catalogs (`checks` for the shared mark class, `kpis` for the area), because `Calls` has a closed seam.
- The test cube is named `OcuDocket.BI.ZzKpiCube` at run time, so `Apply`'s BI check holds for it. Its XData sits under `Test/Product` (layers (c)).
- The test fixture writes its expected file from MDX answers, so no figure appears in source.

- (implement) `Measure` has no default and `Apply` refuses a declaration with none: `%COUNT` answers 500 on the product (see the Addendum), so a default of it would be a trap. A count KPI names its cube's count measure.
- (implement) A README figure name must be lowercase (`plugins.FIGURE_NAME`), so `ExpectedFigure` is set by each declaration when `KpiName` (Ocu and letters) would not match; a dimension row's key is `<ExpectedFigure>.<member label in lower case, each run of other characters as one hyphen>` (`KpiDeclaration.Slug`).
- (implement) A task-check row of a member has `checked` = the member's label alone; the row of the KPI itself has `checked` = the catalog's `.name`.
- (implement) A KPI that is not a share and has no value (a 500 on its read) answers `internal`; only a share has the catalog's no-value text.
- (implement) `Product.Kpis.Get(name, .definition)` reads a definition, so that only `Product/Kpis.cls` holds `kpi/definitions`, tests included.
- (implement) The product's label and description of a definition come from the catalog (`.name` and `.counted`, or `.against` for a total), so no sentence is written in source.
- (implement) `Marks.Compared(context)` is public: the Kpi area reads the README's files only when the check compares.
- (implement) The retry on a cube-lock error (20005) is in the test fixture's build, not in `Product.Cubes.Build` (the change item's, not this story's).

**For the lead: veto-window item.** `kpis.share.no-value` ("No share: the total is 0.") is public text that the UX does not specify. The frozen intent requires a catalog "no value" text, and no real KPI ships in this story.

**Known doc drift (Flow, not ours):** `Flow/Gate.cls`'s doc says it holds the only senders outside the production. `Product.KpiGate` is a second, read-only one, per U-54. A one-line correction belongs to the next `Flow/**` owner.

**Extend, don't copy:**
- `KpiDeclaration.Apply` delegates to `Product` like `CubeDeclaration.Apply`.
- `Kpis` sits on `Client` like `DataApi`.
- The two items extend `ProductionItemDeclaration` like `GateItem` and `ChangesItem`.
- `AfterInstall`'s item start becomes one helper used twice.
- `Marks.Expected` reuses `Ops.Figures`' `expected:read` call.
- `Product.KpiGate` copies `Flow.Gate`'s 30-line shape on purpose:
  - a subclass would inherit `Send` and `Queue` to the change item;
  - `Gate` cannot be parameterized without a `Flow/**` edit;
  - it is a different item.

**Consumes:** `Product.Client`, `Product.Production`, `Store.State.ActionApplied`, `Rules.Bridge`, `ocudocket_io.expected`, `Formatter`, `Renderer`, `Subclasses`.

**Consumed-by:**
- 4.2: `/v1/kpis` and the test KPI, for the tiles.
- 4.3: `/v1/kpis/task-checks` and `Marks`.
- 5.1, 5.2, 8.1, 8.2, 8.4: KPI declarations (shares as two raw KPIs) and task 1 and 4 rows.
- 6.2 and 7.5: `Lots` and `Humidity` call `Api.Marks`.
- The change item (AD-4): `Product.Kpis.Read` directly, for before and after figures.

**Integration AC:** the HTTP-as-`sam` AC. Its consumer, the `Kpi` area, reads through `KpiGate` → `KpiReader` → `Kpis`, and a real HTTP client sees the figure on a throwaway stack.

**Ledger inbox:** none.

**Footprint extensions:** `python/ocudocket/marks.py`, `python/tests/test_marks.py`, `src/OcuDocket/Api/Kpi.cls`, `Api/Marks.cls`, `Ops/KpiDeclaration.cls`, `Ops/KpiGateItem.cls`, `Ops/KpiReaderItem.cls`, `Ops/AfterInstall.cls`, `Product/Client.cls` (doc), `Product/Kpis.cls`, `Product/KpiGate.cls`, `Product/KpiReader.cls`, `Product/KpiReadRequest.cls`, `Product/KpiReadReply.cls`, `Text/Formatter.cls`, `Text/Checks.cls`, `Text/Kpis.cls`, `Test/Product/KpiFixture.cls`, `Test/Product/KpisTest.cls`, `Test/Api/KpiAreaTest.cls`, `Test/Api/StepOneAreasTest.cls`, `Test/Product/ServiceAccountTest.cls`, `Test/Ops/InstallerTest.cls`, `ci/tier2/kpis.test.sh`, `ci/tier2/step-one.test.sh`, `ci/tests/contract-step-one.test.sh`, `ci/install-tier/changes.sh`; added in review: `ci/install-tier/ipm.sh`, `ci/install-tier/lib.sh`, `ci/seams.txt` (two Formatter lines only; the pinned `KpiDeclaration` and `Kpi` lines are as they were), `ci/tests/kpi-one-reader.test.sh`, `Test/Text/FormatterTest.cls`, `Test/Ops/AfterInstallTest.cls`. None is contended.

**Implement must confirm on its throwaway stack** (record each in the addendum):
- whether a raw definition with no `kpiConditions` is accepted;
- whether create on an existing name errors;
- whether a bad cube is refused at create or at read;
- a raw value on an empty match (0 against no entry against 500);
- the expanded answer's labels;
- which service-account role the KPI definition calls need (the admin role is held only while declarations run);
- the cube-lock retry after a load (ERROR #20005).

## Verification

Run from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-4` with `export TMPDIR=<session scratchpad>`. `D` is a fresh tree from `TMPDIR=$TMPDIR bash ci/release-tree.sh` (as spec 2-4). Slot C (`ocudocket-slot-c`, namespace `SC`) is for loading and compiling only. Every runtime test runs on the throwaway stack `k41`, which this session starts and takes down.

**Commands:**
- (loop) `cd python && python3.12 -I -B -m unittest discover -s tests -t . -p test_marks.py` -- expected: every mark case passes.
- (loop) `bash ci/static-checks.sh && bash ci/tests/contract-step-one.test.sh && python3 -I ci/catalogs.py check && python3 -I ci/layers.py check` -- expected: green.
- (loop) `bash ci/stack.sh up --name k41 --from "$D" > "$TMPDIR/k41.log" 2>&1; echo rc=$?` -- expected: rc=0, and the log shows `STEP kpi-reader started`.
- (loop) One call per class, for `OcuDocket.Test.Product.KpisTest`, `OcuDocket.Test.Api.KpiAreaTest`, `OcuDocket.Test.Api.StepOneAreasTest`, `OcuDocket.Test.Product.ServiceAccountTest` and `OcuDocket.Test.Ops.InstallerTest`: `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")\n' | bash ci/stack.sh session --name k41 SC` -- expected: all pass, with a count equal to the class's `Test` methods.
- (loop) `eval "$(bash ci/stack.sh info --name k41 | grep -E '^url=')"; OCD_TIER_STACK=k41 OCD_TIER_URL="$url" OCD_TIER_ROOT="$D" bash ci/tier2/kpis.test.sh` -- expected: `kpis_fails=0` (200 and valid as `sam`, figure = MDX, reader job user `_Ensemble`). A red here that the code cannot fix is the U-54 HALT, never a fallback.
- (loop) `OCD_TIER_STACK=k41 OCD_TIER_URL="$url" OCD_TIER_ROOT="$D" bash ci/tier2/step-one.test.sh` -- expected: `step_one_fails=0`.
- (loop) `bash ci/stack.sh down --name k41` -- expected: this session's stack is gone.
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: rc=0, and the class count includes the new tests.
- (once) `bash ci/install-tier.sh --changes > "$TMPDIR/it-changes.log" 2>&1; echo rc=$?`, then the same for `--ipm clean` -- expected: rc=0 each (11 items, ours 4; the IPM job starts the reader after the transaction).
- (once) `bash ci/tests/kpi-one-reader.test.sh`, `bash ci/tests/python-unit.test.sh`, then the `ci/tests/*.test.sh` files in two halves, one call each -- expected: green.

Each pinning test records its `mutation:` line here (Rule 19).

Mutations applied at implement (each applied to the file named, observed red, and put back by copying the saved original; the tree is otherwise byte-identical):
- mutation: `python/tests/test_marks.py` -- in `python/ocudocket/marks.py` swap `CHANGED if action_applied else DIFFERS` to `DIFFERS if action_applied else CHANGED`: 5 failures. A second mutant, `if left is not None and right is not None:` to `if False:` (numbers no longer compared as numbers): 1 failure.
- mutation: `Test.Api.KpiAreaTest` grid order -- in `Api/Kpi.cls` `Declarations`, key every declaration by place 0 (class-name order): the list tests fail on the order and the figures that follow it.
- mutation: `Test.Api.KpiAreaTest` other data -- in `Api/Marks.cls` `Compared`, `Quit 1`: `TestOnOtherDataNothingIsComparedAndNothingIsMarked` fails (compared, notCompared, expected and mark).
- mutation: `Test.Product.KpisTest` second apply -- in `Product/Kpis.cls` `Define`, a PUT of an existing name becomes a POST to the collection: `TestASecondApplyLeavesTheDefinitionsEqual` fails.
- mutation: `Test.Product.KpisTest` the 500 answer -- in `Product/Kpis.cls` `Read`, `ElseIf httpCode = 500` becomes `ElseIf 0`: `TestAReadThatTheProductAnswersWith500IsNoValueAndNotAnError` fails.
- mutation: `Test.Product.KpisTest` the BI check -- in `Ops/KpiDeclaration.cls` `Check`, the cube-class line removed: `TestADeclarationThatIsWrongIsRefused...` fails (a cube outside `OcuDocket.BI` is applied, and a definition is created).
- mutation: `Test.Product.ServiceAccountTest` -- in `Ops/KpiDeclaration.cls` `Check`, the name check removed: the probe's refusal no longer says "not Ocu and letters" and the test fails.
- mutation: `Test.Ops.InstallerTest` -- in `Ops/AfterInstall.cls` `Run`, the `StartKpiReader` line removed: `TestAfterInstallRunsItsPartsInOrder` fails.
- mutation: `Test.Api.StepOneAreasTest` and `ci/tier2/step-one.test.sh` -- in `Api/Kpi.cls` a route's `Call` set back to `NotBuilt`: the dispatch test fails on the envelope, and the script fails with "answered 501 with a body that does not validate against its 200 response".
- mutation: `ci/tier2/kpis.test.sh` -- in `Product/KpiGate.cls` `OnProcessInput`, the target is the change item instead of the reader item: the script answers 500 from `GET /v1/kpis` and `/task-checks` and fails 5 checks.
- mutation: `Test.Text.FormatterTest` -- in `Text/Formatter.cls` `ShareFigure`, the text without its `%`: `TestAShareFigureHasTheShareAndItsRawValue` fails; in `Percent`, `Scaled(value, 1)` becomes `Scaled(value, 0)`: `TestPercentWritesAOneDecimalString` fails.
- mutation: `ci/tests/contract-step-one.test.sh` -- three new mutants in the script itself: the Kpi task checks route set back to `NotBuilt` (pin "Kpi answers its routes with List and TaskChecks"), `List` renamed (pin "Kpi has the methods List and TaskChecks"), and the changed route-form mutant.
- mutation: `Test.Api.KpiAreaTest` the `changed` mark wiring -- in `Api/Marks.cls` `Check`, the `ActionApplied()` argument sent to `mark_rows` becomes `0`: `TestADifferingRowIsChangedOnceAnActionHasBeenApplied` fails (the row that differs reads differs, not changed).
- mutation: `Test.Api.KpiAreaTest` the expected fill -- in `Api/Kpi.cls` `TaskChecks`, the `expected` fill is guarded by `0 &&`: `TestTheTaskChecksHoldTheTasksInOrderWithTheirMarks` and the differing-row test fail (every row differs, no expected value).
- mutation: `Test.Api.KpiAreaTest` the zero-denominator share -- in `Ops/KpiDeclaration.cls` `ShareOf`, `If +whole = 0 Quit` becomes `If 0 Quit`: `TestAShareWhoseTotalIsZeroIsTheCatalogsNoValueText` and the list tests fail on "a share of a whole of 0".
- mutation: `Test.Api.KpiAreaTest` a README share is rounded like the tile -- in `Ops/KpiDeclaration.cls` `ExpectedFigureOf`, the value is the raw string again: `TestAShareAnswerOfTheREADMEIsRoundedLikeTheTile` fails.
- mutation: `Test.Product.KpisTest` the raw-only rule -- in `Product/Kpis.cls` `Define`, the non-raw refusal becomes `If 0 Quit`: `TestANonRawDefinitionAndABadNameAreRefusedAndNothingIsSent` fails (a percentage definition is created); in `Ops/KpiDeclaration.cls` `Definition`, `"valueType":"raw"` becomes `"percentage"`: the apply tests fail on the refusal.
- mutation: `Test.Product.KpisTest` the dimension name -- in `Ops/KpiDeclaration.cls` `Check`, the dimension-name line removed: `TestADeclarationThatIsWrongIsRefusedNamingItsClassAndOneThatIsRightIsApplied` fails.
- mutation: `Test.Product.KpisTest` the removal name -- in `Product/Kpis.cls` `Remove`, the name check removed: `TestANonRawDefinitionAndABadNameAreRefusedAndNothingIsSent` fails on both refusals.
- mutation: `Test.Ops.AfterInstallTest` the reader start -- in `Ops/AfterInstall.cls` `StartKpiReader`, the label `kpi-reader` becomes `reader`: `TestAKpiReaderThatRunsAlreadyIsNotStartedAgain` fails.
- mutation: `ci/tests/kpi-one-reader.test.sh` -- four mutants in the script itself (a KPI value path in `Api/Kpi.cls`, a listing GET in `Product/Kpis.cls`, `GetKpiListing` in `Api/Kpi.cls`, `mark_rows` in `Api/Lots.cls`), each red with its named pin.
- not mutated: `ci/install-tier/changes.sh`, `ipm.sh` and `lib.sh` (their checks run in the `(once)` `--changes` and `--ipm clean` cases, both green; the first IPM run, before `ipm.sh` counted 4 items, failed on the old count of 2), and the `_Ensemble` job-user and figure-equals-MDX checks of `ci/tier2/kpis.test.sh` (the gate-target mutant above is the one that turns the script red).
- ObjectScript mutants were loaded into the throwaway stack from copies in the scratchpad and the originals loaded back; the working tree was never edited for a mutant.

QA stage (2026-12-03) (QA): no new test file; four tests were added to `Test.Api.KpiAreaTest` and the hermeticity of `KpiAreaTest`, `KpiFixture` and `ci/tier2/kpis.test.sh` was fixed. The fixture's tasks are now 901 and 902 (`KpiFixture` parameters `ShareTask` and `LotsTask`), and the tests and the script look up the fixture's own KPIs (ids `OcuZzKpi...`) and tasks, never the whole list, so a real Step 1 KPI declaration from Epics 5, 7 or 8 no longer breaks them. The "no KPI declared" test compares the list with the number of declarations that are loaded, and asserts "empty answers and nothing sent" only when there are none. Added: `TestAKpiThatTheProductHasNoValueForNeverReachesTheAnswerAsARawError` (the reader's `{"noValue": true}` for a share's total, a share's count and a plain KPI), `TestTheTaskChecksOfAnotherDatasetCarryTheCatalogsLine` (dataset `other` through the area), and the helpers `Ids`, `KpiOf`, `ShareTask`, `LotsTask`, `Ascending` and `AssertNothingCompared`. Python and `ActionApplied` cases already had tests.
- mutation: `Test.Api.KpiAreaTest` the no-value share -- in `Ops/KpiDeclaration.cls` `ShareOf`, `If gone Quit` becomes `If 0 Quit`: `TestAKpiThatTheProductHasNoValueForNeverReachesTheAnswerAsARawError` fails (a count with no value reaches `Formatter` and errors "not a decimal string").
- mutation: `Test.Api.KpiAreaTest` a plain KPI with no value -- in `Ops/KpiDeclaration.cls` `Figure`, the `If countGone Throw ...internal` line removed: the same test fails on "answers internal".
- mutation: `Test.Api.KpiAreaTest` other dataset through the area -- in `Api/Marks.cls` `Compared`, the dataset term becomes `1`: `TestTheTaskChecksOfAnotherDatasetCarryTheCatalogsLine` and the dataset step of `TestOnOtherDataNothingIsComparedAndNothingIsMarked` fail.
- mutation: `Test.Api.KpiAreaTest` nothing sent when nothing is declared -- in `Api/Kpi.cls` `Gather`, `If reads.%Size() = 0 Quit` removed: `TestWithNoKpiDeclaredBothCallsAnswerEmptyAndSendNothing` fails on "no request reached the KPI reader".
- mutation: `python/tests/test_marks.py` a task matches when no row differs -- in `python/ocudocket/marks.py`, `DIFFERS not in marks` becomes `all(m == MATCHES for m in marks)` (a changed row would break the task): `test_a_task_matches_when_no_row_differs` fails (2 failures).
- Mutants were loaded into the throwaway stack `q41` from copies in the scratchpad (the Python mutant was applied in the tree and put back by `cp`); the originals were loaded back and `git status --short` shows only the QA edits.
- Not demonstrated: that the lists stay green with a real declaration beside the fixture (no real KPI declaration exists yet; a stand-in would need its own built cube).
- Files touched by QA (QA): `src/OcuDocket/Test/Api/KpiAreaTest.cls`, `src/OcuDocket/Test/Product/KpiFixture.cls`, `ci/tier2/kpis.test.sh`.

Code review (2026-12-03) (CR): run on the throwaway stack `cr41`, assembled from the working tree and taken down after, and on a release tree of the working tree in the install tier, plus tier 1.
- Results:
  - `FormatterTest` 13 of 13, `KpisTest` 11 of 11, `KpiAreaTest` 18 of 18, `StepOneAreasTest` 6 of 6.
  - `ci/tier2/kpis.test.sh`: `kpis_fails=0`, now including the Content-Type of both answers (the capture of an area cannot report the content type of a 200 answer, so it is checked over HTTP). `ci/tier2/step-one.test.sh`: `step_one_fails=0`.
  - `ci/install-tier.sh --ipm manifest`: all checks passed, with `nothing_remains` reading 15 lines. `--changes`: all checks passed (34).
  - Python: 254 tests. The 29 `ci/tests/*.test.sh` files and `ci/static-checks.sh` are green.
- mutation: AC2 `ci/tier2/kpis.test.sh`, figure equals the cube's MDX value -- in `Product/Kpis.cls` `Entries`, each value plus 1: the script fails "the list reads OcuZzKpiShare,OcuZzKpiLots,OcuZzKpiNone|121, and the MDX value is 120" (and its marks line). This replaces the grid-order line for that part of AC2.
- mutation: AC5 `ci/install-tier/changes.sh` -- in a copy of the release tree, `AfterInstall.Run` without its `StartKpiReader` line: `--changes` fails "OcuDocket Kpi Reader has '0' jobs" and "the log holds no STEP kpi-reader started line".
- mutation: `Test.Product.KpisTest`, a value below 1 -- in `Product/Kpis.cls` `Entries`, the two leading-zero lines removed: `TestAValueBelowOneKeepsItsLeadingZero` fails.
- mutation: `Test.Product.KpisTest`, no read of the definitions collection -- in `Product/Kpis.cls` `Get`, the name check removed: `TestANonRawDefinitionAndABadNameAreRefusedAndNothingIsSent` fails. The product answers not-found instead of OcuDocket's refusal: measured, the product answers 404 for `GET kpi/definitions/`.
- mutation: `Test.Api.KpiAreaTest`, one check for each task -- in `Api/Kpi.cls` `TaskChecks`, `Set byTask(task) = []` unguarded, so each declaration restarts its task's rows: `TestTwoDeclarationsOfOneTaskMakeOneCheckInTaskOrder` fails (row count and first row).
- mutation: `Test.Api.KpiAreaTest`, one request per call -- in `Api/Kpi.cls` `Gather`, a second `KpiGate.Read`: `TestOneCallSendsOneRequestToTheReader` fails for both `List` and `TaskChecks`.
- mutation: `Test.Api.KpiAreaTest`, the default README figure -- in `Ops/KpiDeclaration.cls` `CheckRows`, the default back to `KpiName`: `TestADeclarationThatNamesNoReadmeFigureUsesItsKpiNameInLowerCase` fails.
- mutation: `python/tests/test_marks.py`, one comparison -- in `python/ocudocket_io/expected.py` `same`, an inline comparison in place of the call to `ocudocket.marks.same`: `test_the_install_compares_its_reference_figures_with_this_same` fails.
- mutation: `ci/tests/install-sh.test.sh`, the wait ceiling -- `install.sh`'s default back to 1080: "install.sh waits 1080 s by default, but the installer's own waits need 1140 s (300 + 60 x 2 + 600 x 0 + 600 + 120)".
- mutation: `ci/tests/kpi-one-reader.test.sh` -- three new mutants in the script, each red with its pin: an area class that sets its own `"mark"` literal, a GET in `Kpis.cls` of a path held in a variable, and an `mcp/` file that names a KPI value path.
- Self-contained: `ci/tier2/kpis.test.sh` passes with `^OcuDocket.State("actionApplied") = 1` left on the stack, and puts that value back afterwards.
- Not mutated: the new direct comparisons with literal or catalog values (`Slug`, the catalog name and terms, the full mark string, the no-value text read by key, the refusals of a dimension with one part and of a bad total name). The unconditional `Gather([])` check is the existing `Gather` mutation's pin, which now holds whatever is declared.
- Mutants of ObjectScript were loaded into `cr41` from copies in the scratchpad, and the originals were loaded back. The Python and `install.sh` mutants were applied in the tree and restored with `cp` (each byte-identical after); the AC5 mutant was a copy of the release tree.
- Files touched by code review (CR): `ci/install-tier/lib.sh`, `ci/install-tier/changes.sh`, `ci/tests/install-sh.test.sh`, `ci/tests/kpi-one-reader.test.sh` (now 100755), `ci/tier2/kpis.test.sh`, `ci/tier2/step-one.test.sh`, `install.sh`, `python/ocudocket/marks.py`, `python/ocudocket_io/expected.py`, `python/tests/test_marks.py`, `src/OcuDocket/Ops/KpiDeclaration.cls`, `src/OcuDocket/Product/Kpis.cls`, `src/OcuDocket/Text/Formatter.cls`, `src/OcuDocket/Test/Api/KpiAreaTest.cls`, `src/OcuDocket/Test/Product/KpisTest.cls`. `install.sh`, `ci/tests/install-sh.test.sh` and `python/ocudocket_io/expected.py` are new footprint extensions; none is contended. `StepOneAreasTest` was edited and put back, so it nets to no change.

Shared surfaces:
- the kpis routes' 501 (`StepOneAreasTest`, `contract-step-one.test.sh`, `ci/tier2/step-one.test.sh`);
- the KPI refusal (`ServiceAccountTest`);
- `AfterInstall`'s source shape (`InstallerTest`);
- the production's item count (`ci/install-tier/changes.sh`);
- the product's KPI definitions on the stack, which test-created ones are removed from;
- the fixture file `expected/supplied/2026-12-11/zz-kpi.json`, which is removed.

Every test added or changed passes on a fresh environment, in either order.

## Addendum

Recorded at implement, on the throwaway stack `k41` (IRIS 2026.1, the product's KPI REST at `/api/SC/scbi/v1/`, called as the service account over loopback). Each line says what was measured.

**Confirmations the Design Notes asked for**
- A raw definition with no `kpiConditions` is accepted (POST 200, and an empty list too), and its value is the whole cube (the cube's lot count, 120). Conditions are ANDed: two different members of one level read 0. A condition that names a member that does not exist reads 0 (200), not 500.
- A create on an existing name answers 400 ("already exists"). `Kpis.Define` therefore reads the definition first (GET), then PUTs over it or POSTs when it is not found. A GET of a missing name answers 404, and a DELETE of a missing name answers 404 (`Kpis.Remove` treats it as done).
- A bad cube (`cube` names no cube) is accepted at create (POST 200) and refused only at read, with a 500 whose body is an `<INVALID OREF>` error in `ConstructKpiValueResponse`. The same 500 comes for a `kpiMeasure` that is not a measure of the cube: `%COUNT` (the spec's default) and `[Measures].[Quantity]` both answer 500; the cube's own measure names (`LotCount`, its `countMeasureName`, and `Quantity`) answer 200. So 500 is not only a zero denominator; `Kpis.Read` serves any 500 as `{"noValue": true}`.
- A raw value on an empty match is 0 (200) with a member that matches no row. A raw KPI never answers 500 for a zero total, so a share's zero total is OcuDocket's own check (`OcuDocket.Ops.KpiDeclaration.ShareOf`).
- The expanded answer is `{"kpiName","expandDimension","values":[{"label","value"}]}` with one entry for each member of the level, labeled by the member's name (PART001 ...), in the cube's order. An unexpanded answer has one entry labeled `kpi`. An unknown `expandDimension` is ignored (the unexpanded answer comes back). The value is a JSON number.
- The two roles the service account holds when no declaration runs (`SC_SC_API_Analytics`, `SC_SC_API_CRUD`) are enough for every KPI call: GET, POST, PUT, DELETE of a definition and GET of values all succeeded as that account, with no admin role. (The declarations' own run holds the admin role as before; nothing here needs it.)
- The cube-lock retry (ERROR #20005 after a load) did not occur in the builds of these runs; `KpiFixture.Build` keeps a retry of up to five tries two seconds apart for that error, not exercised.
- One `GET /v1/kpis` as `sam` through the gate and the reader took 0.06 s (`curl` total, three runs, 0.057 to 0.080 s); `GET /v1/kpis/task-checks` 0.04 s. The gate's wait stays 30 s (inference: ample).

**The U-54 measurement.** `ci/tier2/kpis.test.sh` on `k41` ends `kpis_fails=0`: `GET /v1/kpis` and `/v1/kpis/task-checks` as `sam` answer 200 and validate against `contract/kpis.json`, the lot count equals the session's MDX value, and both jobs of `OcuDocket Kpi Reader` run as `_Ensemble` (`%SYS.ProcessQuery`). No intent gap: the read path works as `sam`. No stored value, no in-process product call, no privilege grant.

**Platform leads**
- `KpiApiImpl.GetKpiValue` in-process dumping `%request`: not called anywhere (U-54 forbids it). Over the product's own HTTP endpoint (the only way the reader reads) the answer is clean JSON and parses; nothing extra in the reply.
- Cube builds after a load: see the retry line above.
- A float must not cross the bridge: values cross as strings (`mark_rows` takes `now` and `expected` as text).
- Not touched by this story: TIMESTAMP columns, GROUP BY collation, `iris.sql.exec` with None, `%SYS.Python.Run`, read-only times in SC_Data inserts, the weather service, the web gateway files.

**Implement departures from the spec text** (all recorded under Design Notes "Decided in-stage")
- `Measure` has no default: the cube's measure name is required, and `Apply` refuses a declaration with none, because `%COUNT` answers 500.
- The unit-test command `python3.12 -I -B -m unittest tests.test_marks` cannot import `tests` under `-I` (the folder is not on the path); `python3.12 -I -B -m unittest discover -s tests -t . -p test_marks.py` from `python/` does what it means, and `ci/tests/python-unit.test.sh` runs the file in its discover.
- `ci/stack.sh up --name k41` (no `--from`) assembled the working tree, as the release tree of HEAD does not hold uncommitted work; the install log in the container holds `STEP kpi-reader started` (the `up` output does not print STEP lines).

## Auto Run Result

Status: done
Blocking condition: none

**Implemented.** `OcuDocket.Ops.KpiDeclaration` creates raw KPI definitions through `Product.Kpis`; the `Kpi` area serves `/v1/kpis` and `/v1/kpis/task-checks` from declarations, catalogs and `expected/` files through the U-54 path (`Product.KpiGate` -> `OcuDocket Kpi Reader` running as `_Ensemble` -> `Product.Kpis`); `Api.Marks` and `ocudocket/marks.py` are the one mark class. The HTTP measurement as `sam` passes (`ci/tier2/kpis.test.sh`, `kpis_fails=0`); no intent gap, no fallback.

**Files changed.**
- Python: `python/ocudocket/marks.py` (pure marks), `python/tests/test_marks.py`.
- Product: `Product/Kpis.cls` (the one reader and definition writer), `KpiGate`, `KpiReader`, `KpiReadRequest`, `KpiReadReply`, `Client.cls` (doc).
- Ops: `Ops/KpiDeclaration.cls`, `KpiGateItem`, `KpiReaderItem`, `AfterInstall.cls` (one `StartItem` helper, `StartKpiReader`).
- API and text: `Api/Kpi.cls`, `Api/Marks.cls`, `Text/Formatter.cls` (`ShareFigure`, `Percent`), `Text/Checks.cls`, `Text/Kpis.cls`.
- Tests: `Test/Product/KpiFixture`, `KpisTest`, `Test/Api/KpiAreaTest`, `Test/Ops/AfterInstallTest`, and updated `StepOneAreasTest`, `ServiceAccountTest`, `InstallerTest`, `FormatterTest`.
- CI: `ci/tier2/kpis.test.sh`, `ci/tier2/step-one.test.sh`, `ci/tests/contract-step-one.test.sh`, `ci/tests/kpi-one-reader.test.sh`, `ci/install-tier/changes.sh`, `ipm.sh`, `lib.sh`, `ci/seams.txt` (two Formatter lines).

**Review.** Five medium patches applied (README share rounding, dimension-name refusal, fixture preconditions, the one-reader pin, the reader-start behavior test) and eight low patches (removal-name refusal, the reader-message count, the setting assertion, wording, `ipm.sh` count, the python command, mutation lines, `seams.txt`); none deferred (`deferred: []`); 17 findings rejected with their reasons in the Review Triage Log, one of them `wontfix-accepted` with `reopen_if`.

**Verification.** Python unit tests (252), `ci/static-checks.sh`, all 29 `ci/tests/*.test.sh` files, `ci/tier.sh 2` on a fresh stack (41 classes, 333 methods, 3 scripts, `kpis_fails=0`, `step_one_fails=0`), `ci/install-tier.sh --changes` (11 items, ours 4, reader with 2 jobs) and `--ipm clean` all green. The throwaway stacks were taken down.

**Follow-up review recommended: true.** Two or more medium findings were patched in this pass (five). The unverified risk: the patched `KpiDeclaration.Check`, `ExpectedFigureOf`, `Kpis.Remove` and the new `ci/tests/kpi-one-reader.test.sh` have only this pass's own tests and mutants behind them, and the `--changes` and `--ipm clean` install runs were done before those patches (no install code changed after).

**Residual risks.** The reader start adds up to 60 s to the install wait beyond the `install.sh` default ceiling (`ChangesWait` polls once for each of two items); each KPI read leaves a request and reply message in the production's tables, which nothing purges; `Flow/Gate.cls`'s doc still says it holds the only senders outside the production (Flow owner); `kpis.share.no-value` is public text for the veto window; a real Step 1 KPI declaration landing in Epics 5, 7 or 8 will change the id lists that `KpiAreaTest` and `ci/tier2/kpis.test.sh` assert.
