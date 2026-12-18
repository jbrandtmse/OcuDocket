---
title: 'Story 33.1: Take the wall-clock fragility out of the timed tests'
type: 'bugfix'
created: '2026-12-12'
status: 'done'
baseline_revision: 'fe016a3d42fea722e0a2fe3259b4122ef57c1be7'
baseline_commit: 'fe016a3d42fea722e0a2fe3259b4122ef57c1be7'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** Two tier 2 timed tests fail on hosted 2 vCPU runners and pass locally. DW-445: `ExecutorTest:Test172SetsAreAppliedAndPutBackEachWithinTheBudget` holds the failed run with its put-back to the 5 s that FR-10 gives the applied run (hosted 5.196, 5.149, 5.347 s). DW-580: `ApproveTest:TestAnApproveWhoseIssueHasLeftTheWorkflowSpendsLessThanOutsideWaitSecondsOutsideItsWait` holds an Approve's whole time outside its wait to `Action.OutsideWait` = 3 s (hosted 3.831, 3.835, 3.833 s). Measured at 0.4 CPU, the 3.8 s is real work (no sleep or poll), and the 2.8 s after the wait nearly fills the 3 s that the cut keeps before the press deadline. That is a real product fault on slow hardware: the worst-case press read its outcome with 0.33 s to spare.

**Approach:** Each test asserts the bound the product actually guarantees, measured with `Core.Clock.Ticks()`. The work it counts and the hosted data go in the doc comment. DW-445: the applied run keeps its FR-10 bound of 5 s. The failed run must make exactly the calls of its work model, and its budget is the applied run's budget per call times the calls it counted. DW-580 (product fix): `OutsideWait` goes to 4, so the cut keeps 3.8 s for the work after the wait. ApproveTest then checks the two terms of the deadline separately: the time after the wait against the room the cut keeps, and the whole time outside the wait against the room the deadline sum leaves. `ci/tier.sh` prints every `_seconds=` log line, so the hosted log shows the measured values.

## Boundaries & Constraints

**Always:** Durations come only from `OcuDocket.Core.Clock.Ticks()` (through `Press.Since`), never `$ZHorolog` directly (AD-3, `ci/clock.py`). Keep the method name `Test172SetsAreAppliedAndPutBackEachWithinTheBudget` and its two existing log lines byte-identical (`172 sets applied in <n.nnn> s` and `172 sets failing on the last row, 171 put back, in <n.nnn> s`), because Epic 18's `demo/executor-timing.sh` parses them and needs the method to pass. The applied run's bound stays `..#Seconds` = 5. New SQL is constant text with `?` parameters. Every doc comment states a contract and its basis, never history (Rule 14).

