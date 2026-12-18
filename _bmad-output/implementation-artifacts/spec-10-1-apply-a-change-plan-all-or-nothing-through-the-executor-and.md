---
title: 'Story 10.1: Apply a change plan all or nothing through the executor and its journal'
type: 'feature'
created: '2026-12-05'
status: 'done'
baseline_revision: '6fd3bc45226086aa18d9cabdc6a3cbefff662e53'
baseline_commit: '6fd3bc45226086aa18d9cabdc6a3cbefff662e53'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred:
  - summary: >-
      The Catch paths of Executor.Apply and Executor.PutBack (an exception instead of a returned status) have no test.
    evidence: |-
      The fault seam (ExecutorFixture) only returns an error status from Call. Deleting either Catch leaves every test green. A throwing seam in the fixture, with one case in the apply and one in the put-back, would settle it.
    location: >-
      src/OcuDocket/Flow/Executor.cls Apply, PutBack
    severity: medium
---

<intent-contract>

## Intent

**Problem:** No code applies a change plan to the product's data. Every action of Epics 10 to 15 needs one executor that writes a plan's rows through the data API, puts back every changed row when a call fails, and stops changes when the put-back itself fails, so that no action writes its own rollback (FR-8, FR-10, NFR-11, AR-42 to AR-44, AD-11).

**Approach:** A new class `OcuDocket.Flow.Executor` applies the `operations` of a plan (the shape `items.check_plan` returns): it checks every row first (references, the row's own uid, a created uid's length), then for each row records the before-state in a new `OcuDocket.Store.Journal` table and makes one data API call. On a failed call it puts back rows k-1 to 1 in reverse order from the journal. When a put-back fails it sets changes-stopped through `OcuDocket.Store.State`, and the press helper then refuses every press with `changes-stopped` until a restore.

## Boundaries & Constraints

**Always:**
- Only `OcuDocket.Product` reaches the product (AD-1, `ci/layers.py` rule c). The executor calls `OcuDocket.Product.DataApi` and reads product tables only by SQL `SELECT`.
- A plan is never stored. The journal holds before-states for the put-back only. It keeps a run's rows only when that run ends `not-put-back`.
- Each row's values are sent as the plan gives them. The only change is that a value equal to the string `@now` becomes the `at` instant the caller passes, which is the log entry's time. The executor works out no value and reads no order's stored value (`orderValue`).
- An over-length created uid is refused before any write, never cut.
- Every refusal and failure leaves the product's rows as they were before the plan. The one exception is `not-put-back`.
- Tests create and delete their own `zz-exec-` rows. A test that stops changes saves `^OcuDocket.State` first and merges it back afterwards, or ends with `ci/stack.sh restore`.
- ObjectScript follows the pre-write checklist. Non-ASCII characters appear only as escapes (Rule 14).

**Never:**
- Edit a contended path: `Flow/Changes.cls`, `Command.cls`, `Feed.cls`, `Outcome.cls`, `Reconcile.cls`, `Reconciler.cls`, `Weather.cls`, `Recompute.cls`, `Api/Feeds*`, `Api/Humidity*`, `python/ocudocket_io/weather*`, `data/**sample*`, `demo/**`, or `web/src/**` decision, feeds or strip paths.
- Offer an Undo in any call, command, catalog key or screen.
- Write an `SC_` table by SQL.
- Call the product from the executor other than through `DataApi`.
- Run a tier 2 test on slot B.
- Add the Approve or Confirm command, a log entry or a decision state. Those belong to Stories 10.2, 10.5 and 10.6.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Happy path | A plan with sets, creates and deletes on `PurchaseOrder`, `PurchaseOrderLine` and `ProductInventory`. One value is `@now`. | Each row is checked, journaled and written by one call. Every row reads back as planned. `@now` reads back as `at`. The run's journal rows are gone. | `result` `done`, status OK |
| Missing reference | A `supplierId`, `productId` or `purchaseOrderId` naming no row, and not made by an earlier create of the plan | No call is made and every row reads back unchanged. `cause` names the row's place, the field and the uid. | `result` `failed` |
| Missing own row, or create over an existing uid | A set or delete of a uid that does not exist, or a create of one that does | As above: no call is made | `result` `failed` |
| Failure at row k (AD-7 partial path) | The data API call of row k fails (fixture) | Rows k-1 to 1 are put back in reverse order. A set gets its old values back, and an empty field is sent as a field with no value. A create is deleted. A delete is created again with the same uid. A deleted order's lines are created again after it. Every row then reads back through the data API equal to its state before (both timestamps ignored). | `result` `failed`, journal rows cleared |
| Put-back fails (AD-7 partial path) | Row k fails, then the put-back of row j fails | The executor goes on putting back the other rows. `State.StopChanges()` is set and the run's journal rows are kept. | `result` `not-put-back` |
| Changes stopped | `State.ChangesStopped()` is 1 | The executor makes no call. `Press.Run` on every channel (screen, mcp, API) answers `changes-stopped` with no press record, and the command is not sent. After a restore, the status call says `changesStopped` false. | CodedError `changes-stopped` |
| DW-241: created uid length | A create whose uid is longer than the target object's uid length (`PurchaseOrderLine` 128, `PurchaseOrder` and `ProductInventory` 256, a custom object 50) | Refused before any write. `cause` names the uid, the object and both lengths. A 55-character created uid on a line is applied. | `result` `failed` |
| Repeat after a failure | The same plan applied again after a `failed` run | It is applied `done`: no created uid was left behind | none |
| 172 sets | 172 line status sets (stop-buying cancel), then a second run that fails on its last row | Each run completes in at most 5 s, the FR-10 budget of 10 s less about 5 s for `completeissueworkflow`. The measured seconds are recorded. | Test fails |

</intent-contract>

## Code Map

- `src/OcuDocket/Product/DataApi.cls`: `Get` L10, `Create` L16, `Update` L22 (PATCH, partial: fields it does not name are kept, E-130), `Delete` L28. A 404 is `not-found` and anything else is `internal` (`Client.Send` L20). **Bug:** `PathOf` L34 turns `ProductInventory` into `productinventorys`, but the real path is `productinventories` (E-101). The seam `data-api` pins only the signature (`ci/seams.txt` L425).
- `src/OcuDocket/Product/DataModel.cls`: the data model API client. The `UidLength` lookup goes here, because the `SC.` dictionary is read only in `Product` (AD-1).
- `irislib/SC/Core/Data/PurchaseOrder.cls` L16-21: uid 256, `supplierId`, `orderValue` stored in `Order.cls` L37 and never recomputed. `PurchaseOrderLine.cls` L15-26: uid **128**, `purchaseOrderId`, `productId`, required `lineNumber`, plus `status`, `quantity` and `value`. `ProductInventory.cls` L18-30: uid 256, required `siteLocationId` and `productId`. `TimeStampedData`: `recordCreatedTime` is output-only and `lastUpdatedTime` is computed. Tables are `SC_Data.<Object>`. The custom object uid limit of 50 is E-104.
- Measured data API facts (PRD addendum section 8, L490-513):
  - Deleting an order deletes its lines.
  - An order created with nested lines works.
  - The API checks no references.
  - "Sending a field with no value clears it". Whether that means JSON null or `""` is unmeasured: measure it on the stack.
  - A row created again keeps its uid.
  - 172 sets took 1.1 s, and putting them back took 1.0 s.
