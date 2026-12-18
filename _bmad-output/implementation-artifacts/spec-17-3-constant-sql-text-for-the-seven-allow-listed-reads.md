---
title: 'Constant SQL text for the seven allow-listed reads'
type: 'refactor'
created: '2026-12-09'
status: 'done'
baseline_revision: 'cadd8e43635dc75ec48f0ea68a25d0627d31cd39'
baseline_commit: 'cadd8e43635dc75ec48f0ea68a25d0627d31cd39'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized, multiple-goals]
deferred:
  - summary: >-
      The four conditions of Reconcile.Records (open, unlisted, listed, closing) on both head tables have no tier 2 test of the rows they select; only the source pin and the tier 3 reconcile classes pin them.
    evidence: |-
      The verification-gap layer found no tier 2 call of the five callers or of ClosingRecords outside Tier3; a swap of two statements inside Records keeps the count of 4 that ReconcileRulesTest pins. Tier 3 ReconcileTest, CandidateReconcileTest, FailTest and WithdrawTest read each condition end to end and passed on the final tree.
    location: >-
      src/OcuDocket/Flow/Reconcile.cls Records
    severity: low
---

<intent-contract>

## Intent

**Problem:** Seven allow-listed `%ExecDirectNoPriv` reads still build their SQL text from an argument (a table name, a column list, a condition or a whole statement), so `python/tests/test_lots_source.py` keeps them in a frozen `NOT_CONSTANT` map and a new caller of one of them can pass new SQL text with no test failing (DW-363, U-96/U-108/U-130). Separately, Story 17.1's browser step (e) waited for Epic 16: the decision log's browser file never shows a minimum-days change as a log entry (DW-493).

**Approach:** Give each of the seven reads one constant statement per head table (`OcuCandidate`, `OcuHumidPeriod`), chosen by a fixed `If`/`ElseIf` on the object name, as `Flow/Lists.cls` `TableRows` does; values go in as `?`. Empty `NOT_CONSTANT`, keep its test, and update `ALLOWED` to the new call counts (the U-56 count amendment of ruling A). In `web/browser/decision-log.spec.ts`, change the minimum days on the Settings screen between the Confirm and the entries tests, expect it as the newest of three entries, then put the minimum days back.

## Boundaries & Constraints

