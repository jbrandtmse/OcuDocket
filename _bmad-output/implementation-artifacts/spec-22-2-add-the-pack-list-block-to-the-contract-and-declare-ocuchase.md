---
title: 'Story 22.2: Add the pack-list block to the contract and declare ocuChasedTime'
type: 'feature'
created: '2026-12-10'
status: 'done'
baseline_revision: 'fa595a6460156a316c888d3c2eab7c3d7043b463'
baseline_commit: 'fa595a6460156a316c888d3c2eab7c3d7043b463'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-1 L106-115, AD-3 L138-147, AD-4 L149, AD-11 L256-267, AD-13 L289-303, AD-14 L305-321, AD-15 L323-335, AD-23 L446-457, AD-28 L508-517; Conventions "Product-side names" L526 and "Log entry record" L552; Structural Seed L721)'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred:
  - summary: 'A row cell cannot carry a catalog key, so a kind that lists a shipment on the way (Stories 23.1, 26.1) can fill the fixed overdue text "longer than any delivery on record" only as free text from the rules core'
    evidence: 'python/ocudocket/items.py L39-45: a row cell is a figure or a {"text": ...}; src/OcuDocket/Flow/Shape.cls FigureOf (L795-817, held by Epic 17) shows a text cell as it is. AD-15: the rules core returns keys, never prose. This story only lets the contract carry the text (a text cell, text == value); a key cell needs a Shape.cls change after Epic 17 merges.'
    location: 'src/OcuDocket/Flow/Shape.cls FigureOf; python/ocudocket/items.py'
    severity: med
  - summary: >-
      No test drives Approve or Confirm with a malformed pack list in the plan's record to show the failed path, a failed entry with no record and nothing applied; PackListTest pins EntryOf plus Check only.
    evidence: |-
      PackListTest.TestAMalformedPackListMakesTheEntryCheckRefuseTheEntry calls Action.EntryOf then Action.Check. The order (entry, Check, then the executor) is Epic 10's existing code in Approve.cls and Confirm.cls and is untouched by this story. The first step 3 kind that produces a pack list (Story 23.1) can add the Approve and Confirm cases.
    location: >-
      src/OcuDocket/Test/Flow/ApproveTest.cls; src/OcuDocket/Test/Flow/ConfirmTest.cls
    severity: low
---

# Story 22.2: Add the pack-list block to the contract and declare `ocuChasedTime`

<intent-contract>

## Intent

**Problem:** The step 3 kinds and the chase job (Epics 23 to 26) need a place to record a pack list with its decision log entry and a chased mark on supplier shipments, and today the contract has no `record` shape, nothing renders a pack list's display text, and no `ocuChasedTime` attribute exists. The custom-object declaration would also create a non-`Ocu` object that is not found (DW-425), and the data API drops a misspelled field with a 201 (DW-426).

**Approach:** Add the pack-list block, the optional `record`, the shipment-row description and an example to `contract/`; render the plan's pack list once in `Flow/Action.cls` `EntryOf` through a new `OcuDocket.Text.PackList` and the one formatter (U-178); declare `ocuChasedTime` on `SupplyShipment` with a step 0 declaration through the data model API (U-179), guarded so a non-`Ocu` object is never created; give both dataset readers the column; and prove it with tier 1 contract tests and tier 2 tests on one throwaway stack.

## Boundaries & Constraints

**Always:**
- Contract first (AD-14): every new schema in `contract/log.json` (names unique across files); `record` is optional on `LogEntry` and `SettledDecision`, never on `PressAnswer`. Generated API types show no drift.
- Pack list output: `groups.ship` and `groups.wait`, each `{name, count, revenue}`; `lines` in the plan's order, each `{group, store, basket, quantity, requestedShipDate, units, revenue, revenuePerUnit}`; `columns` with the seven headings. Money figures `{text, value}` with value `^[0-9]+\.[0-9]{2}$`; counts `{text, value}` with an integer value; dates `{text, value}` with value `format: date`. Every text comes from `OcuDocket.Text.Formatter` or a catalog through `OcuDocket.Text.Renderer` (AD-15).
- The plan's record is plain data (items.check_plan); `Text.PackList` renders it once, at `EntryOf`, and the store and the `Log` area keep and serve it unchanged and unread (spine Conventions "Log entry record").
- `ocuChasedTime`: declared with `Parameter Step = "0"` through `OcuDocket.Product.DataModel` (the data model API), exactly that name, `{"dataType": "String", "maxLength": 20, "required": 0}`. A repeat install leaves it as it is. After the load only the executor writes it (AD-11), and its value comes only from `@now` (`Core.Clock.Now()`, AD-3).
- New SQL is constant text with `?` parameters (U-130). ObjectScript follows `.claude/rules/iris-mcp-objectscript-pre-write.md`.
- Tier 2, install and data-model writes run only on ONE throwaway `ci/stack.sh` stack (one stack per lane), torn down when done; never on slot A.

**Never:**
- Edit `SC.*` sources or anything under `irislib/`/`irissys/` (owner condition on U-179).
- Edit a held file. The only edits in Epic 17-held `Flow/Lists.cls` are adding `ocuChasedTime` to the `SC_Data.SupplyShipment` statement in `TableRows`. Nothing in `Shape.cls`, `Api/Decisions.cls`, `Store/Press.cls`, `Text/Log.cls`, `web/src/app/**`, `ci/tier.sh`, `ci/steps.py` or `.github/`. No Epic 10 file edit except the one `EntryOf` line, plus the non-held test class `DecisionLogTest` (see Tasks).
- Add a Python formatter, compute a group's count or revenue on the server (AD-4: the plan supplies them), or put a clock time in a sentence (AD-15).
- Out of scope (Story 22.3, U-180): the E13 keep-21 labels, the server side of the settled decision's `record` (`Lists.cls` `Settled`), the `pack-list` component and the result notice's link. Out of scope (DW-565): the executor refusing unknown fields.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Pack list rendered | `EntryOf` with record `{"packList": {columns: {units, revenuePerUnit}, groups: {ship: {count: 2, revenue: "30.00"}, wait: {count: 1, revenue: "5.50"}}, lines: [3 lines, ship/wait/ship order]}, "other": 1}` | `entry.record.packList` has the contract shape; `revenue.text` = `Formatter.MoneyFigure("30.00").text`, count `{text: Formatter.Count(2, "line", "lines"), value: 2}`, dates by `Formatter.Date`, numbers by `Formatter.Number`; lines in input order; `record.other` kept | No error expected |
| Record with no pack list | `{"removed": ["L-1"]}` (remove expired stock) | Stored and served unchanged | No error expected |
| Malformed pack list | a line with a float revenue, a missing field, a group count that differs from its lines, an unknown column key, a negative money | `Rendered` returns a text naming the field; `entry.record` is that text; `DecisionLog.Check` refuses the entry ("record is not an object"), so Approve/Confirm take the failed path before the executor runs | Nothing applied; the failed entry has no record |
| Chased mark set | a test-only plan `set SupplyShipment <uid> {ocuChasedTime: "@now"}` with a pack-list record, applied by `Executor.Apply(plan, at)` | GET (`DataApi`), SQL and `Lists.TableRows` read back `at`; `GET /v1/log` serves the entry with the rendered pack list | Test puts the field back to null and removes its entry |
| Misspelled field (DW-426) | PATCH `{"ocuChaseTime": <instant>}` on a supply shipment | Product answers 2xx; read-back by GET and SQL shows `ocuChasedTime` unchanged and no `ocuChaseTime`: the drop is detected | Asserted, not refused (DW-565 is the hardening) |
| Non-Ocu object not found (DW-425) | a declaration whose `ObjectName` does not start with `Ocu` and that the product does not have | `Apply` returns the stop message `NotOursMessage` naming the object; nothing is created (`Definition` still not-found) | Install stops with that message |
| Repeat install | the attribute exists | `Apply` adds nothing; the definition lists `ocuChasedTime` once, same shape | No error expected |

</intent-contract>

## Orchestrator rulings (2026-12-10), binding