- `python/ocudocket/items.py`: `created_uid` L160 (`<uid>__<place>`, where place counts every operation) and `check_plan` L475 (the plan shape: `operations[{op, object, uid, values?}]`, `logRecord`). `python/ocudocket/candidates.py` L20: candidate uid at most 50.
- `src/OcuDocket/Flow/CandidateWriter.cls`: `Apply` L230 (its sibling loop over `DataApi`), `Held` L156 (the SQL read of `SC_Data.<object>` with `%ExecDirectNoPriv`), `AsNumbers` L188 (a decimal string becomes a JSON number for a numeric attribute).
- `src/OcuDocket/Store/State.cls`: `StopChanges` L21 and `ChangesStopped` L27. It is the only writer of `^OcuDocket.State`. A restore clears it, because it is in the saved copy. `Api/Status.cls` L41 already serves `changesStopped`.
- `src/OcuDocket/Flow/Press.cls`: `Run` L21. The refusal goes before `Store.Press.Begin` L28. `Channel()` L60. Its seam `press` pins only the signature.
- `src/OcuDocket/Store/Press.cls`: the `%Persistent` pattern for the new table, with the compiler-written storage. Its SQL table is `OcuDocket_Store.Press`.
- `src/OcuDocket/Flow/Changes.cls` L38-44: READ ONLY. A coded error from `Run` makes the press `refused` with that code. That is how a queued command that reaches a stopped executor ends.
- `src/OcuDocket/Test/Flow/ChangesTest.cls`: `PressIt` L392 drives `Press.Run`. L225-229 and L258-262 save and merge `^OcuDocket.State`. `Test/Flow/PressTest.cls` `ChannelOf` L16 fakes `%request` with the channel header.
- `src/OcuDocket/Test/Product/DataApiTest.cls` `TestThePathIsTheLowerCaseNameAndS` L99. `ci/tier2/status.test.sh`: `session()` L37, `cleanup` with restore L39-51, `wait_status` L54, the status call validated with `ci/contract.py validate contract/status.json getStatus 200`. `ci/tier.sh` runs every `src/OcuDocket/Test/**/*Test.cls` and then every `ci/tier2/*.test.sh`.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Product/DataApi.cls`: make `PathOf` give `ies` for a name that ends in a consonant and `y` (`ProductInventory` becomes `productinventories`), and give every other name lower case plus `s` as today. Update the doc comment. This is needed to reach lots.
- `src/OcuDocket/Product/DataModel.cls`: add `UidLength(objectName) As %Integer`. It returns the declared `MAXLEN` of the `uid` property of the compiled `SC.Data.<objectName>`, or 50 for a custom object that declares none (E-104). DW-241.
- `src/OcuDocket/Store/Journal.cls` (new, `%Persistent`): the change journal, with this class as its one writer (AD-13).
  - One row per plan row: run number, place, op, object, uid, and the before-state as JSON in a character stream, with no length limit.
  - Methods to start a run, record a row, list a run's rows in reverse place order, and clear a run.
- `src/OcuDocket/Flow/Executor.cls` (new): `ClassMethod Apply(plan As %DynamicObject, at As %String, Output result As %String, Output cause As %String) As %Status`.
  - **Refuse when stopped.** If changes are stopped, Apply returns CodedError `changes-stopped` with `result` `refused` and makes no call.
  - **Check every row before any write.**
    - The op is known, and the object name matches `^[A-Za-z][A-Za-z0-9]*$`.
    - The uid of a set or a delete exists. A create's uid does not exist and is at most `DataModel.UidLength`.
    - Every `supplierId`, `productId` and `purchaseOrderId` value names an existing `Supplier`, `Product` or `PurchaseOrder` row (by SQL), or the uid of an earlier create in the plan for that object.
  - **Then, for each row in order:**
    1. Record the before-state in the journal: the record as `DataApi.Get` returns it for a set or a delete; for a deleted order, its lines too (found by SQL on `purchaseOrderId`).
    2. Replace each `@now` value with `at`.
    3. Make exactly one write call through one overridable class method, `Call(op, path, uid, values)`.
  - **On a failed call:** put back rows k-1 to 1 in reverse order through `Call`.
    - A set sends back its own fields with their old values, and a field that was empty is sent as no value.
    - A create is deleted.
    - A delete is created again from its before-state without `recordCreatedTime` and `lastUpdatedTime`, followed by a deleted order's lines.
    - `result` is `failed`, or `not-put-back` when any put-back call failed. A failed put-back calls `State.StopChanges()` and keeps the journal rows.
  - **Results and errors:** `done` returns OK and clears the run. Every error status is a plain status for the event log. `cause` names the place, uid and reason, and is never shown to a caller.
  - The put-back and the journal are not public entry points: `Apply` is the one public method.
- `src/OcuDocket/Flow/Press.cls`: in `Run`, before the press record is written, return CodedError `changes-stopped` while `State.ChangesStopped()` is 1. The command is not sent. Update the doc comment.
- `src/OcuDocket/Test/Flow/ExecutorFixture.cls` (new, not a `*Test` class): extends `OcuDocket.Flow.Executor` and overrides `Call`.
  - It fails the call numbers listed in `^OcuDocket.Test("executor","fail")`, counting from 1 across the apply and the put-back.
  - It records each call's op and uid in `^OcuDocket.Test("executor","calls")`, and passes every other call to `##super`.
  - Tests kill both nodes.
