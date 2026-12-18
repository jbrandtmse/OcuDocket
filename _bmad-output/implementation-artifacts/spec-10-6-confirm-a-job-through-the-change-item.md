---
title: 'Story 10.6: Confirm a job through the change item'
type: 'feature'
created: '2026-12-07'
status: 'done'
baseline_revision: '91e2d71e8ee986acfd82c9eab1a569741a0cd803'
baseline_commit: '91e2d71e8ee986acfd82c9eab1a569741a0cd803'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-4 L149-160, AD-7 L185-195, AD-10 L242-254, AD-11 L256-267, AD-13 L289-303, AD-19 L390-399, AD-27 L492-506, AD-28 L508-517, Conventions rows L547-549 only)'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-10-5-approve-a-decision-applied-all-or-nothing-and-logged.md (Design Notes and Verification only: the sibling this story extends)'
warnings: [oversized]
deferred: []
---

# Story 10.6: Confirm a job through the change item

<intent-contract>

## Intent

**Problem:** `POST /v1/strip/{uid}/confirm` answers 501 `not-built`. Sam cannot confirm a job on any channel, and no command applies a job's plan. A job also has no way to state its effect before and after, which AD-4 and this story's AC need for the answer and the log entry.

**Approach:** The `Strip` area checks the press (changes stopped, body, listed, open with a plan, amount), writes the press record through the press helper with the job's stated effect, and sends the new `OcuDocket.Flow.Confirm` command straight to `OcuDocket Changes` through the gate. It makes no product call. It answers `PressAnswer` from the record. `Confirm` extends 10.5's `Flow.Action`: it checks again, applies the job's plan through the executor, writes the log entry ("Confirmed: …" with the stated effect), sets the job confirmed, recomputes once, lists the moved figures and fills the press. A job item may now state `effect` lines, as an option does.

## Boundaries & Constraints

**Always:**
- The area refuses in this order, before any press record: `changes-stopped` (409); a body that is not exactly `{amountShown}` (a `^[0-9]+\.[0-9]{2}$` string, or null) is `invalid-request` (400); a uid longer than 50 characters, or an unknown, withdrawn, unlisted or decision uid, is `not-found` (404); a job whose served `confirm` is false (confirmed, failed, or no plan) is `not-open` (409); an `amountShown` that is not the served `amount.value` (null against null) is `not-open`.
- One press per job is in flight at a time. The area holds `Lock +^OcuDocket.Press("confirm", uid):0` from its check to its answer. A held lock is `not-open` with no record, and the lock is released on every path.
- The press record holds who, the channel, the command `OcuDocket.Flow.Confirm`, `RestsOn {uid, amountShown}` and `StatedEffect`, the job's stated effect lines as EffectLine JSON (`[]` when it states none).
- No product call from the API process (U-118), and Confirm never calls `completeissueworkflow` (AD-19). The area sends the command with `Gate.Send` for the time left of `Press.Deadline`. The change item writes every outcome (AD-10).
- The answer comes from the press record only. Applied and failed are 200 `PressAnswer`; refused is the record's code; no outcome by the deadline is 503 `no-outcome`. `remaining` is `""` (the contract's `confirmJob` example). `stateVersion` is the version the command moved to.
- In the command, the order is: log entry, then `RecordConfirmed`, then the one recompute (`Action.RecomputeAfter`, which builds the cubes and queues a reconcile), then KPI figures after, then `Fill`. `Changes.Handle` moves the version and ends the press.
- All or nothing comes from the executor's journal and put-back. No `TSTART`. A failed or not-put-back entry is written after `Execute` returns (DW-344). The entry is checked (`Action.Check`) before the plan is applied (DW-347).
- Rows the job's rule leaves out are never in its plan. The plug-in's plan owns this; tier 3 pins it on the test job's left-out line.
- `DecisionLog.Write` is called only through `Action.Log`. `Confirm` has `Step "2a"`, `InstallOrder 0`, `Action 1` and `KeepsWrites 1`.
- Every word comes from catalogs (AD-15). `Product/Analysis.cls` is not edited (U-103).

**Never:**
- Edit `Flow/Feed.cls`, `Flow/Reconcile.cls` or any contended path (`web/src/**/strip/**`, `web/src/**/decision*/**`, `Api/Feeds*`, `Api/Humidity*`, `demo/**`, `data/**sample*`, `contract/feeds.json`).
- Add a `%ExecDirectNoPriv` or `&sql` read. Call `Issues.Complete` or `completeissueworkflow` outside `Api/Decisions*`. Use the word "undo".
- Add a contract field or change a `contract/` file. Add an Undo.
- Run tier 2, tier 3 or anything destructive on slot B (load and compile only).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Applied | Open, listed test job with a plan, `{amountShown:"19302.50"}` | 200: `outcome` applied; `sentence` `You confirmed "Remove expired stock".`; `effect` as stated; `moved` (KPIs whose value changed); `remaining` `""`; `logEntry`; `stateVersion` moved. The plan's lines are deleted and the left-out line is untouched. Entry `done`: choice "Confirmed: 7 lots", effect "Expired stock: 8 lots → 1 lot.", figures the stated lines, no `decision`. Job `confirmed`. Reconcile queued. No product call. | — |
| Condition still holds | After Applied, the plug-in still returns the job | The record stays `confirmed`, updated in place, in the strip with `confirm` false. A second Confirm is 409 `not-open`, with nothing logged. | — |
| Condition no longer holds | After Applied, the plug-in no longer returns the job | The recompute withdraws it. The reconciler closes its issue, and nothing waits in the product (as `WithdrawTest` asserts). The strip no longer lists it, and a Confirm is 404. | — |
| No plan (DW-307) | Open listed job whose module has no `plan` (`acts` false), with an amount at or above the large amount | Served `list` true, `confirm` false, `asksFirst` false, `agreeLabel` and `progressText` null. A Confirm is 409 `not-open`, with no record. The command refuses `not-open` too. | — |
| Changes stopped | `State.ChangesStopped()` | 409 `changes-stopped`, no record | — |
| Bad body | Not JSON, missing or extra key, bad pattern | 400 `invalid-request`, no record | — |
| Unknown or hostile uid | Unknown, withdrawn, unlisted, a decision's uid, 51 or 300 characters, `zz-test-job__a'b;c%d` | 404 `not-found`, no record, no SQL error | — |
| Not open | Confirmed or failed job | 409 `not-open`, no record, nothing logged | — |
| Amount no longer holds (area) | `amountShown` differs from the served amount | 409 `not-open`, no record | — |
| Press in flight | Another process holds the job's lock | 409 `not-open`, no record | — |
| Re-check fails in the command | Record open but not listed, `acts` false, the plug-in no longer returns it, or its amount is no longer `amountShown` | Refused `not-open`. Nothing applied or logged, and the job stays open (no product issue is spent). The area answers 409. | — |
| Record not open in the command | Confirmed, withdrawn, failed, a decision, or unknown | Refused `not-open` (`not-found` when unknown). Nothing written. | — |
| AD-7 partial: data API failure partway | Executor fails at row k and puts back | Every row as before. Entry `failed` ("Not done") written after `Execute` returned. Job failed `action`: in the strip, failed, `confirm` false, `rows` null, and its rows call is 404. Press failed: 200 `outcome` failed, sentence `items.failed.job-action`, `effect` `[]`, `moved` `[]`. Version moved. Reconcile queued. A second Confirm is 409. | Executor cause to the event log |
| AD-7 partial: not put back | A put-back call fails too | Entry `not-put-back`, changes stopped (by the executor), job failed `action`, press failed. Every later press is 409 `changes-stopped`. | — |
| Entry would be refused (DW-347) | `Action.Check` refuses, or the texts cannot be worked | No data call. The failed path runs, as for Approve. | Event log |
| Recompute or KPI read fails after done | Bridge, cube or KPI gate error | The outcome stays applied, `moved` is `[]` when a read failed, a reconcile is still queued | `$$$LOGERROR` |
| Changes stopped while queued | Stopped after the area's check | Refused `changes-stopped`, nothing written | — |
| AD-7 partial: stopped or repeated install | The instance is not ready | `Changes.Admits` refuses `not-open`. `InstallOrder` 0, so no install sends it. | — |
| F-6: no outcome in time | The command is queued behind a hung command past 45 s | 503 `no-outcome`. The record ends later, and the log shows whether it applied. | — |

</intent-contract>

## Code Map

- `src/OcuDocket/Api/Strip.cls` -- `Confirm(uid)` L36 is a `NotBuilt()` stub. The route L17 is already listed. Class doc L1-4. `Rows` L28 is the read pattern.
- `src/OcuDocket/Api/Decisions.cls` -- the sibling area. `Approve` L64-82 (stopped, `Body`, `ReadPress`, `MostUid`, lock, `Pressed` in Try/Catch, unlock). `ReadPress` L90 (amount pattern). `Pressed` L104-133 (`Press.Open` L118). `AnswerOf` L137-153, `RemainingOf` L157 and `ArrayOf` L170 build `PressAnswer`. `MostUid` L86.
- `src/OcuDocket/Api/Area.cls` -- `Context()` L30, `Reply` L42, `Body` L51, `NotBuilt` L101.
- `src/OcuDocket/Flow/Press.cls` -- `Open` L35 (stopped check, `Begin`, `FindFullName`, sets `command.PressId`), `Answer` L70, `TimeLeft` L83, `Deadline` 45. `Run` L20 is Open, then `Gate.Send`, then `Answer`, but it answers a failed press as `internal`. The area needs the `PressAnswer` for a failed one.
- `src/OcuDocket/Flow/Gate.cls` -- `Send(command, .outcome, timeout)` L13 is synchronous with the timeout.
- `src/OcuDocket/Flow/Action.cls` -- the base to extend:
  - `PressOf(uid, .press)` L37 (Pending only);
  - `Figures` L49 and `MovedOf` L71;
  - `Check` L84, `Execute` L91 and `Log` L98;
  - `EntryOf` L110: it always sets `"decision": uid`, and a job entry must have none, or `DecisionLog.CopyOf` L152 would build a copy;
  - `StatedLines` L120, `RecomputeAfter` L155, `QueueReconcile` L180 and `Fill` L188;
  - `AwaitAction` L138 is Approve-only (a job's issue has no workflow task).
- `src/OcuDocket/Flow/Approve.cls` -- the sibling command. `Run` L45-101, `Read` L105 (`DataApi.Get`), `Recheck` L113 (bridge `ocudocket_io.recompute:plan` L130-140), `Failed` L145-156 (failed entry, `RecordFailed` action, `Fill` with `items.failed.decision-action`), and the private `IsDecision` L159. 10.5 Design Notes (c), (d), (j), (k), (r) and (s) apply.
- `src/OcuDocket/Flow/Changes.cls` -- `Handle` L34 (refused/failed/KeepsWrites, version), `EndPress` L88 (ends `request.PressId`, counts, `RecordActionApplied` for `Action 1`), `Admits` L27.
- `src/OcuDocket/Store/Press.cls` -- `Fill` L86, `Version` L95, `Pending` L106. `RestsOn` doc L19 already names `{uid, amountShown}`.
- `src/OcuDocket/Store/DecisionLog.cls` -- `Write` doc L73-89: `decision` is optional; a done entry with a decision gets a copy (`CopyOf` L152). `Entries` serves `decision` null when it is empty (L207).
- `src/OcuDocket/Flow/Lists.cls` -- `Strip` L148, `Rows(uid, "jobs", …)` L209 (states open and confirmed have rows), and `Find` L268 (private). There is no one-job reader yet.
- `src/OcuDocket/Flow/Shape.cls`:
  - `JobOf` L532-588: `confirm` = open and `acts` L540; `asksFirst` L572 ignores `acts`, which is the DW-307 defect;
  - `OptionsOf` L627-664 renders an option's effect lines L640-647 (`Say`, `FigureOf`); this is the code to share;
  - `ResultSentence` L358 is the pattern for a job's texts, and `ItemOf` L302;
  - keys doc L47-60 (job keys L58-59).
- `src/OcuDocket/Flow/CandidateWriter.cls` -- `RecordSettled` L259 and `RecordFailed` L252, through `WriteOpen` L266. Add `RecordConfirmed` the same way. The class doc L1-8 names the writers.
- `python/ocudocket/items.py`:
  - module doc L1-40 (the job keys L22-23);
  - `JOB_KEYS` L66;
  - an option's effect check L311-325;
  - `_build` job branch L405-419 (`check.mapping` required keys L407).
- `python/ocudocket_io/recompute.py` `plan` L71 already serves a job: `option` None, and `amount` is the job's stored amount. Push JSON null for the option from ObjectScript (`args.%Push("", "null")`).
- `src/OcuDocket/Text/Items.cls` (`items.failed.job-action`), `Text/Log.cls` (no effect-line key; `Formatter.Change` L95 makes "a → b"), and `Text/Strip.cls` (screen words only; do not put the served sentence there).
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls`:
  - `JobCatalogSource` L119-141 and `JobItem` L299-338 (no effect);
  - `JobPlugin` L385-404, whose plan deletes `zz-test-lot-1` and `-2`, rows that nothing creates;
  - `MakeRows` L409 and `DropRows` L423, and `Plant`/`PlantDecision` L533-545.
