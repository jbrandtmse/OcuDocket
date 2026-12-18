---
title: 'Story 10.5: Approve a decision, applied all or nothing and logged'
type: 'feature'
created: '2026-12-06'
status: 'done'
baseline_revision: '96d9e6f444c729a8d8d2f39575e0462dd1f9ea0a'
baseline_commit: '96d9e6f444c729a8d8d2f39575e0462dd1f9ea0a'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-4 L149-160, AD-7 L185-195, AD-8 L197-208, AD-9 L210-240, AD-10 L242-254, AD-11 L256-267, AD-13 L289-303, AD-14 L305-321, AD-16 L337-356, AD-27 L492-506, Conventions rows "Items of step 2a" L548 and "Press answer sentence" L549, Confirm table L802-813 only)'
warnings: [oversized]
deferred:
  - summary: >-
      A press record that never reaches the change item stays outcome-less, and a later Approve of the same uid binds it as the oldest pending press.
    evidence: |-
      Store.Press.Pending returns the oldest record of the command with no outcome for the uid. A record is left outcome-less when Gate.Send fails, when the time left is under 1 s, when the completion job dies before it sends the refusal, or when Changes.Admits refuses the command before Run finds its press. The next Approve then runs against the stale record: a different option fails the decision, the same option ends the old record and the new one waits for its 45 s deadline (no-outcome). Marked unverified: no test creates two pending records for one uid. A fix (expire a record past its deadline, or carry the press id in the Approve command) changes the matching rule of decision (b) and (m) and Analysis cannot carry an id (U-103).
    location: >-
      src/OcuDocket/Store/Press.cls:Pending, src/OcuDocket/Flow/Action.cls:PressOf
    severity: medium (unverified)
---

# Story 10.5: Approve a decision, applied all or nothing and logged

<intent-contract>

## Intent

**Problem:** `POST /v1/decisions/{uid}/approve` answers `not-built`, and Story 10.3's stopgap `OcuDocket.Flow.Approve.Run` only settles the record: no plan, no executor, no log entry, no recompute, no answer. Sam cannot approve a decision on any channel.

**Approach:** The `Decisions` area checks the press (changes stopped, body, open and listed, option, amount), writes the press record through the press helper, calls `completeissueworkflow` and answers `PressAnswer` from the press record. When the product refuses the call, the area sends the refusal command `OcuDocket.Flow.Refusal` through the gate, and the change item ends the record `refused`: the API process never writes an outcome (AD-10). The Approve command (sent by `OcuDocket Analysis`, unchanged) finds its press, checks again, plans through the kind's `plan`, applies through the executor, writes the log entry with the copy, settles or fails the candidate, recomputes, lists the KPI figures moved and fills the press. The steps a press command shares go in one base class that Story 10.6's Confirm will extend.

## Boundaries & Constraints

**Always:**
- AD-9 order. The API refuses before any press record or product call: `changes-stopped` (409); a bad body or an option id the decision does not have, `invalid-request` (400); an unknown, withdrawn or unlisted uid, `not-found` (404); a decision that is not open (settled or failed) or whose amount shown no longer holds, `not-open` (409). Leave-as-is (label `leave-as-is`) checks no amount.
- One press in flight per decision. The area holds `Lock +^OcuDocket.Press("approve", uid):0` from its check to its answer, and refuses `not-open` with no record when the lock is held. It releases the lock on every path.
- The press record holds who, the channel, the command `OcuDocket.Flow.Approve`, `RestsOn {uid, optionId, amountShown}` and `StatedEffect`, the option's `effect` lines exactly as `Lists.Decision` served them (JSON text).
- The API process never writes a press outcome (AD-10). After a product refusal it sends `OcuDocket.Flow.Refusal` through the gate. Its `Run`, in `OcuDocket Changes`, ends the record `refused` with a code, and only while the record has no outcome.
- The answer sentence is the kind's optional `<kind>.option.<id>.result`, else the option's own name (spine Conventions row "Press answer sentence"). No kind must supply the key. A leave-as-is entry is `done` and its effect says "Nothing was changed.", whatever the kind supplies; the screen's lead word is "Recorded".
- The answer comes from the press record only. Applied and failed are 200 `PressAnswer`. Refused is the record's code. No outcome by `Press.Deadline` (45 s from the record's write) is `no-outcome` 503. `stateVersion` is the version the command moved to.
- Inside the change item, the command writes in this order: log entry, then candidate state, then the one recompute (`Recompute.Apply`, which builds the own cubes), then KPI figures after, then fill the press. `Changes.Handle` moves the version and ends the press.
- All or nothing comes from the executor's journal and put-back. No `TSTART` anywhere. A failed or not-put-back entry is written after `Executor.Apply` returns (DW-344).
- The entry, with its copy (`Shape.Copy`), is checked before the plan is applied. An entry the writer would refuse stops the Approve before any data call (DW-347).
- `DecisionLog.Write` is called only from a class whose `Class` line extends `OcuDocket.Flow.Command` (`ci/tests/log-scope.test.sh`).
- Approve has `KeepsWrites = 1`. A failed Approve reports `changed` 1, because the failed state and its entry are writes a reader sees.
- Every word comes from catalogs (AD-15). U-103's static checks stay green: `Product/Analysis.cls` is not edited.