- `src/OcuDocket/Test/Flow/ExecutorTest.cls` (new, tier 2): on its own `zz-exec-` rows (an order, lines and a lot on the dataset's first supplier, product and site location, made in setup and deleted after), it covers every matrix row:
  - happy path (with `@now`, and the order's `orderValue` unchanged after a line is deleted);
  - the three missing references (no call recorded);
  - a missing own row and a create over an existing uid;
  - for each k from 2 to n+1 over a plan with set, create and delete on each of the three objects (including a set of an empty field and a delete of an order with a line): the put-back order, and every row equal by GET before and after;
  - a put-back failure, which gives `not-put-back`, sets changes-stopped, puts back the other rows and keeps the journal rows (`^OcuDocket.State` saved and merged back);
  - changes stopped, which makes no call;
  - DW-241: a line create at 128 characters is applied, and at 129 it is refused with both lengths, plus `UidLength` for the three objects and one custom object;
  - a repeat after a failure;
  - 172 sets timed in two runs (at most 5 s each), with the seconds written to the test log;
  - by `%Dictionary`, that `Apply` is the executor's only public method.
- `src/OcuDocket/Test/Flow/PressTest.cls`: add a test that, with changes stopped (`^OcuDocket.State` saved and merged back), `Press.Run` answers `changes-stopped` on the channels screen, mcp and API (`%request` faked as in `ChannelOf`), writes no `OcuDocket_Store.Press` row and sends nothing. Update the header.
- `src/OcuDocket/Test/Product/DataApiTest.cls`: assert `PathOf` for `ProductInventory`, `PurchaseOrder` and `PurchaseOrderLine`, and keep the `OcuSetting` case.
- `ci/tier2/executor.test.sh` (new, modeled on `status.test.sh`, restoring on exit):
  1. In a session, apply through `ExecutorFixture` a two-row plan on `zz-exec-` rows that fails row 2 and the put-back of row 1. Expect `RES` `not-put-back 1`.
  2. Expect `/v1/status` to validate against the contract with `changesStopped` true.
  3. In a session, expect `Press.Run` to answer `changes-stopped` on all three channels with no record.
  4. Run `ci/stack.sh restore` and wait until the status call answers.
  5. Expect `changesStopped` false, the seam to read 0, and a one-row `zz-exec-` plan to be applied `done`.

**Acceptance Criteria:**
- Given a plan and the data API client, when the executor applies it, then each row is reference-checked, journaled and written by one data API call, `@now` becomes the given time, and values are sent as planned, never worked from an order's stored value (FR-8, AD-11).
- Given a forced failure of the call of row k for each op on purchase orders, lines and lots, when the executor handles it, then rows k-1 to 1 are put back in reverse order, every changed row reads back through the data API equal to its state before, and the result is `failed` (FR-10, AR-44).
- Given a failed put-back, when the executor ends, then the result is `not-put-back`, and the status call over HTTP reports `changesStopped` true. Every press on screen, mcp and API is refused with `changes-stopped` and no record. After `ci/stack.sh restore`, `changesStopped` is false and a plan applies (Integration: the consumers `Press.Run` and the Epic 1 status call act on the state the executor sets).
- Given a plan of 172 sets, when it is applied, and in a second run put back after a failure on its last row, then each run completes within 5 s, and the seconds are recorded (FR-10; the data API test measured 1.1 s and 1.0 s).
- Given the repository, when `ci/layers.py check` runs, then it passes: only `OcuDocket.Product` reaches the data API. No contract, catalog, MCP or Api class names an Undo, and `OcuDocket.Store.Journal` is used only by `Flow/Executor.cls` and the tests (AR-44).

### Review Findings

Code review, 2026-12-06: full mode, tier full-opus, four layers (blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 56 raw findings: 31 rejected (below), and 25 grouped into 16 entries (high 0, medium 4, low 12). 15 entries were patched in this pass, and 1 is deferred to the ledger. Each entry gives its severity, then its fix-risk.

- [x] [Review][Patch] (medium, low) A journal that could not be read during the put-back. An exception in `Journal.Rows` escaped `Apply`, so changes were not stopped and the result stayed `failed`, and the read's error branch had no test. `PutBack` now turns any failure of the read into a status and ends `not-put-back` before any put-back call. Pinned by the fixture's `garble` mode and `TestAJournalThatCannotBeReadStopsChangesBeforeAnyPutBackCall`. [src/OcuDocket/Flow/Executor.cls:255]
- [x] [Review][Patch] (medium, low) AC 5's clauses "the journal is used only by the executor and the tests" and "nothing names an Undo" had no standing check (a hand `rg` only). New tier 1 check `ci/tests/executor-scope.test.sh`, with eight mutants. [ci/tests/executor-scope.test.sh:1]
- [x] [Review][Patch] (medium, low) The put-back of a deleted lot never ran (AC 2's lot leg), because the lot delete was the plan's last row. `TenPlan` adds a tenth row, so k = 10 puts the lot back in both k-loops. [src/OcuDocket/Test/Flow/ExecutorTest.cls:171]
- [x] [Review][Patch] (low, low) The put-back of a deleted order stopped at its first line that failed. Every line is now tried, and the cause names the lines that were not created again (`TestThePutBackOfADeletedOrderTriesEveryLine`). [src/OcuDocket/Flow/Executor.cls:294]
- [x] [Review][Patch] (low, low) A create's uid length was checked after its existence read. It is now checked first, so DW-241's cause is given whatever the product answers for a long uid. [src/OcuDocket/Flow/Executor.cls:97]
- [x] [Review][Patch] (low, low) `Reason` found the prefix by matching the word ERROR. It now cuts at the status's own error code, in any language. [src/OcuDocket/Flow/Executor.cls:169]
- [x] [Review][Patch] (low, low) `Journal.Record` built the before-state JSON as a string. It is now written straight into the stream, so no string length limits it. [src/OcuDocket/Store/Journal.cls:42]
- [x] [Review][Patch] (low, low) Doc width in the `Press.Run`, `PressTest` and `DataApiTest` comments, and the wording of `ExecutorTest.Seconds`. [src/OcuDocket/Flow/Press.cls:15]
- [x] [Review][Patch] (low, low) The executor's doc said it reads the product only through the data API, but the uid length comes from `DataModel`. The doc now says so. [src/OcuDocket/Flow/Executor.cls:19]
- [x] [Review][Patch] (low, low) `PathOf`'s doc presented its rule as general. It now says that BOM (`billofmaterials`) and MfgOrder (`manufacturingorders`) are served at other paths, which the method does not give. [src/OcuDocket/Product/DataApi.cls:35]
- [x] [Review][Patch] (low, low) If the custom-object refusal regressed, the DW-241 test would write an `OcuSetting` row that `Clean` never deletes. The seam now fails that call, and the test asserts that no call is made. [src/OcuDocket/Test/Flow/ExecutorTest.cls:481]
- [x] [Review][Patch] (low, low) `PressTest`'s stopped-press test left its class behind when the command did not compile. It now removes the class and ends. [src/OcuDocket/Test/Flow/PressTest.cls:75]
- [x] [Review][Patch] (low, low) No `done` run read back a deleted order. The happy path now deletes `o2` and reads it and its line as gone. [src/OcuDocket/Test/Flow/ExecutorTest.cls:245]
- [x] [Review][Patch] (low, low) Nothing checked that a restore empties the journal rows a `not-put-back` run kept (AD-12). Row 5 of `executor.test.sh` now reads `RES journal 0`. [ci/tier2/executor.test.sh:136]
- [x] [Review][Patch] (low, low; Rule 19) AC 1's clause "never from an order's stored value" had a pinning assertion (`orderValue` 100) but no `mutation:` line. The mutation was applied and the line written in Verification.
- [x] [Review][Defer] (medium, med, out-of-footprint) AD-10 and AD-11 do not state the stop that this story built. `Press.Run` refuses a press before its record, but AD-10 names only AD-9's check as a refusal with no record. Feed commands and the reconcile still run, but AD-11 says that no further command is accepted. The code matches FR-10 ("no channel accepts a change"), the epic's AC ("every command from a person") and this spec, so this is not an implementation mismatch under Rule 6. [src/OcuDocket/Flow/Press.cls:25] — deferred: DW-338, `escalated owner=burndown`. Either amend both ADs to FR-10's wording (a veto item), or refuse every command in `Changes.Handle` (contended until Epic 7 merges).

Decided in-stage (review):
- Decision (o2) stands. Measured on stack cr101: the change item's job runs as `_Ensemble` with `%All`, and `Journal.Record`, `Rows` and `Clear` succeed inside a real command sent through `Press.Run`. The privilege that (o2) called unmeasured is therefore measured, and a plain `%ExecDirect` read would work there. The reads through `DataApi.Get` stay: they are documented data API calls (AD-8), read no product table (AD-1), and the 172-row runs stay under 5 s. The Tasks text "(by SQL)", Design Notes 2(b) and 3, the frontmatter `deferred` item (now covered by QA's tests) and the Auto Run Result's test count are stale. They are left for the lead, because a review edits only this section and Verification.
- An order's `lineItems` is complete. Measured on cr101: a 250-line order served all 250 lines, and its delete removed all 250. The dataset's largest order has 3 lines.
- Rule 3: the real-runtime test is `executor.test.sh`, an HTTP status call validated against the contract.
- Rule 6: AD-1, AD-8, AD-11 (the rows, journal, put-back and stop), AD-12, AD-13, AD-14 and AD-22 match the code. The AD-10 and AD-11 wording is DW-338.
- Rule 2: `CandidateWriter.Apply` is not a near-copy (it has no journal or put-back). The new ci check follows `ci/tests/kpi-one-reader.test.sh`, as each `ci/tests` script is self-contained.
- DW-326 is addressed by QA's two tests (both Catch mutations went red). It is left for the lead's adjudication.

Rejected (31):
- false, 2 rows (blind, auditor): the journal's SQL would fail in the change item for want of privileges. Measured `_Ensemble`/`%All`, and every journal call succeeded.
- false (auditor): `lineItems` may be incomplete for large orders. Measured 250 of 250.
- false (edge): two runs could overlap, or a stop could land mid-run. AD-10 gives the change item one job, and only the same process stops changes.
- false (edge): an empty plan ends `done`. An empty plan is a valid plan that changes nothing.
- false (edge): the `ies` rule could misname a custom object. `CustomObjectDeclaration.CheckPath` stops the install on a path mismatch.
- false (gap): PressTest's "the command did not run" cannot fail. On a stack the production runs and would deliver the command.
- low, 2 rows (auditor, edge): the 172-row margin, and the second GET per row that (o2) adds. The 5 s bound is fixed by the spec, and cr101 read 2 and 3 clock seconds while two other stacks ran. Reopen if the tier2 job logs 4 or goes red.
- low, 3 rows (auditor, edge): row k itself is not put back after an ambiguous failure. Spec-bound: the matrix says rows k-1 to 1, and decision (d) applies, as the first review found.
- low, 2 rows (blind, edge): the Location references are not checked. Spec-bound: AD-11 names supplier, part and order.
- low (blind): a run interrupted mid-plan goes undetected. Theoretical: it needs the change item's job killed mid-plan. It becomes real if a journal row is found at `Apply`'s start while changes run.
- low, 14 rows (edge): `Row 0 raised`; a malformed `lineItems`; an order deleted after lines were created on it; other objects' cascades (decision m); object-name case; an object the product does not serve; a slash in a uid; a set with no values; nested old values; nested fields dropped on a create again (decision n); a malformed `at`; the `Clear` status; an empty `MAXLEN`; the Kill and Merge of `^OcuDocket.State` (the spec's Always rule). Plans come from `items.check_plan`, and in each case the outcome is a safe failure that is put back.
- low, 2 rows (gap): `UidLength("OcuSetting")` is 50 either way, and the dataset's first rows are read, not made, as the first review found.

## Spec Change Log

- 2026-12-06 (lead, after review): as built, the executor reads existence and an order's lines through `DataApi.Get`, not by SQL as the Tasks and Design Notes 2(b) and 3 say (implement deviation, U-56; accepted by code review, timing within the 5 s bound). The frontmatter `deferred` item is harvested as DW-326 and resolved by QA's two `Catch` tests.

## Review Triage Log

### 2026-12-06 - Review pass
- verdicts: 32 findings (blind 10, edge 14, verification-gap 8, intent-alignment 0 defects), grouped by root cause in the rows below - high 0, medium 5, low 27, false 0, maybe-false 0
- findings:
  - `[medium]` `[patch]` Blind: `Reason()` and the journal-failure text carried a doubled `ERROR #5001:` prefix into `cause` - fixed: `Reason` strips the prefix and `WriteRow` uses it; the failing-row test asserts no prefix.
  - `[medium]` `[patch]` Blind, Edge: `Journal.Rows` ended its loop with OK when a row could not be opened, so a put-back could skip rows and clear them - fixed: it returns an error status, and `PutBack` then ends `not-put-back`.
  - `[low]` `[patch]` Blind: the `Journal.BeforeState` doc did not describe the stored shapes - fixed (doc only).
  - `[medium]` `[patch]` Gap: no test sends a malformed plan (no `operations`, a non-operation row, an unknown op, a bad object name, an empty uid) - added `TestAMalformedPlanIsRefusedBeforeAnyCall`; mutation recorded.
  - `[medium]` `[patch]` Gap: no test for a reference to a row an earlier row of the plan deletes - added case 5 to the missing-own-row test; mutation recorded.
  - `[low]` `[patch]` Gap (Rule 19): AC 4 timing and `executor.test.sh` rows 4 and 5 had no mutation line - lines added; rows 2 is observed only (see Verification).
  - `[medium]` `[defer]` Gap: the `Catch` paths of `Apply` and `PutBack` (an exception rather than a returned status) have no test - needs a throwing seam in the fixture; deferred.
  - `[low]` `[reject]` Blind, Edge: row k is not put back after a failed call that may have applied (timeout) - spec-bound: the matrix row says rows k-1 to 1, and the spec's decision (d) fixes the scope; `by-design`.
  - `[low]` `[reject]` Blind, Edge: `Clear` status ignored on the success and put-back paths - a failed clear needs a failed `%DeleteId`; leftovers are `zz-exec-` journal rows removed by the tests; not worth the guard.
  - `[low]` `[reject]` Blind, Edge: no lock between two `Apply` runs - AD-10 runs the executor inside the single change item, which the command queue serializes; no caller reaches two at once.
  - `[low]` `[reject]` Blind, Edge: unknown object, `values` that is not an object, a `uid` key inside `values`, an `at` that is empty, an object name in another letter case, an order whose lines an earlier row of the plan created - plans come from `items.check_plan`, which makes none of these; an unknown object fails at its write and is put back.
  - `[low]` `[reject]` Blind, Edge: `OldValues` with an object or array value, `JournalRun` counter reset, `Row 0 raised` text - the data API serves scalar fields only; a reset counter is not reachable in a run; the text is a log line.
  - `[low]` `[reject]` Blind, Gap: `PathOf` `ies` rule for a custom object ending in a consonant and y - none exists among the callers searched; the rule was measured for `ProductInventory` (E-101); reopen if a custom object name ends so.
  - `[low]` `[reject]` Blind, Edge, Gap: the 172-row bound is asserted in whole clock seconds (measured 2.3 s, 2.3 s, 3.2 s) - the spec fixes the 5 s bound and says to escalate rather than raise it; the margin is 1.8 s or more.
  - `[low]` `[reject]` Blind: `executor.test.sh` leaves its scratch folder and does not restore when the first check finds changes stopped - the tier gives each run a fresh stack and the scratch folder is under `TMPDIR`; Rule 22 forbids the cleanup the finding asks for.
  - `[low]` `[reject]` Gap: `UidLength("OcuSetting")` passes on a stack without that object; the other `UidLength` assertions (128, 256, 256) pin the lookup, and 50 is the documented default.
  - `[low]` `[reject]` Gap: the test dataset's first supplier, product and location are read, not made - `OnBeforeAllTests` fails loudly when absent, as the spec states (the dataset's first rows).
  - Intent alignment (descriptive, no defect): the diff implements a class-seam executor; the fault is injected at `Call` as the spec decides (i); the existence reads go through `DataApi.Get` (decision o2, the SQL veto item U-56). `refused` is a result value beyond the three the matrix names; the matrix row for changes stopped gives the coded error.

## Design Notes

1. **Architecture decisions:** AD-1 (only `Product` reaches the product; SQL reads anywhere), AD-8 (data API only), AD-10 (the executor runs inside the change item; tier 2 calls it directly per AD-22), AD-11 (executor, journal, put-back, stop), AD-12 (a restore clears changes-stopped and the journal), AD-13 (the journal is an `OcuDocket.Store` table with one writer; `Store.State` owns changes-stopped), AD-14 (the status call reports it), AD-22 (tier 2). No AC contradicts an AD.
2. **Decided in-stage.**
   - (a) All rows are checked before the first write. AC 2 says a failed reference check "changes no row", and that still meets "for each row it checks".
   - (b) The before-state is read through `DataApi.Get`, so the put-back sends what the API itself serves. This adds a read per row, but each row still has one write call. Reference checks use SQL.
   - (c) An order delete journals its lines and puts them back, because the product's delete cascades.
   - (d) A failed put-back goes on with the other rows (best effort), then stops changes.
   - (e) The press refusal sits in `Press.Run`, the one helper of every channel, and comes before the record, like the area refusals of Stories 10.5 and 10.6. The executor also refuses, so a command queued before the stop is refused through `Changes.Handle`'s coded-error path. `Changes.cls` is not edited.
   - (f) The 5 s test bound for each run (an implementation detail, not a product target) leaves room for the 5 s of `completeissueworkflow` inside FR-10's 10 s. If the stack measures more than 5 s, the implement stage escalates rather than raising the bound.
   - (g) No `ci/seams.txt` seam is added for the executor (only a contract story edits it). Stories 10.5 and 10.6 consume it in this epic.
   - (h) The journal keeps only a `not-put-back` run's rows. This is a schema and retention choice for a new table that this story owns, recorded here for the lead.
   - (i) The fault seam is a test subclass that overrides `Call`, so no production code reads a test global.
   - (j) A field with no value is sent as JSON null. Measured on s101: a PATCH of a line's `requestedShipDate` with `null` and with `""` both clear it, and the same holds for `status` and `quantity`; a GET then leaves the field out. Null is used because it is the one form that clears a number or a date alike (`""` for a number was also accepted, so this is a choice, not a need).
   - (k) No `AsNumbers`. Measured on s101: a PATCH that sends `"7"` for the line's `quantity` is refused (the status is not OK, and the row is unchanged), so a plan gives integers for a number, as `items.check_plan` already requires. The executor sends values as given.
   - (l) A set's journal row holds the record as `DataApi.Get` served it and the names of the fields the plan set. The put-back sends only those names, each with the old value (its JSON type kept) or null when the record had none.
   - (m) The before-state of a delete holds `{record, lines}`; `lines` is filled for a `PurchaseOrder` only (the cascade was measured for orders and lines). A cascade of another object is unmeasured (inference), so no other object gets its children journaled.
   - (n) A created-again record is the journal's record without `recordCreatedTime`, `lastUpdatedTime` and every key whose value is an object or an array (an order's `lineItems`). A line is created again after its order.
   - (o) The row checks keep a map of the rows the plan has made or deleted so far, so a set of a row made by an earlier create, and a reference to one, pass. A delete of an order marks the order's existing lines gone.
   - (o2) **Existence checks and an order's lines are read through `DataApi.Get`, not by SQL (deviation from the Tasks text "by SQL").** The first build used `%ExecDirectNoPriv` reads (as `CandidateWriter` does), and `python/tests/test_lots_source.py` (`ci/tests/python-unit.test.sh`) went red: a new `%ExecDirectNoPriv` read is a veto item (owner condition U-56) that this stage cannot ask for. A plain `%ExecDirect` would run with the privileges of the change item's account, which were not measured. A `Get` needs neither. A not-found answer is no row. An order's lines come from the `lineItems` of the order's own answer, and each line is read with its own `Get` for the journal. The cost is one more `Get` per row in the check: 172 sets went from 1.6 s to 2.3 s. The Always rule "reads product tables only by SQL SELECT" is kept (no table is read other than through the API), and `ci/tests/python-unit.test.sh` passes with its list unchanged. The lead may add the SQL reads later through the veto item.
   - (p) The tests read the time with `OcuDocket.Flow.Press.Seconds()`, because `ci/clock.py` bans every other clock read in `src/`. It counts whole seconds, so `ExecutorTest` asserts a run took fewer than 5 clock seconds (a true time under 5). The seconds are logged, and the true times were read in a session with `$ZH` (see Verification).
   - (q) The failing-call loop of `ExecutorTest` runs k = 1 to 9 on the nine rows (k = 1 has nothing to put back), not 2 to n+1. The journal's run number comes from `^OcuDocket.Store.JournalRun`, written only by `Store.Journal.Start`.
   - (r) `executor.test.sh` does not restore before row 1 (it checks that changes are not stopped and stops with a FAIL when they are). Its exit trap restores only while a stop it caused is not yet cleared, so the job grows by one restore.
   - (s) `Press.Run` refuses before it writes the record, so `changes-stopped` has no press row; the command's `PressId` stays empty.
