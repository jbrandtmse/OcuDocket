---
title: 'Story 10.3: Raise each decision through the product''s issue flow, ready to decide'
type: 'feature'
created: '2026-12-06'
status: 'done'
baseline_revision: '30aa76e04166a5b88f9b45605705ad52e097d452'
baseline_commit: '30aa76e04166a5b88f9b45605705ad52e097d452'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-8 L197-208, AD-9 L210-240, AD-7 L185-195, AD-19 L390, AD-27 L492 only)'
warnings: [oversized]
deferred: []
---

# Story 10.3: Raise each decision through the product's issue flow, ready to decide

<intent-contract>

## Intent

**Problem:** `OcuDocket Analysis` has only its warning half: a decision's issue gets no options and no task, so nothing waits for a choice, and nothing applies or reports a choice made through `completeissueworkflow`. No test-only decision kind and job prove the chain on a running instance.

**Approach:** Add the decision half to `OcuDocket.Product.Analysis`. Before the wait it reads everything by SQL, writes the options as `ActionScenario` records (one recommended), keeps what the action needs in process properties, and sends an `EnsLib.Workflow.TaskRequest` to a new `OcuDocket Workflow` item. On resume it applies the choice only by sending a new `OcuDocket.Flow.Approve` to `OcuDocket Changes`. It then waits by SQL for "workflow action triggered" and reports through `SC.Core.Util.IssueUtil.WorkflowActionStatus`, under U-103's three conditions. The test-only kind and job extend the existing `CandidateKpiFixture` and are proved by tier 3 classes on a `ci/stack.sh` stack.

## Boundaries & Constraints

**Always:**
- AD-8 as amended (U-103). Only `src/OcuDocket/Product/Analysis.cls` names `IssueUtil`, and it calls only `WorkflowActionStatus`.
- From the decision's arrival (`OnResponse`) to the report, nothing opens an issue (`%OpenId`, `uidIndexOpen`, `##class(SC.Data.Issue)`) and nothing calls `getImpactedObject`. The post-decision path uses only process properties and SQL (`Issues.StatusOf`) and opens no object at all: `%OpenId` appears in `Analysis.cls` only inside `OnRequest`.
- No class other than `Analysis.cls` names `IssueUtil`, test classes included (the static check greps all of `src`).
- Every `WorkflowActionStatus` status is kept in a variable and passed to one checker. A failure goes to the event log with `$$$LOGERROR`, naming the issue, and is returned as the `OnResponse` status. It is never discarded.
- The report is made only after the issue reads "workflow action triggered" by SQL. Never report after "Cancelled".
- Option text comes from `Shape.RecordTexts`: the name is cut to 64 and the description (`.record`) to 512. The task subject is the decision title, cut to 128.
- A candidate's state changes only through `CandidateWriter`.
- Test fixtures delete in this order: close the waiting issue (`Issues.CloseOne`), then its scenarios, then its analyses, then the issue. Product table writes stay in `src/OcuDocket/Test/Product/` (AD-1 (c)).
- Every issue-KPI label and description of the test kind and job is 128 characters or fewer, pinned by a test.

**Never:**
- Edit `Flow/Changes.cls`, `Command.cls`, `Feed.cls`, `Outcome.cls`, `Reconcile.cls`, `Reconciler.cls`, `Weather.cls` or `Recompute.cls` (Epic 7 holds them). If one truly needs a change, HALT with `## Clarification Needed` naming the path and the change.
- Complete a task in code, use the Workflow Inbox, call a product task class or service, or name `IssueUtil.completeIssueWorkflow`.
- Commit a test-only plug-in under `python/ocudocket/` or a test-only declaration outside `src/OcuDocket/Test/`. They are compiled or planted at run time and removed afterwards.
- Run tier 2, tier 3 or anything destructive on slot B. Slot B is for load and compile only.
- Build the plan, executor, decision log or recompute into `Approve.Run`. That is Story 10.5's.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Decision analysis | An open `zz-test-decision` record, after a reconcile and the product's analysis start | One `ActionScenario` per option: number = `productNumber`, name ≤ 64, description ≤ 512, `recommended` 1 only on the recommended option, `analysis.recommendation` = its number. One `TaskRequest` to `OcuDocket Workflow` with `%Actions` = "1,2,3". The analysis goes to `workflow`. The next reconcile sets `listedAt` once and moves the state version. | A failed SQL read, render or save: the process status is an error. The analysis is not `workflow`, so the 120 s rule fails the record with `product`. |
| Job analysis | An open `zz-test-job` record | Epic 3's half: root cause text, no scenario, no task. The analysis ends `completed` and the job is listed. | As today |
| Decision taken | `Issues.Complete(issue, 1)` on a waiting issue | The process sends `Approve{CandidateUid, OptionId:"cancel"}`. The change item settles the record. The process waits for "workflow action triggered", reports `$$$OK`, and the issue reads `closed` within 30 s (measured about 5.1 s). | n/a |
| Approve refused or failed | The record is no longer open or listed when the choice arrives, or the change item is not ready | The outcome is `refused`. The report carries an error status, so the issue reads `workflow action error`. Nothing is settled. | The reason is in the event log as a warning |
| Report refused | `WorkflowActionStatus` returns an error | `$$$LOGERROR` naming the issue and the error text. `OnResponse` returns that status. | Never swallowed |
| Not triggered in time | The issue does not read "workflow action triggered" within `TriggeredWithin` (30 s, counted in polls, no clock read) | No report. `$$$LOGERROR`, and an error status is returned. | — |
| Unknown option number | `%Action` is not a `productNumber` the process kept | No Approve is sent. The report carries an error status. | Logged |
| Cancelled re-run | `runissueanalysis` again while the choice is pending | `%Action = "Cancelled"`: the process stops and returns OK. No Approve, no report. | — |
| Not ready in 120 s | A decision issue whose analysis never reaches `workflow` | The reconcile fails the record with cause `product`. A later `Raise` makes no new issue. | Existing step 6 |
| AD-7 partial: error after a write | The Approve settled the record, then the report fails | The record stays settled and the error is logged and returned. The issue may stay in "workflow action triggered" (inference; spike recovery is a report from another job). Story 10.7 keeps items in step. | Logged |
| AD-7 partial: stopped or repeated install | An Approve arrives while the instance is not ready (restore or install) | `Changes.Admits` refuses `not-open` and the process reports an error. Approve is not install-time (`InstallOrder` 0), so a repeated install never sends it. | — |

</intent-contract>

## Code Map

