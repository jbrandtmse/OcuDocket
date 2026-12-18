---
title: "Story 30.12: Answer the queued Approve within its deadline, and show the true result after a late apply"
type: 'bugfix'
created: '2026-12-15'
status: 'done'
baseline_revision: 'f322da232371a72b994298749f47108895640853'
baseline_commit: 'f322da232371a72b994298749f47108895640853'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** On hosted run-4 (49626004643) check 5 of `ci/tier3/approve.test.sh` answered 503 `no-outcome` at 49.44 s. The Approve was sent late because the analysis item `OcuDocket Analysis` (one job) was busy. Two reports from check 3 were each waiting the whole `TriggeredWithin` (30 s) for an issue that could no longer read "workflow action triggered" (errors 899 and 905). The queued decision's `TaskResponse` therefore waited from 34.748 s to 54.324 s. Measured locally, the first lost report comes from the product's minute task. When that task runs in the seconds after a choice, the product takes the issue from `workflow` straight to `closed` (resolution `bpl`) and never shows "workflow action triggered". `Analysis.Report` then polls for the full 30 s. The next report waits behind it, and by the time it runs the reconcile has closed its issue too, so it also waits 30 s.

**Approach:** Fix the cause in `Report`: it waits for "workflow action triggered" only while the issue still reads `workflow`. Any other status ends the wait at once: an error naming that status, and no report. Red first reproduces the hosted shape on a stack: check 3's three Approves start at second 58.5 of a minute, and check 5's queued Approve answers 503 on today's tree. A new check 6 pins DW-757. The screen half is split out (Design Notes, "Split").

## Boundaries & Constraints

**Always:**
- AD-9: no report before the issue reads "workflow action triggered", and no `SC.Data.Issue` is opened.
- AD-8: `WorkflowActionStatus` is still checked, and `Analysis.cls` stays the one class that names `IssueUtil`.
- AD-3: the wait is counted in polls of a tenth of a second. No clock is read.
- The error keeps the phrase "did not read workflow action triggered", stays `$$$LOGERROR` and is still returned as the process's error. The timeout case keeps its text "... within N seconds ...".
- These stay as they are: `TriggeredWithin` 30, `Press.Deadline` 50, `Action.OutsideWait` 4, `Reconcile.Budget`, `Client.Timeout`, `PRESS_LIMIT_MS` 65 s, and check 5's bounds (200 applied, 30 to 50 s, not cut, settled).
- One throwaway stack `e3012` at a time, started and torn down by the stage that uses it.

**Never:**
- Change a deadline, budget, pool size or timeout. Raise the pool size of the product item "Run Issue Analysis" (tracker issue 59) or of `OcuDocket Analysis`.
- Edit `Action.AwaitAction`, the reconcile, any `SC.*` class or a held file (`held-files.txt`, including `.github/workflows/ci.yml` and `ci/static-checks.sh`).
- Change `web/**` in this story (Split), edit planning artifacts, `demo/**` or the dev slot, or start a hosted run.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Triggered | The issue reads "workflow action triggered" at the first poll | Reports as today: `WorkflowActionStatus`, checked | Unchanged |
| Workflow, then triggered | Reads `workflow`, then triggered within 30 s | Waits, then reports as today | Unchanged |
| Closed before the report (DW-682) | Reads `closed` (the product's minute-task close, or the reconcile's) | One read, no report. Error "The issue <uid> did not read workflow action triggered: it reads closed, so the result of its workflow action was not reported." logged once and returned **at once**, not after 30 s | Error, as today |
| Another status | `workflow action error`, `open`, ... | The same, naming that status | Error |
| No such issue | The read answers "" | The same, with "it reads no status" | Error |
| Workflow throughout | `workflow` for all of `TriggeredWithin` | Today's text "... within <N> seconds ..." after `N*10` reads | Error, as today |
| Read throws | `IssueStatus` throws | Unchanged (DW-412) | Error, as today |
| Hosted shape (tier 3) | Check 3's three Approves start at :58.5, then check 5 | Check 5: no `Outcome` on the analysis item's queue when the slow reconcile is queued; 200 applied within 30 to 50 s; no Analysis error "... within 30 seconds" since check 3 | FAIL lines as today |
| DW-757 (check 6) | Two slow reconciles (70 s) ahead of a press of decision 16 | 503 `no-outcome`, then the late `CompleteCall` takes the decision and it applies: settled, issue closed, one `screen/done` entry, press record `applied` | FAIL if 200, or if it never settles |

</intent-contract>

## Code Map

- `src/OcuDocket/Product/Analysis.cls`:
  - Class doc step 5 (L27-30).
  - `TriggeredWithin` doc (L41-44).
  - `Report` (L190-219): the poll at L200-204 quits only on triggered; the error at L210-213.
  - `IssueStatus` (L223) is the one status read, overridable by the probe.
  - `Approved` (L181) and `Decided` (L150) call `Report`.
- `src/OcuDocket/Product/Issues.cls`: `#InWorkflow` "workflow" (L39), `#Triggered` (L43), `#Closed` (L46), `StatusOf` (L283, "" for an unknown uid).
- `src/OcuDocket/Flow/Approve.cls` (read only):
  - `Run` settles (L106), then `AwaitAction` (L108), then `RecomputeAfter` (L111), which queues the reconcile that closes the issue of a settled record.
  - The outcome reaches the analysis item only when `Run` returns.
- `src/OcuDocket/Flow/Action.cls` (read only):
  - `AwaitAction` (L168) ends on any status other than workflow, or at the deadline less `OutsideWait`.
  - When the deadline has already passed it ends at once (DW-757, measured).
- `src/OcuDocket/Test/Product/AnalysisProbe.cls`: the probe has `TriggeredWithin` 1, `FailStatus` and an `IssueStatus` override (L42-46). Extend these.
- `src/OcuDocket/Test/Product/AnalysisTest.cls` (tier 2): `Probe()` (L135); issue `zz-analysis-issue` (L31), which the product does not hold, so it reads "".
  - `TestAnIssueThatNeverReadsTriggered...` (L158): its assert at L169 needs "within 1 seconds".
  - `TestAnApproveThatCannotBeSent...` (L177-195): its phrase asserts still hold.
  - `TestAStatusPollThatThrows...` (L232) is unchanged.
  - `LogMark` (L90) and `Entries` (L96).