3. **Rule 2 (extend, don't copy).** `CandidateWriter.Apply` is the closest sibling, but it is AD-27's candidate writer and has no journal or put-back. AD-11 requires a separate executor, so the loop is not shared. The executor reuses `DataApi` (with `PathOf` fixed), `Held`'s SQL read form and `AsNumbers`' rule. If the stack shows the API needs numbers, move `AsNumbers` to a shared spot rather than copying it. `Store.Journal` follows `Store.Press`. The fixture follows `CandidateKpiFixture` (a shipped non-`Test` helper class), and `executor.test.sh` follows `status.test.sh`.
4. **Integration ACs and linkage.** Consumes: Epic 1 `Product.DataApi`, `Client`, `Store.State`, the status call and `Flow.Press`; Story 9.2's plan shape (`items.check_plan`). Consumed-by: Story 10.5 (the Approve command applies an option's plan), 10.6 (Confirm applies a job's plan), and 10.2 (the log's result maps `done`/`failed`/`not-put-back` to done, "Nothing was changed" and "could not be put back"). The in-story integration AC is AC 3: `Press.Run` and the status call over HTTP.
5. **DW-241** is addressed by the DW-241 matrix row and its test.
   - The executor refuses an over-length created uid and never cuts it.
   - The measured limits are 128 for a line and 256 for an order or a lot (a 50-character candidate uid gives at most 55 characters), and 50 for a custom object. A plan that creates a custom-object record from a long candidate uid is refused loudly.