1. **Pack-list display text, veto U-178.** A new `OcuDocket.Text.PackList` renders the plan's values and catalog keys through the one formatter. It is called exactly once, in `Flow/Action.cls` `EntryOf`, before storage. Spine Conventions "Log entry record" and the AC are amended to match.
2. **TableRows ordering: accepted.** The proof runs on ONE throwaway stack: `up` (fresh install), `reload` (repeat install) and `restore`, each followed by ReadersTest. The reload window over a saved copy taken before this story is DW-564, not this story's.
3. **Declaration `Step = "0"`, veto U-179. Owner condition (kept):** declare `ocuChasedTime` only through the product's supported custom-attribute route, the data model API (`OcuDocket.Product.DataModel`, as `CustomObjectDeclaration` uses it). Never edit `SC.*` sources or anything under `irislib/`.
4. **DW-426 (b).** The proof is a read-back test (PATCH, then GET and SQL) that also shows a misspelled field being dropped. The field name comes from ONE shared constant. Option (a), the executor refusing unknown fields, is DW-565.
5. **Moved to Story 22.3, veto U-180:** the keep-21 labels and the server side of the settled decision's `record`. This story adds the optional `record` to `LogEntry` and `SettledDecision`, fixes the `LogEntry` drift, and changes `ci/tier2/log.test.sh` to validate a served `record` instead of deleting it.

## Code Map

**Contract**
- `contract/log.json` -- only schema `LogEntry` (`additionalProperties: false`, no `record` although the server serves one: the drift). Only path `/v1/log` `listLogEntries`, example `newest-first`. Do not edit that example: Epic 17's log views read it once merged.
- `contract/decisions.json` -- `SettledDecision` (`additionalProperties: false`, no `record`). `PressAnswer` (no `record`, and it stays that way). `Row` (`cells` Figure[], optional `chasedAt` Instant from Story 11.3; its description names the chased mark). `getDecisionRows` has one example, `stop-buying`. `getDecision` examples `open`/`settled`/`failed` are rendered by the held `decision-detail.spec.ts`: do not touch them.
- `contract/codes.json:32-34` -- `invalid-minimum-days` description. The user sentence `src/OcuDocket/Text/Common.cls:17` stays (U-157).
- `contract/common.json` -- `Figure {text, value: string}`, `Instant`. `ci/tests/contract-content.test.sh:79` pins the common schema set exactly, so add nothing there.
- `ci/contract.py` -- `validate_node` keywords: `$ref type required properties additionalProperties(true|false) items oneOf allOf enum const pattern format`. It has no `minItems` or `minimum`, so the fixed groups and columns are objects with required keys. Commands: `check`, `validate`, `validate-schema`.
- `web/tools/gen-api.mjs:82-95` `objectType` -- properties + `additionalProperties: true` gives `{ packList?: PackList }`. `web/tools/generate.mjs --check` is the drift check; its output goes to `web/src/generated/` (not committed, not held).
- `web/tools/contract-examples.mjs` / `contract-examples.test.mjs` (L164: every example fits its schema).
- `python/tests/test_reference_figures.py:62-79` -- an example must not name a part that an `expected/` file names (PART001 is now named by step 3). The per-file `EXAMPLES` allow-list is at L166-213 and the watched-figure scan at L223-260. Use made-up small figures, not the PRD's 131/8 or $499.90.
- `ci/tests/contract-step-2a.test.sh` (not held) -- pins paths and examples (L95), `chasedAt` (L232-234, L406), and that `Rows`/`PressAnswer`/`EffectLine`/`ItemFact` are declared once, in `decisions.json` (L313). Update it only where a new example changes something it pins.