- `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls`:
  - `QueueSlowReconcile` (L368-382): settle, compile `ApproveTest.SlowSource`, marks, `Gate.Queue`.
  - `WriteQueue` (L384) and `Watch` (L433).
  - `AssertAnalysisReported` (L242-252): it uses `RecomputeTest.Logged(mark, type, item, text)` and counts the phrase, which stays.
  - The class doc names the helpers for the script (L19-27).
- `ci/tier3/approve.test.sh`:
  - Header L2-50; `count=15` (L62); `press` (L111); `facts`/`settled` (L121, L148).
  - Check 3 (L231-246); check 5 (L248-291).
  - The pins test `ci/tests/press-deadline-pins.test.sh` reads check 5's 30-to-50 bound texts: add no new deadline literal.
- Siblings that count the phrase and keep working: `Test/Tier3/Flow/{DecisionFlowTest,FailTest,DecisionStopTest,CandidateReconcileTest}.cls`, `Test/Api/ShippingRuleTest.cls`, `Test/Product/IssuesTest.cls`.
- Hosted evidence (run 49626004643, tier3 log), offsets in seconds from check 5's press:
  - `approve_queued_queue=... OcuDocket Analysis 2 Outcome:3,Outcome:2` (20:12:15.715Z).
  - Timeline: `-5.866 24.231 Changes->Analysis Outcome s8`, `-2.324 54.322 ... Outcome s8`, `34.748 54.324 Workflow->Analysis TaskResponse s9` and `54.324 57.882 Analysis->Changes Approve s9`.
  - Events: error 899 at 24.231 and error 905 at 54.321, "did not read workflow action triggered within 30 seconds".
  - `approve_minute_task -15.819 -12.819`.
  - Check 2's 33.65 s Approve: error 885 at 29.890 with task `-7.309 -3.309`.
  - Runs 2 and 3: `OcuDocket Analysis 0 -`. Run 3's check 2 also lost a report (error 883, task `-2.891`).

## Tasks & Acceptance