6. **Footprint extensions to report:** `src/OcuDocket/Product/DataApi.cls`, `src/OcuDocket/Product/DataModel.cls`, `src/OcuDocket/Test/Product/DataApiTest.cls`, `ci/tier2/executor.test.sh`. None of them is contended. No browser or install-tier case is added, so DW-121 does not apply. The tier 2 job grows by one restore.

## Verification

Setup: each call exports `TMPDIR` as the session scratchpad.

Fresh tree:

```
idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-101-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"
```

Class call (S is the stack, C is the class):

```
printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","C","/nodelete")\n' | bash ci/stack.sh session --name S SC
```

Expected for a class call: every method passes, and the count equals the class's `Test` methods. Destructive checks run only on throwaway stacks, never on slot B.

**Commands:**
- (loop) `python3 -I ci/layers.py check && python3 -I ci/signature.py check && bash ci/static-checks.sh`. Expected: PASS.
- (loop) `rg -n -i '\bundo\b' contract src/OcuDocket/Api src/OcuDocket/Text src/OcuDocket/Flow web/src mcp --glob '!**/node_modules/**'`. Expected: no line. `rg -l 'Store.Journal' src` lists only `Flow/Executor.cls`, `Store/Journal.cls` and `Test/` files.
- (loop) Slot B, compile only:
  - `iris_server_info` (server `ocudocket-slot-b`): IRIS 2026.1, web 52861.
  - `iris_doc_load`/`iris_doc_compile` (namespace `SC`) of each new or changed class. Expected: it compiles clean.
