---
title: "Story 3.7: Serve a warning's head record in the shared shape"
type: 'feature'
created: '2026-12-04'
status: 'done'
baseline_revision: '9a4d0716d807210ca5a4613fcfdb34d3f2491ba8'
baseline_commit: '9a4d0716d807210ca5a4613fcfdb34d3f2491ba8'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** No class turns a record that carries the head into the warning part of the `humidity` contract (`Warning`). Epic 7's Humidity area, the strip and a settled decision's copy have nothing to serve from, and each would otherwise build the shape on its own (AD-28: "two servers of one warning").

**Approach:** One class, `OcuDocket.Flow.Shape`, turns a head record into the contract's `Warning`: the head, the facts as figures or instants with their notes, the source, the data time, the assumption, and an optional soft goods block that only a provider class (a later story's new file) can add. Every text comes from the kind's catalog through the renderer and every figure from the formatter. A failed record is served from its row as it stood. A tier 2 script validates the shaped test warning against the contract, and a tier 1 check pins that no other source file builds the block.

## Boundaries & Constraints

**Always:**
- **The shape** (`OcuDocket.Flow.Shape`, AD-28) is the one class that builds a `Warning`:
  - `ClassMethod WarningOf(objectName As %String, row As %DynamicObject, context As OcuDocket.Core.Context = "") As %DynamicObject`: builds the warning from a row (the record's attributes by name). It throws what the renderer or formatter throws.
  - `ClassMethod Warning(objectName As %String, uid As %String, context As OcuDocket.Core.Context = "", Output warning As %DynamicObject) As %Status`: reads the row by SQL from `SC_Data.<objectName>` by `uid` (no row ID, AD-13), then calls `WarningOf`. Refusals, as statuses made with `OcuDocket.Api.CodedError` (`CodeOf` reads the code back):
    - an object that is not one of `Ops.AfterInstall.HeadObjects()`: code `internal`;
    - a uid with no row: code `not-found`;
    - anything `WarningOf` throws: code `internal`, the thrown text kept in the status.
- **The result** (key order as listed):
  - the head: `uid`, `kind`, `subject`, `state` as stored; `issueUid` and `listedAt` as JSON null when empty. They are copied in one loop over the head's names (a `Parameter HeadNames`), so the shape names no head key in a write (`issue-calls.test.sh` rule (d) stays as it is);
  - `cause`, only when `state` is `failed`;
  - `title`: `Render("<kind>.warning.title", params)`, where `params` holds, for each fact with a figure, the fact's name mapped to the figure's `text` (for `OcuHumidPeriod`: `{"length": "12 hours", "highest": "93%"}`); every parameter is set with the type `string`;
  - `facts`, in the order of the object's fact list. Each fact is `{name, figure | at, notes}`:
    - `name` = `Render("<kind>.<fact>.name")`;
    - `notes` = `[Render("<kind>.<fact>.note")]` when `Renderer.Has` that key, else `[]`;
    - by the fact's format: `at` → `at` = the column's instant as stored; `count` → `figure` = `Formatter.Figure(Formatter.Count(value, Render("<kind>.<fact>.one"), Render("<kind>.<fact>.many")), value)`; `humidity` → `figure` = `Formatter.Figure(Formatter.Humidity(value), value)`. A figure's `value` is the stored number as a string ("12", "93").
  - `source` and `dataTime`, as stored;
  - `assumption`: `Render("<kind>.warning.assumption")`;
  - `softGoods`: only when the state is not `failed` and the one loaded subclass of `OcuDocket.Flow.SoftGoods` (`Core.Subclasses.Loaded`, so its `Step` must be on) answers an object from `Block(objectName, row, context)`. Absent when none is loaded or it answers `""`. Two or more loaded subclasses throw an error whose text names each of them.
- **The facts of each head object** live in the shape, in `XData WarningFacts` (JSON), keyed by object name. `OcuHumidPeriod`'s list: `start` (format `at`, column `start`), `length` (format `count`, column `hours`), `highest` (format `humidity`, column `highest`).
- **Catalog keys a kind supplies** (named in the class doc): `<kind>.warning.title`, `<kind>.warning.assumption`, and for each fact `<kind>.<fact>.name`, the optional `<kind>.<fact>.note`, and for a `count` fact `<kind>.<fact>.one` and `<kind>.<fact>.many`.
- **The soft goods seam** (`OcuDocket.Flow.SoftGoods`, abstract, extends `%RegisteredObject`, `Parameter Step As STRING;` left empty): `ClassMethod Block(objectName As %String, row As %DynamicObject, context As OcuDocket.Core.Context) As %DynamicObject` returns `""`. A later story adds one subclass as a new file, with its `Step`, that answers the contract's `SoftGoods`; it edits no file of this story.
- `OcuDocket.Text.Renderer` gains `ClassMethod Has(key As %String) As %Boolean`: 1 when the catalog the key's prefix names (a loaded one) holds the key, else 0. It never throws and shares `Template`'s lookup.
- Text: no sentence is built outside the renderer, no figure outside the formatter; a parameter never holds a clock time (AD-15). The shape reads no clock (AD-3) and writes nothing: its only SQL is the one `SELECT`, and it calls no `DataApi` method.
- Tests that write open records hold the reconciler's pause on every path (`IssueKpiFixture.Load`/`Unload`). Tier 2 checks run only on throwaway stacks from `ci/stack.sh`, never slot A. Every release tree goes in a uniquely named folder (DW-165).

**Never:**
- No consumer is wired: no edit of `Api/Humidity.cls` (it stays `not-built`; `contract-step-one.test.sh` pins it), the strip or the decision copy. No edit of `contract/`, `ci/seams.txt`, `release/steps`, `src/OcuDocket/BI/**` or any other contended path. No new public method on `OcuDocket.Text.Formatter` (its seam is an open `Public()` selector, so one would show in the seams diff).
- No committed soft goods provider and no committed catalog that holds the shape's keys outside `src/OcuDocket/Test/`: the providers and keys of this story are test-only and compiled at run time.
- No row, option or action in the warning part (AD-19, AD-28). No product call, no clock read, no write to any table.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Shape: open | an open test warning: source `recorded-sample`, start `2026-12-11T09:00:00Z`, 12 hours, highest 93, data time `2026-12-11T05:30:00Z`; no provider loaded | `Warning` answers OK. Head as stored; `issueUid` and `listedAt` are null; no `cause`, no `softGoods`. `title` equals `Render("zz-test-warning.warning.title", {"length":"12 hours","highest":"93%"})`. Facts in order `start` (`at` = the start, no `figure`), `length` (`{"12 hours","12"}`), `highest` (`{"93%","93"}`); each name equals its render; only `highest` has a note, equal to its render; the others have `[]`. `source`, `dataTime` as stored; `assumption` equals its render. It validates against `Warning`. | none |
| Shape: listed | that warning after `CandidateWriter.RecordIssue` and `RecordListed` | `issueUid` and `listedAt` are the stored strings. It validates. | none |
| Shape: failed | a warning failed by `CandidateWriter.RecordFailed` with cause `product`, with a test provider loaded | `state` `failed`, `cause` `product`, its facts as stored, no `softGoods`. It validates. | none |
| Shape: soft goods | an open warning, one test provider loaded at step `1` | `softGoods` is exactly the provider's block, and it validates. With the provider removed, it is absent. | none |
| Shape: two providers | an open warning, two test providers loaded | `Warning` answers an error whose text names both provider classes. | refused |
| Shape: refused | object `OcuSetting` (no head), or a uid with no row | an error status: code `internal` for the object, `not-found` for the uid. | refused |
| Has | `common.error.not-open`; `common.error.no-such-key`; `nosuch.thing.part`; `""` | 1; 0; 0; 0. None throws. | none |

</intent-contract>

## Code Map

- `src/OcuDocket/Flow/` (Epic 3's footprint): `Shape.cls` and `SoftGoods.cls` are new. `CandidateWriter.cls` `RecordIssue` L171, `RecordListed` L178, `RecordFailed` L191: the tests' way to set `issueUid`, `listedAt` and the failed state; `RecordFailed` L194 (`%ExecDirectNoPriv` "SELECT ... FROM SC_Data." _ objectName _ " WHERE uid = ?") is the sibling read for `Shape.Warning`.
- `src/OcuDocket/Ops/OcuHumidPeriodObject.cls` L24-39: the attributes (head, `cause`, `source`, `start`, `hours` Integer, `highest` Numeric, `dataTime`). Its doc L6-8 already says the soft goods block is worked on read, not stored. `Ops/AfterInstall.cls` `HeadObjects()` L230: the object names `Warning` accepts.
- `src/OcuDocket/Core/Subclasses.cls` `Loaded(base)` L32: subclasses whose `Step` is on (the base is never in the list).
- `src/OcuDocket/Text/Renderer.cls`: `Render` L8; `Template` L53-62 (catalog by prefix via `Subclasses.ByPrefix`, then `Entries()`; throws through `Formatter.Refuse`), which `Has` shares (split the lookup so `Has` asks without throwing); `Value` L65-75 refuses a non-string or clock-time parameter. `ci/signature.py` L249 pins only `Render` and `RenderForRecord`, so `Has` needs no seams edit.
- `src/OcuDocket/Text/Formatter.cls`: `Count` L38 (whole numbers only), `Humidity` L74, `Figure` L101. Pinned as `Public()` (`ci/signature.py` L250): add nothing public.
- `src/OcuDocket/Api/CodedError.cls`: `%New("not-found").AsStatus()` makes a coded status; `CodeOf(sc)` L18 reads it.
- `contract/humidity.json`: `Warning` L167-240 (required `uid, kind, subject, state, issueUid, listedAt, title, facts, source, dataTime, assumption`; `cause` and `softGoods` optional; no additional properties; `source` enum `weather-source`, `recorded-sample`), `Fact` L241-263 (`name`, `notes` required; optional `figure` or `at`), `SoftGoods` L264-286 and `SoftGoodsGroup` L287-303. `contract/common.json` `Figure` L189-202 (`text`, `value`, both strings) and `Instant` L203-207.
- `ci/contract.py`: `bundle_contract` L262 merges every file's `components.schemas` flat into one document (so `Warning` is `#/components/schemas/Warning`); `contract_path` L436; `validate_node` L363; `validate_answer` L466 is the pattern; `main` L490-525 and its usage line L524. `ci/tests/contract.test.sh` L141-170 is the `validate` test pattern (`refuse` helper).
- `ci/tests/issue-calls.test.sh`: the shape of a tier 1 source pin (embedded `pins.py`, a tree copy of tracked and untracked `src`/`python` files, then one `mutant` per rule). Rule (d) `HEAD_WRITE` L39 flags `"issueUid":`, `%Set("issueUid"` and `.issueUid =` (also `listedAt`) outside `CandidateWriter.cls`: the reason for the head loop.
- `ci/tier2/step-one.test.sh`: header style, the `OCD_TIER_*` variables, `session()` L36-37 (`RES` lines), and `contract.py validate` L140. `ci/tier.sh` runs every `ci/tier2/*.test.sh` and every `OcuDocket.Test.*Test` outside `Tier3`, so new files need no registration.
- Tests:
  - `src/OcuDocket/Test/Product/IssueKpiFixture.cls`: `CatalogSource` L24-39 (prefix `zz-test-warning`, step `@STEP@`; its three long issue texts are Story 3.2's cut tests and stay); `Load` L133 / `Unload` L152 (pause the reconciler, switch steps `0 1`, compile, delete in the safe order); `Record(uid, kind, state)` L278, which writes source `zz-test` (refused by the contract's enum); `Uid` L22.
  - `src/OcuDocket/Test/Flow/IssueKpiTest.cls` L1-34: the class shape to copy (`Ready`, `OnBeforeAllTests` stops where `Config.InstallEnded()` is empty, `Guard()`).
  - `src/OcuDocket/Test/Core/ClassFixture.cls`: `Source(owner, xdata, name, prefix, step)` and `Create`/`Remove`, to compile a provider from an XData at run time.
  - `src/OcuDocket/Test/Text/RendererTest.cls` L19-37: the keys `common.error.not-open`, `common.error.no-such-key`, `nosuch.thing.part` it already uses.
- Prior plan reused: `_bmad-output/implementation-artifacts/split/3-3-plan-before-split.md` (tasks 8-13 and half of 14), re-checked against the tree after Story 3.3.

## Tasks & Acceptance

**Execution:**
1. `src/OcuDocket/Text/Renderer.cls` -- add `Has(key)` per the Boundaries, sharing one lookup with `Template` -- the shape's optional notes.
2. `src/OcuDocket/Flow/SoftGoods.cls` (new) -- the abstract seam per the Boundaries. Its doc says a later story adds one subclass as a new file with its `Step`, answering `SoftGoods`, and that the storm warning's block comes from the engine function of step `soft-goods` behind it (AD-28).
3. `src/OcuDocket/Flow/Shape.cls` (new) -- `HeadNames`, `XData WarningFacts`, `WarningOf`, `Warning` per the Boundaries. The class doc states the contract: the result, the catalog keys a kind supplies, the fact formats, the soft goods rule, the refusals, and its consumers (Stories 7.2, 10.4, 10.2, 9.2) -- AD-28's one class.
4. `src/OcuDocket/Test/Product/IssueKpiFixture.cls` -- add the shape's keys to `CatalogSource` (`zz-test-warning.warning.title` with `{length}` and `{highest}`, `.warning.assumption`, `.start.name`, `.length.name`, `.length.one`, `.length.many`, `.highest.name`, `.highest.note`; short texts, no clock time); `Record` gains an optional last argument `source` (default `zz-test`, so existing callers are unchanged).
5. `src/OcuDocket/Test/Flow/ShapeTest.cls` (new, tier 2, stack only; shaped like `IssueKpiTest`: stops where no install has ended; `IssueKpiFixture.Load` in `OnBeforeAllTests`, `Unload` in `OnAfterAllTests`; each test writes its own record with `Record(Uid, , , "recorded-sample")` and removes it and any provider it compiled in `OnAfterOneTest`) -- tests `TestAnOpenWarningIsShapedFromItsRecordWithEveryTextFromTheCatalog`, `TestAListedWarningCarriesItsIssueAndListedAt`, `TestAFailedWarningIsServedAsItStoodWithItsCauseAndNoSoftGoods`, `TestSoftGoodsArePresentOnlyWhenOneProviderGivesThem` (rows soft goods and two providers; providers compiled with `ClassFixture` from an `XData ProviderSource` at step `1`), `TestANonHeadObjectAndAMissingRecordAreRefused`; plus `ClassMethod Samples() As %DynamicObject` (not a test) returning `{open, listed, failed, softGoods}` shaped warnings, which loads and unloads the fixture itself and removes its records and provider on every path.
6. `src/OcuDocket/Test/Text/RendererTest.cls` -- add `TestHasSaysWhetherTheCatalogHoldsTheKey` (row Has).
7. `ci/contract.py` -- add `validate-schema <contract-file> <schema-name> <json-file> [root]`: validates a value against `#/components/schemas/<schema-name>` of the bundled contract, reusing `bundle_contract`, `contract_path` and `validate_node`; the schema must be declared in that contract file's own `components.schemas` (else `FAIL $: schema: ...`). Output and exit codes as `validate` (`PASS`/0, `FAIL ...`/1, usage/2); update the usage line and the module doc.
8. `ci/tests/contract.test.sh` -- `validate-schema`: a good `Warning` passes; one missing `assumption` fails with `$: required`; a schema name the file does not declare fails; header comment updated.
9. `ci/tier2/warning-shape.test.sh` (new; header like `step-one.test.sh`) -- one session prints `RES sample <name> <json>` per sample from `OcuDocket.Test.Flow.ShapeTest.Samples()`; each sample is validated with `ci/contract.py validate-schema contract/humidity.json Warning`; a control (the open sample without `assumption`) must be refused; a missing sample is a failure; prints `warning_shape_fails=<n>` and exits non-zero when n > 0.
10. `ci/tests/warning-shape.test.sh` (new, tier 1, modeled on `issue-calls.test.sh`) -- in the tracked and untracked files of `src/` and `python/` outside `src/OcuDocket/Test/`: (a) only `src/OcuDocket/Flow/Shape.cls` holds `"assumption"` or `"softGoods"` (quoted); (b) `Shape.cls` exists and holds both; (c) `Shape.cls` writes nothing: no `DataApi).`, no `INSERT`, `UPDATE` or `DELETE`. One mutant per rule goes red; prints `warning_shape_static_fails=<n>`.

**Acceptance Criteria:**
- Given the test warning open, listed, failed, and with one test soft goods provider, when `Shape.Warning` shapes it, then each result validates against `contract/humidity.json#/components/schemas/Warning` (`ci/tier2/warning-shape.test.sh`, tier 2) and the Shape rows of the matrix hold (`ShapeTest`).
- Given the source tree, when `ci/tests/warning-shape.test.sh`, `issue-calls.test.sh`, `contract.test.sh`, `contract-step-one.test.sh` and `ci/static-checks.sh` run, then each passes, each new mutant goes red, and the seams diff is empty.
- Given the contract, when `ci/contract.py validate-schema` checks a value, then a valid `Warning` passes and an invalid one fails with its JSON path and keyword (`contract.test.sh`).

### Review Findings

Code review 2026-12-04 (full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 26 raw findings, 13 entries after grouping: medium 2, low 11; 7 rejected.

- [x] [Review][Patch] (medium) Pin (a) misses a second builder written as a property assignment (`Set warning.softGoods = block`) or with single-quoted keys in Python; the sibling `issue-calls.test.sh` rule (d) covers the assignment form [ci/tests/warning-shape.test.sh:30]
- [x] [Review][Patch] (medium) Only the open and failed states are shaped, so "soft goods unless failed" and "cause only when failed" are pinned at one boundary: narrowing `If 'failed` to `state = "open"` stays green [src/OcuDocket/Test/Flow/ShapeTest.cls]
- [x] [Review][Patch] (low) Pin (c) misses a write through `CandidateWriter`, a `$ClassMethod` call on the data API other than `Update`, or `%Save` [ci/tests/warning-shape.test.sh:31]
- [x] [Review][Patch] (low) `validate-schema` (and `validate`) validate against a bundle that reports a schema defined twice, so a same-named schema of another file can replace the one checked [ci/contract.py:496]
- [x] [Review][Patch] (low) Rule 2: `validate_schema` repeats `validate_answer`'s bundle, contract-file and value reads (the defect above sits in both copies) [ci/contract.py:493]
- [x] [Review][Patch] (low) `contract.test.sh` checks the nested instant without its keyword, and its good `Warning` has no `softGoods`, so the `SoftGoods` schema is validated only at tier 2 [ci/tests/contract.test.sh:117]
- [x] [Review][Patch] (low) Stale test docs after QA: the tier 2 header names one control (now eleven and a presence check); the `ShapeTest` class doc omits the provider tests [ci/tier2/warning-shape.test.sh:1, src/OcuDocket/Test/Flow/ShapeTest.cls:1]
- [x] [Review][Patch] (low) The `Shape` class doc does not state the refusals (Task 3) [src/OcuDocket/Flow/Shape.cls:1]
- [x] [Review][Patch] (low) A provider that throws fails the whole warning (`internal`), which neither `WarningOf` nor `SoftGoods.Block` documents [src/OcuDocket/Flow/Shape.cls:74, src/OcuDocket/Flow/SoftGoods.cls:14]
- [x] [Review][Patch] (low) `FactOf` calls the renderer and formatter through `$ClassMethod` on class-name strings, unlike the rest of the class and `KpiDeclaration`; a misspelled method compiles [src/OcuDocket/Flow/Shape.cls:106]
- [x] [Review][Patch] (low) `ShapeTest` and `Samples()` do not clear providers or records an aborted earlier run left on the stack [src/OcuDocket/Test/Flow/ShapeTest.cls:63]
- [x] [Review][Patch] (low) No recorded green run of the seven `ShapeTest` methods or of the tier 2 script with QA's controls [spec Verification]
- [x] [Review][Defer] (low) `Shape` and `SoftGoods` signatures are not pinned in `ci/seams.txt`, though Stories 7.2, 9.2, 10.2 and 10.4 build on them — deferred: spec-bound (the spec forbids editing `ci/seams.txt`; `CandidateWriter`, the other Epic 3 seam, is not pinned either)

Patches applied (12): pin (a) takes either quote and a property assignment, pin (c) the data API by name, the candidate writer and `%Save` (four new mutants); `contract_and_own` in `ci/contract.py` serves `validate` and `validate-schema` and refuses a bundle that defines a schema twice; `contract.test.sh` pins the nested instant's keyword, validates a `Warning` with a soft goods block and refuses a schema defined twice; the tier 2 header, the `ShapeTest` class doc, the `Shape` class doc (refusals), `WarningOf` and `SoftGoods.Block` (a provider that throws fails the warning) are current; `FactOf` calls `Renderer` and `Formatter` directly; `ShapeTest` and `Samples()` run `Clean()` after the fixture loads; `TestAWarningInAnyOtherStateHasNoCauseAndKeepsItsSoftGoods` added (8 methods).

Review run (stack cr37r, from the working tree, torn down after): `ShapeTest` 8/8 twice (and a third time with a leftover provider compiled first), the reconciler item running after each; `ci/tier2/warning-shape.test.sh` rc 0, `warning_shape_fails=0` (4 samples, 11 controls, the presence check). Tier 1: `warning-shape` (12 mutants), `contract`, `issue-calls`, `contract-step-one`, `catalogs`, `layers`, `clock`, `steps`, `ci/static-checks.sh` each rc 0; the seams diff is empty. The tier 2 totals are now +8 methods over the base.

Rejected:
- `false` Edge: an empty head value read as `$Char(0)` - no writer stores an empty `issueUid`, `listedAt` or `cause` (`RecordIssue`, `RecordListed`, `RecordFailed` write values; a create omits them), and the one test that sends `""` (`ReconcileTest`) reads it back as `""`.
- `false` Auditor: `ShapeTest` uses its own uids, not the fixture's `Uid` - `PurgeRecords` removes every `zz-test-%` uid, so cleanup is the same.
- `low` Auditor: Task 8 says `$: required` while the output is `$.assumption: required` - the fix edits the spec; AC3 holds.
- `low` Auditor: the Shared surfaces line says +6 tier 2 methods (now +8) - the fix edits the spec; the run below records the count.
- `low` Blind: `WarningOf`'s row is not a public contract for list consumers - consumers call `Warning` by uid; exposing a row reader adds public surface. Reopen if a consumer needs `WarningOf` with its own row.
- `low` Blind: each `Warning` parses the facts XData twice and runs several subclass queries - one or two warnings are served; the fix is a restructure.
- `low` Edge: a provider's non-object answer is dropped and an array is served - as the earlier triage ruled, the provider's contract; the fix adds guards.

## Spec Change Log

## Review Triage Log

### 2026-12-04 - Review pass
- verdicts: 26 findings - high 0, medium 1, low 24, false 0, maybe-false 1
- findings:
  - `[low]` `[patch]` Blind: the tier 2 script leaves its scratch folder - a `trap` removes it, as `step-one.test.sh` does.
  - `[low]` `[patch]` Blind: `ShapeTest.Samples()` has no stack-only guard - it now answers an `error` sample and changes nothing where no install has ended.
  - `[low]` `[reject]` Blind: pin (c) is a text match that an indirect write or a comment word could fool - the pin is the one the spec defines (Task 10); a stronger parse is more than a direct correction and nothing user-reachable fails.
  - `[low]` `[reject]` Blind: pins (a) and (b) accept a quoted key in a comment - as specified (Task 10); the mutants cover the cases the spec names.
  - `[low]` `[reject]` Blind: `Has`, `SoftGoods` and `Shape` are not in `ci/seams.txt` - the spec fixes the seams diff as empty and `signature.py` pins `Render` and `RenderForRecord` only.
  - `[low]` `[reject]` Blind: `Has` answers 0 when the catalog lookup throws - the spec says `Has` never throws; `Render` of the same key still throws.
  - `[low]` `[patch]` Blind: `ReadRow` ignores a fetch error and a provider's wrong-shaped answer is dropped - the fetch error now answers `internal` (the `SQLCODE` check after `%Next`); the provider's answer is the provider's contract (the matrix says absent when `""`), so that part is rejected.
  - `[low]` `[reject]` Blind: branches of `Shape` no test reaches (unknown format, no fact list, empty cause, thrown render) - unreachable from the shipped XData and the writer, which never stores a failed record without a cause.
  - `[low]` `[reject]` Blind: the tier 2 script hides a stack failure behind its `grep '^RES '` - the same `session` helper as `step-one.test.sh`; a stack failure shows as four missing-sample failures.
  - `[low]` `[reject]` Edge: an empty or invalid `dataTime`, `source` or instant is served as stored - the writer validates them at write time (AD-1); the tier 2 validation shows a bad one.
  - `[low]` `[reject]` Edge: a provider's non-object answer is dropped - same as the Blind row above.
  - `[low]` `[reject]` Edge: soft goods are added for settled and withdrawn warnings - the spec's rule is "not failed" (AD-27 names failed only); changing it is a spec change.
  - `[maybe-false]` `[reject]` Edge: a failed record with an empty `hours` or `highest` cannot be served - the writer stores both on every head record; would settle it: a head record stored without them (none is written).
  - `[low]` `[reject]` Edge: `Has` hides a throwing catalog - same as the Blind row above.
  - `[low]` `[patch]` Edge: `Samples()` skips `Unload` when `Clean` throws - `Clean` is now in a `Try`, so `Unload` runs on every path.
  - `[low]` `[reject]` Edge: pin (c) regex bypass and false alarm on a comment - same as the Blind row above.
  - `[low]` `[patch]` Edge: a provider's `row` holds only the shape's columns - `SoftGoods.Block`'s doc now names them.
  - `[low]` `[reject]` Edge: the pins are two key literals and one regex - same as the Blind rows above.
  - `[medium]` `[patch]` Gap: the tier 2 script cannot go red when the soft goods block is missing - it now asserts `softGoods` present only in the `softGoods` sample; the mutation `SoftGoodsOf` quits `""` goes red there.
  - `[low]` `[patch]` Gap: the `IsHead` guard has no observable effect in `TestANonHeadObjectAndAMissingRecordAreRefused` - the test now asserts the text, and the mutation line is written.
  - `[low]` `[patch]` Gap: no `mutation:` line for the listed and not-found rows - both written, each applied and observed red.
  - `[low]` `[reject]` Gap: a failed record with an empty cause and the `ReadRow` SQL error branch have no test - the writer never stores a failed record without a cause; the branch needs a broken table.
  - `[low]` `[patch]` Gap: AC2 and AC3 mutation lines are missing or not in the `mutation:` form - written; the two AC3 mutations were applied and went red.
  - `[low]` `[reject]` Gap: pin (c) covers only the shape's own text - as specified.
  - `[low]` `[reject]` Gap: the base `SoftGoods.Block` has no test host - it returns `""`; every test overrides it.
  - `[low]` `[reject]` Intent: `WarningOf` is exercised only through `Warning`'s row read - the row is what `ReadRow` builds and `Warning` is the consumers' call; a hand-built row adds no case.

## Design Notes

**Governing ADs:**
- AD-28: the one shape class; the warning part fixed by the step 1 contract (`Warning` in `humidity.json`); the soft goods block optional, filled later without editing a step 1 file.
- AD-27: a failed record is served from its record as it stood, with its cause and without what is worked on read (rows; here the soft goods block).
- AD-15: text only through the renderer, figures only through the formatter, `{text, value}` figures, clock times as instant fields and never in a sentence.
- AD-14: the shape matches the contract written before both sides; validated by `ci/contract.py`.
- AD-19: a warning has no options and no action.
- AD-1, AD-3, AD-13: a product table read by SQL only; no clock read; no row-ID dependence (read by `uid`).
- AD-2: the soft goods provider is a new file found by subclass query.
- AD-22: tier 1 for the source pin and the validator, tier 2 for the shape on an instance.

No AC contradicts an AD. **AD-28 reading:** "the storm warning's module fills it from one engine function when the scan finds that function" is met behind the seam: the provider subclass a later story adds asks the module, and the step `soft-goods` adds only the engine function; neither edits `Shape.cls`.

**Integration ACs (Rule 1/2): No consumers in this story; the first consumer will be Story 7.2.** None of the consumers is in Epic 3, and `Api/Humidity.cls` stays `not-built`.

**Consumed-by:**
- Story 7.2 (the Humidity area's warnings): calls `Shape.Warning`/`WarningOf` for `storm-warning`; its catalog supplies the keys above, and its title line takes `{length}` and `{highest}` as display texts (for example "Storm warning: high humidity for {length}, up to {highest}."). Withdrawal and failure (Story 3.3) apply unchanged.
- Story 10.4 (the strip) and Story 10.2 (a settled decision's copy): call `Shape`.
- Story 9.2: extends `Shape` for `OcuCandidate` (its facts, options and rows), as the step 2a contract story.
- The step `soft-goods` story (or the storm warning's): adds one `Flow.SoftGoods` subclass as a new file.

**Consumes:** 3.3 (`CandidateWriter.RecordFailed`, the `failed` state and `cause`); 3.1 and 3.2 (`CandidateWriter.RecordIssue`/`RecordListed`, `IssueKpiFixture`); 3.6 (the reconciler pause inside `Load`/`Unload`); 2.3 and 2.4 (`OcuHumidPeriod`, `Warning` in `humidity.json`); 1.2 (`Renderer`, `Formatter`, `ci/contract.py`); 1.10 (`Subclasses.Loaded`).

**Extend, don't copy (Rule 2):**
- `Renderer.Has` reuses `Template`'s catalog lookup (one private lookup both call).
- `Shape` builds figures with `Formatter.Figure`, `Count` and `Humidity`, as `Ops.KpiDeclaration.Figure` does; its row read follows `CandidateWriter.RecordFailed`'s.
- `validate-schema` reuses `bundle_contract`, `contract_path` and `validate_node`; it is `validate_answer` without the operation lookup.
- `ShapeTest` uses `IssueKpiFixture` and `ClassFixture`; it copies `IssueKpiTest`'s four-line `Ready`/`Guard` hooks because the project has no shared `TestCase` base (DW-48).
- `ci/tests/warning-shape.test.sh` copies `issue-calls.test.sh`'s frame rather than adding rules to it: that test pins who calls the issue flow, and the shape is a separate seam with its own name in CI output. `ci/tier2/warning-shape.test.sh` copies `step-one.test.sh`'s `session` helper; each script keeps its own helpers, as the existing ones do.

**Decided in-stage:**
- **The shape class sits in `Flow`** (Epic 3's footprint). The spine's Structural Seed gives "the class that turns a head record into the shape" to the issue seam without naming a package. The lead may record this in the spine (Rule 20).
- **The title's parameters are the facts' figure texts** (`length` "12 hours", `highest` "93%"), not raw numbers: AD-15 puts every displayed figure in the formatter, so a catalog line never adds a `%` or a unit itself, and the title always agrees with the facts. The first plan named the parameters `hours` and `highest` without saying raw or formatted.
- **Fact formats are a closed list (`at`, `count`, `humidity`)** with the generic plural keys `.one` and `.many`; a later head object adds a format in `Shape` only when it needs a new one.
- **The facts live in the shape, keyed by object name, not per kind.** A kind story adds no fact (the storm warning reuses `OcuHumidPeriod`'s three); only a new head object adds a list, and AD-28 gives that to the step 2a contract story (9.2). So AD-2's "no story appends to a shared list" is kept for kind stories.
- **The head is copied by a loop over `HeadNames`.** `issue-calls.test.sh` rule (d) pins that only the writer puts `issueUid` or `listedAt` into a write; the shape builds an answer, not a write, and the new rule (c) pins that it writes nothing. Rule (d) stays unchanged and passes.
- **Soft goods are absent for a failed record** for the same reason AD-27 drops a failed item's rows: the block is worked on read (`OcuHumidPeriodObject` doc L6-8) and would not match the record as it stood.
- **Two providers are an error**, not a choice by name: the spine names one block for one kind; a silent pick would hide a second provider.
- **Refusal codes:** a non-head object is a programming error (`internal`); a missing uid is `not-found`, the code a later area answers with.
- **`Samples()` lives in `ShapeTest`** so the tier 2 script and the unit tests shape the same records; it is not a `Test` method, so `%UnitTest` does not run it.

**Measure first (implement stage; measured on stack s37):**
- `SELECT start FROM SC_Data.OcuHumidPeriod` prepares and runs with SQLCODE 0 undelimited, so `start` needs no delimited identifier; `Shape` delimits every column name anyway (the names come from its own XData). The result metadata types `hours` as client type 5 (integer) and `highest` as 14 (numeric); the shape appends `""` to each stored value, so a figure's `value` is the string "12" and "93" (`%GetTypeOf` answers `string`; `ShapeTest` pins it).
- A session's `RES` line holding a whole sample (653 to 953 bytes here; a 3000-character `RES` line was written whole too) arrives on one line through `ci/stack.sh session`, so the tier 2 script needs no file under `/tmp` in the container.

**Verification record (implement):** tier 2 PASS on a fresh tree: 46 classes, 387 methods, 4 scripts, 253 s (well inside the 20-minute cap, so no cap rework); tier 3 PASS: 3 classes, 17 methods, 1 script (498 s); `ci/install-tier.sh --tree <tree> --down` all checks passed, no FAIL line; `ShapeTest` 5/5 twice (before and after the other classes), `RendererTest` all pass with the one new test, `IssueKpiTest` all pass; the reconciler item ran after each run; no stack left (`ci/stack.sh ls` empty).

**Decided in-stage (implement):**
- A refusal's status is `CodedError.%New(code).AsStatus()` with the text appended by `$$$ADDSC`: `CodeOf` reads the first status (the code), and `GetErrorText` holds the thrown text as well, so the two-provider error names both classes.
- `cause` is served as JSON null when a failed record's cause is empty (the contract allows null); the nullable names are one parameter, `NullableNames`.
- `Renderer.CatalogEntries` (private) is the one lookup `Template` and `Has` share; `Has` also catches anything the lookup throws and answers 0.
- `ci/contract.py` prints through one `report` function for `validate` and `validate-schema`, so the one `print("FAIL " + line)` that `contract-step-one.test.sh` mutates stays single.

**Ledger inbox:** none.

**Footprint extensions (none contended):** `src/OcuDocket/Text/Renderer.cls`; `src/OcuDocket/Test/Product/IssueKpiFixture.cls`, `Test/Flow/ShapeTest.cls`, `Test/Text/RendererTest.cls`; `ci/contract.py`; `ci/tests/contract.test.sh`, `ci/tests/warning-shape.test.sh`; `ci/tier2/warning-shape.test.sh`.

## Verification

Export `TMPDIR` as the session scratchpad. Make folders only with `mktemp -d "$TMPDIR/ocd-e3-37.XXXXXX"`, and never remove them (Rule 22). Build each after-tree from the working tree: a scratchpad `GIT_INDEX_FILE`, `git add -A`, `git write-tree`, then `bash ci/release-tree.sh "$(mktemp -d "$TMPDIR/ocd-e3-37.XXXXXX")/e3tree" --ref <tree>`; each run gets its own uniquely named folder (DW-165). One stateful call per foreground tool call, `timeout: 600000`, output to a scratchpad log; a run the harness moves to the background is waited for, never restarted. A stack session runs one class: `Set ^UnitTestRoot="/tmp/ocd-unit"`, `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")`.

**Commands:**
- (loop) Tier 1, each exits 0 and the diff prints nothing: `bash ci/tests/warning-shape.test.sh` (`warning_shape_static_fails=0`); `bash ci/tests/contract.test.sh`; `bash ci/tests/issue-calls.test.sh`; `bash ci/tests/contract-step-one.test.sh`; `bash ci/tests/catalogs.test.sh`; `bash ci/static-checks.sh`; `python3 -I ci/signature.py print | diff - ci/seams.txt`; `bash -n ci/tier2/warning-shape.test.sh`.
- (loop) Slot A: first `iris_server_info` (`server: "ocudocket-slot-a"`): 2026.1 on port 1960. Then `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of every new or changed class; each compiles clean. No test runs on slot A.
- (loop) `bash ci/stack.sh up --name s37 --from "$D" > "$TMPDIR/s37.log" 2>&1; echo rc=$?`, then one `ci/stack.sh session --name s37 SC` per class: `Flow.ShapeTest` (5/5); `Text.RendererTest` (all pass, 1 more); `Flow.IssueKpiTest` (all pass, fixture unchanged for it); then `ShapeTest` again. After each, `IsItemRunning("OcuDocket Reconciler")` is 1.
- (loop) `(cd "$D" && OCD_STACK_LANE=<the lane of s37: the project name that ci/stack.sh info --name s37 prints> OCD_TIER_STACK=s37 OCD_TIER_URL=<the url= line of that info> OCD_TIER_ROOT="$D" bash ci/tier2/warning-shape.test.sh) > "$TMPDIR/shape.log" 2>&1; echo rc=$?`: rc 0 and `warning_shape_fails=0`. Then `bash ci/stack.sh down --name s37`; `ci/stack.sh ls` lists no `s37`.
- (once) `bash ci/tier.sh 2 --from "$D2" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?`: PASS; methods = the base tree's count + 6 (`ShapeTest` 5, `RendererTest` 1), one more class, one more script. Record its minutes; when they come within 3 minutes of the tier2 job's 20-minute cap, work the cap out again by Story 3.5's rule and record it.
- (once) `bash ci/tier.sh 3 --from "$D3" > "$TMPDIR/tier3.log" 2>&1; echo rc=$?`: PASS, same tier 3 count as the base (the fixture it shares changed).
- (once) `bash ci/install-tier.sh --tree "$D4" --down`: rc 0, FAIL 0 (the new classes compile in the package install).
- (once) `bash ci/tests/python-unit.test.sh`, `bash ci/tests/layers.test.sh`, `bash ci/tests/clock.test.sh`, `bash ci/tests/steps.test.sh`, `bash ci/tests/tier.test.sh`: each passes.

**Shared surfaces:** `IssueKpiFixture`'s catalog keys (added) and `Record`'s signature (an optional argument added); `ci/contract.py`'s usage line and commands (`contract.test.sh`); the tier 2 totals (+6 methods, +1 class, +1 script). `ci/seams.txt` unchanged. Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; applied on a throwaway stack or a tree copy, observed red, restored byte-identical, recorded as `mutation: ... -> red: ...`):**
- mutation: the `assumption` line dropped from `WarningOf` -> red: `ci/tier2/warning-shape.test.sh` (all four samples `$.assumption: required`) and `ShapeTest` open (keys, assumption), failed and soft goods.
- mutation: `NullableNames` without `listedAt` (an empty `listedAt` served as `""`) -> red: `ShapeTest` open (`an empty listedAt is JSON null`) and the tier 2 script (open, failed and softGoods samples: `$.listedAt: oneOf`).
- mutation: soft goods kept for a failed record (`If 'failed {` made `If 1 {`) -> red: `ShapeTest` failed.
- mutation: the provider never asked (`SoftGoodsOf` quits `""` before the call) -> red: `ShapeTest` soft goods (`and has the block`) and the tier 2 script (`sample softGoods: softGoods present is False, expected True`).
- mutation: the two-provider check removed (`If providers.%Size() > 1 {` made `If 0 {`) -> red: `ShapeTest` soft goods (the status, the code and both class names).
- mutation: title parameters as the raw numbers (`one.figure.value` for `one.figure.text`) -> red: `ShapeTest` open (`the title takes the figures' texts`).
- mutation: `Has` answers 1 always -> red: `RendererTest` (`TestHasSaysWhetherTheCatalogHoldsTheKey`) and `ShapeTest` (open, listed, failed, soft goods: `no entry zz-test-warning.start.note`).
- mutation: `validate-schema` drops the `required` differences -> red: `contract.test.sh` (`validate-schema: a Warning without its assumption`).
- mutation: `listedAt` served as null always (`SetValue` made to null it by name) -> red: `ShapeTest` listed (`as a string`, `the listedAt is the stored instant`).
- mutation: the head check removed (`If '..IsHead(objectName) {` made `If 0 {`) -> red: `ShapeTest` refused (`the text says the object carries no head`).
- mutation: a missing uid coded `internal` (`Set code = "not-found",` made `"internal"`) -> red: `ShapeTest` refused (`as not-found`).
- mutation: each of the seven mutants that `ci/tests/warning-shape.test.sh` applies to its tree copy (AC2) -> red: the pin named for it in that script; the script exits 0 only when every one is red.
- mutation: `validate_node` ignores `additionalProperties: false` (`if extra is False:` made `if False:`) -> red: `contract.test.sh` (`validate: an extra field`, and the good-answer cases); the own-declaration check of `validate_schema` skipped (`if False and schema_name not in ...`) -> red: `contract.test.sh` (`validate-schema: a schema of another file`). `contract.py` restored from a copy and checked with `cmp`.
- each tier 1 mutant of `warning-shape.test.sh` goes red as built (seven mutants: two other classes building a key, the class gone, each key gone, a `DataApi` call, an `UPDATE`).

**QA (Rule 19; applied on throwaway stack qa37 by loading a changed copy of one class and restoring it from the working tree, or on `ci/contract.py` with a backup restored by `cp` and `cmp`; the working tree was never left changed):**
- (QA) tests added: `ShapeTest.TestAProviderIsAskedWithTheObjectTheContextAndTheRowAsStored`, `ShapeTest.TestAProviderWithNoBlockOrWithItsStepOffGivesNoSoftGoods` (7 methods now); a `start` type assertion in `TestAnOpenWarning...`; ten controls in `ci/tier2/warning-shape.test.sh` (a figure or highest value as a number, a start, a data time and a listedAt that are not instants, a note that is not a text, a cause the contract does not know, a soft goods figure value as a number, a block without `groups`, a block that is a text); `Provide(name, xdata, step)` and two XData sources (`EchoSource`, `NoBlockSource`) in `ShapeTest`.
- mutation: the provider is given `{}` instead of the row (`SoftGoodsOf`) -> red: `ShapeTest` provider asked (`the provider is asked with the object, the context given and the row`).
- mutation: the provider is given `""` instead of the context -> red: `ShapeTest` provider asked (same assertion).
- mutation: an answer that is not an object is stored (`If $IsObject(block)` made `If 1`) -> red: `ShapeTest` no block (`and the warning has no softGoods`) and the open and soft goods tests.
- mutation: providers listed without the step filter (`SoftGoodsOf` lists every subclass of `SoftGoods`) -> red: `ShapeTest` no block or step off (`a second provider whose step is off is not counted`: the two-provider error).
- mutation: a count fact's figure value made a number (`Figure(text, +value)`) -> red: `ShapeTest` open (`as a string`) and `ci/tier2/warning-shape.test.sh` (all four samples `$.facts[1].figure.value: type: expected string, found 12`).
- mutation: the humidity fact's figure value made a number -> red: `ShapeTest` open (`as a string`) and the tier 2 script (all four samples `$.facts[2].figure.value: type`).
- mutation: a fact's `at` made a number (`+value`) -> red: `ShapeTest` open (`the start is the instant as stored`, `as a string`) and the tier 2 script (all four samples `$.facts[0].at: type`).
- mutation: the test provider's block with a figure value that is a number (`ShapeTest` `ProviderSource`) -> red: the tier 2 script, sample softGoods only (`$.softGoods.units.value: type`).
- mutation: `validate_node` skips `pattern` (the nested-instant mutation listed by implement) -> red: `contract.test.sh` (`validate-schema: extra field and bad instant`, `validate: a time without Z`, the inline keyword cases) and the tier 2 controls for a start, a data time and a listedAt.
- mutation: `validate-schema` answers a non-JSON value under another keyword (`$: parse:` for `$: json:`; the non-JSON mutation listed by implement) -> red: `contract.test.sh` (`validate-schema: not JSON`).
- mutation: `validate_node` skips the type check -> red: the tier 2 script (all samples and the type controls); `validate_node` skips `required` -> red: the tier 2 script (`control: the open sample without its assumption`, `control: a soft goods block without its groups`).

The stack mutations were applied by loading a changed copy of the one class into stack s37 and restoring it from the working tree; the working tree was not edited for them (`contract.py` was changed and put back byte-identical, checked with `cmp`).

**Code review (Rule 19; the stack mutations on throwaway stack cr37r by rewriting `WarningOf` through `%Dictionary.MethodDefinition` and compiling, then restoring it the same way and running `ShapeTest` green; `ci/contract.py` changed and restored from a copy, checked with `cmp`; the pin mutations on a scratch copy of the script):**
- mutation: soft goods only for an open record (`If 'failed {` made `If row.%Get("state") = "open" {`) -> red: `ShapeTest` other states (`a confirmed / settled / withdrawn warning has no cause and keeps the provider's soft goods`), every other method green.
- mutation: a cause for every state but open (`If failed Do ..SetValue(warning, "cause", ...)` made `If row.%Get("state") '= "open" Do ...`) -> red: `ShapeTest` other states (same three assertions).
- mutation: pin (a) and pin (c) back to their first patterns (quoted key only; `DataApi\).` and the SQL words only) -> red: `ci/tests/warning-shape.test.sh` mutants `another class sets the soft goods block as a property`, `a Python module builds the assumption with single quotes`, `the shape calls the data API by name`, `the shape calls the candidate writer` (`warning_shape_static_fails=4`).
- mutation: `contract_and_own` accepts a bundle with findings (`if document is None or findings:` made `if document is None:`) -> red: `contract.test.sh` (`validate-schema: a schema defined twice`: the facts checked against the other file's `Fact`).

## Auto Run Result

Status: done
Blocking condition: none

**Summary:** `OcuDocket.Flow.Shape` serves a head record as the contract's `Warning` (head, cause for a failure, title, facts, source, data time, assumption, optional soft goods) with every text from the kind's catalog and every figure from the formatter. `OcuDocket.Flow.SoftGoods` is the abstract provider seam, `Renderer.Has` the optional-note lookup, and `ci/contract.py validate-schema` the validator the tier 2 script uses.

**Files changed:**
- `src/OcuDocket/Flow/Shape.cls` (new): the shape; `src/OcuDocket/Flow/SoftGoods.cls` (new): the seam.
- `src/OcuDocket/Text/Renderer.cls`: `Has`, sharing one private lookup with `Template`.
- `src/OcuDocket/Test/Flow/ShapeTest.cls` (new), `Test/Text/RendererTest.cls`, `Test/Product/IssueKpiFixture.cls`: tests, catalog keys, and `Record`'s optional `source`.
- `ci/contract.py`, `ci/tests/contract.test.sh`: `validate-schema` and its tests.
- `ci/tests/warning-shape.test.sh` (new, tier 1), `ci/tier2/warning-shape.test.sh` (new, tier 2).

**Review:** 26 findings (high 0, medium 1, low 24, maybe-false 1). Patches applied: 9 (tier 2 script scratch trap and a soft goods presence check; `Samples()` guard and an `Unload` that always runs; the `ReadRow` fetch-error check; `SoftGoods.Block`'s doc of the row; a stronger refusal assertion; the missing `mutation:` lines). Deferred: none. Rejected: 17, each with its reason in the Review Triage Log. Patched counts: medium 1, low 8.

**Follow-up review recommended:** false (one medium patched, no high).

**Verification:** tier 1 (`warning-shape` with `warning_shape_static_fails=0`, `contract`, `issue-calls`, `contract-step-one`, `catalogs`, `static-checks`, `python-unit`, `layers`, `clock`, `steps`, `tier`) all rc 0; seams diff empty. Slot A (IRIS 2026.1): the changed classes compile clean. Stack: `ShapeTest` 5/5 (run twice), `RendererTest` and `IssueKpiTest` pass, the reconciler item is running after each; `ci/tier2/warning-shape.test.sh` `warning_shape_fails=0`. `ci/tier.sh 2` PASS: 46 classes, 387 methods, 4 scripts, 247 s (no cap rework). `ci/tier.sh 3` PASS: 3 classes, 17 methods, 1 script, 451 s. `ci/install-tier.sh --down`: all checks passed. Every stack started was torn down (`ci/stack.sh ls` empty).

**Residual risks:** a provider's answer is not checked against `SoftGoods` by the shape (the contract check on the tier 2 sample covers the test provider only); `Renderer.Has` answers 0 for a catalog that throws, as specified.