**Never:**
- Edit `Flow/Feed.cls`, `Flow/Reconcile.cls` or any contended path (`web/src/**/decision*/**`, `Api/Feeds*`, `Api/Humidity*`, `demo/**`, `data/**sample*`).
- Add a `%ExecDirectNoPriv` read, or an `&sql` read of a product table.
- Call `Issues.Complete` outside `Api/Decisions*`. Name the journal outside the executor. Use the word "undo".
- Add an Undo. Add a contract field. Change the `ci/seams.txt` signatures (`Press.Run`, `Store.Press` Begin, SetWho, End, `Decisions.Approve(uid)`).
- Run tier 2, tier 3 or anything destructive on slot B (compile only).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Applied | Open, listed `zz-test-decision`, `{optionId:"cancel", amountShown:<served amount.value>}` | 200 `outcome:"applied"`, `sentence` from `.option.cancel.result`, `effect` as stated, `moved` = KPIs whose value changed (`{id, figure}` after), `remaining` from `decisions.left.*`, `logEntry` `log-nnnn`, `stateVersion` moved. Plan rows applied. Entry `done` with copy and `chosenOption`. Candidate settled. Issue `closed`. Reconcile queued. | — |
| Leave-as-is | `{optionId:"keep", amountShown:null}` (or any amount) | Applied, sentence `keep`'s `.result` (it ends "Nothing was changed."), `moved` `[]`. No plan call, no data API write. Entry `done` with copy, choice the option's name, effect "Nothing was changed.", settled. | — |
| Changes stopped | `State.ChangesStopped()` | 409 `changes-stopped`, no press record, no product call | — |
| Bad body | Not JSON, missing or extra key, `amountShown` not `^[0-9]+\.[0-9]{2}$` or null, unknown `optionId` | 400 `invalid-request`, no record | — |
| Unknown or hostile uid | Unknown, withdrawn, unlisted, a job's uid, `zz-test-decision__a'b;c%d` | 404 `not-found`, no record, no SQL error | — |
| Not open | Settled (approved elsewhere first) or failed | 409 `not-open`, no record, nothing logged | — |
| Amount no longer holds | `amountShown` differs from the served amount (or null against an amount) | 409 `not-open`, no record | — |
| Press already in flight | Another process holds the decision's lock | 409 `not-open`, no record | — |
| Product refuses the call | `Issues.Complete` returns an error (test: the record's issue uid names no product issue) | The area sends `Refusal{Target: press id, IssueUid}` with the time left. Its `Run` ends the record `refused`: `not-open` when `Issues.StatusOf` no longer reads `workflow`, else `internal`. The area answers that code from the record. Not counted, version unchanged. A later Approve command does not match the refused record. | Event log warning |
| Refusal on an ended record | The record already has an outcome (an Approve ran first) | The record is unchanged. The refusal command's own outcome is applied, Changed 0. Nothing counted. | — |
| Refusal not run in time | It waits behind a hung command past the deadline | 503 `no-outcome`. It ends the record later, before the Approve command of any later press runs (queue order). | — |
| AD-7 partial for the refusal: not ready, or no record | A restore or install in progress; or no record with the id | `Changes.Admits` refuses it (`InstallOrder` 0, never sent by an install). A missing record fails it, with the error in the event log. Nothing counted, version unchanged. | Event log |
| Option with no `.result` key | `half` of the test kind | The sentence is the option's name. | — |
| Re-check fails after the product call | In the command: record open but not listed, option gone, re-detected amount differs, or the plug-in no longer returns it | Failed: nothing applied, entry `failed`, candidate failed `action`, press failed. 200 `outcome:"failed"`, sentence `items.failed.decision-action`, `effect` `[]`, `moved` `[]`. Issue reads `workflow action error` (10.3). | Event log |
| Re-check: record not open | In the command: settled, withdrawn, failed or unknown | Refused `not-open` (`not-found` when unknown). Nothing written or logged. | — |
| AD-7 partial: data API failure partway (DW-344) | The executor fails at row k and puts back rows k-1..1 | Every row as before. Entry `failed` written after `Apply` returned (kept: no transaction). Candidate failed `action`, version moved, a second Approve 409 `not-open`. | Executor cause to the event log |
| AD-7 partial: not put back | A put-back call fails as well | Entry `not-put-back`. Changes stopped (by the executor). Candidate failed `action`. Press failed. Every later press 409 `changes-stopped`. | — |
| Entry would be refused (DW-347) | `DecisionLog.Check` refuses, for example a `who` holding a clock time | No plan call and no data call. A failed entry is attempted. Candidate failed `action`, press failed. When that entry is refused too, `logEntry` is null and the refusal goes to the event log. | — |
| Recompute or KPI read fails after a done apply | Bridge error, cube build error, or KPI gate error | The outcome stays applied (the entry is done). The error goes to `$$$LOGERROR`. `moved` is `[]` when a KPI read failed. A reconcile is still queued. | Never reported as failed |
| No pending press | The command finds no open press record for its uid (only a direct `Issues.Complete`) | Refused `not-open`, nothing written. The reconcile fails the record with `product` later (10.3). | — |
| Changes stopped while queued | Stopped after the API check, before the command runs | Refused `changes-stopped`, nothing written | — |
| AD-7 partial: stopped or repeated install | The instance is not ready (restore or install) | `Changes.Admits` refuses `not-open`. Approve stays `InstallOrder` 0, so no install ever sends it. | — |
| F-6: no outcome in time | The command queued behind a hung call past 45 s | 503 `no-outcome`. The press may still end later, and the log shows whether it applied. | — |

</intent-contract>

## Code Map

- `src/OcuDocket/Api/Decisions.cls` -- `Approve(uid)` L45 is a `NotBuilt()` stub. The route L18 and the signature are pinned (`ci/seams.txt` L537). Class doc L1-4. `One` L29 is the pattern.
- `src/OcuDocket/Api/Area.cls` -- `Context()` L30, `Reply(data)` L42 (envelope stateVersion is the request's, so `PressAnswer.stateVersion` carries the new one), `NotBuilt` L81. No area reads a body yet; read `%request.Content` as JSON in a new `Area` helper (Rule 2: the next POST area, 10.6 `Strip.Confirm`, reuses it).
- `src/OcuDocket/Api/Router.cls` L27-53 and `ErrorWriter.cls` L9-28 -- a `CodedError` status becomes `{code, message}` with its HTTP status (not-open 409, changes-stopped 409, invalid-request 400, no-outcome 503).
- `src/OcuDocket/Flow/Lists.cls` -- `Decision(uid, context, .item)` L104 (via `Find` L254 and `Listed` L231: not-found for unknown, unlisted, absent feature, job, withdrawn; a settled one returns its copy; a failed one returns its FailedDecision). The served option has `id`, `labels`, `effect[]` (EffectLine) and `amount` (null or `{text, value}`). `CountFigure` L86 (private) and the open count in `DecisionList` L41 are the base for the remaining sentence. `Find` is private: the area needs the stored record's `issueUid` and the option's `productNumber`, so expose a reader (Rule 2) and add no new read.
- `src/OcuDocket/Flow/Press.cls` -- `Run` L22 does: stopped check, then `Store.Press.Begin`, then `FindFullName`, then `Gate.Send`, then reopen the record and map it to a status (L36-43). Split it into reusable steps: open the record, wait for its outcome until the deadline by polling (`Seconds` L55 only, no other clock read), and map the record to a status. `Run` keeps its signature and behavior.
- `src/OcuDocket/Store/Press.cls` -- properties L8-35, `Begin` L38, `SetWho` L51, `End` L61 (signatures pinned; `End` overwrites any outcome, so the refusal command checks first). Class doc L1-3: only the change item ends a record. `LogEntry` exists. Sentence, moved figures and the state version are not stored.
- `src/OcuDocket/Flow/FullNameLookup.cls` -- the sibling of the refusal command (Rule 2): a command with `Step "0"`, no press of its own (`PressId` empty) and a `Target` property naming the press record it writes on in the change item (`Run` L14).
- `src/OcuDocket/Flow/Gate.cls` -- `Send(command, .outcome, timeout)` L13 waits for the outcome; an error status means not sent.
- `ci/steps.py` L12, L129: every class that extends `Command` declares a `Step`.
- `src/OcuDocket/Text/Renderer.cls` -- `Has(key)` L53 (Shape uses it for the optional `.weeks.hide`, `Shape.cls` L617).
- `src/OcuDocket/Flow/Changes.cls` -- `Handle` L31 maps refused, failed and KeepsWrites, moves the version L63-69 and calls `EndPress` L70. `EndPress` L83-97 calls `Store.Press.End`, `Counted` and `RecordActionApplied`.
- `src/OcuDocket/Flow/Approve.cls` -- the stopgap `Run` L28-41 and `IsDecisionWith` L44. Keep the properties `CandidateUid` and `OptionId` (the DecisionFlowTest `Approves` helper reads these columns), `Step "2a"` and `Action 1`.
- `src/OcuDocket/Flow/Command.cls` -- `KeepsWrites` L23, `PressId` L26 and abstract `Run` L32. Signatures are pinned in `ci/seams.txt` L37-43.
- `src/OcuDocket/Flow/Executor.cls` -- `Apply(plan, at, Output result, Output cause)` L32, its only public method. It takes the whole `{operations, logRecord}` (reads `plan.operations` L41) and replaces `@now` with `at`. Results:
  - `refused`: changes stopped, `CodedError` changes-stopped.
  - `done`.
  - `failed`: every row put back, a general error.
  - `not-put-back`: it calls `State.StopChanges()` itself (L67).
  - No transaction anywhere in `src`.
- `src/OcuDocket/Test/Flow/ExecutorFixture.cls` -- subclass that faults call N through `^OcuDocket.Test("executor","fail"|"throw"|"garble",N)` and logs calls in `^OcuDocket.Test("executor","calls",n)`.
- `src/OcuDocket/Store/DecisionLog.cls` -- `Write(entry, context, .id, .cause)` L92 (keys L73-86; the copy is built by `Shape.Copy` L113 with extras `{chosenOption, approvedBy, channel, approvedAt, logEntry}`; the plan record goes under `record`). The private `Invalid` L200 validates. No check without a write exists.
- `src/OcuDocket/Flow/Shape.cls` -- `Copy(uid, context, extras, .copy)` L316 reads the live record by SQL. It needs group kinds and state open or settled. A bad `chosenOption` is `invalid-request`. `OptionsOf` L575-611 renders option keys with the option's params. `HasLabel` L761. Keys doc L47-58. No `.result` key yet.
- `src/OcuDocket/Flow/CandidateWriter.cls` -- `RecordSettled(objectName, uid, .written)` L259 and `RecordFailed(objectName, uid, cause, .written)` L252. Both write only an open record, through `WriteOpen` L266.
- `src/OcuDocket/Flow/Recompute.cls` -- `Apply(context, .changed)` L32 does: bridge `recompute:run`, then `BuildOwnCubes`, then `CandidateWriter.Write`, then `Gate.Queue(Reconcile)` only when written. `Arguments(context)` L50 gives the four first bridge arguments.
- `src/OcuDocket/Rules/Bridge.cls` -- `Call("module:function", args, .result)` L23.
- `python/ocudocket/plugins.py` L251 -- `plan(item, tables, context, candidate, option)` returns `{operations, logRecord}`, and raises `PluginError` for an option the detail does not list.
- `python/ocudocket_io/recompute.py` L50 -- `rows(...)` is the model for a `plan(...)` sibling (scan the one plug-in, read tables, re-detect with `plugins.candidate`). Only `DecisionFlowTest` L454 calls `plugins:plan` today, with empty tables.
- `src/OcuDocket/Product/KpiGate.cls` L22 -- `Read(reads, .values, timeout)` is the one KPI path callable in-process (`Api/Kpi.Gather` L114 and `Api/Humidity` L210 use it). `Api/Kpi.cls`: `Declarations(0)` L85, `Gather` L114 (throws `internal`), and each declaration's `Answer(values, context)` gives `Kpi{id, figure}`.
- `src/OcuDocket/Product/Issues.cls` -- `Complete(issueUid, optionNumber, comment)` L63 (only `Api/Decisions*` may call it, `ci/tests/issue-calls.test.sh` L11-12). `StatusOf` L94 (an existing `%ExecDirectNoPriv` read on the allow list; the refusal command calls it in the change item's job, so the API account needs no grant on the issue table). A client error is `not-found` for a 404, else `internal`. `ci/tests/issue-calls.test.sh` rule (d): only `CandidateWriter` writes `issueUid` outside the tests; a test writes a record's issue uid through `CandidateWriter.RecordIssue` L232.
- `src/OcuDocket/Product/Analysis.cls` -- read only. `Decided` L110 sends `Approve{CandidateUid, OptionId}`. `Approved` L138 reports success only for `applied`.
- `contract/log.json` L104-124 -- the examples: a leave-as-is entry is `done`, `choice` the option's name, `effect` "Nothing was changed."; a failed one `not-done` with "The action failed. Nothing was changed.".
- `src/OcuDocket/Text/Log.cls` L14-23 (`log.result.done`, `.not-done`, `log.failed.*`; no "Nothing was changed." key yet), `Text/Press.cls` (`press.notice.recorded`), `Text/Items.cls` L14 (`items.failed.decision-action`), and `Text/Decisions.cls` L13-15 (`decisions.count.*`). There is no remaining-sentence key.
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls` -- the catalog L57-91 and options L233-277: cancel/1 (recommended, amount 343457.50, one effect line), half/2 (9999.99), keep/3 (leave-as-is, null amount). `Plant(subjects)` L477, `Unplant` L486, `PluginSource` L454, `XData DecisionPlugin`. Loading switches step 2a on.
- `src/OcuDocket/Test/Api/Capture.cls` -- `Dispatch(url, method, ...)` L55 carries no body. Extend it with an optional body and a channel header (Rule 2).
- Tests that pin the old behavior:
  - `Test/Api/DecisionsAreaTest.cls` L273-278 `TestApproveAnswersNotBuilt`.
  - `Test/Flow/ApproveTest.cls` (doc L1-8; L101 settle-only, version +1).
  - `Test/Tier3/Flow/DecisionFlowTest.cls` (d) L339-361 drives `Issues.Complete` with no press. It asserts the version moved once and counts Approves.
  - `Test/Tier3/Flow/DecisionStopTest.cls` (b) L128, doc L126.
  - `ci/tests/static-checks.test.sh` L144-148 append to `Flow/Approve.cls` (keep the file).
  - `ci/tests/issue-calls.test.sh` L11-12 comment ("none exists yet").
- Tier 3 runner: `ci/tier.sh 3` runs every `Test/Tier3/**/*Test.cls` and `ci/tier3/*.test.sh` on a stack named `tier3`. Patterns:
  - helpers in `ReconcileTest`, and `DecisionFlowTest` `WaitAnalysis`, `WaitIssue` and `Raise`;
  - readiness is polled up to `ReadyUntil` 240 s (E-43: 22 to 58 s);
  - timings are printed as `name_seconds=`.