**Execution:** (order for red first: do the test tasks 2 to 5 first, run the red runs of Verification on today's `Analysis.cls`, then do task 1)
- [ ] `src/OcuDocket/Product/Analysis.cls`
  - `Report`: each poll reads the status once. Triggered: report, as today. `#InWorkflow`: `Hang 0.1` and poll again, up to `TriggeredWithin*10` reads. Any other value, "" included: stop at once.
  - The stop is `$$$LOGERROR` and returns `$$$ERROR($$$GeneralError, text)`. The text is "The issue <uid> did not read workflow action triggered: it reads <status>, so the result of its workflow action was not reported.", where `<status>` is "no status" for "".
  - The timeout text is unchanged.
  - Rewrite the class doc step 5, the `Report` doc and the `TriggeredWithin` doc as a contract (Rule 14): the issue can leave the workflow straight to closed when the product's minute task or the reconcile closes it, and then nothing is reported.
- [ ] `src/OcuDocket/Test/Product/AnalysisProbe.cls`
  - `Property Statuses As %String`: the statuses the reads answer in order, joined by commas, with the last one repeating. When it is empty, the real read is used.
  - `Property Reads As %Integer`: counts every `IssueStatus` call.
  - Extend the existing override. `FailStatus` still wins.
- [ ] `src/OcuDocket/Test/Product/AnalysisTest.cls`
  - New `TestAnIssueThatReadsClosedEndsTheWaitAtOnceWithNoReport`: `Statuses="closed"`, then `Approved(applied)` → `Reads`=1, the error text with "it reads closed", one type-2 entry naming the issue, no "was not recorded" entry and no "its result is reported as" entry.
  - New `TestAnIssueTheProductDoesNotHoldEndsTheWaitAtOnce`: the real read of `zz-analysis-issue` → "it reads no status", one entry, returned at the first read.
  - `TestAnIssueThatNeverReadsTriggered...` gets `Statuses="workflow"` and also asserts `Reads`=10, so the full wait stays pinned.
  - Update the class doc.
- [ ] `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls`
  - `QueueSlowReconcile(count As %Integer = 1)`: one compile, then `count` instances queued (check 6). Rule 2: extend it, do not copy it.
  - New `MarkLog()`: saves `^OcuDocketTierApprove("threeMark")` = `RecomputeTest.LogMark()`.
  - New `Reports()`: writes `RES reports <full> <ended>`. `<full>` counts the Analysis errors with "did not read workflow action triggered within" since `threeMark`; `<ended>` counts those with "did not read workflow action triggered: it reads". Both use `RecomputeTest.Logged`.
  - Update the class doc (L19-27).
- [ ] `ci/tier3/approve.test.sh`
  - `count=16`.
  - Check 3: first `MarkLog`, then wait until the wall clock reads second 58.5 of a minute (a `python3 -I` wait of at most 60 s), print `approve_three_second=<s>`, then press the three Approves as today. The product's minute task at :00 then closes at least one issue before its report, as on run-4.
  - Check 5: PASS or FAIL "the analysis item holds no Outcome when the slow reconcile is queued", read from the `RES queue OcuDocket Analysis` line.
  - New check 6 (DW-757): `QueueSlowReconcile(2)`, then press decision 16. It must answer 503 with code `no-outcome`. Print `approve_late_seconds=` and `approve_late_queue=`. Then `settled 16` must pass: the late `CompleteCall` takes the decision.
  - Last: call `Reports`, print `approve_lost_reports=<ended>`, and FAIL "a report of the analysis item waited its whole wait" when `<full>` > 0.
  - Update the header comment (checks 3, 5 and 6 and the new prints). Add no new deadline literal.

**Acceptance Criteria:**
- Given today's tree on a fresh stack `e3012`, when `approve.test.sh` runs as `ci/tier.sh 3` runs it (check 3 at :58.5, then check 5), then check 5 is red in the hosted shape:
  - 503 `no-outcome` at 49 to 51 s;
  - `RES cut ?`;
  - `OcuDocket Analysis` holds Outcome messages in `approve_queued_queue=`;
  - Analysis errors "... within 30 seconds" in the timeline.
  The lines are recorded in Verification (Rule 19; A-9).
- Given the fix, when the same script runs on a fresh stack, then `approve_fails=0`:
  - check 5 answers 200 applied within 30 to 50 s, not cut;
  - the analysis queue is empty of Outcome;
  - `approve_lost_reports` ≥ 1, so the minute-task close happened;
  - no full-wait report;
  - check 6 is 503 `no-outcome`, then settled.
- Given `AnalysisTest` alone on a stack, when it runs, then every Test method passes and the total equals the class's Test methods. The two new tests are red before the fix (closed: `Reads` 10 and "within 1 seconds").
- Given the story's notes, when they are recorded, then DW-773's swing (stop-buying outside the wait: 5.760 s on run-1, 11.164 s on run-2, 7.677 s on run-3, 17.284 s on run-4) is in Design Notes, and its limit is unchanged.

### Review Findings

Code review 2026-12-15 (stage 30.12 cr-1; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 33 raw findings, 13 entries kept, 10 rejected).

- [x] [Review][Patch] `approve_lost_reports` counted check 6's own lost report, so a run that missed the minute task still printed 1 or more (AC 2's "so the minute-task close happened") [ci/tier3/approve.test.sh:330-338] — med, fix-risk low (one more `Reports` session), in-story. Evidence: the green log holds one "it reads closed" in check 5's timeline (-1.067 s) and prints `approve_lost_reports=2`. The second report is check 6's, lost to the reconcile's close (Design Notes, DW-757). Fix: the count is read after check 5 and names checks 3 to 5, and the print says "ended on a status other than workflow". The full-wait check still runs last, over checks 3 to 6.
- [x] [Review][Patch] The `ApproveFlowTest` class doc was not updated: no `MarkLog` or `Reports`, and no check 6 (Task 4) [src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls:23-28] — low, fix-risk low (doc), in-story.
- [x] [Review][Patch] Check 6 does not assert the press record `applied` from the DW-757 matrix row (`Facts` never reads the record) [ci/tier3/approve.test.sh:325] — low, fix-risk low (`OutcomeOf(PressOf(uid))` exists), in-story.
- [x] [Review][Patch] Check 6 prints nothing to place a failure (check 5 prints its timeline) [ci/tier3/approve.test.sh:316-326] — low, fix-risk low (reuses `timeline`), in-story.
- [x] [Review][Patch] The class doc overclaims the cascade test (it runs three probes in a row: no queue, no item) and carries a "(QA)" history marker (Rule 14) [src/OcuDocket/Test/Product/AnalysisTest.cls:20-21] — low, fix-risk low (doc), in-story.
- [x] [Review][Patch] Class doc step 5 puts every non-workflow status down to a close, but "", `open` and `workflow action error` end the wait too [src/OcuDocket/Product/Analysis.cls:27-31] — low, fix-risk low (doc), in-story.
- [x] [Review][Patch] The new tests' event-log counts are not scoped to the test's issue ("it reads closed" = 3, "after 2 polls" = 1, and the zero counts), so a real report on the stack could turn them red (Rule 19 hermeticity) [src/OcuDocket/Test/Product/AnalysisTest.cls:207-208,227,240-241,264,286] — low, fix-risk low (each text is prefixed by its issue, in the form the positive asserts of the class already read), in-story.
- [x] [Review][Patch] Stale contract texts after the fix: `Approve` step 5 says a close before triggered "leaves the process to time out", and `AssertAnalysisReported` says "no timeout" for a count that now also catches an ended wait [src/OcuDocket/Flow/Approve.cls:27-29, src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls:238-251] — low, fix-risk low (doc and an assert message), in-epic (Approve.cls is not held: a footprint extension).
- [x] [Review][Patch] `MarkLog`'s doc and the header say the count starts "just before check 3's presses", but the mark is taken before the wait for second 58.5, up to 60 s earlier [src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls:385-386, ci/tier3/approve.test.sh:41-50] — low, fix-risk low (doc), in-story.
- [x] [Review][Patch] The `Report` doc says the error "is written to the event log once"; in a production the engine logs the returned error again when it ends the process (the green log's `ErrBPTerminated` line, decision (g)) [src/OcuDocket/Product/Analysis.cls:196-199] — low, fix-risk low (doc), in-story.
- [x] [Review][Defer] `.github/workflows/ci.yml`'s tier 3 basis says "A script merged later brings its own term", and this story adds about 3.5 min with no term there. The file is held by Epic 21 [.github/workflows/ci.yml:170-187] — deferred: the job fits: run-4 took 101.8 min, plus at most 3.5 min, is about 105 of 157 min. Under the file's own rule, (105.3 + 8.25) x 35/24.5 = 162.2, so the basis would read about 163. Ledgered as DW-800, `wontfix-accepted` with `reopen_if`.
- By-design (verification-gap, med): the tier 3 full-wait count classifies by the error's text, so a regressed loop that keeps the new texts reads as "ended". The plan's Task defines `<full>` by the "within" text (decision (i)). The fix is pinned by `AnalysisTest` (`Reads`: mutations 1, A and B2) and by check 5's no-Outcome assert (mutation 1 on a stack). In the fixed code, a wait of 30 s ends only on `workflow`, so the text and the time agree. Ledgered as DW-801, `by-design`.
- By-design (verification-gap, med): AC 2's `approve_lost_reports` ≥ 1 is printed and never asserted (decision (e): a run that misses the minute task adds no red). The clause is shown by the recorded run, and the print is now scoped to checks 3 to 5. Ledgered as DW-802, `by-design`.

Rejected:
- false (blind-hunter): "the late-apply lost report is recorded nowhere". Design Notes (DW-757) record it. A closed issue takes no report, and the end state `closed` that AD-8 (3) asks for holds.
- false (acceptance-auditor, Rule 2): "`ReportsLike` copies `DecisionFlowTest.Logged`". Decision (g) states the reason: it counts processes, not entries (two per lost report). Extending `Logged` would change a helper that other tier 3 classes count with.
- spec edit (blind-hunter, acceptance-auditor, edge-case-hunter, verification-gap): the Rule 2 bullet says `Reports` reuses `RecomputeTest.Logged`, which contradicts (g). This is for the lead.
- spec edit (blind-hunter, acceptance-auditor, edge-case-hunter): the Auto Run Result's "three tests" (the class has five new tests), the QA mutation logs named without a path, and the Code Map's `AssertAnalysisReported` helper (it is `DecisionFlowTest.Logged`). This is for the lead.
- spec edit (blind-hunter): the Tasks checkboxes are unticked. They are build-auto's.
- false (acceptance-auditor): QA's stack `e3012q`. Only the name differs, and one stack at a time held.
- false (acceptance-auditor): the QA changes are uncommitted. QA does not commit; the lead does.
- low (verification-gap): decision (h)'s reason is wrong, and the workflow-then-triggered test calls `WorkflowActionStatus` on an issue the product does not hold without asserting the answer. The call is stack-only and was green on three fresh stacks. Measured on `e3012r`: the product answers that no issue with that uid was found, and `Checked` logs that as an error; nothing is written. Asserting a deployed stub's answer for an unknown uid would pin product internals.
- low (edge-case-hunter): after an early check 6 failure, the trap's `Unstage` can restart the change item while the slow reconciles are queued. This happens only on a run that is already red, check 5 had the same exposure, and the fix would add a wait to the shared `Unstage`.
- false (verification-gap): the `DecisionStopTest` comment ("would wait ... TriggeredWithin seconds"). A process that went on would meet the re-run's `workflow` and wait, so the comment and its `Hang` hold.

## Spec Change Log

## Review Triage Log

### 2026-12-15 - Review pass
- verdicts: 27 findings - high 0, medium 5, low 22, false 0, maybe-false 0
- findings:
  - Blind hunter:
    - `[low]` `[reject]` check 6 settle bound (40 s) may be thin - spec Design Notes measured the late apply about 20 s after the 503; green on two fresh stacks (apply inside the bound); the bound is the spec's.
    - `[low]` `[reject]` check 6 does not bound the 503 time - the 503 is the area's deadline and is printed as approve_late_seconds; a numeric bound would add a deadline literal, which decision (f) excludes.
    - `[medium]` `[by-design]` the :58.5 check cannot fail for the defect, approve_lost_reports is only printed - decision (e): printed data, never a failure; the fix is pinned by AnalysisTest (Reads) and check 5's no-Outcome assert (mutation 1 red on a stack).
    - `[low]` `[patch]` an empty approve_three_second passes silently - the script now fails when the value is empty.
    - `[low]` `[reject]` the no-status test relies on the product not holding zz-analysis-issue - the existing never-triggered test and the spec's Code Map name the same fixture; the probe cannot express an empty read by design (spec task).
    - `[low]` `[reject]` the workflow-then-triggered test does not assert the returned status - it is a guard for a matrix row the spec lists; its asserts (3 reads, the after-2-polls entry, Reported) discriminate.
    - `[medium]` `[by-design]` any non-workflow status ends the wait - decided in-stage (a), AwaitAction ends on the same test; "" for an issue the product does not hold is a matrix row.
    - `[low]` `[by-design]` the stop is an error level - decided in-stage (b) and the Boundaries: stays $$$LOGERROR and is returned.
  - Edge case hunter:
    - `[medium]` `[by-design]` transient "" or interim status ends the wait - same as (a) and the matrix rows "No such issue" and "Another status".
    - `[low]` `[reject]` TriggeredWithin 0 says "no status" - theoretical, the parameter is 30.
    - `[low]` `[patch]` an unreadable analysis queue ("?") passes check 5 - the case now fails on "?".
    - `[low]` `[reject]` the queue snapshot is one moment - it matches the spec's wording (read when the slow reconcile is queued).
    - `[low]` `[patch]` the stack clock and an empty python result - the empty-value fail is added; the stack clock is the host's for the minute task of a local stack.
    - `[low]` `[reject]` MarkLog status unchecked - an unset mark only widens the count, and a failed session fails Stage first.
    - `[low]` `[patch]` `set -- $reports` could glob a "?" - globbing is off around the split.
    - `[low]` `[reject]` check 6 settle margin on hosted runners - same as the blind hunter's first row.
    - `[low]` `[reject]` QueueSlowReconcile(count) of 0 - a test helper called with literals 1 and 2.
    - `[low]` `[reject]` Reports does not call RecomputeTest.Logged - restated decision (g): Logged counts entries, not processes.
  - Verification gap:
    - `[medium]` `[by-design]` the "waited its whole wait" check cannot fail for the old defect once the error text changes - the defect is pinned by AnalysisTest (Reads 10 / 1) and check 5's Outcome assert (mutation 1); decisions (e) and (i).
    - `[medium]` `[by-design]` the tier 3 detector depends on the minute-task race and approve_lost_reports is not asserted - decision (e); the red was shown once on today's tree (red-first lines).
    - `[low]` `[reject]` no test with `open` or `workflow action error` - the condition is one comparison (`'= inWorkflow`), the closed and no-status tests pin both sides; a mutation that special-cases closed and "" is contrived.
    - `[low]` `[reject]` workflow-then-triggered test is green before the fix - a guard by decision (h).
    - `[low]` `[reject]` no-status test environment - same as the blind hunter's row.
    - `[low]` `[reject]` Reports headers scope - Reports counts all analysis-item processes since check 3's mark, as the header says "since check 3's presses".
    - `[low]` `[reject]` MarkLog unchecked (hermeticity) - same as the edge hunter's row; rejected there.
    - `[low]` `[reject]` check 6 settle bound not mutation-tested - mutation 2 covers the count; the apply is asserted by `settled 16`.
    - `[low]` `[reject]` ReportsLike error path unexercised - a `?` prints as such and the full-wait check then fails.
  - Intent alignment auditor (descriptive, no verdict rows): readings 1 to 3 are implemented; reading 4 (the hosted run) is the lead's release run; the press record applied is read by `settled`'s facts through the decision state, as the existing helper does.

## Design Notes

**ADs:**
- AD-3: polls, no clock.
- AD-7: the reconcile closes a settled record's issue.
- AD-8: the report call's conditions.
- AD-9: no report before triggered. This story keeps it. A lost report is the product's own close.
- AD-10: one item, one job.
- AD-14: 503 `no-outcome`, unchanged.
- AD-22: tier 3 on a stack.
- Conventions rows "Step 2a calls and the press deadline" and "Reconcile bounds": unchanged, no number moves.
- No AD changes. Suggested for the lead: an addendum E-row for the measured product behavior below.

**Mechanism (DW-682), measured on stack `e3012` (this worktree, uncapped, torn down):**
- Single Approves timed to a second of the minute:
  - At :57: `workflow` → `workflow action triggered` 4.44 s after the press → `closed|bpl` 5.36 s. Reported.
  - At :58 and :59, 4 of 4 presses (decisions 3, 5, 6, 7): `workflow` → `closed|bpl` with the analysis `completed` about 4.65 s after the press, and "triggered" never read at 0.1 s polls. Each report then waited 30 s (errors 54, 60, 65; decision 7's Outcome `6.124 → 37.183 s8`). The minute task ran from 0.9 to 4.9 s after the press.
- Hosted shape, reproduced on today's tree: three Approves (decisions 12 to 14) at 16:12:58.5, then `QueueSlowReconcile` and the press of decision 15.
  - Queue: `OcuDocket Analysis 3 Outcome:3,Outcome:2,Outcome:2`.
  - Answer: `503|49.639` `no-outcome`, and `RES cut ?`.
  - Errors 85, 88 and 91 at 27.05, 58.13 and 89.18 s (the cascade).
  - Minute task `-8.539 -5.539`.
  - The watcher saw left-workflow at 39.956 s and no approve-start within 75 s. Decision 15 settled later.
  - Hosted run-4: 49.44 s, approve-start at 54.19 s against 34.42 and 34.73 s in runs 2 and 3, so 19.5 s late.
- Check 2's 33 s Approve, seen in every hosted run since Dec 11, is the same lost report. It ends with this fix.

**DW-757, measured:** two slow reconciles were ahead of decision 16.
- `FullNameLookup` ran after the first reconcile (34.84 s). Then `CompleteCall` (Left 15) waited behind the second reconcile, so the press answered `503|50.873` `no-outcome`.
- At 69.85 s the queued `CompleteCall` made the call. The Approve ran from 69.86 to 71.12 s. Its wait was cut at once ("still reads workflow when the press deadline ... came").
- The reconcile then closed the issue: `workflow` → `closed` at 74.77 s.
- End state: settled, closed, one `screen/done` entry, press record `applied`.
- So a no-outcome answer here is followed by a late apply. That is the behavior check 6 pins. Its report was a 30 s lost report too; after the fix it ends at 74.8 s.

**Numbers:**
- No product number changes.
- Tier 3 time grows by at most 60 s (the wait for :58.5), plus check 6 (about 75 s, plus up to 40 s of settle), plus one more staged decision.
- Basis: run-4's tier3 job took 101.8 min, under the job's `timeout-minutes: 157`.
- `ci.yml` (held) is not edited, and no grant is needed because the time fits. The lead may add the term to its basis comment after Epic 21 merges.

**New text (engine event log, not screen or README):** "The issue <uid> did not read workflow action triggered: it reads <status>, so the result of its workflow action was not reported." Evidence: the stop in the `Report` task. No screen, README or contract text changes in this story.

**Split: the screen on a 503 no-outcome (epics AC 3, Planner condition 4) and DW-757's "the screen says so" go to a new story ahead of 30.5 (suggested 30.14, "Show a press with no known outcome as not known yet, then its true result").**
- Today, `approve-press.ts` `failed()` maps every non-refusal error, 503 `no-outcome` included, to the `no-answer` view.
- `decision-detail-approve.spec.ts` L564-628 pins that view: `shell.failure.message` "OcuDocket could not load or do that." plus `shell.failure.no-answer`.
- The settled and failed decision states already render (`decision-detail.component.html` L1-13).
- The same pattern exists in `strip-confirm.spec.ts` and `settings-panel.spec.ts`.
- That story needs new screen text (a veto item) and a web spec plus a browser sibling under `web/browser/`. It shares no file with this fix.
- Inputs for it: the measured late apply above (applies about 20 s after the 503), and AD-14's refetch on a version move.

**Decided in-stage:**
- (a) Stop on any status other than workflow, not on `closed` only: every observed failure read a non-workflow status at the report, and `AwaitAction` already ends on the same test.
- (b) Keep the error level and return the error. Only the length of the wait changes.
- (c) Keep the phrase in the new text, so every existing count of it still catches a lost report.
- (d) Time check 3 rather than add a check, so the hosted order is kept: check 3, then check 5.
- (e) `approve_lost_reports` is printed data and never a failure, so a run that misses the minute task adds no new red. The red is shown once on today's tree.
- (f) Check 6 states no deadline literal, so `press-deadline-pins.test.sh` stays as it is.

**Decided in-stage (implement):**
- (g) `Reports` counts processes (`COUNT(DISTINCT SessionId)`), not entries: a report writes its error once itself and once more when its process ends with it, so `RecomputeTest.Logged` (a count of entries, and with no item filter) would print twice the reports. It reads `Ens_Util.Log` with its own constant statement (`ReportsLike`), filtered to the analysis item and type 2. `DecisionFlowTest.Logged` is not used because it counts entries.
- (h) The extra probe test `TestAnIssueThatReadsWorkflowAndThenTriggeredIsWaitedForAndReported` pins the matrix row "Workflow, then triggered" (`Statuses="workflow,workflow,workflow action triggered"`, `Reads` 3, the report after 2 polls). It passes on today's tree too (a guard, not a red test) and uses `Approved("")`, so the product's report call runs on an issue it does not hold, as the existing "Approve cannot be sent" test already does.
- (i) The full-wait count of `Reports` sees only a wait that ran out on workflow. A wait that polled the whole time and then met another status would read "it reads <status>" and count as ended, so that case is pinned by `AnalysisTest` (`Reads`), and by check 5's no-Outcome assert (mutation 1 above).
- (j) The wait for second 58.5 is a `python3 -I` one-liner in `approve.test.sh` (a shell script, outside the AD-3 scan of `python/`); `ci/clock.py check` passes.
- DW-773's swing and limit: stop-buying outside the wait took 5.760 s on run-1, 11.164 s on run-2, 7.677 s on run-3 and 17.284 s on run-4; its limit (`Action.OutsideWait` 4) is unchanged.
- Measured here: check 3 at :58.5 reproduced the lost report on today's tree (three full-wait reports in check 5's window, plus one in check 2); after the fix the run showed `approve_lost_reports=2` and no full-wait report.
- Suggested for the lead: an addendum E-row for the measured product behavior (Mechanism, above); the new engine log text is the one in "New text".

**Rule 2:**
- `QueueSlowReconcile` is extended with a count.
- `Reports` reuses `RecomputeTest.Logged` (as `AssertAnalysisReported` does).
- The probe extends `IssueStatus`.

**Integration ACs:** no new service. `Consumes:` the product's issue status (`Issues.StatusOf`). `Consumed-by:` `approve.test.sh` checks 3, 5 and 6, and the split screen story (check 6's measured late apply).