- `src/OcuDocket/Product/Analysis.cls` (87 lines): the warning half is `OnRequest` L19-37. It opens `IssueAnalysis` by `%OpenId` L24 (before any decision; allowed). `ReadIssue` L40 (SQL), `KindOf` L51 (reads the record's attributes by SQL, so the `detail` JSON of OcuCandidate is in `params.detail`) and `HeadClass` L76. The class doc L1-6 says "adds no option, starts no workflow": rewrite it.
- `src/OcuDocket/Ops/AnalysisItem.cls`: `PoolSize = 1`, `Enabled = 0`, started by `Ops/AfterInstall.cls` L134. Read only.
- `src/OcuDocket/Ops/ProductionItemDeclaration.cls`: `ItemName`, `ItemClass`, `PoolSize`, `Enabled` and `XData Settings` `[{target,name,value}]` (pattern: `Ops/QueueIssueAnalysisItem.cls`). `Apply` → `Production.EnsureItem`.
- `src/OcuDocket/Flow/Command.cls` (READ ONLY, contended): `Step`, `InstallOrder`, `Action`, `KeepsWrites`, `PressId` and abstract `Run(context, .changed)`. An OK status means applied; a `CodedError` status means refused.
- `src/OcuDocket/Flow/Changes.cls` (READ ONLY): `Handle` L29 maps every `Command` subclass and answers `Outcome{Outcome, Code, Changed}`. `Admits` L22 refuses a non-install command `not-open` when not ready. A failure is `$$$LOGERROR`'d L47.
- `src/OcuDocket/Flow/Outcome.cls` (READ ONLY): `Outcome` is applied, failed or refused.
- `src/OcuDocket/Flow/Reconcile.cls` (READ ONLY): it already does AC 1-3 and 6 for any loaded `IssueKpiDeclaration`. Step 3 `Raise` L160, step 4 `StartAnalyses` L169, step 5 `ListRecords` L194 (`AnalysisReady` counts `workflow`), step 6 `FailRecords`/`IsFailing` L210-235 (`ReadyWithin = 120`, L43).
- `src/OcuDocket/Product/Issues.cls`: `StatusOf` L71 (the SQL status read the post-decision path uses), `Analyze` L40 and `CloseOne` L63 are the pattern for the new `Complete`. Status parameters are L10-30; add `Triggered = "workflow action triggered"`.
- `src/OcuDocket/Flow/Shape.cls` `RecordTexts` L419: it returns `{options:[{productNumber, name (64), description (512)}]}`. Extend it (signature unchanged; `ci/seams.txt` L379 pins the signature only) with `title` (`<kind>.decision.title`, record form, 128) and `recommended` per option (from labels; `HasLabel` L751).
- `src/OcuDocket/Flow/CandidateWriter.cls` `RecordFailed` L217: reads the state by SQL and writes only an open record. The sibling to extend for `RecordSettled`.
- `src/OcuDocket/Flow/Gate.cls`: for code outside the production only. A business process sends with `SendRequestAsync` to `$Parameter("OcuDocket.Ops.ChangesItem","ItemName")`.
- `src/OcuDocket/Ops/OcuCandidateObject.cls`: table `SC_Data.OcuCandidate`. State is open, settled, confirmed, withdrawn or failed. `detail` is JSON with `group`, `options[{id, productNumber, labels}]` and `params`.
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls`: kind `zz-test-decision` (catalog XData L35-91, declaration from `IssueKpiFixture`, `DecisionItem` L119: options cancel/1 recommended, half/2, keep/3 leave-as-is; the cancel name is 80 and its record 700 characters), job `zz-test-job` (catalog only, `JobItem` L269 with a left-out row), `RecordItem` L342, `Attach`/`Detach` L371-386.
- `src/OcuDocket/Test/Product/IssueKpiFixture.cls`: `Load` L148, `Attach` L163 (compiles catalog and declaration through `Test/Core/ClassFixture`), `Reset` L205, `RemoveIssues` L282 and `PurgeIssues` L289 (analyses, then issues; scenarios are not deleted today), `AddIssue` L265, `AddAnalysis` L274, `SetAnalysisStatus` L252.
- `src/OcuDocket/Test/Flow/RecomputeTest.cls`: `XData JobPlugin` L76, `Plant` L232 and `Unplant` L243 (`BridgeTest.WriteFile` under `<mgr>/python/`, change item restarted). This is the pattern for planting the test plug-ins. While the files exist, the bridge refuses other processes, so plant only inside the test that needs it.
- `src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls` helpers: `ReconcileOutcome` L63, `WaitEnded` L75, `Waiting` L93 (counts incomplete tasks and analysis processes, so leave none), `SqlIssue` L133, `Analyses` L156, `Scenarios` L169 (counts every `ActionScenario`, so delete yours), `Row` L178, `ErrorsLogged` L193, `Version` L201. The tier 3 class pattern (guard on `InstallEnded`, Load/Unload) is `Tier3/Flow/CandidateReconcileTest.cls` L1-60, and its 120 s and waiting tests are L217-275.
- `ci/static-checks.sh` L190-196: the loader check (`grep -rlE` over `src`, exact one-file match, then a method allowlist). Add bullets to the header L2-36. `pass`/`fail` are L43-47.
- `ci/tests/static-checks.test.sh`: `mutant <name> <FAIL text> <cmd>` L49-63; loader mutants L101-103.
- `ci/tests/issue-calls.test.sh`: only `Issues.cls` names the issue calls; only `Reconcile.cls` calls `Raise/Analyze/Close`. `Test/` is excluded.
- `ci/layers.py` rule (c): only `Product/` and `Test/Product/` reach `SC.` or write `SC_`. It does not scan `Ens*`.
- Facts (spike `findings-2026-11-27.md`, read-only outside the repo; spine addendum E-37..E-47):
  - `completeissueworkflow/{uid}` takes `{selectedOption: <productNumber as text>, comment}` and returns after about 5.0 s.
  - `%Action` is the option number, or "Cancelled" after a re-run.
  - The issue goes workflow → workflow action triggered → closed.
  - `WorkflowActionStatus(issueUid, runStatus As %Status) As %Status`: `$$$OK` closes the issue, an error status gives "workflow action error". Calling it after a cancel blocked the job 25 s.
  - `EnsLib.Workflow.Operation` with `AutoCreateRole=1` and no users leaves the task unassigned, still completable by REST, and logs `<EnsWf>ErrNoUsersFound` once per task.
  - `ActionScenario`: `optionNumber` (10), `optionName` (64), `description` (512), `recommended` (integer). `IssueAnalysis.addScenario(s)`, `recommendation` (128).

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Product/Issues.cls` -- add `Parameter Triggered = "workflow action triggered"` and `ClassMethod Complete(issueUid, optionNumber, comment = "") As %Status`, which POSTs `completeissueworkflow/<uid>` with `{"selectedOption": "<n>", "comment": ...}` through `Client.Send`, as `CloseOne` does -- the one place that names the call (Story 10.5's Decisions area calls it; in this story only the tests do).
- `src/OcuDocket/Flow/Shape.cls` -- extend `RecordTexts` with `title` (128) and per option `recommended` (boolean), and update its doc -- the one source of the product's option text (Rule 2: extended, not copied).
- `src/OcuDocket/Flow/CandidateWriter.cls` -- add `RecordSettled(objectName, uid, Output written)`, open to settled only. Share one private helper with `RecordFailed` (read the state, write only an open record). Update the class doc -- the one writer (AD-27).
- `src/OcuDocket/Flow/Approve.cls` (new) -- `Extends OcuDocket.Flow.Command`, `Step = "2a"`, `Action = 1`, properties `CandidateUid` (MAXLEN 50) and `OptionId` (MAXLEN 64). `Run`: read the record by SQL from `SC_Data.OcuCandidate`. An unknown uid is `CodedError` `not-found`. A record that is not open, not listed, not a decision (`detail.group '= "kinds"`), or whose `OptionId` is not among its options is refused `not-open`. Otherwise `RecordSettled`, and `changed = written`. The doc states that Story 10.5 replaces `Run` -- minimal so the issue can close and the record is not failed by step 6.
- `src/OcuDocket/Ops/WorkflowItem.cls` (new) -- `ItemName = "OcuDocket Workflow"`, `ItemClass = "EnsLib.Workflow.Operation"`, `Step = "0"`, `PoolSize = 1`, `Enabled = 1`, `XData Settings [{"target":"Host","name":"AutoCreateRole","value":"1"}]`. Its role has no users -- the task target, which no one answers in the Inbox.
- `src/OcuDocket/Product/Analysis.cls` -- Rewrite the class doc. Add persistent properties `IssueUid`, `CandidateUid`, `ObjectName` and `Options` (JSON text, number → option id) and `Parameter TriggeredWithin = 30`.
  - `OnRequest`: open and bind the analysis as today, then read the issue and the record by SQL. If the record is a decision (OcuCandidate, `detail.group = "kinds"`): use `RecordTexts`, add one `ActionScenario` per option through `addScenario` (recommended marked) and set `recommendation`, `rootCauseAnalysis` and `severity`. Save, keep the properties, then `SendRequestAsync(WorkflowItem name, task, 1, "decision")` with `%Actions` = the numbers joined by commas, `%Subject` = title and `%Message` = the issue text. Otherwise, the warning or job half as today.
  - `OnResponse`, completion key `decision`: "Cancelled" → `$$$LOGINFO` and Quit OK. An unknown number → report an error. Otherwise send `Approve` async with key `approve`; a send error → report an error.
  - Key `approve`: `ok` is `Outcome = "applied"` (a not-applied outcome is `$$$LOGWARNING`'d with its code), then call `Report`.
  - `Report(ok)`: poll `Issues.StatusOf(..IssueUid)` with `Hang 0.1` up to `TriggeredWithin*10` tries. If not triggered, log an error and Quit it. Otherwise `Set sc = ##class(SC.Core.Util.IssueUtil).WorkflowActionStatus(..IssueUid, runStatus)` and `Quit ..Checked(sc, ..IssueUid)`.
  - `Checked(sc, uid)` (ClassMethod): if an error, `$$$LOGERROR` "The workflow action result of the issue <uid> was not recorded: <text without the ERROR # prefix>" and Quit sc. Otherwise OK.
  - No `%OpenId` outside `OnRequest` -- U-103 conditions 1 and 2.
- `src/OcuDocket/Test/Product/IssueKpiFixture.cls` -- `RemoveIssues` and `PurgeIssues` first `CloseOne` each issue in `workflow` whose analysis waits, then delete its `ActionScenario` rows, then the analyses, then the issues -- teardown leaves nothing waiting (the `Waiting`/`Scenarios` helpers).
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls`:
  - Add the job's issue keys (`zz-test-job.issue.name/.counted/.text`, name and counted ≤ 128) and a `JobDeclarationSource` (`ZzJobKpi`, `CandidateKpiDeclaration`, KindId `zz-test-job`, Step 2a), compiled by `Attach` and removed by `Detach`.
  - Add `XData DecisionPlugin` and `JobPlugin` (STEP 2a; `detect` returns the fixture item; the decision's `plan` for cancel holds a set, a create and a delete on `PurchaseOrder`/`PurchaseOrderLine` `zz-test-` uids, half a set, and keep none; the job's `plan` deletes every row but the left-out one) with `Plant`/`Unplant` as in `RecomputeTest` -- the test-only kind and job, loaded only at test time, that 10.4-10.7 use.
- `src/OcuDocket/Test/Flow/ApproveTest.cls` (new, tier 2) -- an open listed decision is settled (changed 1, state settled); unknown uid `not-found`; not listed, settled, failed, a job, or an unknown option `not-open`, nothing written; a second Approve refused; `RecordSettled` leaves a non-open record.
- `src/OcuDocket/Test/Product/AnalysisTest.cls` (new, tier 2) -- `Checked` with an error status returns it and writes one `Ens_Util.Log` error naming the issue, with no doubled "ERROR #" prefix; `Checked` with OK writes nothing; the production holds `OcuDocket Workflow` of class `EnsLib.Workflow.Operation`, enabled and running.
- `src/OcuDocket/Test/Flow/ShapeTest.cls` -- `RecordTexts` gives title ≤ 128 and exactly one `recommended` true, and an option name of 80 characters is cut to 64.
- `src/OcuDocket/Test/Tier3/Flow/DecisionFlowTest.cls` (new, tier 3, the real product chain; helpers from `ReconcileTest`; each method makes its own records and cleans up):
  - (a) a decision and a job each get one issue and one analysis; both KPI labels and descriptions are ≤ 128. Readiness is polled up to 120 s (E-43: 22-58 s), never a fixed sleep.
  - (b) the decision's scenarios, the task and `listedAt` set once with the version moved once over two reconciles.
  - (c) the job's analysis is completed with no scenario or `workflowId`, and the job is listed.
  - (d) `Complete(issue, 1)`: the issue reads `closed` within 30 s (print `decision_close_seconds=`); the record is settled; one Approve with `cancel` reached `OcuDocket Changes`; no `Ens_Util.Log` error from the process.
  - (e) with the plug-ins planted and step 2a on, `ocudocket.plugins` lists both, the cancel plan holds set, create and delete, and the job's plan leaves the left-out row.
- `src/OcuDocket/Test/Tier3/Flow/DecisionStopTest.cls` (new, tier 3):
  - (a) a re-run (`Issues.Analyze`) while the choice waits: the first analysis is `terminated`, no Approve is sent, and the record stays open.
  - (b) the record is failed through the writer before `Complete`: the Approve is refused and the issue reads `workflow action error`.
  - (c) a decision analysis that never reaches `workflow` (SQL issue, clock offset as `FailTest`) fails with `product` after 120 s, and a second `Raise` makes no new issue.
- `ci/static-checks.sh` -- a new numbered check after L196. (1) `grep -rlE 'IssueUtil' src` equals exactly `src/OcuDocket/Product/Analysis.cls`. (2) Every `IssueUtil).<m>(` in it is `WorkflowActionStatus(`, and every such call is on a `Set <var> =` line. (3) No file under `src` outside `src/OcuDocket/Test/` names `getImpactedObject`, `uidIndexOpen` or `##class(SC.Data.Issue)`. (4) In `Analysis.cls`, `%OpenId`/`%Open(` occur only inside the `OnRequest` method body (awk range). (5) Outside `Test/`, `EnsLib.Workflow.TaskRequest` is named only in `Product/Analysis.cls`, `EnsLib.Workflow.Operation` only in `Ops/WorkflowItem.cls`, and nothing names `EnsLib.Workflow.TaskResponse`, `EnsLib.Workflow.Engine` or `completeIssueWorkflow`. Add header bullets -- U-103 condition 3 and AC 7.
- `ci/tests/static-checks.test.sh` -- a mutant for each of (1)-(5): a second class names `IssueUtil`; `completeIssueWorkflow(` called; `Do ##class(SC.Core.Util.IssueUtil).WorkflowActionStatus(`; `##class(SC.Data.Issue).uidIndexOpen(` added to `OnResponse`; `getImpactedObject()` in `Analysis.cls`; `%OpenId` added to `OnResponse`; `TaskResponse` named in `Flow/`. Plus one green case: a comment-free file under `Test/` naming `getImpactedObject`. Update the header -- Rule 19 for each check.
- `ci/tests/issue-calls.test.sh` -- add `completeissueworkflow` to the calls only `Issues.cls` names; `Issues).Complete(` is called only from `src/OcuDocket/Api/Decisions*` (none yet) and `Test/`; mutants for both.
- `.github/workflows/ci.yml` -- raise the `tier3` job's `timeout-minutes` (29) by twice the two new classes' measured minutes, rounded up. Record both numbers in this spec (DW-121) -- footprint extension, report it.


**Review patches (pass 1; a fresh handoff applies them):**
- `src/OcuDocket/Test/Product/AnalysisTest.cls`, `src/OcuDocket/Test/Tier3/Flow/DecisionStopTest.cls` (and `Analysis.cls` only where a test seam needs `Private` removed or a subclass override of `TriggeredWithin`) -- cover the matrix rows "Unknown option number" (no Approve sent, an error status reported, nothing applied) and "Not triggered in time" (no report, `$$$LOGERROR`, error status returned, in seconds not 30 s: for example a test subclass that overrides `TriggeredWithin`), and the Approve send failure if a test can reach it. No behavior change in the process.
- `src/OcuDocket/Test/Tier3/Flow/DecisionStopTest.cls` (a) -- after the re-run, wait for the first process to end (longer than the report's 30 s window, or its end by SQL), then assert no error, no warning naming the issue and no `WorkflowActionStatus` effect (the issue is not `closed` nor `workflow action error`).
- `ci/static-checks.sh`, `ci/tests/static-checks.test.sh` -- in `Analysis.cls` the statement after each `Set <var> = ##class(SC.Core.Util.IssueUtil).WorkflowActionStatus(` is `Quit ..Checked(<var>,`; add the check and two mutants (`Do ..Checked(...)` then `Quit $$$OK`; `Quit $$$OK` after the `Set`).
- `src/OcuDocket/Test/Flow/ApproveTest.cls` -- the job test uses a job record that carries an option with the id of the decision's (so the group guard is what refuses); reword the class header (it deletes no product issue).
- `## Verification` mutation lines (Rule 19) for ACs 1, 2, 3, 6, 7 (refused Approve reads `workflow action error`) and `ApproveTest` (group guard, state guard, option guard, second Approve): name, apply on `s103` only, observe red, revert, write each line.

**Acceptance Criteria:**
- Given the test kind and job and their records, when the reconciler runs, then the product raises one issue for each and `runissueanalysis` starts each analysis (DecisionFlowTest a).
- Given a decision's analysis, when the process runs, then it binds the product's record, reads the candidate by SQL, writes the options with one recommended (64/512 cuts), creates the task through `OcuDocket Workflow`, and the reconciler sets `listedAt` once with the state version moved (DecisionFlowTest b).
- Given a job's analysis, when it runs, then it ends with no task, and the job is listed once it has ended (DecisionFlowTest c).
- Given a waiting decision issue, when `completeissueworkflow` resumes the process with an option, then it sends only the Approve to `OcuDocket Changes`, reports only after "workflow action triggered", and the issue ends `closed` (DecisionFlowTest d; Integration AC: consumer `OcuDocket Analysis` reads Approve's `Outcome` from `OcuDocket Changes`, and the product's issue reads `closed`).
- Given a choice pending, when a re-run resumes the process with "Cancelled", then it stops and applies nothing (DecisionStopTest a).
- Given a decision not made ready within 120 s of `runissueanalysis`, when the reconciler checks it, then the candidate fails with `product` and is not raised again (DecisionStopTest c).
- Given the status `WorkflowActionStatus` returns, when it is a failure, then it is written to the event log and returned as the process's error, never discarded (AnalysisTest); and when the Approve is not applied, then the product reads `workflow action error` (DecisionStopTest b).
- Given the code of this story, when `ci/static-checks.sh`, `ci/layers.py` and the AD-1 scan run, then they pass (decisions only through `completeissueworkflow`, no task completed in code, no Inbox, no product task class or service), and each U-103 mutant in `ci/tests/static-checks.test.sh` is red.

### Review Findings

Code review 2026-12-06 (cr-1, full-opus: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). AD-8 as amended by U-103 verified against the code: (1) every method reachable from `OnResponse` (`Decided`, `Approved`, `Report`, `Checked`, `PlainText`, `Issues.StatusOf`) opens no issue and calls no `getImpactedObject`, and `%OpenId` sits only in `OnRequest`; (2) the `WorkflowActionStatus` status is kept in `sc` and returned through `Checked`, which logs it; (3) `DecisionFlowTest` (d) shows the issue ends `closed` (rerun on stack `cr103`) and `ci/static-checks.sh` passes with all ten 5c lines. No AD violation; no contended Flow class changed.

- [x] [Review][Patch] The empty-text form of `DecisionFlowTest.Logged` still matches no row, so "no error" and "no warning" after a decision cannot fail (decision (s) did not hold: `""` binds as SQL NULL; measured on slot B and `cr103`) [src/OcuDocket/Test/Tier3/Flow/DecisionFlowTest.cls:160; callers :359-360, DecisionStopTest.cls:139]
- [x] [Review][Patch] The install tier still counts six OcuDocket items (13 in all); with `OcuDocket Workflow` an install holds 7 and 14 (measured on `cr103`), so `--changes` and `--ipm clean` go red [ci/install-tier/changes.sh:290; ci/install-tier/ipm.sh:357]
- [x] [Review][Patch] `AnalysisTest.LogMark` is a copy of `RecomputeTest.LogMark` (Rule 2, no reason given) [src/OcuDocket/Test/Product/AnalysisTest.cls:39]
- [x] [Review][Patch] `DecisionStopTest.SetAge` copies `CandidateReconcileTest.SetAge(issueUid, seconds)`, which already reads the analysis start (Rule 2, weak reason) [src/OcuDocket/Test/Tier3/Flow/DecisionStopTest.cls:182]
- [x] [Review][Patch] `CandidateKpiFixture.Unplant` rebuilds the path `RecomputeTest.PackagePath` gives (Rule 2) [src/OcuDocket/Test/Product/CandidateKpiFixture.cls:461]
- [x] [Review][Patch] `AnalysisTest`'s three "no Approve was sent" assertions read message headers a probe never writes, so they cannot fail, and a tier 2 class depends on a tier 3 helper for them [src/OcuDocket/Test/Product/AnalysisTest.cls:103,137,154]
- [x] [Review][Patch] Nothing pins that an unknown option number or an Approve that cannot be sent is reported as a failure (matrix "Unknown option number": the report carries an error status); `Report(1, ...)` there stays green [src/OcuDocket/Product/Analysis.cls:125,133]
- [x] [Review][Patch] Check 5c's "makes no WorkflowActionStatus call" branch has no mutant (the `$ClassMethod` form reaches only it) [ci/static-checks.sh:216]
- [x] [Review][Patch] Check 5c's `##class(SC.Data.Issue)` pattern has no mutant of its own [ci/static-checks.sh:223]
- [x] [Review][Patch] The Checked-quit awk loses the first of two consecutive `WorkflowActionStatus` calls [ci/static-checks.sh:221]
- [x] [Review][Patch] `PlainText` keeps the `ERROR <Ens>...:` prefix of an Ens status (measured: a refused send reads `ERROR <Ens>ErrBusinessDispatchNameNotRegistered: ...`) [src/OcuDocket/Product/Analysis.cls:184]
- [x] [Review][Patch] The `Approve` doc says it adds no SQL read, but `RecordSettled` reads the state by SQL (the writer's existing, pinned read) [src/OcuDocket/Flow/Approve.cls:6]
- [x] [Review][Patch] The tier 3 `timeout-minutes` rests on `DecisionStopTest`'s 2.6 min from before its review patch (about 35 s more since); re-measure and recompute (DW-121) [.github/workflows/ci.yml:96]
- [x] [Review][Patch] Stale test docs: `CandidateKpiFixture` class doc (job KPI, plug-ins, own Reset/PurgeIssues), `IssueKpiFixture` class/Detach/Reset docs (close first, options before analyses), `DecisionFlowTest.WaitIssue` (`waited` for `polls`) [src/OcuDocket/Test/Product/CandidateKpiFixture.cls:1; IssueKpiFixture.cls:1,168,194; DecisionFlowTest.cls:128]
- [x] [Review][Patch] The planted plug-ins paste the item's JSON into a non-raw Python literal, so a quote, backslash or newline in any item text breaks the module [src/OcuDocket/Test/Product/CandidateKpiFixture.cls:346,375]
- [x] [Review][Patch] "Cancelled" is logged as "was run again", but a close of the waiting issue also resumes the process with Cancelled (measured on `cr103`: the fixture's `closeissue` wrote that line) [src/OcuDocket/Product/Analysis.cls:113]
- [x] [Review][Defer] The public `docs/architecture.md` says loading a dataset is the one thing with no REST call, and its decision diagram omits the wait for "workflow action triggered" and the report [docs/architecture.md:93] — deferred: out-of-footprint public text (veto window); untrue since AD-8's Story 3.2 amendment (DW-182) and widened by U-103; escalated to the decision sheet (DW-365, owner burndown).

All 16 patches applied in the review pass (no Fix Pack); their verification and mutation lines are under `## Verification` ("Code review cr-1").

**Rejected:**
- `low` Title cut to 128 has no failing pin (VG, AA): no catalog title is near 128; a pin needs the shared fixture title (four assertions) changed.
- `low` Job plug-in plan not tied to the item's rows (AA): (e) pins the plan by equality; tying it to rows is Story 10.6's Confirm design.
- `low` Decisions (r) DataApi read and (q) 240 s wait (AA): documented in-stage, consistent with AD-1/AD-8; the 120 s rule is pinned by DecisionStopTest (c).
- `false` QA changes uncommitted, tier 2 count older (AA): process state, not a defect; the lead commits; QA ran the class on `q103`.
- `low` No `OnError` for an errored Approve response (Edge, Blind): `Changes.Handle` always answers OK, so only a crashed or aborted message reaches it; the fix adds a handler; a report left unrecorded is Story 10.7's (Consumed-by).
- `low` Decision response with no body (Edge): the workflow operation always answers a TaskResponse; theoretical.
- `low` `Report` hangs in a pool-1 item (Edge): as the first pass, about 5 s on the success path.
- `low` Not triggered in time leaves the issue triggered (Edge): the matrix row and decision (d); Story 10.7.
- `low` OptionId 64 / Options 4000 (Edge): as the first pass (AD-28 fixed names).
- `low` "after 0 polls" regex (Edge): as the first pass.
- `low` `Return ..Checked(` not accepted (Edge): a future form fails the check loudly, which is the check working.
- `low` awk member boundaries, indirect `$ClassMethod` calls, `SC.Core.Data.Issue`, issue-calls `$ClassMethod` (Edge): as the first pass (text greps follow the loader check; adversarial bypass).
- `low` `ClearIssues` deletes a pre-task analysis; teardown doc claim (Edge): as the first pass and decision (k).
- `low` `LatestAnalysis` with a missing scenario; `PlanWorker` left running on a timeout (Edge): theoretical in a test helper.
- `low` Check 5c is a ban list, not an `EnsLib.Workflow.` allow-list, and no test checks the role is empty (Blind): no such code exists; a stricter guard is not a correction.
- `low` DecisionStopTest (a) waits a fixed 35 s (Blind): the conservative wait the first pass asked for; within the timeout.
- `low` `ObjectName` kept but unread (Blind): the spec's Execution names it; Story 10.5's Approve may carry it.
- `low` `Logged`/`LoggedText` beside `ReconcileTest.ErrorsLogged` (Blind): different contract (item-scoped, any type); extending the shared helper would touch ReconcileTest's callers.

## Spec Change Log

- 2026-12-06: the first plan pass halted `blocked` on an intent gap (AD-8 had no exception for reporting a workflow action's result). The orchestrator stopped the story as an AD amendment (U-103); the owner answered (a) under delegation, with the three conditions above. AD-8 amended in the spine; ACs added to `epics.md`; status reset to `draft` for a re-plan on the spec path.
- 2026-12-06 (re-plan): planned under amended AD-8. The three U-103 conditions map to the post-decision data flow (process properties and SQL only), the `Checked` reporter, `DecisionFlowTest` (d) and the static check (1)-(5). The first pass's contention check still holds: no contended Flow class is edited.

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 36 findings — high 0, medium 4, low 27, false 5, maybe-false 0
- findings:
  - `[false]` `reject` Blind: Approve `CandidateUid` MAXLEN 50 against a longer uid — the writer builds the uid at most 50 characters (`OcuCandidateObject` class doc; the `subject` field is 48 with the kind and two underscores outside it).
  - `[low]` `reject` Blind and Edge: "after 0 polls" can fail the `[1-9][0-9]*` regex — the product's lag was measured at 48 polls (about 5 s); relaxing the regex would let the skipped-wait mutation pass, so the assertion stays.
  - `[low]` `reject` Blind: a failing report is logged twice (`Checked` and the engine) — harmless duplication; the spec requires both the log and the returned status.
  - `[medium]` `patch` Blind, Verification-gap and Edge: unknown option number, send failure and not-triggered-in-time branches have no test (matrix rows "Unknown option number" and "Not triggered in time") — add tests for the first and the last, and the send failure if reachable.
  - `[low]` `reject` Blind: `WorkflowItem` enabled at step 0 and its `ErrNoUsersFound` log noise — decided in-stage (e), (i), (p); the tier 3 error check filters on the process's own item.
  - `[low]` `reject` Blind: static checks are text greps (comments, `$ClassMethod`) — the check follows the loader check's pattern; an adversarial bypass is not an everyday defect. Same for Edge's awk and comment findings (rows below).
  - `[low]` `reject` Blind: Approve is a stopgap that settles without applying — by design, stated in its doc; Story 10.5 replaces `Run`.
  - `[low]` `patch` Blind: `ApproveTest` header says "deletes product issues (none are made here)" — contradictory text; reword.
  - `[low]` `reject` Blind: none or several recommended options — the catalog gives exactly one (pinned by `ShapeTest`); theoretical.
  - `[low]` `reject` Blind: `Report` polls inside a pool-1 item for up to 30 s — bounded and a failure path only; the success path polls about 5 s.
  - `[low]` `reject` Edge: `Report` when the issue already reads closed or "workflow action error" polls 30 s — needs an outside close during the wait; the fix adds a branch; not an everyday case.
  - `[low]` `reject` Edge: zero options or none recommended — a decision always has options from its catalog; theoretical.
  - `[low]` `reject` Edge: empty or duplicate `productNumber`, or options JSON over 4000 characters — AD-28 fixes the numbers; theoretical.
  - `[false]` `reject` Edge: `Approved` on a non-Outcome reply — `Changes.Handle` answers `Outcome` for every command.
  - `[false]` `reject` Edge: the Cancelled log text claims a re-run — the spike's fact: `%Action` is "Cancelled" after a re-run.
  - `[low]` `reject` Edge: `Complete` with empty arguments — only tests call it; the product answers an error.
  - `[low]` `reject` Edge: check 5c greps comments and misses `$ClassMethod` — see the Blind static row.
  - `[low]` `reject` Edge: the awk range misses `%OpenNode` and `*IndexOpen(` outside `OnRequest` — the U-103 patterns named in the spec are caught; see the Blind static row.
  - `[low]` `reject` Edge: `ClearIssues` with an issue in "triggered" at teardown — only a test that quits mid-chain leaves one; the process then logs an error after 30 s and blocks nothing.
  - `[low]` `reject` Edge: an early `Quit` in `DecisionFlowTest` (a) leaves a starting analysis — the same teardown path; not everyday.
  - `[low]` `reject` Edge claim: Approve reads by `DataApi.Get`, not SQL — recorded as decision (r), owner condition U-56.
  - `[low]` `reject` Edge claim: teardown "closes a waiting issue" only with a task — recorded as decision (k).
  - `[medium]` `patch` Verification-gap: `Report`'s `Quit ..Checked(...)` is unpinned (`Do`/`Quit $$$OK` after the `Set` passes every check) — add a static check that the line after the `Set` call quits through `..Checked(<variable>`, with a mutant.
  - `[medium]` `patch` Verification-gap: `DecisionStopTest` (a) cannot see a process that falls through after Cancelled (the Approve count stays 0 on the unknown-option path) — wait for the first process to end, then assert no error and no report.
  - `[low]` `patch` Verification-gap (Rule 19): ACs 1, 2, 3, 6, 7b and `ApproveTest` lack `mutation:` lines — name, apply, observe red, revert, write the lines.
  - `[medium]` `patch` Verification-gap: `ApproveTest` job test passes with the group guard removed (a job has no option `cancel`) — give the job record an option with that id.
  - `[low]` `reject` Verification-gap: (e) compares plans with the fixture's own text — it pins the plug-ins the story adds for 10.4 to 10.7, which is its AC.
  - `[low]` `reject` Verification-gap: the stored label length check is unfalsifiable — the `Render(key)` and job ellipsis assertions carry the pin, with a recorded mutation.
  - `[low]` `reject` Verification-gap: timing and ordering of "no error" assertions — the assertions run after the issue reads closed, 0.5 s after the report returns; measured, five green runs.
  - `[low]` `reject` Verification-gap: teardown relies on state — same as the Edge `ClearIssues` rows.
  - `[low]` `reject` Verification-gap other: awk keyed on `Method` lines — see the Edge awk row.
  - `[low]` `reject` Verification-gap other: `written = 0` race has no test — needs a record that leaves open between read and write; theoretical on one change item.
  - `[low]` `reject` Intent alignment: no divergences beyond the untested branches already filed (reading A, B, C, D, E are all implemented; `Issues.Complete` has no production caller yet by design, decision (g)).
  - `[low]` `reject` Intent alignment: the tier 3 timeout rise is a footprint extension, listed in the spec (DW-121).
  - `[false]` `reject` Intent alignment: the 120 s case runs on an SQL-made issue, not on the process — the AC is the reconciler's 120 s rule (step 6), which this story does not change.
  - `[false]` `reject` Verification-gap: the "Other findings" claim that spec edits sit beyond the diff — the spec and the orchestrator's log line are not code under review.

## Design Notes

**Owner ruling U-103 (2026-12-06, under delegation; answer_ref 2026-12-06T12:27:12Z#310) resolves the plan's intent gap.** AD-8 is amended (spine, `[AMENDED 2026-12-06, Story 10.3, owner ruling U-103 under delegation]`): its second exception is now "the analysis process saving its own analysis record for the run, with its options (`SC.Core.Data.Internal.IssueAnalysis` and its `ActionScenario` records), and reporting the workflow action's result (`SC.Core.Util.IssueUtil.WorkflowActionStatus`), each through `OcuDocket.Product.Analysis`". The amendment carries three binding conditions, from a verified product defect (public tracker issue #24, filed 2026-12-06):

1. Between the decision's arrival and the `WorkflowActionStatus` call, the analysis process must not open `SC.Data.Issue` (`%OpenId`, `uidIndexOpen` or similar) and must not call `context.getImpactedObject()`. Doing so makes the call return ERROR #5001 and leaves the issue in 'workflow action triggered'. Read what the action needs before the workflow call (kept in the process or its context) or with SQL.
2. The returned `%Status` is checked, never discarded; a failure is written to the engine log and shown, not swallowed.
3. A test on a running instance (a `ci/stack.sh` stack, Rule 21) shows the issue ends `closed` after a decision through `completeissueworkflow`, and the static check (like the loader's in `ci/static-checks.sh`) passes only when `src/OcuDocket/Product/Analysis.cls` is the one class that names `IssueUtil` and it calls only `WorkflowActionStatus`; the check also flags an issue open or a `getImpactedObject` call in the post-decision path.

These are also acceptance criteria in Story 10.3's block in `epics.md` (marker `[AMENDED 2026-12-06, Story 10.3, owner ruling U-103]`).

**Governing ADs:**
- AD-8 (amended): documented calls; the two exceptions.
- AD-9: the order of a decision: Approve only through the change item, report after "workflow action triggered", never load the issue, stop on a re-run.
- AD-6: the KPI raises every issue.
- AD-7: reconciler; `listedAt` once; 120 s.
- AD-19: a job has no task.
- AD-27: the one writer and the states.
- AD-1: only `OcuDocket.Product` calls the product.
- AD-2: a command is one `Command` subclass, an item is one declaration.
- AD-10: one change item.
- AD-15: product text from the renderer, cut 128/64/512.
- AD-28: an option's fixed product number.

**Contention (re-checked):**
- No AC needs a contended edit. The reconcile already lists on `workflow`, fails at 120 s and leaves settled records alone.
- `Changes.Handle` maps the new `Approve`.
- `Approve` and `WorkflowItem` are new files.

**Post-decision data flow (condition 1, structural):**
- `OnRequest` reads the issue and the record by SQL and keeps `IssueUid`, `CandidateUid`, `ObjectName` and `Options` in process properties. Its one object open is the product's analysis record, before the task is sent.
- `OnResponse` and `Report` read only those properties and `Issues.StatusOf` (SQL).
- Static check (4) pins that `%OpenId` stays inside `OnRequest`.

**Decided in-stage:**
- (a) `Approve.Run` settles through a new `CandidateWriter.RecordSettled`. Without it, the closed issue makes step 6 fail the record with `product` (`Issues.Spent`). No log entry, chosen option or recompute: Story 10.5 replaces `Run`.
- (b) Refusal codes: unknown uid `not-found`, everything else `not-open`.
- (c) A not-applied outcome reports an error status, so the issue reads "workflow action error". Story 10.5 fails the candidate with `action`. Until then step 6 fails it with `product`.
- (d) `TriggeredWithin = 30` s as 300 polls of 0.1 s, with no clock read (`ci/clock.py`). The spike saw "triggered" by about 5 s. Past the bound there is no report, an error is logged and returned, and the issue is left for 10.7.
- (e) The workflow item is `Step "0"` and `Enabled 1`: it does no work until a task arrives, and a tier 3 class switches 2a on at run time after the install.
- (f) The test plug-ins are XData planted at run time (the RecomputeTest pattern), never committed under `python/ocudocket/`. `ci/steps.py` pairing applies to committed modules only. The fixture's declarations pair them at run time.
- (g) `Issues.Complete` is added here so tests drive the real call. Its only production caller will be 10.5's `Api/Decisions*`, which the pin already allows.
- (h) The process sends `Approve` with `SendRequestAsync` (not the Gate, which is for code outside the production).
- (i) Event log noise: `<EnsWf>ErrNoUsersFound` once per task is expected. The tier 3 "no error" check filters on the process's own item name.
- (j) Implement, `Report` writes one `$$$LOGINFO` line, "The issue <uid> read workflow action triggered after <n> polls of a tenth of a second, so its result is reported as success|failure." Without it the skipped-wait mutation (planned in `## Verification`) stays green: the product closes the issue also when the report comes before the status is "triggered" (measured: the issue closed in 0.5 s after the call returned either way). `DecisionFlowTest` (d) reads the entry and asserts at least one poll (measured 48 polls, about 4.8 s).
- (k) Implement, `IssueKpiFixture.ClearIssues` closes only an issue that is in `workflow` AND whose analysis holds a `workflowId` (`HoldsTask`). The issues `AddIssue`/`AddAnalysis` make by SQL have no task and no process behind them, so no `closeissue` is sent for them (the plan's "whose analysis waits" read literally would close those too).
- (l) Implement, `DecisionStopTest` (c) uses an issue made by SQL (`SqlIssue`) with an analysis `in progress` (never `created`, which the product's queue would start, and never `running custom bp`, which the product's minute task moves). The clock offset is the `CandidateReconcileTest.SetAge` form. Nothing waits for the product, so the test takes 0.3 s.
- (m) Implement, `DecisionFlowTest` (e) makes its bridge calls in a job of its own (the `BridgeTest.Worker` pattern): the test process loaded the Python package before the files were planted, so the bridge refuses it while they exist. The scan lists `jobs/zz-test-job/2a` before `kinds/zz-test-decision/2a` (group, then id), so detect finds the job first. The change item is not restarted: no process of the instance calls the bridge in the short window the files exist, and the digest matches again once they are removed.
- (n) Implement, `Approve.Run` refuses `not-open` when `RecordSettled` wrote nothing (the record left `open` between the read and the write), so the process never reports success for a record it did not settle.
- (o) Implement, `Attach` of `CandidateKpiFixture` compiles the job's catalog and its issue KPI declaration before `IssueKpiFixture.Attach` runs the declarations, `Detach` removes the job's KPI first, and `Reset` and `PurgeIssues` cover the job's KPI too, so every tier 3 class that loads the fixture also holds the job KPI `OcuZzTestJob`.
- (p) Implement, `WorkflowItem` is `Enabled 1` as planned: on a stack the production update starts it (`AnalysisTest`: "enabled and running"), and the install passes.
- (r) Implement, `Approve.Run` reads the record through `DataApi.Get` (the product's data API), not by SQL as the plan said: `python/tests/test_lots_source.py` pins the `%ExecDirectNoPriv` reads of the product code to a fixed list (owner condition U-56: a new read is a veto item), and a read in `Approve` made it red. The data API adds no read of the product's tables, answers 404 as the product client's not-found (which `Changes.Handle` turns into a refusal), and `RecordSettled` still checks the state by SQL in the writer's one helper (the helper is shared with `RecordFailed`, so the pinned count of `CandidateWriter` stays 3). If the owner prefers a SQL read there, it is a veto item to list in that test.
- (q) Implement, the tier 3 readiness wait is `ReadyUntil = 240` seconds and asserts no 120 s bound: a decision's analysis took 54 to 60 s here, and the first tier 3 run on a host with a load average of 300 to 500 failed `DecisionFlowTest` once (the method is not named in the tier output) while the same class passed three times on a quiet stack. A test waits for the product; the 120 s rule is the reconcile's and `DecisionStopTest` (c) pins it.
- (s) Review patch, `DecisionFlowTest.Logged` skips its text condition when the text is empty: an empty text matched no row, so the "no error" assertions of (b) and (d) were vacuous.

**Rule 2 (extend, don't copy):**
- `RecordTexts` is extended.
- `RecordSettled` shares `RecordFailed`'s helper.
- `Approve` follows `Reconcile`'s Command shape.
- `WorkflowItem` follows `QueueIssueAnalysisItem` (XData Settings).
- The fixture extends `CandidateKpiFixture`/`IssueKpiFixture`.
- The plant follows `RecomputeTest.Plant`/`BridgeTest.WriteFile`.
- The static check follows the loader check L190-196.

**Consumed-by:**
- 10.4: the test kind and job and their listed state, for the decision list.
- 10.5:
  - `Issues.Complete`, called by the Decisions area.
  - `Approve` (replaces `Run`: plan, executor, log, recompute; fails the candidate with `action`; how the press id reaches the command is 10.5's to decide, for example the `comment`).
  - `RecordSettled`.
  - The plug-ins' plans.
  - The tier 3 classes as the base for Approve timing.
- 10.6: the test job and its plan.
- 10.7: the whole loop, and a report left unrecorded.

**Consumes:**
- `Flow/Reconcile` (steps 3-6), `Flow/Changes.Handle`, `Shape.RecordTexts`, `CandidateWriter`, `Issues`, `Text.Renderer`, `CandidateKpiFixture`, and the `ReconcileTest` helpers. The tier 3 integration ACs run them against a real stack.

**Ledger inbox:** none owned (no `DW-n` to address or decline).

**Platform leads applied:**
- Analyses (and now scenarios) are deleted before or with the issue, after `closeissue` cleans a waiting one.
- KPI descriptions are ≤ 128, pinned.
- `kpiissues` runs as the reconcile's own account, unchanged.
- No `TIMESTAMP` DDL.
- A-11 rows are in the matrix.
- DW-121: tier 3 cases added, so the timeout is raised.

**Footprint:**
- In: `Flow/Approve`, `Flow/Shape`, `Flow/CandidateWriter`, `Product/**`, `Ops/WorkflowItem`, `Test/**`, `ci/` checks.
- Extension to report: `.github/workflows/ci.yml` (tier 3 timeout).
- Done, in addition: `ci/tests/package-files.test.sh` (its pin of the tier 3 timeout, in `ci/`).
- Not touched: the eight contended Flow classes.

## Verification

**Setup:**
- Every call exports `TMPDIR` as the session scratchpad.
- Destructive checks run only on the stack `s103`, never on slot B.
- Fresh tree: `idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-103; bash ci/release-tree.sh --ref "$t" "$D"`.
- Class call (C is the class): `printf '%s\n' 'Set ^UnitTestRoot="/tmp/ocd-unit"' 'Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")' 'Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","C","/nodelete")' Halt | bash ci/stack.sh session --name s103 SC > "$TMPDIR/C.log" 2>&1`.

**Commands:**
- (loop) `python3 -I ci/layers.py check && python3 -I ci/signature.py check && python3 -I ci/clock.py check && python3 -I ci/catalogs.py check && python3 -I ci/steps.py check && bash ci/static-checks.sh`. Expected: PASS, exit 0.
- (loop) `bash ci/tests/static-checks.test.sh > "$TMPDIR/sc.log" 2>&1; echo rc=$?` and `bash ci/tests/issue-calls.test.sh`. Expected: rc 0; every mutant red.
- (loop) Slot B, compile only:
  - `iris_server_info` (`ocudocket-slot-b`): IRIS 2026.1, port 52861.
  - `iris_doc_load` and `iris_doc_compile` (namespace `SC`) of each new or changed class. Expected: each compiles clean.
- (loop) `bash ci/stack.sh up --name s103 --from "$D" > "$TMPDIR/s103.log" 2>&1; echo rc=$?`. Expected: rc=0.
- (loop) On `s103`, one class per call: `OcuDocket.Test.Flow.ApproveTest`, `OcuDocket.Test.Product.AnalysisTest`, `OcuDocket.Test.Flow.ShapeTest`, `OcuDocket.Test.Tier3.Flow.DecisionFlowTest`, `OcuDocket.Test.Tier3.Flow.DecisionStopTest`, `OcuDocket.Test.Tier3.Flow.CandidateReconcileTest`, `OcuDocket.Test.Tier3.Flow.ReconcileTest`, `OcuDocket.Test.Product.ProductionTest`. Expected: all pass; each count equals its `Test` methods; record each class's seconds.
- (loop) `bash ci/stack.sh down --name s103`. Expected: the stack is gone from `ci/stack.sh ls`.
- (once) `bash ci/tier.sh 3 --from "$D" > "$TMPDIR/tier3.log" 2>&1; echo rc=$?`. It may move to the background; wait for its completion. Expected: rc=0. Record the minutes for DW-121.
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?`. Expected: rc=0.
- (once) `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done`, then the same for `[n-z]*`. Expected: no RED line.

**Planned mutations (Rule 19).** Apply each to the class on `s103` (or to the static-check copy), see red, revert, and check `git status --short` is unchanged.

| Mutation | Red test |
| --- | --- |
| `OnResponse` opens the issue with `##class(SC.Data.Issue).uidIndexOpen(..IssueUid)` before `Report` | DecisionFlowTest (d) (the issue stays triggered), and static check (3) |
| `Report` skips the triggered wait | DecisionFlowTest (d) (closed later than the bound, or not closed) |
| `Do` instead of `Set sc =` for the report, or `Checked` returns OK on an error | static check (2); AnalysisTest |
| "Cancelled" falls through to the Approve | DecisionStopTest (a) |
| `recommended` set on every option | DecisionFlowTest (b) and ShapeTest |
| `RecordTexts` name not cut | ShapeTest (80 → 64) and DecisionFlowTest (b) |
| `Approve.Run` skips the listed check | ApproveTest |
| The test job's `issue.counted` made 129 characters | DecisionFlowTest (a) (description ≤ 128 pin) |
| The job's plug-in plan deletes the left-out row | DecisionFlowTest (e) |

**Mutations (Rule 19; each applied to the class on stack `s103` by a copy of the changed file, never to the working tree, which stays byte-identical):**

- mutation: `Checked` returns OK on an error (log line and `Quit sc` replaced by `Quit $$$OK`) -> `AnalysisTest` red (`TestACheckedErrorIsReturnedAndWrittenToTheEventLogOnce`: the error is not returned, no log entry); reverted.
- mutation: the post-decision path opens the issue with `uidIndexOpen` before `Report` (U-103 condition 1) -> `DecisionFlowTest` (d) red: the issue stays `workflow action triggered` ("ends closed within 30 seconds"); static check 5c red (mutant in `ci/tests/static-checks.test.sh`); reverted.
- mutation: `Report` skips the triggered wait (loop and check removed) -> `DecisionFlowTest` (d) red on the polls assertion only after (j) (the issue still closed); reverted.
- mutation: "Cancelled" no longer stops the process (the test replaced by `If 0`) -> `DecisionStopTest` (a) red (no "was run again" entry from the first process); reverted. The Approve count stays 0 under this mutation, because "Cancelled" is then an unknown number and reports an error; the log entry is what pins the stop.
- mutation: `recommended` true on every option (`RecordTexts`) -> `ShapeTest` red (exactly one recommended; the recommended option is the cancel option); reverted. `DecisionFlowTest` (b) was not run under it.
- mutation: `RecordTexts` name not cut (`Render` in place of `RenderForRecord(..., 64)`) -> `ShapeTest` red (80 characters, no ellipsis); reverted. `DecisionFlowTest` (b) was not run under it.
- mutation: `Approve.Run` without the listed check -> `ApproveTest` red (`TestADecisionThatIsNotListedIsRefusedWithNotOpen`, five assertions); reverted.
- mutation: the test job's `issue.counted` made 144 characters -> `DecisionFlowTest` (a) red (the catalog text has more than 128 characters, and the product's definition ends in the ellipsis); reverted.
- mutation: the job plug-in's plan also deletes `zz-test-lot-left` -> `DecisionFlowTest` (e) red (the job's plan, and the left-out row alone); reverted.
- mutation (AC 1): the analysis of the test job's issue fails in `OnRequest` (a thrown error for the kind `zz-test-job`) -> `DecisionFlowTest` (a) red ("the job's analysis ends", 240 s); reverted.
- mutation (AC 2): `recommended` is 0 on every option in `OnRequest` -> `DecisionFlowTest` (b) red (exactly one option recommended; the analysis's recommendation is its number); reverted.
- mutation (AC 3): a job's record is taken for a decision (`DecisionDetail` without the group test) -> `DecisionFlowTest` (c) red (the job's analysis ends `failed`, no root cause, not listed); reverted.
- mutation (AC 6): `Reconcile.ReadyWithin` 120 changed to 99999 on the stack's copy -> `DecisionStopTest` (c) red (125 s: changed 0, the record is not failed with `product`); reverted.
- mutation (AC 7): `Approved` reports success whatever the outcome (`If applied` removed) -> `DecisionStopTest` (b) red (the issue reads `closed`, not `workflow action error`; no refusal warning); reverted.
- mutation (patch): "Cancelled" no longer stops the process (`If 0`) -> `DecisionStopTest` (a) red three ways after the patch: no "was run again" entry, an error naming the issue (written about 30 s after the choice), a warning naming the decision; reverted.
- mutation (patch): an unknown option number reports nothing (`Quit $$$OK` for the report) -> `AnalysisTest` red (`TestAnOptionNumberTheDecisionDoesNotHaveSendsNoApproveAndEndsInAnError`); the report that returns OK when the issue never reads triggered -> `AnalysisTest` red (`TestAnIssueThatNeverReadsTriggeredGetsNoReportAndAnErrorIsReturned`); both reverted.
- mutation (patch): the line after the report call is `Do ..Checked(...)` then `Quit $$$OK`, or `Quit $$$OK` alone -> `ci/tests/static-checks.test.sh` red for each (two new mutants); reverted.
- mutation (`ApproveTest`): the group guard removed -> `TestAJobIsRefusedWithNotOpen` red (the job's record carries the option `cancel`, so only the group refuses it); the option guard removed (any id passes in a decision) -> `TestAnOptionThatTheDecisionDoesNotHaveIsRefusedWithNotOpen` red; the state guard and the writer's `written` check removed -> `TestASecondApproveIsRefused` and `TestASettledOrFailedDecisionIsRefusedWithNotOpen` red (each guard alone leaves them green: the state test and the writer's open-only write each refuse a second Approve); all reverted.
- (QA) No new test file. Changed: `src/OcuDocket/Test/Product/AnalysisProbe.cls` (a `FailSend` property and a `SendRequestAsync` override that refuses to send, test-only) and `src/OcuDocket/Test/Product/AnalysisTest.cls` (three methods, now 8; all pass on stack `q103`).
- mutation (QA, Approve send failure): `Decided` returns OK whether or not the send succeeded -> `AnalysisTest.TestAnApproveThatCannotBeSentIsWrittenAsAWarningAndEndsInAnError` red (no error, no warning); reverted.
- mutation (QA, unreadable options): the `Try`/`Catch` round the options' JSON read removed -> `TestOptionsThatCannotBeReadAreTakenForAnUnknownNumber` red (the process throws instead of returning an error); reverted.
- mutation (QA, no outcome): `Approved` takes a missing outcome as applied -> `TestAnAnswerThatIsNotAnOutcomeIsNotAppliedAndEndsInAnError` red (no "no outcome" warning); reverted. Each mutant was loaded on the stack from a copy; the working tree's `Analysis.cls` stayed byte-identical (`mutations_demonstrated=3`).
- (QA) Not added: a tier 3 case for `Complete(issue, 99)`. The product refuses it before the process resumes (measured by the implement stage), so the process's unknown-number branch is unreachable through the product and stays pinned by `AnalysisTest`; a tier 3 case would only pin the product's own refusal, at the cost of about a minute on every tier 3 run.
- Measured (patch): the product's call that takes a decision refuses an option number the decision does not have (`Complete(issue, 99)` answers a coded `internal` error and the issue stays in `workflow`), so the process's branch for an unknown number is pinned by `AnalysisTest` only. `DecisionStopTest` (a) now waits `TriggeredWithin + 5` seconds after the "stops" entry (about 35 s more; the class takes about 35 s longer than the 2.6 minutes measured above).

- mutation: each U-103 static check (a second class names the issue utility; another utility method; the report call with `Do`; an issue open or the impacted object's call; an object opened outside `OnRequest`; the task, operation, answer, engine and completion names elsewhere) -> `ci/tests/static-checks.test.sh` red for each (13 mutants and one green case); `ci/tests/issue-calls.test.sh` has two more (the completion call named elsewhere; `Issues).Complete(` called from the analysis).

**Measured (stack `s103`, a quiet host unless noted):**

- `ApproveTest` 8 methods, `AnalysisTest` 3, `ShapeTest` 22 (the changed one is `TestTheRecordTextsAreCutToWhatTheProductKeeps`), all passed; `ProductionTest`, `CandidateReconcileTest` and `ReconcileTest` passed unchanged.
- `DecisionFlowTest` (5 methods): 3 min 30 s to 3 min 46 s wall clock (3.8 min taken); `decision_ready_seconds=59` to 60, `job_ready_seconds=54`, `decision_close_seconds=.5` after the call returned (the call itself takes about 5 s; the report waited 48 polls, 4.8 s). `DecisionStopTest` (3 methods): 2 min 34 s (2.6 min taken).
- DW-121: the two new classes take 3.8 + 2.6 = 6.4 minutes; twice that is 12.8, rounded up to 13, so the `tier3` job's `timeout-minutes` goes from 29 to 42 (`.github/workflows/ci.yml`, a footprint extension; `ci/tests/package-files.test.sh` pins it).
- `ci/tier.sh 3 --from "$D"` (full tier: 7 classes, 37 methods, 1 script), rerun on a quiet host after the load below: rc=0, `tier_seconds=923` (15.4 min; the stack came up in 55 s). The 29-minute limit held 9.3 min before this story, and the two new classes add 6.4 (3.8 + 2.6), which is 15.7 min: the same figure. DW-121: `timeout-minutes` of `tier3` is now 42 (29 + 13).
- `ci/tier.sh 2 --from "$D"`: rc=0, 66 classes, 571 methods, 11 scripts, `tier_seconds=447`.
- The first tier 3 run was on a host whose load average was 300 to 500 (other lanes' stacks): the stack took 3138 s to come up, the tier took 4494 s, `DecisionFlowTest` failed once (the tier output does not name the method; see (q)) and `ci/tier3/listed-install.test.sh` failed because the machine held 4 `ocd-*` projects (the cap). On a quiet stack the class passed four times, in the tier's order too. The first tier 2 and the first run of `ci/tests/python-unit.test.sh` found the `Approve` SQL read (see (r)); both pass now.
- `ci/tests/static-checks.test.sh`, `ci/tests/issue-calls.test.sh`, `ci/tests/package-files.test.sh` and every other `ci/tests/*.test.sh` (a-m and n-z): no RED line. `ci/layers.py`, `ci/signature.py`, `ci/clock.py`, `ci/catalogs.py`, `ci/steps.py` and `ci/static-checks.sh` pass (38 PASS lines, no FAIL).

**Code review cr-1 (2026-12-06; stack `cr103`, started and torn down by the review; the working tree stayed byte-identical through every mutation, each loaded on the stack from a scratch copy):**

- Measured before patching: on slot B and on `cr103`, `Logged(mark, type, item)` with an empty text counted 0 where 3 entries matched (`""` binds as SQL NULL), so decision (s) had not taken effect.
- mutation (cr-1, `Logged`): `Report` writes `$$$LOGERROR` on the success path -> `DecisionFlowTest` (d) red ("the analysis process wrote no error") with the patched helper, and green with the old one (the vacuity); reverted.
- mutation (cr-1, report result): `Decided`'s unknown-number branch reports success (`Report(1, text)`) -> `AnalysisTest` red (`TestAnOptionNumber...`, `TestOptionsThatCannotBeRead...`: "asked for a failure"); reverted.
- mutation (cr-1, sends): the unknown-number test `If optionId = ""` made `If 0` -> `AnalysisTest` red (`TestOptionsThatCannotBeRead...` "no Approve was sent"; `TestAnOptionNumber...` no warning, then an INVALID OREF); reverted. Its real sends saved two incomplete probe rows in `OcuDocket_Product.Analysis`, which turned the next `DecisionFlowTest` (d) "nothing waits" red until they were deleted on the stack; unmutated, no probe sends for real.
- mutation (cr-1, `PlainText`): only an `ERROR #` prefix stripped -> `AnalysisTest.TestAnApproveThatCannotBeSent...` red (the warning keeps `ERROR <Ens>ErrGeneral:`); reverted.
- mutation (cr-1, static check 5c): the Checked-quit awk without the new `if (pending) print pending` misses a second report call placed just before the first (no line printed; the fixed awk prints it); the three new mutants in `ci/tests/static-checks.test.sh` (a second report call, the report called by name, an issue opened by its class in `Issues.cls`) are red.
- `AnalysisTest` 8/8, `ApproveTest` 8/8, `DecisionFlowTest` 5/5 (231 s; `decision_ready_seconds=59`, `job_ready_seconds=55`, `decision_close_seconds=.5`), `DecisionStopTest` 3/3 (173 s): all passed on `cr103`. The new Cancelled text was logged for each re-run and each close of a waiting issue; no error from `OcuDocket Analysis`.
- DW-121: the two classes now take 3.9 + 2.9 = 6.7 min; twice that is 13.5, rounded up to 14, so the `tier3` `timeout-minutes` is 43 (29 + 14); `ci/tests/package-files.test.sh` pins it (rc 0).
- `ci/install-tier.sh --changes` (34 PASS, the production holds 14 items, 7 of them OcuDocket's) and `--ipm clean` (34 PASS, seven OcuDocket items) passed on a release tree of the patched working tree, each removed with `--down`.
- `ci/static-checks.sh` (39 PASS), `ci/tests/static-checks.test.sh` (86 PASS, no FAIL; 83 before), `ci/tests/issue-calls.test.sh` (rc 0), `ci/tests/package-files.test.sh` (rc 0), `ci/layers.py`, `ci/signature.py`, `ci/clock.py`, `ci/catalogs.py`, `ci/steps.py`: pass. The full tier 2 and tier 3 were not rerun (the classes the patches touch were run one by one).

**Shared surfaces:**
- The production's item list (new `OcuDocket Workflow`): `ProductionTest`, install-tier STEP lines, and the item counts of `ci/install-tier/changes.sh` (14 items, 7 OcuDocket's) and `ci/install-tier/ipm.sh` (7).
- `SC_Core_Data_Internal.ActionScenario`, `EnsLib_Workflow` tasks and incomplete `OcuDocket_Product.Analysis` processes: `ReconcileTest.Scenarios`/`Waiting`, `listed-install.test.sh` check 4.
- `Shape.RecordTexts`' result keys.
- `CandidateKpiFixture`/`IssueKpiFixture` teardown order.
- `OcuCandidate` `zz-test-` records.
- The sets of `ci/tests/*.test.sh` mutants.
- The tier 3 class list (`ci/tier.sh 3 --list`).

Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `OcuDocket.Product.Analysis` now has the decision half under U-103: options as `ActionScenario` rows (one recommended), one task to the new `OcuDocket Workflow` item, the choice applied only by a new minimal `OcuDocket.Flow.Approve` sent to `OcuDocket Changes`, a SQL wait for "workflow action triggered", and the report through `WorkflowActionStatus` with its status kept, logged with `$$$LOGERROR` and returned. No issue is opened and no `getImpactedObject` is called after the decision arrives (`%OpenId` only in `OnRequest`). The test-only decision kind, job and plug-ins extend `CandidateKpiFixture`.

**Files changed.**
- `src/OcuDocket/Product/Analysis.cls`: the decision half (`OnRequest`, `OnResponse`, `Decided`, `Approved`, `Report`, `Checked`).
- `src/OcuDocket/Flow/Approve.cls` (new), `Flow/CandidateWriter.cls` (`RecordSettled`), `Flow/Shape.cls` (`RecordTexts` title and recommended), `Ops/WorkflowItem.cls` (new), `Product/Issues.cls` (`Triggered`, `Complete`).
- Tests: `Test/Flow/ApproveTest`, `Test/Product/AnalysisTest`, `Test/Product/AnalysisProbe`, `Test/Tier3/Flow/DecisionFlowTest`, `DecisionStopTest`, `ShapeTest`, `CandidateKpiFixture`, `IssueKpiFixture`.
- `ci/static-checks.sh` (check 5c and the `Checked` pin), `ci/tests/static-checks.test.sh`, `ci/tests/issue-calls.test.sh`, `ci/tests/package-files.test.sh`.
- `.github/workflows/ci.yml` (footprint extension): tier 3 `timeout-minutes` 29 to 42.

**Review.** 36 findings: high 0, medium 4, low 27, false 5. Patched: 4 medium (untested unknown-option and not-triggered branches, the `Checked` quit pin, the `DecisionStopTest` (a) stop pin, the `ApproveTest` job guard) and 2 low (the header, the mutation lines). Deferred: none. Rejected: 28 rows, each with its reason in the Review Triage Log. One further fix found while patching: `DecisionFlowTest.Logged` with an empty text matched no row, so its "no error" assertions were vacuous; an empty text now matches every entry (decision s).

**Follow-up review recommended: true** (first pass, 4 medium patched). Unverified risk: the patches changed test seams (`Decided`, `Approved` public, `AnalysisProbe`) and made the "no error" assertions real; the full tier 3 and tier 2 runs after the last patch are green, but the unknown-option branch and the Approve send failure are pinned only by unit tests (the product refuses an unknown number with a coded error before the process resumes).

**Verification (after the last patch).** (loop) layers, signature, clock, catalogs, steps and `ci/static-checks.sh`: pass. `ci/tests/static-checks.test.sh`, `issue-calls.test.sh`: rc 0. `ci/tier.sh 3`: rc 0, 7 classes, 37 methods, 1 script, 907 s (15.1 min; the timeout 42 keeps its headroom, the 35 s the stop-test patch added is inside it). `ci/tier.sh 2`: rc 0, 66 classes, 573 methods, 11 scripts. Every `ci/tests/*.test.sh`: no RED. Stacks started by this story were torn down.

**Residual risks.** The Approve is a stopgap (Story 10.5 replaces `Run`). An unrecorded report stays in "workflow action triggered" until Story 10.7. The orchestrator's own line in `_bmad-output/implementation-artifacts/cycle-log-epic-10.md` was uncommitted before this run and is left for it.