- (loop) `bash ci/stack.sh up --name s101 --from "$D" > "$TMPDIR/s101.log" 2>&1; echo rc=$?`. Expected: rc=0. First measure on s101 the "field with no value" form (null or `""`) for a line's requested date, and record it here.
- (loop) On s101, one class per call: `OcuDocket.Test.Flow.ExecutorTest`, `OcuDocket.Test.Flow.PressTest`, `OcuDocket.Test.Product.DataApiTest`, `OcuDocket.Test.Flow.ChangesTest`, `OcuDocket.Test.Api.StatusTest`. Expected: all pass. Record the two 172-row times.
- (loop) `OCD_TIER_STACK=s101 OCD_TIER_URL=<s101 url from ci/stack.sh info> OCD_TIER_ROOT="$D" bash ci/tier2/executor.test.sh`. Expected: only PASS lines, rc 0.
- (loop) `bash ci/stack.sh down --name s101`. Expected: this session's stack is gone.
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?`. Expected: rc=0. Record the seconds against the `tier2` job's cap, and raise its `timeout-minutes` in `.github/workflows/ci.yml` if the run passes 75% of it.
- (once) Run `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done`, then the same for `[n-z]*`. Expected: no RED line.

Planned mutations (Rule 19). Apply each on s101, see the named test go red, then revert:
- Drop the reference check: `ExecutorTest`'s missing-reference test goes red.
- Put back in forward order: the put-back order assertion goes red.
- Skip the empty-field "no value": the set-of-an-empty-field read-back goes red.
- Do not recreate a deleted order's lines: the cascade read-back goes red.
- Do not call `StopChanges` on a failed put-back: the put-back-failure test and `executor.test.sh` row 2 go red.
- Remove the `Press.Run` refusal: the new `PressTest` test and `executor.test.sh` row 3 go red.
- Drop the uid-length check: the DW-241 129-character test goes red.
- Leave `@now` unreplaced: the happy-path test goes red.
- Revert the `PathOf` fix: `DataApiTest` goes red, and so does every lot row of `ExecutorTest`.

Results (implement stage, stack s101, 2026-12-06):
- Measured on s101 before the code: a PATCH with `null` and a PATCH with `""` both clear a field (`requestedShipDate`, `status`, `quantity`), and a GET then omits it. The code sends null. A PATCH that sends a number as a string (`"7"` for `quantity`) is refused. A date is accepted as `YYYY-MM-DDTHH:MM:SSZ` and refused as `YYYY-MM-DD HH:MM:SS`. `GET purchaseorders/<uid>` serves `lineItems` with the lines, so an order's record carries them (the create-again drops them). `productinventorys` is not a path; `productinventories` is.
- Class calls on s101 (all pass, counts equal the `Test` methods): `ExecutorTest` 10, `PressTest` 8, `DataApiTest` 7, `ChangesTest` 18, `StatusTest` 13. `ci/tier2/executor.test.sh`: 11 PASS lines, rc 0.
- 172 rows, read in a session with `$ZH` (not the clock rule's reads, which count whole seconds), with the executor as finally built (reads through the API, decision o2): 172 sets applied 2.30 s and 2.33 s; a run that fails on its last row and puts back 171 rows 3.16 s. (With the first build's SQL reads: 1.61 s, 1.53 s and 2.37 s.) The test logged 2 clock seconds for the first run and 3 for the second (whole seconds; the bound it asserts is under 5). Both are under the 5 s bound, so no `intent gap`.
- `ci/tier.sh 2 --from "$D"`: rc 0, 61 classes, 533 methods, 10 scripts, `tier_seconds` 372, run on the final tree after decision o2 (the first run, with the SQL reads, was 374 s). The `tier2` job's cap is 20 minutes, so 372 s is 31 percent of it, under 75 percent: `.github/workflows/ci.yml` is not changed.
- `ci/layers.py check`, `ci/signature.py check`, `ci/clock.py check` and `bash ci/static-checks.sh`: all PASS. `ci/tests/[a-m]*.test.sh`: no RED line. `ci/tests/[n-z]*.test.sh`: one RED, `python-unit.test.sh`, from the first build's SQL reads (decision o2); green after the change (rerun alone, rc 0). `rg -i '\bundo\b'` over contract, Api, Text, Flow, web/src and mcp: no line. `rg -l 'Store.Journal' src`: `Flow/Executor.cls`, `Store/Journal.cls`, `Test/Flow/ExecutorTest.cls`.
- Slot B (`ocudocket-slot-b`, IRIS 2026.1, compile only): `Executor`, `Journal`, `DataApi`, `DataModel`, `Press` and the four test classes compile clean.

mutation: the reference check dropped (`CheckRow`'s values loop replaced by `If 0`): `ExecutorTest` `TestAReferenceThatNamesNoRowIsRefusedBeforeAnyCall` red; reverted, the class loaded back, tree byte-identical (git status unchanged).
mutation: the put-back in forward order (`Journal.Rows` `ORDER BY RowPlace ASC`): `TestAFailedPutBackStopsChangesAndKeepsTheJournalRows` and `TestWhenTheCallOfRowKFailsTheRowsBeforeItArePutBackInReverseOrder` (rows 3 to 9) red; reverted.
mutation: the empty field not sent as no value (`OldValues` null branch replaced): the read-back of the nine-row test red when row k is 4 to 9 (row 3 sets an empty field, and k = 4 is the first put-back that reaches it); reverted.
mutation: a deleted order's lines not created again (`PutBackRow` lines branch `If 0`): the nine-row test red from row 6 (the order delete is row 5); reverted.
mutation: `StopChanges` not called on a failed put-back: `TestAFailedPutBackStopsChangesAndKeepsTheJournalRows` red, and `executor.test.sh` row 1 red (`RES not-put-back 0`); reverted (the script's exit trap restored the stack).
mutation: the `Press.Run` refusal removed: `PressTest` `TestRunRefusesEveryChannelWithChangesStoppedAndWritesNoRecord` red on all three channels, and `executor.test.sh` row 3 red (`records 3`); reverted.
mutation: the uid-length check dropped (`If 0 Quit`): `TestACreatedUidLongerThanTheObjectsLimitIsRefusedNotCut` red (no call made, cause); reverted.
mutation: `@now` left unreplaced (`Resolved`'s test `If 0`): `TestAPlanIsAppliedRowByRowAndNowBecomesTheInstant` red (the product refuses the text); reverted.
mutation: the `PathOf` fix reverted: `DataApiTest` `TestThePathIsTheLowerCaseNameAndS` red, and `ExecutorTest` red on every test that makes a lot (eight tests); reverted.
mutation (review pass): the op check dropped (`CheckRow` `If 0 Quit`): `TestAMalformedPlanIsRefusedBeforeAnyCall` case 3 red (a call is made and the cause is the write-time text); reverted.
mutation (review pass): a delete not marking the row as gone (`Set state(object, uid) = 0` removed): `TestARowThatIsMissingOrExistsAlreadyIsRefusedBeforeAnyCall` case 5 red (a line is created on a deleted order); reverted.
mutation (review pass): the `ERROR #n` prefix not stripped in `Reason`: `TestWhenTheCallOfRowKFailsTheRowsBeforeItArePutBackInReverseOrder` red on every row; reverted.
mutation (review pass): `Hang 0.05` in `Call`: `Test172SetsAreAppliedAndPutBackEachWithinTheBudget` red (13 s and 24 s against 5); reverted.
mutation (review pass): a copy of `executor.test.sh` that skips `ci/stack.sh restore`: row 5 red (`changesStopped is not false`, `RES stopped 1`); the stack restored after. Row 2 (the status call says true while stopped) reads the node that `StopChanges` sets and that row 1 reads through the seam: no change to this story's code turns row 2 red while row 1 stays green; it is the integration observation of the Epic 1 status call, pinned by `StatusTest` on its side.
mutation (QA, DW-326): the `Catch` of `Executor.Apply` emptied (its `Set failure = "Row " _ place _ " raised " ...` line deleted): `ExecutorTest` `TestAnExceptionInTheApplyOfRowKPutsTheRowsBeforeItBack` red on all nine rows (status OK, result not failed, the row not put back from row 2); reverted from a copy, `git status` identical to before.
mutation (QA, DW-326): the `Catch` of `Executor.PutBack` emptied (its `Set failure = ..Label(...) _ " raised " ...` line deleted): `TestAnExceptionInAPutBackStopsChangesAndKeepsTheJournalRows` red (result `failed` not `not-put-back`, changes not stopped, journal rows cleared); reverted. Both Catch mutations were applied together in one reload and each test went red alone; the other 11 methods stayed green.
(QA) Tests added, no new file: `ExecutorTest` `TestAnExceptionInTheApplyOfRowKPutsTheRowsBeforeItBack` and `TestAnExceptionInAPutBackStopsChangesAndKeepsTheJournalRows`, and a throwing mode in `ExecutorFixture` (`^OcuDocket.Test("executor","throw",n)`). `ExecutorTest` on stack q101: 13 methods, all pass.
mutation not recorded: `Journal.Rows` returning an error for an unopenable row (a defensive branch with no test that can make a journal row unopenable).
(Each mutation was applied to a copy of the class loaded into s101 with the repository file untouched, run, and the original class loaded back; the repository files were never edited by a mutation.)

