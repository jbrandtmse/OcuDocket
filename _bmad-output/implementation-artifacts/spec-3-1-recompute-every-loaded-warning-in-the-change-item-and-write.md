---
title: 'Story 3.1: Recompute every loaded warning in the change item and write its candidates'
type: 'feature'
created: '2026-12-04'
status: 'done'
baseline_revision: '1494fb5a942171add3e0baf0d0bcdcd012fa7f08'
baseline_commit: '1494fb5a942171add3e0baf0d0bcdcd012fa7f08'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['multiple-goals', 'oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** Nothing yet turns what the plug-ins detect into candidate records. There is no recompute, no `detect` call signature, no candidate writer and no step after a command that builds OcuDocket's own cubes and queues a reconcile, so no warning (and later no decision or job) can ever become a head record that Stories 3.2 and 3.3 raise, list and withdraw.

**Approach:** One install-time command `OcuDocket.Flow.Recompute` whose shared `Apply` makes one bridge call (`ocudocket_io.recompute:run`: the plug-in scan, then `detect(tables, context, readings)` of every loaded kind, job and warning, each candidate given its uid), builds OcuDocket's own cubes, and hands the result to the one candidate writer `OcuDocket.Flow.CandidateWriter`. The writer reads the held head rows of the kinds that ran, gets the write plan from the pure match table `ocudocket.candidates.match`, writes it through `Product.DataApi`, and when it wrote or withdrew anything the recompute queues one `OcuDocket.Flow.Reconcile` (a command that changes nothing until Story 3.2) and answers `changed` = 1, so the change item moves the state version.

## Boundaries & Constraints

**Always:**
- The recompute is one `Bridge.Call`. With no plug-in loaded it reads no table and returns at once. Every command that recomputes (this one now; Approve, Confirm, feeds and the minimum-days change later) calls `Recompute.Apply`, never its own copy.
- Any bridge error (the restart refusal `Bridge.Stale` included) is an error of the command: nothing is written, withdrawn or built, no reconcile is queued, the outcome is failed. It is never read as "no candidates returned".
- The writer touches only rows whose `kind` is a kind that ran in this recompute, of a loaded custom object whose `CandidateGroups` names that kind's group. Rows of other kinds and of other objects (for example the changes tier's `OcuZzHead`) are never read for the match or written.
- Match table (AD-27): returned, no row -> created with `uid`, `kind`, `subject`, `state` = `open` and the candidate's declared attributes; returned, row open or confirmed -> only the attributes whose values differ are updated, state and `issueUid` kept, and nothing is written when none differs; not returned, row open or confirmed -> `state` = `withdrawn` (`issueUid` kept); row settled, withdrawn or failed -> nothing, returned or not.
- The uid is `<kind id>__<subject>`, at most 50 characters (the product's custom-object uid length). A plug-in breach (not a list of objects, a missing or empty subject, a head field other than `subject`, a uid over 50 characters, two candidates with one uid) is a `PluginError` naming the module, before anything is written.
- All plans are worked before the first write. `changed` is 1 only when a write or withdrawal happened. The state version moves only through `Changes.Handle` (unchanged).
- Cubes: every loaded cube declaration with `OverCandidates` = 0 is built by `Product.Cubes.Build` after the bridge call and before the writer; a declaration with `OverCandidates` = 1 is never built here (only the reconcile builds it, Story 3.2).
- `detect` gets no clock, no state and no file. The recompute reads no clock. Destructive and install-level checks run only on throwaway stacks from `ci/stack.sh`.

**Never:** no edit to `contract/`, `ci/seams.txt`, `README.md`, the product's production class or core package, `Flow/Changes.cls` or `Flow/Command.cls`. No contended path (no class under `src/OcuDocket/BI/`). No test plug-in committed under `python/ocudocket/`, and no new step name. No `kpiissues`, `runissueanalysis` or `closeissue` call, no write of `issueUid` or `listedAt` by product code, and no candidate cube built (all Story 3.2/3.3). No module reload.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| New | test warning returns subject S; no row | row `zz-test-warning__S` open, declared attributes written; `changed` 1; one `Reconcile` queued; state version +1; own test cube built, candidate test cube not | none |
| Same again | returned with equal values (decimal `93` = `93.00`) | nothing written; version unchanged; no reconcile queued | none |
| Changed values | row open with `issueUid` X; `highest` differs | `highest` updated; state open, `issueUid` X kept; version +1; one reconcile | none |
| Not returned | row open or confirmed | state withdrawn, `issueUid` kept; version +1; one reconcile | none |
| Returned again | row withdrawn (also settled, failed) | nothing written; version unchanged; no reconcile | none |
| Step off | plug-in at step `back-test`, its `detect` raises | never imported or run; command applied | none |
| No plug-in | default install (`release/steps` = `0`) | no table read; nothing written; install STEP line `install-commands sent OcuDocket.Flow.Recompute applied` | none |
| Bridge error | a loaded `detect` raises, or the process is stale | outcome failed, error in the event log; rows as they were; no cube built, no reconcile, version unchanged | as left |
| No head object | a candidate of group `jobs` while no loaded object holds `jobs` | outcome failed, error names the kind; nothing written | as left |
| Breach | over-50 uid, head field, duplicate uid, non-list result | `PluginError` naming the module; nothing written | failed |
| Other objects | `OcuZzHead` rows (changes tier), rows of kinds that did not run | untouched | none |
| Consumer: install | first run of the step after the install | `AfterInstall.SendInstallCommands` sends `OcuDocket.Flow.Recompute` first (order 1, then class name) and it ends applied | as today |

</intent-contract>

## Code Map

- `src/OcuDocket/Flow/Changes.cls` L27-L64 -- `Handle`: loads the context, `Run(context, .changed)`, moves the state version only when applied and `changed`. Unchanged; Recompute relies on it.
- `src/OcuDocket/Flow/Command.cls` -- base: `Step`, `InstallOrder` (1+ = sent by the installer, admitted before ready), `Run`. Seam-pinned, unchanged.
- `src/OcuDocket/Flow/Gate.cls` L21-L25 -- `Queue(command)`: the async send the recompute uses for the reconcile (from inside the change item's job: (inference) until the tier 2 test shows it).
- `src/OcuDocket/Ops/AfterInstall.cls` L124-L168 -- `InstallCommands()` (order, then class name) and `SendInstallCommands` (STEP lines). L171-L180 `HeadObjects()`: the sibling the writer's head-object lookup extends (adds the `CandidateGroups` filter). L227 `CountRows`: SQL over `SC_Data.<ObjectName>`.
- `src/OcuDocket/Ops/CustomObjectDeclaration.cls` L18-L20 `CarriesHead`, L43-L54 `Attributes()` (the declared attribute list the writer passes to the match). `Ops/OcuHumidPeriodObject.cls`: the head object of warnings. `Ops/OcuHumidityReadingObject.cls`: the stored readings (attributes `source`, `readingHour`, `humidity`, `readingType`, `dataTime`).
- `src/OcuDocket/Ops/CubeDeclaration.cls` -- `CubeClass`; gains `OverCandidates`. A cube class's logical name is its generated `%GetCubeName()`.
- `src/OcuDocket/Product/Cubes.cls` L19-L22 `Build(cubeName)`: the one build method; unchanged (Epic 4 may edit this file).
- `src/OcuDocket/Product/DataApi.cls` -- `Create`, `Update` (PATCH), `Delete`, `PathOf(object)`.
- `src/OcuDocket/Product/Production.cls` L54-L68 -- `StartItem`, `IsItemRunning`: siblings of the new `RestartItem`.
- `src/OcuDocket/Rules/Bridge.cls` L23-L30 `Call(target, args, .result)`; L102 `Stale(sc)`; L170 the module list whose errors pass through as plain text (`ocudocket.plugins` is on it).
- `python/ocudocket/plugins.py` L89-L131 -- `scan(steps, groups)` and `figures(listed, tables, context, groups)`: the sibling `detect(...)` copies the lookup of a listed plug-in's module and its error wrapping.
- `python/ocudocket_io/expected.py` L141-L155 `compare_steps`: the sibling of `recompute.run` (manifest load, `tables.read(manifest, query)`, plug-ins once). `python/ocudocket_io/tables.py` `_iris_query`, `read`; `manifest.TABLE` (the `SC_Data.<name>` check).
- `python/tests/test_plugins.py` L17-L44 `ProbePackages` (temporary plug-in groups) and `python/tests/fake_instance.py` `inverted_query`: reuse for the new tier 1 tests.
- `src/OcuDocket/Test/Ops/StepOneDeclarationsTest.cls` L36-L120 -- the stack-only pattern: assert an install has ended, save `^OcuDocket.Config`, steps `0 1`, `Installer.RunDeclarations()`, `Make` and cleanup. `Test/Rules/BridgeTest.cls` L62-L80 `ReadFile`/`WriteFile` (package files under `<mgr>/python/`). `Test/Core/ClassFixture.cls` and `Test/Product/CubesTest.cls` L7-L47: run-time fixture classes.
- `src/OcuDocket/Test/Flow/ChangesTest.cls` L192 `Send` through the gate; L305-L319 asserts install order by name (still holds).
- `ci/install-tier/default.sh` L34, L73 and `ci/install-tier/changes.sh` L236 -- exact STEP-line strings that gain the recompute line. `ci/install-tier/rules.sh` L30-L60 and `ci/install-tier/lib.sh` L795-L820 -- probe plug-ins with `def detect(row)`, loaded at install, which the install-time recompute now calls with three arguments.
- `ci/layers.py` rule (c): a `sourceClass="SC.` cube is allowed only under `Test/Product/`, so the test cubes use a test-only persistent class as source.

## Tasks & Acceptance

**Execution:**
1. `python/ocudocket/candidates.py` (new, pure) -- `HEAD` (`uid kind subject state issueUid listedAt cause`); `uid(kind, subject)` (ValueError for an empty or non-string subject or a result over 50 characters); `match(returned, held, attributes)` -> `{"plan": [{"op": "create"|"update"|"withdraw", "uid", "values"}]}` sorted by uid, per the match table. `attributes` is the object's declared attribute names; head names among them are ignored for comparing and copying. Values compare equal when both read as decimals and are equal, else as text, with null and `""` equal. Candidate keys that are not attributes are not stored. A duplicate returned uid is a ValueError. -- the writer's match table, pure so tier 1 covers it.
2. `python/ocudocket/plugins.py` -- add `detect(listed, tables, context, readings, groups=GROUPS)` beside `figures`: for each listed plug-in, call its `detect(tables, context, readings)` and return `[{"kind", "group", "subject", "uid", "fields"}]` in listing order. Any exception or breach (boundary list) is a `PluginError` naming the module. Update the module docstring with the `detect` signature.
3. `python/ocudocket_io/recompute.py` (new) -- `run(dataset_folder, steps, context, readings=None, query=None, groups=plugins.GROUPS)`: `plugins.scan(steps, groups)`; nothing listed -> `{"ran": [], "candidates": []}` with no query. Otherwise `tables.read(manifest.load(dataset_folder), query)`, readings from `readings` = `{"table": "SC_Data.<Name>", "columns": [...]}` (table checked with `manifest.TABLE`, columns `[A-Za-z][A-Za-z0-9]*`, one `SELECT` of those columns, text values, null as `""`; none when `readings` is null), then `{"ran": listed, "candidates": plugins.detect(...)}`.
4. `python/tests/test_candidates.py`, `python/tests/test_recompute.py` (new) -- every matrix row of the match table (open, confirmed, settled, withdrawn, failed x returned, not returned; equal and differing values; head names ignored; extra keys dropped; duplicate uid), the uid rule (example `storm-warning__weather-source_20261211T0900Z`, 50 passes, 51 fails, empty subject fails), `plugins.detect` breaches naming the module, `run` with no plug-in issuing no statement, an off-step plug-in that raises never run, and readings/table names refused before any statement.
5. `src/OcuDocket/Ops/CustomObjectDeclaration.cls` -- `Parameter CandidateGroups As STRING;` (the plug-in groups, space separated, whose candidates the object holds; empty for none). `src/OcuDocket/Ops/OcuHumidPeriodObject.cls` -- `CandidateGroups = "warnings"` and one doc-comment sentence.
6. `src/OcuDocket/Ops/CubeDeclaration.cls` -- `Parameter OverCandidates As BOOLEAN = 0;` and doc: the change item's recompute builds every loaded cube declaration with 0; one with 1 is built by the reconcile only.
7. `src/OcuDocket/Flow/CandidateWriter.cls` (new) -- `Write(result As %DynamicObject, Output changed As %Boolean) As %Status`: map each ran group to the one loaded head object (`CarriesHead` and `CandidateGroups`; a group claimed twice, or a candidate whose group no object claims, is an error naming them, before any write); per object read the held rows of its ran kinds by SQL (`uid, kind, subject, state` and the attributes; null as `""`); skip an object with no candidate and no row; `Bridge.Call("ocudocket.candidates:match", [returned, held, attributes])`; after every plan is worked, apply it through `DataApi.Create`/`Update` in plan order, stopping at the first error. `changed` = 1 when any write or withdrawal happened. The doc comment states that it is the only writer of candidate records (AD-27).
8. `src/OcuDocket/Flow/Recompute.cls` (new) -- command, `Step = "0"`, `InstallOrder = 1`. `Run` calls `Apply(context, .changed)`. `ClassMethod Apply(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status`: one `Bridge.Call("ocudocket_io.recompute:run", [Dataset.Folder(context.Dataset), Config.StepList(), context.Plain(), readings])` where readings names `SC_Data.OcuHumidityReading` and its attributes when `OcuHumidityReadingObject` is loaded, else null; on error quit with it. Build own cubes (every loaded `CubeDeclaration` with `OverCandidates` 0, by `Cubes.Build($ClassMethod(class, "%GetCubeName"))`; a build answering ERROR #20005 is tried up to 3 times, 2 s apart (`Hang`), any other error quits). `CandidateWriter.Write`. If written: `Gate.Queue(##class(OcuDocket.Flow.Reconcile).%New())`; a queue error is returned. `changed` = written.
9. `src/OcuDocket/Flow/Reconcile.cls` (new) -- command, `Step = "0"`, `InstallOrder = 0`, no press. `Run` sets `changed` = 0 and returns OK. Doc comment states only what it does now.
10. `src/OcuDocket/Product/Production.cls` -- `RestartItem(name, wait As %Integer = 30) As %Status`: disable then enable the item through the director and poll `IsItemRunning` once a second up to `wait`; error when it does not run again. Used by the tier 2 test to replace a job that loaded the Python packages before planted files.
11. `src/OcuDocket/Test/Flow/RecomputeTest.cls` (new, STACK ONLY) -- per Design Notes "Tier 2 test". Methods: `TestTheRecomputeIsSentFirstAtInstall` (Recompute is the first of `InstallCommands()`), `TestACandidateIsWrittenOpenUpdatedWithdrawnAndNotWrittenAgain`, `TestABridgeErrorChangesNothing`, `TestACandidateWithNoHeadObjectWritesNothing`.
12. `ci/install-tier/rules.sh`, `ci/install-tier/lib.sh` -- every probe plug-in's `def detect(row)` becomes `def detect(tables, context, readings)` returning `[]`. `ci/install-tier/default.sh` (L34 header, L73) and `ci/install-tier/changes.sh` (header, L236) -- expect `STEP install-commands sent OcuDocket.Flow.Recompute applied` before the other install-command lines. Search `ci/` and `src/OcuDocket/Test/` again for other `def detect(` probes and `install-commands` strings, and update each one.

**Acceptance Criteria:**
- Given a stack with steps `0 1` and the test plug-ins planted (Design Notes), when `OcuDocket.Flow.Recompute` runs in `OcuDocket Changes` through the gate, then the test warning's record follows the matrix rows New, Same again, Changed values, Not returned and Returned again (open, open, open with `issueUid` kept, withdrawn, still withdrawn); the state version moves exactly on the writing runs; exactly one `OcuDocket.Flow.Reconcile` message header is added on each writing run and none otherwise; the own test cube's fact table holds its source rows and the candidate test cube's stays empty; and the off-step plug-in never runs (`RecomputeTest`).
- Given a loaded `detect` that raises, or a candidate whose group no object holds, when the recompute runs, then the outcome is failed, every row is as it was, the version is unchanged and no reconcile is queued (`RecomputeTest`).
- Given any install, when the step after the install runs, then `OcuDocket.Flow.Recompute` is sent first and ends applied (`default.sh`, `changes.sh` STEP lines; `RecomputeTest`), and the install tier's probe plug-ins still install.
- Given the tier 1 suite, when it runs, then the uid rule and every cell of the match table are pinned (`test_candidates.py`), and `ci/static-checks.sh` (layers, clock, steps, signature) passes.

### Review Findings

Code review 2026-12-04 (full, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 47 raw rows, 34 root-cause entries: 14 patch (high 1, medium 5, low 8), 0 decision-needed, 0 defer, 20 rejected.

- [x] [Review][Patch] [high] AD-7: a write error after some writes queues no reconcile, so the records already written or withdrawn are never reconciled while the failure repeats (acceptance-auditor+edge-case-hunter) [src/OcuDocket/Flow/Recompute.cls:48]
- [x] [Review][Patch] [medium] The match does not know which attributes are numbers or the scale the product keeps: a value with more decimals than the product stores (93.456 against 93.46), non-numeric text (coerced to 0) or a boolean rewrites the record on every recompute, moving the version and queuing a reconcile each time (blind-hunter+edge-case-hunter) [python/ocudocket/candidates.py:70, src/OcuDocket/Flow/CandidateWriter.cls:156]
- [x] [Review][Patch] [medium] `Rewritable` passes only under the runner's `-B`: rewrites of one size in one second reuse stale bytecode (observed: 2 red without `-B`) (blind-hunter+edge-case-hunter+verification-gap) [python/tests/test_recompute.py:22]
- [x] [Review][Patch] [medium] One reconcile per writing run is not pinned on a run that writes several records (verification-gap) [src/OcuDocket/Test/Flow/RecomputeTest.cls:458]
- [x] [Review][Patch] [medium] No tier 2 test of the restart refusal (a stale change item) through the recompute, the matrix row "Bridge error ... or the process is stale" (verification-gap) [src/OcuDocket/Test/Flow/RecomputeTest.cls]
- [x] [Review][Patch] [medium] "no record was written" (`Rows` = 1) in `TestABridgeErrorChangesNothing` cannot fail (verification-gap) [src/OcuDocket/Test/Flow/RecomputeTest.cls:523]
- [x] [Review][Patch] [low] Task 12 leftovers: `def detect(row)` probes in `ci/tests/readme.test.sh`, `ci/tests/steps.test.sh`, `python/tests/test_plugins.py`, and an unused `GOOD` import (acceptance-auditor+blind-hunter) [ci/tests/readme.test.sh:41]
- [x] [Review][Patch] [low] A float or other non-plain field from `detect` fails the recompute with an error that names `ocudocket_io.recompute:run`, not the plug-in; the contract text does not say so (edge-case-hunter+blind-hunter) [python/ocudocket/plugins.py:186]
- [x] [Review][Patch] [low] `RestartItem`'s doc comment reads as a way to load changed Python without the instance restart AD-1 requires (acceptance-auditor) [src/OcuDocket/Product/Production.cls:40]
- [x] [Review][Patch] [low] No assertion pins that the own cubes are built before the writer (Design Notes) (verification-gap) [src/OcuDocket/Test/Flow/RecomputeTest.cls:530]
- [x] [Review][Patch] [low] `Logged` matches with LIKE, so `_` in `zz_test_warning` also matches the kind id (verification-gap) [src/OcuDocket/Test/Flow/RecomputeTest.cls:Logged]
- [x] [Review][Patch] [low] Stale comments in `changes.sh`: "both marked commands" while three are sent (blind-hunter) [ci/install-tier/changes.sh:6]
- [x] [Review][Patch] [low] `recompute.run`'s docstring gives the reads in the wrong order, and the readings and the tables take their default query in two places (blind-hunter) [python/ocudocket_io/recompute.py:30]
- [x] [Review][Patch] [low] A QA test comment says the product moves a record out of open; under AD-27 a command or the reconciler does, through the writer (blind-hunter) [src/OcuDocket/Test/Flow/RecomputeTest.cls:462]

Applied (all 14, verified): `Recompute.Apply` queues the reconcile whenever the writer wrote, also when a later write failed, and answers the failure; `candidates.match` takes `numbers` ({attribute: places}, which `CandidateWriter` passes from `NumericScale` 2 and 0 for an Integer), rounds half away from zero and refuses a value that is not a number before any write; `plugins.detect` passes each candidate's fields through `plain.to_plain` and names the module; `Rewritable` writes no bytecode; `RecomputeTest` gains `TestAWriteErrorAfterAWriteStillQueuesTheReconcile` and `TestAStaleChangeItemChangesNothing` (7 methods), the multi-write and cube-order assertions, a contains test in `Logged`, its plug-in's `highest` a third decimal and a `zz-half` source, and restores `ocudocket/plain.py` in `TearDown`; doc and comment corrections in `Recompute`, `Production.RestartItem`, `recompute.run`, `changes.sh` and the QA test; the `def detect(row)` fixtures use the three arguments. Footprint extensions (not contended): `ci/tests/readme.test.sh`, `ci/tests/steps.test.sh`, `python/tests/test_plugins.py`.

Rejected:
- `low` A match-call error leaves the own cubes built (acceptance-auditor): reachable only through a restart refusal between two calls of one job; the cubes are derived data the next recompute rebuilds; the fix needs a new public phase of the writer.
- `false` "One bridge call" claims (edge-case-hunter): `recompute.run` is the one call that runs `detect` (AD-10); the Design Notes state the writer's match call.
- `false` `install.sh` outside the footprint list (acceptance-auditor): a reported, uncontended extension. 1680 s = 300 + 60 + 600 x 1 + 600 + 120, required by Story 2.5's R-20 AC (`install-sh.test.sh` 26 PASS); it is the failure ceiling of a hung install, and FR-32/NFR-8's 5 minutes for a healthy install is unaffected.
- `reject` Spec counts (4 methods, 318, +4) and the uncommitted QA method (acceptance-auditor): the fix edits the spec; the QA Verification line records 5 methods and 319.
- `false` The test writes head records and reads header IDs (acceptance-auditor): AD-27 and AD-13 bind product code; the states stand in for later commands, and the Design Notes prescribe the header-ID mark.
- `low` No test of the double claim or the #20005 retry (acceptance-auditor): the first needs a second head object, the second is a labelled inference; the partial write is now tested.
- `low` No guard that a cube over head records has `OverCandidates` 1, and `CandidateGroups` unchecked (acceptance-auditor+blind-hunter): a later declaration's configuration; a misspelled group fails loudly naming it; the Consumed-by note gives Story 3.2 `OverCandidates` 1.
- `false` A reconcile queued before ready is lost (edge-case-hunter): a no-op in 3.1; Story 3.2's AC gives it the install-time mark, which `Changes.Admits` admits before ready.
- `low` `Gate.Queue` in the change item's job resets the job's session id (edge-case-hunter): only an event log entry after the queue in the same message carries the reconcile's session, and a successful recompute writes none; the spec prescribes `Gate.Queue`.
- `low` One module name in two groups sends candidates to the wrong object (edge-case-hunter): needs one kind id in two groups, which the uid rule already rules out; the fix adds a guard.
- `low` A held state outside the five is frozen (edge-case-hunter): unreachable, states are written only with the five values.
- `reject` `007` equals `7` in a String attribute (edge-case-hunter): spec-bound, Task 1 compares as decimals whenever both read as decimals.
- `low` A candidate missing a required attribute or over a `maxLength` (edge-case-hunter): fails loudly at the data API on every recompute, a breach the plug-in's own tests catch; earlier writes now get their reconcile.
- `low` A plug-in id over 32 characters (edge-case-hunter): fails loudly at create; no module name is that long.
- `low` `RestartItem` left disabled when the first `EnableConfigItem` fails (edge-case-hunter+blind-hunter): a test-only helper on an idle item; the fix adds a branch.
- `false` Reserved-word readings columns (edge-case-hunter): it would fail loudly, and the readings attributes are fixed by contract with no reserved word (as `tables._statement`).
- `low` A test process killed between planting and teardown (edge-case-hunter): throwaway stacks only, the `StepOneDeclarationsTest` pattern; the fix adds durable recovery.
- `low` The scan does not check `detect`'s three arguments (verification-gap+blind-hunter): an old signature fails loudly at the install-time recompute with a `PluginError` naming the module; none ships, and the fixtures no longer show it.
- `false` AC 1 and AC 3 clauses without their own mutation (verification-gap): Rule 19 asks one observed mutation per AC, and both have them.
- `low` `TestACandidateWithNoHeadObjectWritesNothing` turns red once Epic 9's `OcuCandidate` (`kinds jobs`) loads at step 0 or 1 (verification-gap): it fails loudly then; nothing to change before that object exists.

## Spec Change Log

## Review Triage Log

### 2026-12-04 — Review pass
- verdicts: 20 rows, each one a root cause carrying the findings of the four layers named in it — high 0, medium 3, low 17, false 0, maybe-false 0
- findings:
  - `[medium]` `patch` No test that a record of a kind or object that did not run is left alone (verification-gap) — `RecomputeTest` now stores an open `zz-test-other` record and asserts it open and unchanged after every run; mutation: `Held` without its `kind IN` filter -> that assertion red.
  - `[medium]` `patch` Own-cube assertion could pass on another test's cube (verification-gap) — `OnBeforeOneTest` now kills both fixture cubes; mutation: `BuildOwnCubes` skipped -> "no cube was built" and "the own cube's fact table" red in two tests.
  - `[medium]` `patch` No-head-object check and `AsNumbers` have no recorded mutation (verification-gap) — both mutations applied on the stack and recorded under Verification.
  - `[low]` `patch` `candidates.NUMBER` rejects `.5`, `-.5`, `93.`, `+5`, so an IRIS decimal never reads as equal and every recompute rewrites (blind-hunter, edge-case) — regex now takes a sign and a leading dot; `test_candidates` pins four pairs; mutation: old regex -> 4 red.
  - `[low]` `patch` `test_head_names_among_the_attributes_are_not_compared` passes with the head filter removed (verification-gap) — the candidate now carries `state`, `issueUid`, `listedAt`, `cause`; mutation: `stored = list(attributes)` -> 2 red.
  - `[low]` `patch` `RestartItem` leaves the item disabled when it does not stop in time (edge-case) — re-enables it before returning the error.
  - `[low]` `patch` The `BuildBusy` comment names the minute task as the cause (unverified) and `Uid` doc comment is wrong (blind-hunter) — both comments corrected.
  - `[low]` `patch` The spec's tier 1 command fails under `-I` (verification-gap) — the Verification line now has no `-I`, with the repo runner named.
  - `[low]` `reject` Partial write: a write error after some writes leaves `changed` 0 and no reconcile (blind-hunter, edge-case, intent-alignment) — specified: Design Notes "Decided in-stage" records the failed outcome and the residual; changing it alters the stated behavior.
  - `[low]` `reject` A match-call error leaves the own cubes built; "one Bridge.Call" is 1 + N bridge calls (intent-alignment, edge-case claims, blind-hunter) — the cubes are derived data a later recompute rebuilds, and the spec's Design Notes state the second call; no user-visible harm.
  - `[low]` `reject` Fields not JSON-safe, required attributes missing, kind longer than 32, bool and float text, Boolean/Date types, "abc" in a Numeric attribute (blind-hunter, edge-case) — a plug-in contract breach that fails loudly on every recompute, not a path a shipped plug-in takes; the fix adds a schema check.
  - `[low]` `reject` `import_module` outside the `try` in `plugins.detect` (blind-hunter, edge-case) — the scan imported the same module in the same call; the raw error is wrapped by the bridge as plain text; `figures` has the same shape.
  - `[low]` `reject` No readings read as "no detect result"; unbounded readings read; reserved-word column names; unquoted columns (blind-hunter, edge-case) — the readings object loads with the warnings object; a few thousand hourly rows measured at 290 ms; none of today's attribute names is reserved.
  - `[low]` `reject` Held state outside the five, uid case, a dropped field keeps its old value, detect output when `readings` is None (edge-case) — theoretical, no reachable case; dropped fields are a stated part of "only differing attributes".
  - `[low]` `reject` Writer stops at the first rejected write; `Held` drops `%Message`; missing cube class; `wait` below 1; test cleanup does not check statuses (edge-case) — each fails loudly or only in the test class; no user-reachable harm.
  - `[low]` `reject` Double-claim error, the #20005 retry, partial write and the unloaded-readings branch have no test (verification-gap, blind-hunter) — error paths that need a second head object or cannot be reproduced; the spec names the retry as an inference.
  - `[low]` `reject` Stale `def detect(row)` probes in `ci/tests/readme.test.sh`, `steps.test.sh`, `test_plugins.py` (verification-gap, edge-case) — they are scanned, never called.
  - `[low]` `reject` Install-tier edits not run on the stack; `docker-compose.yml` `start_period` 600 vs the 1680 ceiling (blind-hunter) — the install-tier runs are the `(once)` lines; `start_period` is a grace period, DW-79 is unchanged.
  - `[low]` `reject` Mutation bullet unlabeled in the spec; a test whose uid check cannot differ across plug-ins; `GOOD` import unused (blind-hunter, verification-gap) — cosmetic; a spec edit.
  - `[low]` `reject` Intent-alignment divergences (A2, B1, C1, D3, F1 implemented) — descriptive; no reading the diff contradicts.

## Design Notes

**Governing ADs:** AD-1 (only `Rules` imports the packages; `ocudocket` pure; `ocudocket_io` reads tables by SQL; only `Product` calls the data API; a stale process is refused, never reloaded), AD-2 (plug-ins and declarations found by convention: `CandidateGroups`, `OverCandidates` are declaration parameters, no list), AD-3 (one context per command, no clock in the recompute), AD-5 (own cubes built in every command that recomputes, after the recompute; candidate cubes only by the reconcile; one build method in `Product`), AD-6 (`detect` returns candidates and knows nothing of what was settled; `OcuHumidPeriod` holds warnings, `OcuCandidate` decisions and jobs), AD-7 (a reconcile queued after every command that wrote or withdrew a candidate), AD-10 (one recompute, one bridge call, in the change item; the reconcile has no press), AD-13 (the candidate writer is the one writer of `OcuHumidPeriod`), AD-22 (tiers; destructive on stacks), AD-27 (uid, states, match table, one writer in `Flow`). No AD conflict: AD-5 builds own cubes on every recompute, which includes the AC's "after a recompute that wrote or withdrew".

**Tier 2 test (`RecomputeTest`).** It runs only where an install has ended (else it stops at once, as `StepOneDeclarationsTest` does). Once for the class: save `^OcuDocket.Config`, set steps `0 1`, `Installer.RunDeclarations()`, compile run-time fixtures with `ClassFixture` (a persistent class `OcuDocket.Test.Flow.ZzRecomputeFact` with two saved rows; a cube over it with a declaration of `OverCandidates` 0, and a second cube over it with `OverCandidates` 1), write three plug-in files kept as XData of the test class into the instance's package (`warnings/zz_test_warning.py` STEP `1`, `warnings/zz_test_later.py` STEP `back-test` whose import raises, `jobs/zz_test_job.py` STEP `1`), then `Production.RestartItem("OcuDocket Changes")` so the item's job loads the planted files. `zz_test_warning.detect` returns one candidate per stored reading whose source is `zz-test` (subject `zz-test_<readingHour as YYYYMMDDTHHMMZ>`, fields `source`, `start`, `hours` 12, `highest` = the reading's humidity, `dataTime`) and raises when a reading has source `zz-boom`; `zz_test_job.detect` returns one candidate (subject `all`) when a reading has source `zz-job`. Readings and the `issueUid` scaffold are written through `DataApi`. Version: `StateVersion.Current()`. Reconciles: `SELECT COUNT(*) FROM Ens.MessageHeader WHERE MessageBodyClassName = 'OcuDocket.Flow.Reconcile' AND ID > ?` with the highest ID before the command. Cleanup in `OnAfterAllTests`: delete its readings and records (no issue exists, so no analysis is orphaned), remove the three files, restart the item again, remove the fixtures, restore `^OcuDocket.Config`.

**Measured:** one recompute with the test warning (the plug-in scan, the readings and tables read, `detect`, the own cube build, the match call, one create and one queued reconcile) took 285 to 290 ms from the creation to the processing of its message header, on a stack with two fact rows.

**Decided in-stage:**
- The match table is a pure Python function so tier 1 covers it, as the AC asks; the writer in `Flow` remains the one class that reads held rows, asks for the plan and writes. The match is a second bridge call, so the recompute itself stays one call and `detect` never sees state.
- Group to object by a declaration parameter (`CandidateGroups`), not a module constant: AD-6 maps groups to objects, and a plug-in's contract (AD-2) stays `KIND`, `STEP`, `detect`, `plan`.
- Only rows of kinds that ran are matched, so a step that is off, a probe head object, or another object is never withdrawn (AD-27 "a recompute of some kinds withdrawing the others").
- Cubes are built before the writer, so a cube error leaves nothing written. A writer or queue error after some writes leaves those writes, a failed outcome and an unmoved version; the next recompute matches from them (residual, rare: the data API is a loopback call).
- The reconcile is a stub command now; Story 3.2 gives it its steps and its install-time mark (order 2). In 3.1 a reconcile queued before ready is refused `not-open`, which changes nothing.
- The test plug-ins are written at run time into the installed package, as the earlier test-only plug-ins were (E-124, `rules.sh`); none ships, so `BridgeTest.TestThePackageShipsNoPlugIn` still holds.
- A decimal crosses the bridge as a string, and the data API answers `internal` for a string in a Numeric attribute (seen on a stack), so the writer turns the values of the object's Numeric and Integer attributes into JSON numbers before it writes. The match still compares them as decimals.
- `install.sh`'s default wait ceiling (and its header) rises from 1080 s to 1680 s: `ci/tests/install-sh.test.sh` derives the need from the count of install-time commands outside `Test/`, and the recompute is the first one (300 + 60 + 600 + 600 + 120).
- ERROR #20005 retry: the platform lead (unverified) saw it once after a load. Three tries, 2 s apart, labelled (inference); no cube of ours exists in this epic to reproduce it.

**DW-150 (first bridge call of the long-lived change item):** on the Docker path, and on a first IPM install, the change item's first bridge call is the install-time recompute, which the step after the install sends after the installer copied the files. On a repeat over the same files it is not refused (3.4). On an IPM repeat over changed files in an instance whose change item already called the bridge, the recompute is refused with the restart text (event log), the step after the install records failed and the instance reads not ready until the restart AD-1 requires and a repeat install. A later long-lived caller (Epic 7's feed every 10 minutes) can land mid-copy; that is DW-150's reopen condition, for Epic 7.

**Extend, don't copy (Rule 2):** `plugins.detect` extends `plugins.figures`; `recompute.run` follows `expected.compare_steps`; the writer's object lookup extends `AfterInstall.HeadObjects` (call it, then filter); `RestartItem` sits beside `StartItem`; `RecomputeTest` reuses `StepOneDeclarationsTest`'s setup pattern, `BridgeTest.WriteFile`/`ReadFile`, `ClassFixture` and `ChangesTest`'s gate send.

**Integration ACs (Rule 1/2):** Consumer `AfterInstall.SendInstallCommands` reads `InstallOrder` and sends `Recompute` first, shown by the install STEP lines; consumer `OcuDocket Changes` runs it and moves the version (`RecomputeTest`). Consumed-by: Story 3.2 (the queued `Reconcile`, the writer's `issueUid`/`listedAt` methods, candidate cubes with `OverCandidates` 1; its tier 2 tests must restart the change item after planting plug-ins), Story 3.3 (withdrawn rows to close, failed state through the writer), Epic 4 (own cubes built by every recompute; their declarations keep `OverCandidates` 0), Epic 7 (`detect(tables, context, readings)`, the feed command calls `Recompute.Apply`), Epic 9 (`OcuCandidate` with `CandidateGroups = "kinds jobs"`; Approve and Confirm call `Recompute.Apply`). Consumes: Stories 1.10 (scan), 1.11 (DataApi, Cubes), 1.12/1.17 (command base, change item, gate, install-time mark), 2.3 (`OcuHumidPeriod`, `OcuHumidityReading`), 3.0 (`installStarted`), 3.4 (digest refusal).

**Ledger inbox:** none (DW-84 moved to Story 3.4).

**Footprint extensions (outside `src/OcuDocket/Flow/**` and `python/ocudocket/warnings/**`, none contended):** `python/ocudocket/candidates.py`, `python/ocudocket/plugins.py`, `python/ocudocket_io/recompute.py`, `python/tests/`, `src/OcuDocket/Ops/CustomObjectDeclaration.cls`, `Ops/OcuHumidPeriodObject.cls`, `Ops/CubeDeclaration.cls` (Epic 4 may also edit it), `Product/Production.cls`, `src/OcuDocket/Test/Flow/`, `ci/install-tier/{default,changes,rules,lib}.sh`.

**Split:** not proposed. The recompute, the writer and the after-command steps are one path pinned by one tier 2 class; splitting would leave a recompute with no writer or a writer with no caller.

## Verification

Export `TMPDIR` as the session scratchpad. Make folders only with `mktemp -d "$TMPDIR/ocd.XXXXXX"` and never remove them (Rule 22). Build the after tree `$D` from the working tree as in Story 3.0 (a scratchpad `GIT_INDEX_FILE`, `git add -A`, `git write-tree`, `bash ci/release-tree.sh <new folder> --ref <tree>`); each install-tier or tier run gets its own `cp -R` copy. One stateful run per foreground call with `timeout: 600000`, log in the scratchpad; a run the harness moves to the background is waited for, never restarted. A stack session runs one class with `Set ^UnitTestRoot="/tmp/ocd-unit"`, `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")` and `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")`.

**Commands:**
- (loop) `cd python && python3.12 -B -m unittest tests.test_candidates tests.test_recompute tests.test_plugins` -- all pass (the full suite is `ci/tests/python-unit.test.sh`, which runs with `-I` and `discover -s tests -t .`).
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`) reports 2026.1 on port 1960; then `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of every changed or new class -- compiles clean. No test runs on slot A.
- (loop) `bash ci/static-checks.sh` -- exit 0; `python3 -I ci/signature.py print | diff - ci/seams.txt` prints nothing.
- (loop) `bash ci/stack.sh up --name s31 --from "$D" > "$TMPDIR/s31.log" 2>&1; echo rc=$?`, then one `ci/stack.sh session --name s31 SC` per class: `OcuDocket.Test.Flow.RecomputeTest` (4/4) twice, `OcuDocket.Test.Rules.BridgeTest` (12/12), `OcuDocket.Test.Ops.StepOneDeclarationsTest` (9/9), `OcuDocket.Test.Ops.AfterInstallTest`, `OcuDocket.Test.Flow.ChangesTest`; record the seconds of one recompute with the test warning under Design Notes; then `bash ci/stack.sh down --name s31` and `ci/stack.sh ls` lists no `s31`.
- (loop) `bash -n ci/install-tier/*.sh`, `bash ci/tests/install-tier-cli.test.sh`, `bash ci/tests/tier-checks.test.sh` -- exit 0.
- (once) `bash ci/tests/python-unit.test.sh` -- PASS.
- (once) `bash ci/install-tier.sh --tree "$D1" --down` -- rc 0, FAIL 0, the recompute STEP line.
- (once) `bash ci/install-tier.sh --tree "$D2" --changes --down` -- rc 0, FAIL 0.
- (once) `bash ci/install-tier.sh --tree "$D3" --rules --down` -- rc 0, FAIL 0.
- (once) `bash ci/install-tier.sh --tree "$D4" --ipm loaded --down` -- rc 0, FAIL 0 (the `zz-figures` probe's `detect` is called at install).
- (once) `bash ci/install-tier.sh --tree "$D5" --ipm clean --down` -- rc 0, FAIL 0.
- (once) `bash ci/tier.sh 2 --from "$D6" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- PASS; methods = the run before this story + 4; no stack left.

**Shared surfaces:** the install STEP lines (`default.sh`, `changes.sh`) gain the recompute line; probe plug-ins' `detect` signature (`rules.sh`, `lib.sh`); `OcuHumidPeriod` rows that `WaitListed` counts (the test removes its own); `Ens.MessageHeader` rows of `Reconcile`; the change item's job, restarted twice by `RecomputeTest`; while its plug-in files exist other processes on that stack are refused by the bridge; tier 2 totals +4. Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; apply, observe red, restore with `git checkout --` or `cp`, check `git status --short`):**
- AC 1: `candidates.match` writing a withdrawn row again when returned -> `test_candidates` and `RecomputeTest` "still withdrawn" red. `Recompute.Apply` not queuing the reconcile -> `RecomputeTest` reconcile count red. Cube loop ignoring `OverCandidates` -> candidate cube count red. `changed` always 1 -> "Same again" version red. `plugins.scan` ignoring the step (the off-step module is imported and raises) -> tier 1 off-step tests red.
- AC 2: `Apply` ignoring the status of the bridge call (the cubes are built, then the writer gets no result) -> `TestABridgeErrorChangesNothing` "no cube was built" red.
- AC 3: `Recompute` `InstallOrder` 0 -> `TestTheRecomputeIsSentFirstAtInstall` red, and the `default.sh` STEP line red.
- AC 4: `candidates.uid` allowing 51 characters -> `test_candidates` red.
- mutation (review pass): `Held` without `WHERE kind IN (...)` -> `TestACandidateIsWrittenOpenUpdatedWithdrawnAndNotWrittenAgain` "other kinds: ... still open" red; `Work` without the no-claim check -> six `TestACandidateWithNoHeadObjectWritesNothing` assertions red; `Apply` without `AsNumbers` -> two tests red (data API refuses a string number); `BuildOwnCubes` skipped -> "no cube was built" and "the own cube's fact table" red; `candidates.NUMBER` as before -> 4 `test_candidates` red; `candidates.match` with `stored = list(attributes)` -> 2 red. Each applied on stack s31 or in the tree and restored.
- mutation: observed (this pass): `candidates.match` with a withdrawn row open to update -> `test_candidates` 1 red; `candidates.uid` limit + 1 -> `test_candidates` 1 and `test_recompute` 1 red; `plugins.scan` without its step check -> `test_recompute` 1 error, `test_plugins` 1 failure and 2 errors; `Apply` with `If 0 {` for the queue -> three "one reconcile was queued" red; cube loop without the `OverCandidates` test -> "candidate cube is not built" red; `Set changed = 1` -> six "same again" and "returned again" red; `Apply` ignoring the bridge status -> "no cube was built" red; `InstallOrder` 0 -> two `TestTheRecomputeIsSentFirstAtInstall` assertions red. Each was applied to the class on stack s31, observed, and the class was loaded again from the working tree (the `default.sh` STEP line is not run on the stack).
- (QA) tests added or changed: `src/OcuDocket/Test/Flow/RecomputeTest.cls` gains `TestAConfirmedRecordIsUpdatedInPlaceAndASettledOrFailedOneIsNeverWritten` (stack only; the class is now 5 methods, so `ci/tier.sh 2` counts 319). No other test file is added; the tier 1 files already pinned every cell.
- mutation (QA, tier 1, each applied to the file, `python3.12 -B -m unittest tests.test_candidates tests.test_recompute tests.test_plugins` observed red, file restored from a copy, `git status --short` unchanged): `match` creating with state `confirmed` -> 3 red (`test_a_returned_candidate_with_no_row_is_created_open_with_its_declared_attributes`); update writing every given value -> 3 red (`test_a_live_row_updates_only_the_attributes_that_differ_and_keeps_state_and_issue`); update also writing `state` -> 3 red (same test); `LIVE` without `confirmed` -> 3 red (the update and the withdraw tests, `confirmed` subtests); `LIVE` with `failed` -> 2 red and with `settled` -> 2 red (`test_a_settled_withdrawn_or_failed_row_gets_nothing_returned_or_not`); withdraw also clearing `issueUid` -> 3 red (`test_a_live_row_not_returned_is_withdrawn_and_the_other_fields_are_untouched`); no withdraw step -> 4 red; decimals compared as text -> 7 red; null unequal to `""` -> 2 red (`test_null_and_empty_text_are_equal`); duplicate returned uid allowed -> 2 red; empty subject allowed in `uid` -> 2 red; plan unsorted -> 2 red (`test_the_plan_is_sorted_by_uid`); `plugins.detect` with the head-field check off -> 7 red, duplicate-uid check off -> 2 red, list check off -> 2 red, exception not wrapped -> 3 red, uid length unchecked -> 2 red, listing order lost -> 3 red; `recompute.run` without the no-plug-in return -> 3 red, readings table unchecked -> 3 red, readings column unchecked -> 3 red, null not read as `""` -> 2 red. One survivor, equivalent: `plugins.detect` with its own empty-subject test removed stays green because `candidates.uid` raises the same breach as a `PluginError` naming the module; the check is redundant by design, not a gap.
- mutation (code review, tier 1, each applied to the file, observed red, file restored from a copy, `git status --short` and `git diff --stat` unchanged): `candidates._number` returning the value unrounded -> `test_a_number_is_compared_and_written_as_the_product_keeps_it` red; `_number` returning a non-number instead of raising -> `test_a_value_that_is_not_a_number_for_a_number_attribute_is_refused` 1 failure, 1 error; `plugins.detect` without `plain.to_plain` on the fields -> `test_a_field_that_is_not_plain_data_is_a_breach_and_a_decimal_is_given_as_its_text` red; `Rewritable` without `sys.dont_write_bytecode`, run without `-B` (bytecode under a scratchpad `PYTHONPYCACHEPREFIX`) -> `test_a_head_field_other_than_subject_is_a_breach` (`listedAt`) and `test_a_uid_of_fifty_one_characters_is_a_breach_and_fifty_passes` red, and with it 19/19. Tier 1: 71 in the three modules, 279 in `ci/tests/python-unit.test.sh`.
- mutation (code review, stack `cr31`, mutated copies of `Recompute.cls` and `CandidateWriter.cls` loaded into the container, `RecomputeTest` run, then the working-tree classes loaded again and the class 7/7): M1, four mutants together, each red on its own assertion: `Apply` quitting on the writer's error before the queue -> `TestAWriteErrorAfterAWriteStillQueuesTheReconcile` "one reconcile is still queued" red; `Apply` reading a `Bridge.Stale` status as an empty result -> `TestAStaleChangeItemChangesNothing` outcome and restart-text assertions red; `BuildOwnCubes` after the writer -> `TestACandidateWithNoHeadObjectWritesNothing` "the own cubes were built before the writer refused the candidate" red; `WorkObject` calling the match without the places -> three "same again" assertions of `TestACandidateIsWrittenOpenUpdatedWithdrawnAndNotWrittenAgain` red. M2: the reconcile queued by `CandidateWriter.Apply` after each written step instead of once by `Recompute.Apply` -> only "and queue one reconcile, not one for each record" (`TestAConfirmedRecord...`) red. On `cr31` also `BridgeTest` 12/12, `ChangesTest` 12/12, and the default install's STEP lines `changes started`, `install-commands sent OcuDocket.Flow.Recompute applied`, `listed none declared`. `RecomputeTest` is now 7 methods, so `ci/tier.sh 2` counts 321.
- mutation (QA, stack `s31qa`, `CandidateWriter.cls` loaded mutated, `RecomputeTest` run, then loaded again from the working tree): `Held` reading every row as `open` -> 7 red in `TestACandidateIsWrittenOpenUpdatedWithdrawnAndNotWrittenAgain` ("returned again" rows) and the new test; `Apply` skipping `withdraw` steps -> 13 red in the same two tests ("not returned" rows); `Apply` clearing `issueUid` on update -> 4 red in the same two tests ("the issue is kept"). The class is 5/5 before and after.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `OcuDocket.Flow.Recompute` (install order 1) makes one `ocudocket_io.recompute:run` bridge call, builds the own cubes (`OverCandidates` 0), and hands the result to `OcuDocket.Flow.CandidateWriter`, the one writer of candidate records. The writer matches through the pure `ocudocket.candidates.match`, writes through `Product.DataApi`, and the recompute then queues one `OcuDocket.Flow.Reconcile` (a stub) and answers `changed` 1. Any bridge error fails the command with nothing built, written or queued.

**Files changed.**
- `python/ocudocket/candidates.py` (new): uid rule and match table.
- `python/ocudocket/plugins.py`: `detect(...)` beside `figures`, with a shared `_full_name`.
- `python/ocudocket_io/recompute.py` (new): the recompute's one Python call.
- `python/tests/test_candidates.py`, `python/tests/test_recompute.py` (new): tier 1.
- `src/OcuDocket/Flow/Recompute.cls`, `CandidateWriter.cls`, `Reconcile.cls` (new).
- `src/OcuDocket/Ops/CustomObjectDeclaration.cls` (`CandidateGroups`), `OcuHumidPeriodObject.cls`, `CubeDeclaration.cls` (`OverCandidates`).
- `src/OcuDocket/Product/Production.cls`: `RestartItem`.
- `src/OcuDocket/Test/Flow/RecomputeTest.cls` (new, stack only, 4 methods).
- `ci/install-tier/{default,changes,rules,lib}.sh`: the recompute STEP line and the three-argument probe `detect`.
- `install.sh`: default wait 1080 s to 1680 s (one install-time command now exists; `ci/tests/install-sh.test.sh` derives it). Outside the spec's footprint list, not contended.

**Footprint extensions (none contended):** the spec's list plus `install.sh`.

**Review.** 20 triage rows: 8 patches applied (3 medium: the other-kinds record check, the per-test cube reset, the recorded mutations; 5 low: the decimal regex, the head-names test, `RestartItem` re-enable, two comments, the tier 1 command), 0 deferred, 12 rejected with their reasons in the triage log (specified behavior, theoretical, fails loudly, cosmetic).

**Follow-up review recommended:** false. Three medium entries were patched, all test-side; each was demonstrated red by a mutation and green on the stack, so no unverified risk remains to name.

**Verification.** Tier 1: 68 tests in the three modules and 276 in `ci/tests/python-unit.test.sh`, all pass. `ci/static-checks.sh` exit 0, seams diff empty, `bash -n ci/install-tier/*.sh`, `install-tier-cli.test.sh`, `tier-checks.test.sh` pass. Stack s31: `RecomputeTest` 4/4 (twice, and again after the patches), `BridgeTest` 12/12, `StepOneDeclarationsTest` 9/9, `AfterInstallTest` 8/8, `ChangesTest` 12/12; torn down, `ci/stack.sh ls` lists none. Once-only: install tier default, `--changes`, `--rules`, `--ipm loaded`, `--ipm clean` each rc 0 and FAIL 0 (default shows the recompute STEP line); `ci/tier.sh 2`: 40 classes, 318 methods (the 314 `Test` methods at the baseline plus 4), PASS. Slot A: `Production` and `RecomputeTest` compile clean; `Recompute.cls` (comment-only change since its clean compile) was refused for dropping its storage block and not reloaded.

**Residual risks.** A write or queue error after some writes leaves those writes with a failed outcome and an unmoved version (Design Notes). A match-call error leaves the own cubes built. DW-150 (first bridge call of the long-lived change item) stands as stated in the Design Notes.