- `ci/tests/log-scope.test.sh` L4-11, `ci/tests/executor-scope.test.sh` L4-7, `ci/layers.py` rule (c), `python/tests/test_lots_source.py` (ALLOWED L22-36, NOT_CONSTANT L195-204: unchanged by this story).
- Addendum: the highest row is E-142 (L260, the last table of section 2, before `## 3. Not tested`). `ci/tests/addendum.test.sh` forbids a reused number.
- `.github/workflows/ci.yml` L109 `timeout-minutes: 52` (comment L95-108: 32 + 6 + 14). Pins: `ci/tests/package-files.test.sh` L288-296 and header L24.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Store/Press.cls` -- add `Sentence` (%String 1024), `Moved` (%String 4096, JSON array of MovedFigure) and `StateVersion` (%String 32). Add the methods `Fill(id, logEntry, sentence, moved)`, `Version(id, version)` and `Pending(command, uid, Output id)`. `Pending` gives the oldest record of that command with no outcome whose `RestsOn.uid` is uid. It walks the records by id with `%OpenId` and runs no SQL, and skips every record with an outcome (a refused one included). Add no method that the API process calls to end a record. Update the class doc on who writes what: the helper writes the record; the change item alone ends it (`Changes.EndPress`, and the refusal command for a product refusal) and writes `Fill` and `Version`. Keep the pinned signatures.
- `src/OcuDocket/Flow/Press.cls` -- extract from `Run` three steps: `Open(command, restsOn, statedEffect, Output id, Output started)` (the stopped check, `Begin` and `FindFullName`), `Await(id, started, Output press)` (polls the record every 0.2 s until an outcome or the `Deadline`) and `Answer(press)` (the record mapped to a status, as L38-43 does). `Run` becomes `Open`, then `Gate.Send`, then reopen, then `Answer`, with the same behavior. ChangesTest and PressTest stay green.
- `src/OcuDocket/Flow/Changes.cls` -- `EndPress` records `StateVersion.Current()` on the record through `Store.Press.Version`, after `Moved()`. Update the class doc.
- `src/OcuDocket/Flow/Refusal.cls` (new, `Extends OcuDocket.Flow.Command`, `Step "2a"`, `InstallOrder` 0, `Action` 0, `KeepsWrites` 0; sibling `FullNameLookup`, Rule 2) -- the refusal command of a press whose product call the product refused. Properties `Target` (the press record's id) and `IssueUid`. `PressId` stays empty: it is not a press, so `EndPress` neither ends nor counts anything for it. `Run`:
  - opens the `Target` record; none is an uncoded error (failed, logged by `Handle`);
  - leaves a record that has an outcome as it is, and returns OK;
  - else works the code: `not-open` when `Issues.StatusOf(IssueUid)` is not `workflow` (empty included), else `internal` (also when `StatusOf` throws);
  - ends the record with `Store.Press.End(Target, "refused", code)`; changed 0.

  The class doc says it is sent only by `Api.Decisions` (and 10.6's Confirm) and why: AD-10, the change item writes every outcome.
- `src/OcuDocket/Store/DecisionLog.cls` -- add the public `Check(entry, context, Output cause) As %Boolean`. It runs `Invalid` and, for a done decision entry, `Shape.Copy` with a placeholder `logEntry`. It takes no number and saves nothing. `Write` shares the same steps (Rule 2). This is DW-347.
- `python/ocudocket_io/recompute.py` -- add `plan(dataset_folder, steps, context, readings, kind, subject, option, query=None)` beside `rows`, with `run`'s reader. It returns `{"found": bool, "amount": <the option's stored amount or None>, "plan": <plugins.plan result or None>}`, and `found` is false when the plug-in no longer returns the subject. The test is in `python/tests/test_recompute_rows.py` (or a sibling).
- `src/OcuDocket/Flow/Shape.cls` -- add a public `ResultSentence(uid, optionId, context, Output sentence) As %Status`. It renders `<kind>.option.<id>.result` (screen form) with the option's params, as `OptionsOf` does, when `Text.Renderer.Has` finds the key, else the option's `.name` rendered the same way. Add the optional key to the keys doc L47-58, marked optional as `.rows.hide` is.
- `src/OcuDocket/Text/Log.cls` -- add `log.effect.nothing-changed`: "Nothing was changed." (the contract's example, `contract/log.json` L110).
- `src/OcuDocket/Flow/Lists.cls` -- expose a public reader of the listed record (from `Find`) and `Remaining(context) As %String`: `decisions.left.one` "1 decision left.", `.many` "{n} decisions left.", `.none` "No decision is left.". The three keys go in `src/OcuDocket/Text/Decisions.cls`.
- `src/OcuDocket/Flow/Action.cls` (new, abstract, `Extends OcuDocket.Flow.Command`, `KeepsWrites 1`, `Action 1`, `Parameter Executor = "OcuDocket.Flow.Executor"`) -- the steps a press command shares:
  - find the press (`Pending`) and read who and channel;
  - read the KPI figures through `KpiGate` (the declarations and `Gather` of `Api.Kpi`, and each `Answer`), and compare before and after into `moved`;
  - `Check`, then apply through `$ClassMethod(..#Executor, "Apply", ...)`, then write the entry (`DecisionLog.Write`, called here only);
  - `Recompute.Apply`, then `Gate.Queue(Reconcile)` when the recompute queued none;
  - `Fill` the press.

  The class doc names 10.6's Confirm as the next subclass.
- `src/OcuDocket/Flow/Approve.cls` -- extend `Action`. `Run`:
  - refuse `changes-stopped` when stopped;
  - refuse `not-open` when no press is pending;
  - read the record (`DataApi.Get`): `not-found` when unknown, `not-open` when not open;
  - re-check listed, option and (unless leave-as-is) the amount through the bridge's `recompute:plan`; a failure takes the failed path;
  - build the entry (title, option name as choice, the press's stated lines as figures, `decision`, `chosenOption`, `record` from `logRecord`) and `Check` it, then apply (no plan call for leave-as-is). The effect: `log.effect.nothing-changed` for leave-as-is, else the result sentence; a failed entry `log.failed.nothing-changed`, a not-put-back one `log.failed.not-put-back`;
  - done: write the entry, `RecordSettled`, recompute, KPI after, `Fill`, changed 1;
  - failed or not-put-back: write that entry after `Apply` returned, `RecordFailed(..., "action")`, `Fill` with the failure sentence, changed 1, and return an uncoded error.

  `Run` returns OK on done even when the recompute or the KPI read failed (logged). One `Clock.Now()` value goes to `Apply` and to the entry. Rewrite the class doc.
- `src/OcuDocket/Api/Area.cls` -- add `Body(Output body) As %Status`: the request content parsed as a JSON object, else `invalid-request`.
- `src/OcuDocket/Api/Decisions.cls` -- `Approve(uid)`:
  1. Refuse `changes-stopped`.
  2. Read the body: exactly `optionId` (a string) and `amountShown` (a pattern string or null).
  3. Take the lock.
  4. `Lists.Decision`: an option missing from the item is `invalid-request`; a state that is not open is `not-open`; an amount that differs is `not-open`, except for leave-as-is.
  5. `Press.Open` with RestsOn and the effect lines.
  6. `Issues.Complete(issueUid, productNumber)`. On an error, log it as a warning and `Gate.Send` a `Refusal{Target: id, IssueUid}` with the time left of the deadline (`Press.TimeLeft`; none sent when under 1 s). The area writes nothing on the record.
  7. `Press.Await`, then `Press.Answer`: a refused record is its code, no outcome is `no-outcome`; applied and failed answer `PressAnswer` from the record, with `remaining` from `Lists.Remaining`. The answer for a failed press is the failure sentence with `effect` `[]`.
  8. Unlock in every path, including a `Catch`.

  Update the class doc.
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls` -- add `.result` keys to two options and leave the third without, to pin both paths of the sentence:
  - cancel: "You canceled {lines}.";
  - half: no `.result` (its sentence is its name, "Cancel half of the lines");
  - keep: "You kept everything on order. Nothing was changed.".

  In `XData DecisionPlugin`, the cancel plan of a subject starting `zz-break` has a third row that the data API refuses. It is measured first on the stack (inference: a set on an order with its lines nested, which the PRD addendum measured as refused; E-101 a missing uid is 400). The other subjects' plans are unchanged.
- `src/OcuDocket/Test/Api/Capture.cls` -- `Dispatch` takes an optional body and an optional channel header.
- `src/OcuDocket/Test/Flow/ApproveTest.cls` (rewrite, tier 2; bridge calls in a worker job as 10.4 (i); the Executor parameter set to `ExecutorFixture` in a test subclass compiled by `ClassFixture`) -- covers these matrix rows: applied; leave-as-is; the re-check fails; the record is not open; a failure partway with the failed entry kept (DW-344); not put back; the entry would be refused (DW-347); no pending press; a pending press ended by a `Refusal` is not matched (refused `not-open`, nothing written, the refused record unchanged); changes stopped; a recompute error keeps applied. The leave-as-is case asserts the entry's effect "Nothing was changed." and choice the option's name. Each sends a press record it wrote itself and asserts the rows, the entries, the state, the press fields and the version.
- `src/OcuDocket/Test/Api/DecisionsAreaTest.cls` -- replace `TestApproveAnswersNotBuilt` with the API-side rows (body, not-found, hostile uid, not-open, amount, lock held by a worker job, changes-stopped). Each asserts that the number of press records did not change and that nothing was called. Add the product-refusal row: a listed open decision whose issue uid (written by `CandidateWriter.RecordIssue`) names no product issue answers 409 `not-open`; one new press record, ended `refused` `not-open` with `EndedAt`; exactly one `OcuDocket.Flow.Refusal` message sent (the message headers since the test's start, as `ChangesTest.SentSince` L491 counts); no Approve command; version and press count (`State.Counted`) unchanged; the lock free afterwards.
- `src/OcuDocket/Test/Flow/PressTest.cls`, `ChangesTest.cls` -- `Open`, `Await` (deadline), `Answer`, `Pending` (oldest, uid, skips an ended record), `Fill`, and the version on `EndPress`. In `ChangesTest`, the refusal command through the gate:
  - on a pending record whose issue uid names no issue: ended `refused` `not-open`, outcome applied, Changed 0, version unchanged, not counted, no action recorded;
  - on a record already ended `applied`: unchanged;
  - with a `Target` that names no record: the outcome is failed, nothing counted, version unchanged (AD-7: an error, no write);
  - not ready (the ready flag cleared as `TestAnInstanceThatIsNotReadyRefusesACommandThatIsNotMarkedForTheInstall` does): refused `not-open`, the record still has no outcome.
- `src/OcuDocket/Test/Flow/ShapeTest.cls` -- `ResultSentence` of `cancel` renders its `.result` with its params; of `half` (no `.result`) it is the option's name; an unknown option is `invalid-request`.
- `src/OcuDocket/Test/Store/DecisionLogTest.cls` -- `Check` refuses exactly what `Write` refuses, and writes nothing.
- `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls` (new, tier 3, in-process through `Capture.Dispatch`) -- (a) applied cancel: rows changed, issue `closed`, entry and copy, settled; (b) leave-as-is: no data row changed, "Recorded" lead path, settled; (c) `zz-break`: no row changed, entry `failed`, candidate failed `action`, listed as failed and not counted, the issue `workflow action error`, a second Approve 409; (d) a second Approve of an applied decision is refused with nothing logged; (e) on a decision whose issue reads `workflow`, a press record ended by a `Refusal` sent through the gate is `refused` `internal`, the decision stays open and listed, and a following Approve through the area applies it (the refused record is not matched, the new one is filled).
- `src/OcuDocket/Test/Tier3/Flow/DecisionFlowTest.cls` (d), `DecisionStopTest.cls` -- (d) goes through the area (a real press). Adapt the version count. Update the doc.
- `ci/tier3/approve.test.sh` (new) -- over HTTP as `sam` with `X-OcuDocket-Channel: screen`:
  - one applied Approve whose body validates against `contract/decisions.json` `PressAnswer`, with entry channel `screen`;
  - ten Approves on ten ready decisions, each timed from press to answer (`approve_seconds=` each), asserting at least 9 of 10 within 10 s;
  - three Approves on three decisions started at the same moment: all applied, three entries, three settled, three issues `closed` (`concurrent_presses=3`).
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- row E-143 with the measured times and the concurrent result. Run `ci/tests/addendum.test.sh`.
- `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh` -- add a `tier3_approve` term (twice the two new artifacts' measured minutes, rounded up) to the tier3 timeout and its pins. Record both numbers here (DW-121).
- `ci/tests/issue-calls.test.sh` (comment), `ci/tests/log-scope.test.sh` (a mutant: `DecisionLog).Write(` in `Flow/Approve.cls`, whose `Class` line extends `Action`, is red) -- keep the scopes exact.

**Review patches (pass 1; apply each with the smallest change, tests as named):**
- `ci/tier3/approve.test.sh` -- `settled()` returns success on empty output. Make it fail unless the number of result lines equals the number of decisions asked about (and each matches).
- `src/OcuDocket/Api/Decisions.cls` -- `AnswerOf` must never turn an applied or failed record into a 500: wrap the `Lists.Remaining` call in its own Try/Catch, log a warning, and fall back to the none-left sentence is NOT allowed (it would claim something false): use an empty `remaining` only if `contract/decisions.json` `PressAnswer` allows an empty string, else the least false catalog sentence the contract allows; record the choice under Design Notes "Decided in-stage". `MostUid` is 50 (the `Flow.Approve.CandidateUid` MAXLEN), not 200; adjust the comment and the test uid lengths.
- `src/OcuDocket/Flow/Action.cls` -- `AwaitAction`: when the loop ends with the issue still reading `workflow`, log a `$$$LOGWARNING` naming the issue uid and the wait, then continue.
- `ci/tests/issue-calls.test.sh` -- the comment names `OcuDocket.Api.DecisionsComplete` as the one caller of `Issues.Complete` (the rule allows the `Api/Decisions*` glob).
- `Test/Api/DecisionsAreaTest.cls` -- (1) POST `keep` (leave-as-is) with a non-null `amountShown` such as "5.00": 200 applied (pins the area's exemption). (2) POST for an open, listed decision with no issue uid: 409 `not-open`, press count unchanged. (3) Remove the assertion that checks only the string `Put` returned and rename `...NeverReachesSql` so the name claims only what is asserted. (4) A refusal case where the job's `Left` is under 1 second: wait for the job to finish (poll up to 10 s for a message or the job's end), then assert no `Refusal` was sent and the record still has no outcome (also in `ChangesTest.TestTheCallCommandStartsAJobAtOnce...`, which today reads the record before the job could act).
- `Test/Flow/ApproveTest.cls` -- add a fifth case to the failing re-check test: a press for `cancel`, the command sent `half` (or the reverse): the failed path, nothing applied.
- `Test/Tier3/Flow/ApproveFlowTest.cls` -- hermetic: `OnBeforeOneTest`/`OnAfterOneTest` forget the log entries and delete the press records the test wrote (by its own ids), and `Unstage` restores `^OcuDocket.State` as it restores `^OcuDocket.Config`. Leave-as-is asserts the settled entry is the one this test wrote (its id) and holds a copy. Assert in test (a) that `moved` holds at least one figure id IF a KPI of the test kind moves under the cancel plan (measure it; if none moves on the fixture, record that under Design Notes and keep the shape assertion). Assert that the analysis process's success is logged and no analysis timeout error is in the event log after an Approve (pins `AwaitAction`); restore a meaningful bound in `DecisionFlowTest` (d) where possible, else explain under Design Notes.
- `## Verification` mutation lines (Rule 19) -- on `s105`, apply, observe red, revert (tree byte-identical) and write the `mutation:` line for: AC 2 (the channel header dropped, or the option's product number hard-coded), AC 8 (the not-open check of a settled decision skipped in the area), `AwaitAction` removed, the `Left < 1` guard removed, the area's leave-as-is exemption removed, the option-mismatch check removed. AC 9: name the mutation (the lock taken on a shared key) and run it only if it fits in one foreground call; else write `mutation: not run, <why>`.

**Acceptance Criteria:**
- Given an open, listed decision and a press naming its uid, option and amount, when the `Decisions` area receives it, then it checks open, listed and amount before the product call and refuses with `not-open`, `not-found`, `invalid-request` or `changes-stopped` with no press record (DecisionsAreaTest).
- Given the check passes, when the press is handled, then the record holds who, the channel from `X-OcuDocket-Channel`, the command, the uid, the option, the amount shown and the stated effect, and `completeissueworkflow` gets the option's product number (approve.test.sh, ApproveFlowTest a).
- Given the Approve command, when it runs, then it checks again, plans, executes, writes the entry with the copy, settles before the one recompute, builds the cubes, reads the KPI figures before and after through the KPI gate, moves the version, fills the press and queues a reconcile; and the API answers applied with the sentence, the effect as stated, the moved figures, the remaining sentence, the entry id and the new version (ApproveTest; ApproveFlowTest a; approve.test.sh). Integration AC: `OcuDocket Analysis` reads Approve's `applied` from `OcuDocket Changes` and the product's issue reads `closed`. The real HTTP answer validates against the contract's `PressAnswer`, the shape Epic 11's generated client consumes.
- Given a leave-as-is option, when it is approved, then no data changes, no amount is checked, and the decision is settled and logged `done` with its copy, and its entry's effect says "Nothing was changed." (ApproveTest; ApproveFlowTest b).
- Given an option, when its answer sentence is worked, then it is the kind's `.result` when the catalog holds one, else the option's name (ShapeTest: `cancel` and `half`).
- Given the product refuses `completeissueworkflow`, when the area handles the press, then the API process writes no outcome: it sends the refusal command through the gate, the change item ends the record `refused` with `not-open` (the issue no longer reads `workflow`) or `internal`, the area answers that code from the record, nothing is counted and the version stays; a later Approve command never matches the refused record (DecisionsAreaTest; ChangesTest; ApproveTest; ApproveFlowTest e).
- Given a forced data API failure partway (`zz-break`), when it is approved, then no part remains, the press and the entry say not done, the candidate is failed `action`, listed as failed and not counted, and a second Approve is refused (ApproveFlowTest c). DW-344: the failed entry exists after the command (ApproveTest).
- Given an entry the writer would refuse, when the Approve runs, then no data call is made and no applied change is left without its entry (DW-347, ApproveTest).
- Given a decision already approved elsewhere, when a second Approve arrives, then it is refused `not-open` and nothing changes or is logged (ApproveFlowTest d; DecisionsAreaTest).
- Given ten Approves and three simultaneous presses, when timed on a stack, then at least 9 of 10 answer within 10 s and all three close correctly, and E-143 records it (approve.test.sh; addendum.test.sh).
- Given this story's code, when the static and scope checks run, then they pass, and U-103's checks stay green (`ci/static-checks.sh`, log-scope, issue-calls, executor-scope, layers, test_lots_source).

### Review Findings

Code review 2026-12-06 (stage cr-1; four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 52 raw findings, 20 entries after grouping, 18 rejected). Binding rulings U-115, U-118, AD-10, the optional result key and the 20 s wait hold, and U-103 holds: `Product/Analysis.cls` is unchanged, and nothing on the post-decision path opens an issue.

- [x] [Review][Decision] An Approve's `moved` never holds a KPI over the candidate head cube — The after-read (`Approve.Run`) runs before the queued reconcile, which alone builds that cube (AD-7; `Recompute.BuildOwnCubes` builds `OverCandidates` 0 only), and `Api.Kpi.Declarations(0)` serves the issue KPIs too. So the KPI a settled decision lowers never appears in `moved`. Design Note (w) puts the empty `moved` at tier 3 down to the fixture; this timing is the cause. Resolving it needs an architecture call (AD-4 against AD-7: build the head cube in the command, fill `moved` after the reconcile, or accept the gap). Ledgered as DW-417, decision-pending, owner burndown.
- [x] [Review][Decision] The failed path writes the candidate and queues no reconcile (AD-7: "queued after every command that wrote ... a candidate"), and the spec's failed-path task leaves the reconcile out — Measured on a stack: with `AwaitAction` plus a queued reconcile after `RecordFailed`, the reconcile's `kpiissues` closed the issue of the action-failed decision. `ApproveFlowTest` (c) then never read `workflow action error` in 30 s, against the intent row "Re-check fails ... Issue reads workflow action error (10.3)". The spine and the spec conflict (Rule 5), so the patch was reverted and the spec's behavior kept. The cost is that the head cube and the kind's issue KPI still count the failed decision until the next reconcile. Ledgered as DW-418, decision-pending, owner burndown, for the lead's ruling (amend AD-7 for an action-failed candidate, or the matrix row).
- [x] [Review][Patch] A record the data API cannot read (an error other than not-found) after the product's call answered failed with no entry, no `Fill` and the candidate left open, against AD-9 (HIGH) [src/OcuDocket/Flow/Approve.cls:Run] — fixed: the read goes through an overridable `Read`, and an error other than not-found takes the failed path. Pinned by `ApproveTest.TestARecordThatCannotBeReadFailsTheDecisionWithItsEntry`.
- [x] [Review][Patch] The area ignored the `CompleteCall` outcome [src/OcuDocket/Api/Decisions.cls:Pressed] — When the change item refused it (instance not ready) or failed it (its job did not start), no call was made, yet the area waited the full 45 s before answering no-outcome. Fixed: it logs a warning and answers from the record at once. Pinned by `DecisionsAreaTest.TestApproveAnswersAtOnceWhenTheChangeItemDoesNotRunTheCallCommand`. The record still keeps no outcome (DW-412).
- [x] [Review][Patch] The "lock is free afterwards" assertion could not fail (this process can take its own lock again) [src/OcuDocket/Test/Api/DecisionsAreaTest.cls] — fixed: a worker job must take the lock.
- [x] [Review][Patch] `RecomputeAfter`'s reconcile after a failed recompute was unpinned (the test override bypassed it) [src/OcuDocket/Flow/Action.cls] — fixed: `RecomputeAfter` calls an overridable `Recompute` and the new `QueueReconcile`. The test command fails `Recompute` only, and asserts that a `Reconcile` was sent.
- [x] [Review][Patch] Which figures `moved` holds was unpinned [src/OcuDocket/Test/Flow/ApproveTest.cls] — fixed: `TestTheFiguresThatMovedAreWorkedFromTheReadBeforeAndTheReadAfterTheApply` asserts `Moved` exactly.
- [x] [Review][Patch] Approve tests left press records behind, or could bind one an earlier run left [DecisionsAreaTest, ApproveFlowTest, DecisionFlowTest (d)] — fixed: each deletes the Approve press records of the `zz-test-` uids (after each test, or before its press).
- [x] [Review][Patch] `CompleteCall.Run` checked `$Test` after an untimed `Job`, which leaves `$Test` unchanged (measured on slot B) [src/OcuDocket/Flow/CompleteCall.cls] — fixed: `Job ...::..#StartWithin` (5 s).
- [x] [Review][Patch] `DecisionsComplete.Run` discarded the refusal's send result [src/OcuDocket/Api/DecisionsComplete.cls] — fixed: it logs a warning when no refusal is sent (no time left), when the send fails, or when the refusal is not applied in time.
- [x] [Review][Patch] An exception in the area was answered `internal` with nothing logged [src/OcuDocket/Api/Decisions.cls:Approve] — fixed: `$$$LOGERROR`.
- [x] [Review][Patch] The `Refusal` class doc named the area as its sender [src/OcuDocket/Flow/Refusal.cls] — fixed: it names the `DecisionsComplete` job.
- [x] [Review][Patch] AC 2: who, the uid, the option and the stated effect were unasserted on an area press [DecisionsAreaTest product refusal] — fixed.
- [x] [Review][Patch] The job's `Refusal` issue uid was unpinned [DecisionsAreaTest product refusal] — fixed: the sent message's `Target` and `IssueUid` are asserted.
- [x] [Review][Patch] ChangesTest's no-time-left case could read the result before the job reached its guard [ChangesTest] — fixed: it watches for a refusal for 2 s more.
- [x] [Review][Patch] DecisionFlowTest (d)'s 0-99 poll bound could not catch `AwaitAction` removed [DecisionFlowTest] — fixed: `after [0-2] polls`, the measured 0 with a margin.
- [x] [Review][Patch] The 10.3 test of `RecordSettled`'s open-only guard was dropped [ApproveTest] — restored as `TestTheWriterSettlesOnlyAnOpenRecord`.
- [x] [Review][Patch] The `MostUid` test could not fail (a 300-character uid locks fine) [DecisionsAreaTest] — fixed: a 600-character uid, which makes a lock fail with `<SUBSCRIPT>` (measured on slot B).
- [x] [Review][Patch] AC 11 had no `mutation:` line — closed in this pass (see `## Verification`).
- [x] [Review][Defer] DW-412 (a stale outcome-less press bound by a later Approve; occurrence appended) has more causes [src/OcuDocket/Store/Press.cls:Pending, src/OcuDocket/Flow/Action.cls:PressOf] — deferred: `CompleteCall` refused or failed; the refusal not sent or late; `Left` used up by the full-name lookup; and since U-118 the job queues the `Refusal` after the product answers, so Design Note (m)'s queue order no longer holds when a call outlives the deadline. Any fix changes ruling 2's oldest-pending match. Occurrence appended for the lead's adjudication. Options: match the oldest pending press of the same option first, or expire a record after a bound.

Rejected:
- `low` The job's `left` is the value from before the product call, and its under-1 guard cannot fire in production. The stale value only lengthens the job's own wait and sends the refusal in more cases; the guard is specified (Execution step 6, review patch (4)).
- `low` A `ResultSentence` error fails the decision. Unlikely: the catalog is checked in CI, and its read is the one `Shape.Copy` needs for `Check` anyway.
- `low` AD-9's text and diagram are not amended for U-118. The spine's Conventions row "Decision call path" records it, and spine edits are the lead's (Rule 20).
- `low` `Pending` relies on the default storage global. PressTest's Pending test goes red on any storage change.
- `low` The matrix row on DW-347 says "no plan call". The fix would edit the spec, and AC 8 (no data call) holds.
- `low` A failed entry shows raw ids when the decision cannot be served. A rare path, and the fix needs new public text.
- `low` A product error after the product took the choice: the refusal ends the record first. Unlikely, and the fix adds a branch.
- `low` Changes stopped after the area's check but before the job's call. Specified by the row "Changes stopped while queued", and AD-11 (a restore follows).
- `low` `AwaitAction` holds the change item about 6 s per Approve. This is the binding 20 s ruling, measured in E-143 and recorded as a residual risk.
- `low` The reconcile could close the issue before the analysis process dequeues its answer. Measured green with 3 concurrent presses, and the fix belongs in `Reconcile.cls` (Story 10.7).
- `low` A negative option amount cannot be approved. No kind serves one, and the pattern is the contract's.
- `false` A non-canonical amount from the plug-in. Both sides are the canonical money text of `ocudocket.items`.
- `low` `StatedEffect` over 1024 characters. Decided in-stage, Design Note (i).
- `low` `Moved` or `Sentence` over their MAXLEN. Unlikely: about 50 KPIs, or a 1024-character sentence.
- `false` The not-open check after `RecordSettled` was removed. The change item runs one command at a time, so the record read open at the start of `Run` cannot change before `RecordSettled` (AD-10, AD-27).
- `low` The area's under-1 s guard and its `no-outcome` answer are unpinned. Folded into DW-412; pinning them needs a 45 s test.
- `low` DecisionStopTest (b)'s name. Cosmetic: the name still describes its setup.
- `low` `Lists` did not get a public reader of the listed record. Behavior is identical and no read was added.

## Spec Change Log

- 2026-12-06 (lead, spec validation): the four "For classification" items ruled (U-115 for 1 and 4; 2 and 3 decided: AD-10 compliance through a refusal command, and an optional result key with the option's label as fallback). Status reset to `draft` for a re-plan on the spec path.
- 2026-12-06 (plan, re-plan cycle 2): applied the four rulings. The intent block's product-refusal row and its Approach and Always lines are rewritten to ruling 2 (the plan stage wrote that block, and the lead's ruling overrides it); rows added for the refusal command's ended-record, late and AD-7 paths and for an option with no `.result`. `Store.Press.Refuse` dropped; `OcuDocket.Flow.Refusal` added with its tests (ChangesTest, DecisionsAreaTest, ApproveTest, ApproveFlowTest e). `ResultSentence` falls back to the option's name; the test kind's `half` has no `.result`. A leave-as-is entry's effect is the new `log.effect.nothing-changed`. Code Map lines re-checked only where the rulings touch.
- 2026-12-06 (implement): the area's call to the product moved into a job started by a new command (`CompleteCall`) because the API's process cannot read the service account's password (Design Notes p); the Approve waits for its issue to leave the workflow before it queues the reconcile (Design Notes q). Neither changes the contract, the seams or a code.

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 39 findings — high 0, medium 14, low 22, false 3, maybe-false 0
- findings:
  - `[medium]` `[defer]` [blind] A press record that never reached the change item (Gate.Send failed, Left under 1, the completion job died, or Changes.Admits refused the command before PressOf) stays outcome-less and the next Approve of the same uid binds it — real, reachable only through an infrastructure failure; the oldest-pending match is the spec's own decision (b), (m) and F-6 and a safe fix (expire, or match by press id) changes AC'd matching behavior and Approve's seam; deferred with severity medium for the lead's ledger, see frontmatter
  - `[medium]` `[patch]` [blind] ci/tier3/approve.test.sh settled() succeeds on empty output — fixed: it now needs one matching result line per decision asked about
  - `[low]` `[reject]` [blind] Approve holds the change item for about 5 s so concurrent presses serialize; headroom not measured — real design property, measured and recorded in E-143 (3 concurrent, 5.9 to 6.1 s each); more than about 7 at once answer no-outcome by the F-6 row; no code fix in this story
  - `[medium]` `[patch]` [blind] AnswerOf can turn an applied or failed record into a 500 when Lists.Remaining throws — fixed: RemainingOf wraps the call, logs a warning and answers an empty remaining
  - `[low]` `[patch]` [blind] MostUid 200 contradicts the 50-character candidate uid — fixed: MostUid is 50, uid tests use 51 and 300
  - `[low]` `[reject]` [blind] the executor-refused path in Approve.Run is untested — behavior equals the matrix row Changes stopped while queued (refused, nothing written); the window is the same as the checked row
  - `[medium]` `[patch]` [blind] ApproveFlowTest leaves press records, entries and State behind — fixed: hooks forget entries and delete the test's press records, Unstage restores ^OcuDocket.State
  - `[low]` `[reject]` [blind] no HTTP test of the failed or refused paths — in-process tier 3 and tier 2 cases cover them; adding minutes to approve.test.sh is not worth it
  - `[low]` `[patch]` [blind] issue-calls comment names the wrong caller — fixed: names OcuDocket.Api.DecisionsComplete
  - `[low]` `[reject]` [blind] the refusal's wait is not reduced by the time already spent — the wait is the job's own, never the API's; a longer wait ends no outcome differently
  - `[medium]` `[defer]` [edge] stale outcome-less press captured by a later Approve (same root cause as the first finding) — grouped with the first finding
  - `[medium]` `[defer]` [edge] PressId empty when Changes.Admits or Context.Load refuses before Run reaches PressOf, so the record never ends — grouped with the first finding; the AD-7 install row accepts the refusal, the record stays outcome-less
  - `[low]` `[reject]` [edge] Executor refused after the product call leaves the candidate open — the matrix row Changes stopped while queued specifies refused, nothing written
  - `[low]` `[reject]` [edge] Execute throwing (bad Executor parameter or plan) writes no failed entry — theoretical: the executor returns a result for every data failure; Handle still ends the press failed
  - `[low]` `[reject]` [edge] Log.Write or RecordSettled failing after a done apply is only logged — specified by the DW-347 residual (wontfix-theoretical unless seen)
  - `[false]` `[reject]` [edge] answer.plan null while answer.found is true — recompute.plan returns a plan whenever found is true
  - `[false]` `[reject]` [edge] served option without effect or productNumber — Shape serves both for every option; Lists.Decision rejects an option it does not have
  - `[low]` `[patch]` [edge] AwaitAction ends silently when the issue still reads workflow — fixed: a LOGWARNING names the issue uid and the wait
  - `[low]` `[reject]` [edge] recompute.plan raises KeyError for a malformed stored detail — plugins.plan reads the same stored detail and Recheck refuses a missing option first
  - `[low]` `[reject]` [edge] Pending scans every record from 1 to the last id — the table empties at every restore and the demo's press history is small; indexing adds a global
  - `[low]` `[reject]` [edge] PressOf runs before the changes-stopped check — decided in-stage: the press is found first so a stopped press ends refused; recorded under Design Notes
  - `[false]` `[reject]` [edge] removed IsDecisionWith sends an unlisted record to the failed path — the matrix row Re-check fails after the product call specifies that path
  - `[low]` `[reject]` [edge] spec lists changes-stopped before no-pending-press (claim) — same as the previous row
  - `[medium]` `[patch]` [gap] the area's leave-as-is amount exemption is unpinned — fixed: DecisionsAreaTest posts keep with 5.00; mutation line written
  - `[medium]` `[patch]` [gap] Approve.Recheck option-mismatch check is unpinned — fixed: ApproveTest mismatch case; mutation line written
  - `[medium]` `[patch]` [gap] moved is never asserted non-empty end to end — measured: no KPI of the test kind moves under the cancel plan on the fixture, so the shape assertion stays and the measurement is in Design Notes; MovedOf is pinned alone
  - `[medium]` `[patch]` [gap] AwaitAction has no test and the poll bound was loosened — fixed: ApproveFlowTest asserts the process success is logged and no timeout error; mutation line written; bound is now at most 99 polls
  - `[medium]` `[patch]` [gap] the Left under 1 test is vacuous; no area-level no-outcome test — fixed: the test waits for the job; the slow area-level no-outcome case is not added (LOW, deadline test is 45 s)
  - `[low]` `[patch]` [gap] issue-less decision answer is untested — fixed: DecisionsAreaTest case
  - `[medium]` `[patch]` [gap] ApproveFlowTest not self-contained — same fix as the cleanup finding
  - `[low]` `[patch]` [gap] trivial assertion and misnamed test in DecisionsAreaTest — fixed: assertion removed, test renamed
  - `[low]` `[reject]` [gap] one recompute is not counted — the ordering tests pin the single recompute's place; a counter adds fixture surface for a theoretical double call
  - `[low]` `[reject]` [gap] one clock value is not asserted — the entry and the executor read the same variable in Run; no reachable divergence
  - `[medium]` `[defer]` [gap] stale Pending with two records of one uid is untested — grouped with the first finding
  - `[low]` `[reject]` [gap] PressTest Await timing window 1 to 4 s — the window is generous against 0.2 s polling
  - `[low]` `[reject]` [gap] ChangesTest not-ready test renames the ready marker — an existing precedent of the same suite; restore runs in the same method
  - `[low]` `[reject]` [gap] no static scope check for Store.Press End, Fill and Version callers — not required by the spec; the behavioral tests pin the refusal path; the class doc states the rule
  - `[low]` `[patch]` [gap] AC 2, 3, 8 and 9 have no mutation line — fixed: mutation lines written for AC 2, 8, AwaitAction, Left under 1, leave-as-is exemption, option mismatch and AC 9 (lock on a shared key, red in approve.test.sh)
  - `[medium]` `[reject]` [intent] the product call and the refusal send moved out of the area into Flow.CompleteCall and Api.DecisionsComplete (the API account cannot read the service credential, measured in E-143) — the observable behavior of every AC holds and the contract's wording is met by a helper under Api/Decisions*; recorded as Design Notes (p) to (u) and flagged to the lead as a veto-window item (credential path, security posture) in the closing report; not an intent gap because the intent's observable outcomes are unchanged
- patches applied by a fresh subagent after the review; verification re-run on the patched tree (loop checks, tier 2, tier 3, the ci/tests sweep: all green).

## Design Notes

**Lead rulings on the four items "For classification" (2026-12-06). Binding for the re-plan:**
1. **Store.Press gets `Sentence`, `Moved` and `StateVersion`: kept** (veto U-115).
2. **The press helper does not write an outcome.** AD-10's Rule says the change item writes the outcome on a press record, so comply (U7): when the product refuses `completeissueworkflow`, the API sends a small refusal command through the gate (`OcuDocket.Flow.Gate`, to `OcuDocket Changes`), and that command's `Run` writes the refused outcome on the press record. No `Store.Press.Refuse` called from the API process. Keep the per-decision lock and the oldest-unanswered match; a refused press is then answered, so a later Approve cannot match it.
3. **The answer sentence:** the kind catalog's OPTIONAL key `<kind>.option.<id>.result` when present, else the option's own label (UX-DR91: what was chosen). No kind is required to supply the key (spine Conventions row "Press answer sentence", added 2026-12-06). The test-only kind may supply it to pin both paths.
4. **"Recorded" for leave-as-is: kept as read** (veto U-115): the log entry's result is `done`, its text says nothing was changed, and the screen's existing word is "Recorded". No contract change.

**Governing ADs:**
- AD-9: the order; refusals before the product call; failed with cause `action` after it; the copy as served.
- AD-10: one press helper, one record; the change item writes every outcome, a product refusal's included (the refusal command); one command at a time.
- AD-11: the executor alone applies; put-back; changes stopped.
- AD-4: the effect as stated at the press; the moved figures worked by the change item through the one reader.
- AD-13: one writer for each table.
- AD-14: the envelope, one error shape and the version.
- AD-15: catalogs.
- AD-16: who and the channel.
- AD-27: settled or failed before the recompute; never back before a restore.
- AD-8 (U-103): Analysis is untouched.
- AD-7: a reconcile is queued.
- AD-22: tiers.
- No AC contradicts an AD.

**For classification (ruled 2026-12-06; kept as the record of what was asked, the rulings above bind):**
1. **Store.Press gets three properties (`Sentence`, `Moved`, `StateVersion`): an additive change to an OcuDocket table.**
   - Why: AD-4 and AD-10 already say the press record holds the answer, the change item works the moved figures, and nothing else stores them. The table empties at every restore.
   - Alternatives: (a) keep sentence and moved in the log entry (a failed press has no copy, and `log.json` has no moved field); (b) work them at answer time (against AD-4).
   - Recommended: keep.
2. **The press helper ends a record whose product call failed (`Store.Press.Refuse`).** AD-10 says the change item writes the outcome, and here no command ever ran.
   - Without it, a stale pending record could be matched by a later Approve of the same uid.
   - Alternatives: (a) a refusal command through the gate (it adds a command for bookkeeping); (b) leave it pending and match the newest record (wrong after a no-outcome press).
   - Recommended: allow, as within AD-10's intent.
3. **A new per-option catalog key `<kind>.option.<id>.result`** (the sentence of `PressAnswer`; UX-DR91 "{what was chosen}"; the screen adds the lead word, `approve-press.ts` L131).
   - It extends the Conventions row "Items of step 2a" (L548), so the lead adds it under Rule 20, and kind stories 12-15 supply it.
   - Alternative: render `.record` (the product's record form, in the wrong voice).
4. **"Recorded" for leave-as-is.** `contract/log.json` LogEntry `result` is `done | not-done`, and the writer's results are `done, failed, not-put-back`.
   - Read here as: the entry is `done`, its effect is the option's sentence ("… Nothing was changed."), and "Recorded" is the screen's lead word (`press.notice.recorded`).
   - Alternative: a contract change adding `recorded` (contract-story work; Epic 17 consumes it).
- No new `%ExecDirectNoPriv` read, and no new veto item for SQL:
  - the API reuses `Lists`' reads (10.4, U-109);
  - Approve keeps `DataApi.Get`;
  - `Pending` walks objects;
  - the Python plan uses `recompute:run`'s reader.

**Decided in-stage:**
- (a) **How the press reaches the command.** The analysis process stays untouched (U-103), so the command finds its press by `Pending` (the oldest open Approve press of its uid). The per-uid lock and the refusal command keep at most one such record. `completeissueworkflow`'s `comment` does not reach the task response: `EnsLib.Workflow.TaskResponse` has no comment property.
- (b) **The lock name** `^OcuDocket.Press("approve", uid)` is a lock only, never set. A held lock is `not-open`: another press is in flight, so the decision is not as the reader saw it.
- (c) **Not open in the command** (settled, withdrawn, failed) is refused with nothing logged: no record can be failed, and AC 7 says nothing is logged. An open record that fails the re-check takes the failed path (AD-9).
- (d) **A done apply stays applied** when the recompute, the cube build or the KPI read fails afterwards. The entry is done and the data changed, so answering "failed" would be false (default 5). It is logged with `$$$LOGERROR`, and a reconcile is queued.
- (e) **Leave-as-is** makes no plan call and no executor call. It still recomputes, so the other open items stay current.
- (f) **`remaining` is worked at answer time** from the open, listed decisions, using the UX words ("1 decision left.", "{n} decisions left."). For none, it uses the UX's existing none-left first sentence, "No decision is left.".
- (g) **The failed answer** uses the sentence `items.failed.decision-action`, with `effect` `[]` and `moved` `[]`. The screen shows its own failed state and reads only `outcome` and `moved` (`approve-press.ts` L121-123).
- (h) **A product refusal** maps to `not-open` when `Issues.StatusOf` no longer reads `workflow`, else `internal`. The refusal command works the code in the change item's job, so the API account needs no read of the issue table and the API makes no second product read. What the product answers to a second `completeissueworkflow` is (inference) until measured; implement records it.
- (l) **The refusal command** (ruling 2) follows `FullNameLookup`: a `Target` record and no press of its own, so `Changes.Handle` answers applied, moves nothing and counts nothing, and its `Run` ends the record through the pinned `Store.Press.End`. `Step "2a"`: it exists only for step 2a's presses (`ci/steps.py` needs a Step). It leaves a record that already has an outcome as it is, so an Approve that ran first is never overwritten.
- (m) **Queue order keeps the match right.** The lock is released when the answer is `no-outcome`, but a refusal command still queued was queued before the Approve command of any later press (that one is sent by `OcuDocket Analysis` only after the later product call), so it ends the old record first.
- (n) **The log entry's texts** follow `contract/log.json`'s examples: choice is the option's name; effect is "Nothing was changed." for leave-as-is (`log.effect.nothing-changed`, ruling 4, the UX's and the contract's words), the answer sentence for any other done option, and the existing `log.failed.*` sentences for failed and not-put-back. The key is a log key, so a kind that supplies no `.result` still logs "Nothing was changed.".
- (o) **The fallback sentence** is the option's `.name` as served (`Option.name`): "the option's own label" of the spine row, since the served `labels` are tags (`recommended`, `leave-as-is`), not words.
- (i) **`StatedEffect` stays 1024 characters.** The test kind's line is about 130 characters, so a kind needs 7 or more lines to reach it.
- (j) **The forced failure at tier 3** is a refused data API call at row 3 of a `zz-break` subject's plan. It is a real partway failure, with no test hook in production code. Tier 2 covers failed and not-put-back through the `Executor` parameter.
- (k) **A KPI read** runs before `Check` and again after the recompute. `moved` holds every KPI whose `figure.value` changed, with its figure after.
- (p) **The API's process cannot call the product (measured, E-143).** The service account's password is in the credential's secondary storage, which `OcuDocket_App` does not read: `Product.Client.Credentials` answered `internal` at once for a call from the HTTP process (500 in 0.02 s), while the same call made in-process by a test user worked. So the area never calls `Issues.Complete` itself. It sends `OcuDocket.Flow.CompleteCall` (Step `2a`, no press, changed 0) through the gate; its `Run` starts `OcuDocket.Api.DecisionsComplete.Run` in a job and answers at once (the call cannot be made in the change item: the product resumes the analysis process, which sends its Approve command to that same item and waits). `DecisionsComplete.Run`, in `Api/Decisions*`, is the one caller of `Issues.Complete` (`ci/tests/issue-calls.test.sh` unchanged). When the product refuses the call, that job logs a warning and sends the `Refusal` command through the gate with the time left, so the API process still writes no outcome. The area sends one `CompleteCall`, and the job one `Refusal`.
- (q) **Approve waits for the issue before its recompute (measured, E-143).** The queued reconcile builds the candidate cubes and calls `kpiissues`, which closes the issue of a record the KPI no longer counts (E-46). Run right after the Approve, it closed the issue before the analysis process read `workflow action triggered` (that status comes about 5 s after the choice), and the process ended with `did not read workflow action triggered within 30 seconds` (event log errors, `DecisionFlowTest` (d) red on the process's success line). `Action.AwaitAction` waits, for 20 s at most, until the issue no longer reads `workflow` (existing `Issues.StatusOf`, no new read), after the candidate is settled and before the recompute that queues the reconcile. An empty issue uid, as the tier 2 tests have, returns at once. `DecisionFlowTest` (d) now reads the status at poll 0 (`after 0 polls`), so its pattern accepts 0 or more polls.
- (r) **The command finds its press first.** `Action.PressOf` sets the command's `PressId`, because the Approve that `Analysis` sends carries none, and `Changes.EndPress` ends the record the command found. It runs before the changes-stopped check, so a press that stopped changes meanwhile is ended `refused` `changes-stopped`, not left without an outcome.
- (s) **Version before outcome.** `EndPress` writes `StateVersion` before `End`, so a reader that polls the record and sees the outcome sees the version.
- (t) **Test seams.** `ApproveTest` and `ApproveFlowTest` plant only the test decision's plug-in (`CandidateKpiFixture.PlantDecision`; the job plug-in is not planted, so a recompute never writes a test job) and restart the change item; the test process makes its bridge calls (the record's detail) before the plant, or in a job (`ApproveFlowTest.WriteJob`), because a process that loaded Python before the files changed is refused. The test plan rows are made by `CandidateKpiFixture.MakeRows` (orders `zz-test-po-1` and `zz-test-po-2`, line `zz-test-pol-1`), and the cancel plan's `zz-break` third row sets a line's quantity to a text, which the data API refuses (measured with an order's nested lines and a field the object does not have, each also refused; `items.check_plan` allows no nested value).
- (u) **Footprint extensions of the build.** `python/tests/test_recompute_plan.py` (new), `Api/DecisionsComplete.cls` (inside `Api/Decisions*`), `Flow/CompleteCall.cls`, `Flow/Refusal.cls`, `Flow/Action.cls`, `ci/tests/log-scope.test.sh` (two cases), `ci/tests/issue-calls.test.sh` (a comment), `ci/tests/package-files.test.sh` and `.github/workflows/ci.yml` (the tier3 term).
- (v) **`remaining` when the count cannot be read.** `Api.Decisions.AnswerOf` works the sentence in its own `Try`/`Catch`, logs a warning and answers an empty `remaining`: `contract/decisions.json` `PressAnswer.remaining` is a plain string with no minimum length, and no catalog sentence ("No decision is left." included) would be true of a count that was not read. An applied or failed record is never answered with an error. `MostUid` is 50, the `Flow.Approve.CandidateUid` MAXLEN.
- (w) **`moved` at tier 3 (measured).** No KPI of the test kind moves under the cancel plan on `ApproveFlowTest`'s fixture (the answer holds `moved: []`), so test (a) keeps the shape assertion (a list) and states the measurement in a comment. `DecisionFlowTest` (d) bounds the process's wait at 99 polls of a tenth of a second (measured: 0): the Approve waits for the issue to leave the workflow (`AwaitAction`), so the process reads `workflow action triggered` at once, and a bound of 99 stays far from its 300-poll timeout. `AwaitAction` logs a warning when the issue still reads `workflow` after its wait.

**Declined A-4 (Epic 9 retrospective):** this story does not edit `Flow/Reconcile.cls`, and Story 10.7 does. F-6 is covered by the `no-outcome` row.

**Ledger inbox:**
- DW-344: addressed. The matrix row "data API failure partway", the `ApproveTest` failed-entry test, and no `TSTART`.
- DW-347: addressed. `DecisionLog.Check` runs before `Apply`, the matrix row "Entry would be refused", and the `ApproveTest` case. The residual is a storage fault of the final `%Save` after a checked entry: logged, `logEntry` null, and `wontfix-theoretical` unless seen.

**Rule 2 (extend, don't copy):**
- `Press.Run` is split into `Open`, `Await` and `Answer`, and Approve reuses them.
- `DecisionLog.Check` shares `Write`'s validation.
- `recompute.plan` follows `rows`.
- The KPI figures reuse `Api.Kpi.Declarations`, `Gather` and `Answer`.
- `Lists` exposes `Find` and `CountFigure`'s words.
- `Capture.Dispatch` is extended.
- The test subclass of `Approve` follows `ExecutorFixture`.
- `Flow.Action` is the base Confirm (10.6) extends.
- `Area.Body` is shared with `Strip.Confirm`.
- `Flow.Refusal` follows `FullNameLookup` (a `Target` record, no press of its own); 10.6's Confirm sends it too.
- `Shape.ResultSentence` reuses `OptionsOf`'s rendering and `Renderer.Has` (as `.weeks.hide`).

**Consumes:**
- 10.1 the executor;
- 10.2 the log;
- 10.3 `Issues.Complete`, Analysis, `RecordSettled`/`RecordFailed`, the test kind and plug-in;
- 10.4 the route, `Lists` and `Shape`;
- the press helper and change item (skeleton);
- `KpiGate`.

**Consumed-by:**
- 10.6 (`Flow.Action`, `Area.Body`, the press steps, `Flow.Refusal`);
- 10.7 (the whole loop, settled stays settled);
- Epic 11's screen (`approve-press.ts`, PressAnswer and codes);
- Epic 17 (log entries with copies);
- the MCP server (AD-25, the same route);
- 19.3 (end to end).

The Integration AC is the tier 3 HTTP answer validated against the contract, plus the issue closed by the process.

**Platform leads applied:**
- Analyses are deleted before or with the issue (fixture order unchanged).
- The tier 3 setup runs `LoadHeads` before a step 1 recompute.
- KPIs are read only through `KpiGate`.
- No new product KPI call.
- No TIMESTAMP DDL.
- A-11 rows are in the matrix.
- DW-121: the tier3 timeout is raised.

**Footprint:**
- In: `Flow/**`, `Store/**`, `Api/Decisions`, `Test/**`, `ci/` checks.
- Extensions to report:
  - `src/OcuDocket/Api/Area.cls`;
  - `src/OcuDocket/Text/Decisions.cls` and `src/OcuDocket/Text/Log.cls`;
  - `python/ocudocket_io/recompute.py` and its test;
  - `ci/tier3/approve.test.sh`;
  - `.github/workflows/ci.yml`;
  - the addendum row.
- Not touched: `Flow/Feed.cls`, `Flow/Reconcile.cls`, `Product/Analysis.cls`, every contended path.

## Verification

**Setup:**
- Every call exports `TMPDIR` as the session scratchpad.
- Destructive checks run only on a throwaway stack `s105` (and `tier3` from `ci/tier.sh`), never on slot B.
- Fresh tree: `idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-105; bash ci/release-tree.sh --ref "$t" "$D"`.
- Class call (C is the class): `printf '%s\n' 'Set ^UnitTestRoot="/tmp/ocd-unit"' 'Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")' 'Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","C","/nodelete")' Halt | bash ci/stack.sh session --name s105 SC > "$TMPDIR/C.log" 2>&1`.

**Commands:**
- (loop) `python3 -I ci/layers.py check && python3 -I ci/signature.py check && python3 -I ci/clock.py check && python3 -I ci/catalogs.py check && python3 -I ci/contract.py check && bash ci/static-checks.sh` -- expected: exit 0.
- (loop) `bash ci/tests/python-unit.test.sh > "$TMPDIR/py.log" 2>&1; echo rc=$?` -- expected: rc=0, the new `recompute.plan` tests and `test_lots_source` included.
- (loop) `bash ci/tests/log-scope.test.sh && bash ci/tests/issue-calls.test.sh && bash ci/tests/executor-scope.test.sh && bash ci/tests/static-checks.test.sh` -- expected: rc=0.
- (loop) Slot B, compile only -- `iris_server_info` (`ocudocket-slot-b`: 2026.1, web 52861), then `iris_doc_load` and `iris_doc_compile` (namespace `SC`) of each new or changed class. Expected: clean.
- (loop) `bash ci/stack.sh up --name s105 --from "$D" > "$TMPDIR/s105.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) On `s105`, one class per call: `OcuDocket.Test.Flow.ApproveTest`, `OcuDocket.Test.Api.DecisionsAreaTest`, `OcuDocket.Test.Flow.PressTest`, `OcuDocket.Test.Flow.ChangesTest`, `OcuDocket.Test.Store.DecisionLogTest`, `OcuDocket.Test.Flow.ExecutorTest`, `OcuDocket.Test.Flow.ShapeTest` -- expected: each run's total equals its `Test` methods, 0 failed.
- (loop) On `s105`, one class per call: `OcuDocket.Test.Tier3.Flow.ApproveFlowTest`, `OcuDocket.Test.Tier3.Flow.DecisionFlowTest`, `OcuDocket.Test.Tier3.Flow.DecisionStopTest` (each may take minutes; wait for it to finish) -- expected: 0 failed; record each class's minutes.
- (loop) `OCD_TIER_STACK=s105 OCD_TIER_URL=<url> OCD_TIER_ROOT="$D" bash ci/tier3/approve.test.sh > "$TMPDIR/approve.log" 2>&1; echo rc=$?` -- expected: rc=0; record the ten `approve_seconds=` values and `concurrent_presses=3`.
- (loop) `bash ci/stack.sh down --name s105` -- expected: gone from `ci/stack.sh ls`.
- (loop) `bash ci/tests/addendum.test.sh && bash ci/tests/package-files.test.sh && bash ci/tests/contract-step-2a.test.sh` -- expected: rc=0.
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: rc=0. It may move to the background; wait for it.
- (once) `bash ci/tier.sh 3 --from "$D" > "$TMPDIR/tier3.log" 2>&1; echo rc=$?` -- expected: rc=0. It may move to the background; wait for it.
- (once) `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done`, then the same for `[n-z]*` -- expected: no RED line.

**Shared surfaces:**
- the approve route's answer (`TestApproveAnswersNotBuilt`);
- `Approve.Run`'s behavior (ApproveTest, DecisionFlowTest (d), DecisionStopTest (b));
- the number of state-version moves per Approve (DecisionFlowTest (d));
- the press record's properties (PressTest, ChangesTest);
- the commands under `Flow/` (a new `Command` subclass, `Refusal`: `ci/steps.py`, `ChangesTest`'s install-time list, which it does not join);
- the `log.*` catalog (a new key: `ci/catalogs.py`, the web's generated strings at build);
- the test kind's catalog and plug-in (ShapeTest, DecisionsAreaTest, ListsRowsTest, DecisionFlowTest (e));
- the tier3 timeout pins (`package-files.test.sh`);
- the addendum's rows (`addendum.test.sh`).

Every test added or changed passes on a fresh environment, in either order.

**Planned mutations (Rule 19)** (apply on `s105` or a copy, observe red, revert, and check that `git status --short` is unchanged):

| Mutation | Red test |
| --- | --- |
| The amount check is skipped | DecisionsAreaTest (amount); ApproveTest (re-check) |
| The press record is written before the open check | DecisionsAreaTest (no record on refusal) |
| The lock is not taken | DecisionsAreaTest (lock held) |
| The failed entry is written inside `TSTART`…`TROLLBACK` | ApproveTest (DW-344) |
| `Check` is skipped before `Apply` | ApproveTest (DW-347: executor calls 0) |
| `RecordSettled` is called after the recompute | ApproveTest (state when recompute ran) |
| The failed path settles instead of failing `action` | ApproveTest; ApproveFlowTest (c) |
| Leave-as-is calls the plan | ApproveTest (leave-as-is) |
| `EndPress` writes no version | PressTest/ChangesTest; ApproveTest |
| `moved` lists every KPI | ApproveTest (moved) |
| The executor's put-back is disabled | ApproveFlowTest (c) |
| `Decisions.Approve` ends the record itself (`Store.Press.End`) and sends no `Refusal` | DecisionsAreaTest (product refusal: one `Refusal` sent) |
| `Refusal.Run` ends a record that already has an outcome | ChangesTest (ended record unchanged) |
| `Pending` does not skip an ended record | ApproveTest (a refused press is not matched); PressTest (Pending) |
| `ResultSentence` has no fallback (always renders `.result`) | ShapeTest (`half`) |
| Leave-as-is logs the answer sentence as its effect | ApproveTest (leave-as-is effect) |

**Measured in the build (2026-12-06, throwaway stack, IRIS 2026.1; E-143):**
- `ci/tier3/approve.test.sh`: 104 s in all; the stage 28 to 48 s; the one Approve with a plan 5.9 s and its body validates against `approveDecision`; `approve_seconds=` 5.94, 5.93, 5.97, 5.99, 6.00, 6.01, 5.97, 5.97, 5.98, 6.01 (10 of 10 within 10 s); `concurrent_presses=3`.
- `ApproveFlowTest` about 3 minutes (139 to 178 s); `DecisionFlowTest` 236 s with its (d) 30 s; `DecisionStopTest` 161 s; `ApproveTest` 12 s.
- `ci/tier.sh 2`: 81 classes, 737 methods, 13 scripts, 813 s, green. `ci/tier.sh 3`: 9 classes, 53 methods, 2 scripts, 1627 s (27 minutes), green. The `ci/tests` sweep: no red line (`ci/tests/signature.test.sh` first went red on the second `restsOn As %DynamicAbstractObject,` that `Press.Open` added to its edit target, and was fixed to name `Run`).
- DW-121: `tier3_approve` is 10 minutes (twice the 4.7 minutes of `ApproveFlowTest` and the script, rounded up); the tier3 timeout is 62 (52 + 10) in `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh`.

**Mutations run (Rule 19; each applied on a stack, observed red, reverted; `git status --short` unchanged afterwards):**
- mutation: the amount check skipped in the area -> red in `DecisionsAreaTest` (another amount; the fingerprint, the refusal and the call counts).
- mutation: the amount check skipped in the command's re-check -> red in `ApproveTest` (a re-check that fails: amount).
- mutation: a press record written before the open check -> red in `DecisionsAreaTest` (no record on a refusal).
- mutation: the lock not taken -> red in `DecisionsAreaTest` (lock held).
- mutation: the failed entry written inside `TSTART` ... `TROLLBACK` -> red in `ApproveTest` (DW-344: the failed entry is kept).
- mutation: `Check` skipped before `Apply` -> red in `ApproveTest` (DW-347: no data call).
- mutation: `RecordSettled` after the recompute -> red in `ApproveTest` (the state when the recompute ran).
- mutation: the failed path settles instead of failing `action` -> red in `ApproveTest`.
- mutation: a leave-as-is calls the plan -> red in `ApproveTest` (leave-as-is).
- mutation: `EndPress` writes no version -> red in `ChangesTest`.
- mutation: `moved` lists every KPI -> red in `ApproveTest` (a leave-as-is moved nothing).
- mutation: the executor's put-back disabled -> red in `ApproveFlowTest` (the `zz-break` case).
- mutation: the job that makes the call ends the record itself and sends no `Refusal` -> red in `DecisionsAreaTest` (one `Refusal` sent).
- mutation: `Refusal.Run` ends a record that has an outcome -> red in `ChangesTest` (an ended record is unchanged).
- mutation: `Pending` does not skip an ended record -> red in `PressTest` (Pending).
- mutation: `ResultSentence` with no fallback -> red in `ShapeTest` (half).
- mutation: a leave-as-is logs the answer sentence as its effect -> red in `ApproveTest` (leave-as-is effect).
- mutation (review pass 1; each applied as a copy loaded into the throwaway stack `s105p` with the change item restarted, observed red, the tree's own class loaded back; the working tree's files were never edited):
- mutation: the channel header dropped (`Press.Channel` reads no header) -> red in `DecisionsAreaTest` (the product-refusal case: the record names the command and the channel `screen`).
- mutation: the not-open check of a settled decision skipped in the area -> red in `DecisionsAreaTest` (a failed and a settled decision: a press record, a `CompleteCall` and a `Refusal` appear).
- mutation: `AwaitAction` removed from `Approve.Run` -> red in `ApproveFlowTest` (a and b: the analysis process's success is not logged).
- mutation: the `left < 1` guard removed from `DecisionsComplete.Run` -> red in `ChangesTest` (the call command with no time left: a refusal was sent and the record ended).
- mutation: the area's leave-as-is exemption removed (`Pressed` checks the amount of every option) -> red in `DecisionsAreaTest` (a leave-as-is with an amount shown: no press record, no call).
- mutation: the option-mismatch check removed from `Approve.Recheck` -> red in `ApproveTest` (the fifth re-check case: a press for cancel, the command carries keep).
- mutation: the lock taken on one shared key (`^OcuDocket.Press("approve", "shared")`, AC 9) -> red in `ci/tier3/approve.test.sh` (rc=1: only 1 of the three simultaneous Approves applied, two answered not-open).

**QA stage (2026-12-06; stack q105, torn down):**
- (QA) `src/OcuDocket/Test/Api/DecisionsAreaTest.cls` `TestTheRemainingSentenceNamesNoneOneOrTheCountOfTheListedOpenDecisionsOnly`: pins the three forms of `Lists.Remaining` (the answer's `remaining`, spec Design Notes (f)); before it only the none form was asserted (ApproveFlowTest). `DecisionsAreaTest` runs 23 methods, all passed.
- mutation: the singular branch of `Lists.Remaining` changed (`If open = 1` to `If open = 2`) -> red in `DecisionsAreaTest` (the singular and the plural assertions), reverted and green again.

**Code review cr-1 (2026-12-06; throwaway stack `cr105` built from the working tree, torn down; slot B compile only):**
- Re-runs on the patched tree, one class per call:
  - `ApproveTest` 17 of 17; `DecisionsAreaTest` 23 of 23; `ChangesTest` 25 of 25.
  - `ApproveFlowTest` 3 of 3 (20, 60 and 60 s); `DecisionFlowTest` 5 of 5, its (d) reading `after 0 polls`.
  - `ci/tier3/approve.test.sh` rc=0: the ten Approves took 5.91 to 6.00 s, and `concurrent_presses=3`.
  - The loop checks, `ci/static-checks.sh` and the `log-scope`, `issue-calls`, `executor-scope`, `static-checks` and `signature` tests: green.
- Measured on slot B:
  - An untimed `Job` leaves `$Test` as it was (0 before, 0 after), and `Job ...::5` sets it to 1.
  - A lock on a 600-character subscript fails with `<SUBSCRIPT>`.
- Measured, then reverted: with `AwaitAction` and a queued reconcile on the failed path, `ApproveFlowTest` (c) never read the issue as `workflow action error` in 30 s. See Review Findings.
- Mutations, each applied in the stack as a loaded copy, observed red, then the tree's class loaded back and compared byte for byte. The working tree was never edited, except for the AC 11 mutation, which was restored from a copy (byte-identical, `git status --short` unchanged):
  - mutation: a record read error other than not-found returned as the status, with no failed path -> red in `ApproveTest` (`TestARecordThatCannotBeReadFailsTheDecisionWithItsEntry`: changed 0, no entry, the candidate still open).
  - mutation: `RecomputeAfter` queues its reconcile only when the recompute succeeded (`If 'queued && $$$ISOK(sc)`) -> red in `ApproveTest` (a reconcile is still queued when the recompute failed).
  - mutation: `MovedOf(after, before)` in `Approve.Run` -> red in `ApproveTest` (`TestTheFiguresThatMovedAreWorkedFromTheReadBeforeAndTheReadAfterTheApply`).
  - mutation: the area's `Lock -` removed -> red in `DecisionsAreaTest` (product refusal: another process takes the lock).
  - mutation: the area's check of the `CompleteCall` outcome removed -> red in `DecisionsAreaTest` (not ready: answered after 45 s, not at once).
  - mutation: the job's `Refusal` sent without `IssueUid` -> red in `DecisionsAreaTest` (the refusal names the record and the decision's issue).
  - mutation: the `MostUid` check removed -> red in `DecisionsAreaTest` (the 600-character uid is not answered 404 `not-found`).
  - mutation (AC 11): a call of `Issues).Complete(` appended to `src/OcuDocket/Flow/Action.cls` -> red in `ci/tests/issue-calls.test.sh` ("only the decisions area calls the call that takes a decision"); restored, green again.
- The mutations ran as one batch per class (three in `ApproveTest`, four in `DecisionsAreaTest`), each red in its own test.
- mutation: not run for `DecisionFlowTest` (d)'s tightened bound (`after [0-2] polls`). `AwaitAction` removed is already red in `ApproveFlowTest` (implement stage). With no wait, the process would poll until the product moves the status, about 5 s after the choice (inference).

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Approve works end to end: the `Decisions` area checks and locks, writes the press record, has the product call made, and answers `PressAnswer` from the record. The Approve command (new base class `Flow.Action`, shared with 10.6's Confirm) re-checks, plans, applies through the executor, writes the entry with its copy, settles or fails the candidate, recomputes, lists the moved figures and fills the press. A product refusal goes through the new `Flow.Refusal` command, so the API process never writes an outcome. DW-344 and DW-347 are addressed.

**Two design changes from the spec, measured, recorded under Design Notes (p) to (u) and E-143, for the lead's ruling (veto window: how the product credential is reached):**
1. The API process cannot read the service credential, so the area sends `Flow.CompleteCall` through the gate and that command starts `Api.DecisionsComplete.Run` in a job, which is the one caller of `Issues.Complete` and sends the `Refusal` on a product error. The alternative is a new production item with install-pin changes.
2. Approve waits (up to 20 s, `Action.AwaitAction`) for its issue to leave the workflow before its recompute, so the queued reconcile no longer closes the issue before the analysis process reads `workflow action triggered` (U-103 condition 3). Each Approve takes about 6 s.

**Files.** Flow: Action, Approve, CompleteCall, Refusal, Press, Changes, Lists, Shape. Store: Press, DecisionLog. Api: Decisions, DecisionsComplete, Area. Text: Decisions, Log. Python: `ocudocket_io/recompute.py` (`plan`) and `python/tests/test_recompute_plan.py`. Tests: ApproveTest, ApproveFlowTest (new), DecisionsAreaTest, PressTest, ChangesTest, ShapeTest, DecisionLogTest, DecisionFlowTest, DecisionStopTest, Capture, CandidateKpiFixture. CI: `ci/tier3/approve.test.sh` (new), `ci.yml` (tier3 timeout 52 to 62), `package-files`, `log-scope`, `issue-calls`, `signature` tests. Addendum row E-143.

**Footprint extensions:** `src/OcuDocket/Api/Area.cls`, `src/OcuDocket/Text/Decisions.cls`, `src/OcuDocket/Text/Log.cls`, `python/ocudocket_io/recompute.py`, `python/tests/test_recompute_plan.py`, `ci/tier3/approve.test.sh`, `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh`, `ci/tests/log-scope.test.sh`, `ci/tests/issue-calls.test.sh`, `ci/tests/signature.test.sh`, the addendum.

**Review.** 39 findings from four layers: 15 patched (listed in the Review Triage Log), 4 deferred (one root cause, medium, unverified: a stale outcome-less press can capture a later Approve), 20 rejected with reasons.

**Follow-up review recommended: true.** Patched this pass: medium 9 (counted at entry verdict), high 0. Unverified risk: the credential-path change (CompleteCall and the completion job) and `AwaitAction` were reviewed once and their tests were patched after the review.

**Verification.** Loop checks green (layers, signature, clock, catalogs, contract, static-checks; python-unit 855 tests; log-scope, issue-calls, executor-scope, static-checks, addendum, package-files, contract-step-2a). Unit classes on throwaway stacks matched their method counts, 0 failed. `ci/tier.sh 2`: 81 classes, 740 methods, 13 scripts, 855 s. `ci/tier.sh 3`: 9 classes, 53 methods, 2 scripts, 1646 s. The `ci/tests` sweep: no RED line. `approve.test.sh`: ten Approves 5.9 to 6.1 s, `concurrent_presses=3`. Slot B used for load and compile only; no stack left up.

**Residual risks.** The deferred stale-press item; each Approve holds the change item about 6 s, so about seven simultaneous presses reach the 45 s deadline (`no-outcome`); local tier 3 is about 27 min against the 62 min timeout.