Results (code review, throwaway stack cr101 from `ci/stack.sh up --name cr101`, torn down after; the patched classes loaded with `docker cp` and `$System.OBJ.Load`, all compiled clean):
- Before the patches, `ExecutorTest` had 13 of 13 passing, with QA's tests. The 172-row runs read 3 and 3 clock seconds while two other epics' stacks ran.
- After the patches, `ExecutorTest` has 15 of 15 passing (two new methods). The 172-row runs read 2 and 3 clock seconds, and the class leaves no journal row and changes not stopped. `PressTest` has 8 of 8 passing and `DataApiTest` 7 of 7. `ci/tier2/executor.test.sh` gave 11 PASS lines and rc 0; row 1 leaves the not-put-back run's two journal rows, and row 5 reads them gone after the restore.
- Measured: the change item's job runs as `_Ensemble` with `%All`. A throwaway command sent through `Press.Run` called `Journal.Record`, `Rows` and `Clear`, and all three succeeded. An order of 250 lines is served with all 250 in `lineItems`, and its delete removes all 250.
- `ci/layers.py`, `ci/signature.py`, `ci/clock.py` and `bash ci/static-checks.sh` all pass. The `\bundo\b` grep finds nothing. `rg -l 'Store.Journal' src` lists `Flow/Executor.cls`, `Store/Journal.cls`, `Test/Flow/ExecutorTest.cls` and `Test/Flow/ExecutorFixture.cls`. `ci/tests/executor-scope.test.sh` passes, with all 8 mutants red. `ci/tests/[a-m]*` and `[n-z]*` gave no RED line.