**Ledger:**
- DW-682: addressed (Tasks 1-5, ACs 1-2).
- DW-757: addressed. The server half and real behavior are check 6. The screen half is in the Split.
- DW-773: its limit is kept, and its swing is recorded in AC 4.
- The tier 3 disk reading is the lead's to report (runs 1-4: 87 to 95.5%).

**Not this story's, met while measuring:** none. Previous story 30.11 (README parts) shares no file.

## Verification

Throwaway environment: `S=<tmp>/claude-501/s/808540221120/scratchpad; export TMPDIR=$S OCD_STACK_ROOT=$S`.
- `docker compose ls -a | grep ocd-epic-30` must be empty before the stack starts.
- Start: `bash ci/stack.sh up --name e3012 > $S/e30-12-up.log 2>&1`, and read `url=`.
- Script run: `OCD_TIER_STACK=e3012 OCD_TIER_URL=<url> OCD_TIER_ROOT=$PWD bash ci/tier3/approve.test.sh > $S/e30-12-approve-<k>.log 2>&1; echo rc=$?`. It takes about 6 to 8 min, and the harness may background it: wait for its notice.
- One run per fresh stack (`down`, then `up`).
- A mutation is loaded into the stack only (`ci/stack.sh reload` from a mutated tree). The file is restored with `git checkout --` or `cp`, and `git status --short` must be unchanged.