**Rendering and the log**
- `src/OcuDocket/Flow/Action.cls:135-142` `EntryOf` -- L140 `If $IsObject(record) Do entry.%Set("record", record)` is the one line to change. Callers: `Approve.cls:83`, `Confirm.cls:75` (the plan's record), and `Failed` L253 (no record). Each call is followed by `Check` (L108 → `DecisionLog.Check`/`Invalid` L262: "The field record is not an object.") before the executor runs.
- `src/OcuDocket/Text/Formatter.cls` -- `MoneyFigure` L22, `Number` L29, `Count` L38, `Date` L87, `Figure` L108. `Renderer.cls` -- `Render` L8, `Has` L53. `Catalog.cls` -- `Prefix`, `Step`, XData `Entries`. `ci/catalogs.py` requires keys of exactly 3 segments, US spellings and no banned words.
- `src/OcuDocket/Store/DecisionLog.cls` -- `Write` (record stored as JSON L114), `Entries`, `Settled` L177, `Check` L134. `Api/Log.cls` serves entries as stored. Neither is edited.
- `src/OcuDocket/Test/Store/DecisionLogTest.cls:119-121` `Record()` -- an arbitrary plain-data record whose `packList` key is an ARRAY. It is written straight to the store by `Sample()` (L460) and used by `LogAreaTest` and `ci/tier2/log.test.sh`. It would fail the new `LogRecord.packList` schema.
- `ci/tier2/log.test.sh:164-182` -- removes `record` before validating against `listLogEntries`. Steps "0 1 2a"; restores at the start and at exit.
- `src/OcuDocket/Test/Api/LogAreaTest.cls` -- the pattern: save and restore `^OcuDocket.Config("steps")`, then `Test.Api.Capture.Dispatch("/v1/log", "GET", ...)`, then `DecisionLogTest.Remove(id)`.
- `src/OcuDocket/Test/Flow/ConfirmTest.cls:552` -- `Action.EntryOf` called with an unsaved press.

**Declaration and installer**
- `src/OcuDocket/Ops/CustomObjectDeclaration.cls:35-45` `Apply` -- not-found → `Create` is the DW-425 spot. `AddMissing` L62 adds the attributes an existing object lacks. Stop messages are `Parameter`s used with `$$$ERROR($$$GeneralError, ...)`.
- `src/OcuDocket/Ops/OcuSettingObject.cls` -- the sibling shape (Step, ObjectName, Description with no hyphen, XData Attributes).
- `src/OcuDocket/Product/DataModel.cls` -- `Definition` L17 (not-found code), `AddAttribute` L49. The product's attribute name rule is `[a-z][A-Za-z0-9]{1,31}` (`SC.Core.API.Data.ObjectApiImpl` `ATTRIBUTEREGEX`, `AddAttribute` "Add a custom attribute to an object"). No custom attribute has yet been added to a built-in object in this project: measure it first (Task 1).
- `src/OcuDocket/Ops/Installer.cls:151-165` `Remains()` -- names the `ObjectName` of every loaded custom-object declaration; it must leave out non-`Ocu` objects. Its text is pinned by `InstallerTest.cls:446` and by held `ci/install-tier/{ipm.sh:678,stops.sh:64,adapter.sh:388}`, and must not change.
- Other iterations over loaded declarations are safe for a declaration with no `CarriesHead` and no `CandidateGroups`: `Product/Analysis.cls:309`, `Flow/Recompute.cls:78`, `Flow/CandidateWriter.cls:46,159`, `Test/Ops/CandidateDeclarationsTest.cls:204`. Ordering tests check only relative positions.
- `src/OcuDocket/Test/Product/DataModelTest.cls` -- probe declarations through `ClassFixture` (`OcuZzProbe`, L9-23, L55-59). `Test/Ops/CustomObjectDeclarationTest.cls` -- the path check.

**Readers**
- `python/ocudocket_io/tables.py:16` `OPTIONAL`, `:40-47` `COLUMNS["SC_Data.SupplyShipment"]`, `_rows` L80, `lists_rows` L86, `read` L106.
- `src/OcuDocket/Flow/Lists.cls:343-344` (granted) -- the `SC_Data.SupplyShipment` statement.
- Pins: `python/tests/test_readers.py:105-119` (the statement literal and the mapped row) and L138-185 (`COLUMNS`); `python/tests/test_agreement.py:46` (`OPTIONAL`). The held `python/tests/test_lots_source.py` (L177, L183-186) passes while `Lists.cls` and `COLUMNS` change together.
- `src/OcuDocket/Test/Rules/ReadersTest.cls` (`agreement.differences`), `src/OcuDocket/Test/Flow/ListsReaderTest.cls` (`agreement.lists_differences`: `TableRows` against the SQL reader).

**Executor**
- `src/OcuDocket/Flow/Executor.cls` -- `Apply(plan, at, .result, .cause)`. `CheckRow` L179 accepts any object name and checks that the row exists. `@now` becomes `at`. A set is `DataApi.Update`, and a put-back sends null for a field that was empty.
- `src/OcuDocket/Test/Product/DataApiTest.cls:77-87` -- the Update-then-Get pattern. `StepOneDeclarationsTest.SqlRow` (L119-135) -- the SQL read-back pattern. Follow `ExecutorTest`'s clean-up of journal rows.

## Tasks & Acceptance

**Execution:**
1. Gate: measure this on the throwaway stack once Tasks 2-4 are written, before any other stack work. After `ci/stack.sh up` of the tree, confirm the following. The install passes. `DataModel.Definition("SupplyShipment")` lists `ocuChasedTime` (String, 20). `SELECT ocuChasedTime FROM SC_Data.SupplyShipment` runs. A `DataApi.Update` of it reads back by `DataApi.Get`. If the product refuses the attribute on a built-in object, or no SQL column or data API field appears, HALT `blocked` with `intent gap: ocuChasedTime cannot be declared through the data model API` and the evidence. Never work around it (U-179 condition).
2. `src/OcuDocket/Ops/CustomObjectDeclaration.cls` -- in `Apply`, a not-found object whose `ObjectName` does not start with `Ocu` returns `$$$ERROR($$$GeneralError, <NotOursMessage with {name}>)` and never calls `Create`. Add `Parameter NotOursMessage`. Fix the class doc ("A missing object is created" applies only to an `Ocu` object). -- DW-425, spine "Product-side names".
3. `src/OcuDocket/Ops/ChasedTimeAttribute.cls` (new) -- `Extends OcuDocket.Ops.CustomObjectDeclaration`, `Step = "0"`, `ObjectName = "SupplyShipment"`, `Parameter AttributeName = "ocuChasedTime"` (the ONE constant that ObjectScript code and tests use), a Description with no hyphen, and an XData Attributes holding the one attribute of the Always list. Extends the sibling, does not copy it.
4. `src/OcuDocket/Ops/Installer.cls` `Remains()` -- skip a declaration whose `ObjectName` does not start with `Ocu`, so the pinned text is unchanged.
5. `src/OcuDocket/Text/PackList.cls` (new) -- `Extends OcuDocket.Text.Catalog`, `Prefix = "pack-list"`, `Step = "3"`. Entries: `pack-list.group.ship` "Ship", `pack-list.group.wait` "Wait", `pack-list.line.one` "line", `pack-list.line.many` "lines", `pack-list.column.{store,basket,quantity,requested-ship-date,revenue}` "Store", "Basket", "Quantity", "Requested ship date", "Revenue". `ClassMethod Rendered(record As %DynamicObject)` works as follows:
   - A record with no `packList` key is returned as it is.
   - Otherwise it returns a copy of the record with `packList` rendered into the contract shape. The input shape is in its doc comment: `columns {units, revenuePerUnit}` hold catalog keys that `Renderer.Has`; `groups {ship, wait}` each hold `{count: integer >= 0, revenue: money string}`; `lines[]` each hold `{group: "ship"|"wait", store, basket: non-empty strings, quantity, units: integers >= 0, requestedShipDate: a real YYYY-MM-DD, revenue, revenuePerUnit: money strings >= 0}`; a group's count equals its lines.
   - When the pack list cannot be rendered, it returns a text that names the field (matrix row 3).
   - The figures come only from `Formatter`. Columns follow the same key-rendering pattern as `Shape.RowsOf`.
6. `src/OcuDocket/Flow/Action.cls` L140 -- `If $IsObject(record) Do entry.%Set("record", ##class(OcuDocket.Text.PackList).Rendered(record))`. Update `EntryOf`'s doc comment. No other edit (U-178).
7. `src/OcuDocket/Flow/Lists.cls` `TableRows` -- add `ocuChasedTime` to the `SC_Data.SupplyShipment` column list only (grant). `python/ocudocket_io/tables.py` -- add `"ocuChasedTime": "ChasedTime"` to `COLUMNS["SC_Data.SupplyShipment"]`, add `"SC_Data.SupplyShipment": ("ChasedTime",)` to `OPTIONAL`, and update the module doc. Update `python/tests/test_readers.py` and `test_agreement.py` to pin both.
8. `contract/log.json` -- add schemas `LogRecord` (object, `additionalProperties: true`, optional `packList`), `PackList` (`columns`, `groups`, `lines`), `PackColumns` (7 required strings named as the line fields), `PackGroups` (required `ship`, `wait`), `PackGroup`, `PackLine` (group enum plus the 7 fields), `PackMoney`, `PackCount`, `PackDate`. Add the optional `record: LogRecord` to `LogEntry`. Add a new `listLogEntries` example `with-pack-list`: one done entry whose record is exactly what `Rendered` gives for PackListTest's fixed input, with headings that name a part no `expected/` file names.
9. `contract/decisions.json` -- add the optional `record` ($ref `log.json#/components/schemas/LogRecord`) to `SettledDecision`. Reword `Row`'s description: a shipment on the way carries its estimated arrival as a date cell, an overdue one the fixed text cell "longer than any delivery on record" (text == value), and a chased one `chasedAt`, never inside a sentence. Add a `getDecisionRows` example `shipments-on-the-way` showing all three. `contract/codes.json` -- the `invalid-minimum-days` description becomes "A minimum days that is not a whole number of 0 or more, or, for the minimum days setting, one other than 21, 14, 7 and 0." (E16 B-2; the user sentence is unchanged).
10. `src/OcuDocket/Test/Store/DecisionLogTest.cls` `Record()` -- rename its `packList` key to `lots` (it stays an arbitrary plain-data record, so it fits `LogRecord`). `ci/tier2/log.test.sh` -- stop removing `record`, validate the whole answer against `listLogEntries`, and update the header.
11. `ci/tests/contract-step-3.test.sh` (new, tier 1) -- pins the following:
    - `LogEntry.record` and `SettledDecision.record` → `LogRecord`; `PressAnswer` has no `record`.
    - The `PackList` shape: groups ship and wait required; the eight line fields; the money pattern; integer counts; `format: date`. Each `Pack*`/`LogRecord` schema is declared once, in `log.json`.
    - The `shipments-on-the-way` example holds a date cell, the exact fixed-text cell and a `chasedAt` instant.
    - The `invalid-minimum-days` description text.
    - Outside tests, `ocuChasedTime` appears in `src/` only in `ChasedTimeAttribute.cls` and the `Lists.cls` statement, and in `python/` only in `tables.py` (AD-11's one writer is reached through a plan).
12. `src/OcuDocket/Test/Text/PackListTest.cls` (new, tier 2) -- matrix rows 1-3 against `Rendered` and `Action.EntryOf`, with steps saved, set to "0 1 2a 3" and put back (the LogAreaTest pattern). It holds the fixed input that the contract example mirrors.
13. `src/OcuDocket/Test/Ops/ChasedTimeAttributeTest.cls` (new, tier 2) -- covers the following:
    - The declaration is loaded at step 0, rank 2, and its XData attribute name equals `AttributeName`.
    - The installed definition holds the attribute's shape; `Apply` again adds nothing (repeat install).
    - DW-425: a `ClassFixture` probe declaration named `ZzNotOurs...` is refused with `NotOursMessage`, and `Definition` stays not-found.
    - `Remains()` holds no `SupplyShipment`.
    - On a fresh install no supply shipment has an `ocuChasedTime` (SQL count 0).
    - DW-426 (matrix rows 4-5 on direct PATCHes): the field name comes from `AttributeName`, the SQL is constant text, and the field is put back to null.
14. `src/OcuDocket/Test/Flow/PackListEntryTest.cls` (new, tier 2). `ClassMethod Sample()` applies the test-only plan of matrix row 4 through `Executor.Apply(plan, Clock.Now())`, builds the entry with `Action.EntryOf` and writes it with `DecisionLog.Write`. It returns `{ids, uid, at, record, error}`. Its test does the following, then puts the shipment back to null and removes the entry:
    - dispatches `GET /v1/log`;
    - asserts the entry's record equals `Rendered`'s output;
    - asserts the shipment reads `at` by `DataApi.Get`, by SQL and in `Lists.TableRows("SC_Data.SupplyShipment")`.
15. `ci/tier2/pack-list.test.sh` (new) -- runs on the tier's stack (`OCD_TIER_*`):
    - restores first;
    - in a session, sets steps "0 1 2a 3" and runs `PackListEntryTest.Sample()`;
    - `curl /v1/log`, then validates the whole answer (record kept) with `ci/contract.py validate contract/log.json listLogEntries 200`, and checks that the entry's record equals the sample's;
    - restores on exit; prints `pack_list_fails=<n>`.
16. Run `cd web && node tools/generate.mjs`, then `--check`; run `python3 -I ci/contract.py check`. If `python3 -I ci/signature.py check` names a new public member of an open seam, add its line to `ci/seams.txt` (this story is the contract story).

**Acceptance Criteria:**
- Given the contract changes, when `ci/contract.py check`, `contract-step-3.test.sh` and the web example tests run, then a log entry and a settled decision can carry a `record` with the pack list, `PressAnswer` cannot, and every example fits its schema. That pack list has two groups (ship and wait), each with name, count and revenue, and lines with the eight fields, where money is a two-place decimal string, units and lines are integers, dates are `YYYY-MM-DD`, and every figure is a `{text, value}`.
- Given a pack-list record from a plan, when `EntryOf` builds the entry, then every figure's text is the one `Text.Formatter` gives, the headings and group names are the catalog's, the lines keep the plan's order, and a malformed pack list makes the entry check refuse the entry before anything is applied.
- Given the contract's `Row`, when a shipment on the way is described, then the estimated arrival is a date cell, the overdue text is a text cell, and the chased time is the existing `chasedAt` instant, with no Epic 11 file changed.
- Given a fresh install, a repeat install (`reload`) and a `restore` on one throwaway stack, when ChasedTimeAttributeTest and ReadersTest run after each, then `ocuChasedTime` exists once, with its declared shape, on `SupplyShipment`, no shipment has a chased time after the load, and the instance and CSV readers agree, with the instance reader giving `ChasedTime` and the CSV reader none.
- Given a test-only plan that sets `ocuChasedTime` to `@now` and carries a pack list, when the executor applies it and the entry is written, then `GET /v1/log` serves the rendered pack list and the answer validates against `listLogEntries`, and the shipment reads back the entry's instant by GET, by SQL and through `TableRows` (DW-426).
- Given a misspelled field in a PATCH, when the product answers 2xx, then the read-back shows the drop (DW-426). Given a declaration of a non-`Ocu` object that is not found, when the installer applies it, then it stops with `NotOursMessage` and creates nothing (DW-425).
- Given the `ci/tier2/log.test.sh` run, when the log serves the sample's record, then the record is validated with the rest of the answer, not removed.
- Given `contract/codes.json`, when `contract-step-3.test.sh` runs, then `invalid-minimum-days`' description also covers a minimum days other than 21, 14, 7 and 0, and `Text/Common.cls` is unchanged (E16 B-2).

### Review Findings

Code review 2026-12-10 (follow-up review, full tier, four layers). Each finding: severity, fix-risk, footprint, spec-status.

Decided in review: (1) a part heading in a plan's pack list may be a catalog key or `{key, params}`, whose params are the strings that fill the entry's placeholders (such as the part's name), so the kind's catalog can hold "{part} needed"; the bare key form is unchanged and the output shape is unchanged. (2) A pack list's money input is a two-place decimal string, as everywhere else; this replaces Implementation Notes "Decided in-stage" 4 (0 to 6 places, rounded). (3) A `%DynamicObject` property set to `""` holds `{}`, so `PackListEntryTest.OnAfterOneTest` cleans only a sample that has `ids` (measured on the review stack).

- [x] [Review][Patch] [med] The "no shipment has a chased time" count binds `""` as SQL NULL, so `ocuChasedTime <> ?` is never true and the count is always 0 (measured on slot A: `<> ?` with `""` gives 0 rows, `<> ''` gives every row) [src/OcuDocket/Test/Ops/ChasedTimeAttributeTest.cls:146] — fix-risk low (constant text `<> ''`, U-130), in-story, clear
- [x] [Review][Patch] [med] A part heading cannot carry the part's name: `Text.PackList.Columns` renders the plan's two part keys with no params, so "Candy canes needed" (UX-DR104, Story 22.3's AC) can come only from a fixed string per part, and a key with a placeholder fails as the whole field `packList` [src/OcuDocket/Text/PackList.cls:Columns] — fix-risk low (a heading may also be `{key, params}`; the bare key path is unchanged), in-story, clear (decided in review, see Decisions)
- [x] [Review][Patch] [med] `PackListEntryTest` never checks its put-back of the chased mark, and both fallback cleanups drop the put-back status, so a failed put-back turns a later class (ReadersTest, ChasedTimeAttributeTest) red [src/OcuDocket/Test/Flow/PackListEntryTest.cls:Clean; src/OcuDocket/Test/Ops/ChasedTimeAttributeTest.cls:OnAfterOneTest] — fix-risk low, in-story, clear
- [x] [Review][Patch] [med] `PackListTest` pins the pack-list and stop-buying catalog wording word for word (`Expected()`, the headings assertion), which the Conventions row "Catalogs" allows only for Fixed strings (UX-DR154 lists none of them) [src/OcuDocket/Test/Text/PackListTest.cls:Expected] — fix-risk low (the catalog strings come from the Renderer), in-story, clear
- [x] [Review][Patch] [low] A pack list's money input accepts 0 to 6 decimal places and the formatter rounds it, against the two-place money convention (Conventions "Money and counts", `items` money) [src/OcuDocket/Text/PackList.cls:MoneyFigure] — fix-risk low, in-story, clear
- [x] [Review][Patch] [low] The installed-definition test does not pin `required` and `isCustom` of the declared shape [src/OcuDocket/Test/Ops/ChasedTimeAttributeTest.cls:118] — fix-risk low, in-story, clear
- [x] [Review][Patch] [low] `contract-step-3.test.sh` does not pin `PackList.columns`/`groups`/`lines` and `PackGroup.count`/`revenue` to their schemas, nor `additionalProperties: false` of the `Pack*` schemas (a mutant of each stayed green) [ci/tests/contract-step-3.test.sh:(b)] — fix-risk low, in-story, clear
- [x] [Review][Patch] [low] Three malformed pack lists have no case: a null `packList`, a `packList` that is not an object, a line that is not an object [src/OcuDocket/Test/Text/PackListTest.cls:TestAMalformedPackListGivesATextThatNamesTheField] — fix-risk low, in-story, clear
- [x] [Review][Patch] [low] Doc comments not updated for a declaration that only adds attributes to a product object: the `CustomObjectDeclaration` class doc and `Installer.Remains` [src/OcuDocket/Ops/CustomObjectDeclaration.cls:1; src/OcuDocket/Ops/Installer.cls:150] — fix-risk low, in-story, clear
- [x] [Review][Patch] [low] `pack-list.test.sh` leaves its scratch folder on its two early exits, before the EXIT trap [ci/tier2/pack-list.test.sh:18] — fix-risk low, in-story, clear
- [x] [Review][Patch] [low] `python/tests/test_items.py` presents an array under `packList` as "a pack list", a shape `Text.PackList` now refuses (the sibling `DecisionLogTest.Record()` was renamed for the same reason) [python/tests/test_items.py:748] — fix-risk low, footprint extension (not held), clear
- [x] [Review][Defer] [low] `contract-step-3.test.sh` pin (e) will flag the first plan module under `python/ocudocket` that names `ocuChasedTime` (Story 23.2's short-today plan, Stories 26.1/26.2's chase plan) [ci/tests/contract-step-3.test.sh:(e)] — deferred: spec-bound (Task 11 fixes the scan to `tables.py` in `python/`); `by-design`, the pin's message names the file to add to `ALLOWED` (DW-576)
- [x] [Review][Defer] [low] `Lists.TableRows` on an instance whose code is newer than its install reads `ocuChasedTime` before `RunDeclarations` adds it (SQLCODE -29) [src/OcuDocket/Flow/Lists.cls:344] — deferred: the reload window, DW-564 (occurrence appended)

**Rejected (one line each):**
- low: the refusal cause loses the field path (Blind, Edge) — Decided in-stage 3; the cause is Epic 10's `Check`, outside the grant; `Rendered`'s text names the field and `PackListTest` pins it.
- low: the catch-all maps an unexpected runtime error to the field `packList` (Blind) — the entry is still refused with nothing applied; the one reachable Renderer error, a placeholder heading, is now named by its field (patch 2).
- low: no `ocu` guard on an attribute added to a product object (Blind) — no declaration adds one; a guard adds branches; `ChasedTimeAttributeTest` pins the `ocu` prefix of the one attribute.
- low: the AD-11 scan does not see a writer through `$Parameter(..., "AttributeName")` (Verification gap) — the scan is a tripwire; AD-11 keeps the executor the only writer, and no story plans an ObjectScript writer.
- low: `ChasedTimeAttribute`'s `Description` parameter is never used (Blind, Acceptance) — it says what the object is, as the base class documents; the class doc says no object is created.
- low: `Clean` puts a chased mark that existed before the test to null (Edge) — the tests run on a throwaway stack where no shipment is chased (asserted); keeping a prior value adds state.
- false: a pack list while step 3 is off is refused (Edge) — a plug-in of a step that is off is not loaded (AD-23), and only step 3 kinds give a pack list.
- low: `items.check_plan` does not check the pack list's shape (Edge, Verification gap) — `Text.PackList` is the one validator; a second in Python would be a second source of truth; a malformed one takes the failed path with nothing applied (DW-570 owns the Approve/Confirm test).
- false: a group's revenue is not checked against its lines (Edge) — AD-4 and the spec's Never: the server adds nothing up.
- false: a canonical `.5` revenue is refused (Edge) — plans give two-place decimal strings (`items` money; patch 5 requires it).
- false: a definition with no `attributes` array raises in `AddMissing` (Edge) — the measured `SupplyShipment` definition lists attributes, and `AddMissing` is unchanged Epic 1 code.
- low: an existing attribute of another shape is not compared (Edge) — AD-13: a changed shape needs a fresh instance; unchanged `AddMissing`; a guard adds branches.
- low: `Remains` omits the attribute left on the product object (Edge) — Task 4: the pinned `Remains` text is unchanged (held install-tier scripts).
- false (for this story): `SettledDecision.record` is never sent (Edge) — U-180: Story 22.3.
- low: the `invalid-minimum-days` description omits a cutoff past the last date (Edge) — Task 9's exact text (E16 B-2); an extreme input.
- false: `tables.py` claims both readers read the column (Edge) — L18 is `OPTIONAL`; the docstring says the CSV files carry no such header.
- low: the DW-426 misspelled-field assertions hold either way (Verification gap) — ruling DW-426 (b), binding: the test asserts the invariant either way; the real-name read-back and the `AttributeName` mutation pin our spelling; the inequality can fail for an `AttributeName` of 8 characters or fewer.
- low: AC 4's repeat install and AC 5's `TableRows` read-back have no own mutation (Verification gap) — Rule 19 asks one demonstrated mutation per AC, and AC 4 and AC 5 have theirs; patch 1's mutation is recorded under Verification.
- false: QA's `PackListTest` cases are not committed (Acceptance) — the lead commits QA's tests; a review stage does not commit.
- low: the spine row "Rows clock-time field" says `chasedAt` is served by step 3 (Story 22.2) (Acceptance) — Story 22.2 is step 3's contract story that adds the attribute and the reader column; serving is in Stories 26.1/26.2's ACs; a spine edit is the lead's.

## Spec Change Log

- 2026-12-10 (lead): orchestrator rulings 1-5 applied (vetoes U-178, U-179 and U-180; the ordering and DW-426 (b) as decide rulings); DW-564 and DW-565 filed (low, burndown); the E13 labels and the settled-decision record moved to Story 22.3; spine Conventions "Log entry record" amended (U-178); status reset to draft for the re-plan.

## Review Triage Log

### 2026-12-10 - Review pass
- verdicts: 28 findings - high 0, medium 2, low 12, false 14, maybe-false 0
- findings:
  - `[low]` `[reject]` Blind: Installer.Remains omits the attribute left on a product object - Task 4 of the spec orders exactly this (the pinned Remains text is unchanged, held install-tier scripts pin it); a failed install leaves a harmless String attribute that a repeat install finds.
  - `[low]` `[reject]` Blind: a malformed pack list loses its field path in the refusal cause - Decided in-stage 3 of the spec: the text is the record, the entry check gives its existing cause; an owner of that cause is Epic 10's Check, out of the grant.
  - `[low]` `[reject]` Blind: python check_plan test still uses an array pack list - check_plan checks plain data only and the example is opaque data to it; no behavior depends on it.
  - `[false]` `[reject]` Blind: settled decision record has no runtime coverage - the server side of the settled decision record is Story 22.3 (U-180).
  - `[false]` `[reject]` Blind: money normalization is untested - Formatter.Parts always scales to two places (a whole number gets .00), so the input forms never reach the contract's two-place pattern unnormalized.
  - `[false]` `[reject]` Blind: revenue is not cross-checked against its lines - AD-4: the plan supplies the figures, the server adds nothing up (spec Always, Never).
  - `[low]` `[patch]` Blind: pack-list.test.sh leaves its scratch folder - cleanup now removes it, as log.test.sh does.
  - `[false]` `[reject]` Blind: Sample can hide the failure through undefined result or cause - Executor.Apply sets result and cause to "" before anything else.
  - `[low]` `[reject]` Blind: the Ocu prefix check is written twice - two one-line checks in two classes with their own tests; a shared helper is more surface than the duplication.
  - `[low]` `[reject]` Blind: one long docstring line in tables.py - cosmetic.
  - `[medium]` `[patch]` Edge: non-ASCII digits pass the \d check - ICU \d matches any Unicode digit; the three patterns in Text.PackList are now [0-9] and PackListTest has a case (non-ASCII digit revenue) that was red with the old pattern.
  - `[false]` `[reject]` Edge: a DecisionLog.Write caller that skips EntryOf could store a raw pack list - every writer (Approve, Confirm, Failed) builds its entry with EntryOf, and DecisionLog is Epic 10's, out of the grant.
  - `[low]` `[reject]` Edge: test teardown wipes a prior chased mark - the tests run only on a throwaway stack whose dataset holds no chased mark (a test asserts it).
  - `[false]` `[reject]` Edge: Remains with no Ocu objects - the loaded Ocu declarations are never zero.
  - `[false]` `[reject]` Edge: the readers fail where the column does not exist yet - the install declares it (step 0) before the first table read; the saved-copy window is DW-564 by the orchestrator ruling.
  - `[false]` `[reject]` Edge: the example headings are generic - the spec asks for headings no expected/ file names; Units and Value from the stop-buying catalog name no part.
  - `[medium]` `[patch]` Verification gap: the with-pack-list example is not tied to what Rendered gives - pack-list.test.sh now compares the contract example's record with the served record (mutation recorded).
  - `[low]` `[defer]` Verification gap: malformed pack list not driven through Approve and Confirm - Epic 10's order of EntryOf, Check and the executor is unchanged; first producer story can add the case (deferred item).
  - `[low]` `[reject]` Verification gap: AC mutations are not literal mutation: lines and some pins have none - the Mutations block and Implementation Notes name one applied mutation per AC.
  - `[low]` `[reject]` Verification gap: static fixture pins cannot fail from a behavior change - contract text pins are the AC; the producers are Stories 23.1 and 26.1.
  - `[low]` `[reject]` Verification gap: DW-426 test asserts an invariant that holds in both product behaviors - the AC is conditional and the product refused the PATCH; the real-name read-back and the AttributeName mutation guard our spelling.
  - `[low]` `[patch]` Verification gap: the pack-list.test.sh cleanup restores then opens a session without waiting - cleanup now waits for the status call after the restore.
  - `[false]` `[reject]` Verification gap: AD-11 scan only looks at cls and py - the scan is the spec's Task 11 (src/ and python/); a writer through the parameter still names ChasedTimeAttribute, which is allowed.
  - `[false]` `[reject]` Verification gap: TestNoSupplyShipmentHasAChasedTime depends on a fresh install - the spec's Task 13 states exactly this check, and the tier restores first.
  - `[false]` `[reject]` Intent audit: plan-to-entry path is exercised by hand-called seams - descriptive; Task 14 builds the entry through Action.EntryOf as the spec orders, and Action.Log passing the plan's record is Epic 10's tested path.
  - `[false]` `[reject]` Intent audit: the refusal ordering is not shown through Approve - same as the deferred item.
  - `[false]` `[reject]` Intent audit: CSV reader carries no column - the AC says the CSV reader gives none.
  - `[false]` `[reject]` Intent audit: DW-426 misspelled-field branch passes both ways - same as the verification-gap row.

## Design Notes

**Architecture decisions:**
- AD-1: the rules core is untouched, and `Text.PackList` is in ObjectScript.
- AD-3: the chased time comes only through `@now`, from `Clock.Now()`.
- AD-4: the plan supplies the group counts and revenues, and the server adds none.
- AD-11: only the executor writes `ocuChasedTime` after the load, and the plan's record goes with its entry.
- AD-13: a permanent attribute that only the installer creates; the pack list is kept with its log entry.
- AD-14: contract first, generated types, no drift.
- AD-15: one formatter; a clock time is its own field.
- AD-23: the contract story; the owned files it edits are listed below.
- AD-28: the pack list is the step 3 block.
- Conventions: "Product-side names" (only `Ocu*` objects are created, which is DW-425) and "Log entry record" (amended, U-178).
- No AC contradicts an AD.

**Owner condition (U-179, kept 2026-12-10):** `ocuChasedTime` is declared only through the product's supported custom-attribute route, `OcuDocket.Product.DataModel` (the data model API), as `CustomObjectDeclaration` uses it. No `SC.*` source and nothing under `irislib/` is edited. If that route cannot make the attribute (Task 1), the story stops; it does not work around.

**TableRows ordering (orchestrator condition 2), traced (ruling 2 accepted):**
- `Install`: `CheckFigures` (Installer.cls:94) reads only `expected/`, and `Dataset.Decide` only counts rows. `RunDeclarations` (L98) creates the attribute (rank 2) before `Dataset.Load` (L99) and `CompareFigures` (L100), which is the first table read. A repeat install adds nothing (`AddMissing`).
- After the install: the first recompute and reconcile come from `AfterInstall.SendInstallCommands`. The reconciler reads only the head objects (`AfterInstall.CountRows`).
- The saved copy is taken after the install, so it holds the attribute. A restore (`reset.sh`, `ci/stack.sh restore`, the demo's reset) puts back a copy that has it.
- `ci/stack.sh reload` over a copy taken before this story lacks the attribute until `RunDeclarations` runs. That brief window is DW-564, not this story's.
- All of this holds only with `Step = "0"`. The proof is the Verification stack sequence.

**Decided in-stage:**
1. The groups and columns are objects with required keys, not arrays, because `ci/contract.py` has no `minItems`, so "two groups" and "seven headings" can be checked. Counts are `{text, value: integer}` (the AC's "integers"), not the string-valued common `Figure`.
2. The plan supplies the five generic headings' keys implicitly (`Text.PackList`'s catalog) and the two part headings' keys itself (`columns.units`, `columns.revenuePerUnit`, the kind's catalog), since they name the part. The group's count text is "N lines". The screen lays out "Ship: 131 lines" from `name` and `count.text` (Story 22.3).
3. A malformed pack list makes `Rendered` return a text, not throw. The one `EntryOf` line then cannot raise inside Approve or Confirm, and the existing entry check refuses the entry before the executor runs. The failed entry has no record.
4. `PackList` is a catalog class with `Step = "3"`, so its keys exist only where step 3 is on. Only step 3 plans carry a pack list, and the tests set the steps themselves, so a plain `ci/stack.sh up` (as `ci/tier.sh` runs) is enough.
5. "One shared constant" (ruling 4) is `ChasedTimeAttribute.AttributeName` for every ObjectScript PATCH and GET. The SQL statements (U-130: constant text) and `tables.py` (Python cannot read the parameter) hold the literal. A different literal fails loudly (SQLCODE -29 or a reader disagreement), and the Task 11 scan allows the name in no other source.
6. "A test-only plan" is a plan built by the test class and applied through `Executor.Apply`. Planting the `zz-test-*` plug-ins (which needs a restart) is not used.
7. `DecisionLogTest.Record()`'s key is renamed (`packList` → `lots`). Its array shape would contradict the new `PackList` schema, and the opaque-block tests do not depend on the key.
8. The declaration class is `OcuDocket.Ops.ChasedTimeAttribute`, with Description "The time the shipment was marked chased, an instant in UTC" (no hyphen).

**Extend, don't copy (Rule 2):** `ChasedTimeAttribute` extends `CustomObjectDeclaration`. `Text.PackList` uses `Formatter` and `Renderer`, and follows `Shape.RowsOf`'s key-to-heading pattern without copying `Shape.FigureOf`: its fields have fixed types, so it calls the formatter method of each field directly. The tests reuse `DecisionLogTest.Remove`, `Test.Api.Capture.Dispatch`, `ClassFixture` and the `DataApiTest` and `SqlRow` patterns.

**Owned files edited (AD-23) and footprint extensions (Rule 11, report to the lead):**
- Owned by this epic: `contract/{log,decisions,codes}.json`.
- Owned file the AC names: `python/ocudocket_io/tables.py`.
- Outside the footprint, not held: `src/OcuDocket/Ops/CustomObjectDeclaration.cls` (DW-425), `src/OcuDocket/Ops/Installer.cls` (`Remains`), `src/OcuDocket/Flow/Action.cls` (the one line, U-178), `src/OcuDocket/Test/Store/DecisionLogTest.cls` (`Record`), `ci/tier2/log.test.sh`, `python/tests/test_{readers,agreement}.py`, `ci/tests/contract-step-2a.test.sh` (only if a new example changes what it pins), and `ci/seams.txt` (only if needed).
- Held, under the grant: `src/OcuDocket/Flow/Lists.cls` `TableRows`, the SupplyShipment statement only.

**Integration (Rules 1, 2):**
- Integration ACs: AC 5 (Epic 10's executor, `DecisionLog` and the `Log` area serve a rendered pack list, validated over HTTP) and AC 4 (ReadersTest and ListsReaderTest read the new column).
- Consumed-by:
  - Story 22.3: the `pack-list` component reads `record.packList` from `GET /v1/log`, and serves the settled decision's `record`.
  - Story 23.1/23.2: the short-today plan returns `logRecord.packList` in `Text.PackList`'s input shape.
  - Story 26.1/26.2: the chase job's plan sets `ocuChasedTime` to `@now`, and its rows carry `chasedAt` from the reader's `ChasedTime`.
- Consumes: Epic 10's `Executor`, `Action.EntryOf`, `DecisionLog` and `Api.Log`; Epic 1's `CustomObjectDeclaration`, `DataModel`, `DataApi` and readers; Epic 11's `chasedAt`.

**Ledger (Rule 17):** DW-425 is addressed by Tasks 2 and 13 (matrix row 6, AC 6). DW-426 is addressed by Tasks 13 and 14 (matrix rows 4-5, ACs 5-6). Neither is declined.

## Verification

All commands run from the working directory, with `TMPDIR` set to the session scratchpad. Each command is one foreground call with `timeout: 600000`.

**Commands:**
- (loop) `cd python && python3 -B -m unittest tests.test_readers tests.test_agreement tests.test_reference_figures tests.test_lots_source` -- expected: OK.
- (loop) `python3 -I ci/contract.py check && bash ci/tests/contract-step-3.test.sh && bash ci/tests/contract-step-2a.test.sh && bash ci/tests/contract-content.test.sh` -- expected: rc 0, no FAIL.
- (loop) `cd web && node tools/generate.mjs && node tools/generate.mjs --check && node --test tools/` -- expected: no drift; every tool test passes.
- (loop) `python3 -I ci/catalogs.py check` -- expected: no finding.
- (once) `bash ci/tests/python-unit.test.sh` -- expected: one PASS line.
- (once) `bash ci/static-checks.sh` -- expected: rc 0 (the AD-1 scan, `ci/clock.py`, `ci/signature.py check`).
- (once) On ONE throwaway stack (first `docker compose ls -a | grep ocd-epic-22` must be empty; `OCD_STACK_ROOT` = the scratchpad; `bash ci/stack.sh up --name s222` from the working tree, with `OCD_STACK_CAP=8` for that one call only if it refuses at the cap):
  - First do Task 1's gate.
  - Then run one class per call through `ci/stack.sh session --name s222` in `SC` with the unit-test manager, in this order: `OcuDocket.Test.Ops.ChasedTimeAttributeTest`, `OcuDocket.Test.Text.PackListTest`, `OcuDocket.Test.Flow.PackListEntryTest`, `OcuDocket.Test.Rules.ReadersTest`, `OcuDocket.Test.Flow.ListsReaderTest`, `OcuDocket.Test.Product.DataModelTest`, `OcuDocket.Test.Ops.CustomObjectDeclarationTest`, `OcuDocket.Test.Ops.InstallerTest`, `OcuDocket.Test.Store.DecisionLogTest`, `OcuDocket.Test.Api.LogAreaTest`, `OcuDocket.Test.Ops.FigureGateTest`.
  - Then run `bash ci/tier2/log.test.sh`, then `bash ci/tier2/pack-list.test.sh`, each with `OCD_TIER_STACK=s222`, `OCD_TIER_URL` set to the `url=` value that `ci/stack.sh up` (or `ci/stack.sh info --name s222`) printed, and `OCD_TIER_ROOT=~/git/contests/contest-50/OcuDocket/.worktrees/epic-22`.
  - Then `bash ci/stack.sh reload --name s222`, then ReadersTest and ChasedTimeAttributeTest; then `bash ci/stack.sh restore --name s222`, then ReadersTest.
  - Then `bash ci/stack.sh down --name s222`.
  - Expected: each class total equals its Test methods with 0 failed; each script prints 0 fails; `docker compose ls -a | grep ocd-epic-22` is empty at the end.
- (once) Run the ApproveTest, ConfirmTest and ExecutorTest classes on the same stack before it goes down, to show the `EntryOf` line regresses nothing -- expected: 0 failed. The full tier 2/3 runs are the lead's.

**Mutations (Rule 19, one per AC; each applied, observed red, reverted byte-identical):**
- AC 1: `PackCount.value` typed `string` → `contract-step-3.test.sh` and `pack-list.test.sh` red.
- AC 2: `Rendered` uses the raw money value as `text` → `PackListTest` red.
- AC 3: the date cell dropped from `shipments-on-the-way` → `contract-step-3.test.sh` red.
- AC 4: `ocuChasedTime` dropped from `tables.COLUMNS` → `test_readers` and `test_lots_source` red; `ChasedTimeAttribute.Step = "3"` → `ChasedTimeAttributeTest` red.
- AC 5: the `EntryOf` call reverted to storing `record` raw → `PackListEntryTest` and `pack-list.test.sh` red.
- AC 6: `AttributeName = "ocuChaseTime"` → the DW-426 read-back red; the `Ocu` guard removed from `Apply` → the DW-425 test red.
- AC 7: `record` removed from `LogEntry` → `log.test.sh` red.
- AC 8: the old `invalid-minimum-days` description restored → `contract-step-3.test.sh` red.
- AC 2 (review pass): `Text.PackList` money pattern back to `\d` → `PackListTest` red (non-ASCII digit case, 2 asserts); reverted from the repo file, checked green.
- AC 5 (review pass): one heading of the `with-pack-list` example changed → `ci/tier2/pack-list.test.sh` red ("the contract example is not what the server renders"); `contract/log.json` restored with cp and cmp.

**QA stage 1 (2026-12-10): mutations re-applied by the QA stage on stack q222 (tier 2) and on the tree (tier 1); each observed red, reverted with `git checkout --` and checked with `git status --short`:**
- mutation: AC 1, `PackCount.value` typed `string` in `contract/log.json` → `ci/tests/contract-step-3.test.sh` red ("PackCount value is an integer") and `ci/tier2/pack-list.test.sh` red (answer does not validate against `listLogEntries`)
- mutation: AC 2, `Text.PackList.MoneyFigure` uses the raw value as `text` → `OcuDocket.Test.Text.PackListTest` red (`TestAPackListIsRenderedToTheContractsShape`, `TestEntryOfRendersThePackListOnceAndTheCheckAcceptsIt`; 2 methods)
- mutation: AC 2 (malformed input, QA cases), the non-empty check dropped from `PackList.Text` → `PackListTest.TestAMalformedPackListGivesATextThatNamesTheField` red (case "store empty")
- mutation: AC 3, the date cells of `shipments-on-the-way` replaced by text cells → `ci/tests/contract-step-3.test.sh` red ("shipments-on-the-way holds a date cell")
- mutation: AC 4, `ocuChasedTime` dropped from `tables.COLUMNS` → `python/tests` `test_readers` (2), `test_agreement` (1), `test_lots_source` (2) red
- mutation: AC 4, `ChasedTimeAttribute.Step = "3"` → `OcuDocket.Test.Ops.ChasedTimeAttributeTest.TestTheDeclarationIsLoadedAtStepZeroWithItsOneAttribute` red
- mutation: AC 5, `Action.EntryOf` stores `record` raw → `OcuDocket.Test.Flow.PackListEntryTest` red (served record is not the rendered one) and `PackListTest` red (2 methods)
- mutation: AC 6, `ChasedTimeAttribute.AttributeName = "ocuChaseTime"` → `ChasedTimeAttributeTest` red (`TestAMisspelledFieldChangesNothingAndTheRealOneReadsBack`, name test, definition test) and `PackListEntryTest` red
- mutation: AC 6 (DW-425), the `Ocu` guard removed from `CustomObjectDeclaration.Apply` → `ChasedTimeAttributeTest.TestADeclarationOfAnObjectThatIsNotOursAndMissingIsRefusedAndCreatesNothing` red ("the stop message that names the object")
- mutation: Task 4, the `Ocu` skip removed from `Installer.Remains` → `ChasedTimeAttributeTest.TestADeclarationOfAnObjectThatIsNotOursAndMissingIsRefusedAndCreatesNothing` red ("does not name the probe", "nor the product's own object")
- mutation: AC 7, `record` removed from `LogEntry` in `contract/log.json` → `ci/tier2/log.test.sh` red (`$.data[4].record: additionalProperties`)
- mutation: AC 8, the old `invalid-minimum-days` description restored → `ci/tests/contract-step-3.test.sh` red ("invalid-minimum-days also covers a minimum days other than 21, 14, 7 and 0")
- QA run on q222 (fresh install, then `reload`, then `restore`): ChasedTimeAttributeTest 5/5, PackListTest 5/5, PackListEntryTest 1/1, ReadersTest 1/1, ListsReaderTest 1/1; after `reload` ReadersTest, ChasedTimeAttributeTest, PackListTest; after `restore` ReadersTest, ChasedTimeAttributeTest, PackListEntryTest, PackListTest all 0 failed; `log.test.sh` and `pack-list.test.sh` 0 fails; the stack is down.
- (QA) `src/OcuDocket/Test/Text/PackListTest.cls` extended (no new file): six more malformed pack lists in `TestAMalformedPackListGivesATextThatNamesTheField` (empty store, group revenue text, wait group missing, negative group count, extra key on a line, extra key on the pack list), each naming its field.

**Code review (2026-12-10): patched tests, on throwaway stack r222 (fresh install of the patched tree) and on the tree (tier 1); each mutant built as a scratch copy and compiled into the stack only, so the repository was never changed, then the tree's class compiled back and checked green:**
- mutation: AC 4 (no chased time after the load), one supply shipment given an `ocuChasedTime` after the install (the state an install that wrote it would leave) → `ChasedTimeAttributeTest.TestNoSupplyShipmentHasAChasedTimeAfterAFreshInstall` red ("no supply shipment has a chased time"); in the same state the old `<> ?` statement still counted 0. Put back to null → 5/5 green.
- mutation: AC 2 (part headings), `Text.PackList.Heading` renders the key without its params → `PackListTest.TestAPartHeadingFillsItsPlaceholdersFromItsParams` red.
- mutation: AC 2 (money input), the money pattern back to 0 to 6 optional places → `PackListTest.TestAMalformedPackListGivesATextThatNamesTheField` red (cases "revenue with three places", "group revenue with no places"; 4 asserts).
- mutation: hermeticity, `PackListEntryTest.Clean` skips the put-back → `PackListEntryTest` red ("and SQL reads it as NULL again").
- mutation: AC 1 (tier 1), `PackList.columns` and `PackGroup.revenue` set to any object and `PackLine.additionalProperties` removed → `ci/tests/contract-step-3.test.sh` red on the two new pins (its own mutants).
- Review run: `ChasedTimeAttributeTest` 5/5, `PackListTest` 6/6, `PackListEntryTest` 1/1 (its `OnAfterOneTest` fix compiled into the stack after the install), `ci/tier2/pack-list.test.sh` 0 fails; tier 1 `contract-step-3.test.sh` 21 PASS, `contract-step-2a` 31 PASS, `contract-content` 13 PASS, `ci/contract.py check` ok, `generate.mjs --check` current, `node --test tools/` 288 pass, `ci/catalogs.py check` ok, `ci/tests/python-unit.test.sh` 1275 tests pass, `ci/static-checks.sh` rc 0. The stack is down.

**Shared surfaces:**
- `contract/{log,decisions,codes}.json` schemas and examples (`ci/contract.py`, `contract-step-2a.test.sh`, `contract-content.test.sh`, `contract-examples.test.mjs`, `test_reference_figures`).
- The generated API types (`generate.mjs --check`).
- The text catalogs (`ci/catalogs.py`, the generated screen strings).
- `tables.COLUMNS` and `OPTIONAL`, and the `Lists.cls` statement (`test_readers`, `test_agreement`, held `test_lots_source`, ReadersTest, ListsReaderTest).
- The installer's custom-object declarations, their order and the `Remains` text (InstallerTest, CandidateDeclarationsTest, StepOneDeclarationsTest, DeclarationTest, the held install-tier scripts).
- `DecisionLogTest.Record()` (LogAreaTest, `ci/tier2/log.test.sh`).
- `ci/seams.txt`/`ci/signature.py`.
- Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The contract carries the pack-list block (`LogRecord`, `PackList` and its parts), an optional `record` on `LogEntry` and `SettledDecision` (not `PressAnswer`), the shipment-row description with a `shipments-on-the-way` example and the `with-pack-list` log example. `OcuDocket.Text.PackList` renders the plan's pack list once, at `Action.EntryOf`. `ocuChasedTime` is declared on `SupplyShipment` at step 0 through the data model API (`Ops.ChasedTimeAttribute`); a missing non-`Ocu` object is never created (DW-425); both dataset readers know the column.

**Files changed.** `contract/{log,decisions,codes}.json`; `src/OcuDocket/Text/PackList.cls` (new); `src/OcuDocket/Flow/Action.cls` (the one `EntryOf` line); `src/OcuDocket/Flow/Lists.cls` (the `SupplyShipment` column list only, granted); `src/OcuDocket/Ops/ChasedTimeAttribute.cls` (new), `CustomObjectDeclaration.cls`, `Installer.cls` (`Remains`); `python/ocudocket_io/tables.py`; `python/tests/test_{readers,agreement}.py`; `src/OcuDocket/Test/{Text/PackListTest,Flow/PackListEntryTest,Ops/ChasedTimeAttributeTest}.cls` (new) and `Test/Store/DecisionLogTest.cls` (`Record` key); `ci/tests/contract-step-3.test.sh`, `ci/tier2/pack-list.test.sh` (new) and `ci/tier2/log.test.sh`.

**Footprint extensions (outside the epic footprint, not held):** `Ops/CustomObjectDeclaration.cls`, `Ops/Installer.cls`, `Flow/Action.cls`, `Test/Store/DecisionLogTest.cls`, `ci/tier2/log.test.sh`, `python/tests/test_readers.py`, `python/tests/test_agreement.py`. Held, under the grant: `Flow/Lists.cls`. `ci/seams.txt` and `contract-step-2a.test.sh` needed no change.

**Review.** 28 findings from four layers: 4 patched (2 medium, 2 low), 1 deferred (low: an Approve or Confirm case with a malformed pack list, for the first producer story), 23 rejected with the reasons in the triage log. Patches: the three `Text.PackList` digit patterns are `[0-9]` (a non-ASCII digit passed `\d`), with a `PackListTest` case; `pack-list.test.sh` compares the contract example's record with the served record, waits for the status call after its closing restore, and removes its scratch folder. Patched counts by verdict: medium 2, low 2.

**Follow-up review recommended: true.** Two medium findings were patched in a first pass. The unverified risk: the patches were proved on a second throwaway stack by `PackListTest`, `PackListEntryTest` and `pack-list.test.sh` only, not by a re-run of the other shared-surface classes.

**Verification.** Loop commands (python unittests, `ci/contract.py check`, `contract-step-3`, `contract-step-2a`, `contract-content`, `generate.mjs` and `--check`, `node --test tools/` 288, `ci/catalogs.py check`), `python-unit.test.sh` (1275 tests) and `ci/static-checks.sh` passed on the final tree. The stack sequence of the implement stage (see Implementation Notes) passed before the review patches; after them `PackListTest` (5 methods, 0 failed), `PackListEntryTest` (1, 0) and `pack-list.test.sh` (0 fails) passed on a second stack, which is removed.

**Residual risks.** (1) Measured: the product REFUSES a PATCH of a supply shipment with an unknown field (coded error `internal`, nothing written) instead of answering 2xx; platform lead #50 (a POST/PATCH drop with a 201) was not reproduced for PATCH and the POST was not tested. The DW-426 test asserts the invariant both ways. (2) The `reload` over a saved copy taken before this story has no `ocuChasedTime` until the declarations run (DW-564, ruling 2). (3) The `shipments-on-the-way` row example is a contract shape only: a key cell for the overdue text needs a `Shape.cls` change after Epic 17 merges (the spec's first `deferred` item).

## Implementation Notes (implement stage, 2026-12-10)

**Gate (Task 1), measured on throwaway stack s222:** the install passed; `DataModel.Definition("SupplyShipment")` lists `ocuChasedTime` (String, maxLength 20, required false, isCustom true); `SELECT ocuChasedTime FROM SC_Data.SupplyShipment` runs (0 non-null rows); `DataApi.Update` then `Get` and SQL read back the instant; a put-back to null reads NULL. No intent gap.

**Decided in-stage:**
1. Measured: a PATCH of `SupplyShipment` with an unknown field (alone, or beside the real field) is REFUSED by the product (the data API client answers coded error `internal`, nothing is written), not answered 2xx. The matrix row and AC 6 say "when the product answers 2xx": the test (`ChasedTimeAttributeTest.TestAMisspelledFieldChangesNothingAndTheRealOneReadsBack`) therefore logs which of the two the product did and asserts the invariant both ways: the attribute is unchanged and no misspelled field or column exists, by GET and by SQL. The POST drop of platform lead #50 was not exercised (no test creates shipments).
2. `Test.Ops.ChasedTimeAttributeTest.First()` and `.SqlChased()` are reused by `PackListEntryTest` and `ci/tier2/pack-list.test.sh`.
3. `PackListTest.Input()` and `.Expected()` hold the fixed input and its rendered JSON; the contract example `with-pack-list` (including its `other` key) is byte-for-byte the same record (checked by `PackListEntryTest` against the served entry, and by `PackListTest` after the example was generated from it).
4. A pack list's Money input accepts a decimal string with at most 6 decimals (rounded half up by the formatter); counts and quantities are JSON integers; extra keys anywhere in the pack list make it malformed.

**Footprint extensions (outside the Epic 22 footprint, not held):** `src/OcuDocket/Ops/CustomObjectDeclaration.cls`, `src/OcuDocket/Ops/Installer.cls` (`Remains`), `src/OcuDocket/Flow/Action.cls` (the one `EntryOf` line and its doc), `src/OcuDocket/Test/Store/DecisionLogTest.cls` (`Record` key), `ci/tier2/log.test.sh`, `python/tests/test_readers.py`, `python/tests/test_agreement.py`. Granted: `src/OcuDocket/Flow/Lists.cls` (the SupplyShipment column list only). `ci/tests/contract-step-2a.test.sh` and `ci/seams.txt` needed no change. New files: `Ops/ChasedTimeAttribute.cls`, `Text/PackList.cls`, the three test classes, `ci/tests/contract-step-3.test.sh`, `ci/tier2/pack-list.test.sh`.

**Mutations (Rule 19; each applied, red observed, reverted byte-identical with cp or git, checked with cmp):**
- AC 1: `PackCount.value` typed string: `contract-step-3.test.sh` (its own mutant: red on "PackCount value is an integer") and `pack-list.test.sh` (answer does not validate) red.
- AC 2: `PackList.MoneyFigure` returning `Formatter.Figure(raw, raw)`: `PackListTest` red (3 asserts in the shape test and the `EntryOf` test).
- AC 3: date cells replaced in `shipments-on-the-way`: `contract-step-3.test.sh` red on "shipments-on-the-way holds a date cell".
- AC 4: `ocuChasedTime` dropped from `tables.COLUMNS`: `test_readers` (2), `test_agreement` (1) and held `test_lots_source` (2) red; `ChasedTimeAttribute.Step = "3"`: `ChasedTimeAttributeTest` red ("the declaration is loaded", "at step 0, with the rank...").
- AC 5: `EntryOf` storing `record` raw: `PackListEntryTest` red; `pack-list.test.sh` red (run from a copy without its first restore, because a restore puts back the saved copy and discards a class loaded for the mutation).
- AC 6: `AttributeName = "ocuChaseTime"`: the DW-426 test red (PATCH refused, read-backs differ) and the name test red; the `Ocu` guard removed from `Apply`: the DW-425 test red (the stop message is not returned and the probe object was created on the throwaway stack).
- AC 7: `record` removed from `LogEntry`: `ci/tier2/log.test.sh` red (`$.data[4].record: additionalProperties`).
- AC 8: old `invalid-minimum-days` description: `contract-step-3.test.sh` red.

**Verification run (all green):** loop checks (python unittests 74 + 24; `ci/contract.py check`; `contract-step-3`, `contract-step-2a`, `contract-content`; `generate.mjs`, `--check`, `node --test tools/` 288; `ci/catalogs.py check`); once: `ci/tests/python-unit.test.sh` (1275 tests) and `ci/static-checks.sh` rc 0. On stack s222 (fresh install, one class per call): ChasedTimeAttributeTest 5/5, PackListTest 5/5, PackListEntryTest 1/1, ReadersTest 1/1, ListsReaderTest 1/1, DataModelTest 5/5, CustomObjectDeclarationTest 3/3, InstallerTest 17/17, DecisionLogTest 12/12, LogAreaTest 3/3, FigureGateTest 3/3, plus StepOneDeclarationsTest 9/9, CandidateDeclarationsTest 7/7, ApproveTest 27/27, ConfirmTest 24/24, ExecutorTest 22/22; `log.test.sh` 0 fails; `pack-list.test.sh` 0 fails; after `reload`: ReadersTest 1/1 and ChasedTimeAttributeTest 5/5; after `restore`: ReadersTest 1/1, ChasedTimeAttributeTest 5/5, PackListEntryTest 1/1, PackListTest 5/5. The stack was torn down; `docker compose ls -a | grep ocd-epic-22` is empty.