- Tests that pin the old behavior or shared surfaces:
  - `Test/Api/StripAreaTest.cls` L116-122 `TestConfirmAnswersNotBuilt`, and L63-73 (job order and confirm flags);
  - `Test/Flow/ShapeTest.cls` job cases (L238 `JobUid`, L682);
  - `Test/Tier3/Flow/DecisionFlowTest.cls` L194, L316 and L409 (the detected uids `zz-test-job__all,zz-test-decision__all`);
  - the python item tests (job detail text).
- Patterns:
  - `Test/Flow/ApproveTest.cls` (`CommandSource` subclass with `Executor` = `ExecutorFixture`; `Figures`/`Recompute` overrides L41-60; `Press`, `AssertRefused`);
  - `Test/Tier3/Flow/ApproveFlowTest.cls` (Guard, Plant + change-item restart, Raise, Stage/Unstage, hooks);
  - `Test/Tier3/Flow/WithdrawTest.cls` (an issue closed with nothing waiting);
  - `ci/tier3/approve.test.sh` (HTTP as `sam`, contract validation, staging);
  - `Test/Api/Capture.cls` `Dispatch` (body and channel).
- `ci/tests/issue-calls.test.sh` (only `Api/Decisions*` calls `Issues.Complete`), `ci/tests/log-scope.test.sh`, `ci/tests/executor-scope.test.sh`, `ci/steps.py` (every Command subclass declares `Step`), and `python/tests/test_lots_source.py` (unchanged: no new read; `WriteOpen`'s read is in place).
- `.github/workflows/ci.yml` L92-111 (tier3 `timeout-minutes: 62`, the comment lists the terms), with its pins in `ci/tests/package-files.test.sh`.

## Tasks & Acceptance

**Execution:**
- `python/ocudocket/items.py` -- a job item may hold `effect` `[{key, before: V, after: V}]`, checked exactly as an option's effect lines (extract one checker that both use, Rule 2). It is stored in `detail` with the default `[]` written out. Update the module doc (the jobs keys) and `JOB_KEYS`. Tests: in `python/tests/test_items.py`, a valid job effect, a key of another kind, a text value refused, and the default `[]`. Update every test that pins a job's detail text.
- `src/OcuDocket/Flow/Shape.cls`:
  - extract the effect-line rendering of `OptionsOf` into a private `EffectLinesOf(kind, lines, params)` (Rule 2);
  - add the public `JobEffect(row) As %DynamicArray`: the stated effect of a job row as EffectLine, with the job's params, `[]` when none;
  - add the public `JobTexts(uid, context, Output sentence, Output choice, Output title) As %Status`, read as `ResultSentence` reads (not-found for a uid that is not a job, internal otherwise):
    - sentence: `<kind>.job.result` when `Renderer.Has` finds it, else `items.confirmed` with `{title}`;
    - choice: `<kind>.job.confirmed` with the job's params;
  - in `JobOf`, `asksFirst` is false when `acts` is false (DW-307);
  - document the keys `.job.confirmed` (required for a job with a plan) and `.job.result` (optional) in the keys doc, and update the class doc.
- `src/OcuDocket/Text/Items.cls` -- `items.confirmed`: `You confirmed "{title}".` (contract `confirmJob` example; UX EXPERIENCE "Done" row).
- `src/OcuDocket/Text/Log.cls` -- `log.effect.line`: `{name}: {change}.` (`{change}` is `Formatter.Change(before.text, after.text)`; the contract's `log-0005` example). Update the class doc.
- `src/OcuDocket/Flow/Lists.cls` -- add the public `Job(uid, context, Output item, Output effect) As %Status`, built from `Find(uid, "jobs")` and `Shape.ItemOf`:
  - not-found for a uid that is unknown, unlisted, withdrawn or a decision's;
  - internal on a throw;
  - `effect` is `Shape.JobEffect(entry.row)`.
  - No new SQL.
- `src/OcuDocket/Flow/CandidateWriter.cls` -- `RecordConfirmed(objectName, uid, .written)`, through `WriteOpen` with `{"state":"confirmed"}`. Update the class doc.
- `src/OcuDocket/Flow/Action.cls`:
  - `PressOf` works on the command's own `PressId` when it is set (a command the press helper sent, as Confirm is), else `Pending` as now;
  - `EntryOf` writes no `decision` key when `uid` is empty;
  - move Approve's failed path here as `Failed(context, press, at, result, uid, title, choice, reason, failureKey, Output changed)`. Approve passes `items.failed.decision-action` and Confirm `items.failed.job-action`. Its error text names `$ClassName()`;
  - update the class doc. Approve's behavior is unchanged: `ApproveTest` stays green.
- `src/OcuDocket/Flow/Confirm.cls` (new, `Extends OcuDocket.Flow.Action`, `Step "2a"`, property `CandidateUid` `%String(MAXLEN = 50)`) -- `Run`:
  1. `PressOf`; then `changes-stopped`.
  2. Read the record (`DataApi.Get`): `not-found` when unknown, the failed path on any other read error, `not-open` when it is not open, not a job (`group` jobs) or has no plan (`acts` false).
  3. Read the KPI figures before.
  4. Re-check: `Lists.Job` (listed, `confirm` true), and the bridge `recompute:plan` with a null option (a job case added to `python/tests/test_recompute_plan.py`) (found, and `amount` equals `RestsOn.amountShown`, null as `""`). A miss is refused `not-open`, with nothing written.
  5. Work the texts (`Shape.JobTexts`), the effect text (each stated line as `log.effect.line`, joined by a space; the answer sentence when there is none) and the entry (`EntryOf` with no decision, figures `StatedLines(press)`, `record` from the plan's `logRecord`). Run `Check`. A text error or a refused entry takes the failed path.
  6. `Execute(plan, at, …)`: `refused` returns its status; `failed` or `not-put-back` takes the failed path, then `QueueReconcile`.
  7. Done: `Log`, `RecordConfirmed` (an error is logged), `RecomputeAfter`, the KPI figures after, `MovedOf`, `Fill(press, logId, sentence, moved)`, changed 1, OK.

  One `Clock.Now()` goes to `Execute` and the entry. The class doc states the order and that no product call is made (AD-19).
- `src/OcuDocket/Api/Area.cls` -- move `AnswerOf` and `ArrayOf` here as `PressAnswer(press, remaining)` (Rule 2), and `MostUid` (50). Add `AmountShownOf(body, Output amount)`: the shared check of `amountShown`, a pattern string or null. `Api.Decisions` calls these; its behavior is unchanged.
- `src/OcuDocket/Api/Strip.cls` -- `Confirm(uid)`:
  1. Refuse `changes-stopped`.
  2. `Body`: exactly one key, `amountShown`.
  3. `MostUid`.
  4. Take the lock.
  5. In a Try: `Lists.Job`, then `'item.confirm` is `not-open`, then an amount that differs is `not-open`.
  6. `Press.Open(command, {uid, amountShown}, effect.%ToJSON())`.
  7. `Gate.Send(command, .outcome, TimeLeft)` when at least 1 s is left.
  8. Reopen the record. Applied or failed is `Reply(PressAnswer(press, ""))`; anything else is `Press.Answer(press)`.
  9. Unlock on every path.

  Update the class doc.
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls`:
  - `JobItem`: an `effect` line `zz-test-job.effect.lots`, before `{count 8, unit zz-test-job.lot}`, after `{count 1}`;
  - `JobCatalogSource`: `zz-test-job.effect.lots` "Expired stock" and `zz-test-job.job.confirmed` "Confirmed: {lots}", and no `.job.result`, so the fallback sentence is pinned;
  - `JobPlugin` takes `@SUBJECTS@` as `DecisionPlugin` does:
    - `all` is always returned;
    - a subject starting `zz-gone` is returned only while its line `<subject>-lot-1` is in `SC_Data.PurchaseOrderLine`;
    - the plan deletes `<subject>-lot-1` and `-lot-2` and never `-lot-left`;
    - for a `zz-break` subject, the second row sets `quantity` to `"not-a-number"`, which the data API refuses;
  - add `PlantJob(subjects)` and `MakeJobRows(subjects)` and `DropJobRows`: lines on `zz-test-po-1` (create it if absent), mirroring `PlantDecision`, `MakeRows` and `DropRows`.
- `src/OcuDocket/Test/Flow/ConfirmTest.cls` (new, tier 2; follows `ApproveTest`; shared helpers are called on `ApproveTest`, not copied) -- covers these matrix rows:
  - applied: the rows, the entry (choice, effect text, figures, no decision, `record`), confirmed before the recompute, the version, and the press `Sentence`/`Moved`/`StateVersion`;
  - a re-check miss, with each cause refused and nothing written;
  - not open, and no plan;
  - a failure partway (ExecutorFixture), with the failed entry kept after `Execute`;
  - not put back;
  - an entry that would be refused;
  - a recompute error keeps applied;
  - changes stopped;
  - a `PressId` that names no record fails, with nothing written.
- `src/OcuDocket/Test/Api/StripAreaTest.cls` -- replace `TestConfirmAnswersNotBuilt` with the area rows (body, not-found incl. hostile, long and decision uids, not-open for confirmed, failed, no plan and amount, lock held by a worker job, changes-stopped). Each asserts the press count is unchanged and no command is sent. Add a DW-307 assertion: the no-plan job with a large amount serves `asksFirst` false.
- `src/OcuDocket/Test/Flow/ShapeTest.cls` --
  - `JobEffect` renders the stated line, and is `[]` with none;
  - `JobTexts`: the fallback sentence, and `.job.result` when a test catalog holds it; the choice "Confirmed: 7 lots"; not-found for a decision;
  - DW-307 in `JobOf`.
- `src/OcuDocket/Test/Api/DecisionsAreaTest.cls`, `Test/Flow/ApproveTest.cls` -- stay green after the `Area`/`Action` moves. Change no assertion.
- `src/OcuDocket/Test/Tier3/Flow/ConfirmFlowTest.cls` (new, tier 3, in-process through `Capture.Dispatch`; follows `ApproveFlowTest`, hermetic hooks) --
  - (a) applied on `all`: lines deleted, `-lot-left` unchanged, the answer as the matrix says, entry on channel `screen`, `confirmed`, still in the strip with `confirm` false after the reconcile, its issue still open, no task on it, and a second Confirm 409 with no new entry (AC 1-3);
  - (b) `zz-gone1`: withdrawn, its issue closed and nothing waiting, within `ClosedWithin` (AC 4);
  - (c) `zz-break1`: no row changed, entry "Not done", failed `action`, in the strip failed with `confirm` false and `rows` null, its rows call 404, and a second Confirm 409 (AC 6).
  - Add `Stage`/`Unstage` for the script.
- `ci/tier3/confirm.test.sh` (new) -- over HTTP as `sam` with `X-OcuDocket-Channel: screen`:
  - one Confirm whose 200 body validates against `contract/strip.json` `confirmJob`;
  - the entry's channel is `screen`;
  - a second Confirm is 409 `not-open`;
  - prints `confirm_seconds=`.
- `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh` -- add a `tier3_confirm` term (twice the measured minutes of `ConfirmFlowTest` and the script, rounded up) to the tier3 timeout and its pins. Record both numbers under Verification (DW-121).

**Review patches (pass 1; apply each with the smallest change, add to the existing test classes, and record a Rule 19 `mutation:` line for each under `## Verification`):**
- `src/OcuDocket/Flow/Action.cls` `PressOf`: when the command carries a `PressId`, refuse `not-open` (through `..Refuse`) when the record's `Outcome` is not empty, so a replayed command never reworks an ended press. `ConfirmTest`: a press record with an `Outcome` set is refused `not-open` with nothing written. (Approve's `Pending` path is unchanged.)
- `src/OcuDocket/Flow/Confirm.cls` class doc: say "it makes no call of the product's workflow (the call that takes a decision); it reads the record through the data API" instead of "makes no product call".
- `ci/tests/package-files.test.sh`: the mutant label "tier3 back at 29 minutes, under the rule's 32 + 6 + 14 + 10" names the rule as it stands now (add the + 8 term, total 70).
- `StripAreaTest` (tier 2): (1) lock release: after a `not-open` refusal that happens inside the lock (a confirmed job, or an amount that differs) and after an applied or failed answer where the test can reach one, a worker `Job` takes `^OcuDocket.Press("confirm", uid)` with timeout 0 and must get it (follow `DecisionsAreaTest`'s Approve test that does this, since one process can take its own lock again). (2) the area's fall-through answers, as `DecisionsAreaTest` does for Approve (`TestApproveWhenTheProductRefusesTheCall...` and `TestApproveAnswersAtOnceWhenTheChangeItemDoesNotRunTheCallCommand`): a Confirm whose command the change item refuses after the area's check (for example the plug-in's amount changed or changes stopped between the check and the command) answers 409 with the record's code, and a Confirm while the change item does not run the command (the ready-marker hold the Approve test uses; this also covers the "instance not ready" matrix row) answers 503 `no-outcome` with the rows untouched. Each also asserts positively that the command was sent (`SentSince(base, "OcuDocket.Flow.Confirm") >= 1`) where it is sent.
- `ConfirmTest` (tier 2): (1) KPI read order: record the read count in the `Recompute` override and in the executor fixture, and assert the first (before) read is done before `Execute` (count 1 when the executor runs) and the second (after) read after the recompute (count 1 when the recompute ran, 2 after); assert `moved` equals the expected figures, not only that it parses as an array. (2) the texts cannot be worked: a kind whose catalog lacks `<kind>.job.confirmed` takes the failed path (outcome failed, executor calls 0, the job failed with cause `action`, `items.failed.job-action`); `ShapeTest`: `JobTexts` for such a kind is `internal` and its three outputs are empty. (3) a null amount is accepted: an open job with a plan whose amount is null and `amountShown` null (null against null) is applied (add a subject of the fixture job whose item has a null `amount`, e.g. a subject starting `zz-noamount`, in `CandidateKpiFixture`, and in `StripAreaTest` a Confirm of it with `amountShown` null is sent and answered).
- `ConfirmFlowTest` (a): after the reconcile, assert the confirmed job's issue is still not closed over a window (poll `WaitIssue(issueUid, "closed", 10)` and assert it is not `closed`), not at one instant.
- Rule 19 mutation lines still missing (each: apply, observe red, revert, `cmp` equal, record the line): AC 3 (the job stays in the strip confirmed and a second Confirm is refused): `RecordConfirmed` skipped -> red in `ConfirmFlowTest` (a); AC 4 (withdrawn): the job plug-in keeps returning a `zz-gone` subject after its line is gone -> red in `ConfirmFlowTest` (b); AC 5: the command's `HasPlan` always true -> red in `ConfirmTest` (no plan); AC 6: the not-put-back result treated as `failed` (the executor's changes-stopped is not reached) -> red in `ConfirmTest` (not put back); the new lock-release, KPI-order, texts, null-amount and `PressOf` tests each get one line.

**Acceptance Criteria:**
- Given an open, listed job and a Confirm naming its uid and amount, when the `Strip` area receives it, then it refuses a job that is not open (confirmed, failed or gone) or whose amount no longer holds with the one refusal code (`not-open`; `not-found` for a uid not served), `changes-stopped` while stopped, and `invalid-request` for a bad body, all with no press record; otherwise it writes the press record and sends `Confirm` to `OcuDocket Changes`, and nothing calls `completeissueworkflow` (StripAreaTest; ConfirmFlowTest a; `ci/tests/issue-calls.test.sh`).
- Given the Confirm command, when it runs, then it applies the plan to the job's whole list through the executor, leaves the left-out row untouched, writes the entry ("Confirmed: 7 lots", the stated effect before and after), sets the job confirmed before the recompute, builds the cubes, lists the moved KPI figures and moves the version, and the answer carries the outcome, the sentence and the moved figures (ConfirmTest; ConfirmFlowTest a). Integration AC: Epic 11's screen (`confirm-press.ts`) reads the real HTTP answer, which validates against `confirmJob` `PressAnswer` (confirm.test.sh).
- Given a confirmed job whose condition still holds, when the recompute returns it, then it stays in the strip, updated in place, confirmed, with no Confirm, and a second Confirm is refused (ConfirmFlowTest a).
- Given a confirmed job whose condition no longer holds, when the recompute does not return it, then it is withdrawn and the reconciler closes its issue with nothing left waiting in the product (ConfirmFlowTest b).
- Given a job with no `plan`, when a Confirm names it, then it is refused `not-open`, and the strip serves it with no Confirm and `asksFirst` false (DW-307: StripAreaTest; ShapeTest; ConfirmTest).
- Given a forced failure partway, when the test job is confirmed, then no part remains, the entry says "Not done", the job stays in the strip as failed, cannot be confirmed again and does not open its rows (ConfirmFlowTest c; ConfirmTest for DW-344 and not-put-back).
- Given a job item with `effect` lines, when it is stored and served, then the lines are checked as an option's are, stored in `detail`, and become the press's stated effect (python item tests; ShapeTest; ConfirmTest).
- Given this story's code, when the static and scope checks run, then they pass with no new SQL read (`ci/static-checks.sh`, log-scope, issue-calls, executor-scope, layers, steps, test_lots_source).

### Review Findings

Code review 2026-12-07 (stage cr, full-opus tier; layers blind-hunter, edge-case-hunter, verification-gap and acceptance-auditor, plus the reviewer's own pass on `Flow/Action.PressOf` and Approve's path). Severity, fix-risk and footprint are given for each.

- [x] [Review][Patch] (med; fix-risk low; in-story) The not-ready refusal of a Confirm has no test that can fail: `StripAreaTest`'s not-ready case is refused by the command's own re-check with the same code (no plug-in returns its job), so a Confirm made install-time (`InstallOrder` 1) or admitted by `Changes.Admits` while not ready stays green. Fix: a `ConfirmTest` case with the job's plug-in planted and the ready marker held away [src/OcuDocket/Test/Api/StripAreaTest.cls:352]
- [x] [Review][Patch] (med; fix-risk low; in-story) The answer's `moved` figures are never checked for content: `ConfirmFlowTest` (a) asserts only that `moved` starts with `[`, which `Area.PressAnswer` always gives, and nothing pins that the record's figures reach the answer (AC 2) [src/OcuDocket/Api/Area.cls:91; src/OcuDocket/Test/Tier3/Flow/ConfirmFlowTest.cls:340]
- [x] [Review][Patch] (med; fix-risk low; in-story) `StripAreaTest` leaves the Confirm press records of its three presses that reach the change item, and `ConfirmFlowTest.Unstage` those of `confirm.test.sh` (Rule 19: a test removes the state it makes; `DecisionsAreaTest` removes its Approve records) [src/OcuDocket/Test/Api/StripAreaTest.cls:11; src/OcuDocket/Test/Tier3/Flow/ConfirmFlowTest.cls:300]
- [x] [Review][Patch] (low; fix-risk low; in-story) `ConfirmTest`'s decision-uid and unknown-uid cases assert only the outcome, not that nothing was logged and the version did not move [src/OcuDocket/Test/Flow/ConfirmTest.cls:352-362]
- [x] [Review][Patch] (low; fix-risk low; in-epic) The key list a kind author reads omits `<kind>.job.confirmed` and `<kind>.job.result` (`Ops.CandidateKpiDeclaration` class doc), and `items.fields`' docstring omits `effect` [src/OcuDocket/Ops/CandidateKpiDeclaration.cls:12; python/ocudocket/items.py:432]
- [x] [Review][Patch] (low; fix-risk low; in-story) `ConfirmFlowTest` (a) polls the confirmed job's issue for 10 s, a third of the 30 s the class allows a close to show (`ClosedWithin`) [src/OcuDocket/Test/Tier3/Flow/ConfirmFlowTest.cls:34]
- [x] [Review][Patch] (low; fix-risk low; in-story) `confirm.test.sh` reads the issue right after the press, before the queued reconcile has run, yet its header and PASS line claim the issue stays open [ci/tier3/confirm.test.sh:9]
- [x] [Review][Patch] (low; fix-risk low; in-story) `Strip.Pressed` repeats `Press.Run` (Open, time left, send, reopen) on the weak reason that Run answers a failed press as internal; Run hands back the reopened record (Rule 2) [src/OcuDocket/Api/Strip.cls:79-86]
- [x] [Review][Patch] (low; fix-risk low; in-story) The failed-path and re-check reasons put `GetErrorText` (with its `ERROR #n:` prefix) inside the text that `Action.Failed` wraps in `$$$ERROR`, so the event log shows the prefix twice (pre-write checklist) [src/OcuDocket/Flow/Confirm.cls:51,66,137,144; src/OcuDocket/Flow/Approve.cls:57,72,118,129]
- [x] [Review][Patch] (low; fix-risk low; in-story) `Action.RecomputeAfter` and `QueueReconcile` log "after a decision" for a job's Confirm too [src/OcuDocket/Flow/Action.cls:184,203]
- [x] [Review][Patch] (low; fix-risk low; in-story) Rule 19 `mutation:` lines missing for AC 8's "no new SQL read" (`test_lots_source`) and AC 2's Integration AC (`confirm.test.sh` against `confirmJob`) [## Verification]
- [x] [Review][Defer] (low; fix-risk high; in-epic) A Confirm's press record that never reaches the change item stays without an outcome for good: in F-6 the full-name lookup is queued behind the hung command and uses up the deadline, so the Confirm is never sent (also with under 1 s left, or a failed send); the matrix row's "the record ends later" holds only when the command was queued [src/OcuDocket/Api/Strip.cls:81-84; src/OcuDocket/Flow/Press.cls:35] — deferred: pre-existing press-helper shape (Story 10.5); same root cause as DW-412 (occurrence appended). The answer, 503 `no-outcome`, is right and nothing is applied; with its `PressId` the record is never bound by a later press.

Rejected (each with its reason):
- (acceptance-auditor + blind-hunter) `PressOf` does not check that the record of a `PressId` is the command's class and uid - low, wontfix-theoretical: only `Press.Open` sets `PressId`, on the very command whose class it writes; real only if another sender sets it.
- (verification-gap) `ConfirmTest` compares `StatedEffect` with its own `Press()` helper - low, already dispositioned in pass 1: the area's stated effect is pinned in `StripAreaTest` with a mutation line.
- (verification-gap) mutation lines for the clauses of AC 1 (`Lists.Job` not-found) and AC 6 (rows 404) - Rule 19 asks one demonstrated mutation per AC, and both have several.
- (blind-hunter) a data API read that fails for a reason other than not-found fails the job though nothing was spent, and its entry's title and choice are the uid - spec-bound (by-design): the Tasks (step 2) and Design Notes (m) name "a record that cannot be read" as the failed path, as for Approve; no AD contradicts it.
- (blind-hunter) the job fixture's lines share `zz-test-po-1` with the decision fixture - spec-bound (the fixture task names the order) and theoretical: no test class makes both the decision's and the job's rows.
- (blind-hunter + edge-case-hunter) nothing checks that a job kind's catalog holds `.job.confirmed` and its effect keys and units (a missing one fails the job at its first Confirm, or answers 500) - low, wontfix-accepted: a kind story's own Confirm test meets it first, and `.job.agree` and `.job.progress` have no load check either; reopen_if a job kind ships whose first Confirm fails for a missing catalog key.
- (blind-hunter + edge-case-hunter) a job with a negative amount is served with Confirm but every press is 400 - low, wontfix-theoretical: no module returns a negative amount, and the fix would change the item interface or the contract, which this story may not edit; real if a job or option module returns one.
- (edge-case-hunter) a job stating effect lines longer than `StatedEffect`'s 1024 characters answers 500 - wontfix-theoretical, Story 10.5 Design Notes (i): seven or more lines reach it; real if a kind states that many.
- (edge-case-hunter) a plug-in amount in a non-canonical form ("007.50") is compared raw by the command and formatted by the area - wontfix-theoretical: plug-ins write money through `items.money`; real if a module returns such a string.
- (edge-case-hunter) a replayed Confirm that `Changes.Admits` refuses, or whose context cannot load, never reaches the `PressOf` guard, and `EndPress` overwrites the ended record - low, wontfix-theoretical: it needs a portal resend of a message whose press has ended, while the instance is not ready; the guard would belong in `Store.Press.End`, which this story does not edit.
- (edge-case-hunter) `ConfirmFlowTest` reads `answer.data` without checking it is there, so a non-200 answer stops the test with an INVALID OREF instead of its label - low: the test still goes red at that line, `ApproveFlowTest` has the same shape, and the fix adds guards.
- (reviewer, Rule 2) `Strip.Confirm`'s lock, Try/Catch and unlock skeleton repeats `Decisions.Approve`'s - low, wontfix-accepted: the spec's Rule 2 notes chose to follow the sibling after moving the shared parts to `Area`; unifying the rest needs an indirect call through both areas; reopen_if a third press area copies the skeleton.

## Spec Change Log

- 2026-12-07 (implement): the fallback sentence key is `items.confirmed.job`, not `items.confirmed` (`ci/catalogs.py` requires `<prefix>.<thing>.<part>`); the spine's two Conventions rows still say `items.confirmed`: for the lead to amend (Rule 20). See Design Notes (j) to (p).

## Review Triage Log

### 2026-12-07 - Review pass
- verdicts: 33 findings - high 0, medium 7, low 26, false 0, maybe-false 0; 20 rejected with a reason (see rows)
- findings:
  - `[medium]` `[patch]` (blind) `Action.PressOf` trusts a command's `PressId` without checking the record is open - a replayed command reworks an ended press; same root as the edge finding on a record that already has an outcome (two rows, one fix) - fixed: refused `not-open` when `Outcome` is set, `PressId` cleared on that path; `ConfirmTest` pins it.
  - `[low]` `[reject]` (blind) spec states the fallback key two ways and `Auto Run Result` was stale - the Design Notes (j) and Spec Change Log record `items.confirmed.job`; the fix would edit the spec's older text, and the spine rows are the lead's (Rule 20), reported in the return; the result section is written at finalize.
  - `[low]` `[reject]` (blind) `items.py` stores `effect: []` for every job - the spec's Approach and Tasks require the default written out; an effect key missing from a catalog is the same behavior as an option's.
  - `[medium]` `[patch]` (blind) the null-amount Confirm has no applied test - fixture subject `zz-noamount`, `ConfirmTest` and `StripAreaTest` applied tests added.
  - `[low]` `[reject]` (blind) the multi-line effect join is untested - the join is one `Set`; no kind states two lines yet (Story 14.1 is the first user).
  - `[low]` `[patch]` (blind) stale mutant label in `ci/tests/package-files.test.sh` - label now names 32 + 6 + 14 + 10 + 8 = 70 (also the edge finding of the same label, second row).
  - `[low]` `[reject]` (blind) `confirm.test.sh` and `ConfirmFlowTest` hard-code the fixture amount and choice - they run only against that fixture and the spec's fixture task names the values.
  - `[low]` `[reject]` (blind) `HoldLock` leaks the lock for up to a minute if a test aborts - a worker job holds it for the test's own window only; a failing test then clears with the job.
  - `[low]` `[reject]` (blind) two fixture doc lines run long - style only.
  - `[low]` `[reject]` (edge) `answer.plan` missing when found is 1 - `HasPlan` requires `acts`, so the plug-in always has a plan for a job that reaches `Recheck`; a throw ends the press through `Changes.Handle`.
  - `[low]` `[reject]` (edge) unparseable `RestsOn` in the command - the area wrote it from a validated body.
  - `[low]` `[reject]` (edge) `RecordConfirmed` error or `written` 0 after the apply - the error is logged; one press per job and the confirmed state written before the recompute leave `written` 0 unreachable.
  - `[low]` `[reject]` (edge) `EffectText` on a malformed stated line - the lines come from `Shape.JobEffect`, which renders them whole.
  - `[low]` `[reject]` (edge) less than 1 s left or a failed send leaves a pending record - the same shape as Approve; the answer is `no-outcome` and nothing is applied.
  - `[low]` `[reject]` (edge) a trailing newline in `amountShown` passes the pattern - the pattern is `AmountShownOf`'s, moved from Approve unchanged; the result is 409 `not-open`, no harm.
  - `[low]` `[patch]` (edge) the stale label (second row of the package-files finding) - fixed with the first.
  - `[low]` `[reject]` (edge) the "one press in flight" claim after a `no-outcome` retry - as the spec says; the command refuses later when the job no longer holds.
  - `[low]` `[patch]` (edge) the class doc says "no product call" though the command reads the record through the data API - doc now says no call of the product's workflow.
  - `[medium]` `[patch]` (verification-gap) lock release is verified by no test - a worker job takes the lock after a refusal and after an applied or failed answer (`StripAreaTest`, `ConfirmFlowTest` a and c).
  - `[medium]` `[patch]` (verification-gap) the area's fall-through answers (command refused, no outcome) have no test - `StripAreaTest` tests added; the not-ready case answers 409 `not-open` at once, not 503 (see Auto Run Result).
  - `[medium]` `[patch]` (verification-gap) the KPI read order is not pinned and `moved` was only checked as an array - read counts recorded in the command subclass; `moved` asserted equal.
  - `[medium]` `[patch]` (verification-gap) null amount (second row of the null-amount finding) - fixed with the first.
  - `[medium]` `[patch]` (verification-gap) the "texts cannot be worked" failed path is untested - `ConfirmTest` and `ShapeTest` cases added.
  - `[low]` `[patch]` (verification-gap) the not-closed check ran at one instant - `ConfirmFlowTest` (a) polls over 10 s.
  - `[low]` `[reject]` (verification-gap) weak assertions: `StatedEffect` compared with its own writer in `ConfirmTest` - tier 3 (a) asserts the effect through the area.
  - `[low]` `[patch]` (verification-gap) no positive control that the command is sent - asserted in the new area tests.
  - `[low]` `[patch]` (verification-gap) mutation lines missing for AC 3, AC 4, AC 5, AC 6 (not put back) and the new tests - lines added under Verification.
  - `[low]` `[reject]` (verification-gap, other) `Pressed` passes an empty `press` to `Press.Answer` - the Try answers `internal`, as Approve's does.
  - `[low]` `[reject]` (verification-gap, other) `Auto Run Result` says ready-for-dev - written at finalize.
  - `[low]` `[reject]` (intent-alignment) the route's untested rows (F-6, install, not-put-back at the area) - covered by the area tests above (the not-ready row), and `ConfirmTest` for not-put-back; F-6 hangs a command for 45 s and is `PressTest`'s.
  - `[low]` `[reject]` (intent-alignment) the lock is taken before the lookup, so a held lock on an unknown uid is `not-open` - consistent with the stated order (the lock covers the check).
  - `[low]` `[reject]` (intent-alignment) the entry's effect text is the sentence when no lines are stated - the spec's Tasks say so.
  - `[low]` `[reject]` (intent-alignment) the diff also moves Approve's `Failed`, `Read` and `Decisions` helpers - named in the spec's Rule 2 notes and Design Notes (k), (l), (p).

## Design Notes

**Lead rulings at spec validation (2026-12-07):** 1 and 2 kept as recommended, veto item U-123 (spine Conventions rows "Items of step 2a" and "Press answer sentence" amended by the lead, Rule 20); 3 decided (no new read).

**For classification (veto window; the lead rules at spec validation):**
1. **A job item may state `effect` lines** (stored in `detail`, default `[]`). This is a change to the stored item format and to the item interface: the Conventions row "Items of step 2a", by the lead under Rule 20.
   - Why: AD-4 says the answer and the entry carry "the effect of the chosen option or of the job, before and after, as the candidate stated it when the press was made". AC 2 says "with the job's effect before and after". UX-DR72 and Story 14.1 give "Expired stock: 5,091 units → 1,766 units". AD-28 lists effect lines for options only, and `items.JOB_KEYS` has none, so no job can state one today.
   - No contract change: the `Job` shape serves no effect, and the lines appear only in `PressAnswer.effect` and the entry's `figures`, both already in the contract.
   - Alternatives:
     - (a) a job states nothing, so `effect` and `figures` are `[]`: this breaks AD-4, AC 2 and Story 14.1's AC;
     - (b) use the moved KPI figures as the effect: AD-4 keeps the two apart;
     - (c) derive it from the rows: it is kind-specific, and generic code cannot name the figure.
   - Recommended: add.
2. **Two job catalog keys:**
   - `<kind>.job.confirmed`, required for a job with a plan: the entry's choice, the AC's "Confirmed: {n} {rows}", rendered with the job's params ("Confirmed: {lots}" gives "Confirmed: 7 lots");
   - `<kind>.job.result`, optional: the answer sentence, by analogy with the "Press answer sentence" row. When a kind supplies none, the sentence is `items.confirmed`, `You confirmed "{title}".` This is the contract's `confirmJob` example, and the UX's "Done" form for every job, so it is not new public text.

   Both extend the Conventions rows "Items of step 2a" and "Press answer sentence" (Rule 20, the lead). Story 26.2's chase job is the expected user of `.job.result` ("… 18 shipments are marked as chased.").
   - Alternatives:
     - a generic choice from the row count and a unit: the interface has no unit;
     - the bare title as the sentence: it reads "Done. Remove expired stock." against the UX.
   - Recommended: both keys.
3. **No new `%ExecDirectNoPriv` read, and no SQL veto item:**
   - the area uses `Lists`' reads (U-109);
   - the command uses `DataApi.Get` and the existing bridge `recompute:plan`;
   - `RecordConfirmed` reuses `WriteOpen`'s existing read (its count in `test_lots_source.py` is by file, and unchanged).

**Lead rulings applied by analogy (from 10.5):**
- U-115: `Store.Press` holds the answer, through `Fill` and `Version`.
- AD-10: the API never writes an outcome. Confirm needs no `Refusal`: no product call can be refused, and every refusal is the command's own outcome through `EndPress`.
- U-118: Confirm makes no product call at all.

**Governing ADs:**
- AD-4: the stated effect at the press; the moved figures worked by the change item.
- AD-7: a reconcile follows.
- AD-10: one press helper and one record; the change item writes the outcome; a press is refused when what it rests on no longer holds.
- AD-11: the executor alone applies, with put-back and changes stopped.
- AD-13: one writer each (`CandidateWriter`, `DecisionLog.Write`).
- AD-14: the envelope, the error shape and the version.
- AD-15: catalogs.
- AD-16: who and the channel.
- AD-19: Confirm is a command; no `completeissueworkflow`; the whole list; left-out rows untouched; confirmed; a job with no plan has no Confirm.
- AD-22: the tiers.
- AD-27: confirmed before the recompute; confirmed and returned stays; confirmed and not returned is withdrawn.
- AD-28: the shape; `Lists.Job` serves through `Shape`.
- AD-8 and U-103: Analysis is untouched.
- No AC contradicts an AD.

**Decided in-stage:**
- (a) **The command carries its press.** The area sends `Confirm` itself, with the `PressId` that `Press.Open` set. So `PressOf` uses it, not `Pending`, and the stale-press risk of DW-412 does not apply to Confirm.
- (b) **A re-check miss in the command is a refusal, not a failure.** AD-9's failed path exists because Approve's product issue is spent. Confirm spends nothing, so AD-10's "refuses it when that no longer holds" applies, and the job stays open.
- (c) **An unworkable text or a refused entry takes the failed path**, as Approve's does (DW-347). Every later Confirm would meet the same refusal, so the job shows its failure instead of a Confirm that can never succeed.
- (d) **The failed path queues a reconcile** (AD-7). DW-418's reason for not queuing one, a workflow status to protect, does not exist for a job.
- (e) **`remaining` is `""`**, as in the contract's `confirmJob` example. A job is not a decision, and the UX's job notice has no remaining sentence.
- (f) **Codes:** a withdrawn or unknown job is `not-found`, as for Approve (`Lists` serves none). Confirmed, failed or no plan is `not-open`. The screen's `refused()` treats both codes as the one refusal (`approve-press.ts` L30).
- (g) **The entry's effect text** is the stated lines in words (`log.effect.line`, the contract's `log-0005` example), or the answer sentence when the job states none. The entry has no `decision`: the contract serves `decision: null` for a job, and a decision key would make the writer build a copy.
- (h) **DW-307 scope:** `asksFirst` is false when `acts` is false. A confirmed or failed job keeps today's value: the screen reads `asksFirst` only when `confirm` is true (`confirm-press.ts` L71-72).
- (i) **No addendum row is required.** "Two withdrawals in one reconcile" is 10.7's. If implementation measures a new platform fact, such as the data API's delete of a line, it records it as the next E-row.

**Decided in-implementation (additions, 2026-12-07):**
- (j) **The fallback sentence key is `items.confirmed.job`.** `ci/catalogs.py` requires every key to be `<prefix>.<thing>.<part>`, so the two-part `items.confirmed` is refused. The text is the one this spec names: `You confirmed "{title}".`. The spine's Conventions rows ("Items of step 2a", "Press answer sentence") say `items.confirmed`; the lead amends the key name there (Rule 20).
- (k) **`Read` moved to `Flow.Action`** (it was Approve's): Confirm needs the same data API read of the candidate's record, so it is shared (Rule 2). `ApproveTest`'s subclass override of `Read` still applies.
- (l) **`Action.Failed` has an overridable `DecisionOf(uid)`** (Approve: the uid; Confirm: empty). The failed entry of a job must name no decision, as a done one does not, and `Failed` takes one `uid` for both the candidate and the entry.
- (m) **A re-check that cannot be worked is a refusal.** The bridge call of the plan failing (a system fault, not a miss) is logged and refused `not-open`, as a miss is: nothing is spent, so the job stays open and can be pressed again. The failed path is for a record that cannot be read, a text that cannot be worked, an entry the writer would refuse and an executor failure.
- (n) **The job fixture's plan record.** `JobPlugin` returns `{"removed": [the uids it deletes]}` as `logRecord`, so that ConfirmTest pins that the entry's `record` is the plan's (the matrix names `record`). Its plan names the lines `<prefix>-lot-1`, `-2` and `-left`, the prefix being `zz-test` for the subject `all` (the lines `zz-test-lot-1`, `-2` and `-left`, as `DecisionFlowTest` pins) and the subject otherwise. The plug-in reads the rows of `SC_Data.PurchaseOrderLine` under the CSV header `ID` (not `uid`): the reader gives a table's rows under the CSV headers (`ocudocket_io/tables.py` `COLUMNS`).
- (o) **`python/tests/test_recompute_plan.py` already held a job case** (`test_a_job_takes_no_option_and_its_amount_is_its_own`); it is unchanged and is the plan call the command's re-check makes with a null option.
- (p) **Extensions to report (additions to the Footprint list):** `src/OcuDocket/Api/Decisions.cls` (inside `Api/Decisions*`), `src/OcuDocket/Flow/Action.cls`, `Flow/Approve.cls`, `Flow/Lists.cls`, `Flow/Shape.cls`, `Flow/CandidateWriter.cls`, `ci/tier3/confirm.test.sh`, `ci/tests/package-files.test.sh`, `.github/workflows/ci.yml`, `python/tests/test_recompute.py` (its job detail text), the Test classes named in the tasks.

**Declined A-4 (Epic 9 retrospective):** this story does not edit `Flow/Reconcile.cls`. Story 10.7 does. F-6 is covered by the `no-outcome` row.

**Ledger inbox:**
- DW-307 is addressed by the matrix row "No plan (DW-307)", the `Shape.JobOf` change, and the tests in StripAreaTest, ShapeTest and ConfirmTest (AC 5).

**Rule 2 (extend, don't copy):**
- `Confirm` extends `Flow.Action`. The failed path, `PressOf` and `EntryOf` are extended there, not copied from Approve.
- `Strip.Confirm` follows `Decisions.Approve`, with `PressAnswer`, `MostUid` and `AmountShownOf` moved to `Area`.
- `Shape.EffectLinesOf` is shared by options and jobs; `JobTexts` follows `ResultSentence`.
- `items.py` has one effect-line checker for both.
- `RecordConfirmed` follows `RecordSettled`, and `Lists.Job` reuses `Find` and `ItemOf`.
- The fixture's `PlantJob`, `MakeJobRows` and the subject handling of `JobPlugin` follow the decision's.
- ConfirmTest, ConfirmFlowTest and confirm.test.sh follow the Approve trio.

**Consumes:**
- 10.5: `Flow.Action`, `Press.Open`/`Answer`/`TimeLeft`, `Area.Body`, `Store.Press.Fill`/`Version`, `Changes.EndPress`;
- 10.4: `Lists` and `Shape`;
- 10.1: the executor;
- 10.2: the log;
- 10.3: the test job and `CandidateWriter`;
- Epic 9: `Recompute`, `candidates.match` (confirmed is kept or withdrawn), and the reconciler's `closeissue`;
- `KpiGate`.

**Consumed-by:**
- Epic 11's screen (`confirm-press.ts`, `PressAnswer` and the codes);
- the MCP server (AD-25, the same route);
- Story 10.7 (the loop with Confirm);
- Stories 14.1 (expired stock: `effect`, `.job.confirmed`), 15.1 (the pack-first list: no plan, DW-307) and 26.2 (chase: `.job.result`);
- Epic 17 (the log views);
- Story 19.3 (end to end).

The Integration AC is the real HTTP answer validated against `confirmJob` (confirm.test.sh), plus the reconciler closing a withdrawn job's issue (ConfirmFlowTest b).

**Platform leads applied:**
- Analyses are deleted before or with the issue: the fixture's purge order is unchanged.
- The tier 3 setup runs `LoadHeads` before a step 1 recompute.
- KPIs are read only through `KpiGate`, and there is no new product KPI call.
- No TIMESTAMP DDL.
- The A-11 rows are in the matrix.
- DW-121: the tier3 timeout is raised.

**Footprint:**
- In: `Flow/**`, `Api/Decisions`, `Test/**`, `ci/` checks.
- Extensions to report:
  - `src/OcuDocket/Api/Strip.cls` and `src/OcuDocket/Api/Area.cls`;
  - `src/OcuDocket/Text/Items.cls` and `src/OcuDocket/Text/Log.cls`;
  - `python/ocudocket/items.py` and its tests;
  - `ci/tier3/confirm.test.sh`, `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh`.
- Not touched: `Flow/Feed.cls`, `Flow/Reconcile.cls`, `Product/Analysis.cls`, `contract/**`, `web/**`, and every contended path.

## Verification

**Setup:**
- Every call exports `TMPDIR` as the session scratchpad.
- Destructive checks run only on a throwaway stack `s106` (and on `tier3`/`tier2` from `ci/tier.sh`), never on slot B.
- Fresh tree: `idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-106; bash ci/release-tree.sh --ref "$t" "$D"`.
- Class call (C is the class): `printf '%s\n' 'Set ^UnitTestRoot="/tmp/ocd-unit"' 'Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")' 'Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","C","/nodelete")' Halt | bash ci/stack.sh session --name s106 SC > "$TMPDIR/C.log" 2>&1`.

**Commands:**
- (loop) `python3 -I ci/layers.py check && python3 -I ci/signature.py check && python3 -I ci/clock.py check && python3 -I ci/catalogs.py check && python3 -I ci/contract.py check && python3 -I ci/steps.py check && bash ci/static-checks.sh` -- expected: exit 0.
- (loop) `bash ci/tests/python-unit.test.sh > "$TMPDIR/py.log" 2>&1; echo rc=$?` -- expected: rc=0, including the job effect tests and `test_lots_source`.
- (loop) `bash ci/tests/log-scope.test.sh && bash ci/tests/issue-calls.test.sh && bash ci/tests/executor-scope.test.sh && bash ci/tests/static-checks.test.sh` -- expected: rc=0.
- (loop) Slot B, compile only -- `iris_server_info` (`ocudocket-slot-b`: 2026.1, web 52861), then `iris_doc_load` and `iris_doc_compile` (namespace `SC`) of each new or changed class. Expected: clean.
- (loop) `bash ci/stack.sh up --name s106 --from "$D" > "$TMPDIR/s106.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) On `s106`, one class per call: `OcuDocket.Test.Flow.ConfirmTest`, `OcuDocket.Test.Api.StripAreaTest`, `OcuDocket.Test.Flow.ShapeTest`, `OcuDocket.Test.Flow.ApproveTest`, `OcuDocket.Test.Api.DecisionsAreaTest`, `OcuDocket.Test.Flow.ChangesTest`, `OcuDocket.Test.Flow.PressTest`, `OcuDocket.Test.Store.DecisionLogTest` -- expected: each run's total equals its `Test` methods, with 0 failed.
- (loop) On `s106`, one class per call: `OcuDocket.Test.Tier3.Flow.ConfirmFlowTest`, `OcuDocket.Test.Tier3.Flow.ApproveFlowTest`, `OcuDocket.Test.Tier3.Flow.DecisionFlowTest` (each may take minutes; wait for it) -- expected: 0 failed. Record each class's minutes.
- (loop) `OCD_TIER_STACK=s106 OCD_TIER_URL=<url> OCD_TIER_ROOT="$D" bash ci/tier3/confirm.test.sh > "$TMPDIR/confirm.log" 2>&1; echo rc=$?` -- expected: rc=0. Record `confirm_seconds=`. `<url>` is the web URL that `ci/stack.sh up --name s106` printed.
- (loop) `bash ci/stack.sh down --name s106` -- expected: gone from `ci/stack.sh ls`.
- (loop) `bash ci/tests/package-files.test.sh && bash ci/tests/contract-step-2a.test.sh && bash ci/tests/addendum.test.sh` -- expected: rc=0.
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: rc=0. It may move to the background; wait for it.
- (once) `bash ci/tier.sh 3 --from "$D" > "$TMPDIR/tier3.log" 2>&1; echo rc=$?` -- expected: rc=0. It may move to the background; wait for it.
- (once) `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done`, then the same for `[n-z]*` -- expected: no RED line.

**Shared surfaces:**
- the confirm route's answer (`TestConfirmAnswersNotBuilt`);
- a job's canonical `detail` text, now with `effect` (python item tests, ShapeTest, CandidateKpiTest, DecisionFlowTest);
- the served `asksFirst` of a no-plan job (StripAreaTest, ShapeTest);
- the test job's item, catalog and plug-in (DecisionFlowTest L409's detected uids, StripAreaTest, ListsCase, ShapeTest, ApproveTest L379);
- the commands under `Flow/` (a new `Command` subclass: `ci/steps.py`, and `ChangesTest`'s install-time list, which it does not join);
- the `items.*` and `log.*` catalogs (`ci/catalogs.py`);
- `Api.Decisions`' answer after the move to `Area` (DecisionsAreaTest);
- Approve's failed path after the move to `Action` (ApproveTest, ApproveFlowTest c);
- the tier3 timeout pins (`package-files.test.sh`).

Every test added or changed passes on a fresh environment, in either order.

**Planned mutations (Rule 19)** (apply on `s106` or a copy, observe red, revert, and check that `git status --short` is unchanged):

| Mutation | Red test |
| --- | --- |
| The area skips the `confirm` check | StripAreaTest (confirmed, failed, no plan) |
| The area skips the amount check | StripAreaTest (amount) |
| The command's re-check skips the amount | ConfirmTest (re-check miss: amount) |
| The lock is not taken | StripAreaTest (lock held) |
| `RecordConfirmed` after the recompute | ConfirmTest (state when the recompute ran) |
| The failed path confirms instead of failing `action` | ConfirmTest; ConfirmFlowTest (c) |
| The failed entry is written inside `TSTART`…`TROLLBACK` | ConfirmTest (DW-344) |
| `Check` is skipped before `Execute` | ConfirmTest (DW-347: executor calls 0) |
| `EntryOf` keeps `decision` for a job | ConfirmTest (entry has no decision / refused by the copy) |
| `JobOf` `asksFirst` ignores `acts` again | ShapeTest; StripAreaTest (DW-307) |
| `JobTexts` with no fallback (always `.job.result`) | ShapeTest (fallback sentence) |
| A call of `Issues).Complete(` appended to `Flow/Confirm.cls` | `ci/tests/issue-calls.test.sh` |
| The job plan includes `-lot-left` | ConfirmFlowTest (a) (left-out line untouched) |
| The executor's put-back disabled | ConfirmFlowTest (c) |
| A job effect line with a text value accepted | python item tests |

**Measured in the build (2026-12-07, throwaway stack `s106`, IRIS 2026.1):**
- Tier 2 classes, one per call: `ConfirmTest` 15 of 15, `StripAreaTest` 9 of 9, `ShapeTest` 29 of 29, `ApproveTest` 17 of 17, `DecisionsAreaTest` 23 of 23, `ChangesTest` 25 of 25, `PressTest` 13 of 13, `DecisionLogTest` 12 of 12.
- Tier 3 classes: `ConfirmFlowTest` 3 of 3 in 169 s (2.8 minutes; the job's analysis ended in 37 to 57 s, `confirm_ready_seconds=`), `ApproveFlowTest` 3 of 3 in 181 s, `DecisionFlowTest` 5 of 5 in 221 s.
- `ci/tier3/confirm.test.sh` rc=0: the job staged in 43 s, one Confirm in `confirm_seconds=1.16` to `1.27`, its body validates against `confirmJob`, the entry is on the channel `screen`, a second Confirm is 409 `not-open` with no second entry; about 1 minute in all.
- `ci/tier.sh 2`: 82 classes, 767 methods, 13 scripts, 828 s, green. `ci/tier.sh 3`: 10 classes, 56 methods, 3 scripts, 1950 s (32.5 minutes), green. The loop checks, `ci/static-checks.sh`, the scope tests, `python-unit` (857 tests) and the `ci/tests` sweep (`[a-m]*` 227 s, `[n-z]*` 1123 s): no red line.
- DW-121: `tier3_confirm` is 8 minutes (twice the 2.8 minutes of `ConfirmFlowTest` and the 1 minute of the script, 7.6, rounded up); the tier3 timeout is 70 (62 + 8) in `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh`.
- Slot B (`ocudocket-slot-b`, IRIS 2026.1): every new and changed class loaded and compiled clean (load and compile only).

**Mutations run (Rule 19; each applied as a copy loaded into the throwaway stack with `ck`, the original loaded back, or applied to the tree and restored from a copy with `cmp` equal; `git status --short` unchanged afterwards):**
- mutation: the area skips the `confirm` check -> red in `StripAreaTest` (`TestConfirmAnswersNotOpenForAJobThatHasNoConfirmOrWhoseAmountDoesNotHold`: a confirmed and a failed job get a press record and a command).
- mutation: the area skips the amount check -> red in `StripAreaTest` (another amount; no amount against an amount).
- mutation: the command's re-check skips the amount -> red in `ConfirmTest` (`TestARecheckThatFailsRefusesTheConfirm...`: the amount case is applied, not refused).
- mutation: the lock is not taken -> red in `StripAreaTest` (`TestConfirmAnswersNotOpenWithNoRecordWhileAnotherPressHoldsTheLock`).
- mutation: `RecordConfirmed` after `RecomputeAfter` -> red in `ConfirmTest` (`TestTheCandidateIsConfirmedAndTheEntryWrittenBeforeTheOneRecompute`: the state when the recompute ran).
- mutation: the failed path calls `RecordConfirmed` instead of `RecordFailed` -> red in `ConfirmTest` (`TestAFailureInTheMiddle...`: the job is failed with the cause action). The `ConfirmFlowTest` (c) case, which also pins the state, was not re-run for this mutation (the tier 2 case is the same path).
- mutation: the failed entry written inside `TSTART` ... `TROLLBACK` -> red in `ConfirmTest` (DW-344: the failed entry is kept).
- mutation: `Check` skipped before `Execute` -> red in `ConfirmTest` (DW-347: the executor is called, no refusal).
- mutation: `EntryOf` keeps the job's uid as its decision (`Confirm.Run` passes the uid) -> red in `ConfirmTest` (`TestAConfirmedJobIsApplied...`: the entry is refused as a copy of a job, the Confirm fails).
- mutation: `JobOf` `asksFirst` ignores `acts` -> red in `ShapeTest` (`TestAJobWithNoPlanNeverAsksFirstWhateverItsAmount`) and in `StripAreaTest` (`TestTheStripServesTheListedJobsAndWarningsOfTheTestKindsInOrder`).
- mutation: `JobTexts` always renders `.job.result` (no fallback) -> red in `ShapeTest` (`TestJobTextsAreTheFallbackSentence...`).
- mutation: a call `Issues).Complete(` appended to `Flow/Confirm.cls` -> red in `ci/tests/issue-calls.test.sh` ("only the decisions area calls the call that takes a decision").
- mutation: the job plug-in's plan also deletes `<subject>-lot-left` -> red in `ConfirmFlowTest` (a) (the left-out line is untouched).
- mutation: the executor's put-back returns at once -> red in `ConfirmFlowTest` (c) (no line changed: the line written was put back).
- mutation: a job effect line with a text value accepted (`"text"` added to the allowed kinds in `items.py`) -> red in the python item tests (`test_a_job_effect_line_is_checked_as_an_options_is` and the options' `test_a_text_is_a_breach_in_every_stored_part_naming_the_field`).

**Mutations run for the review patches (pass 1; Rule 19; each loaded into the throwaway stack `s106` as a copy with `ck`, the original loaded back and `cmp` equal to the copy made in the scratchpad):**
- mutation: AC 3, `RecordConfirmed` skipped (`Set sc = $$$OK`) -> red in `ConfirmFlowTest` (a) (the job is not confirmed after the recompute, not in the strip as confirmed, and a second Confirm is not refused).
- mutation: AC 4, the job plug-in keeps returning a `zz-gone` subject after its line is gone -> red in `ConfirmFlowTest` (b) (not withdrawn, its issue not closed, still on the strip, a Confirm not 404).
- mutation: AC 5, the command's `HasPlan` always true -> not red on its own: the re-check's `item.confirm` test refuses the same job with the same code, so the two checks are redundant for the outcome. With `HasPlan` always true and the re-check's `item.confirm` test removed -> red in `ConfirmTest` (`TestARecheckThatFailsRefuses...`, the no-plan case: the job is applied, not refused).
- mutation: AC 6, a not-put-back result passed to the failed path as `failed` -> red in `ConfirmTest` (`TestAPutBackThatFailsStopsChangesAndLogsThatItWasNotPutBack`: the entry says `failed`, not `not-put-back`).
- mutation: `PressOf` without the refusal of a record that holds an outcome -> red in `ConfirmTest` (`TestACommandWhosePressRecordHasAnOutcomeIsRefusedAndTheRecordIsLeftAlone`: the replayed command is applied).
- mutation: the area leaves the lock held (the `Lock -` of `Strip.Confirm` removed) -> red in `StripAreaTest` (`TestConfirmReleasesItsLockAfterARefusalInsideIt` and the lock assertion of `TestConfirmAnswersWithTheCodeOfTheRecordWhenTheChangeItemRefusesTheCommand`: no other process takes it).
- mutation: the area sends no command (`Gate.Send` skipped in `Strip.Pressed`) -> red in `StripAreaTest` (`TestConfirmAnswersWithTheCodeOfTheRecordWhenTheChangeItemRefusesTheCommand`, `TestConfirmOfAJobWithNoAmountAndANullAmountShownIsSentAndAnswered` and `TestConfirmWhileTheInstanceIsNotReadyIsRefusedAtOnceAndChangesNothing`: no Confirm sent, no code of the record). A change of `Changes.Admits` alone is not caught by the not-ready test, because the test's job has no plug-in planted and the command's re-check refuses it with the same code.
- mutation: the KPI figures before are read after `Execute` -> red in `ConfirmTest` (`TestTheFiguresThatMovedAreWorkedFromTheReadBeforeAndTheReadAfterTheApply`: no read was made when the executor ran). The figures after read before `RecomputeAfter` -> red in the same test (two reads were made when the recompute ran). `MovedOf` given the figures after twice -> red in the same test and in `TestAConfirmedJobIsAppliedLoggedConfirmedAndTheVersionMoves` (the moved figures are not the expected ones).
- mutation: a text error ignored (`Set sentence = "Done."` in place of the failed-path reason) -> red in `ConfirmTest` (`TestATextThatCannotBeWorkedFailsTheJobBeforeAnyDataCall`: the Confirm is applied and the executor called).
- mutation: `Shape.JobTexts` falls back to the title when the kind has no `.job.confirmed` key -> red in `ShapeTest` (`TestJobTextsOfAKindWithNoConfirmedKeyAreInternalAndEmpty`).
- mutation: a null amount shown refused by the command's re-check -> red in `ConfirmTest` (`TestAJobWithNoAmountIsAppliedWhenTheAmountShownIsNull`). A null amount shown refused by the area (`Strip.Pressed`) -> red in `StripAreaTest` (`TestConfirmOfAJobWithNoAmountAndANullAmountShownIsSentAndAnswered`: no press record).
- mutation: the plug-in stops returning the subject `all` once its line is gone (the issue closes) -> red in `ConfirmFlowTest` (a) at the 10-second poll (`its issue is still not closed after 10 seconds of polling: closed`), with the job's state and strip assertions.

**Measured after the review patches (2026-12-07, throwaway stack `s106`, IRIS 2026.1, one class per call):** `ConfirmTest` 18 of 18, `StripAreaTest` 13 of 13, `ShapeTest` 30 of 30, `ApproveTest` 17 of 17, `DecisionsAreaTest` 23 of 23, `ChangesTest` 25 of 25, `ConfirmFlowTest` 3 of 3 in 138 s (2.3 minutes: under the 2.8 minutes the `tier3_confirm` term of 8 was worked from). The loop checks and `ci/tests/package-files.test.sh` pass, and every changed class compiles on slot B.

**QA stage (2026-12-07; throwaway stack `q106`, IRIS 2026.1; each mutated class loaded as a copy with `ck`, the original loaded back and `cmp` equal; `git status --short` shows only the two QA test edits):**

Test files changed (QA): `src/OcuDocket/Test/Flow/ConfirmTest.cls` (new case `gonenull` in `TestARecheckThatFailsRefusesTheConfirmAndLeavesTheJobOpenWithNothingWritten`), `src/OcuDocket/Test/Api/StripAreaTest.cls` (a uid of 600 characters in `TestConfirmAnswersNotFoundForWhatIsNotAListedJob`). No new test file.

Gaps found and filled:
- The command's check that the plug-in still returns the job was redundant with the amount check in every case (the answer of a job that is not returned has no amount, so the shown amount differed): removing it was not red. The `gonenull` case (a gone job whose amount is null, shown as null) refuses only through the plug-in's answer.
- The area's `MostUid` check was not pinned: 51 and 300 characters lock and answer 404 without it (measured: a lock on a 300-character subscript works, 600 fails with a subscript error). The 600-character uid is the one that pins it.

Mutations run for the matrix rows without an observed red (Rule 19):
- mutation: the command's `Recheck` without `'answer.found` (before the `gonenull` case) -> not red. After the case: red in `ConfirmTest` (`TestARecheckThatFailsRefuses...`, case `gonenull`: applied or failed, not refused `not-open`).
- mutation: the area without the `MostUid` check -> not red with 51 and 300 characters. After the 600-character case: red in `StripAreaTest` (`TestConfirmAnswersNotFoundForWhatIsNotAListedJob`: the lock raises a subscript error, so not 404).
- mutation: the area without its `ChangesStopped` check -> red in `StripAreaTest` (`TestConfirmRefusesAStoppedInstanceBeforeAnyPressRecord`, "stopped, bad body": 400, not 409 `changes-stopped`). The case with a valid body stays green, since `Press.Open` refuses a stopped instance before any record.
- mutation: the area without the exactly-one-key test of the body -> red in `StripAreaTest` (`TestConfirmRefusesABodyThatIsNotExactlyAnAmountShown`: the extra-key bodies get a press record).
- mutation: the area opens the press with `[]` in place of the job's stated effect -> red in `StripAreaTest` (`TestConfirmAnswersWithTheCodeOfTheRecordWhenTheChangeItemRefusesTheCommand`: "it states the job's effect as the area served it").
- mutation: the command without its early `ChangesStopped` refusal -> red in `ConfirmTest` (`TestAPutBackThatFailsStopsChangesAndLogsThatItWasNotPutBack`: a later press is not refused with `changes-stopped`). `TestChangesStoppedWhileTheCommandWasQueued...` stays green: the executor refuses a stopped instance with the same code, before anything is written.
- mutation: the command's `Fail` without `QueueReconcile` -> red in `ConfirmTest` (`TestAFailureInTheMiddleOfThePlan...`: "a reconcile was queued").
- mutation: the command's not-found quit removed (an unknown uid takes the failed path) -> red in `ConfirmTest` (`TestAJobThatIsNotOpenOrIsNotAJobOrIsUnknown...`: "an unknown uid is refused with not-found").
- mutation: `EffectText` always answers the sentence -> red in `ConfirmTest` (`TestAConfirmedJobIsApplied...`: "its effect is the stated line in words").
- mutation: `Shape.JobEffect` always `[]` -> red in `ShapeTest` (`TestAJobEffectIsTheStatedLines...`).
- mutation: `items.py` writes no `effect` key when a job states none (the default not written out) -> red in `python/tests/test_items.py` (`test_a_job_may_state_effect_lines_as_an_option_does_and_the_default_is_written_out`: `KeyError: 'effect'`).

Measured after the QA edits: `ConfirmTest` 18 of 18 and `StripAreaTest` 13 of 13 (All PASSED, one class per call), `python/tests/test_items.py` OK (66 tests). The stack `q106` was taken down.

**Code review (2026-12-07; throwaway stack `r106`, IRIS 2026.1; each mutated class loaded into the stack as a copy from the scratchpad with `ck`, the tree's class loaded back and compared equal with `cmp`; the one tree mutation, AC 8's, restored from a copy with `cmp` equal and `git status --short` unchanged):**

Review patches (see `### Review Findings`): `Strip.Pressed` goes through `Press.Run`; `Action`'s two event-log texts name the command, not a decision; the reasons of `Confirm` and `Approve` that `Action.Failed` wraps use `GetOneStatusText` (no second `ERROR #n:`); the kind author's key list (`Ops.CandidateKpiDeclaration`, a doc-only footprint extension) and `items.fields`' docstring name the new job keys; `StripAreaTest` removes the Confirm press records its tests make and pins `Area.PressAnswer`; `ConfirmTest` has a not-ready case and asserts nothing written for a decision's and an unknown uid; `ConfirmFlowTest` (a) polls the issue for `ClosedWithin` (30 s) and compares the answer's `moved` with the record; `Unstage` removes the script's press records; `confirm.test.sh` claims only what its check sees.

Mutations run (Rule 19):
- mutation: `Confirm` made an install-time command (`Parameter InstallOrder = 1`) -> red in `ConfirmTest` (`TestAConfirmWhileTheInstanceIsNotReadyIsNotRunAndNothingIsApplied`: applied, the executor called, the lines deleted, not refused `not-open`). This pins the matrix row "AD-7 partial: stopped or repeated install", which `StripAreaTest`'s not-ready case could not.
- mutation: `Area.PressAnswer` sets `moved` to `[]` -> red in `StripAreaTest` (`TestThePressAnswerIsTheRecordsOutcomeSentenceEffectMovedFiguresEntryAndVersion`). AC 2's moved figures in the answer.
- mutation (supersedes the pass-1 line "the area sends no command (`Gate.Send` skipped in `Strip.Pressed`)", since the send is now `Press.Run`'s): `Strip.Pressed` opens the press record and answers it without sending (`Press.Open` and `Press.Answer` in place of `Press.Run`) -> red in `StripAreaTest` (`TestConfirmAnswersWithTheCodeOfTheRecordWhenTheChangeItemRefusesTheCommand`, `TestConfirmOfAJobWithNoAmountAndANullAmountShownIsSentAndAnswered`, `TestConfirmWhileTheInstanceIsNotReadyIsRefusedAtOnceAndChangesNothing`).
- mutation (supersedes the QA-stage line's "at the 10-second poll"): the job plug-in stops returning the subject `all` once its line is gone -> red in `ConfirmFlowTest` (a) (run alone): "its issue is still not closed after 30 seconds of polling: closed", with the job's state, strip and second-Confirm assertions. AC 3.
- mutation: `Area.PressAnswer` leaves out `remaining` -> red in `ci/tier3/confirm.test.sh` ("the answer does not validate: FAIL $.data.remaining: required"). AC 2's Integration AC.
- mutation: a `%ExecDirectNoPriv` read of `SC_Data.OcuCandidate` added to `Confirm.Run` -> red in `python/tests/test_lots_source.py` (`test_the_reads_of_the_product_code_equal_the_list_of_the_story`: "a new %ExecDirectNoPriv read is a veto item"). AC 8's "no new SQL read".

Measured after the review patches (one class per call): `StripAreaTest` 14 of 14, `ConfirmTest` 19 of 19, `ApproveTest` 17 of 17 (All PASSED); `ConfirmFlowTest` 3 of 3 in 134 s (2.2 minutes with the 30-second window, under the 2.8 minutes the `tier3_confirm` term of 8 was worked from); `ci/tier3/confirm.test.sh` rc=0, `confirm_seconds=1.24`, and no Confirm press record left after it or after `StripAreaTest`. The loop checks, `ci/static-checks.sh`, the scope tests (`issue-calls`, `log-scope`, `executor-scope`) and `python-unit` (857 tests) pass. The stack `r106` was taken down; slot B was not used.

## Auto Run Result

Status: done
Blocking condition: none

Summary: `POST /v1/strip/{uid}/confirm` now confirms a job. `Strip.Confirm` checks the press, writes the press record with the job's stated effect and sends the new `Flow.Confirm` to `OcuDocket Changes`; `Confirm` extends `Flow.Action` (shared `Read`, `Failed`, `PressOf`, `EntryOf` changes), applies the job's plan through the executor, writes the entry, confirms the job before the one recompute, lists the moved figures and fills the press. A job item may state `effect` lines (`items.py`, `Shape.JobEffect`, `Lists.Job`); DW-307 is fixed (`asksFirst` false with no plan). Confirm makes no call of the product's workflow.

Files changed: the 23 files of `git diff <baseline_revision>` (Flow: Action, Approve, Confirm, CandidateWriter, Lists, Shape; Api: Area, Decisions, Strip; Text: Items, Log; `python/ocudocket/items.py` and tests; tests: ConfirmTest, ConfirmFlowTest, StripAreaTest, ShapeTest, CandidateKpiFixture; `ci/tier3/confirm.test.sh`, `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh`).

Review: 33 findings in the Review Triage Log; 13 rows patched (medium 7, low 6; 11 distinct fixes, two root causes appear twice), 0 deferred, 20 rejected with a recorded reason.

Verification (after the last patch): the loop checks, scope tests, `python-unit` (857 tests), `package-files`, `contract-step-2a`, `addendum` rc 0; `ci/tier.sh 2` 82 classes, 775 methods, 13 scripts, 802 s, green; `ci/tier.sh 3` 10 classes, 56 methods, 3 scripts, 1884 s, green (`confirm_seconds=1.18`); the `ci/tests` sweep `[a-m]` and `[n-z]`: no RED line. Slot B was used for load and compile only. No stack of this session is left up.

Spec expectation that did not hold: a Confirm while the change item does not run the command answers 409 `not-open` at once (`Changes.Admits` refuses it and the record ends refused), not 503 `no-outcome`; the new test pins that.

For the lead: (1) the fallback sentence key is `items.confirmed.job`, so the spine's Conventions rows "Items of step 2a" and "Press answer sentence" need the key name amended (Rule 20; `ci/catalogs.py` refuses a two-part key). (2) Footprint extensions: see Design Notes (p). (3) DW-121: the tier 3 `timeout-minutes` is 70.

Residual risks: follow-up review recommended (the pass patched seven medium rows, among them `Action.PressOf`, which every `Action` subclass uses; its guard runs only when a command carries a `PressId`, so Approve's path is unchanged and `ApproveTest` stays green). The AC 5 mutation line records the mutation that removes both the command's and the area's plan checks, because either alone is refused by the other.