**Always:**
- Grant (orchestrator ruling A, 2026-12-08; re-dispatch 2026-12-09) -- edit in shared code exactly: `Product/Analysis.cls` `KindOf`; `Flow/Reconcile.cls` `Records` and its five callers (`FailDue`, `ClosingRecords`, `StartAnalyses`, `ListRecords`, `FailRecords`) with their doc comments; `Flow/Shape.cls` `ReadRow`; `Flow/CandidateWriter.cls` `Held`, `RecordListed`, `WriteOpen`. `Product/Issues.cls` is not shared code (footprint extension).
- Every `%ExecDirectNoPriv` SQL argument is string literals joined by `_`, optionally with `..#Name` of a literal Parameter of the same class (the test's `constant`). No variable, argument, call, property or `$Select` in SQL text.
- Each read keeps exactly its current results: the same rows, columns, values (NULL as `""`), order (`ORDER BY uid` / `h.uid`) and error behavior (an error names the object or table; a read error writes nothing).
- An object with no statement gets the read's existing error form naming the object (`The rows of <object> cannot be read…`, `The row <uid> of <object> cannot be read…`, `NoRecordMessage`); `CandidateReconcileTest`'s `OcuZzNoSuchTable` keeps its pins.
- No new comment or doc line contains the text `%ExecDirectNoPriv(` (the allow-list test counts that text per file).
- The browser step keeps 17.4's shape: the first tests build on each other; (i) and (j) stand alone; the reset (j) is last. The minimum days the step changed are back at the value it found before (i) runs, and also when the file stops early.
- Tests run only on throwaway stacks (`ci/stack.sh`, `ci/install-tier.sh`), one class per call, each torn down when done.

**Never:**
- Edit `Reconcile.cls` outside `Records` and its five callers (not `WaitingCondition`, `IsWaiting`, the class doc or any Parameter), `Shape.cls` outside `ReadRow` (never `JobOf`), `Analysis.cls` outside `KindOf`, or any other Flow class, engine module, `contract/**`, `web/src/app/**`, `web/browser/{stack,settings,task-steps,watch}.ts`/`settings.spec.ts`, `demo/**`, `ci/install-tier/lib.sh`. Any other shared edit found necessary → `intent gap` HALT naming file, method and change.
- Filter rows in ObjectScript that SQL filtered before, or read a product table through a new entry point (`%ExecDirect`, `%Prepare`).
- New public text; a new test asserting a deadline on `Press.Seconds()`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Source pin (DW-363) | the tree | `counted(False) == {}`; `NOT_CONSTANT == {}`; `ALLOWED` = Analysis 3, Reconcile 8, Shape 2, CandidateWriter 6, Issues 5, others unchanged | a read (old or new) whose SQL text joins anything non-constant fails, naming `file:method` |
| New caller | a helper that runs SQL text its caller passes (`ExecDirectNoPriv(, statement, x)`) | refused by `constant` and named by `reads` | test fails |
| Head object read | `OcuCandidate` or `OcuHumidPeriod`, uid or kind held | same rows/values/order as today | None |
| Unknown object | `OcuZzNoSuchTable`, or a head type with no branch | the read's error naming the object; nothing written; `Shape` answers code `internal` | error status / thrown as today |
| Reconcile conditions | `open`, `unlisted`, `listed`, `closing` (+ KPI name) | the rows today's `state = 'open'`, waiting-and-no-issueUid, waiting-with-issueUid, and withdrawn/failed-product-with-issue-not-closed conditions select | any other `which` → error naming it |
| Min-days entry (DW-493) | `--log` stack, minimum days 21, after the Confirm | Settings screen 21 → 14 applied; `GET /v1/log` newest: "Minimum days", "Change to 14 days", result done, `decision` null, "By {full name}. Channel: Sam's screen."; `#/log` first entry has no "See the decision" | precondition: minimum days read 21, else fail naming the value |
| Entries after it | the entries tests (light, dark) | 3 entries: min-days change, Confirm, Approve, text for text as served | None |
| Put back | after the entries tests, or the file stopping early | minimum days 21 again (API PUT 14 → 21, applied); `test.afterAll` puts them back only if they still read the changed value | None |

</intent-contract>

## Code Map

- `python/tests/test_lots_source.py` L1-6 docstring, L17-46 `ALLOWED` + comments, L199-214 `NOT_CONSTANT` + comment, L216-222 `EPIC_7`, L247-280 `constant`/`reads`/`counted`, L283-292 the pins, L320-323 synthetic read case, L325-333 allow-list test.
- `src/OcuDocket/Product/Issues.cls` L200-212 `IssueOf` (L207 the only `..Count(...)` call), L248-254 `Count(statement, argument)` (non-constant); L145-161 `NotClosedCondition`/`Quoted` (only caller `Reconcile.ClosingRecords` L327; not in `ci/seams.txt`); `..#AnalysisTable` L20, `..#Closed` L43.
- `src/OcuDocket/Product/Analysis.cls` L265-291 `KindOf` (quoted columns from `$ClassMethod(class, "Attributes")`, `SC_Data.` _ `issue.type`), L305-316 `HeadClass`, L37/L40 `NotHeadMessage`/`NoRecordMessage`. Caller `OnRequest` (tier 3 pins: `Tier3.Flow.DecisionFlowTest`, `WeatherWarningTest`).
- `src/OcuDocket/Flow/Reconcile.cls` L476-490 `Records(objectName, kind, condition, .records)`; callers L249 `FailDue` (`state = 'open'`), L320-329 `ClosingRecords` (withdrawn/failed-product AND `Issues.NotClosedCondition`), L379 `StartAnalyses` (`WaitingCondition() _ " AND (issueUid IS NULL OR issueUid = '')"`), L411 `ListRecords` (`WaitingCondition() _ " AND issueUid IS NOT NULL AND issueUid <> ''"`), L427 `FailRecords` (`state = 'open'`). L264-267 `WaitingCondition()` stays (read by `Reconciler` L39, `AfterInstall` L298, tests) -- read-only.
- `src/OcuDocket/Flow/Shape.cls` L243-273 `ReadRow` (quoted `ColumnsOf` list); L930-948 `ColumnsOf`, L86-106 `RowColumns`/`WarningFacts` (OcuHumidPeriod, OcuCandidate) -- read-only.
- `src/OcuDocket/Flow/CandidateWriter.cls` L189-221 `Held` (`kind IN (?,…)` with a variable mark count; rows `{uid, <each attribute>}`), L237-249 `RecordListed`, L271-282 `WriteOpen` (shared by `RecordFailed`/`RecordSettled`/`RecordConfirmed`). Caller of `Records`: `Flow/Lists.cls` L279 (head objects only).
- `src/OcuDocket/Flow/Lists.cls` L304-340 `TableRows` -- the pattern to follow (one literal per table, fixed branch, `SELECT *` allowed). Head objects: `Ops/OcuCandidateObject.cls`, `Ops/OcuHumidPeriodObject.cls` (`CarriesHead = 1`; the only two); `Ops/AfterInstall.cls` L262 `HeadObjects`.
- `src/OcuDocket/Test/Flow/ReconcileRulesTest.cls` L304-315 `TestTheFiveCallersUseTheOneWaitingRuleAndHoldNoListedAtCondition` (pins `ListRecords`/`StartAnalyses` source containing `WaitingCondition()`: must change), L55 the `WaitingCondition()` text pin (stays).
- `src/OcuDocket/Test/Product/IssuesTest.cls` L28-64 probe sources (`Probe`, `FetchAnalysisProbe`), L94-106 `Attempt`; `Test/Product/IssueKpiFixture.cls` L458 `AddIssue` (impactedObjectType = its `#Object`), L467 `AddAnalysis`.
- `src/OcuDocket/Test/Product/AnalysisTest.cls` (no `KindOf` pin today), `Test/Product/AnalysisProbe.cls` (subclass of `Analysis`; may call private `KindOf`); records for a pin: `Test/Product/CandidateKpiFixture.cls` `Attach`/`PurgeRecords`/`Detach` as `Test/Flow/ShapeTest.cls` L107-152 uses them.
- `src/OcuDocket/Test/Tier3/Flow/CandidateReconcileTest.cls` L54-87 broken head `OcuZzNoSuchTable`, L562 `Logged(mark, ..#ObjectName, 2)`.
- `web/browser/decision-log.spec.ts` L12-28 header, L81-105 `readStatus`/`read`/`approveThroughApi`, L219-235 Confirm, L237-300 entries tests (L242 `toHaveLength(2)`, L244-246 index checks, L248 `toHaveCount(2)`), L302-365 "Other views"/step 2a off, L367 print, L450-588 (i), L590 (j). `web/browser/settings.spec.ts` L60-86 `change` (segment `^\s*14 days`, button text, `PUT …/settings/minimum-days` body `{oldValue, newValue}`), L91-99 the API put-back -- read-only patterns. `ci/install-tier/log.sh` L9 header "two entries", L87 pass line.
- `src/OcuDocket/Flow/MinimumDays.cls` L65-66 entry title `log.setting.title`, choice `log.setting.choice`; `Text/Log.cls` L25-27 ("Minimum days", "Change to {days} days"). `Api/Settings.cls` Step 2a (on in `--log`'s `0 1 2a`).

## Tasks & Acceptance

**Execution:**
- [x] `src/OcuDocket/Product/Analysis.cls` `KindOf` -- after the `HeadClass` check (unchanged), `If issue.type = "OcuCandidate"` → `"SELECT * FROM SC_Data.OcuCandidate WHERE uid = ?"`, `ElseIf "OcuHumidPeriod"` → the same for its table, else throw `NoRecordMessage`. Each attribute of `Attributes()` is read by name: `params.%Set(name, result.%Get(name) _ "")`. Errors unchanged. -- DW-363.
- [x] `src/OcuDocket/Flow/Reconcile.cls` -- `Records(objectName, kind, which, Output records, kpiName = "")`, `which` one of `open`, `unlisted`, `listed`, `closing`: 8 literal statements (2 tables × 4), same select list and `ORDER BY h.uid`; the two waiting statements write `WaitingCondition()`'s text verbatim plus today's issueUid clause; `closing` writes today's condition with `SC_Data.Issue` literal, binding the closed status (`##class(OcuDocket.Product.Issues).#Closed`), the KPI name and the object name as `?`. Any other object or `which` → `The rows of <object> cannot be read: …` naming it. Callers: `FailDue`/`FailRecords` pass `open`, `StartAnalyses` `unlisted`, `ListRecords` `listed`, `ClosingRecords` `closing` with its KPI name; their doc comments say so (`ClosingRecords` no longer names `Issues.NotClosedCondition`). -- DW-363; a caller can no longer pass SQL text.
- [x] `src/OcuDocket/Product/Issues.cls` (after the Reconcile task) -- replace `Count(statement, argument)` with private `AnalysisCount(issueId)` running `"SELECT COUNT(*) FROM " _ ..#AnalysisTable _ " WHERE issueId = ?"` (same -1 rule); `IssueOf` calls it. Delete `NotClosedCondition` and `Quoted`, which have no caller left. -- DW-363.
- [x] `src/OcuDocket/Flow/Shape.cls` `ReadRow` -- `ColumnsOf` first (unchanged), then one `"SELECT * FROM SC_Data.<T> WHERE uid = ?"` per `RowColumns` object; the row is each column of `ColumnsOf` read with `%Get(name) _ ""`; any other object → code `internal`, text naming the uid and object. -- DW-363.
- [x] `src/OcuDocket/Flow/CandidateWriter.cls` -- `Held`: per head table `"SELECT * FROM SC_Data.<T> WHERE kind %INLIST ? ORDER BY uid"`, binding `$ListBuild` of the kinds in `$Order`; row `{"uid": %Get("uid")}` then each attribute by `%Get(name)`. `RecordListed` (`SELECT listedAt …`) and `WriteOpen` (`SELECT state …`) one literal per head table each. Any other object → today's error form naming it, nothing written. -- DW-363.
- [x] `python/tests/test_lots_source.py` -- `NOT_CONSTANT = {}` (kept, with its test, so any non-constant read fails); docstring and comments state that every allow-listed read takes constant SQL text; `ALLOWED`: `Product/Analysis.cls` 3, `Flow/Reconcile.cls` 8, `Flow/Shape.cls` 2, `Flow/CandidateWriter.cls` 6 (`Product/Issues.cls` stays 5), with a comment citing ruling A (2026-12-08, U-56 count amendment: each replaces one non-constant read); add to the synthetic case a helper that runs SQL text its caller passes, refused and named by `reads`. -- DW-363, AC 1.
- [x] `src/OcuDocket/Test/Flow/ReconcileRulesTest.cls` -- the five-callers test pins `ListRecords` passing `"listed"` and `StartAnalyses` `"unlisted"` (still no `listedAt` text of their own), and that `Records`' source holds `WaitingCondition()`'s returned text exactly 4 times (2 tables × 2 waiting statements); the other pins unchanged. -- the one waiting rule stays one.
- [x] `src/OcuDocket/Test/Product/IssuesTest.cls` -- new test: `IssueOf` for an issue `AddIssue` made answers `analyzed` 0 with no analysis and 1 after `AddAnalysis`; on `FetchAnalysisProbe` it answers the error "The analyses of the issue … cannot be read." -- pins `AnalysisCount` at tier 2.
- [x] `src/OcuDocket/Test/Product/AnalysisProbe.cls`, `AnalysisTest.cls` -- the probe exposes `KindOf` (a class method forwarding to it); new test: for a candidate record `CandidateKpiFixture` writes (attached and purged as `ShapeTest` does), `KindOf` answers its kind and every declared attribute as text; a uid no row holds → `NoRecordMessage` naming record and type; a type that is not a head (`OcuSetting`) → `NotHeadMessage`. -- pins `KindOf` at tier 2.
- [x] `web/browser/decision-log.spec.ts` -- new test (e) after the Confirm, titled `the minimum-days change made on the Settings screen is the newest log entry, with no link to a decision`: `GET /v1/settings` minimum days current 21 (precondition, recorded as found); open `#/settings`; choose "14 days" and press "Change to 14 days"; the `PUT …/settings/minimum-days` answer is 200 `applied` with body `{oldValue: 21, newValue: 14}`; `GET /v1/log` `[0]` is "Minimum days" / "Change to 14 days" / `done` / `decision` null / `By ${fullName}. Channel: Sam's screen.`; on `#/log` the first `ocu-log-entry` shows that title and choice and holds no `a`. Entries tests: `toHaveLength(3)`, `[0]` the minimum-days change (`decision` null, title "Minimum days"), `[1]` the Confirm (`decision` null, title not `decisionTitle`), `[2]` the Approve (`DECISION`), `toHaveCount(3)`; the per-entry loop unchanged. New test after the dark entries test: an API helper beside `approveThroughApi` PUTs `{oldValue: 14, newValue: 21}` (Basic, expects 200 `applied`) and `GET /v1/settings` reads 21. `test.afterAll` (its own request context) puts them back the same way only if (e) changed them and they still read 14. Header comment: the third entry and the put-back. -- DW-493 (Story 17.1 AC 6).
- [x] `ci/install-tier/log.sh` -- header and pass line: the minimum-days change on the Settings screen, the log's three entries, the minimum days put back. -- DW-493.

**Acceptance Criteria:**
- Given the source test, when it runs on the tree, then `NOT_CONSTANT` is empty, every `%ExecDirectNoPriv` read of the product code takes constant SQL text, `ALLOWED` equals the new counts, and a read or a new caller that joins non-constant text fails naming its file and method.
- Given a stack built from the tree, when the tier 2 classes that pin the seven reads run (one per call), then each passes with its count equal to its `Test` methods, with no assertion changed except the ReconcileRulesTest waiting-rule pin and the two new tests.
- Given the `--log` case, when the full file runs, then the minimum-days change made on the Settings screen is the newest of three entries, with no "See the decision", the minimum days read 21 again before (i), and every other test passes as before (DW-419's measurement code unchanged; (i) and (j) unchanged).

### Review Findings

Code review 2026-12-09 (stage cr, first review; tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 9 patch (1 high, 2 medium, 6 low, all applied), 1 defer, 25 rejected.

- [x] [Review][Patch] The QA probe `ReconcileRecordsProbe` inherited `Reconcile`'s `Step` "0" and `InstallOrder` 2, so `AfterInstall.InstallCommands()` listed it and every install of the package would send it as a second reconcile (high) [src/OcuDocket/Test/Flow/ReconcileRecordsProbe.cls:3] — fixed: `Parameter Step;` (no step: `Core.Subclasses` never loads it) and `InstallOrder` 0. Measured on stack e173r: `InstallCommands()` = [Recompute, Reconcile]; a plain subclass of `Reconcile` compiled there joined that list.
- [x] [Review][Patch] Test (e) changed the minimum days to 21, the default, at which `kinds/shipping_rule.py` raises the real shipping-rule decision beside the test decisions; `CandidateKpiFixture.HeldMinimum` holds 14 to prevent exactly that (medium) [web/browser/decision-log.spec.ts:115] — fixed: `CHANGED_DAYS` = 7, another value the Settings screen offers; the file's header and `ci/install-tier/log.sh`'s header follow. Measured: with 21, the run left a withdrawn shipping-rule candidate and a closed `OcuShippingRule` issue (raised, then withdrawn by the put-back); with 7 the full file passes. This replaces Decided in-stage (7)'s 21 with 7; the behavior the intent names is unchanged.
- [x] [Review][Patch] `ReconcileRecordsTest` could not fail on three parts of the `closing` read: the cause filter (row j had no issue at all), the closed status of an issue found by trigger, and the impacted type (medium, DW-533's evidence) [src/OcuDocket/Test/Flow/ReconcileRecordsTest.cls:66] — fixed: row j gets an open issue; row k (failed by the product, its trigger issue closed) and row l (an open trigger issue of the other head type) added; the expected rows are unchanged. Mutation under Verification.
- [x] [Review][Patch] `ReconcileRecordsTest` compared the whole error text, translated `ERROR #5001: ` prefix included [src/OcuDocket/Test/Flow/ReconcileRecordsTest.cls:105] — now a contains check.
- [x] [Review][Patch] The `Issues` class doc said every read of an issue table the reconcile makes is in `Issues`; the `closing` statements of `Records` now read it themselves [src/OcuDocket/Product/Issues.cls:4]
- [x] [Review][Patch] The `AnalysisTest` class doc did not say that the `KindOf` test loads and attaches the fixtures (stack only) [src/OcuDocket/Test/Product/AnalysisTest.cls:23]
- [x] [Review][Patch] The `IssuesTest` class doc did not name `IssueOf` [src/OcuDocket/Test/Product/IssuesTest.cls:7]
- [x] [Review][Patch] The `afterAll` repeated `minimumDays`' read of the settings (Rule 2, weak reason: no page there) [web/browser/decision-log.spec.ts:118] — `minimumDays` takes an `APIRequestContext`; the tests pass `page.request`, the `afterAll` its own context.
- [x] [Review][Patch] Two blank lines before the new test methods and none before the class's closing brace [src/OcuDocket/Test/Product/AnalysisTest.cls:372, src/OcuDocket/Test/Product/IssuesTest.cls:241]
- [x] [Review][Defer] `Records` holds copies of text owned elsewhere: `WaitingCondition()`'s text in 4 statements (pinned only as a source count, which misses a clause added outside a copy) and `SC_Data.Issue` in 2 beside `Issues.#IssueTable`; the `Reconcile` class doc's "one definition" holds only through the pin [src/OcuDocket/Flow/Reconcile.cls:485] — deferred: DW-536 `routed owner=burndown` (Rule 2: a copy the grant forced; the fold into one Parameter needs a Flow grant, not patched here).

Rejected:
- `low` Six reads name the two head tables and nothing ties them to `AfterInstall.HeadObjects()`: a third head object is epic-sized work, and it fails at its first recompute with an error naming the object, as the I/O matrix specifies.
- `low` `SELECT *` read with `%Get(name)` throws for a declared name that is not a column: every name comes from the declaration that creates the columns; a guard adds complexity for an unreachable case.
- `low` `%INLIST` against `IN`: kind ids are exact strings, and an empty kinds list never reaches `Held` (`CandidateWriter.Records` returns first).
- `low` `closing` with an empty KPI name matches no record without an issueUid: private, and its one caller always passes `KpiNameOf`.
- `low` `ReconcileRecordsTest.OnAfterAllTests` tears down without `Ready`: only on an instance where no install has ended, which holds no `stop-buying__all` record; the fix is a new guard.
- `low` The names `listed`/`unlisted`: the spec's task names the four conditions.
- `low` The new `ShapeTest` test also passes on the old SQLCODE error: its contract is the kept error form, and it fails if the branch is removed or answers OK.
- `low` A `CandidateWriter` test in `ShapeTest`: its header says what it pins; no harm named.
- `low` No tier 2 test of the no-statement branch of `Held`/`WriteOpen`: tier 3 `CandidateReconcileTest` (`OcuZzNoSuchTable`) pins it.
- `low` The `Else` branch of `ReadRow` is unreachable today (`ColumnsOf` throws first): it is the named error for a third object in `RowColumns`.
- `low` `KindOf` answers `NoRecordMessage` for a head type with no statement: Decided in-stage (3).
- `low` "no statement for open" for an unknown object: the text names the object and the condition.
- `low` The `KindOf` test loads the full fixture: the spec's task says "attached and purged as ShapeTest does".
- `low` Only the OcuCandidate branch of `KindOf` at tier 2: tier 3 `WeatherWarningTest` and `DecisionFlowTest` read OcuHumidPeriod.
- `false` The `ReconcileRulesTest` method name is stale: the callers still use the one rule, through `Records` and its pin.
- `low` The entries tests' title omits the minimum-days entry: it stays true (the Confirm, then the Approve), and 17.4's recorded mutation names it.
- `false` The `test_lots_source.py` Story 17.3 comment omits `Issues.cls`: the comment covers the counts that changed; Issues stays 5.
- `low` The `afterAll` stops if its GET fails: same server and account as the PUT, and the `--log` case takes the stack down after the file.
- `false` (as a defect) QA's two files are untracked, so no release tree or CI run holds them yet: the lead commits them.
- `low` The triage log and Verification disagree on the helper case's mutation, and the frontmatter `deferred:` still lists DW-533: the fix edits the spec outside the review's sections.
- `false` `assertFalse(set(EPIC_7) & set(NOT_CONSTANT))` cannot fail: it fails as soon as an edit puts an Epic 7 read into `NOT_CONSTANT`.
- `false` The `%IsDefined` loop of the `KindOf` test cannot fail: it fails when `KindOf` skips an attribute.
- `low` Tests with no `mutation:` line beyond one per AC: one per AC is the rule, and AC 1, 2 and 3 have theirs.
- `low` The entries and put-back tests depend on (e) having run: Story 17.4's ruling (the first tests build on each other), recorded under Shared surfaces.
- `low` `AfterInstall.CountRows` runs a `%Prepare` statement joined from its caller's condition: Decided in-stage (6) leaves install code's `%Prepare` out of scope, and every caller passes code constants.

## Spec Change Log

- 2026-12-09 (implement): the minimum-days values of (e) and the put-back are 14 to 21 and 21 to 14, not 21 to 14 and 14 to 21 (Design Notes, Decided in-stage 7). The intent contract and the tasks text above keep the original wording; the staged stack holds the setting at 14.

## Review Triage Log

### 2026-12-09 — Review pass
- verdicts: 25 findings — high 0, medium 2, low 22, false 1, maybe-false 0
- findings:
  - `[low]` `[reject]` Blind: `Records` copies the waiting rule four times and the comments still call it one definition, guarded by a count of 4 -- the copy is the spec's Decided in-stage (1) (the grant excludes `WaitingCondition`); the class doc's "one definition" stays true through the pin; tier 3 `ReconcileTest` and `CandidateReconcileTest` pass on the final tree.
  - `[low]` `[reject]` Blind, Edge: a third head object has no statement in six reads and fails at read time with "no statement for the object" -- by design (the intent: one statement per head table, the two head objects `CarriesHead = 1`); the error names the object.
  - `[medium]` `[patch]` Blind, Gap: the new "no statement" error branches have no test -- `ShapeTest.TestAListedAtReadOfAnObjectWithNoStatementIsTheErrorThatNamesIt` pins the public one (`RecordListed`); `Held`, `WriteOpen`, `ReadRow` and `Records` are private and are pinned by tier 3 `CandidateReconcileTest` (`OcuZzNoSuchTable`, green on the final tree); an unknown `which` is unreachable (five literal callers).
  - `[low]` `[reject]` Blind, Edge: `KindOf` answers `NoRecordMessage` for a head type with no branch -- Decided in-stage (3).
  - `[low]` `[reject]` Blind, Edge: `SELECT *` read by name, a name that is not a column raises -- every name comes from the head object's own `Attributes()`/`ColumnsOf`; `ShapeTest`, `HumidityWarningsTest`, `AnalysisTest` read every column of both tables by name and pass.
  - `[low]` `[reject]` Blind: `SC_Data.Issue` literal against `Issues.#IssueTable` -- a parameter of another class is not constant text under the rule; the table name cannot drift without `IssueKpiTest` and the tier 3 close tests failing.
  - `[low]` `[patch]` Blind, Edge: `afterAll` does not check its GET -- `expect(answer.ok())` added before the JSON is read.
  - `[low]` `[reject]` Blind, Edge, Gap: the put-back writes a fourth log entry nothing asserts -- the later tests read served counts or none (Decided in-stage (5)); the full `--log` file passed with it.
  - `[low]` `[patch]` Blind: the `test_lots_source.py` docstring sentence reads badly -- rewritten.
  - `[low]` `[reject]` Blind: long comment lines in `log.sh` and the spec header -- the files' own style.
  - `[low]` `[reject]` Edge: `Records` with `which` = `closing` and no KPI name matches nothing -- private, one caller, always passes its KPI name.
  - `[low]` `[reject]` Edge: the count of 4 cannot tell which statement holds the rule -- same row as the first; swaps are caught at tier 3.
  - `[low]` `[reject]` Edge: the tasks text says 21 to 14 and the code 14 to 21 -- Decided in-stage (7) and the Spec Change Log; a finding whose fix is to edit the spec is rejected.
  - `[low]` `[reject]` Edge: `Records` names the object for a bad `which` -- the text also names the condition.
  - `[medium]` `[patch]` Gap: the attribute loop of the `KindOf` test (`%IsDefined`) cannot fail -- the value checks cover every attribute except `cause`; `cause` added.
  - `[low]` `[reject]` Gap: the `OcuHumidPeriod` branch of `KindOf` is not pinned at tier 2 -- pinned by tier 3 `WeatherWarningTest` and `DecisionFlowTest`, green on the final tree.
  - `[low]` `[defer]` Gap: the four `Records` conditions have no tier 2 test of their rows, only tier 3 and the source pin -- see `deferred`.
  - `[low]` `[reject]` Gap: no `mutation:` line for `Held`, `RecordListed`, `ReadRow`, `Records` -- one per AC is the rule and AC 2 has three; the helper case is now mutated (`constant` returning True, 11 red).
  - `[low]` `[patch]` Gap: the put-back test depends on (e) having run -- it reads the minimum days first and puts back only when they read the changed value.
  - `[low]` `[reject]` Gap: the Verification text still says 21 -- the spec edit is out of the review's scope; the Change Log records the swap.
  - `[low]` `[reject]` Gap: `log.sh` does not check that (e) ran -- the whole file runs and passes; the spec asks for no such check.
  - `[low]` `[reject]` Gap: the counts pins name no table -- a swapped table is caught by the tier 2 and 3 reads.
  - `[false]` `[reject]` Intent: readings R1-R5; no divergence is a defect -- the behavior equivalence the intent names (R2) is held by the 12 loop classes and 9 once classes, all green, and by the full `--log` run.
  - `[low]` `[reject]` Intent: `Issues.cls` edits go beyond the grant list -- `Issues.cls` is not shared code (the spec's footprint extension, reported).
  - `[low]` `[reject]` Intent: the `afterAll` flag is per worker -- the file runs in one worker; the `afterAll` reads the value before it writes.

## Design Notes

**ADs:** AD-1 (any layer reads a product table by SQL; owner rulings U-56/U-96/U-130 make the reads allow-listed and constant), AD-7 (the reconcile's steps and their record conditions unchanged), AD-13 and AD-27 (the candidate writer stays the one writer; it only reads here), AD-28 (`Shape` rows unchanged), AD-22 (tier 2 on a throwaway stack; browser and tier 3 checks run once), AD-23 (one owner per file; the grant), AD-10/AD-11 (the minimum-days command is Epic 16's, used as is), AD-9 and AD-14 (the log's entries read through the real API), AD-12 (the reset last), AD-3 (no clock read added; no `Press.Seconds()` deadline). No AC contradicts an AD.

**Measured on slot C (2026-12-09, `SC`, read-only on `%Dictionary.ClassDefinition`):** `WHERE Name %INLIST ?` with a bound `$ListBuild` returns exactly the listed rows (`sqlcode=0`); `%INLIST` matches exactly (a lowercase value matched nothing), which equals today's result for kind ids, which are exact; `SELECT *` with `%Get("<mixed-case name>")` returns the column by name. `%Get` on the custom objects' columns (including `start`) is (inference), pinned by ShapeTest, HumidityWarningsTest and the new AnalysisTest pin. **Measured on stack e173 (2026-12-09, implement stage):** `SELECT * FROM SC_Data.OcuHumidPeriod WHERE uid = ?` through `%ExecDirectNoPriv` returned the row and `%Get("<name>")` read every declared column by name, `start`, `hours`, `highest` and `dataTime` included, NULL as `""`; `WHERE kind %INLIST ? ORDER BY uid` with a bound `$ListBuild` returned the row. The fallback (columns listed in the statement) is not needed. The test rows were deleted. If `%Get` fails on a column, write that table's column list literally in its statement and pin it against `Attributes()`/`ColumnsOf` in the same test.

**Decided in-stage.** (1) `Records` writes `WaitingCondition()`'s text into its two waiting statements per table: a `..#Waiting` Parameter would need edits outside the grant (`WaitingCondition`, a new Parameter, the class doc). The copy is pinned equal by ReconcileRulesTest (Rule 2: the grant forces the copy; a later Flow owner may fold both into one Parameter). The class doc's "one definition" stays true through that pin. (2) The closed status is bound as `?` from `Issues.#Closed` instead of copying `'closed'`. (3) `KindOf` for a head type with no statement answers `NoRecordMessage` (the record cannot be read), not `NotHeadMessage`. (4) The browser step makes its own small press (choose, press, read the answer) instead of moving `settings.spec.ts`'s `change` into a shared module: that helper also times the progress line and pins the catalog's button text, and sharing it would edit Epic 16's spec for six lines. Literal "Minimum days"/"Change to 14 days" follow the file's own style (fixed wording, already in `Text/Log.cls`). (5) The put-back goes through the API (channel API, a fourth entry written after the entries tests read three); later tests read served counts or no counts. (6) `%ExecDirect`/`%Prepare` statements in install, BI and seed code are not allow-listed reads and stay out of scope (Epic 7 retro R2-12). (7) The `--log` stack's minimum days read 14, not 21, at test (e): `ApproveFlowTest.Stage` loads `CandidateKpiFixture`, whose `HoldMinimum` holds the setting at `HeldMinimum` = 14 while staged (measured by the first `--log` run: "the minimum days read 14, not 21, before the change"; `Unstage` puts the value back). The intent contract's 21 and 14 are therefore swapped in the test: (e) reads 14 as the precondition, changes 14 to 21 on the Settings screen (the segment and button "Change to 21 days", the entry's choice the same), the put-back is 21 to 14 through the API, and the `afterAll` puts back only if they still read 21. The behavior the intent names is unchanged: the change is the newest entry, with no link to a decision, and the setting is back at the value the step found before (i) runs. The values are the constants `STAGED_DAYS` and `CHANGED_DAYS` in the spec file.

**Counts 17.4 pinned.** The entries tests' 2 → 3 is the one count change. Reason: Story 17.1 AC 6 / DW-493, the minimum-days change as the third entry, first in the list. DW-419's `toHaveLength(1)` (before the change), (i)'s served counts and print's `>= 3` open rows are unchanged. Risk (inference): the minimum-days recompute may refresh the staged test decisions' figures; it does not settle or withdraw them, since only an open record changes and the writer keeps `listedAt`. The full `--log` run checks this: (i)'s precondition reads its decision `open`.

**Integration (Rule 1/2).** No new service or module. Consumes: `MinimumDays` and `PUT /v1/settings/minimum-days` (Epic 16), the log store and `GET /v1/log` (Epic 10), `ApproveFlowTest.Stage`. Consumed-by: none. Rule 2: the reads follow `Lists.TableRows`; the put-back helper extends `approveThroughApi`'s pattern.

**Ledger.** DW-363: the Issues, Analysis, Reconcile, Shape, CandidateWriter and source-test tasks, AC 1-2. DW-493: the browser and `log.sh` tasks, AC 3.

**Footprint (report).** Granted shared edits: `Product/Analysis.cls` (`KindOf`), `Flow/Reconcile.cls` (`Records` and its five callers), `Flow/Shape.cls` (`ReadRow`), `Flow/CandidateWriter.cls` (`Held`, `RecordListed`, `WriteOpen`). Footprint extensions: `src/OcuDocket/Product/Issues.cls` (`Count` → `AnalysisCount`; `NotClosedCondition`, `Quoted` removed), `python/tests/test_lots_source.py`, `src/OcuDocket/Test/Flow/ReconcileRulesTest.cls`, `src/OcuDocket/Test/Product/{IssuesTest,AnalysisTest,AnalysisProbe}.cls`. Epic 17 files: `web/browser/decision-log.spec.ts`, `ci/install-tier/log.sh`. None is contended.

**Continuity.** Story 17.4 (most recent done in this epic) made (i) and (j) stand alone and set the reset last; Story 17.2 built the read-only view (i) opens. Both stay untouched here.

## Verification

`$S` is the session scratchpad. `$BASE` is `git rev-parse HEAD` recorded before the first edit. Every command is its own foreground call with `timeout: 600000`, with long output going to `$S/<name>.log`. The harness may move a call longer than ~180 s to the background; wait for its notice and never start a second stateful call meanwhile. A tier class call C on stack `e173`: `printf '%s\n' 'Set ^UnitTestRoot="/tmp/ocd-unit"' 'Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")' 'Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","C","/nodelete")' Halt | TMPDIR=$S bash ci/stack.sh session --name e173 SC > $S/C.log 2>&1`. Read the totals and failed asserts from `%UnitTest_Result` of the last instance, as `ci/tier.sh`'s `unit.cos` does. The count must equal the class's `Test` methods.

**Commands:**
- (loop) `bash ci/tests/python-unit.test.sh > $S/py.log 2>&1; echo rc=$?` -- rc=0 (`test_lots_source` with `NOT_CONSTANT == {}`).
- (loop) `TMPDIR=$S bash ci/stack.sh up --name e173` once (use `OCD_STACK_CAP=8` only if refused at the cap), then `TMPDIR=$S bash ci/stack.sh reload --name e173` after each source change -- rc=0.
- (loop) one call each on `e173`: `OcuDocket.Test.Product.IssuesTest`, `Product.AnalysisTest`, `Flow.ReconcileRulesTest`, `Flow.ReconcilerTest`, `Flow.ShapeTest`, `Flow.IssueKpiTest`, `Flow.ApproveTest`, `Flow.ConfirmTest`, `Ops.CandidateDeclarationsTest`, `Api.HumidityWarningsTest`, `Api.DecisionsAreaTest`, `Api.StripAreaTest` -- each passes, with every `Test` method run.
- (once) one call each on `e173`: `Flow.RecomputeTest`, `Api.ShippingRuleTest`, `Api.LogAreaTest`, `Tier3.Flow.CandidateReconcileTest`, `Tier3.Flow.ReconcileTest`, `Tier3.Flow.FailTest`, `Tier3.Flow.CandidateIssueTest`, `Tier3.Flow.DecisionFlowTest`, `Tier3.Flow.WeatherWarningTest` -- each passes; then `TMPDIR=$S bash ci/stack.sh down --name e173`.
- (loop) `cd web && npm run generate && npm run lint` -- clean.
- (once) `TMPDIR=$S bash ci/release-tree.sh $S/t173 > $S/tree.log 2>&1; echo rc=$?`, then `TMPDIR=$S bash ci/install-tier.sh --tree $S/t173 --log > $S/log-case.log 2>&1; echo rc=$?` -- rc=0, 0 FAIL, none skipped, `approve_press_ms=`, `approve_frames=` printed (about 5 minutes).
- (once) hermetic: a fresh staged stack `e173b` built as 17.4's Verification describes (`--from $S/t173`, staged as `log.sh` L54-58), then `npx playwright test browser/decision-log.spec.ts --grep "minimum-days change"` -- 1 passed, and `GET /v1/settings` reads 21 afterwards (the `afterAll`); then `--grep "opens read-only from its log entry"` on the same stack -- 2 passed; then down.
- (once) `bash ci/static-checks.sh`, `bash ci/tests/install-tier-cli.test.sh`, each its own call -- pass.
- (once) `git diff --stat "$BASE" -- src/OcuDocket/Flow src/OcuDocket/Product/Analysis.cls` touches only the granted methods; `docker compose ls -a | grep ocd-epic-17` is empty.

**Shared surfaces:** `ALLOWED`/`NOT_CONSTANT`/`EPIC_7` in `python/tests/test_lots_source.py`; the ReconcileRulesTest waiting-rule pin; the tier 2 and tier 3 classes above that pin the seven reads; the log's entry counts in `web/browser/decision-log.spec.ts` (2 → 3, reason above), the `--log` case's header and pass line (`ci/install-tier/log.sh`); the minimum-days setting on the `--log` stack (put back to 21); `web/browser/settings.spec.ts` only read. No `expected/` file, menu or FigureGateTest pin is touched. Every test added or changed passes on a fresh environment, in either order. That holds within 17.4's ruling: the first tests build on each other, (e) and the put-back stand alone, and the reset runs last.

**Mutations (Rule 19; back each file up in `$S`, restore with `cp`, then check that `git status --short` and `git diff --stat` are unchanged):**
- AC 1: put back `"SELECT state FROM SC_Data." _ objectName _ " WHERE uid = ?"` in `WriteOpen` → `test_the_reads_with_no_constant_sql_text_equal_the_frozen_list` red, naming `Flow/CandidateWriter.cls:WriteOpen` (and the allow-list count).
- AC 2: change one waiting statement's text in `Records` (drop `'confirmed'`) → ReconcileRulesTest red; make `AnalysisCount` answer 0 always → the new IssuesTest test red; read one attribute under a wrong name in `KindOf` → the new AnalysisTest test red.
- AC 3: remove the press in (e) → (e) red at the newest entry, and the entries tests red at `toHaveLength(3)`.

Measured (implement stage, 2026-12-09):
- mutation: AC 1 (`test_the_reads_with_no_constant_sql_text_equal_the_frozen_list`, `test_the_reads_of_the_product_code_equal_the_list_of_the_story`) -- `WriteOpen`'s two statements put back as `"SELECT state FROM SC_Data." _ objectName _ " WHERE uid = ?"` -> both red: `{'Flow/CandidateWriter.cls:WriteOpen': 1} != {}` and `Flow/CandidateWriter.cls` 5 != 6; restored, python unit test 1110 tests pass.
- mutation: the helper case (`test_a_helper_that_runs_the_sql_text_its_caller_passes_is_refused_and_named`) -- no source mutation: the case is the synthetic class text itself, and `reads` names `Run` with `statement` as its SQL text, refused by `constant`; with `NOT_CONSTANT == {}` the real-tree test above is the one that fails for such a helper.
- mutation: AC 2 (ReconcileRulesTest, the waiting-rule pin) -- `'confirmed'` dropped from the `OcuCandidate` `unlisted` statement of `Records` -> `TestTheFiveCallersUseTheOneWaitingRuleAndHoldNoListedAtCondition` red at "Records holds the text of WaitingCondition() in its two waiting statements of each of the two head tables" (18 run, 1 failed); restored, 18 pass.
- mutation: AC 2 (IssuesTest) -- `AnalysisCount` answering 0 always -> `TestIssueOfAnswersWhetherTheIssueHasAnAnalysisAndItsErrorWhenTheyCannotBeRead` red at "it has one analysis: analyzed is 1" (12 run, 1 failed); restored.
- mutation: AC 2 (AnalysisTest) -- in `KindOf`, the attribute `listedAt` read under the name `state` -> `TestKindOfReadsTheRecordByNameAndRefusesWhatItCannotRead` red at "a NULL attribute is empty text" (15 run, 1 failed); restored, 15 pass. A mutation that raises (a column name that does not exist, or every attribute read as `kind`) also fails the reload's own analysis of the recorded storm warning, so the fixture's attach refuses it first ("the recorded storm warning ... is failed"): red too, but not at the pin's own assertions.
- mutation: AC 3 -- in (e) the line `await button.click();` removed -> `the minimum-days change made on the Settings screen is the newest log entry, with no link to a decision` red (`page.waitForResponse` timed out: no PUT was sent) on a staged stack e173b; restored with `cp`, `git diff --stat` of the spec file unchanged. The entries tests' `toHaveLength(3)` half was not run separately (it follows (e) in the file).

QA stage (2026-12-09), each mutation applied on a throwaway stack (python ones on the tree), observed red, restored with `cp`, `git status --short` and `git diff --stat` unchanged:
- (QA) mutation: AC 1 re-run -- `WriteOpen`'s `OcuCandidate` statement put back as `"SELECT state FROM SC_Data." _ objectName _ " WHERE uid = ?"` -> `test_the_reads_with_no_constant_sql_text_equal_the_frozen_list` red (`{'Flow/CandidateWriter.cls:WriteOpen': 1} != {}`); restored, 1110 python tests pass.
- (QA) mutation: AC 2 re-run -- `AnalysisCount` answering 0 always -> `IssuesTest` `TestIssueOfAnswersWhetherTheIssueHasAnAnalysisAndItsErrorWhenTheyCannotBeRead` red at "it has one analysis: analyzed is 1"; restored.
- (QA) mutation: DW-533 -- the `unlisted` and `listed` statements of `Records` for `OcuCandidate` swapped -> `ReconcileRecordsTest` `TestEachConditionSelectsItsRowsOfTheKindOnBothHeadTables` red at "OcuCandidate unlisted" and "OcuCandidate listed"; the `closing` statement of `OcuHumidPeriod` cut to withdrawn only (no failed-by-product) -> same test red at "OcuHumidPeriod closing"; restored, 2 of 2 pass, twice in a row.
- (QA) hermetic (Rule 19): on a fresh staged stack, `--grep "minimum-days change"` 1 passed and the minimum days read 14 afterwards (the `afterAll` put 21 back); `--grep "minimum-days change|minimum days are put back"` 2 passed; `--grep "minimum days are put back"` alone 1 passed (a no-op at 14); on another fresh staged stack the file in full: 15 passed, `approve_press_ms=6328`, `approve_frames=378`, minimum days 14 after the file. A second full run on a stack whose log already holds entries fails at the first test ("the stack starts with an empty log"), as designed: the file needs a freshly staged stack.
- (QA) tests added: `src/OcuDocket/Test/Flow/ReconcileRecordsTest.cls` (2 `Test` methods, 2 run), `src/OcuDocket/Test/Flow/ReconcileRecordsProbe.cls` (helper: `Reconcile` with `Records` open to a test; not a test). It closes DW-533.

Code review (2026-12-09), on one throwaway stack e173r: up from a release tree of HEAD and staged as `log.sh` stages, then reloaded from the working tree; down at the end:
- (CR) mutation: DW-533 (`ReconcileRecordsTest`, the rows of `closing`) -- in `Records`, the OcuCandidate `closing` statement's `(state = 'failed' AND cause = 'product')` cut to `(state = 'failed')` -> `TestEachConditionSelectsItsRowsOfTheKindOnBothHeadTables` red at "OcuCandidate closing" (row j, failed by another cause with an open issue, was read); "OcuHumidPeriod closing" green; restored with `cp`, `git status --short` and `git diff --stat` unchanged. Unmutated: 2 of 2 pass, no `zz-test-records` row and no `OcuZzRecordsTrigger` issue left, the reconciler running.
- (CR) the probe: `$Parameter` Step "" and InstallOrder 0; `AfterInstall.InstallCommands()` = [Recompute, Reconcile] and `Subclasses.Loaded("OcuDocket.Flow.Command")` holds no probe. A subclass of `Reconcile` with no override, compiled there through `ClassFixture.Create`, made `InstallCommands()` [Recompute, Reconcile, the subclass]; removed again.
- (CR) AC 3 with `CHANGED_DAYS` 7: on a freshly staged stack the full `decision-log.spec.ts` 15 passed (`approve_press_ms=6260`, `approve_frames=374`, `restage_seconds=114`); then `--grep "minimum-days change"` 1 passed and the minimum days read 14 afterwards (the `afterAll`); `--grep "minimum-days change|minimum days are put back"` 2 passed. With the old value 21 (put back with `cp` afterwards, byte-identical), `--grep "minimum-days change"` passed and left a withdrawn `shipping-rule` candidate and a closed `OcuShippingRule` issue that the stack did not hold before it.
- (CR) F-14 after the patches: `bash ci/tests/python-unit.test.sh` rc=0 (1110 tests); `bash ci/static-checks.sh` rc=0; `cd web && npm run generate && npm run lint` rc=0.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The seven allow-listed reads (`Analysis.KindOf`, `Reconcile.Records` with its five callers, `Shape.ReadRow`, `CandidateWriter.Held`, `RecordListed`, `WriteOpen`, and `Issues.Count` as `AnalysisCount`) take constant SQL text: one literal statement per head table (and per `Records` condition), chosen by `If`/`ElseIf` on the object name, values bound with `?`. `NOT_CONSTANT` is empty and `ALLOWED` carries the new counts (Analysis 3, Reconcile 8, Shape 2, CandidateWriter 6). The decision log's browser file now shows the minimum-days change as the newest of three entries, then puts the minimum days back (DW-363, DW-493). `%Get(name)` on the custom tables' columns was measured on a stack and works, so no column list is written in any statement (Design Notes).

**Decided in-stage.** (7) in Design Notes: the staged `--log` stack holds the minimum days at 14, not 21 (`CandidateKpiFixture.HoldMinimum`), so (e) changes 14 to 21 and the put-back is 21 to 14. The intent contract's 21/14 wording is unchanged and the swap is in the Spec Change Log.

**Files changed.**
- `src/OcuDocket/Product/Analysis.cls`: `KindOf` reads the record by constant statement and each attribute by name.
- `src/OcuDocket/Flow/Reconcile.cls`: `Records(objectName, kind, which, .records, kpiName)` with 8 literal statements; the five callers and their doc comments.
- `src/OcuDocket/Flow/Shape.cls`: `ReadRow`. `src/OcuDocket/Flow/CandidateWriter.cls`: `Held` (`%INLIST ?`), `RecordListed`, `WriteOpen`.
- `src/OcuDocket/Product/Issues.cls`: `AnalysisCount` replaces `Count`; `NotClosedCondition` and `Quoted` removed (footprint extension).
- `python/tests/test_lots_source.py`: empty `NOT_CONSTANT`, new `ALLOWED`, a case for a helper that runs its caller's SQL text.
- Tests: `ReconcileRulesTest` (waiting-rule pin), `IssuesTest` (`AnalysisCount`), `AnalysisProbe`/`AnalysisTest` (`KindOf`), `ShapeTest` (listed-at read of an object with no statement).
- `web/browser/decision-log.spec.ts` (the minimum-days test (e), three entries, the put-back test, `afterAll`), `ci/install-tier/log.sh` (header and pass line).

**Review.** Four layers, 25 rows in the triage log: 4 patches applied (the `ShapeTest` error-branch pin, the `cause` assertion in the `KindOf` test, the put-back test reads the value first and the `afterAll` checks its GET, the docstring), 1 deferred (no tier 2 test of the `Records` conditions' rows), the rest rejected with a reason each. Patched mediums: 2, so a follow-up review is recommended; the unverified risk is that the private reads (`Held`, `WriteOpen`, `ReadRow`, `Records`) have their "no statement" error branch pinned only by tier 3 `CandidateReconcileTest`.

**Verification (final tree).** `bash ci/tests/python-unit.test.sh` rc=0; `ci/static-checks.sh`, `ci/tests/install-tier-cli.test.sh`, `npm run generate && npm run lint` rc=0. Tier 2/3 on a throwaway stack, each class once, count = `Test` methods, 0 failed: IssuesTest 12, AnalysisTest 15, ReconcileRulesTest 18, ReconcilerTest 8, ShapeTest 32 (after the patch; 31 before), IssueKpiTest 14, ApproveTest 27, ConfirmTest 24, CandidateDeclarationsTest 7, HumidityWarningsTest 6, DecisionsAreaTest 23, StripAreaTest 14, RecomputeTest 14, ShippingRuleTest 10, LogAreaTest 3, Tier3 CandidateReconcileTest 19, ReconcileTest 8, FailTest 14, CandidateIssueTest 1, DecisionFlowTest 5, WeatherWarningTest 11. `ci/install-tier.sh --tree <release tree> --log` rc=0, all checks passed, `approve_press_ms=6503`, `approve_frames=388` (first run of that case failed on the 21-versus-14 premise; fixed, see (7)). Hermetic run on a fresh staged stack: `--grep "minimum-days change"` 1 passed and the minimum days read 14 afterwards; `--grep "opens read-only from its log entry"` 2 passed. Mutations recorded under Verification. DW-489's `ApproveTest` flake did not occur. Stacks torn down; `docker compose ls -a | grep ocd-epic-17` is empty.

**Footprint (report).** Granted shared edits only: `Analysis.KindOf`, `Reconcile.Records` and its five callers, `Shape.ReadRow`, `CandidateWriter.Held`/`RecordListed`/`WriteOpen`. Footprint extensions: `src/OcuDocket/Product/Issues.cls`, `python/tests/test_lots_source.py`, `src/OcuDocket/Test/Flow/ReconcileRulesTest.cls`, `src/OcuDocket/Test/Flow/ShapeTest.cls`, `src/OcuDocket/Test/Product/{IssuesTest,AnalysisTest,AnalysisProbe}.cls`.

**Residual risks.** The `Records` waiting rule is a pinned copy of `WaitingCondition()` (a later Flow owner can fold both into one Parameter). The put-back writes a fourth log entry after the entries tests read three.
