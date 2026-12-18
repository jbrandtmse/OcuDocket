---
title: 'Close the unfinished-analysis and reconcile flakes in tier 2'
type: 'bugfix'
created: '2026-12-13'
status: 'done'
baseline_revision: '7dea4e1cad291fec426ca3fac93fc2c4a8fb70fd'
baseline_commit: '7dea4e1cad291fec426ca3fac93fc2c4a8fb70fd'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Two tier 2 waits rest on the product's minute task (`SC.Tasks.MasterTask`) running on time, and fail when it does not. `AnalysisRestartTest`'s 120 polls cover two of its runs, one to start the analysis and one to stamp it `workflow` (DW-600). `ConfirmTest.Rest`'s 60 reconciles cover the one run that stamps the job analyses `completed` (DW-599). Separately, the per-test teardown of `ShippingRuleCase` deletes an issue whose analysis has started but does not wait yet, which leaves that analysis waiting for good. This is one of the windows Story 25.3 did not cover.

**Approach:** Drive the product's own steps on demand, as Story 25.3's `DecisionPlanCase` does: list on the reconciler's own condition, and run `ProductTasks.CheckAnalysis` between checks. Then no wait depends on the minute task. End every running analysis in `ShippingRuleCase`'s teardown before its clean-up. Prove each fix with a forced test that holds the minute task (new helper `Test.Product.MinuteTask`). Add the event log's errors and warnings to 33.6's `ApproveFlowTest.Timeline` (DW-690).

## Boundaries & Constraints

**Always:**
- Fix the cause. The waits keep their size: 60 reconciles in Rest, at most `DecisionPlanCase.#Checks` = 150 seconds in AnalysisRestartTest. Only what they wait on changes.
- Reuse the `DecisionPlanCase` helpers (`ListNow`, `AwaitUntil`, `EndAnalysis`, `Uncompleted`, `CheckStatus`) by calling their class methods.
- Take durations from `Core.Clock.Ticks()` (AD-3).
- Write constant SQL with `?` parameters (U-130).
- Every test that holds the minute task releases it in every path, and its class's `OnAfterOneTest` releases it if it is still held.
- STACK ONLY.

**Never:**
- Edit a held file: `DecisionPlanCase.cls`, `ApproveTest.cls`, `ProductTasks.cls`, `FigureGateTest.cls`, or anything in held-files.txt.
- Change product code (the causes are in the tests), `ci/tier.sh` (its per-class check stays as it is) or the pool size of "Run Issue Analysis".
- Re-fix DW-597.
- Duplicate Epic 32's DW-632 work (`Issues.EndLeft`, the `Recover` step).
- Raise a settle or a poll count.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| DW-600 forced | Minute task held. AnalysisRestartTest's scenario runs. | The analysis waits for its choice within seconds, and the restart passes. Before the fix: the "waits for its choice" assert is red (measured). | The minute task is released in every path. |
| DW-599 forced | Minute task held. The job KPI's issues are cleared, then `Rest()` runs. | Rest answers OK and `Waiting()` is 0. Before the fix: "N records ... after 60 reconciles" (measured). | Released in every path. |
| Rest gives up | A row still waits after 60 reconciles. | The error names each waiting row: uid, issueUid, issue status, latest analysis status (at most 10). | The status is returned. The class does not run. |
| Window forced | Minute task held. The record of a ShippingRuleCase decision is unlisted, its analysis runs but does not wait yet. The test's teardown runs. | No uncompleted analysis of that issue is left. Before the fix: 1 is left for good (measured). | An end that reaches its cap is an error status naming the issue. |
| Timeline events | An error and a warning of `OcuDocket Analysis` / `OcuDocket Changes` fall inside [zero-40 s, end]. | One `RES event` line each, oldest first. Info entries, other items and times outside the window give none. | A failed read gives `RES error event log <text>`. |

</intent-contract>

## Code Map