**Never:** Do not raise any bound without the basis written in the test. Do not change the PRD's or the spine's numbers (`Press.Deadline` 45, `Reconcile.Budget` 5, `Client.Timeout` 30, FR-10's 10 s). Do not edit any file in `held-files.txt` without a grant (see Design Notes). Do not edit Epic 18's demo-host check. Do not run tests on a dev slot.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Applied run (DW-445) | 172 sets through `OcuDocket.Flow.Executor` | Under 5 s. Logs the existing line and `executor_172_applied_seconds=` | Assert red |
| Failed run work (DW-445) | 172 sets through `ExecutorFixture`, with call 172 failed and `countReads` on | reads = 172, write calls = 343 (172 sets with the last one failed, then 171 put-backs) | Assert red names both counts |
| Failed run budget (DW-445) | As above | Under `Seconds * (reads + calls) / 344`, 7.500 s at the counted 173 reads and 343 calls. Logs `executor_172_putback_seconds=` and `executor_172_putback_budget_seconds=` | Assert red |
| After the wait (DW-580) | An Approve whose issue has left the workflow | The time from the end of `AwaitAction` to the press reading its outcome is under `OutsideWait - 0.2`. Logs `approve_after_wait_seconds=` | Assert red |
| Whole time outside the wait (DW-580) | Same run | `approve_outside_seconds` is under `Press.Deadline - Reconcile.Budget - Client.Timeout - 5`, which is 5 | Assert red |
| Hosted log | `ci/tier.sh 2` or `3` | One `RES timing <class>:<method> <text>` line for every LogMessage that contains `_seconds=`, whether the run passed or failed | No row: no line |

</intent-contract>

## Code Map

- `src/OcuDocket/Test/Flow/ExecutorTest.cls`: `Parameter Seconds` L22-23. `Test172SetsAreAppliedAndPutBackEachWithinTheBudget` L814-835 (the applied run L818-824, the failed run L825-834). `Calls()` L162. `ReadsOf` and the reads nodes are written by the fixture. `Build172` L783. `SetsOf` L805.
- `src/OcuDocket/Test/Flow/ExecutorFixture.cls`: `Call` L21-35 records every write call in `^OcuDocket.Test("executor","calls")` before it fails one. `Read` L49-56 records reads while `countReads` is set. `Reread` (row k's re-read after a failed call) is not counted.
- `src/OcuDocket/Flow/Executor.cls`: the check read per row, `WriteRow` L292, `PutBack` L433, `Reread` L145. Read only: the executor itself does not change.
- `src/OcuDocket/Flow/Action.cls`: `Parameter OutsideWait = 3` L29-35 (doc comment and value). `AwaitAction` L169-190 cuts its wait when `Press.TimeLeft(pressed, Deadline) <= OutsideWait` (whole seconds) and checks every 0.2 s (`Hang 0.2`).
- `src/OcuDocket/Flow/Press.cls`: `Await` L45-57 reads the record every 0.2 s until `TimeLeft < 1`. `Since` L101-104. `TimeLeft` L73-78.
- `src/OcuDocket/Test/Flow/ApproveTest.cls` (HELD by Epic 32): the XData `CommandSource` L56-117, the class `ZzApproveCommand`. The method under test is L517-540. Its sibling L483-515 uses `outside` in `seconds >= (deadline - outside - 1)` and in `approve_after_cut_seconds`, and keeps working with 4. `Clean` kills `^OcuDocket.Test`.
- `src/OcuDocket/Test/Flow/ReconcileRulesTest.cls` L129-145: the sum `budget + timeout + 5 + outside < deadline` (44 < 45 with 4), `within + outside < deadline` and `outside >= 3` all still hold. Only the doc comment's wording changes.
- `ci/tier.sh` L330-358: `unit.cos` (the `RES failed`, `method`, `assert` and `unit` queries). The verdict block prints `RES method|assert` only on failure.
- `ci/tests/tier.test.sh`: the fake-session tier 1 test of `ci/tier.sh`. Sibling pattern: its `RES method`/`RES assert` cases (header L15-16).
- Sibling pattern for an `AwaitAction` override in a test command's XData: `src/OcuDocket/Test/Flow/StopBuyingPlanTest.cls` L52-54.
- Consumer outside this tree: Epic 18's `demo/executor-timing.sh` (on its own branch) parses the two Executor log lines. It needs `^log 172 sets applied in \d+\.\d+ s$`, the put-back line and the method passing, and it applies its own 5 s to both runs on the demo host (DW-542).

## Tasks & Acceptance

**Execution:**
- [x] `src/OcuDocket/Test/Flow/ExecutorTest.cls`. Doc comments: `Seconds` becomes the bound of the applied run. Test172's comment gives the basis: FR-10's 10 s less about 5 s for `completeissueworkflow` is 5 s for the applied run, which makes 344 calls. The failed run is held to that budget per call times the calls it counted, `5 * 516 / 344` = 7.500 s (173 reads: the re-read of the failed row is counted, as built). Hosted runs 48648929024, 48693836998 and 48951703566 measured 5.196, 5.149 and 5.347 s, which is 10.0 to 10.4 ms per call against a budget of 14.5 ms. At 0.6 CPU it measured 4.02 to 4.30 s, and at 0.4 CPU 6.28 to 6.70 s. The demo host's 5 s for both runs belongs to `demo/executor-timing.sh`. In the method: set `countReads` before the failed run. After it, assert `reads = 172` and `calls = 343`. Then `budget = ..#Seconds * (reads + calls) / (2 * 172)`. Add one LogMessage, `executor_172_applied_seconds=<a> executor_172_putback_seconds=<p> executor_172_putback_budget_seconds=<b>`, and replace the put-back assert's bound with `budget` (its text names both values). The applied-run assert and both existing log lines stay unchanged. If the stack records other counts, put the measured counts and their explanation in this spec and keep the formula `(reads + calls) / 344`.
- [x] `src/OcuDocket/Flow/Action.cls`. `Parameter OutsideWait = 4`. Its doc comment states the contract: "The seconds `AwaitAction` keeps free before the press deadline for the work after the wait (the reload, the recompute, the KPI read, the fill, and the change item ending the record). The wait ends by the deadline less this, checked every 0.2 s, so that work has `OutsideWait - 0.2` s. `Reconcile.Budget + Client.Timeout + 5 + OutsideWait` stays under `Press.Deadline` (ReconcileRulesTest). ApproveTest measures both terms." Product code is in scope because the cause is the 3 s reserve (Design Notes, evidence).
- [x] `src/OcuDocket/Test/Flow/ReconcileRulesTest.cls`. Doc comment of the deadline-pin method (L129-133) only: OutsideWait is the reserve after the wait, and ApproveTest measures the whole time outside the wait against the room this sum leaves. No assertion changes.
- [x] `src/OcuDocket/Test/Flow/ApproveTest.cls`. ONLY under the held-file grant in Design Notes: apply exactly that diff. Without the grant, leave the file untouched and record "DW-580 test half waits for the grant" under `## Auto Run Result`.
- [x] `ci/tier.sh`. In `unit.cos`, after the `RES failed`/`method`/`assert` queries, add one constant query. It selects `tc.Name, tm.Name, ta.Description`, joining TestInstance, TestSuite, TestCase, TestMethod and `%UnitTest_Result.TestAssert ta ON ta.TestMethod = tm.ID`, `WHERE ti.InstanceIndex > ? AND ta.Action = 'LogMessage' AND ta.Description [ '_seconds=' ORDER BY ta.ID`. For each row, write `RES timing <class>:<method> <text cut at 300, CR/LF as spaces>`. In the shell, print `printf '%s\n' "$unit" | grep '^RES timing ' || true` before the verdict `if`, so the lines appear whether the run passed or failed. Extend the header comment (L22-27) by one sentence on the timing lines.
- [x] `ci/tests/tier.test.sh`. One case: a fake unit session that answers two `RES timing ...` lines and a passing `RES unit` makes `ci/tier.sh` print both lines and exit 0. In the existing failing case, the timing lines appear as well. Follow the fake's `FAKE_*` pattern.

**Acceptance Criteria:**
- Given a fresh stack of the changed tree capped at 0.6 CPU, when `ExecutorTest:Test172...` is run alone 5 times, then all 5 pass. Each run logs the two unchanged lines and the `executor_172_` line. The applied and put-back values are recorded in this spec next to the before values (DW-445).
- Given the same stack capped at 0.4 CPU, when Test172 is run 5 times, then the values are recorded (before: put-back 6.28 to 6.70 s, 3 of 3 red). The count asserts hold in every run, and the put-back stays under its counted budget.
- Given the grant and a fresh stack at 0.6 CPU and then at 0.4 CPU, when the ApproveTest outside-wait method is run 5 times at each cap, then all 10 pass and each logs `approve_outside_seconds=` and `approve_after_wait_seconds=`. Before, at 0.4: 3.632 to 3.901 s, 3 of 3 red (DW-580).
- Given the grant and a 0.4 CPU stack, when the sibling `TestAnApproveQueuedBehindTheSlowestReconcile...` is run 3 times, then each answers applied and logs its total. Before: 43.653 to 44.673 s of 45. After: the total is expected to be lower by about 1 s, because the cut comes at 41 (inference).
- Given ExecutorTest, ApproveTest (if granted) and ReconcileRulesTest, when each whole class runs alone on a fresh uncapped stack, then each is green (E16 B-1).
- Given the `RES timing` query of `ci/tier.sh` run in a session on the verification stack after those runs, when its output is read, then it holds one `RES timing` line for each `_seconds=` LogMessage of those runs (integration: `ci/tier.sh` reads the test's log rows and the run log shows the measured values).
- Given `bash ci/tests/tier.test.sh`, when it runs, then it passes, including the new timing case.

### Review Findings

Code review 1 (2026-12-13), full tier, four layers (blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor): 37 raw findings, 11 entries after grouping (0 high, 4 medium, 7 low), 10 rows rejected. Tags: severity, fix-risk, footprint.

- [x] [Review][Patch] (med; fix-risk low, records only; in-story) The capped-run values of AC1 to AC4 were not in the spec, and AC3 and AC4 had no evidence after the finalize truncation [## Verification] — measured in this review on a throwaway stack; values under Verification, "Code review".
- [x] [Review][Patch] (med; fix-risk low, comment only; in-story, contended file) `Action.cls`: the `AwaitAction` doc comment was changed outside the grant, which covers `OutsideWait` only [src/OcuDocket/Flow/Action.cls:163-165] — restored to the baseline text; the story's diff of the file is the `OutsideWait` hunk alone. Its wording is DW-677.
- [x] [Review][Patch] (med; fix-risk low; in-epic footprint, not held) The real `RES timing` query had no repeatable real-runtime test: AC6 rested on a one-off run and on a text check of the query's tail, which a renamed alias passes [ci/tier2/tier-failures.test.sh] — the probe class gains `TestLogs` (one `probe_seconds=1.250` LogMessage and one without `_seconds=`), the script asserts exactly one `RES timing` line for it, and the totals are `RES unit 1 1 4 4 2`. Footprint extension of this story.
- [x] [Review][Patch] (low; fix-risk low; in-story) The `ci/tier.sh` header said the timing lines follow the FAIL line; they come before the unit tests' PASS or FAIL line [ci/tier.sh:25-27].
- [x] [Review][Patch] (low; fix-risk low; in-story) ReconcileRulesTest (c) named the reserve "the time outside the wait" [src/OcuDocket/Test/Flow/ReconcileRulesTest.cls:146] — now "(c) the reserve after the wait is at least 4 s".
- [x] [Review][Patch] (low; Rule 19) AC4 had no `mutation:` line — demonstrated; the line is under Verification.
- [x] [Review][Defer] (med; fix-risk high; out-of-footprint) DW-676: `OutsideWait` 4 leaves the queued Approve's not-cut promise (tier 3 `ci/tier3/approve.test.sh` check 5, and ReconcileRulesTest (a)) about 0.15 s of worst-case margin, where 3 left 1.15 s [src/OcuDocket/Flow/Action.cls:34] — deferred: escalated (owner burndown). Measured not cut in 4 of 4 runs; the status leaves at a fixed 40.04 to 40.06 s after the press write, and the cut now fires from 40.0 s. The fix is a product call beyond ruling U-227 and the grant.
- [x] [Review][Defer] (low; fix-risk low; out-of-footprint) DW-677: test names and log text still call `OutsideWait` the time outside the wait [ApproveTest.cls outside-wait method name; Action.cls `AwaitAction` warning and doc comment; ReconcileRulesTest (a)] — deferred: wontfix-accepted; outside the grants.
- [x] [Review][Defer] (low; fix-risk low; in-story) DW-678: `RES timing` lines print out of run order, because `ORDER BY ta.ID` sorts composite child ids as text [ci/tier.sh:345] — deferred: by-design (Task 5 prescribes the clause; no reader depends on the order).
- [x] [Review][Defer] (low; fix-risk med; out-of-footprint) DW-679: the cut counts from PressedAt's whole second and the press deadline from Open's earlier second [src/OcuDocket/Flow/Press.cls:39-44] — deferred: wontfix-theoretical.
- [x] [Review][Defer] (low; fix-risk low; out-of-footprint, held) DW-680: ApproveTest reads `ticks` before the test's own decision read (`Stated`), so `approve_outside_seconds` includes it [ApproveTest.cls:538] — deferred: wontfix-accepted.
- [x] [Review][Defer] (low; fix-risk med; out-of-footprint, held) DW-681: nothing pins where the cut fires; the sibling passes uncapped with `OutsideWait` 1 [ApproveTest.cls:516] — deferred: wontfix-accepted; ReconcileRulesTest (c) pins the value.

Rejected:
- false: ReconcileRulesTest's floor changed against Task 3's "No assertion changes". The lead's stage prompt rules the `>= 4` floor this story's.
- false: AC1 passed only on a second series. Here, 5 of 5 were green at 0.6 CPU (put-back 3.901 to 4.432 s of 7.500). The first series' reds came with host contention, which also pushed the unchanged FR-10 applied bound to 5.5 s. The hosted tier 2 job runs alone on its own runner.
- false: a `Ticks()` reading compared across processes. `$ZHOROLOG` counts from the instance's start in every process, and the two readings form a duration (AD-3). It is the granted diff.
- false: the E-146 addendum deferral is not durable. The committed cycle log's `owner_decision` line and Design Notes hold it.
- false: a slow `IssueStatus` delays the cut. `Issues.StatusOf` is a local SQL read, not a product call.
- false: the timing case of `tier.test.sh` reads another case's leftovers. It reads the session logs of the run made in the same case, and it fails closed.
- low: the reverse-order whole-class runs are not recorded. The lead's fresh check runs forward and reverse before the push, and ReconcileRulesTest ran green again here.
- spec edit (rejected by rule): the Auto Run Result's pointers to lost sections; the 172 reads and 7.485 s of Task 1, the I/O matrix and the Code Map (173 and 7.500 s in the code, noted in the Spec Change Log); the "sums unchanged" line (sum (a) went from 43 to 44, see DW-676).

## Spec Change Log

- 2026-12-13, lead: the implement stage's finalize commit 01688e0a truncated this spec after the ApproveTest task line (Acceptance Criteria, Spec Change Log, Review Triage Log, Design Notes, Verification and Auto Run Result were cut, the Auto Run Result merged into the task line). Restored from f64260a0 (the planned text) plus the finalize's Auto Run Result; the implement stage's Review Triage Log rows (4 patched, 11 rejected) and its own Verification measurements are not recoverable from the file and are summarized in its Auto Run Result. The I/O matrix's 172 reads is 173 in the code (the re-read of the failed row is counted; budget 7.500 s).

- 2026-12-13, lead: orchestrator answer option (c): ApproveTest diff and Action.OutsideWait granted; the addendum E-146 sentence deferred to after Epics 18 and 32 merge; ReconcileRulesTest's pinned sum watched (Design Notes).

## Review Triage Log

(Implement stage, iteration 0: 4 patches applied, 0 deferred, 11 rejected; the row text was lost with the truncation, see Spec Change Log.)

## Design Notes

**ADs:** AD-3 (`Ticks()` for durations only, never an instant), AD-11 (one executor: the check read, the journal, the put-back in reverse; the work model the counts pin), AD-9/AD-10 and the spine Conventions rows "Step 2a calls and the press deadline" and "Reconcile bounds" (Deadline 45, the cut at the deadline less `OutsideWait`, `5 + 30 + 5 + OutsideWait < 45`, which holds at 44), and AD-22 (tier 2 tests the executor directly, on a `ci/stack.sh` stack). No AD changes. The spine's Rule text stays true.

**Measured before the change** (throwaway stack `ocd-epic-33-before` of HEAD 4be55558, taken down; every value is a separate run):
- Test172 uncapped: applied 1.747 s, put-back 2.372 s. At 0.6 CPU: applied 2.776, 2.686, 2.695, 2.946, 2.890 s; put-back 4.019, 4.069, 4.115, 4.297, 4.123 s, 5 of 5 green. At 0.4 CPU: applied 4.290, 4.289, 4.011 s; put-back 6.278, 6.421, 6.696 s, 3 of 3 red.
- Approve outside its wait: uncapped 1.863 s. At 0.6 CPU: 2.673, 2.651, 2.634, 2.426, 2.665 s, green. At 0.4 CPU: 3.829, 3.632, 3.901 s, 3 of 3 red. That matches hosted 3.83 s, so 0.4 CPU is this workload's hosted equivalent. For the executor, hosted lies between 0.6 and 0.4.
- Where the Approve's time goes. These come from timing probes compiled only into the throwaway stack; the repository was not changed. At 0.4 CPU: before the wait 1.09 to 1.19 s (KPI read 0.29, recheck with the plug-in 0.61 to 0.71, executor 0.10 to 0.17, log and settle 0.02 to 0.08). After the wait 2.78 to 2.85 s: the recompute 2.29 to 2.48 s (Python bridge 0.89 to 0.92 s, own cube builds 1.39 to 1.52 s), the KPI read 0.31 to 0.38 s, and the outcome read 0.05 to 0.18 s. At 0.6 CPU: before 0.72 s, after 1.70 to 1.89 s. The time is CPU-bound and repeats closely run to run, which is why the hosted value is so stable. No sleep or poll interval is in it beyond `Press.Await`'s 0.2 s.
- The worst-case press (the sibling test: slowest reconcile, issue never leaves the workflow) at 0.4 CPU read applied at 44.673, 43.653 and 44.299 s of its 45 s, which leaves 0.33 to 1.35 s. The cut fires at the first 0.2 s check after the 42nd whole second, so the work after the wait has at most 3 - 0.2 = 2.8 s. At 2.78 to 2.85 s it fits about half the time. **That is a product fault on slow hardware, and the product change fixes it:** with `OutsideWait` 4 the reserve is 3.8 s, a 0.95 s margin at 0.4 CPU.
- Executor per-call cost at 0.6 CPU: `DataApi.Get` 7.6 to 10.2 ms. A fresh `%Net.HttpRequest` costs 6.3 to 7.2 ms, and one request object reused across calls 6.9 ms, so there is no gain. `Credentials` costs 0.005 ms and `Port` 0.074 ms. The cost is on the server side, so the run-13 diagnosis's option 3 (keep-alive) is refuted, and the executor does not change. The applied run, the FR-10 path, met 5 s in all three hosted failures: only the put-back assert was red. At 0.4 CPU it reads 4.0 to 4.3 s. No FR-10 fault.

**Decided in-stage:**
- (a) The put-back budget is the applied run's per-call budget times the counted calls. Story 33.1's AC allows "its budget comes from measured hosted data with the basis in the test", and FR-10's 10 s binds an Approve that succeeds, not a failure. The PRD, its addendum and the NFRs state no 5 s target. The epics bullet "each under 5 s on the demo host" belongs to the demo host's own check (Epic 18), which this story does not change. If the lead reads that bullet as a CI target too, the put-back bound reverts to 5 s and DW-445 goes back as blocked with these data.
- (b) `OutsideWait` 3 to 4 is an implementation timeout (not a PRD or epics number). It keeps the spine's sum at 44 < 45.
- (c) The after-wait bound is `OutsideWait - 0.2`. The 0.2 is `AwaitAction`'s check interval. The status read added nothing measurable (0.000 s between log-settle and await-done in the probe).
- (d) The hosted proof is the generic `RES timing` line, which also prints the existing `_seconds=` lines of the other tests. Story 33.4 extends the same query for the teardown lines (DW-636).

**Grant GIVEN (orchestrator, 2026-12-13, option (c)):** apply exactly the ApproveTest diff below (the `AwaitAction` override in `XData CommandSource`, the last assert of the outside-wait method, and that method's doc comment), nothing else in that file. The `OutsideWait` constant in `src/OcuDocket/Flow/Action.cls` is granted too (Epic 32's `Flow/**` footprint; untouched there). **Watch:** Epic 32's Story 32.1 pins the reconcile budget sum in `ReconcileRulesTest` "unchanged": if 3 to 4 changes a sum that `ReconcileRulesTest` pins, update that test in this story (the later merge reconciles). Both files are footprint extensions.

**Needs held-file grant (granted above): src/OcuDocket/Test/Flow/ApproveTest.cls: CommandSource (XData) and TestAnApproveWhoseIssueHasLeftTheWorkflowSpendsLessThanOutsideWaitSecondsOutsideItsWait:**
```
 XData CommandSource: inside the class, after Method IssueStatus(...) { ... }
+    Method AwaitAction(issueUid As %String)
+    {
+        Do ##super(issueUid)
+        Set ^OcuDocket.Test("approve", "waitEnded") = ##class(OcuDocket.Core.Clock).Ticks()
+    }
 Method TestAnApproveWhoseIssueHasLeftTheWorkflow...: replace its last assertion
-    Do $$$AssertTrue(seconds < outside, "the Approve spent " _ $FNumber(seconds, "", 3) _ " s outside its wait, under OutsideWait " _ outside _ " s")
+    Do $$$AssertTrue($Data(^OcuDocket.Test("approve", "waitEnded")), "the command recorded the end of its wait")
+    Set after = seconds - (+$Get(^OcuDocket.Test("approve", "waitEnded"), ticks) - ticks)
+    Set room = $Parameter(press, "Deadline") - $Parameter("OcuDocket.Flow.Reconcile", "Budget") - $Parameter("OcuDocket.Product.Client", "Timeout") - 5
+    Do $$$LogMessage("approve_after_wait_seconds=" _ $FNumber(after, "", 3))
+    Do $$$AssertTrue(after < (outside - 0.2), "the work after the wait took " _ $FNumber(after, "", 3) _ " s, under the " _ (outside - 0.2) _ " s the cut keeps before the press deadline")
+    Do $$$AssertTrue(seconds < room, "the Approve spent " _ $FNumber(seconds, "", 3) _ " s outside its wait, under the " _ room _ " s the deadline sum leaves")
```
The method's doc comment (L517-519) gains the basis: hosted runs 48648929024, 48693836998 and 48951703566 measured 3.831, 3.835 and 3.833 s. At 0.4 CPU, before 1.09 to 1.19 s and after 2.78 to 2.85 s. The bounds are `OutsideWait - 0.2` = 3.8 and `45 - 5 - 30 - 5` = 5. The existing `approve_outside_seconds=` line stays. That is about 12 lines in one held file. Everything else in this story stands without it. Without the grant, the old assertion `seconds < 4` passes hosted by only 0.17 s, so DW-580 stays open until the grant or Epic 32's merge.

**Needs planning change (DEFERRED by the orchestrator: recorded here; applied to `addendum.md` after Epics 18 and 32 merge):** in the architecture addendum `E-146` (held by Epics 18 and 32), append: "Story 33.1: at 0.4 CPU, which is about a hosted 2 vCPU runner, the time outside the wait is 3.6 to 3.9 s (hosted 3.83 s), of which 2.78 to 2.85 s is after the wait. `Action.OutsideWait` is now 4, the reserve after the wait (3.8 s with the 0.2 s check), and the sum is 5 + 30 + 5 + 4 = 44 s." No spine edit: the Conventions row's Rule holds as worded.

**Shared surfaces and consumers:** `Consumed-by:` Story 33.4 (the `RES timing` query, extended for the DW-636 teardown lines); the lead's hosted run `ci-check/epic33-run-1` (reads the `RES timing` lines). `Consumes:` none new. Epic 18's `demo/executor-timing.sh` reads the Test172 method and its two log lines, which stay unchanged. The tests that read `Action.OutsideWait`: ReconcileRulesTest (holds at 4), ApproveTest's sibling (holds), and the plan tests whose command overrides `AwaitAction` (StopBuying, ShippingRule, MoveSuppliers, OrderShortParts, ShortToday). They do not read the value.

**Ledger inbox:** DW-445 is addressed by Tasks 1 and 5 and ACs 1, 2 and 6. DW-580 is addressed by Tasks 2 to 4 and ACs 3 and 4 (the test half waits for the grant). Footprint: `src/OcuDocket/Flow/Action.cls` is product code outside the test footprint, with the evidence above. Report it as a footprint extension.

## Verification

Shared surfaces: `Action.OutsideWait`, read by ReconcileRulesTest, ApproveTest and `AwaitAction`. The two Executor log lines and the method name, read by Epic 18's `demo/executor-timing.sh`. The `ci/tier.sh` run-log grammar (`RES timing`), pinned by `ci/tests/tier.test.sh` and read by `ci/tier2/tier-failures.test.sh` and the held `ci/tests/tier-checks.test.sh` (run it, do not edit it). Every test added or changed passes on a fresh environment, in either order.

Throwaway environment (never a slot): one stack at a time, `SCR=<session scratchpad>; export TMPDIR=$SCR OCD_STACK_ROOT=$SCR`. Run `docker compose ls -a | grep ocd-epic-33` first; it must be empty. `bash ci/stack.sh up --name e33v > $SCR/e33-v-up.log 2>&1`, and tear it down with `bash ci/stack.sh down --name e33v`. Cap with `docker update --cpus 0.6 ocd-epic-33-e33v-iris-1`, then `--cpus 0.4`. To run one method, pipe `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Set ^UnitTestRoot = "/tmp/ocd-unit"` and `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test", "<class>", "/nodelete", "<method>")` into `bash ci/stack.sh session --name e33v SC`, and grep `LogMessage:` and `passed$|failed$`. A whole class is the same without the method argument.

**Commands:**
- `bash ci/tests/tier.test.sh` (loop): expected pass, including the timing case. mutation: delete the `grep '^RES timing '` line in `ci/tier.sh`, and the timing case goes red.
- `bash ci/static-checks.sh` and `python3 -I ci/clock.py check` (loop): expected pass, with no new clock read outside `Core.Clock`.
- Test172 alone, 5 times at 0.6 CPU (loop), then 5 times at 0.4 CPU (once), one call per run: expected 5 of 5 green at 0.6 and every value recorded in this spec. mutation: add a second `..Read` per row in `Executor.WriteRow` (the pre-run-13 GET), and `reads = 172` goes red, whatever the runner's speed. mutation: `Hang 0.01` in `ExecutorFixture.Call`, and the put-back budget assert goes red.
- ApproveTest outside-wait method, 5 times at 0.6 CPU and 5 at 0.4 CPU (loop, after the grant): expected 10 of 10 green, with both values recorded. mutation: `Hang 2` after `AwaitAction` in `Approve.Run`, and the after-wait assert goes red. mutation: `Hang 3` before `AwaitAction`, and only the whole-outside assert goes red.
- ApproveTest sibling `...SlowestReconcile...`, 3 times at 0.4 CPU (once): applied, with the total recorded.
- On a fresh uncapped stack, each whole class alone, one call each, forward and then reversed (ExecutorTest, ReconcileRulesTest, ApproveTest if granted) (once): green.
- The `RES timing` query text from `ci/tier.sh`'s `unit.cos`, run in a session with `first` set to before the runs above (once): expected one line per `_seconds=` LogMessage of those runs.
- `bash ci/tests/tier-checks.test.sh` and `bash ci/tests/python-unit.test.sh` (once): pass.

### QA stage

QA stage (2026-12-12), one uncapped throwaway stack of HEAD 84841ec0 (`ocd-epic-33-e33q`, torn down). The 0.4 and 0.6 CPU series were not re-run. Each mutation was applied to the tree, loaded into the stack, run, reverted with `git checkout -- <file>`, and `git status --short` was identical to the pre-mutation state. The implement stage's Verification section was lost from this file by the finalize commit; this section records what the QA stage observed.

Baseline (uncapped, original tree): Test172 applied 1.773 s, put-back 2.556 s of 7.500 s (173 reads, 343 calls); Approve outside the wait 1.847 s, after the wait 1.159 s. Whole classes `ExecutorTest`, `ReconcileRulesTest` and `ApproveTest` each green, run alone.

- mutation: a second `..Read` per set row in `Executor.WriteRow` (345 reads) → `ExecutorTest:Test172...` red on the count assert ("made 345 reads and 343 write calls"); the budget assert stayed green (budget 10.000 s), so the count assert is the speed-independent pin and has its own observed red.
- mutation: `Hang 0.02` in `ExecutorFixture.Call` (the put-back phase only; the 0.01 in the implement stage bites only at 0.4 CPU, 6.245 s of 7.500 s green uncapped) → `ExecutorTest:Test172...` red on the put-back budget assert (9.829 s of 7.500 s), counts and applied-run assert green.
- mutation: `Hang 0.02` in `Executor.Call` → `ExecutorTest:Test172...` red on the applied-run bound ("the run took 5.725 s, under 5 s"), and the put-back budget assert.
- mutation: `Hang 3` after `AwaitAction` in `Approve.Run` → `ApproveTest:TestAnApproveWhoseIssueHasLeftTheWorkflow...` red on the after-wait assert only (4.023 s against 3.8 s; whole outside 4.455 s of 5 s green).
- mutation: `Hang 4` before `AwaitAction` in `Approve.Run` → same method red on the whole-outside assert only (5.489 s against 5 s; after-wait 1.051 s green).
- mutation: `Action.OutsideWait = 3` → `ReconcileRulesTest:TestTheBudgetAProductCallTheDecisionCallAndTheTimeOutsideTheWaitFitUnderThePressDeadline` red on (c) "at least 4 s"; (a) and (b) stay green.
- mutation: delete the `grep '^RES timing '` line in `ci/tier.sh` → `bash ci/tests/tier.test.sh` red (rc 1: "a failed unit run printed 0 timing lines, not 2" and "a passing unit run with timing lines"); unmutated 69 PASS, rc 0.
- integration: the `RES timing` query text of `ci/tier.sh`, run in an SC session on the stack with `first` = 0, printed one `RES timing <class>:<method> <text>` line per `_seconds=` LogMessage of all the runs above, those of the red mutation runs included (11 lines).

No test file was added or changed by the QA stage.

### Code review

Code review 1 (2026-12-13), one throwaway stack of the working tree at HEAD 53a41d7a (`ocd-epic-33-e33r`, torn down), capped with `docker update --cpus`. Each series ran in one SC session, one run after another. The host was otherwise quiet (no other container above about 100% of one core of 16).

- AC1, Test172 at 0.6 CPU, 5 of 5 green: applied 2.694, 2.524, 2.699, 2.616 and 2.685 s; put-back 4.432, 4.156, 3.922, 3.902 and 3.901 s of 7.500 s. Every run made 173 reads and 343 write calls.
- AC2, Test172 at 0.4 CPU, 5 of 5 green: applied 4.287, 4.177, 4.297, 4.186 and 4.187 s; put-back 6.199, 6.226, 6.106, 6.106 and 6.392 s of 7.500 s. The count assert held in every run.
- AC3, the outside-wait method at 0.6 CPU, 5 of 5 green: outside the wait 3.044, 2.474, 2.478, 2.424 and 2.466 s (bound 5); after it 1.815, 1.705, 1.705, 1.694 and 1.753 s (bound 3.8). At 0.4 CPU, 5 of 5 green: outside 3.835, 3.848, 3.844, 3.780 and 4.335 s; after 2.724, 2.727, 2.724, 2.686 and 3.013 s.
- AC4, the sibling `...SlowestReconcile...` at 0.4 CPU, 3 of 3 applied: totals 43.107, 43.603 and 43.458 s (before: 43.653 to 44.673 s), and 2.107, 2.603 and 2.458 s after the cut. mutation: `Parameter OutsideWait = 1` loaded into the stack → the sibling red at 0.4 CPU ("the press reads applied from the record before the deadline of 45 s (44.388 s after its write) (failed)"). Uncapped it stays green (44.720 s, 0.720 s after the cut), so this mutation shows only at the AC's 0.4 CPU.
- AC6: the `RES timing` query of `ci/tier.sh`, run with `first` = 0 after these runs, printed 35 lines for the stack's 35 LogMessages that hold `_seconds=`. Repeatable pin: `ci/tier2/tier-failures.test.sh` (green on the stack, 8 PASS). mutation: `timed.d` → `timed.e` in the `While timed` line of `ci/tier.sh` → `tier-failures.test.sh` red ("the RES timing lines are not the one of OcuDocket.QaProbe.FailureCase:TestLogs"), while `ci/tests/tier.test.sh` stays green. Reverted from a copy; `git status --short` and `git diff` were identical before and after.
- Tier 3 `ci/tier3/approve.test.sh`, whose check 5 depends on `OutsideWait`. Timing probes were compiled only into the stack; the repository was not changed. 2 runs uncapped and 2 at 0.4 CPU: all `approve_fails=0`, and check 5's wait was not cut. `approve_queued_seconds` was 41.098 and 41.174 uncapped, 42.753 and 42.659 at 0.4 CPU. The queued Approve's wait starts 35.374 s (uncapped) or 35.823 s (0.4 CPU) after the press write. The status leaves at 40.042 or 40.059 s: the reconcile's 35 s hold plus the product's status change, whatever the CPU. The cut fires once 41 whole seconds have passed since the press's whole second, which is 40.0 to 41.0 s after the write (DW-676).
- After the review patches: ReconcileRulesTest whole class green on the stack (0 failed). `bash ci/tests/tier.test.sh` 69 PASS (rc 0); `bash ci/tests/tier-checks.test.sh` 74 PASS (rc 0); `bash ci/static-checks.sh` rc 0; `bash ci/tests/python-unit.test.sh` rc 0 (1744 tests).

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** DW-445: `ExecutorTest:Test172...` keeps the applied run's 5 s bound and holds the failed run to its counted budget, `Seconds * (reads + calls) / 344` (reads 173, calls 343, 7.500 s), and logs `executor_172_*` values. DW-580: `Action.OutsideWait` goes from 3 to 4; `ApproveTest` checks the time after the wait against `OutsideWait - 0.2` and the whole time outside the wait against 5 s (granted diff, applied as written). `ci/tier.sh` prints a `RES timing` line for every `_seconds=` LogMessage, passed or failed. The count correction (173 reads, the re-read of the failed row goes through the counted `Read`) is in Verification.

**Files changed.**
- `src/OcuDocket/Test/Flow/ExecutorTest.cls`: Test172 counts and budget, doc comments.
- `src/OcuDocket/Flow/Action.cls`: `OutsideWait = 4` and the contract comments of `OutsideWait` and `AwaitAction` (footprint extension: product code, with the evidence in Design Notes).
- `src/OcuDocket/Test/Flow/ApproveTest.cls`: the granted diff (the `AwaitAction` override in `CommandSource`, the two bounds, the doc comment).
- `src/OcuDocket/Test/Flow/ReconcileRulesTest.cls`: the floor is `outside >= 4` (the pin that the review added) and the doc comment (footprint extension; the sums 44 < 45 and 34 < 45 are unchanged).
- `ci/tier.sh`, `ci/tests/tier.test.sh`: the `RES timing` query, the print line and their cases.
- This spec.

**Review.** Patches applied: 4 (medium 2: the OutsideWait pin and the `AwaitAction` comment; low 2: the constant-SQL check of `tier.test.sh` and a doc-comment wrap). Deferred: none. Rejected: 11 rows, each with its reason in the Review Triage Log.

**Verification.** Recorded under Verification, including after the patches: `bash ci/tests/tier.test.sh` 69 PASS (rc 0), `bash ci/static-checks.sh`, `python3 -I ci/clock.py check`, `bash ci/tests/tier-checks.test.sh` (rc 0), `bash ci/tests/python-unit.test.sh` (1744 tests, rc 0), `ReconcileRulesTest` whole class green on a fresh stack, and its mutation (OutsideWait 3) red. Every stack is torn down (`docker compose ls -a | grep ocd-epic-33` empty). Values measured (0.6 and 0.4 CPU, before and after) are in Design Notes and Measured results.

**Residual risks.** Test172 at 0.6 CPU went red in 3 of 5 runs while two other containers held the host at 91 to 100% CPU (put-back 7.668 to 8.392 s; applied 5.5 s); on a quieter host it passed 5 of 5 (put-back 3.9 to 4.3 s), and 5 of 5 at 0.4 CPU (6.0 to 6.7 s of 7.5 s). A hosted run under contention can still exceed the bounds. The `Hang 0.01` mutation bites only at 0.4 CPU. The put-back margin at 0.4 CPU is about 1 s. The addendum E-146 sentence stays deferred (Design Notes). Follow-up review recommended: the two medium patches touch `ReconcileRulesTest`, which Epic 32 pins "unchanged" for its sums; the merge must carry the `>= 4` floor.
