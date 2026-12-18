---
title: "Story 33.6: Find the queued Approve's late answer and make room in the deadline sum"
type: 'bugfix'
created: '2026-12-13'
status: 'done'
baseline_revision: 'ba59910411b38b391792e37ce80c7b0e6632e50d'
baseline_commit: 'ba59910411b38b391792e37ce80c7b0e6632e50d'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred:
  - summary: >-
      The doc comment of ApproveTest's outside-the-wait test still says the room the deadline sum leaves "is 5 s" while its last sentence now reads 50 - 5 - 30 - 5 = 10.
    evidence: |-
      Three layers found it. The orchestrator's grant for src/OcuDocket/Test/Flow/ApproveTest.cls (held by Epic 32, DW-632) is the one comment line, so the second sentence could not be changed here. The assert derives its room from Press.Deadline and follows with no edit.
    location: >-
      src/OcuDocket/Test/Flow/ApproveTest.cls:525
    severity: low
  - summary: >-
      The 50 of ci/tier3/approve.test.sh (the 30 to 50 bound) and ci/tier2/settings.test.sh (deadline=50) is a literal, tied to Press.Deadline by no check.
    evidence: |-
      A next Deadline change leaves both stale by hand; seams.txt and the contract test pin only Press.cls and codes.json. A small static check that reads Deadline from Press.cls would close it.
    location: >-
      ci/tier3/approve.test.sh:258, ci/tier2/settings.test.sh:47
    severity: low
---

<intent-contract>

## Intent

**Problem:** Check 5 of `ci/tier3/approve.test.sh` (an Approve queued behind a reconcile that holds the change item 35 s) answered 503 `no-outcome` at 44.791 s on hosted run 49071062353 (DW-682). The 14 other hosted runs that print it answered 200 in 41.39 to 43.00 s. With `Action.OutsideWait` 4, the cut leaves the queued Approve about 0.15 s of not-cut margin (DW-676). The hosted log cannot say where the time went: check 5 prints only its total. Its "not cut" check also passes when the Approve has not run yet, as it did in the failed run.

**Approach:** First the instrumentation, committed early so the lead's next hosted run explains the late answer. Check 5 prints what the change item's queue held, a watcher's timeline of the queued press (when the Approve started, when its wait started, when the issue left the workflow, when the outcome came), and the message-header timeline with the product's minute task runs. Check 2 prints the same timeline for any Approve over 10 s. The "not cut" check is made falsifiable. Tier 3's log artifact needs a held `ci.yml` edit, recorded as a grant. The diagnosis so far and the size of a `Press.Deadline` 45 to 50 change go to the Planner in Design Notes. That change is not made here.

## Boundaries & Constraints

**Always:** Durations in ObjectScript come only from `OcuDocket.Core.Clock.Ticks()` (through `Press.Since`) (AD-3, `ci/clock.py`). Differences of stored instants (message header times, the task history) are data conversions, never clock reads. Every new SQL statement is constant text with `?` parameters (U-130). Item names come from the `ItemName` parameters (`OcuDocket.Ops.ChangesItem`, `OcuDocket.Ops.AnalysisItem`), passed as `?`. A `%SYS` read saves and restores `$NAMESPACE` (`New $NAMESPACE`), per the pre-write checklist. The new lines print whether check 5 passes or fails. Doc comments state the contract, not history (Rule 14). Check 5's bounds (200 applied, 30 to 45 s, not cut, settled) stay exactly as strict.

**Never:** Do not loosen or skip any check 5 or check 2 assert. Do not change `Press.Deadline`, `Action.OutsideWait`, `Reconcile.Budget`, `Client.Timeout` or any product class under `src/OcuDocket/Flow/*` or `src/OcuDocket/Product/*`. No diagnosis in this story proves a product cause. Do not edit any held file (`held-files.txt`), including `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh`, `ci/tests/tier-checks.test.sh` and `src/OcuDocket/Test/Flow/ApproveTest.cls` (whose `SlowSource` the check queues). Never touch `demo/**`. Never raise the pool size of any item. No hosted run, rerun or push.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Check 5 green | Fresh stack, the queue settled, one slow reconcile queued | Same PASS lines as today, plus `approve_queued_queue=`, `approve_queued_approve_start_seconds=`, `approve_queued_before_wait_seconds=`, `approve_queued_left_workflow_seconds=`, `approve_queued_after_wait_seconds=`, `approve_queued_timeline <offset> ...` lines and `approve_minute_task <start> <finish>` lines | No error |
| Check 5 late (DW-682 shape) | The Approve has not ended when the deadline passes | FAIL lines as today. The "not cut" check FAILS with "the Approve had not ended, so its wait is not known" instead of passing. The timeline lines still print | Exit non-zero |
| Instrumentation broken | The watcher never saw the press record, or printed no end line | FAIL "check 5's timeline was not read: <watcher output head>" | Exit non-zero |
| Check 2 slow Approve | Any of the ten answers in over 10 s | `approve_slow_timeline <n> <offset> ...` lines for that press (the 9-of-10 rule is unchanged) | No new failure |
| Queue not empty | A command other than the slow reconcile is on the change item when it is queued | `approve_queued_queue=` names each class and status | Printed, not a failure |

</intent-contract>

## Code Map

- `ci/tier3/approve.test.sh`: header L2-31 (the prints, L28-31). `session()` L51 (stdin lines into an SC session, `RES` lines out). Check 2 L173-185 (`approve_seconds=` per press). Check 5 L204-220: `QueueSlowReconcile` L205-209, the press L210-212, the 30 to 45 s check L214, `WaitCut(15)` L215-219, `settled 15` L220. The scratch folder `$scratch` L38. `uid()` L69-71.
- `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls` (NOT held; tier 3 class with 5 Test methods): doc L1-31 (names the script helpers L21-27). `LastPressId` L107. `LastPress` L222. `Stage` L292-343 (ends with `^OcuDocketTierApprove("headerMark")`). `QueueSlowReconcile` L357-367: settles the queued Reconciles (`RecomputeTest.Settle`, Reconcile class only), compiles `ApproveTest.SlowSource` and queues it, saves `logMark`. `WaitCut` L369-375: counts the warning "The issue <uid> still reads workflow when" since `logMark`. It is vacuous when the Approve has not run. `Facts` L377-396. `Unstage` L423-445 kills `^OcuDocketTierApprove`.
- `src/OcuDocket/Test/Flow/RecomputeTest.cls` (reuse, read only): `HeaderMark` L396, `LogMark` L412, `Logged` L420, `Settle` L337. `ReconcileTest.Row(uid, fixture)` gives the candidate row (`state`, `issueUid`, `listedAt`).
- `src/OcuDocket/Product/Issues.cls`: `StatusOf(uid)` (SQL read), `#InWorkflow` "workflow", `#Triggered` "workflow action triggered".
- `src/OcuDocket/Store/Press.cls`: `PressedAt`/`EndedAt` are whole-second instants, `Outcome`, `RestsOn` (JSON with `uid`).
- The queued press's chain (read only, the evidence of Design Notes). `Api.Decisions.Pressed` L97-125: `Press.Open` writes the record, then `FindFullName` sends `FullNameLookup` synchronously through the gate, so it waits behind the slow reconcile. Then `CompleteCall` (`Left` = time left), then `Press.Await` (0.2 s polls until whole seconds left < 1). `Flow/CompleteCall.cls` jobs `Api.DecisionsComplete.Run`, which calls `Issues.Complete`. `Product/Analysis.cls` (item `OcuDocket Analysis`, pool 1): `Decided` sends `Approve` async to `OcuDocket Changes`. `Approved`, then `Report`, polls up to `TriggeredWithin` 30 s in the item's own job. `Flow/Approve.cls` `Run` L56-116: Log, `RecordSettled` L99 (the candidate reads settled, then the wait starts), `AwaitAction` L101, Reload, `RecomputeAfter`, Figures, `Fill`. `Flow/Action.cls` `AwaitAction` L168-187: the cut when `Press.TimeLeft(pressed, Deadline) <= OutsideWait`, whole seconds from `PressedAt`, checked every 0.2 s.
- Message header facts, measured on stack `ocd-epic-33-e33d6`: a request's `TimeProcessed` is its completion time. On the pool-1 items, a command starts at max(its `TimeCreated`, the previous command's completion). `FullNameLookup` and `Approve` bodies are persistent (`OcuDocket_Flow.FullNameLookup.Target` and `OcuDocket_Flow.Approve.PressId` hold the press id; `Analysis.NamedPress` reads `OcuDocket_Flow.CompleteCall` the same way).
- The product's minute task: `%SYS.Task` id of `SC.Tasks.MasterTask` (named `SC_MasterTask`, runs every minute at :00). Its runs are in `%SYS_Task.History` (columns `Task`, `LastStarted`, `LastFinished`, local `$H`). Convert with `$System.Util.LocalWithZTIMEZONEtoUTC`. It runs in `%SYS`.
- `ci/tier.sh` L367-370 runs each script with `OCD_TIER_STACK`, `OCD_TIER_URL`, `OCD_TIER_ROOT`. Not changed.
- `.github/workflows/ci.yml` L95-107 (tier 2's tee and upload, the pattern) and L182-184 (tier 3's step). HELD by Epic 18. `ci/tests/package-files.test.sh` L536-560 pins both. HELD.

## Tasks & Acceptance