- `src/OcuDocket/Test/Ops/AnalysisRestartTest.cls` -- DW-600. The wait loop (`:30-37`) polls KPI-wide `Waits` / `Analyzing` and the instance-wide `Uncompleted` (`:52-74`), and runs no status check. `Raise` lists the record via `ListsCase.ListNow` (`ListsCase.cls:200`), so the reconcile starts no analysis and the minute task must start it.
- `src/OcuDocket/Test/Flow/DecisionPlanCase.cls` (HELD; call only) -- `ListNow` (`:115`, lists once `Issues.AnalysisReady`), `EndAnalysis(issue, reopen, .open, .reopened)` (`:136`), `AwaitUntil` (`:170`, Ticks-capped at `Checks` = 150), `Reached` (`:191`), `Uncompleted(issue)` (`:211`), `CheckStatus` (`:221`, which calls `ProductTasks.CheckAnalysis`). Epic 32 Story 32.1 rewrites `EndAnalysis`'s reopen branch to use `Issues.EndLeft`. A caller gets that change for free.
- `src/OcuDocket/Test/Flow/ConfirmTest.cls` -- DW-599: `Rest` (`:128-157`), `Waiting` (`:161`), `Clean` (`:205`, which does not delete the job KPI's issues), `OnAfterOneTest` (`:197`).
- `src/OcuDocket/Test/Api/ShippingRuleCase.cls` -- the shared base of 12 classes, which has no `OnAfterOneTest`, so `ListsCase.OnAfterOneTest` → `Clean` → `IssueKpiFixture.ClearIssues` runs. `ClearIssues` (`IssueKpiFixture.cls:491`) closes only an issue that waits with its task and deletes the rest. `ClearRaised` (`:187`) walks the candidate kinds (the `CandidateKpiDeclaration` subclasses outside `OcuDocket.Test.`); factor out that walk so the teardown reuses it.
- `src/OcuDocket/Test/Api/ShippingRuleTest.cls` -- gets the forced window test.
- `src/OcuDocket/Test/Product/ProductTasks.cls` (HELD; call only) -- `CheckAnalysis()`, the product's status check on demand.
- `src/OcuDocket/Test/Flow/MoveSuppliersListTest.cls` -- `IssueOf(uid)` (`:161`, the record's `issueUid`) and `Waits(issue)` (`:197`).
- `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls` -- `Timeline(uid)` (`:573`; window `zero-40` to `end`, UTC via `Seconds`/`Stamp`/`Since` `:509-527`, item names at `:591`) and `TaskRuns` (`:533`, which finds the `SC.Tasks.MasterTask` ID in `%SYS`).
- `ci/tier3/approve.test.sh` -- `timeline()` / `timeline_text()` (`:126-133`), check 2 (`:223-225`) and check 5 (`:280-285`) pass every timeline line through. The header lists the line kinds (`:31-36`, `:46-47`). No test pins this grammar.
- irislib (read-only): `Ens.Util.Log` (`Ens_Util.Log`: `ConfigName`, `Type` 2 = error / 3 = warning, `TimeLogged` UTC, `Text`, `SessionId`); `%SYS.TaskSuper` `Suspend(ID)` / `Resume(ID)` / `Suspended`.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Test/Product/MinuteTask.cls` (new) -- add `Id()`, `Hold() As %Status`, `Release() As %Status` and `Held() As %Boolean`.
  - `Id()` finds the task with `SELECT TOP 1 ID FROM %SYS.Task WHERE TaskClass = ?`.
  - `Hold` and `Release` call `%SYS.Task` `Suspend` / `Resume`. `Held` reads `Suspended` > 0.
  - Use `New $NAMESPACE`, switch to `%SYS`, and restore the namespace first in every `Catch`. No task found is an error.
  - STACK ONLY doc.
  - Rationale: this is the deterministic way to force both flakes. It goes in a new file because its sibling `ProductTasks` is held.
- `src/OcuDocket/Test/Ops/AnalysisRestartTest.cls` -- (DW-600)
  - Add a class method `ListNow(uid)` that calls `##class(OcuDocket.Test.Flow.DecisionPlanCase).ListNow(uid)`, so `Raise` lists the record only once its analysis is ready.
  - Move the scenario into one method that both tests run. It reads the decision's own issue (`MoveSuppliersListTest.IssueOf(..#KindUid)`) and waits with `DecisionPlanCase.AwaitUntil("settled", "", issue)`. Then it asserts:
    - "the analysis of the issue waits for its choice": `MoveSuppliersListTest.Waits(issue)` and the issue's latest analysis reads `workflow`;
    - `DecisionPlanCase.Uncompleted(issue) > 0`.
  - Log `wait_seconds=<Ticks>`.
  - Remove `WaitPolls` and the KPI-wide `Waits` / `Analyzing` / `Uncompleted`.
  - Add `TestTheAnalysisWaitsForItsChoiceWithTheProductsMinuteTaskHeld`: it holds the minute task, runs the scenario and releases the task. Add `OnAfterOneTest`: release if held, then `##super`.
  - Rationale: the wait then needs no run of the minute task. Scoping it to its own issue means another class's uncompleted analysis can neither satisfy it nor block it.
- `src/OcuDocket/Test/Flow/ConfirmTest.cls` -- (DW-599)
  - `Rest(Output reconciles)` runs `##class(OcuDocket.Test.Product.ProductTasks).CheckAnalysis()` after each reconcile that leaves rows waiting, before its `Hang 1`. The cap stays at 60 reconciles.
  - The give-up error appends up to 10 waiting rows from `"SELECT TOP 10 uid, issueUid FROM SC_Data.OcuCandidate WHERE " _ ##class(OcuDocket.Flow.Reconcile).#WaitingSql _ " ORDER BY uid"`. Each row shows `<uid> issue <issueUid> <Issues.StatusOf>/<IssueKpiFixture.LatestAnalysis status>`.
  - Add `TestRestListsTheWaitingRecordsWithTheProductsMinuteTaskHeld`. It holds the minute task, then calls `IssueKpiFixture.ClearIssues` on the planted job KPI's name: without this, the old open issues would list the new records at once. Then it calls `Rest()`, asserts OK and `Waiting() = 0`, logs `rest_seconds=<Ticks> reconciles=<n>` and releases the task.
  - In `OnAfterOneTest`, release the minute task if it is still held.
- `src/OcuDocket/Test/Api/ShippingRuleCase.cls` -- (the uncovered windows)
  - Add `OnAfterOneTest(testname)`. When `..Ready`, it first releases the minute task if it is held. Then, for every issue that the product holds (`Issues.Held`) of the KPIs of the candidate kinds, it calls `##class(OcuDocket.Test.Flow.DecisionPlanCase).EndAnalysis(issue, 1, .open, .reopened)`.
  - When `open > 0` or `reopened`, log `<class> <test>: ended <open> uncompleted analysis(es) of the issue <uid>`.
  - Then call `##super(testname)`. The status is the first error.
  - Get the KPI list from a helper factored out of `ClearRaised`'s walk, and have `ClearRaised` use it too.
  - Rationale: closing an issue whose analysis waits ends the process (E-46). An issue that is still being analyzed is driven to that state by `CheckStatus` first.
- `src/OcuDocket/Test/Api/ShippingRuleTest.cls` -- add `TestATestThatEndsWhileItsDecisionIsAnalyzedLeavesNoAnalysis`:
  - Hold the minute task.
  - Run `..Recompute()` without listing.
  - Send `Reconcile` commands (`IssueKpiFixture.SendCommand`) until `IssueOf(..#KindUid)` is set, at most 30.
  - Wait, at most 60 checks one second apart and with no status check, until `DecisionPlanCase.Uncompleted(issue) > 0` and the latest analysis does not read `workflow`.
  - Call `..OnAfterOneTest(...)`, then assert `DecisionPlanCase.Uncompleted(issue) = 0`.
  - Release the minute task.
- `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls` -- (DW-690)
  - Add `Events(start, end, zero, Output lines)`. It runs `SELECT TOP 100 ID, TimeLogged, ConfigName, Type, SessionId, Text FROM Ens_Util.Log WHERE ConfigName IN (?, ?) AND Type IN (2, 3) AND TimeLogged >= ? AND TimeLogged <= ? ORDER BY TimeLogged, ID` with the two item names and `..Stamp(start)` / `..Stamp(end)`.
  - Each row becomes `event <offset> <Analysis|Changes> <error|warning> <session> <text, CR/LF to spaces, first 200 characters>`.
  - `Timeline` writes them as `RES event ...` after its header lines and before the task runs.
  - `TaskRuns` takes its task ID from `MinuteTask.Id()`.
  - Add `TestEventsAreTheErrorsAndWarningsOfTheTwoItemsInsideTheWindow`. It saves five `Ens.Util.Log` rows with one marker text:
    - an Analysis error inside the window;
    - a Changes warning inside it;
    - an Analysis info entry inside it;
    - an error of another item inside it;
    - an Analysis error outside it.
  - The test asserts exactly the first two lines, in order, then deletes the five rows by ID.
- `ci/tier3/approve.test.sh` -- the header's line-kind list gains `event`. The loops do not change.

**Acceptance Criteria:**
- Given a stack capped at 0.6 CPU, when AnalysisRestartTest runs alone, then both methods pass and log `wait_seconds=`. The held-minute method's "waits for its choice" goes red when the fix is mutated out.
- Given a stack capped at 0.6 CPU, when ConfirmTest runs alone, then all 26 methods pass (25 planned; QA added one, lead correction 2026-12-13). The held-minute method goes red with the old Rest, and its error names the waiting `zz-test-job__*` rows.
- Given a stack capped at 0.6 CPU, when each of ShippingRuleTest, StopBuyingListTest and QuietStopBuyingTest runs alone, then each passes, and its uncompleted-analysis count after the class equals the count before it. The window test goes red when the teardown's end step is removed.
- Given the eight other ShippingRuleCase classes (the five plan tests and the three other list tests), when each runs alone on a fresh stack, then each passes with no new uncompleted analysis.
- Given a stack, when ApproveFlowTest's `Events` test runs, then it passes; it goes red when `Type IN (2, 3)` is removed. And when `ci/tier3/approve.test.sh` runs, its timelines carry `event` lines whenever the window holds such entries.
- Given the fix, when the lead runs five full tier 2 runs at 0.6 CPU (recipe under Verification), then none shows DW-599's text, DW-600's assert, or a `left N uncompleted analyses` line. `bash ci/tests/tier.test.sh` stays green, so the per-class check still catches a leaking class (DW-597's remainder).

### Review Findings

Code review 2026-12-13 (stage `cr`, tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 48 raw rows, 9 entries after grouping: high 0, medium 2, low 7. 7 patch, 2 defer, the rest rejected (appendix below).

- [x] [Review][Patch] medium: the teardown silently repairs the DW-632 signature. `EndRunning` calls `EndAnalysis(issue, 1)`, which reopens and ends an analysis whose issue the product closed under it, and only logs that, and tier 2 does not print the log. A product close that the list classes used to show as `left N uncompleted analyses` would now pass. The fix answers an error naming the issue and its record when the record is still undecided (open, confirmed, or failed with a cause other than `action`), as `DecisionPlanCase.EndRaised` does since 25.3 ("Reopen hid the DW-632 signature"; the Epic 25 ruling says that signature rules the proof). A withdrawn record (the reconciler's own close, about 5 s, E-46) and a settled record are no error, and the analysis is still ended. The new forced test is `ShippingRuleTest.TestTheTeardownReportsAnIssueClosedUnderItsWaitingAnalysis` (acceptance-auditor 2, blind-hunter 2c) [src/OcuDocket/Test/Api/ShippingRuleCase.cls:64]
- [x] [Review][Patch] medium: nothing asserts that Rest's give-up error names the waiting rows (AC 2's clause; the matrix row "Rest gives up"). Dropping `_ ..Giving()` from the error stays green. `$Length(text, "; ") <= 10` cannot fail, and `[ " issue "` passes for a row with no issue. The fix gives `Rest` an optional cap `polls` with a default of 60, so every caller keeps 60. The QA test forces the give-up with cap 1 while the minute task is held, asserts that the error names a `zz-test-job__` row in the full form (`open/`), and the assertion that cannot fail is dropped (verification-gap 1 and 2, blind-hunter 5, acceptance-auditor 8) [src/OcuDocket/Test/Flow/ConfirmTest.cls:140]
- [x] [Review][Patch] low: the Events test does not pin the window's start. No row is older than `zero - 40`, so dropping `TimeLogged >= ?` stays green, and the rows are saved in time order. The fix adds a sixth row 41 s before zero and saves the warning before the error (verification-gap 3, blind-hunter 8) [src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls:931]
- [x] [Review][Patch] low: `EndRunning` logs "ended N" even when `EndAnalysis` failed, where `EndRaised` writes "could not end" (blind-hunter 2a, acceptance-auditor 5) [src/OcuDocket/Test/Api/ShippingRuleCase.cls:81]
- [x] [Review][Patch] low: these docs no longer state the contract (Rule 14):
  - ShippingRuleCase's class doc, and the scope of `OnAfterOneTest` and `EndRunning`: every held issue of the candidate kinds, not only the running ones, and never the test kinds' KPIs.
  - ShippingRuleTest: "Seven more tests", and its STACK ONLY note.
  - AnalysisRestartTest's class doc, and `wait_seconds`, which is counted from before the raise.
  - ConfirmTest's STACK ONLY note, `Rest` (it names the waiting candidate records) and `Giving` (a failed read ends the list).
  - ApproveFlowTest's class doc on `Timeline`.

  Raised by blind-hunter 1, 3, 6 and 9, edge-case-hunter 18, 19 and 20, and acceptance-auditor 6 [several files]
- [x] [Review][Patch] low: `Giving` shows a missing analysis status as `open/`; it now shows `-` there (blind-hunter 6) [src/OcuDocket/Test/Flow/ConfirmTest.cls:177]
- [x] [Review][Patch] low: `Events` keeps a NUL in a log text. A NUL in a session's output makes `grep '^RES '` read the stream as binary and drop every RES line, so the NUL is now removed (edge-case-hunter 15) [src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls:554]
- [x] [Review][Defer] low: the tier 2 log does not show what the new teardown ended. The `ended N uncompleted analysis(es)` line has no `_seconds=`, and `ci/tier.sh` prints only LogMessages that do, so the five-run proof cannot tell "no window occurred" from "the teardown ended N" [ci/tier.sh:345] — deferred: the root cause of DW-636 (`ci/tier.sh`, Story 33.4), an occurrence appended (acceptance-auditor 3)
- [x] [Review][Defer] low: MoveSuppliersListTest, OrderShortPartsListTest and ShortTodayListTest still wait on the minute task in `AwaitTask` (40 polls 3 s apart, no status check): the DW-600 pattern, not observed so far [src/OcuDocket/Test/Flow/MoveSuppliersListTest.cls:205] — deferred: pre-existing and outside this story's DW entries, DW-695 `wontfix-accepted` with a `reopen_if` (edge-case-hunter 21)

Rejected:
- `[false]` `open = -1` is ignored (blind-hunter 2b, edge-case-hunter 1): on an unreadable table, EndAnalysis's "ended" wait never reads `Uncompleted = 0`, so it returns the cap error.
- `[low]` `Held` or a fetch raises inside EndRunning's loop (blind-hunter 2d, edge-case-hunter 2 and 3): this needs an unreadable issue table on a stack, and OnAfterOneTest's Catch returns the error.
- `[low]` AnalysisRestartTest's worst case is about 300 s, two 150-check waits in a row (blind-hunter 3, verification-gap other 1, acceptance-auditor 1): spec-bound (Tasks: list through `DecisionPlanCase.ListNow`, then `AwaitUntil("settled")`). Only a failing run waits that long; passing runs measured 3.4 to 6.7 s.
- `[false]` AnalysisRestartTest.OnAfterOneTest is redundant (blind-hunter 4): the spec's task asks for it, and it also releases when the class is not Ready.
- `[false]` the ConfirmTest tests delete job issues under a running analysis (blind-hunter 7, verification-gap hermeticity): a job's analysis saves its record and ends in OnRequest (`Analysis.cls`, the branch that sends no workflow task), so no analysis is left waiting.
- `[maybe-false]` a held issue whose analysis never settles costs 150 s per teardown (blind-hunter 1, edge-case-hunter 4): `AwaitUntil` runs the product's status check between checks, and 13 classes were green capped and uncapped. Low if true: the teardown goes red and names the issue, so it is never silent.
- `[false]` Settled on an empty status closes an issue whose analysis is about to start (edge-case-hunter 5): the clean-up right after it deletes the same issue in the same window, so the change opens no new window.
- `[false]` there could be more than one SC.Tasks.MasterTask (edge-case-hunter 6): a stack has one SC namespace, and TaskRuns already used the same query.
- `[low]` an unreadable task manager, a task suspended before the test, or a runner killed between Hold and Release (edge-case-hunter 7, 8 and 9): the classes are STACK ONLY, `ci/tier.sh` runs one session per class and kills none, and each fix would add guards.
- `[maybe-false]` a run of the minute task already in progress at Hold goes on (edge-case-hunter 10): `Suspend` leaves a running run alone, but the forced tests were green in every capped run and red with the fix removed. Low if true.
- `[low]` MinuteTaskTest has no guard against a development slot (edge-case-hunter 11): it holds and releases the task at once, and a guard adds a branch.
- `[false]` Giving's `TOP 10 ... ORDER BY uid` can leave out the job rows (edge-case-hunter 12): only the job's records wait in that test (the measured text named three `zz-test-job__` rows).
- `[low]` Events' `Type IN (2, 3)` leaves out alerts and asserts, and `TOP 100` keeps the oldest rows (edge-case-hunter 13 and 14): spec-bound, because the task fixes the statement.
- `[low]` `MinuteTask.Id` swallows a failed read, so TaskRuns no longer writes `RES error task history` and Switch says "no task" (edge-case-hunter 16, acceptance-auditor 9): this never happens on a stack, and an Output status would add surface.
- `[maybe-false]` without `Analyzing(kpi)`, another running analysis may slow the restart (edge-case-hunter 17): each class clears its decisions, and both methods are green.
- `[low]` no test covers Timeline's call of Events (verification-gap 4): it is four lines, a test would need a press and a captured device, and the Events filter is pinned.
- `[low]` no test forces EndRunning's cap error (verification-gap 5): a leak still turns `ci/tier.sh`'s per-class count red.
- `[false]` the AC 1 mutation overstates what it pins (verification-gap other 2): the recorded mutation names both changes, and the AC speaks of the fix as a whole.
- `[low]` the spec's counts are stale (acceptance-auditor 4): ConfirmTest has 26 Test methods, and tier 2 grows by 7 with this review's test, not by 3. This is a spec edit, for the lead.
- `[low]` the recipe's `RES failed` alternative never matches at the start of a line, because it sits inside the FAIL line, and up to 5 s run before the cap (acceptance-auditor 7). This is a spec edit, for the lead; the FAIL line and `still wait to be listed` still show a ConfirmTest or AnalysisRestartTest failure.

## Spec Change Log

- 2026-12-13, lead (after code review): AC 2's count 25 -> 26; tier 2 grows by 7 methods; the five-run recipe's failure grep matches `RES` lines inside a FAIL line.

## Review Triage Log

### 2026-12-13 - Review pass
- verdicts: 27 findings - high 0, medium 2, low 20, false 3, maybe-false 2 (the intent-alignment layer is descriptive and filed none: it read the diff as test-side, narrow, DW-690 as output only, which is the spec)
- findings:
  - Blind Hunter
    - `[low]` `[reject]` MinuteTask keeps no prior suspended state, no suite-level reset - STACK ONLY and nobody else suspends the task on a throwaway stack; each test releases in every path.
    - `[false]` `[reject]` The two AnalysisRestartTest methods are one scenario - the held one removes the minute task, the plain one keeps it, and the old passive wait was the defect.
    - `[low]` `[patch]` TestRestLists...Held can pass with nothing waiting - patched: it now asserts `reconciles > 1` and the held state (see the V1 and V4 rows).
    - `[low]` `[reject]` Rest discards CheckAnalysis's status - a wait ends on its condition, as DecisionPlanCase.CheckStatus does; adding a branch buys nothing.
    - `[low]` `[reject]` Events keeps the oldest 100 rows - the task fixes `TOP 100 ... ORDER BY TimeLogged, ID`; spec-bound.
    - `[low]` `[reject]` The Events test does not cover the cap, the cut, CR/LF or the failure line - the AC names the filtering; the others are 3-line passes.
    - `[low]` `[patch]` approve.test.sh comments still list three line kinds - patched: `RES event` added to the `timeline` and `timeline_text` comments; a separate `approve_event` prefix is not needed (rejected).
    - `[low]` `[reject]` The window test runs the teardown twice - the spec's own step ("Call ..OnAfterOneTest(...), then assert"); the second run finds nothing.
  - Edge Case Hunter
    - `[low]` `[reject]` Giving reads only SC_Data.OcuCandidate - the task fixes that table; a diagnostic of the error text only.
    - `[low]` `[reject]` Giving's Catch is outside the loop - diagnostic text only.
    - `[low]` `[reject]` Hold/Release forget a prior suspension - same as the first Blind Hunter row.
    - `[maybe-false]` `[reject]` Suspend with its default flag lets a run in progress finish - the three forced reds were measured with the minute task held, so the forcing works; at most one run, `low` if true.
    - `[low]` `[patch]` A failed Release in a teardown is ignored - patched: the three OnAfterOneTest hooks return its status.
    - `[low]` `[reject]` One throw in EndRunning skips the rest - Issues.Held and the SQL read do not throw; a failed end is a status.
    - `[medium]` `[patch]` The window test continues when Hold fails - patched with the V1 fix: each forced test asserts `Held()` after `Hold`.
    - `[low]` `[reject]` Events loses the newest rows beyond 100 - same as the Blind Hunter row.
    - `[false]` `[reject]` The event-log failure line is easy to miss - Events writes `error event log <text>`, Timeline writes it behind `RES `, as the spec's matrix says.
    - `[maybe-false]` `[reject]` AwaitUntil("settled") may return before the analysis reads workflow - it is DecisionPlanCase's own contract (Settled, then Waits when the analysis waits) and the assertion would fail loudly, never pass; `low` if true.
    - `[low]` `[reject]` ClearDecision is not called in the held test's Catch - the class teardown ends the analysis and clears the records.
    - `[false]` `[reject]` ShippingRuleCase.Analyzing is dead - ShippingRuleCase.ClearKind and ShippingRuleTest still call it.
  - Verification Gap
    - `[medium]` `[patch]` None of the forced tests asserts that the task is held - patched: `Held()` asserted after `Hold` in all three, and after `Release` in ConfirmTest's; mutation recorded below.
    - `[low]` `[patch]` The release safety nets of OnAfterOneTest are not pinned - patched for ShippingRuleCase (the window test asserts `Held()` is false after its teardown); the ConfirmTest and AnalysisRestartTest hooks sit behind per-test releases and stay as they are.
    - `[low]` `[reject]` Timeline's wiring of Events is unobserved - a Timeline test needs a whole press; the wiring is four lines, the tier 3 run passed through it.
    - `[low]` `[patch]` The held ConfirmTest test may find nothing waiting - patched: `reconciles > 1`, true for the measured runs (4 to 5).
    - `[low]` `[patch]` AnalysisRestart's held method is vacuous without the hold - covered by the Held assertion.
    - `[low]` `[patch]` ACs without a mutation line - recorded below: MinuteTask, and the other ShippingRuleCase classes under the teardown mutation already recorded.
    - `[low]` `[patch]` approve.test.sh comments - same as the Blind Hunter row.



## Design Notes

**Measurements.** All of these ran on throwaway stack `ocd-epic-33-m332`, the tree at a158525f, capped at NanoCpus 600000000, 2026-12-13 10:22 to 11:02 UTC. The stack has been torn down.

| Run | Result |
|---|---|
| AnalysisRestartTest alone (×2) | Passed in 131 s and 125 s. Timeline: issue raised 10:27:09; analysis created 10:28:00.5 by the minute task's run; workflow 10:29:00.2 by the next run. That is 111 s of the 120-poll wait. |
| Same, minute task held (forced) | **Red**, "the analysis of the issue waits for its choice". The issue stayed open with no analysis for 240 s. |
| ConfirmTest alone | 24/24. Job issues 10:45:06, running 10:45:09, `completed` only at the 10:46:00 run, so Rest needed about 55 s of its about 70 s (60 reconciles). |
| Same, minute task held (forced) | **Red** in OnBeforeAllTests: "5 records of the head objects still wait to be listed after 60 reconciles". The analyses stayed `running custom bp`. |
| Window: ShippingRuleTest's own setup and teardown driven in a session | The minute task started the analysis at 10:50:00.5, and its workflow task was sent (header s6). The teardown at 10:50:41.9 deleted the issue before the 10:51 stamp. **1 analysis was left uncompleted for good** (`shipping-rule__all`, row 67), still there after the class end. |
| AnalysisRestartTest with that leftover present | Passed. It is not a knock-on, and hosted run 49071062353 failed DW-600 with no leftover in the run. |
| Prototype fixes, minute task held (loaded into the stack only) | ConfirmTest with `CheckAnalysis` in Rest: 24/24, Rest about 7 s. AnalysisRestartTest with list-on-ready plus `CheckStatus`: passed, the analysis waited 1.5 s after it was raised. |

**Diagnosis.**
- DW-599 and DW-600 are slow, not stuck. They are not knock-ons: each reproduces with no earlier class by holding the minute task.
- Whether each passes depends on the phase of the minute task and on how long its runs take. On a loaded host a run that overruns a minute moves the next stamp out by a minute.
- The window leftover is caused by the test, not the product. So it is fixed in the leaking base class, which is the isolation the merge gate asks for.

**DW-600 classes (the 25.3 note).**
- ShippingRuleTest, StopBuyingListTest and QuietStopBuyingTest **can** leave an analysis. This is measured for the shared base. They are fixed in `ShippingRuleCase`, which covers all 12 subclasses.
- FailTest and WithdrawTest **cannot**: they use warnings only, and a warning's process ends in `OnRequest` (`Analysis.cls:98-100`).
- DecisionStopTest and CandidateReconcileTest **can** (inference from code: their teardown `Reset` → `ClearIssues` deletes an issue under a running analysis). They are tier 3 only, which runs on its own stack and counts no analyses. The ShippingRuleCase fix does not reach them, so they are recorded and not fixed.
- Trailer for the lead (DW-600): `by=33-2 note=windows:_tier2_ShippingRuleTest,StopBuyingListTest,QuietStopBuyingTest_can(measured)->ShippingRuleCase_teardown;_tier3_FailTest,WithdrawTest_cannot(warnings);_DecisionStopTest,CandidateReconcileTest_can(inference),tier3_only,recorded`.

**Governing ADs.**
- AD-7: the reconciler alone starts analyses in product code. The tests list on its condition; the `closeissue` and status-check calls are test-only, as in 25.3.
- AD-10, AD-22 (tiers), AD-3 (Ticks), AD-1 (Test.Product is where tests reach `SC`; `TaskRuns` already names `SC.Tasks.MasterTask` as data).
- AD-5 and the "Reconcile bounds" convention: unchanged, nothing is raised.

**Reuse and Rule 2.**
- Extended or reused by call: `DecisionPlanCase` (`ListNow`, `AwaitUntil`, `EndAnalysis`, `Uncompleted`), `ProductTasks.CheckAnalysis`, `MoveSuppliersListTest.IssueOf` / `Waits`, `IssueKpiFixture.ClearIssues` / `SendCommand`, and the `ClearRaised` kind walk (factored out).
- New sibling: `MinuteTask`, beside the held `ProductTasks`. `TaskRuns` now uses its `Id()`.
- Checked against U-214: the 25.3 pattern violates no AD.
- Base-to-subclass calls (ShippingRuleCase → DecisionPlanCase) are runtime class-method calls and need no edit to a held file. After Epic 32 merges, these helpers could move down into ShippingRuleCase. That is not this story.

**Decided in-stage.**
- (a) The cached `epic-33-context.md` was reused, as the stage prompt says. The planning files' newer mtimes come from merges.
- (b) The forced tests hold the minute task because it is deterministic. Timing the minute's phase is not.
- (c) Rest keeps its 60-reconcile count, and AnalysisRestartTest's cap becomes `Checks` = 150 s. That is the same order as its 120 polls of more than 1 s each, so neither wait grows.
- (d) The tier 3 decision classes are recorded, not fixed (above).
- (e) The DW-690 line kind is `event`, and it passes through the existing loops.

**Integration ACs.** No new service. `MinuteTask` is a test helper, and its consumers are this story's three forced tests and `TaskRuns`.
- Consumes: `DecisionPlanCase`, `ProductTasks`, `MoveSuppliersListTest`, `IssueKpiFixture`, `Ens.Util.Log`, `%SYS.Task`.
- Consumed-by: none outside this story.

**Ledger.** DW-599 and DW-600 are addressed above. DW-690's follow-up is addressed in the `ApproveFlowTest` task. DW-597 is resolved and not owned; `ci/tier.sh` is unchanged, and `tier.test.sh` is run.

**Footprint.** `src/OcuDocket/Test/**` and `ci/tier3/approve.test.sh` only. There is no footprint extension, and no held-file grant is needed.

## Verification

Shared surfaces:
- `ShippingRuleCase.OnAfterOneTest`, now inherited by ShippingRuleTest, the five plan tests, MoveSuppliersListTest, OrderShortPartsListTest, ShortTodayListTest, StopBuyingListTest, QuietStopBuyingTest and AnalysisRestartTest.
- `ConfirmTest.Rest`'s signature and error text.
- `ApproveFlowTest.Timeline`'s line kinds, read by `ci/tier3/approve.test.sh` checks 2 and 5. No test pins them.
- `TaskRuns`.
- The tier 2 method count (+3) and the tier 3 count (+1), which `ci/tier.sh` counts from source.

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Throwaway environment** (never a slot). One stack at a time.
- `SCR=<session scratchpad>; export TMPDIR=$SCR OCD_STACK_ROOT=$SCR`. First, `docker compose ls -a | grep ocd-epic-33` must print nothing.
- Start: `bash ci/stack.sh up --name e33v > $SCR/e33-v-up.log 2>&1`. Cap: `docker update --cpus 0.6 ocd-epic-33-e33v-iris-1`. Tear down: `bash ci/stack.sh down --name e33v`.
- Load changed classes with `bash ci/stack.sh reload --name e33v`, or copy each `.cls` into the container with `docker cp` and run `$System.OBJ.Load(<file>,"ck-d")`. Re-cap after a reload.
- Run one class: pipe `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Set ^UnitTestRoot = "/tmp/ocd-unit"` and `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete"[,"<method>"])` into `bash ci/stack.sh session --name e33v SC`. Read `passed$|failed$|LogMessage:`.
- Count before and after each class: `SELECT COUNT(*) FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0`.

**Commands** (one class per call, `timeout: 600000`):
- AnalysisRestartTest, capped (loop): 2/2. mutation: `ListNow` override removed and the `CheckStatus` wait reverted to the 120-poll loop → the held-minute method is red on "waits for its choice".
- ConfirmTest, capped (loop): 25/25. mutation: the `CheckAnalysis` line removed from `Rest` → the held-minute method is red with "still wait to be listed after 60 reconciles: zz-test-job__...".
- ShippingRuleTest, capped (loop): all pass, count before = after. mutation: the `EndAnalysis` loop removed from `ShippingRuleCase.OnAfterOneTest` → the window test is red (1 left). Restore the file with `git checkout`, then tear the stack down: the mutation leaves a stuck process.
- StopBuyingListTest and QuietStopBuyingTest, capped, one call each (loop): pass, before = after.
- ApproveFlowTest, method `TestEventsAreTheErrorsAndWarningsOfTheTwoItemsInsideTheWindow` alone, on the stack (loop): pass. mutation: drop `Type IN (2, 3)` → red, because the info line appears.
- `bash ci/tests/tier.test.sh`, `bash ci/static-checks.sh` and `python3 -I ci/clock.py check` (loop): pass.
- On a fresh uncapped stack, one call each (once): ShippingRulePlanTest, StopBuyingPlanTest, MoveSuppliersPlanTest, OrderShortPartsPlanTest, ShortTodayPlanTest, MoveSuppliersListTest, OrderShortPartsListTest and ShortTodayListTest. All green, before = after.
- On a fresh stack, the changed classes forward and then reversed (once): AnalysisRestartTest, ConfirmTest, ShippingRuleTest, StopBuyingListTest, QuietStopBuyingTest.
- `OCD_TIER_STACK=e33v OCD_TIER_URL=<url> OCD_TIER_ROOT=$PWD bash ci/tier3/approve.test.sh` (once): pass. Record whether any `event` line appeared.
- `bash ci/tests/python-unit.test.sh` (once), with its log grepped for `FAIL:` and `ERROR:`.
- Five full tier 2 runs at 0.6 CPU (once; the lead's, after the implement stage, one at a time, from this worktree; inference: about 1.5 to 2.5 h each). A run is longer than one foreground call: the harness moves it to the background, so wait for its completion notice before you start the next one. Save this as `$SCR/e33-tier2-06.sh` and run `bash $SCR/e33-tier2-06.sh <1..5>`. Each run must print `cap 600000000`, `PASS tier 2`, `leftover_fails=0`, no AnalysisRestartTest or ConfirmTest RES line, and the `RES timing` lines with `wait_seconds=` and `rest_seconds=`. Any other red is recorded by class and is not this story's.
  ```bash
  cd ~/git/contests/contest-50/OcuDocket/.worktrees/epic-33 || exit 1
  SCR=<scratchpad>; export TMPDIR=$SCR OCD_STACK_ROOT=$SCR; L=$SCR/e33-t2-06-$1.log
  bash ci/tier.sh 2 > "$L" 2>&1 & T=$!
  until grep -q '^PASS tier 2: the stack is up' "$L" || ! kill -0 $T 2>/dev/null; do sleep 5; done
  CT=$(docker ps --filter label=com.docker.compose.project=ocd-epic-33-tier2 --format '{{.Names}}')
  docker update --cpus 0.6 "$CT" >/dev/null; echo "cap $(docker inspect -f '{{.HostConfig.NanoCpus}}' "$CT")"
  wait $T; echo "rc=$?"; grep -E '^tier_seconds=|^(PASS|FAIL) tier 2:' "$L" | tail -n 2
  echo "leftover_fails=$(grep -c 'uncompleted analyses (' "$L")"
  grep -E '(RES (method|assert|failed)|^FAIL).*(AnalysisRestartTest|ConfirmTest)|still wait to be listed' "$L"
  grep -E '^RES timing .*(wait_seconds|rest_seconds)=' "$L"
  ```

**Implement-stage results** (throwaway stacks `e33v`, `e33w` and `e33x`, all torn down; `e33v` and `e33x` capped at NanoCpus 600000000, `e33w` uncapped; changed classes loaded with the tree as it stands, each mutation loaded into the stack only and the tree never touched):
- Forced tests, red before the fix and green after: the measured reds on the old test code are those in Design Notes (AnalysisRestartTest "waits for its choice", ConfirmTest "still wait to be listed after 60 reconciles", the window's one leftover analysis). On the new code each forced test is green with the minute task held: AnalysisRestartTest 2/2 (`wait_seconds=6.7` and `3.6`; again 6.7/3.4 and 3.5/3.6 on the second stack), ConfirmTest 25/25 (`rest_seconds=5.5 reconciles=4`, then `6.5 reconciles=5`, then `5.6 reconciles=4`), ShippingRuleTest all pass with the window test's teardown logging `ended 1 uncompleted analysis(es)`.
- mutation: AnalysisRestartTest, `ListNow` override replaced by `##super` and the `AwaitUntil` wait replaced by a 120-poll loop of `Waits` with no status check → both methods red on "the analysis of the issue waits for its choice" (the held one after `wait_seconds=122`, with the cleanup error "still being analyzed after 40 checks"); the class file reloaded from the tree, tree byte-identical (git status unchanged).
- mutation: ConfirmTest, the `CheckAnalysis` line removed from `Rest` → `TestRestListsTheWaitingRecordsWithTheProductsMinuteTaskHeld` red after `rest_seconds=69.8 reconciles=60`: "3 records of the head objects still wait to be listed after 60 reconciles: zz-test-job__all issue <uid> open/running custom bp; zz-test-job__zz-break1 ...; zz-test-job__zz-noamount1 ..."; reloaded from the tree, tree byte-identical.
- mutation: ShippingRuleCase, the `EndRunning` call removed from `OnAfterOneTest` → `TestATestThatEndsWhileItsDecisionIsAnalyzedLeavesNoAnalysis` red on "and no uncompleted analysis of the issue is left"; the uncompleted count after the run read 1 (before 0), the stuck process of the mutation went with the torn-down stack; tree byte-identical.
- mutation: ApproveFlowTest.Events, `Type IN (2, 3)` removed → `TestEventsAreTheErrorsAndWarningsOfTheTwoItemsInsideTheWindow` red on "two of the five entries are listed" (the info entry appears); reloaded from the tree, tree byte-identical.
- Capped runs, uncompleted count before = after = 0: AnalysisRestartTest, ConfirmTest (25/25), ShippingRuleTest, StopBuyingListTest, QuietStopBuyingTest. The five changed classes forward and then reversed on a fresh capped stack: all ten runs pass, before = after = 0.
- Uncapped fresh stack, one class per call, all green, before = after = 0: ShippingRulePlanTest, StopBuyingPlanTest, MoveSuppliersPlanTest, OrderShortPartsPlanTest, ShortTodayPlanTest, MoveSuppliersListTest, OrderShortPartsListTest, ShortTodayListTest. Several teardowns logged `ended 1 uncompleted analysis(es) of the issue ...` (the new step at work).
- `ci/tier3/approve.test.sh`: 18 PASS, `approve_fails=0`; no `event` line appeared (the windows held no error or warning of the two items); `approve_minute_task` lines appeared (TaskRuns through `MinuteTask.Id()`).
- `bash ci/tests/tier.test.sh` pass, `bash ci/static-checks.sh` pass, `python3 -I ci/clock.py check` pass, `bash ci/tests/python-unit.test.sh` pass (1744 tests, no `FAIL:` or `ERROR:`).
- Not run (the lead's): the five full tier 2 runs at 0.6 CPU.

**Review-pass patches and results** (throwaway stack `e33y`, capped at 600000000 NanoCpus, torn down; tree as patched):
- Patches: `Held()` asserted after `Hold` in the three forced tests (and `Held()` false after `Release` in ConfirmTest's); `reconciles > 1` in ConfirmTest's forced test; the window test asserts that its teardown released the task; the three OnAfterOneTest hooks (ShippingRuleCase, ConfirmTest, AnalysisRestartTest) return the status of `Release`; the `RES event` kind added to two comments of `ci/tier3/approve.test.sh`.
- Green after the patches, capped: ConfirmTest 27 asserted-method lines passed, 0 failed (`rest_seconds=5.5 reconciles=4`); AnalysisRestartTest 2/2 (`wait_seconds=3.5` and `3.6`); ShippingRuleTest all pass, the window test's teardown logging `ended 1 uncompleted analysis(es)` and its new assert on the released task passing. StopBuyingListTest, QuietStopBuyingTest and the plan and list classes were not run again: they share ShippingRuleCase.OnAfterOneTest, whose only change is the returned status (their green runs above stand).
- mutation: MinuteTask `Switch` made a no-op (neither `Suspend` nor `Resume` called, loaded into the stack only) → `TestRestListsTheWaitingRecordsWithTheProductsMinuteTaskHeld` red on "and the task manager reads it as suspended"; the class reloaded from the tree and the method green again, tree byte-identical.
- mutation (AC 4, the eight other ShippingRuleCase classes): their pinning is the teardown mutation above (`EndRunning` removed → the window test red) plus the before = after count of each class; they have no test of their own.

**QA stage results** (throwaway stack `e33q`, capped at NanoCpus 600000000, torn down; tree as it stands plus the two QA changes):
- Coverage check: every AC has a pinning test whose red was observed at the implement or review stage (the mutation lines above). Two gaps found and closed:
  - (QA) `src/OcuDocket/Test/Flow/ConfirmTest.cls`, `TestTheErrorOfRestNamesTheRecordsThatStillWait`: the I/O matrix row "Rest gives up" (the error names each waiting row, at most 10) had no test of `Giving`'s text. With the minute task held and the job KPI's issues cleared, one recompute writes the job records unlisted; the test asserts `Giving` names a `zz-test-job__` row in the `<uid> issue <issueUid> <status>` form and at most 10 rows, then that `Rest` lists them and `Giving` is empty. mutation: `Giving` made to return an empty string (loaded into the stack only) → that test red on "Giving names a waiting job record" and "shows the issue of each"; reloaded from the tree, the method green again (the whole class was green before the mutation).
  - (QA) `src/OcuDocket/Test/Product/MinuteTaskTest.cls` (new, tier 2 by name): `MinuteTask` was pinned only through the forced tests. It now has its own tests (Id found, namespace kept; hold read back as held, release as running, repeated hold and release are no error). mutation: `Switch` made a no-op (loaded into the stack only) → `TestAHoldIsReadBackAsHeldAndAReleaseAsNotHeld` red; reloaded from the tree, 2/2 green.
- The tier 2 method count grows by 3 (one in ConfirmTest, two in MinuteTaskTest) on top of the implement stage's +3 (lead, after review: +7 in all, with the review's ShippingRuleTest method).
- Re-run on the fresh capped stack, uncompleted count before = after = 0: StopBuyingListTest (3 methods passed) and QuietStopBuyingTest (3 methods passed), the two that share the changed `ShippingRuleCase.OnAfterOneTest` and were not re-run after the review patches. No `ended ... uncompleted analysis(es)` line was logged by either (nothing was left to end).
- Not run, per the stage prompt: the full tier 2 (the lead's five 0.6 CPU runs). `bash ci/tests/tier.test.sh` and `bash ci/static-checks.sh` pass after the QA changes.
- (QA) files created: `src/OcuDocket/Test/Product/MinuteTaskTest.cls`; changed: `src/OcuDocket/Test/Flow/ConfirmTest.cls`.

**Code-review stage results** (throwaway stack `e33c`, capped at NanoCpus 600000000, torn down; the tree as patched; each mutation loaded into the stack only, then the tree's file loaded back, tree byte-identical):
- Patches: `ShippingRuleCase.EndRunning` answers an error through `UndecidedClose` when it reopened an issue whose record is undecided (the DW-632 signature), and logs "could not end" on a failed end; `ConfirmTest.Rest` takes an optional cap `polls` (default 60), and `TestTheErrorOfRestNamesTheRecordsThatStillWait` forces the give-up with cap 1; `Giving` shows `-` for a missing analysis status; `ApproveFlowTest.Events` drops a NUL of a log text, and its test saves a sixth row 41 s before zero and the warning before the error; docs in ShippingRuleCase, ShippingRuleTest, AnalysisRestartTest, ConfirmTest and ApproveFlowTest. New test: `ShippingRuleTest.TestTheTeardownReportsAnIssueClosedUnderItsWaitingAnalysis` (tier 2 method count +1).
- Rule 2: `UndecidedClose` repeats the DW-632 rule of `DecisionPlanCase.EndRaised`. DecisionPlanCase is held by Epic 32, so it cannot be extended now. The rule here also reads the record by its issue, not by `KindUid`, and lets a withdrawn record pass. After Epic 32 merges, the two can share one helper.
- Decided in review: a reopened issue whose record is undecided is an error, and the analysis is still ended. This keeps isolation and keeps the DW-632 signature visible. It follows the 25.3 review patch and the Epic 25 ruling that the DW-632 signature rules the proof; the task's "log" line is kept.
- Green, capped, uncompleted count before = after = 0:
  - ConfirmTest: 26 of 26 (`rest_seconds=6.49 reconciles=5`). The give-up text read "3 records of the head objects still wait to be listed after 1 reconciles: zz-test-job__all issue <uid> open/created; zz-test-job__zz-break1 ...; zz-test-job__zz-noamount1 ...".
  - ShippingRuleTest: 12 of 12. The window test's teardown logged `ended 1`. The new test's teardown error read "The product closed the issue <uid> of the record shipping-rule__all under its waiting analysis, and no Approve had decided the record: its state is open, its cause none. The teardown ended the analysis."
  - AnalysisRestartTest: 2 of 2 (`wait_seconds=5.44`, `3.36`).
  - StopBuyingListTest: 3 of 3.
  - ApproveFlowTest: `TestEventsAreTheErrorsAndWarningsOfTheTwoItemsInsideTheWindow` alone passed.
- mutation: (AC 2's clause "its error names the waiting rows") `_ ..Giving()` removed from Rest's give-up error → `TestTheErrorOfRestNamesTheRecordsThatStillWait` red on "and names a waiting job record" and "with the issue the record holds, the issue's status and its analysis's"; reloaded from the tree, green.
- mutation: (the DW-632 signature in the teardown) the `UndecidedClose` call removed from `EndRunning` → `TestTheTeardownReportsAnIssueClosedUnderItsWaitingAnalysis` red on "the teardown answers an error" and "that names the issue" (the analysis was still ended, count 0); reloaded from the tree, green.
- mutation: (AC 5, the window's start) `TimeLogged >= ?` and its argument removed from `Events` → the Events test red on "two of the six entries are listed" (the entry 41 s before zero appears); and `ORDER BY TimeLogged, ID` removed → red on "the Analysis error with its session is first"; reloaded from the tree, green.
- `bash ci/tests/python-unit.test.sh` pass (1744 tests, no `FAIL:` or `ERROR:`), `bash ci/static-checks.sh` pass (45 PASS, no FAIL), `python3 -I ci/clock.py check` pass.

## Auto Run Result

Status: done
Blocking condition: none

**Change.** Tier 2's two waits no longer depend on the product's minute task: `AnalysisRestartTest` lists on the reconciler's own condition and waits on its own issue through `DecisionPlanCase.AwaitUntil` (the product's status check between checks); `ConfirmTest.Rest` runs `ProductTasks.CheckAnalysis` after each reconcile that leaves rows waiting, and its give-up error names the waiting rows. `ShippingRuleCase.OnAfterOneTest` ends every running analysis of the candidate kinds' issues before the clean-up, so no analysis is left waiting for good. The new helper `Test.Product.MinuteTask` holds and releases the minute task; three forced tests use it. DW-690: `ApproveFlowTest.Events` and `RES event` lines in `Timeline`.

**Files.**
- `src/OcuDocket/Test/Product/MinuteTask.cls` (new): Id, Hold, Release, Held.
- `src/OcuDocket/Test/Ops/AnalysisRestartTest.cls`: DW-600 fix, held-minute test, release hook.
- `src/OcuDocket/Test/Flow/ConfirmTest.cls`: DW-599 fix, `Giving`, held-minute test, release hook.
- `src/OcuDocket/Test/Api/ShippingRuleCase.cls`: `OnAfterOneTest`, `EndRunning`, `Declarations`.
- `src/OcuDocket/Test/Api/ShippingRuleTest.cls`: the window test.
- `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls`: `Events`, `Timeline` event lines, `TaskRuns` through `MinuteTask.Id()`, the Events test.
- `ci/tier3/approve.test.sh`: comments name the `event` line kind.

**Review.** 27 findings from three layers (the intent-alignment layer filed none): 7 patched (all low or the one medium root cause, the unasserted hold), 20 rejected with reasons in the Review Triage Log, none deferred. Follow-up review recommended: false (one medium group patched; no high).

**Verification.** See Verification: loop commands pass (tier.test.sh, static-checks.sh, clock check, python-unit 1744 tests at the implement stage), the forced tests green with the task held and each mutation red, the changed classes green forward and reversed on capped stacks.

**Residual risks.** The five full tier 2 runs at 0.6 CPU are the lead's. No `event` line appeared in the tier 3 run (no error or warning in its windows). `wait_seconds` in AnalysisRestartTest includes the wait for the analysis to be ready. DecisionStopTest and CandidateReconcileTest (tier 3 only) can still leave an analysis; recorded in Design Notes, not fixed. Footprint extensions: none.