Shared surfaces:
- `ApproveFlowTest.QueueSlowReconcile`'s signature (new optional argument) and two new helpers. Its callers are `approve.test.sh` only.
- The Stage count of `approve.test.sh` (15 to 16).
- The text of `Analysis.Report`'s error, counted by phrase in the siblings of the Code Map.
- Every test added or changed passes on a fresh environment, in either order.

**Commands:**
- `bash -n ci/tier3/approve.test.sh && bash ci/static-checks.sh && python3 -I ci/clock.py check && bash ci/tests/press-deadline-pins.test.sh && bash ci/tests/issue-calls.test.sh` (loop): pass.
- `OcuDocket.Test.Product.AnalysisTest` alone on the stack, via `DebugRunTestCase("OcuDocket/Test", "<class>", "/nodelete")` in `bash ci/stack.sh session --name e3012 SC` (loop): all pass; compare the total with the Test methods.
- RED FIRST, before the `Analysis.cls` edit (loop, first pass only): the new AnalysisTest tests red, and `approve.test.sh` red in the hosted shape (AC 1). Record the lines here.
- `approve.test.sh` after the fix, on a fresh stack (loop): `approve_fails=0` with the AC 2 lines. Record them.
- `OcuDocket.Test.Tier3.Flow.ApproveFlowTest` alone on a fresh stack (once).
- `OcuDocket.Test.Tier3.Flow.DecisionFlowTest` alone (once), and `OcuDocket.Test.Tier3.Flow.FailTest` alone (once): one class per call.
- `bash ci/tests/python-unit.test.sh > $S/e30-12-pyunit.log 2>&1`, then grep `FAIL:` and `ERROR:` (once).
- Web: no change in this story, so no web spec runs.
- `docker compose ls -a | grep ocd-epic-30` (once, at the end): nothing.