mutation (code review): the guard on the put-back's journal read removed (`Journal.Rows` called bare in `PutBack`): `TestAJournalThatCannotBeReadStopsChangesBeforeAnyPutBackCall` red (the parsing exception escapes `Apply`); reverted.
mutation (code review): a deleted order's lines put back only until one fails (`While $$$ISOK(sc) && ...`): `TestThePutBackOfADeletedOrderTriesEveryLine` red (4 calls, not 5); reverted.
mutation (code review): a deleted lot not put back (`PutBackRow` returns empty for a `ProductInventory` delete): `TestWhenTheCallOfRowKFails...` and `TestAnExceptionInTheApplyOfRowK...` red at row 10 only (the calls and the read-back); reverted. These three were loaded together in one copy, and each went red in its own test.
mutation (code review, AC 1): the executor sets `orderValue` 0 on every order row (`Resolved`): `TestAPlanIsAppliedRowByRowAndNowBecomesTheInstant` red on "the order's value is as it was"; reverted.
mutation (code review): an order delete that does nothing (`Call` returns OK for a `purchaseorders` delete): the happy path red on "the deleted order is gone" and "and so is its line"; reverted. This one and the AC 1 mutation were loaded together, and each went red on its own assertion.
mutation (code review, AC 5): `// Do ##class(OcuDocket.Store.Journal).Clear(1)` appended to `src/OcuDocket/Api/Status.cls` in the working tree: `ci/tests/executor-scope.test.sh` red ("only the executor and the tests name the journal: src/OcuDocket/Api/Status.cls"); restored with `git checkout`, and `git status --short` was unchanged.
observed (code review): `executor.test.sh` row 5's `RES journal 0` follows the restore. Row 1 leaves the not-put-back run's journal rows, and a copy that skips the restore fails row 5 (the review pass's mutation above).
mutation not recorded: the unopenable-row status of `Journal.Rows` (`%OpenId` fails). It reaches the same `If $$$ISERR(sc)` branch of `PutBack` that the garble test pins.

Shared surfaces:
- `PathOf`'s result for names that end in `y` (`DataApiTest`).
- `^OcuDocket.State` `changesStopped`. `StatusTest`, `ChangesTest` and `status.test.sh` assume it is off. Every test that stops changes restores the state or runs a restore.
- `Press.Run`'s behavior while changes are stopped.
- The new table `OcuDocket_Store.Journal`.
- The set of `ci/tier2/*.test.sh` scripts (search `ci/tests` for a count of them).
- The set of `ci/tests/*.test.sh` scripts (code review added `executor-scope.test.sh`; the static job runs them by glob, and no test counts them).
- Product rows: only `zz-exec-` uids.

Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `OcuDocket.Flow.Executor.Apply` applies a plan's rows all or nothing: it checks every row first, journals each before-state in the new `OcuDocket.Store.Journal`, makes one data API call per row through the overridable `Call`, puts rows k-1 to 1 back in reverse order when a call fails, and stops changes when a put-back fails. `Press.Run` refuses every press with `changes-stopped` while changes are stopped. `PathOf` now serves `productinventories`, and `DataModel.UidLength` gives the uid limit (DW-241).

**Files changed.**
- `src/OcuDocket/Flow/Executor.cls` (new): the executor; `Apply` is its only public method.
- `src/OcuDocket/Store/Journal.cls` (new): the change journal table, one writer.
- `src/OcuDocket/Flow/Press.cls`: the `changes-stopped` refusal before the press record.
- `src/OcuDocket/Product/DataApi.cls`: `PathOf` `ies` rule (footprint extension).
- `src/OcuDocket/Product/DataModel.cls`: `UidLength` (footprint extension).
- `src/OcuDocket/Test/Flow/ExecutorFixture.cls`, `ExecutorTest.cls` (new, 11 tests), `PressTest.cls`, `src/OcuDocket/Test/Product/DataApiTest.cls` (footprint extension): tests.
- `ci/tier2/executor.test.sh` (new, footprint extension): the five-step tier 2 script.

**Footprint extensions:** `src/OcuDocket/Product/DataApi.cls`, `src/OcuDocket/Product/DataModel.cls`, `src/OcuDocket/Test/Product/DataApiTest.cls`, `ci/tier2/executor.test.sh`. No contended path is edited. The tier2 job used 372 s of its 20 minutes (31 percent), so `.github/workflows/ci.yml` is unchanged.

**Review.** Patches applied: 4 medium (error prefix doubled in `cause`; `Journal.Rows` skipping an unopenable row; no malformed-plan test; no test for a reference to a row an earlier row deletes) and 2 low (journal doc; missing mutation lines). Deferred: 1 (the Catch paths have no test). Rejected with reasons in the Review Triage Log: row k not put back after an ambiguous failure (spec-bound), `Clear` status, locking, unreachable plan shapes, `PathOf` for custom objects, the whole-second 172-row bound, scratch folder handling, `UidLength` custom-object assertion and the dataset reads.

**Deviation to know (decision o2, recorded in Design Notes).** The executor reads existence and an order's lines through `DataApi.Get`, not by SQL, because a new `%ExecDirectNoPriv` read is a veto item (U-56) and `ci/tests/python-unit.test.sh` pins it. The lead can add the SQL reads through that veto item later. The 172-set runs measured 2.3 s, 2.3 s and 3.2 s (put-back run), under the 5 s bound.

**Follow-up review recommended: true.** Four medium findings were patched in one pass; the unverified risk is the `Journal.Rows` error branch, which has no test that can make a journal row unopenable.

**Verification performed.** On stack `s101` (torn down): `ExecutorTest` 11 methods, `PressTest`, `DataApiTest`, `ChangesTest`, `StatusTest` and `ci/tier2/executor.test.sh` passed (the last two classes by the implement stage; `ExecutorTest` and `executor.test.sh` again after the review patches); all review and implement mutations went red and were reverted. After the last patch: `ci/tier.sh 2` rc 0 (61 classes, 534 methods, 10 scripts, 372 s); `ci/layers.py`, `ci/signature.py`, `ci/static-checks.sh` pass; no `undo` hit; `Store.Journal` used only by `Flow/Executor.cls`, `Store/Journal.cls` and the test; `ci/tests/[a-m]*` and `[n-z]*` no RED. Slot B compile of `Executor`, `Journal` and `ExecutorTest` clean (compile only).

**Residual risks.** The 172-row bound asserts in whole clock seconds with about 1.8 s of margin on this machine; a slower hosted runner could close it. Only `PurchaseOrder` deletes journal and put back child lines (other cascades untested).