**Execution:**
- [x] `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls`. The class doc L21-27 names the new helpers.
  - (a) `QueueSlowReconcile`: after the settle and before the queue, save `^OcuDocketTierApprove("queueMark")` = `RecomputeTest.HeaderMark()` and `("pressMark")` = `LastPressId()`. For each of the two items (Changes, Analysis), write one line `RES queue <item> <n> <class>:<status>,...`: the message headers whose `TargetConfigName` is the item and whose `Status IN (1, 2, 3)`, in ID order. Keep `RES queued ok|<error>` unchanged.
  - (b) New `Watch(n As %Integer, seconds As %Integer = 75)`. It polls every 0.1 s for at most `seconds`, timed by `Core.Clock.Ticks()`. Its zero is the first poll that sees the press record of decision n: a record with ID > `pressMark` whose `RestsOn` holds the decision's uid. It writes `RES watch press 0.000 <id>`, and the first offset (3 decimals) of each of these:
    - `approve-start`: a header of `OcuDocket.Flow.Approve` to the Changes item with ID > `queueMark` and Status in (3, 9).
    - `settled`: the candidate row reads settled, which is when the wait starts.
    - `left-workflow <status>`: the issue's status is no longer `#InWorkflow` after it was. If it never read workflow, it writes `left-workflow-unseen <status>` at the first read.
    - `outcome <outcome>`: the press record holds an outcome.
    - `closed`: the issue reads closed.
    It stops once `outcome` and `closed` are seen, or at `seconds`, and then writes `RES watch end <offset>`. A read that throws writes `RES watch error <text>` and goes on.
  - (c) New `Timeline(uid As %String)`. It finds the newest press record of the uid and its `FullNameLookup` header (the body's `Target` = the press id). Its `TimeCreated` is zero, right after the record's write. For each header to or from the Changes or Analysis item created from zero minus 40 s up to the completion of that press's `Approve` (body `PressId`; else zero plus 60 s), in ID order, it writes `RES line <created offset> <completed offset> <source>-><target> <class short name> s<status>`. It then switches to `%SYS` (`New $NAMESPACE`) and writes `RES task <start offset> <finish offset>` for each `SC.Tasks.MasterTask` run that started in the same window, on the same UTC scale.
  - (d) `WaitCut`: when the decision's newest press record holds no outcome, write `RES cut ?` (unknown, a failure for the script). Otherwise the count is unchanged.
- [x] `ci/tier3/approve.test.sh`.
  - Header comment: the new prints and their meaning. "Before the wait" means from the Approve's start to the candidate reading settled. "After the wait" means from the issue leaving the workflow to the outcome on the record. Times are seconds after the press's first command.
  - Check 2: for each press whose seconds exceed 10, print `approve_slow_timeline <n> <line>` for each `RES line`/`RES task` of `Timeline(<uid>)`.
  - Check 5: from the `QueueSlowReconcile` output, print `approve_queued_queue=<item> <n> <classes>; ...`. Just before the press, start `Watch(15)` in an SC session in the background, writing to `$scratch/watch.out` (`... & watcher=$!`). After the answer, `wait "$watcher"`. Print `approve_queued_approve_start_seconds=`, `approve_queued_before_wait_seconds=` (settled minus approve-start), `approve_queued_left_workflow_seconds=`, `approve_queued_after_wait_seconds=` (outcome minus left-workflow), and `approve_queued_outcome_seconds=`. Use `-` for a missing event. Then print `approve_queued_timeline <line>` for each line of `Timeline(<uid 15>)`.
  - FAIL "check 5's timeline was not read: <first 300 characters of watch.out>" when `watch.out` has no `RES watch press` or no `RES watch end`. The existing `cut` check now fails on `?` (its text names the unknown wait).
  - All new prints come before `approve_fails=`, whether check 5 passed or failed. The cleanup trap stays the same, and the background watcher is waited for before the trap can run (`wait` with the pid).
- [x] `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh` (done in part B: Epic 18 merged, both files are free).

**Acceptance Criteria:**
- Given a fresh uncapped throwaway stack of the changed tree, when `approve.test.sh` runs the way `ci/tier.sh 3` runs it, then:
  - `approve_fails=0`.
  - The log holds every new check 5 line with numbers.
  - The timeline shows the slow reconcile completing 34.9 to 35.3 s after zero, `CompleteCall` and the `Approve` after it, and at least one `approve_minute_task` line.
  - `approve_queued_seconds` stays within 0.5 s of the pre-change local values (41.025 and 41.050 s), so the watcher does not move the path (DW-682, DW-676: the hosted run will print the same lines).
- Given the mutation "`QueueSlowReconcile` queues the slow reconcile twice", applied to the stack copy only, when check 5 runs, then:
  - The queued Approve answers 503.
  - The "not cut" check FAILS on `?`, where the unchanged `WaitCut` passes it.
  - `approve_queued_queue=` and the timeline show the second reconcile ahead of the Approve.
- Given the mutation "`Watch` writes no `RES watch end`", when check 5 runs, then the script FAILS "check 5's timeline was not read".
- Given `OcuDocket.Test.Tier3.Flow.ApproveFlowTest`, when the whole class runs alone on a fresh stack, then its 5 methods pass (E16 B-1).
- Given the measured values of the runs above, when the implement stage finishes, then they are recorded under Verification. Once the lead's hosted run has printed them, the Design Notes' diagnosis is completed from them, and that is the epics' second Given.

**Execution, part B (added by the lead 2026-12-13 from the Planner's ruling `answers-2026-12-13b.md`, relayed by the orchestrator: Press.Deadline 45 to 50 APPROVED for DW-676; DW-682 stays open and escalated):**
- [x] [Planner] `src/OcuDocket/Flow/Press.cls:13`: `Parameter Deadline = 50`. Its doc comment carries the basis (Story 3.5's rule, Planner condition 3): the sum 5+30+5+4 = 44 under 50; the cut at 46 - phi s against the status leaving at 40.04-40.06 s (Story 33.1 review probe); hosted check 5 at 41.39-43.00 s in 14 runs (this spec's Diagnosis 1); 50 + 10 <= 60 at the gateway. 50 is the ceiling: the 10 s rule is not relaxed and the gateway's 60 s is not changed (condition 5). `Action.OutsideWait` stays 4.
- [x] [Planner] Every pinned 45 changes with it (condition 2), from this spec's "Deadline change size" inventory: `ci/seams.txt:49`; `ci/tests/signature.test.sh:132` (its mutant); `ci/tests/contract-step-2a.test.sh:320-324` and its mutant at `:423`; `ci/tier3/approve.test.sh` header L25 and the `30 <= x <= 45` bound at :214 (becomes 30 to 50; condition 7: check 5 keeps printing its time and timeline, a 503 stays a failure); `ci/tier2/settings.test.sh:39,47`; the message texts in `src/OcuDocket/Test/Api/StripAreaTest.cls:386` and `DecisionsAreaTest.cls:556`; `contract/codes.json:48` (public text: "the press deadline of 50 seconds ..."); `src/OcuDocket/Test/Flow/ApproveTest.cls:531` comment `45 - 5 - 30 - 5 = 5` becomes `50 - 5 - 30 - 5 = 10` (comment ONLY: orchestrator grant), and any assert there that derives from `Deadline` follows by itself (check it; never change an assert in ApproveTest beyond the comment — if one needs a change, HALT `blocked` naming it); `web/src/app/shell/press-lock.ts:3` comment "the server's 45 s press deadline" becomes 50 s (comment only; `PRESS_LIMIT_MS = 65_000` stands; condition 1). Grep again after the edits (`Deadline`, `45 s`, `45-second`, `45 seconds` near press/deadline across `src/ ci/ web/src contract/ docs/ mcp/`) and change any pin the inventory missed; list each in the spec. Never edit `demo/**` (proxies unchanged, condition 8) or any planning artifact (the lead amends the spine, addendum and epics.md, condition 4).
- [x] [Planner] Condition 6, a new rule test pinning the second inequality: in `src/OcuDocket/Test/Flow/ReconcileRulesTest.cls` (beside the sum pin), the earliest cut `Press.Deadline - Action.OutsideWait - 1` is later than the worst-case status leave `35 + 5` s (the slow reconcile's hold and the decision call), each read from its parameter where one exists (name the literal ones and why), so a later change to either constant goes red; demonstrate the mutation (e.g. `OutsideWait = 10` or `Deadline = 45` turns it red) and write its `mutation:` line. Closes DW-681's gap (only the sum was pinned).
- [x] [Planner] DW-682 investigation (no product change in this story unless the cause is proven; a product cause goes to the lead for the orchestrator and the Planner): the Planner's observations — the slow Approve of check 2 less the run's ordinary Approve is a CONSTANT 25.45-25.65 s across 49071062353, 49035109614, 49042311376, 49059595246, though the slow Approves began 2.6-7.1 s after the minute boundary (inference: a fixed timeout early in the Approve that starts next, e.g. a product call ending at its 30 s limit less its usual 4-5 s); the Approve running ACROSS the boundary was normal each time; the failed press does NOT fit the boundary (command ~06:09:49-57, boundary 06:10:00, settle ~43 s late). The stall never appeared before run 48681773968 (head e967d116, ci-check/epic17-run-1); the previous run 48681122072 (head 9f466039) had none. Between their merge-base 9f44fa95 and e967d116 Epic 17 changed `src/OcuDocket/Flow/{CompleteCall,Lists,Reconcile,Shape}.cls`, `Product/{Analysis,Issues,Production}.cls`, `Store/Press.cls`, `Text/Log.cls`, and `Test/Tier3/Flow/{ApproveFlowTest,ConfirmFlowTest,ReconcileTest}.cls` (notably 60a36e7c "settle the tier 3 candidates before the first Approve or Confirm", 1c6ed398 "analysis restart ... tier 3 staging"). Read that diff (`git diff 9f44fa95 e967d116 -- src/`), look for a call with a ~30 s timeout early in an Approve (or in the tier 3 settle) that these commits added or changed, and record the finding under Design Notes ("DW-682 lead"), as measured fact or labelled inference. If the hosted logs of those runs hold message headers or timings that settle it, read them (`gh run view <id> --log`, read-only).
- [x] [Orchestrator] Tier 3 keeps its stack log as an artifact on failure, as tier 2 does (AC 1's second half): Epic 18 has merged and `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh` are now free and Epic 33's. Apply the diff this spec's Design Notes recorded under "Needs held-file grant: .github/workflows/ci.yml: job tier3" (the tier 3 step gains `shell: bash` and `| tee "$RUNNER_TEMP/tier3.log"`; a last step "Upload the tier 3 log" copied from tier 2's, failure-gated with the count gate) and its pin in `ci/tests/package-files.test.sh` (the `tier3_run` pin accepts the tee line under `shell == "bash"`; a check that the job's last step is that upload; one workflow mutant "tier3 with no upload on failure"; the header comment). Re-read both files first: Epic 18's merge changed them (its `demo-tier1` job and the one-job-per-test-file check); keep every existing check green. Run `bash ci/tests/package-files.test.sh` and `bash ci/static-checks.sh`.

### Review Findings

Code review stage `33-6-cr-1` (2026-12-13). Tier full-opus, four layers (blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). Diff: step 1 `ab4fa911..9cb6af0f`, part B `ba599104..` with the working tree, and QA's untracked `ci/tests/press-deadline-pins.test.sh`. The Epic 18 merge 03418741 is excluded. 38 findings, grouped into 27 entries: high 0, medium 1, low 23, false 3. Four entries are patched, one is deferred and 22 are rejected.

The Planner's conditions (`answers-2026-12-13b.md`): 1, 2, 3, 5, 6, 7 and 8 are met in the code. Condition 4 is the lead's. The spine rows and `epics.md` carry the marker. Addendum E-146 waits for Epic 32's hold, and its text is given below.

DW-689 is closed by QA's static pin. It needs the file committed and the lead's adjudication: `resolved-by` this story.

- [x] [Review][Patch] `Timeline` treats the header's `TimeProcessed` as a completion time, but the product stamps it at every status change (`Ens.Queue.EnQueue`, `Ens.MessageHeader.SetStatus`). Two effects: a queued or delivered line showed a "completed" offset, and a press whose Approve was still queued or running ended the window at that Approve's queueing time instead of zero + 60 s. That cuts off the late tail in exactly the case check 5's timeline exists for. Medium (edge-case-hunter). [src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls:586-596] Fixed: the window ends at the Approve's `TimeProcessed` only when its status is 9. The doc and the script header call the second time `<changed>`: the last status change, which is the completion when s9.
- [x] [Review][Patch] The minute task's times are whole seconds of the task history (local `$H`), printed with three decimals against a fractional zero. The header now says so, so that nobody reads them to the millisecond. Low (blind-hunter). [ci/tier3/approve.test.sh:33-36, `Timeline` doc]
- [x] [Review][Patch] The header of `press-deadline-pins.test.sh` says the literals sit in places that "cannot read" `Press.Deadline`, but the two `.cls` messages could read it. Low (blind-hunter, acceptance-auditor). [ci/tests/press-deadline-pins.test.sh:2] Now "do not read".
- [x] [Review][Patch] The doc of `TaskRuns` said a run that has not finished "reads 0 or empty in the history". Measured in this pass (Verification below): a run still going has no history row. A probe read at about 38 s did not list the run from 35.802 to 39.802 s that the script's later read listed. The doc now says so. Low (blind-hunter, edge-case-hunter). [ApproveFlowTest.cls:529-532] Listing an in-progress run from the `%SYS.Task` row would add a branch, so it is not done: the script reads the timeline after the Approve's outcome, and that read held the run.
- [x] [Review][Defer] The instruments' scope is fixed by Tasks (b) and (c): `Watch` stops at 75 s, `Timeline` falls back to zero + 60 s, and neither prints the event log. So a check 5 failure whose Approve ends after 75 s is cut short (decision 15 of run 49071062353 settled about 86 s after its press). The `Analysis` error "did not read workflow action triggered within 30 seconds", which would confirm the DW-682 lead, is not in the hosted log either. [ApproveFlowTest.cls `Watch`, `Timeline`] — deferred: by-design, spec-bound (blind-hunter, acceptance-auditor); ledger DW-690. The message headers already show which item held the Approve.

Rejected:
- low: `TaskRuns`' two statements and `Watch`'s approve-start count (and its `SqlRow` read) do not check `%SQLCODE`/`found`, so a statement that fails to prepare reads as "nothing happened" (blind-hunter, edge-case-hunter, verification-gap). These are constant statements against the pinned image, and every run so far measured them working. The fix adds guards. The loss is also visible: a window of over 80 s with no `approve_minute_task` line cannot happen.
- low: check 5 does not fail when `Timeline`, `TaskRuns` or a watcher event loses its data (verification-gap). This is spec-bound: the Matrix fails only on the watcher's missing `press`/`end` lines. The first review pass decided this ("a new red source in a flake story from data-only lines is not wanted").
- low: a non-run row of the task history with `LastStarted` 0 would end `TaskRuns`' scan (edge-case-hunter). The history of `SC.Tasks.MasterTask` holds such a row only when the task is created, deleted or reconfigured, which no test does. The fix adds a branch.
- low: the watcher's zero may be late by the session's start (blind-hunter, edge-case-hunter, verification-gap). The first review pass decided this. The timeline lines, on the header clock, let a reader measure the lag (approve-start against the `Approve` line).
- low: the pin test does not cover the comment literals (`settings.test.sh` header, `approve.test.sh` "30 to 50 s", `press-lock.ts`, the basis in `Press.cls`) (blind-hunter, edge-case-hunter, acceptance-auditor). 50 is the ceiling (condition 5), so another change is unlikely, and the fix adds checks. DW-689 named the bound and `deadline=`, which are pinned.
- low: the message literals could be derived from the parameter instead of pinned (blind-hunter). DW-689 accepted a static pin. Deriving them changes two Api test classes for message text only.
- low: two `Parameter Deadline` lines give an empty reason (blind-hunter, edge-case-hunter). A duplicate parameter does not compile.
- low: the `ApproveTest` comment still says "is 5 s" (blind-hunter, edge-case-hunter, acceptance-auditor). This is DW-688, terminal and held by Epic 32.
- false: `Watch`'s approve-start counts any `Approve` after `queueMark` (edge-case-hunter). In check 5 the only Approve sent after `queueMark` is decision 15's, and `QueueSlowReconcile` sets the mark unconditionally before the press.
- low: `WriteQueue` could print a partial count if a fetch fails partway (edge-case-hunter). Theoretical, and the fix adds a branch.
- low: an empty `cut` prints "its wait was cut: " (edge-case-hunter). The run is red either way, and the fix adds a branch.
- low: an applied answer near the deadline can take up to Deadline + 2 s on curl's clock, past the bound of 50 (edge-case-hunter). The bound is the Planner's condition 7 (30 to 50, never looser).
- false: the watcher's polling slows the press (edge-case-hunter). The values measured with the watcher (41.13, 41.05, 41.02, 40.99 s) are within 0.1 s of those without it (41.03, 41.05 s).
- low: the background watcher outlives a killed script (edge-case-hunter). It is bounded at 75 s, it only reads, and the trap is the spec's.
- low: a renamed parameter reads empty in the new rule test (edge-case-hunter). The first review pass decided this: a rename breaks the compile of the classes that reference it.
- false: the rule test's 40 s sits below the measured leave of 40.04 to 40.06 s (edge-case-hunter). The parameters are whole seconds, so the pin passes only with an earliest cut of at least 41 s, which is after the measured leave.
- low: `WaitCut` accepts any outcome, including `failed` by `EndUnmadeCall` (verification-gap). The run stays red on "answers 200 applied", and what a refused outcome should mean here is not specified.
- low: `mutation:` lines for AC 1, AC 4 and AC 5 are missing, and those for AC 2 and AC 3 were taken at Deadline 45 (verification-gap). AC 1, 4 and 5 are recorded runs and a document, not assertions. Part B did not change the code that pins AC 2 and AC 3 (`WaitCut`, the "not cut" and "not read" checks). Under queue-twice the Approve starts after about 70 s, past 50.
- low: the pin test is untracked, and the DW-689 records disagree (verification-gap, acceptance-auditor). That is bookkeeping: the lead commits QA's file and adjudicates DW-689.
- low: addendum E-146 is not amended, and its text is not in the spec (acceptance-auditor). The fix is the lead's, in a planning file held by Epic 32. Proposed text, to append to E-146 after Story 33.1's sentence: "[AMENDED 2026-12-13, Story 33.6, Planner ruling under delegation: DW-676] The press deadline is 50 s (it was 45 s in the measurements above). The sum 5 + 30 + 5 + 4 = 44 s stays under 50. The earliest cut of a wait (50 - 4 - 1 = 45 s after the record's write, in whole seconds) is later than the status leave at 40.04 to 40.06 s. Hosted check 5 answered in 41.39 to 43.00 s in 14 runs, and 50 + 10 = 60 at the gateway, so 50 is the ceiling."
- low: AC 2's "where the unchanged `WaitCut` passes it" was not shown by a run (acceptance-auditor). Hosted run 49071062353 (Diagnosis 1) is that evidence.
- low: the intent block still reads 45 and forbids the part B files (acceptance-auditor). The intent is frozen, the Change Log records part B, and the fix would edit the spec.

## Spec Change Log

- 2026-12-13, lead: part B added to Tasks & Acceptance after step 1's finalize (9cb6af0f): the Planner's ruling `answers-2026-12-13b.md` APPROVED `Press.Deadline` 45 to 50 for DW-676 with eight conditions (each cited in the part B items); DW-682 stays open and escalated, its investigation lead (what merged before run 48681773968) added; Epic 18 merged (integrated forward at 03418741), so the tier 3 stack-log artifact (`ci.yml`, `package-files.test.sh`) is now this story's. Status reset to `in-progress` for the part B implement pass. The planning-text amendments (spine Conventions rows, addendum E-146, `epics.md`, Planner condition 4) are the lead's.

## Review Triage Log

### 2026-12-13 — Review pass
- verdicts: 32 findings (the rows below group findings that share a claim) — high 0, medium 2, low 24, false 6, maybe-false 0. Patched: the medium (wait order, two findings) and the low findings on `TaskRuns`, `watched` and the slow loop; every other row is rejected with its reason.
- findings:
  - `[low]` `[patch]` Blind: an unfinished minute task run reads `LastFinished` 0, which `TaskRuns` converted to a bogus finish — `TaskRuns` now treats 0 and empty as unfinished (the history's own doc says 0 means never finished).
  - `[low]` `[reject]` Blind: `WaitCut`'s Catch turns a read error into `?` — a read error leaves the outcome unknown, so `?` is true; the failure is loud and no wrong pass is possible.
  - `[low]` `[patch]` Blind and Edge: `TaskRuns`' Catch is silent — it now writes `RES error task history <text>`, which the script prints as an `approve_queued_timeline` line.
  - `[low]` `[reject]` Blind: `session` filters `watch.out` to `RES` lines, so a Watch compile error is not shown — the check still fails loud ("timeline was not read: ") and the message names the missing lines; a fix would change the shared `session` helper.
  - `[low]` `[reject]` Blind: the spec's `Auto Run Result` still reads ready-for-dev — written at finalize.
  - `[low]` `[patch]` Blind and Edge and VerGap: the `approve_slow_timeline` loop never ran — run once with the threshold changed to 0 on the stack copy (544 lines printed); recorded as a mutation line.
  - `[low]` `[patch]` Blind and Edge: header comment garbled and `left-workflow-unseen` read as `-` — the comment is rewritten and `watched` accepts the `-unseen` suffix.
  - `[low]` `[reject]` Blind: `PressOf` matches the record by the JSON prefix — it fails loud (`?`, no press), and the pattern was measured on every run; parsing every record per poll would cost more.
  - `[low]` `[reject]` Edge: no ready signal before the press — a wait would move the path under test; the offset difference was measured at 0.08 s and the header says so (VerGap and Intent raise the same).
  - `[low]` `[reject]` Edge: approve-start reads Status 3 and 9 only, and the queue lists 1 to 3 — the spec fixes both sets; a suspended or errored Approve is not the shape under study.
  - `[low]` `[reject]` Edge: Watch waits the full 75 s when the issue never closes — only on a failing run, and bounded.
  - `[false]` `[reject]` Edge: `between()` on an empty value — `watched` prints `-` when the event is absent and never prints an empty value.
  - `[medium]` `[patch]` Edge and Intent: `wait "$watcher"` before `WaitCut` lets the Approve end inside the 75 s window, so the matrix's `?` was reached only with a three-fold queue — the wait now follows the "not cut" check; the queue-twice mutation then goes red on `?` as AC 2 states.
  - `[low]` `[reject]` Edge: the watcher's zero is not the first command — already stated in the header (up to a quarter second).
  - `[false]` `[reject]` Edge: claim that queue-twice fails on `?` — true only after the patch above; the patched run shows it.
  - `[low]` `[reject]` VerGap: `Timeline` failures print an error line but fail nothing — the matrix names only the watcher as a failing instrument; a new red source in a flake story from data-only lines is not wanted, and the error is printed.
  - `[low]` `[reject]` VerGap: the helpers `Seconds`, `Stamp`, `Since`, `Offset` have no unit test — each run cross-checks them against the watcher's offsets (0.1 to 0.25 s), a sixth test method would need a stack.
  - `[low]` `[reject]` VerGap: AC 1 and AC 4 have no mutation line — AC 1 is a run with recorded values and AC 4 is the class run; neither is an assertion in changed code. The `RES watch press` half of the "not read" check is the same grep as the one mutated.
  - `[low]` `[reject]` VerGap: `Watch` and `WaitCut` read the marks of another session — the only caller sets them in order; `Unstage` kills the whole global.
  - `[low]` `[reject]` VerGap other findings (WaitCut catch, PressOf prefix, header text) — as above.
  - `[false]` `[reject]` Intent, divergence 1 to 5 (readings A2, B2, C1, D2, E2): descriptive; the diff matches the spec's own readings, the hosted shape cannot be reproduced locally (stated in Design Notes), and the log artifact is the recorded grant. Rows for the six items of that report share this verdict.

### 2026-12-13 — Review pass (part B)
- verdicts: 21 findings — high 0, medium 0, low 15, false 6, maybe-false 0. Patched: two tier 3 workflow mutants and the missing mutation lines. Deferred: one group (the stale ApproveTest comment) and one literal-not-tied finding.
- findings:
  - `[low]` `[defer]` Blind, Edge and VerGap (one root cause): the ApproveTest doc comment still says the room "is 5 s" beside the changed "= 10" — the file is held (Epic 32) and the grant is the one comment line; recorded in `deferred:`.
  - `[low]` `[reject]` Blind: the new `Press.cls` doc comment carries measurements — the Planner's condition 3 requires the basis written in that comment; the "46 less the fraction" and the test's 45 are the same cut (earliest at 45).
  - `[low]` `[reject]` Blind: the rule test's literal 5 and its claim — the same literal as the sum test, stated in the doc comment; no parameter exists.
  - `[low]` `[patch]` Blind and VerGap (one root cause): no mutant for tier 3's `shell: bash`, the tee line or the cancelled gate — `package-files.test.sh` gained "the tier 3 step without shell bash" and "the tier 3 upload that skips a cancelled job", both red as expected (74 PASS lines).
  - `[low]` `[reject]` Blind: the `package-files.test.sh` header line is long — it extends tier 2's existing line; no harm.
  - `[low]` `[reject]` Blind: planning documents still say 45 — the spec assigns spine, addendum and `epics.md` to the lead (Planner condition 4).
  - `[low]` `[reject]` Blind: check 5's upper bound 50 has no margin — condition 7 fixes the bound at 30 to 50; the printed time and timeline stay.
  - `[low]` `[reject]` Edge and VerGap: `ApproveTest`'s assert `seconds < room` loosens from 5 s to 10 s with the Deadline — the spec states that assert derives from `Deadline` and is not edited; the grant is a comment only.
  - `[false]` `[reject]` Edge: the `Press.cls` comment omits the 44.791 s run — DW-682 stays open in the spec, the Auto Run Result and the ruling; a deadline comment is not its ledger.
  - `[low]` `[defer]` VerGap: the 50 in `approve.test.sh` and `settings.test.sh` is a literal tied to nothing — pre-existing shape; recorded in `deferred:`.
  - `[low]` `[reject]` VerGap: `$Parameter` of a renamed parameter reads empty and counts as 0 — the sum test beside it has the same property and a rename fails to compile elsewhere; four extra asserts are more than a direct fix.
  - `[low]` `[patch]` VerGap: no `mutation:` line for the seams, contract, bound and artifact pins — written under Verification (recorded runs of the retargeted mutants and the bound's arithmetic).
  - `[false]` `[reject]` Intent, divergences 1 to 5: descriptive; the diff matches the Planner's items, and the hosted answer time shows only on the lead's hosted run, as the spec states.

## Design Notes

**ADs:** AD-3 (durations from `Ticks()`, instants only from `Clock.Now()`; stored instants are converted, never read from the clock). AD-7 (the reconciler, commands one at a time). AD-9/AD-10 (the order of events in a decision; one command at a time to one item: the queued `FullNameLookup`, `CompleteCall` and `Approve` wait behind the reconcile). AD-14 (the contract: check 5's 200/503 answers are unchanged). AD-22 (tier 3 runs `ci/tier3/*.test.sh` on a `ci/stack.sh` stack). AD-28 (one item shape). The spine Conventions rows "Step 2a calls and the press deadline" (45 s, whole seconds from `Clock.Now()`, 10 s under the gateway's 60 s, `PressTest`, `PressLock` 65 s) and "Reconcile bounds" (5 + 30 + 5 + `OutsideWait` under 45). This story changes no AD and no Rule. The instrumentation is test code.

**Diagnosis so far (DW-682; measured unless labelled).**

1. **Hosted check 5.** The hosted runs that print `approve_queued_seconds` all ran with `OutsideWait` 3. They are 48123681255 41.401, 48419842525 42.999, 48521378663 41.793, 48648929024 41.798, 48681122072 42.994, 48681773968 41.392, 48693836998 41.793, 48747915265 41.595, 48874600756 41.798, 48951703566 41.800, 49035109614 42.794, 49042311376 42.601, 49051474980 41.798 and 49059595246 41.791: 14 green, 41.39 to 43.00 s. Run 49071062353 took 44.791 s and answered 503. The values sit on a 0.2 s grid (`Press.Await`'s poll).
   - In all 14 green runs, decision 15 read settled and closed with its entry 0.2 to 0.6 s after the answer, at the first `settled` try.
   - In 49071062353 it took 41.2 s (06:09:59.16 to 06:10:40.37, about 15 tries). On that run, "its wait was not cut" passed at 06:09:59.56, but `WaitCut` counts a warning that the Approve writes only when it runs. **Inference:** the Approve itself ran late, or was held well past the deadline. This is not only after-wait work running about 2 s long. Which one cannot be told from the log, so the check 5 timeline comes first.
2. **Local reproduction.** Throwaway stack `ocd-epic-33-e33d6`, this tree (`OutsideWait` 4), uncapped; torn down. Two runs, the second with the pack list wiped first, so that Stage's settle recreates it as on hosted (stage 132 s, ending at :04 after a minute boundary, as hosted): 41.050 and 41.025 s, not cut, settled at once.
   - The message headers of run 1 decompose it:
     - The press record is written and `FullNameLookup` sent at 0.
     - The slow reconcile holds the change item until 34.96 s after the lookup's creation. The lookup and `CompleteCall` complete at 35.00 s.
     - The product resumes `OcuDocket Analysis` and the `Approve` is queued at 35.01 s, then runs 6.05 s, to 41.06 s.
     - The press answers at 41.05 s on the curl clock.
   - Story 33.1's probe measured the status leaving at 40.04 to 40.06 s, so the after-wait work is about 1.0 s locally. On hosted it is 1.5 to 3.0 s (inference from the 41.4 to 43.0 s totals, and 33.1's hosted 3.83 s outside the wait).
3. **The 33 s Approve.** In 10 of 10 hosted runs since 48681773968 (Dec 11), the 8th or 9th of check 2's ten Approves took 31.65 to 33.63 s (the others 6.4 to 8.3 s): 31.649, 32.183, 31.877, 32.344, 32.073, 33.630, 33.043, 32.070, 32.597, 33.554. None did in the 5 earlier runs that print `approve_seconds`.
   - It came with Stage's `SettleCandidates` (Stage 58 to 62 s before, 116 to 124 s after).
   - It begins 61.6 to 65.1 s after Stage ends. Stage ends 0.8 to 6.8 s after a minute boundary in all 15 runs, so the slow Approve starts 2 to 7 s after the next one.
   - The product's `SC.Tasks.MasterTask` runs every minute at :00. On the local stack it took 0 to 3 s per run, and the two Approves that crossed the boundary took 6.32 and 6.47 s against 6.06 to 6.15 s. There was no stall.
   - **Inference:** a product-side stall of about 25 s near a minute task run on hosted, where the tier 3 classes have left more issues and analyses before the script. It was not reproduced locally. Which item it holds (the change item behind a reconcile's product call, `OcuDocket Analysis` (pool 1), or the product's own call) is unknown. The check 2 slow-Approve timeline will show it.
4. **Can it overlap check 5's recompute?** Yes, in principle. The press window is 45 s, so it always holds or abuts a minute boundary, and a stall that reaches 35 to 45 s after the write delays the queued Approve. In 49071062353 the press was at 06:09:14.4 and the window ended 06:09:59.4. The boundaries 06:09:00 and 06:10:00 lie 14 s before it and 0.6 s after it. **Inference:** the 41 s late settle fits a stall around 06:09:50 to 06:10:35, but this is not shown.
5. **DW-676, the shortage.** The cut fires when 45 − (whole seconds since `PressedAt`) ≤ `OutsideWait`. That is 41 − φ s after the write with `OutsideWait` 4, where φ is the write's fraction of a second. The status leaves at 40.04 to 40.06 s, so the wait is cut when φ > about 0.95. **Inference:** about 1 run in 20 fails check 5's "not cut" assert. With `OutsideWait` 3 the margin was at least 0.94 s.
   - The answer must come by 45 − φ s. The path needs 35 (Budget + Timeout hold) + about 5 (the product's status change) + after-wait work (hosted up to about 3 s) + 0.2 (the poll), which is about 43.2 s. That is at most 0.8 s from the deadline when φ is near 1.
   - `ReconcileRulesTest` (a) (5 + 30 + 5 + `OutsideWait` < 45, i.e. 44 < 45) does not count the whole-second loss of up to 1 s.
   - **Conclusion so far:** no fault is shown in the code path. On hosted the sum leaves no room, so the expected direction is the Planner's: `Press.Deadline` 45 to 50.
   - Counting the cut and the deadline from the write instant with fractions would recover up to 1 s. That is a spine change (whole seconds) and a product call, recorded here for the Planner only.

**Why this plan is step 1 alone:** the cause of the 503 (a stall, or after-wait work) and of the 33 s Approve cannot be told without the hosted timeline. Both did not reproduce on two local runs. Per the lead's order, this spec implements the instrumentation and the falsifiable "not cut" check. The lead re-plans or extends it with the hosted timeline and the Planner's answer.

**Deadline change size (for the Planner):** `Press.Deadline` 45 to 50, not made here.
- **Code.**
  - One holder: `src/OcuDocket/Flow/Press.cls:13`.
  - Readers that follow it with no edit: `Press.cls:25,44,60`, `Flow/Action.cls:176-177` (the cut moves to 46), `Api/Decisions.cls:115`.
  - Comments that name the deadline without the number need no edit.
  - `web/src/app/shell/press-lock.ts:3`: its comment names "45 s" (the value `PRESS_LIMIT_MS = 65_000` stands).
- **Tests and checks that must change.**
  - `ci/seams.txt:49` (`Parameter Deadline = 45;`, read by `ci/signature.py` in `ci/static-checks.sh`).
  - `ci/tests/signature.test.sh:132` (its mutant names 45 and edits it to 55).
  - `ci/tests/contract-step-2a.test.sh:320-324` (g) forces `contract/codes.json`, and its mutant at `:423` edits `Deadline = 45` (it would exit "occurs 0 times").
  - `ci/tier3/approve.test.sh:214` and header L25 (`30 <= x <= 45` and its text).
  - `ci/tier2/settings.test.sh:39,47` (`deadline=45`).
  - Message texts "45-second deadline" in `src/OcuDocket/Test/Api/StripAreaTest.cls:386` and `DecisionsAreaTest.cls:556` (assert `< 10` s unchanged).
  - `src/OcuDocket/Test/Flow/ApproveTest.cls:531` comment `45 - 5 - 30 - 5 = 5` (held by Epic 32).
- **Tests that read the parameter and follow with no edit.**
  - `PressTest.cls:59-66`: 50 + 10 ≤ 60 holds exactly, with no slack. 50 is the largest deadline the 10 s rule allows.
  - `PressTest.cls:267`.
  - `ReconcileRulesTest.cls:137-146` (44 < 50).
  - `ApproveTest.cls:488-519,550-554,887`. The slow-reconcile method runs about 5 s longer (inference).
  - `MinimumDaysTest.cls:560`.
- **Public text.** One line: `contract/codes.json:48` ("the press deadline of 45 seconds ... at least 10 seconds under the web gateway's 60 seconds"). README, `docs/`, the screen catalogs and the MCP texts state no 45.
- **Planning text** (the lead's):
  - Spine Conventions rows at `ARCHITECTURE-SPINE.md:547` (45 s) and `:551` ("under the 45 s press deadline").
  - Architecture `addendum.md:264` (E-146, "45 - 3 = 42 s", "45 s press deadline").
  - `epics.md:4600,4601,5825,7761,7779`.
  - The PRD and UX state no 45 (only the 10 s result and the 65 s limit).
- **Gateway and proxies.**
  - No `CSP.ini` in the repository. `PressTest` reads the instance's own, 60 s, the image default (inference).
  - The demo host's `demo/caddy/Caddyfile` (Epic 18, read on `OCD-epic18` f0031126): `response_header_timeout 90s` / `read_timeout 90s` at L98-99, 113-114, 128-129 and 329-330. These are still above 60 s and above `Run`'s worst case of 52 s.
  - `demo/presses.py` `PRESS_TIMEOUT = 90` and the demo browser waits of 90 s stand.
  - The screen's `PressLock` 65 s, the MCP client's 120 s (`mcp/src/transport.ts:44`) and every `curl -m 70` stand.
- **Total.** 1 constant, 7 test or check files, 1 public text, about 8 planning lines, 0 proxy changes.

**Needs held-file grant: .github/workflows/ci.yml: job tier3:** the step "Tier 3, the issue flow, on a stack" gains `shell: bash`, and its `run:` becomes `bash ci/tier.sh 3 2>&1 | tee "$RUNNER_TEMP/tier3.log"`. After it, as the job's last step, add:

```
      - name: Upload the tier 3 log
        if: (failure() || cancelled()) && steps.count.outputs.count != '0'
        uses: actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7.0.2
        with:
          name: tier3-log
          path: ${{ runner.temp }}/tier3.log
          if-no-files-found: warn
          retention-days: 7
```

This is the copy of tier 2's L95-106. **And needs held-file grant: ci/tests/package-files.test.sh:** the `tier3_run` pin (L556) accepts the tee line under `shell == "bash"` and the count gate. It adds a check that the job's last step is that upload (the SHA, the failure gate with the count gate, the `with` hash), as L549 does for tier 2, plus one workflow mutant "tier3 with no upload on failure" like L675. The header comment L39-45 says the same of tier 3. Everything else in this story stands without the grant: the hosted job log keeps every new line, because `ci/tier.sh` prints the script's output.

**Decided in-stage:**
- (a) A watcher session, not product hooks, gives the wait's start and end. "Before the wait" is measured from the Approve's start to the candidate reading settled (`RecordSettled` comes right before `AwaitAction`), "after the wait" from the issue leaving the workflow to the outcome on the record. Both are at a resolution of 0.1 s. Product code stays untouched, which the lead's order requires.
- (b) A watcher that cannot read its events fails the check. The timeline is part of check 5's contract, so a silent loss would hide the next hosted answer.
- (c) `WaitCut`'s unknown case (`?`) is a fix of a test fault: a check that passes without its subject. This is not a looser check.
- (d) The minute task's runs are printed because the stall is aligned with them (Diagnosis 3). They are data only.

**Extend, don't copy (Rule 2):** `Watch` and `Timeline` extend `ApproveFlowTest`'s script helpers (`QueueSlowReconcile`, `WaitCut`, `Facts`) and reuse `RecomputeTest.HeaderMark`, `ReconcileTest.Row`, `Issues.StatusOf` and `LastPressId`. `ReconcilerTest` L145 is the sibling for header-time arithmetic (it uses `DATEDIFF` in SQL, which `Timeline` may use too).

**Integration ACs:** `Consumed-by:` `ci/tier3/approve.test.sh` (checks 2 and 5, this story); the lead's hosted run `ci-check/epic33-run-1` and the Planner's DW-682 and DW-676 ruling (they read the printed lines). `Consumes:` none new. No product consumer.

**Ledger inbox:**
- DW-682 is addressed by Tasks 1 and 2, ACs 1 and 2, and Diagnosis 1 to 4. It is closed only by the hosted timeline and the Planner's answer, which the lead takes.
- DW-676 is addressed by Diagnosis 5 and the deadline size above. The fix, room in the sum, is the Planner's call, made before any change. While DW-682 sits on `OCD-epic18` (`git show origin/OCD-epic18:_bmad-output/implementation-artifacts/deferred-work.md`, L3940), the lead re-owns it at that merge.

**DW-682 lead (part B; read from `git diff 9f44fa95 e967d116 -- src/`; the hosted logs of 49059595246 and 49071062353 hold no event log and no message headers, so nothing there settles it).**
- Measured facts. The stall is the whole of one Approve of check 2: in 49059595246 the 8th Approve ended 03:51:07.11 and the 9th ended 03:51:39.77 after 32.597 s (the others 6.85 to 7.17 s); in 49071062353 the 7th ended 06:08:06.94 and the next ended 06:08:40.57 after 33.554 s (the others 7.86 to 8.03 s). Each slow Approve starts the moment the one before it ends, 7 s after a minute boundary. Epic 17 (merge-base 9f44fa95 to e967d116) changed these product paths: `Flow/Changes` and `CompleteCall` (`EndUnmadeCall`: a CompleteCall not applied ends its press record failed), `Product/Production.IsItemRunning` (counts a row with a Job only; used by `StopItem`, `RestartItem` and `AfterInstall`), `Product/Issues` (SQL text only), `Product/Analysis.KindOf` (SQL text only), `Flow/Reconcile`, `Lists`, `Shape`, `Store/Press`, `Text/Log` (text and SQL). It changed the tier 3 staging: `ReconcileTest.SettleCandidates` (60a36e7c, DW-553) is now the end of `ApproveFlowTest.Stage` and `ConfirmFlowTest.Stage`: a recompute, then a reconcile every 5 s, `Hang 5`, until nothing waits, which writes the pack list's record, raises its product issue and starts its analysis. No commit adds or changes a call with a 30 s timeout early in an Approve; the Approve path (`Flow/Approve`, `Action`, `Press`, `Gate`) is unchanged between the two heads.
- Inference (not shown). The one 30 s limit that matches the constant 25.45 to 25.65 s (30 less the ordinary 4.4 to 4.5 s) is `Product.Analysis.TriggeredWithin` (30): `Report`, the last step of the analysis process on `OcuDocket Analysis` (pool 1), polls the issue's status every 0.1 s for 30 s and reads it until it reads workflow action triggered. While it polls, the item's one job takes no other command, so the next decision's `Decided` (which sends its Approve) waits behind it. A press whose Report did not find the status at once (the issue moved on, or the product's minute task near :00 had not set it) would hold the next Approve for the rest of the 30 s: 30 less the ordinary time before it. That also fits the Approve across the boundary being normal and the next one stalling. Epic 17 gives this a cause only through the tier 3 staging: the settle starts the pack list's analysis in `Stage`, so one more product analysis and issue are open at check 2 (before 17.7, the first Approve wrote that record itself). It was not reproduced on any local run.
- How to settle it. The `approve_slow_timeline` lines of check 2 (Story 33.6 part A) print, for the slow Approve, the message headers of `OcuDocket Analysis`: the `Approve` created 25 s after the preceding command completed would put the wait on the analysis item, and the event log of that stack would show the error "did not read workflow action triggered within 30 seconds". If it is the product's status not being set, it is a product fault: the lead takes it to the orchestrator and the Planner. This story changes no product code for it.

**Part B decided in-stage:**
- (e) The new rule test is `ReconcileRulesTest.TestTheEarliestCutOfAWaitIsLaterThanTheWorstCaseStatusLeave`: the earliest cut `Deadline - OutsideWait - 1` must exceed `Budget + Client.Timeout + 5` (the hold and the decision call). `Budget`, `Timeout`, `OutsideWait` and `Deadline` are read from their parameters; the 5 s of the decision call is the only literal (it is no parameter, as in the sum test). The status leaves at 40.04 to 40.06 s (Story 33.1 probe); the pin uses the 40 s sum. The test needs no stack-only fact.
- (f) The `contract-step-2a.test.sh` and `signature.test.sh` mutants edit `Deadline = 50;` to 55 (the inventory's edit of 45 to 50 would be a no-op, and 45 to 55 no longer finds its text).
- (g) The tier 3 log artifact follows tier 2's lines exactly; the `package-files.test.sh` pin is `tier3_line` under `shell == "bash"` and above 0, the last step is the upload (SHA, failure and cancelled gate with the count gate, `with` hash), and one workflow mutant "tier3 with no upload on failure".

**Not this story's, met while measuring:** none.

## Verification

Shared surfaces:
- `ApproveFlowTest`'s helper output (`RES queued` unchanged, new `RES queue`, `RES watch`, `RES line`, `RES task`, `RES cut ?`), read only by `ci/tier3/approve.test.sh`. `Stage`, `Facts`, `Followers` and `Unstage`, also used by `ci/install-tier/log.sh` and the other `ci/tier3/*` scripts, are unchanged.
- The run-log grammar of `approve.test.sh` (new `approve_queued_*`, `approve_slow_timeline`, `approve_minute_task` lines), read by no test.
- Tier 3's job time grows by at most the watcher's wait inside check 5 (no new sleep).

Every test added or changed passes on a fresh environment, in either order.

Throwaway environment (never a slot), one stack at a time:
- `S=<tmp>/claude-501/s/251290080426/scratchpad; export TMPDIR=$S OCD_STACK_ROOT=$S`. First, `docker compose ls -a | grep ocd-epic-33` must print nothing.
- `bash ci/stack.sh up --name e33v > $S/e33-v-up.log 2>&1`, then read `url=`. Tear it down with `bash ci/stack.sh down --name e33v`.
- Script run: `OCD_TIER_STACK=e33v OCD_TIER_URL=<url> OCD_TIER_ROOT=$PWD bash ci/tier3/approve.test.sh > $S/e33-v-approve-<k>.log 2>&1; echo rc=$?` (about 5 minutes; the harness may move it to the background, so wait for its notice).
- A mutation is loaded into the stack only: load the changed class with `bash ci/stack.sh reload --name e33v` from a mutated tree, then revert with `git checkout -- <file>` and reload again. `git status --short` must be identical before and after.

**Commands:**
- `bash -n ci/tier3/approve.test.sh && bash ci/static-checks.sh` (loop): pass, including shellcheck.
- `python3 -I ci/clock.py check` (loop): pass, with no clock read outside `Core.Clock`.
- `approve.test.sh` on a fresh uncapped stack (loop), one run per call: `approve_fails=0`, every new line printed, and the values recorded here (AC 1).
- `approve.test.sh` again after `docker update --cpus 0.6 <the stack's iris container>` (once): values recorded as data. 0.6 CPU is not the hosted equivalent for this check, so this is not a pass condition beyond `approve_fails` being reported.
- mutation: `QueueSlowReconcile` queues the slow reconcile twice → check 5's "not cut" check red on `?`, with the second reconcile in `approve_queued_queue=` and the timeline (AC 2).
- mutation: `Watch` never writes `RES watch end` → "check 5's timeline was not read" red (AC 3).
- `OcuDocket.Test.Tier3.Flow.ApproveFlowTest`, whole class alone on a fresh stack, through `DebugRunTestCase("OcuDocket/Test", "<class>", "/nodelete")` in `bash ci/stack.sh session --name e33v SC` (once): 5 passed (AC 4).
- `bash ci/tests/tier.test.sh`, `bash ci/tests/tier-checks.test.sh` (run only, held) and `bash ci/tests/python-unit.test.sh > $S/e33-v-pyunit.log 2>&1` (once): pass.
- `docker compose ls -a | grep ocd-epic-33` (once, at the end): nothing.

**Recorded (implement stage, stacks `e33v` and `e33w`, both torn down):**
- Values, uncapped, `approve_fails=0` on two runs: `approve_queued_seconds` 41.129 and 41.053 (the pre-change local values were 41.025 and 41.050, within 0.5 s). Run 2: `approve_queued_queue=OcuDocket Changes 1 ZzApproveSlowReconcile:3; OcuDocket Analysis 0 -`, `approve_queued_approve_start_seconds=34.848`, `approve_queued_before_wait_seconds=0.317`, `approve_queued_left_workflow_seconds=39.865`, `approve_queued_after_wait_seconds=1.008`, `approve_queued_outcome_seconds=40.873`, `approve_minute_task 35.943 38.943`; the timeline shows the slow reconcile from -0.088 to 34.913, `CompleteCall` at 34.915 to 34.917, and the `Approve` from 34.924 to 40.977.
- At 0.6 CPU (data only): `approve_fails=0`, `approve_seconds` 6.68 to 7.03, `approve_queued_seconds` 41.758, before-wait 0.521 s, after-wait 1.764 s. No Approve of check 2 exceeded 10 s in any run, so the `approve_slow_timeline` loop did not print; `Timeline` itself was read by hand for a decision of check 2 on `e33v`.
- `OcuDocket.Test.Tier3.Flow.ApproveFlowTest` alone on a fresh stack: 5 passed (All PASSED).
- Loop commands: `bash -n` and `ci/static-checks.sh` pass (it runs no shellcheck, and none is installed here); `python3 -I ci/clock.py check` passes. `ci/tests/tier.test.sh`, `ci/tests/tier-checks.test.sh` and `ci/tests/python-unit.test.sh` (1744 tests): pass.
- Review patches changed `approve.test.sh` (the wait for the watcher now comes after the "not cut" check, so that check reads the press record when the answer has come) and `ApproveFlowTest` (`TaskRuns`). The mutations below were re-run on stack `e33x` after those patches; a final uncapped run on a fresh stack gave `approve_fails=0`, `approve_queued_seconds=41.066`, approve-start 34.855, before-wait 0.325, left-workflow 39.851, after-wait 1.045, outcome 40.896, `approve_minute_task 37.247 39.247`; the class alone: 5 passed.
- mutation: `QueueSlowReconcile` queues the slow reconcile twice -> `approve_queued_queue=` shows `ZzApproveSlowReconcile:3,ZzApproveSlowReconcile:2`, the queued Approve answers 503 at 44.96 s, and check 5 goes red on "answered 503" and on "the Approve had not ended, so its wait is not known" (the `?` of the matrix row; the unchanged `WaitCut` read after the watcher counted a cut of 1 instead, see the first pass in the Review Triage Log).
- mutation: check 2's slow threshold `> 10` changed to `> 0` in the script (together with the queue-twice mutation, one run on `e33x`) -> the `approve_slow_timeline <n> ...` loop prints 544 lines for the ten presses, 8 of them `task` lines; without a slow Approve it prints nothing (the unchanged runs). The loop is falsified by this threshold change, not by a recorded slow Approve.
- mutation: `Watch` never writes `RES watch end` -> "check 5's timeline was not read: RES watch press 0.000 15 RES watch approve-start 34.795 ..." red (`approve_fails=1`).
- Each mutation was loaded into the stack only (`ci/stack.sh restore`, then `reload` from the mutated tree) and the class file was restored by copy; `cmp` against the pre-mutation copy is identical and `git status --short` is unchanged.
- Deferred (done in part B): the held-file grant tasks (`.github/workflows/ci.yml`, `ci/tests/package-files.test.sh`).

**Part B verification (added by the lead 2026-12-13; part B items under "Execution, part B" only):**

Shared surfaces (part B): `Press.Deadline` is read by `PressTest`, `ReconcileRulesTest`, `ApproveTest`, `StripAreaTest`, `DecisionsAreaTest`, `MinimumDaysTest`, `ci/seams.txt` (`ci/static-checks.sh`), `ci/tests/signature.test.sh`, `ci/tests/contract-step-2a.test.sh`, `ci/tier2/settings.test.sh`, `ci/tier3/approve.test.sh` and `contract/codes.json`; the tier 3 job shape is pinned by `ci/tests/package-files.test.sh` and the workflow's one-job-per-test-file check.

Throwaway environment: the same as above (scratchpad `<tmp>/claude-501/s/251290080426/scratchpad`, `TMPDIR` and `OCD_STACK_ROOT` set to it, `docker compose ls -a | grep ocd-epic-33` empty first, ONE stack at a time, torn down at the end of each stack's work). Never touch `demo/**`, a planning artifact or any file in `held-files.txt` (`~/git/contests/contest-50/OcuDocket/.worktrees/.coordination/epic-33-prompts/held-files.txt`); the one exception is the single comment line in `src/OcuDocket/Test/Flow/ApproveTest.cls` (`45 - 5 - 30 - 5 = 5` to `50 - 5 - 30 - 5 = 10`), granted by the orchestrator.

Commands (part B):
- `bash ci/static-checks.sh`, `bash ci/tests/signature.test.sh`, `bash ci/tests/contract-step-2a.test.sh`, `bash ci/tests/package-files.test.sh`, `bash ci/tests/python-unit.test.sh` (output to a log under the scratchpad; grep `FAIL:` and `ERROR:`) (loop): pass.
- On a fresh stack, each alone through `DebugRunTestCase("OcuDocket/Test", "<class>", "/nodelete")` in `bash ci/stack.sh session --name <name> SC`: `OcuDocket.Test.Flow.PressTest`, `OcuDocket.Test.Flow.ReconcileRulesTest` (with its new second-inequality test), `OcuDocket.Test.Api.StripAreaTest`, `OcuDocket.Test.Api.DecisionsAreaTest`, `OcuDocket.Test.Flow.ApproveTest` (each on a fresh stack; compare the total with the Test methods). Find the real class names with `ls src/OcuDocket/Test`.
- `ci/tier2/settings.test.sh` on a stack, as `ci/tier.sh 2` runs it (`OCD_TIER_STACK`, `OCD_TIER_URL`, `OCD_TIER_ROOT`).
- `ci/tier3/approve.test.sh` on a fresh uncapped stack, as `ci/tier.sh 3` runs it, at least twice, from the worktree: `approve_fails=0`, record `approve_queued_seconds` (expected about 41 s), the "not cut" result and the 30 to 50 bound.
- mutation (condition 6): `Action.OutsideWait` raised or `Press.Deadline` set back to 45 on the stack copy only (load by `ci/stack.sh reload`, restore the file by `git checkout --` or `cp`) -> the new second-inequality test red; write its `mutation:` line here.
- `docker compose ls -a | grep ocd-epic-33` (once, at the end): nothing.

**Recorded (part B implement stage; stacks `e33p`, `e33q`, `e33r`, all torn down; `docker compose ls -a | grep ocd-epic-33` empty at the end):**
- Files changed: `src/OcuDocket/Flow/Press.cls` (`Deadline = 50` and its basis), `src/OcuDocket/Test/Flow/ReconcileRulesTest.cls` (the new test, 19 methods), `ci/seams.txt`, `ci/tests/signature.test.sh`, `ci/tests/contract-step-2a.test.sh`, `ci/tier3/approve.test.sh` (header, the `30 <= x <= 50` bound and its texts), `ci/tier2/settings.test.sh`, `src/OcuDocket/Test/Api/StripAreaTest.cls`, `src/OcuDocket/Test/Api/DecisionsAreaTest.cls`, `contract/codes.json:48`, `src/OcuDocket/Test/Flow/ApproveTest.cls:528` (comment only, granted), `web/src/app/shell/press-lock.ts:3` (comment only), `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh`. Footprint extensions: `Flow/Press.cls` (product constant, the Planner's ruling), `contract/codes.json` (public text), `web/src/app/shell/press-lock.ts` (comment), `ApproveTest.cls` (the grant).
- Pins the inventory missed: none. The final grep (`Deadline`, `45 s`, `45-second`, `45 seconds`, `45` near press or deadline over `src/ ci/ web/src contract/ docs/ mcp/ python/`) finds no other 45. The inventory's line numbers were off by one where noted (`ApproveTest.cls` comment at 528, not 531). `ApproveTest` derives from `Deadline` at its slow-reconcile test (`seconds >= deadline - outside - 1`, `seconds < deadline`) and its outside-wait test (`room` = 10): all follow with no edit and pass.
- Loop commands: `ci/static-checks.sh`, `ci/tests/signature.test.sh`, `ci/tests/contract-step-2a.test.sh`, `ci/tests/package-files.test.sh` (72 PASS lines, including the new mutant), `ci/tests/tier.test.sh`, `ci/tests/tier-checks.test.sh`, `python3 -I ci/clock.py check` and `ci/tests/python-unit.test.sh` (1744 tests): pass.
- Classes, each run alone with `DebugRunTestCase` after `ci/stack.sh restore` (the install's saved state) on stack `e33p`, a fresh install: `PressTest` 16 of 16, `ReconcileRulesTest` 19 of 19, `StripAreaTest` 14 of 14, `DecisionsAreaTest` 23 of 23, `ApproveTest` 29 of 29 (its slow-reconcile method: `approve_after_cut_seconds=0.535 approve_total_seconds=46.535`; `approve_outside_seconds=1.621`, `approve_after_wait_seconds=1.150`). `ci/tier2/settings.test.sh` on `e33p`: `settings_fails=0`, `minimum_days_press_seconds=1.072`, "the press answered within the 50 second press deadline".
- `approve.test.sh`, as `ci/tier.sh 3` runs it, each on its own fresh uncapped stack: run 1 (`e33q`) `approve_fails=0`, `approve_queued_seconds=41.022`, approve-start 34.885, before-wait 0.411, left-workflow 39.860, after-wait 1.026, outcome 40.886; run 2 (`e33r`) `approve_fails=0`, `approve_queued_seconds=40.991`, approve-start 34.869, before-wait 0.310, left-workflow 39.867, after-wait 0.910, outcome 40.777, `approve_minute_task` at 38.257 to 39.257. Both "not cut" and "within the press deadline of 50 seconds" PASS; the queue line is `OcuDocket Changes 1 ZzApproveSlowReconcile:3; OcuDocket Analysis 0 -`. No Approve of check 2 exceeded 10 s (6.09 to 6.33 s).
- mutation: `Press.Deadline` set back to 45 (stack copy only, `ci/stack.sh reload`, file restored by `cp`) -> `TestTheEarliestCutOfAWaitIsLaterThanTheWorstCaseStatusLeave` red ("the earliest cut, at 40 s ... is later than ... 40 s"), the sum test (a) still green (44 < 45), the one failed assert of the class.
- mutation: `Action.OutsideWait` raised to 9 (stack copy only) -> the same test red (50 - 9 - 1 = 40 is not above 40), the sum test (a) still green (49 < 50); the one failed assert of the class. Both files restored by `cp`; `git status --short` identical before and after.
- mutation (review pass): `Parameter Deadline = 50;` in `Press.cls` changed to 55 -> `ci/tests/signature.test.sh` "the press Deadline changed" red on "expected Parameter Deadline = 50;" (the mutant's own PASS line: the checker fails as the mutant expects); the same edit -> `ci/tests/contract-step-2a.test.sh` "the press deadline changes" red on the `codes.json` description (PASS line of the mutant). Both ran in the review pass: 0 FAIL lines.
- mutation (review pass): the 30 to 50 bound of `approve.test.sh` check 5 is arithmetic on the printed time; evaluated with the script's own python expression: 50.5 s fails the bound (49.9 s and 41.0 s pass); with the bound set to 30 to 40, 41.0 s fails. The stack runs above (40.99 and 41.02 s) pass it. `settings.test.sh`'s `deadline=50` has no separate mutation run: its check is the same comparison against the press's measured time, and it passed on `e33p`.
- mutation (review pass): the tier 3 log artifact: "tier3 with no upload on failure", "the tier 3 step without shell bash (no pipefail through tee)" and "the tier 3 upload that skips a cancelled job (a timeout)" each fail a copy of the workflow in `ci/tests/package-files.test.sh` (74 PASS lines, 0 FAIL); the workflow file is unchanged by them (`git status --short` identical).

**QA stage (2026-12-13; no stack started):**
- (QA) `ci/tests/press-deadline-pins.test.sh` (tier 1, runs in the `static` job through `ci/tier1-files.sh static`): the literal deadline of `ci/tier3/approve.test.sh` (the 30 to N bound, its pass and fail texts, the header), `ci/tier2/settings.test.sh` (`deadline=`) and the "N-second deadline" messages of `StripAreaTest` and `DecisionsAreaTest` equals `Press.Deadline`. It closes the part B gap that the bound and `deadline=` were pinned by arithmetic only, and the deferred finding "the 50 is tied to Press.Deadline by no check".
- mutation: `Press.Deadline` 50 to 55 in a copy -> `press-deadline-pins.test.sh` red on the approve bound, `settings.test.sh`, `StripAreaTest` and `DecisionsAreaTest` (4 mutants); the bound of check 5 set to 45 -> red, applied to the real tree once (`git checkout`-equivalent restore by `cp`, `git diff --stat` empty after); the pass text, the fail text, the header, `deadline=` and each of the two messages set to 45 -> red (7 mutants); a renamed `Deadline` parameter -> red "cannot read" (12 mutants in all, each shown red; the repository itself green). `package-files.test.sh` (74 PASS) and `ci/static-checks.sh` still pass with the new file.
- Every other AC (step 1 ACs 1 to 4, part B items, the tier 3 artifact pins) already has its `mutation:` line above with a red observed; none was re-run.

**Code review stage (2026-12-13; stack `e33cr`, a fresh uncapped install of the patched tree, torn down; `docker compose ls -a | grep ocd-epic-33` is empty):**
- `OcuDocket.Test.Tier3.Flow.ApproveFlowTest` alone on the fresh stack, as `ci/tier.sh` runs a class: 5 of 5 passed (All PASSED).
- After `ci/stack.sh restore`, `approve.test.sh` as `ci/tier.sh 3` runs it: `approve_fails=0`.
  - `approve_queued_seconds=40.988`.
  - approve-start 34.870, before-wait 0.303, left-workflow 39.841, after-wait 1.019, outcome 40.860.
  - `approve_minute_task -24.198 -23.198` and `35.802 39.802`.
  - "not cut" and the 30 to 50 s bound pass.
- Probe for the patched `Timeline`: a second session polled until decision 15's `Approve` header read status 3, then waited 3 s and called `Timeline`.
  - The Approve line read `34.919 34.920 ... Approve s3`, and the call ran with no error. Its window fell back to zero + 60 s; the old code would have ended it at 34.920, the delivery. No message was created between the delivery and this read, so the lines match what the old code would print.
  - The probe listed only the task run at -24.198. The run from 35.802 to 39.802 s, still going at the read (about 38 s), had no history row. That is the measurement behind the `TaskRuns` doc patch.
- After the last patch (a doc comment of `TaskRuns`, made after the stack runs): `bash -n ci/tier3/approve.test.sh`, `ci/tests/press-deadline-pins.test.sh` (13 PASS), `bash ci/static-checks.sh` (pass) and `bash ci/tests/python-unit.test.sh` (1744 tests, pass).
- No AC's pinning assertion changed in this pass, so no new `mutation:` line is due.

## Auto Run Result

Status: done
Blocking condition: none

Summary: part B of the story (the Planner's ruling, DW-676). `Press.Deadline` is 50 with its basis in the doc comment; every pinned 45 follows (seams, the two mutant tests, `contract/codes.json:48`, the tier 2 and tier 3 scripts and their bound 30 to 50, the two message texts, the one `ApproveTest` comment line, the `press-lock.ts` comment); `ReconcileRulesTest` has the second-inequality test; tier 3 keeps its stack log as an artifact on failure (`ci.yml`, `package-files.test.sh` pins and mutants). `OutsideWait` stays 4. The DW-682 lead is recorded under Design Notes. Step 1 (the instrumentation, commit 9cb6af0f) is in git history and above under Verification.

Files changed:
- `src/OcuDocket/Flow/Press.cls`: `Deadline = 50` and its basis.
- `src/OcuDocket/Test/Flow/ReconcileRulesTest.cls`: `TestTheEarliestCutOfAWaitIsLaterThanTheWorstCaseStatusLeave`.
- `ci/seams.txt`, `ci/tests/signature.test.sh`, `ci/tests/contract-step-2a.test.sh`, `ci/tier2/settings.test.sh`, `ci/tier3/approve.test.sh`, `contract/codes.json`, `src/OcuDocket/Test/Api/StripAreaTest.cls`, `src/OcuDocket/Test/Api/DecisionsAreaTest.cls`, `src/OcuDocket/Test/Flow/ApproveTest.cls` (one comment line, granted), `web/src/app/shell/press-lock.ts` (comment): the 45 pins.
- `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh`: the tier 3 log artifact, its pins and three mutants.
- This spec.

Review (part B): 21 findings from four layers; patched: the tier 3 `shell: bash` and cancelled-gate mutants (two) and the missing mutation lines; deferred: the stale "is 5 s" sentence in `ApproveTest`'s comment (held file) and the literal 50 of the two stack scripts; every other finding rejected with its reason in the Review Triage Log. Patched counts: high 0, medium 0, low 2. Follow-up review recommended: false (no high patched).

Verification: `ci/static-checks.sh`, `ci/tests/signature.test.sh`, `ci/tests/contract-step-2a.test.sh`, `ci/tests/package-files.test.sh` (74 PASS), `python3 -I ci/clock.py check`, `bash -n ci/tier3/approve.test.sh` pass after the patches; before them (implement stage) `tier.test.sh`, `tier-checks.test.sh`, `python-unit.test.sh` (1744 tests), `PressTest` 16, `ReconcileRulesTest` 19, `StripAreaTest` 14, `DecisionsAreaTest` 23, `ApproveTest` 29, `settings.test.sh` and `approve.test.sh` twice on 50 (`approve_queued_seconds` 41.022 and 40.991, "not cut" and the 50 s bound pass, `approve_fails=0`) as recorded. Mutations: Deadline 45 and OutsideWait 9 turn only the new test red. No stack is left.

Residual risks: the DW-682 stall and the 33 s Approve did not reproduce locally and the cause is an inference (see Design Notes, DW-682 lead); the hosted run decides it. The stale sentence in the `ApproveTest` comment is deferred. Planning text (spine rows, addendum E-146, `epics.md`) still says 45 until the lead amends it (Planner condition 4).