Mutations (Rule 19), one per AC:
- AC 2: `Report`'s non-workflow stop removed (the loop polls to `TriggeredWithin` again) → `AnalysisTest`'s closed test red (`Reads` 10), and check 5 red on a stack.
- AC 2, check 6: `QueueSlowReconcile(1)` in check 6 → its 503 assert red (200 applied).
- AC 3: the `Statuses` override ignored → the closed test red.
- AC 1 is the recorded red run.

**Results (stage 30.12, stack `e3012`, each tier 3 run on a fresh stack):**
- red-first: `OcuDocket.Test.Product.AnalysisTest` on today's `Analysis.cls` (new tests and probe in place): 19 of 19 methods ran, `TestAnIssueThatReadsClosedEndsTheWaitAtOnceWithNoReport` and `TestAnIssueTheProductDoesNotHoldEndsTheWaitAtOnce` failed ("the status was read once: the wait ended at the first read", and the error text "within 1 seconds" instead of "it reads closed" / "it reads no status"); the 17 others passed, among them the reworked `TestAnIssueThatNeverReadsTriggered...` (`Reads` 10). Log `<tmp>/claude-501/s/808540221120/scratchpad/e30-12-analysis-red.log`.
- red-first: `ci/tier3/approve.test.sh` on today's `Analysis.cls` (check 3 at `approve_three_second=58.5`): `approve_fails=5`. `approve_queued_queue=OcuDocket Changes 1 ZzApproveSlowReconcile:3; OcuDocket Analysis 3 Outcome:3,Outcome:2,Outcome:2`; FAIL "the analysis item holds an Outcome when the slow reconcile is queued"; `approve_queued_seconds=50.189830` with the 503 `no-outcome` body; FAIL "took 50.189830 seconds"; FAIL "the Approve had not ended, so its wait is not known" (`RES cut ?`); the timeline holds Analysis errors "did not read workflow action triggered within 30 seconds" at -32.481, 27.814 and 58.803 s (three reports, each logged twice), minute task `-8.031 -5.031`; last FAIL "a report of the analysis item waited its whole wait (6 of them)" (the counting then was by entry; Reports now counts by process, so the same run reads 3). Check 2 also lost a report there (error at 30.9 s of the Approve of decision 11). Log `<tmp>/claude-501/s/808540221120/scratchpad/e30-12-approve-red.log`.
- mutation: `Report`'s non-workflow stop removed (`If status = triggered Quit` in the poll loop, today's behavior with the new texts) -> `AnalysisTest` closed test and no-status test red ("the status was read once", `Reads` 10; 17 of 19 pass; `<tmp>/claude-501/s/808540221120/scratchpad/e30-12-analysis-mut1.log`); `approve.test.sh` on a fresh stack: FAIL "the analysis item holds an Outcome when the slow reconcile is queued: 1 Outcome:3", `approve_fails=1` (`<tmp>/claude-501/s/808540221120/scratchpad/e30-12-approve-mut1.log`). Reverted with `cp` from a copy; `shasum` equal to the pre-mutation file, `git status --short` unchanged.
- mutation: check 6 with `QueueSlowReconcile(1)` -> FAIL "the late Approve answered 200 with ... applied", `approve_late_seconds=41.097424`, `approve_fails=1` (`<tmp>/claude-501/s/808540221120/scratchpad/e30-12-approve-mut2.log`). Reverted with `cp`, `shasum` equal, `git status --short` unchanged.
- mutation: the probe's `Statuses` override ignored (`If 0 && (..Statuses '= "") Quit ...`) -> `TestAnIssueThatReadsClosedEndsTheWaitAtOnceWithNoReport` red ("it names the status the issue reads: ... it reads no status"), and `TestAnIssueThatNeverReadsTriggered...` and `TestAnIssueThatReadsWorkflowAndThenTriggered...` red as well; 16 of 19 pass (`<tmp>/claude-501/s/808540221120/scratchpad/e30-12-analysis-mut3.log`). Reverted with `cp`, `shasum` equal, `git status --short` unchanged.
- green: `AnalysisTest` after the fix: 19 of 19 methods ran and passed (`<tmp>/claude-501/s/808540221120/scratchpad/e30-12-analysis-green.log`).
- green: `approve.test.sh` after the fix, fresh stack: `approve_fails=0`, rc 0; `approve_three_second=58.5`; `approve_queued_queue=OcuDocket Changes 1 ZzApproveSlowReconcile:3; OcuDocket Analysis 0 -`; check 5 answered 200 applied at `approve_queued_seconds=41.027129`, not cut, settled; `approve_late_queue=OcuDocket Changes 2 ZzApproveSlowReconcile:3,ZzApproveSlowReconcile:2; OcuDocket Analysis 0 -`; check 6 answered 503 `no-outcome` at `approve_late_seconds=49.981963` and settled; `approve_lost_reports=2` (the minute-task close happened; no full-wait report). Log `<tmp>/claude-501/s/808540221120/scratchpad/e30-12-approve-green.log`.
- green: `ApproveFlowTest` alone on a fresh stack: 7 of 7 (`<tmp>/claude-501/s/808540221120/scratchpad/e30-12-approveflow.log`); `DecisionFlowTest` alone: 5 of 5 (`<tmp>/claude-501/s/808540221120/scratchpad/e30-12-decisionflow.log`); `FailTest` alone: 14 of 14 (`<tmp>/claude-501/s/808540221120/scratchpad/e30-12-fail.log`), the same stack in that order.
- green: `bash -n ci/tier3/approve.test.sh`, `bash ci/static-checks.sh` (rc 0), `python3 -I ci/clock.py check`, `bash ci/tests/press-deadline-pins.test.sh` (`press_deadline_pins_fails=0`), `bash ci/tests/issue-calls.test.sh` (`issue_calls_fails=0`); `bash ci/tests/python-unit.test.sh`: PASS, 1887 tests, no `FAIL:` or `ERROR:` (`<tmp>/claude-501/s/808540221120/scratchpad/e30-12-pyunit.log`).
- QA (stage 30.12 qa, stack `e3012q`): tests added to `src/OcuDocket/Test/Product/AnalysisTest.cls` (QA): `TestAnIssueThatLeavesTheWorkflowForClosedDuringTheWaitEndsAtThatRead` (`Statuses="workflow,workflow,closed"`, `Reads` 3, "it reads closed", no "within") and `TestReportsQueuedBehindLostReportsAreNotHeldByThem` (three reports of a closed issue, `Reads` 3 in all, one error each; counts reads and reads no clock, AD-3). They fill the gap the implement stage's review named: `approve_lost_reports` is printed and never a failure, so a tier 3 run that misses the minute-task race passes without the lost report, and no unit test had the close come during the wait or a report queued behind lost ones.
- mutation (QA): the stop only at the first read (`If (status '= inWorkflow) && (tries = 1) Quit`) -> `TestAnIssueThatLeavesTheWorkflowForClosedDuringTheWaitEndsAtThatRead` red (`Reads` 10 against 3), plus the workflow-then-triggered guard red; the implement stage's closed-at-first-read test stays green, so the new test adds discrimination (`e30-12q-analysis-mutA.log` in the scratchpad). Reverted with `git checkout --`, `shasum` equal, `git status --short` shows only the QA test file.
- mutation (QA): today's behavior (`If status = triggered Quit` in the poll loop) -> `TestReportsQueuedBehindLostReportsAreNotHeldByThem` red ("each of the three reports read the status once"; `Reads` 30 against 3) and the mid-wait test red, with the implement stage's tests (`e30-12q-analysis-mutB2.log`). Reverted, `shasum` equal.
- green (QA, final tree): `AnalysisTest` 21 of 21 methods (the class has 21 Test methods); `ApproveFlowTest` 7 of 7; `DecisionFlowTest` 5 of 5; `FailTest` 14 of 14; `ci/tier3/approve.test.sh` on a fresh stack `approve_fails=0` (`approve_three_second=58.5`, `approve_queued_queue=... OcuDocket Analysis 0 -`, check 5 200 applied at `approve_queued_seconds=41.044223`, the timeline holds the ended error "it reads closed" at -3.233 s, `approve_minute_task -7.841 -4.841`, check 6 503 `no-outcome` at `approve_late_seconds=49.985567` then settled, `approve_lost_reports=2`); `bash ci/static-checks.sh` rc 0 (a first QA draft that read `$ZHorolog` in the cascade test failed `ci/clock.py check` AD-3 (a); the clock read was removed and the test counts reads). The class-level cascade test is the evidence for the cascade; the tier 3 detector stays printed data (decision (e)).
- web: no change, no web spec ran. `docker compose ls -a | grep ocd-epic-30`: nothing at the end.
- Code review (stage 30.12 cr-1, stack `e3012r`, after the review's patches):
  - `ci/tier3/approve.test.sh` on a fresh stack: `approve_fails=0`, rc 0, 24 PASS, no FAIL (`<tmp>/claude-501/s/808540221120/scratchpad/e30-cr-3012-approve.log`).
    - `approve_three_second=58.5`.
    - Check 5: `approve_queued_queue=OcuDocket Changes 1 ZzApproveSlowReconcile:3; OcuDocket Analysis 0 -`; 200 applied at `approve_queued_seconds=41.055925`, not cut.
    - The timeline holds one ended report, "it reads closed", at -2.050 s, with `approve_minute_task -7.865 -4.865`.
    - `approve_lost_reports=1`: checks 3 to 5 only. The same run's check 6 adds its own ended report, which the old count printed as 2.
    - Check 6: 503 `no-outcome` at `approve_late_seconds=49.997010`, then settled, and its press record reads `applied`.
    - `approve_late_timeline`: `CompleteCall` from 34.975 to 69.981 s and the Approve from 69.988 to 71.232 s, with its wait cut at once (warning at 70.345 s).
    - No report waited its whole wait.
  - `OcuDocket.Test.Product.AnalysisTest` alone on the same stack: 21 of 21 passed, and the class has 21 Test methods. This run covers the issue-scoped counts (`<tmp>/claude-501/s/808540221120/scratchpad/e30-cr-3012-analysis.log`).
  - `OcuDocket.Test.Tier3.Flow.ApproveFlowTest` alone on the same stack, next: 7 of 7 passed, and the class has 7 Test methods. The reworded `AssertAnalysisReported` message passed in each of its callers (`<tmp>/claude-501/s/808540221120/scratchpad/e30-cr-3012-approveflow.log`).
  - `bash ci/static-checks.sh`: rc 0, 45 PASS, no FAIL (`<tmp>/claude-501/s/808540221120/scratchpad/e30-cr-3012-static.log`).
  - `bash ci/tests/python-unit.test.sh`: PASS, 1887 tests, no `FAIL:` or `ERROR:` (`<tmp>/claude-501/s/808540221120/scratchpad/e30-cr-3012-pyunit.log`).
  - The stack was taken down. `docker compose ls -a | grep ocd-epic-30` then printed nothing.
  - `bash -n ci/tier3/approve.test.sh`, `python3 -I ci/clock.py check`, `bash ci/tests/press-deadline-pins.test.sh` (`press_deadline_pins_fails=0`) and `bash ci/tests/issue-calls.test.sh` (`issue_calls_fails=0`): pass.
  - No `mutation:` line is stale. The review's patches add assertions (check 6's press record, the issue-scoped texts) but move no AC's pinning test. The scoped zero counts read the same text forms that the positive counts of the class read green ("The issue <uid> read workflow action triggered after 2 polls", "... did not read workflow action triggered: it reads closed" x3, "of the issue <uid> was not recorded" in `TestACheckedErrorIsReturnedAndWrittenToTheEventLogOnce`).

## Auto Run Result

Status: done
Blocking condition: none

Summary: `Analysis.Report` now waits for "workflow action triggered" only while the issue reads `workflow`; any other status ends the wait at the first read with one logged error naming the status and no report. The timeout case keeps its text. The probe, `AnalysisTest`, `ApproveFlowTest` (`QueueSlowReconcile(count)`, `MarkLog`, `Reports`) and `ci/tier3/approve.test.sh` (check 3 at :58.5, check 5's no-Outcome assert, new check 6 for DW-757, the lost-report counts) pin it. The screen half is split out (Design Notes).

Files: `src/OcuDocket/Product/Analysis.cls` (the fix and docs), `src/OcuDocket/Test/Product/AnalysisProbe.cls` (Statuses, Reads), `src/OcuDocket/Test/Product/AnalysisTest.cls` (three tests), `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls` (helpers), `ci/tier3/approve.test.sh` (checks 3, 5, 6, counts).

Review: 4 layers; patches applied 3 (empty `approve_three_second` fails, an unreadable analysis queue fails check 5, globbing off around `set -- $reports`), all low; deferred none; the rest rejected or closed by design with the reasons in the Review Triage Log. Follow-up review recommended: false.

Verification after the patches: `bash -n`, `ci/static-checks.sh`, `ci/clock.py check`, `press-deadline-pins.test.sh`, `issue-calls.test.sh` pass; `approve.test.sh` on a fresh stack `approve_fails=0` (`approve_three_second=58.5`, check 5 200 applied at 41.07 s, analysis queue empty, check 6 503 at 49.99 s then settled, `approve_lost_reports=2`); python-unit 1887 tests pass. Earlier green and red runs are in Verification. Stack down; `docker compose ls -a | grep ocd-epic-30` prints nothing.

Residual risks: the tier 3 detector of the lost report depends on the product's minute task running in check 3's window (printed, never a failure, decision (e)); hosted behavior is shown only by the lead's release run.

Split (veto window: an AC moved to a not-yet-planned story in the same release, allowed by the plan prompt): the epics' third AC (the screen on a 503 no-outcome, then the true result) and DW-757's "the screen says so" go to a new Epic 30 story ahead of 30.5 (suggested 30.14); see Design Notes "Split". This spec covers the cause (DW-682), red first in the hosted shape, DW-757's real behavior (check 6) and DW-773's notes. No held-file grant is needed. Footprint extensions: `src/OcuDocket/Product/Analysis.cls`, `src/OcuDocket/Test/Product/AnalysisProbe.cls`, `src/OcuDocket/Test/Product/AnalysisTest.cls`, `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls`, `ci/tier3/approve.test.sh` (none held).
