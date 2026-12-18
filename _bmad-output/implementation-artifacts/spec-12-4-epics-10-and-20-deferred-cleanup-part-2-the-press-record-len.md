---
title: 'Story 12.4: Epics 10 and 20 deferred cleanup, part 2: the press record lengths, the failure branches of Approve and Confirm, and the PressId match (DW-412)'
type: 'bugfix'
created: '2026-12-08'
status: 'done'
baseline_revision: 'f1fe7c4cf6b432434b0810852206af103e239c4c'
baseline_commit: 'f1fe7c4cf6b432434b0810852206af103e239c4c'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-3 L138-147, AD-4 L149-160, AD-8 L197-208, AD-9 L210-240, AD-10 L242-254, AD-11 L256-267, AD-13 L289-304, AD-15 L323-336, AD-22 L426-444; Conventions rows "Commands and presses" L542, "Step 2a calls and the press deadline" L547, "Decision call path" L550 only)'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-10-6-confirm-a-job-through-the-change-item.md (Verification "Setup" only: the fresh-tree and class-call recipes this spec reuses)'
warnings: [multiple-goals, oversized]
deferred:
  - summary: >-
      The 4-line effect cap counts lines only, so an effect of 4 lines with an over-long catalog name, unit key or money can pass detect and still be refused by the press record (1024 characters).
    evidence: |-
      items.py has no length bound on keys or money digits; PressTest pins the worked maxima (1,005 characters) with a hand-built literal. Real kinds of Epics 13 to 15 serve rendered names, so a stack test that presses a 4-line effect at the maxima through Decisions.Pressed, or a text-length rule in the catalogs, would close it. Spec decision (b) accepts the line count for this story.
    location: >-
      python/ocudocket/items.py (_Check.effect)
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** Three leftovers of Epic 10 are open before stop buying's 172-line cancel (Story 12.2) is pressed. The press record keeps the served effect, the answer sentence and the moved figures in fixed-length strings (1024, 1024, 4096) that nothing checks, so an effect too long to keep can never be pressed (E10 A-4, F-7). The failure branches of Approve and Confirm after the apply are untested, a failed command can record a refusal code, a negative amount can be served but never pressed, and the analysis's status poll can throw (E10 A-5: F-8, F-9, F-11, F-12). An Approve binds the oldest outcome-less press record of its uid, so a record that never reached the change item is bound by a later Approve (DW-412).

**Approach:** Work the largest effect, sentence and moved list of the kinds of Epics 12 to 15, and cap a candidate's effect lines in `items.py` at what the press record holds. Test every failure branch after the apply in both commands, strip the coded-error marker in `Action.Failed`, refuse a negative option or job amount in `items.py`, and wrap `Analysis.Report`'s poll in a Try. Match the Approve's press record by a PressId, as Confirm does (mechanism: For classification 1).

## Boundaries & Constraints

**Always:**
- Edit only `src/OcuDocket/Flow/Action.cls`, `src/OcuDocket/Store/Press.cls` (`Pending`), `python/ocudocket/items.py` (never `_Check.rows`: Story 13.1's), `src/OcuDocket/Api/Area.cls`, `src/OcuDocket/Product/Analysis.cls`, and tests under `src/OcuDocket/Test/**` and `python/tests/**`.
- Constant SQL text with `?` parameters only (U-130). Test seams are overridable methods a `Test/**` subclass overrides; no `^OcuDocket.Test` read in a non-test class.
- The analysis process keeps U-103's conditions (AD-8): it opens no `SC.Data.Issue` between the choice and `WorkflowActionStatus`, and every status it gets is checked, logged and returned.
- Every stack check runs on ONE throwaway stack, `s124`, started and taken down by the implement stage. Slot A (`ocudocket-slot-a`, namespace `SC`) is for load and compile only.

**Never:**
- Change the Store press record's storage (no property, MAXLEN or stream change: veto window). Edit `Flow/Approve.cls`, `Confirm.cls`, `Lists.cls`, `Shape.cls`, `Press.cls`, `Changes.cls`, `CompleteCall.cls`, `Reconcile.cls`, any `Api/` class but `Area.cls`, any `engine/**` or `contract/**` file, or a contended path. If a task needs one, stop with `## Clarification Needed`.
- Change the contract (`amountShown` stays non-negative), `Press.Deadline`, `Action.ActionWithin`, `OutsideWait`, `Client.Timeout` or `Reconcile.Budget`. Add the `Lists.Listed` guard (DW-443, Story 12.3).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Effect at the cap | An option or job with `EFFECT_LINES` (4) effect lines | `fields` accepts it; a press record holding the 4 lines at the worked maxima saves | none |
| Effect one over | 5 effect lines | `ValueError` naming the uid and the field | Refused at detect: never served |
| Negative amount | An option or job `amount` of `"-1.00"` | `ValueError`; `"0.00"` and `None` still pass | none |
| Log fails after the apply | Approve; Confirm | Outcome `applied`; the press record has no log entry; the error is in the event log | Logged, the command goes on |
| Settle or confirm write fails | Approve (`RecordSettled`); Confirm (`RecordConfirmed`) | Outcome `applied`; the error is in the event log | Logged (seam: For classification 2) |
| Fill fails | Approve; Confirm | Outcome `applied`; the record holds no sentence | Logged |
| Executor refuses | Changes stopped between the command's own check and `Execute` | Outcome `refused`, code `changes-stopped`; no entry, no row changed, version unchanged | none |
| AwaitAction: still workflow | Approve; the issue stays `workflow` | The wait ends after `ActionWithin` s; the warning names it; outcome `applied` | Warning |
| AwaitAction: status read throws | Approve; the status seam throws | Warning "could not be read"; outcome `applied` | Warning |
| Coded reason on the failed path | Approve and Confirm fail with a reason holding a coded status text (e.g. `not-open`) | Outcome `failed`, `Code` empty on the outcome and the press record | none |
| Report's poll throws | AnalysisProbe whose status seam throws | `Report` returns an error that names the issue; one event log error; no `WorkflowActionStatus` call | Error returned |
| DW-412 stale record | An outcome-less Approve record of the uid that never reached the change item, then a live press | The Approve binds the live record; the stale one stays untouched | none |
| DW-412 no press named | An Approve for which no press is named, while a stale record exists | Refused `not-open`; the stale record untouched | none |

</intent-contract>

## Code Map

- `python/ocudocket/items.py` -- docstring L1-44 (the interface: add the effect cap and the non-negative amount); `MONEY` L59 (keeps its sign: facts and effect figures may be negative); `_Check.money_or_none` L216; `_Check.options` L284 (`amount` L320); `_Check.effect` L328 (shared by options and jobs: the cap goes here); `_build` L404 (job `amount` L424); `fields` L431 (`DETAIL_LENGTH` pattern L442). Never `_Check.rows` L357.
- `python/tests/test_items.py` -- effect tests about L186, L194; money tests about L257-334.
- `src/OcuDocket/Store/Press.cls` -- class doc L1-6 ("Pending ... walks the objects"); MAXLENs L22-41 (unchanged); `Begin` L50; `Fill` L86; `Pending` L103-119 (today: oldest outcome-less record of the command and uid, walked by id); `UidOf` L122.
- `src/OcuDocket/Flow/Action.cls` -- class doc L3-16; `PressOf` L43-64 (PressId set: take it; empty: `Pending`'s oldest); `Log` L124; `AwaitAction` L160-189 (`Issues.StatusOf` L177, warning L185, Catch L186-188); `Failed` L236-252 (L251 carries `GetOneStatusText` of a coded status); `Fill` L261-267.
- `src/OcuDocket/Product/Analysis.cls` -- class doc step 4 L21-23; `Decided` L113-139 (builds the Approve with no PressId L132-134); `Report` L152-174 (poll L158-164, no Try); `Checked` L178; `PlainText` L186. `ci/static-checks.sh` 5c (L214-238) pins this file: only `WorkflowActionStatus` of the issue utility, its status kept and the next line `Quit ..Checked(`, and no `%OpenId`/`%Open(` outside `OnRequest`.
- `src/OcuDocket/Flow/CompleteCall.cls` -- read only. `Target` (press record id), `IssueUid`, `OptionNumber`. Sent by `Api/Decisions.cls` `Pressed` L113-115 under `Lock ^OcuDocket.Press("approve", uid)`; its body is a row of `OcuDocket_Flow.CompleteCall` (tests read `OcuDocket_Flow.Approve` the same way: `Tier3/Flow/DecisionFlowTest.cls:145`).
- `src/OcuDocket/Flow/Approve.cls:46-102`, `Confirm.cls:39-95` -- read only. After the apply: `Log`, `RecordSettled`/`RecordConfirmed`, `AwaitAction` (Approve only), `RecomputeAfter`, `Figures`, `Fill`. Executor `refused`: `If result = "refused" Quit sc`. A `Read` error other than not-found takes the failed path with `GetOneStatusText(sc)` in its reason (Confirm through `Fail` L104).
- `src/OcuDocket/Flow/Executor.cls:43-47` -- read only. `Apply` answers `refused` when `ChangesStopped()`.
- `src/OcuDocket/Flow/Reconcile.cls:186-197` `KindError` -- read only: the marker strip to mirror. `Api/CodedError.cls:18-24` `CodeOf` finds the marker anywhere; `Flow/Changes.cls:57-63` then ends a KeepsWrites command `failed` with that code.
- `src/OcuDocket/Api/Area.cls:73-83` `AmountShownOf` -- `^[0-9]+\.[0-9]{2}$` (contract `decisions.json` the same).
- `src/OcuDocket/Test/Flow/ApproveTest.cls` -- header L1-15; `CommandSource` L41-79 (`^OcuDocket.Test("approve", …)` switches); `Clean` L164; `Press` L219; `Approve(uid, optionId)` L228 (no PressId); refused helper L275; tests sending a PressId already L334-387; no-press test L564; refusal-ended test L576; changes-stopped test L601.
- `src/OcuDocket/Test/Flow/ConfirmTest.cls` -- `CommandSource` L35-82 (`Execute` override L67-71, `Read` L72-77); `Clean` L141; `Confirm(uid, id)` L196.
- `src/OcuDocket/Test/Flow/PressTest.cls:290-305` -- pins `Pending`'s oldest-record rule: rewrite.
- `src/OcuDocket/Test/Product/AnalysisProbe.cls`, `AnalysisTest.cls` -- probe (`TriggeredWithin` 1, `FailSend`, `Sends`, `Reported`); `Probe()` L85 (issue `zz-analysis-issue`, candidate `zz-analysis-candidate`, options `{"1":"cancel"}`); `LogMark`/`Entries` L40-54.
- `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls`, `DecisionFlowTest.cls`, `DecisionStopTest.cls:126-149` (a choice made with no press: the Approve must still reach the change item and its refusal be the one warning holding `not-open`), `ci/tier3/approve.test.sh` -- the real chain; stays green unchanged.
- `src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls:133` `SqlIssue` -- the issue that stays `workflow` (12.0's forcing test uses it).
- DW-479 (whole-second timings; rows S1-S15 of the sweep table in Design Notes):
  - `src/OcuDocket/Flow/Press.cls:83-108` -- read only. `TimeLeft` counts whole seconds, so a product timeout of N s can end after just over N-1 true seconds; `Since(ticks)` is the duration conversion.
  - `src/OcuDocket/Test/Flow/ExecutorTest.cls:612-627` -- read only: Story 12.5's pattern (`Set started = ##class(OcuDocket.Core.Clock).Ticks()`, then `##class(OcuDocket.Flow.Press).Since(started)`, figure printed with `$FNumber(x, "", 3)`).
  - `src/OcuDocket/Test/Flow/ChangesTest.cls` -- `Press.Seconds()` pairs at L564/566 (asserts L569-570), L593/595 (L598), L658/666 (L670), L696/698 (L700-701). `WaitForTheJob` L627 counts polls (no clock).
  - `src/OcuDocket/Test/Flow/PressTest.cls:257-270` -- `start` feeds `Await` (keep it); asserts L265, L270. L131 (feeds `TimeLeft`) and L143-168 (instants, test offset) stay.
  - `src/OcuDocket/Test/Flow/ApproveTest.cls` -- XData `SlowSource` L87-90 writes `slowStart`/`slowEnd` with `Seconds()` in the change item's process; L345-359 and L376-386: `started` feeds `Await` (keep it).
  - `src/OcuDocket/Test/Api/StripAreaTest.cls:376-386`, `src/OcuDocket/Test/Api/DecisionsAreaTest.cls:535-545` -- "answers at once" around one POST.
  - `ci/tier2/kpis.test.sh:98-102,161` -- `$SECONDS` around one GET /v1/kpis; `ci/tier3/approve.test.sh:91,212` -- the curl `%{time_total}` pattern to reuse; `ci/tests/kpi-one-reader.test.sh:134-136` pins literal strings of kpis.test.sh.
  - `src/OcuDocket/Test/Product/IssueKpiFixture.cls:105-131` `ListRecorded`, `src/OcuDocket/Flow/Reconcile.cls:409-444` `FailRecords`/`IsFailing`, `ci/tier2/executor.test.sh:124` (restore) -- read only: the humidity-task evidence.

## Tasks & Acceptance

**Execution:**
- DW-479 diagnosis (FIRST, before any edit): on `s124` built from the unchanged tree, cap the stack's IRIS container at 0.6 CPU and run `ChangesTest` three times and `ExecutorTest` once (Verification "DW-479 diagnosis"). Record under Design Notes "DW-479 diagnosis (measured)": each run's failed method and assertion text (from the class call's log), or "not reproduced in 3 runs". Then take the decision in Design Notes "DW-479 decision rule". -- The cause is measured, not guessed.
- `python/ocudocket/items.py` -- AC 1: `EFFECT_LINES = 4`; `_Check.effect` refuses more lines ("has N effect lines, and the most is 4"). F-11: an option's and a job's `amount` refuse a negative money (a `_Check` method built on `money_or_none`); `MONEY` unchanged. Docstring: both rules, and that 4 lines at the worked maxima fit the press record's 1024 characters. -- The served effect always fits; a served amount always passes `AmountShownOf`.
- `python/tests/test_items.py` -- 4 lines accepted, 5 refused, for an option and a job; `"-1.00"` refused as an option and a job amount, `"0.00"` and `None` accepted; a negative fact figure and effect figure still accepted.
- `src/OcuDocket/Api/Area.cls` -- `AmountShownOf` doc only: `items.py` refuses a negative option or job amount, so every served amount passes.
- `src/OcuDocket/Store/Press.cls` -- DW-412: `Pending(command, uid, id) As %Boolean`: record `id` exists, is of the command, has no outcome and rests on the uid (opens that one record; no walk, no SQL); empty arguments answer 0. Class doc updated. -- The match is by id.
- `src/OcuDocket/Flow/Action.cls` -- DW-412: `PressOf` with an empty PressId refuses `not-open` (no lookup, no fallback); with a PressId unchanged (as Confirm). F-9: `Failed` builds its reason with `$Replace(reason, "OcuDocket coded error: ", "OcuDocket coded error ")`, as `KindError`, so `CodeOf` finds no code. F-8: `AwaitAction` reads the status through a new overridable `Method IssueStatus(issueUid As %String) As %String` (`Issues.StatusOf`). Class doc and `PressOf`'s doc: the press is the one the sender names (Analysis.Decided for an Approve).
- `src/OcuDocket/Product/Analysis.cls` -- DW-412 (ruling 1): new `ClassMethod NamedPress(issueUid As %String, candidateUid As %String, Output id As %String) As %Integer`: runs the constant `SELECT Target FROM OcuDocket_Flow.CompleteCall WHERE IssueUid = ?` (no ORDER BY, no DISTINCT: duplicates are folded in a local array), keeps each target that `Store.Press.Pending("OcuDocket.Flow.Approve", candidateUid, target)` accepts, returns how many; `id` is set only when exactly one. An SQL error is logged as a warning and counts 0. `Decided` puts `id` on the Approve's `PressId`; more than one logs one warning naming the issue and the count (its text never holds `not-open`), and the Approve goes out with no PressId, so `PressOf` refuses it `not-open`. F-12: `Report`'s poll reads the status through a new overridable `Method IssueStatus(uid As %String) As %String [ Private ]` inside a Try; a throw is written to the event log as an error naming the issue (`PlainText` of the exception's status) and returned, with no report. The `WorkflowActionStatus` line and the `Quit ..Checked(` after it stay as they are (static check 5c). Docs of the class (step 4), `Decided` and `Report` updated. -- AD-10: the change item ends the press that was made.
- `src/OcuDocket/Test/Product/AnalysisProbe.cls` -- `FailStatus` (its `IssueStatus` throws) and `Request` (the last request asked for, kept also when `FailSend` refuses it). Header updated.
- `src/OcuDocket/Test/Product/AnalysisTest.cls` -- F-12: through the probe with `FailStatus`, `Approved(applied)` returns an error naming the issue, one event log error, `Reported` "1", no "was not recorded" entry. DW-412 forcing: an outcome-less `OcuDocket.Flow.Approve` record of the candidate that no `CompleteCall` names (stale) and one that a planted `CompleteCall` row of the probe's issue names (live); `Decided("1")` with `FailSend` leaves `Request.PressId` = live (red today: empty). `NamedPress` cases: no row → 0; a row naming an ended record, a record of another command or of another uid → 0; two rows naming one record → 1; two rows naming two pending records → 2 with `id` empty, and `Decided` then sends no PressId and writes the one warning (ruling condition 1, forced). Plants by `Begin` (who `Zz Analysis`) and `CompleteCall` `%New`/`%Save`; removes both (`DELETE FROM OcuDocket_Flow.CompleteCall WHERE IssueUid = ?`) before and after each such test. Header updated.
- `src/OcuDocket/Test/Flow/ApproveTest.cls` -- `Approve(uid, optionId, id)` sets `PressId`; every caller passes the id its `Press` wrote ("" where no press is meant). `CommandSource` switches: `logFail` (`Log` hands `##super` a copy of the entry whose who holds a clock time, which the writer refuses, as the DW-347 test's press does), `fillFail` (`Fill` hands `##super` a sentence over 1024 characters, so the store refuses it), `executorStops` (`Execute` stops changes, then `##super`), `statusThrows` (`IssueStatus` throws), `readCoded` (`Read` returns `CodedError("not-open")`). Tests: (1) Log fails, (2) Fill fails, (3) executor refused `changes-stopped` with nothing written, (4) still `workflow` (`SqlIssue` in `workflow`, about 20 s; the warning "still reads workflow when 20 seconds passed"), (5) status read throws ("could not be read"), (6) coded reason ends `failed` with an empty code on the outcome and the record, (8) a stale outcome-less record and a live one: the Approve naming the live one binds it and leaves the stale one untouched, (9) the no-press test gains a stale outcome-less record: an Approve with no PressId is refused `not-open` and the stale record keeps no outcome (red today). Each asserts outcome, record, entries, rows and version per the matrix. Header updated.
- `src/OcuDocket/Test/Flow/ConfirmTest.cls` -- the same switches (Log, Fill, Execute, Read) and tests (1), (2), (3), (6) for Confirm. No `AwaitAction` (AD-19). Header updated.
- `src/OcuDocket/Test/Flow/PressTest.cls` -- AC 1: a record whose `StatedEffect` is 4 served lines at the worked maxima (name 80, text 32, value 16: 1,013 characters) saves; 1,025 characters is refused by `Begin`. DW-412: the `Pending` test rewritten: the id, the command, the uid and the empty outcome are each part of the match; an unknown id and empty arguments answer 0.
- Matrix row "Settle or confirm write fails": no task here; moved to Story 12.2 (ruling 2; `epics.md` amended).
- `src/OcuDocket/Test/Flow/ChangesTest.cls` -- DW-479 rows S1-S6: each `Press.Seconds()` pair becomes `Core.Clock.Ticks()` then `Press.Since`; bounds as the table; each message prints the figure with 3 decimals and drops "(clock to the second)"; the two `>= 2` messages say the product counts its 3 s deadline in whole seconds. Header updated.
- `src/OcuDocket/Test/Flow/PressTest.cls` -- DW-479 rows S7-S8: keep `start` for `Await`, add a Ticks reading beside it, assert on `Press.Since`.
- `src/OcuDocket/Test/Flow/ApproveTest.cls` -- DW-479 rows S9-S12: keep `started` for `Await`, add a Ticks reading, assert on `Press.Since`; S10's bound becomes `deadline - outside - 1` (Decided in-stage (h)); `SlowSource` writes its measured hold `slowHeld` (a duration) and S11 asserts on it (Decided in-stage (i)). Any test this story adds that times something (e.g. (4)) reads `Ticks()` too.
- `src/OcuDocket/Test/Api/StripAreaTest.cls`, `src/OcuDocket/Test/Api/DecisionsAreaTest.cls` -- DW-479 rows S13, S14: Ticks/Since around the POST; bound 10 unchanged.
- `ci/tier2/kpis.test.sh` -- DW-479 row S15: time the GET with curl's `%{time_total}` (as `ci/tier3/approve.test.sh`), compared in python; bound 20 s unchanged; the printed figure keeps 3 decimals. Keep the literal text `-u sam:ocudocket "$url/v1/kpis"` and `_Ensemble,_Ensemble`: `ci/tests/kpi-one-reader.test.sh` L134-136 mutates them.

**Acceptance Criteria:**
- Given the largest effect, sentence and moved list the kinds of Epics 12 to 15 serve (worked numbers below), when a press record keeps them, then they fit, `items.py` caps a candidate's effect at 4 lines with a test at 4 and at 5, and the press record's storage is unchanged.
- Given Approve and Confirm after their apply, when `Log` or `Fill` fails or the executor refuses, then each case has a test in both commands (the failed settle or confirm write is Story 12.2's); Approve's two degraded `AwaitAction` branches each have a test; a coded reason never becomes the code of a failed press; an option or job amount is never negative; and a throw in `Report`'s poll is returned and logged.
- Given an Approve the analysis process sends, when outcome-less Approve records of its uid exist, then it carries the id of the one record that a `CompleteCall` of its issue names and `Pending` accepts, with none or more than one it carries none and is refused `not-open`, and a record no product call named is never bound (DW-412).
- Given every test under `src/OcuDocket/Test/**`, `ci/tier2/*` and `ci/tier3/*` that times a deadline or bound with a whole-second reading (sweep rows S1-S15), when this story ends, then each measures with `Core.Clock.Ticks()` (a curl `%{time_total}` in a script) and prints its figure with fractions, the ChangesTest hosted red is diagnosed under a 0.6 CPU cap with the cause recorded in this spec, every test changed is listed, no class another open epic holds is edited, and the humidity-task red is shown not to be a cascade and handed to the lead as a new entry (DW-479).

### Review Findings

Code review 1 (2026-12-08; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 25 raw findings, 13 entries after grouping, 9 rejected).

- [x] [Review][Patch] (med, fix-risk low) `Decided` with a pending record that no call of the issue names has no test: AC 3's "with none it carries none" is unpinned at the sender, so a fallback to a pending record there would ship [src/OcuDocket/Product/Analysis.cls:167] — fixed: `AnalysisTest.TestAPendingRecordThatNoCallNamesIsNeverCarriedAndWritesNoWarning`
- [x] [Review][Patch] (low) The two-records test's doc says the per-uid lock prevents two pending records through the API; a press whose call the change item refused (instance not ready) and a later press make two [src/OcuDocket/Test/Product/AnalysisTest.cls:310] — fixed: the doc names how two arise
- [x] [Review][Patch] (low) `kpis.test.sh` formats an empty `time_total` as 0.000 (a false pass line) and garbles a non-numeric one [ci/tier2/kpis.test.sh:99] — fixed: a figure that is not a number is no time, and the check fails
- [x] [Review][Patch] (low) The Analysis class doc, step 2, says nothing is read after the wait except by SQL; `NamedPress` reads the press store's records [src/OcuDocket/Product/Analysis.cls:17] — fixed: step 2 says the product is read only by SQL and the press records through the press store
- [x] [Review][Patch] (low) The negative-amount test's job half is also refused by the main-number rule of the rows, so its red under the mutation depends on the wording of that other message [python/tests/test_items.py:256] — fixed: the job's main cell carries the amount, and both halves assert "an amount is never negative"
- [x] [Review][Patch] (low) The source scan test catches `$Order(` but not `$O(` [src/OcuDocket/Test/Product/AnalysisTest.cls:344] — fixed
- [x] [Review][Patch] (low) ConfirmTest's header "so none of those branches is tested here" reads as contradicting the list before it [src/OcuDocket/Test/Flow/ConfirmTest.cls:16] — fixed: it names ApproveTest's two tests of the wait
- [x] [Review][Patch] (low) The "answers at once" failure messages print 0.000 s when no time was measured [src/OcuDocket/Test/Api/DecisionsAreaTest.cls:545, src/OcuDocket/Test/Api/StripAreaTest.cls:386] — fixed: "no time measured"
- [x] [Review][Patch] (low) The still-workflow test's lower bound `within - 1` borrows the whole-second argument (h), but `AwaitAction` counts polls of 0.2 s: the bound is `within` [src/OcuDocket/Test/Flow/ApproveTest.cls:732] — fixed: `waited >= within` (21.489 s measured)
- [x] [Review][Patch] (low) PressTest's "an empty uid matches nothing" cannot fail: the record it names rests on another uid, so `Pending`'s empty-argument guard is unpinned [src/OcuDocket/Test/Flow/PressTest.cls:316] — fixed: the empty uid is asked of a record that rests on no uid (the empty-command guard stays unpinned: a record with no command would escape PressTest's cleanup, and `Begin` is always given a class name)
- [x] [Review][Patch] (low) An `items.py` docstring line of 232 characters [python/ocudocket/items.py:29] — fixed: rewrapped
- [x] [Review][Defer] (med) A press record whose `CompleteCall` never made the product call (refused while the instance is not ready, or not run before a retry) stays pending and named, and `NamedPress` counts it: a later press finds two and is refused `not-open`, the decision fails and the live record never ends (the API answers no-outcome); a decision taken in the product's own screen binds it. The Residual's "needs an infrastructure failure first" is too narrow: the start window before the ready marker is enough [src/OcuDocket/Product/Analysis.cls:134] — deferred: DW-412's root cause (a record that never reaches the change item stays without an outcome), occurrence appended for the lead's adjudication; the fix (end a call's target when the change item refuses or fails the call) is in `Flow/Changes.cls` or `Flow/CompleteCall.cls`, outside the grant.
- [x] [Review][Defer] (low) PressTest calls its 1,005-character record "the largest effect a candidate may state", but the cap counts lines only [src/OcuDocket/Test/Flow/PressTest.cls:1355] — deferred: DW-485 (routed to Story 12.2), occurrence appended.

Rejected:
- `false` (acceptance) S10's bound `deadline - outside - 1` is not a loosened bound: the old whole-second difference of at least 40 held for any true time over 39 s, because the cut counts whole seconds; under Ticks the same guarantee is "at least 39".
- `false` (verification-gap) "the stale record is untouched" and "neither record was ended" under FailSend cannot fail: a mutation that makes `Decided` or `NamedPress` end a named record turns both red.
- `false` (verification-gap) PressTest's 1,005 and 1,025 length checks are fixture guards of the worked figure, not product assertions; they fail when the literal stops having the worked size.
- `low` (blind) the spec's lead asks are stale (`ci/tier.sh` already prints failed methods; DW-481 filed; the deferred item has no DW-485 id): the fix edits the spec's narrative.
- `low` (acceptance) S11 now asserts the slow reconcile's own hold, which still fails when the reconcile did not run; that the Approve queued behind it is pinned by S10 and the cut-wait warning, and Decided in-stage (i) chose this under AD-3.
- `low` (acceptance) the failure-branch tests assert fewer things than "outcome, record, entries, rows and version": each asserts its matrix row, and the main-path tests pin the rest.
- `low` (acceptance) the sweep table does not list `listed-install.test.sh`'s `listed_seconds`: a difference of two stored instants, correctly kept off Ticks (AD-3); the fix edits the spec.
- `low` (verification-gap) the "no report call" assertions after a thrown poll are weak on an unknown issue: making the call observable needs a seam on the line static check 5c pins, and the same test's error-text and one-entry assertions catch the likely regressions.
- `low` (verification-gap) QA's two-records ApproveTest runs the same `PressOf` branch as test (9): harmless duplication; the claim that it closes ruling condition 1 is in the spec's QA note (condition 1's count is pinned in AnalysisTest).

## Spec Change Log

- 2026-12-08 (lead): DW-479 (whole-second deadline timings sweep, ChangesTest, humidity-task) added by orchestrator ruling after the Epic 14 integrate-forward; status reset to draft for re-plan 3.

- 2026-12-08 (lead): orchestrator rulings on DW-412 (b, with two conditions) and the write-failure tests (moved to 12.2); spine 'Decision call path' amended; status reset to draft for a re-plan.

## Review Triage Log

### 2026-12-08 — Review pass
- verdicts: 15 findings — high 0, medium 2, low 11, false 2, maybe-false 0
- findings:
  - `[medium]` `[defer]` (blind, edge, verification-gap, intent) the 4-line cap does not bound the rendered effect, so "always fits" is not guaranteed — real for an over-long name or money; spec decision (b) accepts the line count; a stack test or catalog length rule is the follow-up (deferred, unverified).
  - `[low]` `[patch]` the items.py docstring claims the effect "always fits" — reworded to state the arithmetic and that the cap counts lines only.
  - `[low]` `[patch]` PressTest header says 1,013 characters, the test asserts 1,005 — header corrected.
  - `[low]` `[patch]` verification-gap: no `mutation:` lines for the Log, Fill, executor-refused, still-workflow, live-record and PressTest store-half tests — a fresh subagent applied each mutation on s124, saw red, reloaded the original; six lines added to Verification.
  - `[false]` `[reject]` (blind) a value that rounds to zero is refused as negative — `-0.00` is a valid money string that `AmountShownOf` (no sign) would refuse at the API, so refusing it at detect is the intended rule and the test says so.
  - `[low]` `[reject]` (blind, edge) Flow/Approve.cls header still describes the oldest-record binding — the spec forbids editing Approve.cls; ledger entry DW-478 (burndown) owns it.
  - `[low]` `[reject]` (blind) contract/decisions.json has no maxItems 4 or non-negative amount — the spec's Never list forbids changing the contract.
  - `[low]` `[reject]` (blind) `Failed` couples to the marker text by `$Replace` — Decided in-stage (c): a shared helper would sit outside the grant; mirrors `KindError`.
  - `[medium]` `[reject]` (blind, edge) `NamedPress` counts a stale pending record named by an earlier call and refuses the Approve — by design: the spec's Residual (accepted by ruling 1) and ruling condition 1 forbid picking one of several; it fails safe.
  - `[low]` `[reject]` (blind, edge) kpis.test.sh depends on python3 and a numeric time_total — the spec's own task asks for the python comparison; curl always writes a numeric time_total.
  - `[low]` `[reject]` (edge) PressOf does not re-check the id against command and uid — the spec states PressOf is unchanged with a PressId, as Confirm; the sender (`NamedPress`) checks with `Pending`.
  - `[low]` `[reject]` (edge) a SQL fetch error after the first rows of `NamedPress` is not caught — theoretical: no user-reachable path shown.
  - `[low]` `[reject]` (edge) stored negative amounts from before the change — no kind served one (Decided in-stage (a)); the next detect refuses it.
  - `[low]` `[reject]` (verification-gap) the negative-amount test checks the uid and field only — a recorded mutation turns it red for all three amounts; not worth the extra assertion.
  - `[false]` `[reject]` (intent-alignment, 12 descriptive readings) the audit prescribes nothing; its divergences (A: effect only, C: stricter `PressOf`, scope extras in kpis.test.sh and Ticks swaps) are the spec's own rulings and the DW-479 grant.

## Design Notes

**DW-479 added to this story (orchestrator ruling, Planner, 2026-12-08; a condition of Epic 14's merge):** (1) diagnose `ChangesTest`'s two hosted failures (run 48119192669) first; if the whole-second clock is the cause, move its deadline timing (from line 564) onto `Core.Clock.Ticks()`. (2) Sweep: find EVERY test that times a deadline or a bound with the whole-second clock (`Press.Seconds()`, `$Horolog` seconds, `Clock.Now` differences) in `src/OcuDocket/Test/**` and `ci/tier2`, `ci/tier3` scripts, and move each to `Ticks()` in this story; list every test changed in this spec; a test class held by another open epic goes to the lead as an escalation (list it). (3) `humidity-task.test.sh`'s hosted failure (a recorded storm warning left `failed`): show it is a cascade from `ChangesTest` or `ExecutorTest`, or record it as a new ledger entry for the lead to file (owner burndown). The install flakes DW-311 and DW-469 are NOT this story's (Epic 17). Re-plan around this (status reset to draft); the DW-412 (b) design and the rest of the plan stand.

**Orchestrator rulings (2026-12-08, logged at feature 5f0ddecd, category decide):**
1. DW-412: option (b). `Product/Analysis.cls` `Decided` finds the `CompleteCall` whose `Target` is a press record that `Pending` accepts for that command and uid, and puts that press id on the command; `PressOf` then matches by id, as Confirm does. Condition 1: never order by a message ID or a row ID (AD-13); select by the pending state of the press record; more than one candidate refuses `not-open` rather than picking one (the per-uid lock should make it exactly one); add a test for that refusal if it can be forced, or say here why not. Condition 2: the lead has added the sentence to the spine row 'Decision call path' [AMENDED 2026-12-08, Story 12.4, orchestrator ruling (DW-412 b)]; it supersedes Story 10.5's ruling 2 (oldest pending). `Approve.cls`'s stale class doc is a ledger entry owned by burndown: do NOT edit `Flow/Approve.cls`.
2. E10 A-5 write-failure tests (failed `RecordSettled` / `RecordConfirmed`): moved to Story 12.2 (after Epic 13 merges, with a one-line seam each in `Flow/Approve.cls` and `Flow/Confirm.cls`). This story covers every other failure branch as planned.
3. The rest of the plan stands: the effect cap, no negative amounts, the coded-error marker strip, `Analysis.Report` inside a Try.

**For classification (resolved by the rulings; the matrix cites these numbers).**
1. DW-412: ruling 1, option (b), as the Analysis, Action and Press tasks state. Condition 1 is met: `NamedPress` filters by `Pending` and reads the rows unordered; the more-than-one refusal is forced in AnalysisTest by planting two `CompleteCall` rows of one issue naming two pending records (the per-uid lock prevents it through the API, so the chain cannot reach it). The refusal is made by the change item (`PressOf`, empty PressId), so the Approve still goes out and `DecisionStopTest`'s one `not-open` warning holds.
2. Settle and confirm write failures: ruling 2, moved to Story 12.2.

**Decided in-stage:**
- (a) F-11: refuse a negative option or job amount in `items.py`; allowing it would change the contract's `amountShown` pattern (not this story's); no kind serves one.
- (b) AC 1: the cap counts lines (`EFFECT_LINES` 4): `items.py` cannot see the rendered names. PressTest pins the worked maxima at the store.
- (c) F-9: copy `KindError`'s one-line replace into `Failed` (Rule 2): a shared helper would go in `Api/CodedError.cls` or `Reconcile.cls`, outside the grant.
- (d) F-8: the `AwaitAction` tests are Approve's only (a job has no workflow, AD-19); the "still workflow" test waits the real `ActionWithin` (20 s, under the deadline cap of a fresh press).
- (e) DW-412: `NamedPress` matches the issue only, not `OptionNumber`: the ruling names command and uid; the issue is the per-uid lock's call. Duplicate rows of one target count once.
- (f) DW-412: the more-than-one warning is written by `Decided` and never holds `not-open`; zero candidates writes nothing of its own (the change item's refusal is the warning).
- (g) F-12: `IssueStatus` is an instance method in both classes because the probe's switch is a property; the two are seams of unrelated classes, not a copy to unify.
- (h) DW-479: a lower bound on a product timeout that the product counts in whole seconds is the timeout less 1 under Ticks (the product can end just over N-1 true seconds after it starts). ChangesTest's `>= 2` for 3 s and PressTest's `>= 1` for 2 s already are; ApproveTest S10 becomes `deadline - outside - 1`. Upper bounds keep their numbers; none is tightened.
- (i) DW-479: S11 crosses processes, and AD-3 forbids recording a Ticks reading. So `SlowSource` measures its own hold in its process (`Ticks()` before the `Hang`, `Press.Since` after) and writes only that duration to `^OcuDocket.Test("approve", "slowHeld")` (a scratch figure killed by the test's cleanup, like the durations ExecutorTest logs); `slowStart`/`slowEnd` go. The test asserts `slowHeld >= Budget + Timeout - 2` (bound unchanged); the slow reconcile is still queued before the press, so its hold covers the Approve's wait.
- (j) DW-479: the scripts' poll ceilings (S16-S18 below) are not moved: they time no product deadline or bound, their verdict comes from the state polled, and 1 s of a 60 to 300 s ceiling changes no verdict; `$EPOCHREALTIME` would also need bash 5 where the scripts may run under bash 3.2 (inference).
- (k) DW-479: ApproveFlowTest's `raise_seconds`, `reconcile_seconds`, `two_withdrawals_seconds` (L553-585) are logged figures, never asserted, and the class is Epic 13's: not moved, not edited.

**DW-479 diagnosis (analysis, inference until the measured step).**
- Run 48119192669 (commit 3c328141, branch `ci-check/epic14-run-2`) failed 2 of 834 methods: ONE in `ChangesTest` and ONE in `ExecutorTest` (the ledger's "ChangesTest (2 methods)" misreads the summary line). `ci/tier.sh` prints no method names and the run kept no unit-test artifact, so the ChangesTest method is unknown.
- ExecutorTest: 3c328141 predates Story 12.5; its `Test172...` still asserted `putBack < 5` on whole seconds (`ExecutorTest.cls` L545/L555 there): run 13's known red, fixed on this branch by 12.5.
- ChangesTest: a whole-second difference of two readings is never more than the true time rounded up, so it cannot turn a true pass into a red on an inclusive whole-number upper bound (`<= 5`, `<= 2`), and it reads `>= 2` whenever the true time exceeds 2 s. A red at L569/598/670/700 therefore means the true time crossed the bound: `Press.TimeLeft` (whole seconds) gives the product up to about 1 s more than its deadline, plus a starved CPU's overhead in `CreateService`, `SendRequestSync`'s timeout and `Answer` (inference). The Ticks move makes the figure honest and printed; it is the fix only if the measured step names a whole-second reading.
- **DW-479 decision rule** (implement, after the measured step): (1) the red is a whole-second reading → the Ticks move is the fix; record it. (2) A true time over a product promise (`Run` "within the Deadline plus 2 seconds") → record the figure and add a `deferred:` item naming `Flow/Press.cls` `TimeLeft` (not granted; a promise is never loosened in a test); do not edit `Flow/Press.cls`. (3) Another assertion (not timing) → record method, assertion and cause as a `deferred:` item. (4) Not reproduced in 3 runs → record that and the figures printed; the analysis stands as inference. The sweep is done in every case.
- **DW-479 diagnosis (measured, 2026-12-08, `s124` from an unchanged HEAD f1fe7c4c, its IRIS container capped with `docker update --cpus 0.6`, NanoCpus 600000000 confirmed):** `ChangesTest` run 3 times, one class call each: all 3 runs "All PASSED", 0 failed methods, so "not reproduced in 3 runs". The whole-second figures it printed were the same in every run: no-outcome 3 s deadline `Run` 3 (bound `<= 5`), not before its own deadline 3 (bound `>= 2`), lookup waited its deadline 3, gate item off 0, deadline 0 answered at once 0. `ExecutorTest` once under the same cap: All PASSED. Decision rule branch (4): the analysis above stands as inference; the sweep is done regardless. The 3 s figures are the true time rounded up by the whole-second clock, which is the reading the Ticks move replaces.
- For the lead: `ci/tier.sh` (not in this story's grant) should print each failed method and assertion, so the next hosted red names itself.

**DW-479 sweep table** (every whole-second timing found; no file below is changed on `OCD-epic13`, `-15`, `-16`, `-17` or `-18`, so none is escalated):

| Row | File | Method (lines) | Times | Bound: now → new |
| --- | --- | --- | --- | --- |
| S1 | ChangesTest | `TestAPressWithNoOutcomeByItsDeadline...` (564-569) | Run to no-outcome, 3 s deadline | `<= 5` → same, Ticks |
| S2 | ChangesTest | same (570) | not before its deadline | `>= 2` → same, Ticks (h) |
| S3 | ChangesTest | `TestAPressWhoseCommandCannotBeSent...` (593-598) | Run with the gate item off | `<= 5` → same, Ticks |
| S4 | ChangesTest | `TestAPressWithNoTimeLeftSends...` (658-670) | Run with deadline 0 | `<= 2` → same, Ticks |
| S5 | ChangesTest | `TestAPressWhoseLookupUsesUpItsDeadline...` (696-700) | Run behind a busy item | `<= 5` → same, Ticks |
| S6 | ChangesTest | same (701) | the lookup waited its deadline | `>= 2` → same, Ticks (h) |
| S7 | PressTest | `TestAwaitReturnsAtOnce...` (262-265) | Await waits out about 2 s | `>= 1, <= 4` → same, Ticks beside `start` |
| S8 | PressTest | same (267-270) | Await returns at once | `<= 1` → same, Ticks beside `start` |
| S9 | ApproveTest | `TestAnApproveQueuedBehindTheSlowestReconcile...` (345-357) | press to applied | `< deadline` → same, Ticks beside `started` |
| S10 | ApproveTest | same (359) | wait cut at deadline less OutsideWait | `>= deadline - outside` → `- 1` (h) |
| S11 | ApproveTest | same, XData `SlowSource` (87-90, 358) | slow reconcile held the item | `>= Budget + Timeout - 2` → same, on `slowHeld` (i) |
| S12 | ApproveTest | `TestAnApproveWhoseIssueHasLeftTheWorkflow...` (376-386) | time outside the wait | `< outside` → same, Ticks beside `started` |
| S13 | StripAreaTest | `TestConfirmWhileTheInstanceIsNotReady...` (376-386) | Confirm POST answers at once | `< 10` → same, Ticks |
| S14 | DecisionsAreaTest | `TestApproveAnswersAtOnceWhen...` (535-545) | Approve POST answers at once | `< 10` → same, Ticks |
| S15 | `ci/tier2/kpis.test.sh` | GET /v1/kpis (98-102, 161) | one call | `-le 20` → same, curl `%{time_total}` |
| S16-S18 | tier2 `executor`, `log`, `status`, `lots`; tier3 `settled-reset`, `remove-expired-stock`, `listed-install` | wait loops on `$SECONDS` | poll ceilings 60-300 s | not moved (j) |

Not timings (kept): instants and the test offset (WeatherTest, HumidityTest, ReconcileRulesTest, FeedHealthTest, Humidity*Test, FailTest, CandidateReconcileTest, Tier3 ReconcileTest, DecisionLogTest, StatusTest, IssueKpiTest, ClockTest); `Seconds()` values fed to `TimeLeft`, `Await` or `WaitListed` (PressTest L131, L257; ApproveTest L345, L376; FailTest L421; StepOneDeclarationsTest L303); figures printed only (ApproveFlowTest (k); the scripts' `*_seconds` lines).

**humidity-task (not a cascade; a new entry for the lead to file, owner burndown).** Only `Reconcile.FailRecords`/`IsFailing` (`Reconcile.cls:409-444`) fail a humid-period record, and a listed one only when its issue is spent or no longer held (`Issues.Spent`). `ci/tier2/executor.test.sh:124` restores the stack (17:49:43Z in the log) after every unit class and before humidity-task, so neither unit-test red can carry over; `feeds.test.sh` listed the recorded warning at about 17:50:22 and humidity-task read it `failed` at 17:50:34; run 48101797741 ran the same code in those paths and passed. Proposed entry: "humidity-task flake: the recorded storm warning, listed by feeds.test.sh, is failed about 12 s later in hosted run 48119192669 (cause product: issue spent or not held; inference)"; follow-up: `IssueKpiFixture.NotListed` prints the record's cause, issue status and latest analysis status. This story does not edit it.

**Residual (inference, accepted by ruling 1):** a `CompleteCall` whose job never started leaves its named record pending; a second press on the same still-open issue then finds two and is refused `not-open`. It fails safe (no wrong bind) and needs an infrastructure failure first.

**Worked numbers (AC 1; inference except where a story fixes the figure).** A served effect line is `{"name","before":{"text","value"},"after":{…}}`: 76 characters of JSON frame plus the name, two texts and two values.
- Stop buying (Stories 12.1, 12.2): 1 line, "Value on order for covered parts" $415,894.50 to $72,437.00: 146 characters. Sentence "Done. You canceled 172 purchase order lines. Value on order for covered parts: $415,894.50 → $72,437.00.": 104 characters (the remaining-decisions sentence is served apart, not stored).
- Shipping rule (Epic 13): 1 to 2 lines per option (inference); remove expired stock (Epic 14): 1 line, sentence "Done. You confirmed "Remove expired stock". Expired stock: 5,091 units → 1,766 units.": 85 characters; pack-first (Epic 15): a list job, no Confirm effect.
- Moved: about 80 characters per KPI that moved; 9 KPIs after Story 16.1: about 721 of 4096.
- Cap: worked maxima name 80 (longest today 32), text 32 ("Wednesday, September 30, 2026" is 29), value 16: 252 per line; 4 lines with brackets and commas is 1,013 of 1,024 (inference); measured by `PressTest` on the served line shape with compact JSON: 250 characters a line, 1,005 for 4 lines, under 1,024. Sentence and moved stay far under their limits: no cap there.

**Architecture decisions:** AD-3 (as amended 2026-12-08: `Ticks()` for durations only, never recorded as a reading; DW-479), AD-4 (the press record holds the stated effect), AD-8 (U-103 conditions for `Analysis`: no product object opened after the choice; every status checked), AD-9, AD-10 (the change item ends the press that was made), AD-11 (`refused` writes nothing), AD-13 (one writer per Store table; no code depends on a row ID: `NamedPress` reads unordered and selects by pending state), AD-15 (money a decimal string), AD-19 (jobs have no workflow), AD-22. Conventions rows "Commands and presses", "Step 2a calls and the press deadline" (unchanged), "Decision call path" (as amended 2026-12-08: this story implements it).

**Integration ACs:** no new service or module. Consumes: `Flow.CompleteCall` rows and `Store.Press.Pending` (in `Analysis.Decided`), `Product.Issues.StatusOf`, `CandidateWriter`. Consumed-by: Story 12.2 (the first real kind pressed under the cap and the PressId match) and the kinds of Epics 13 to 15 (the effect cap and the amount rule at detect). Consumer integration: the tier 3 Approve chain (`ApproveFlowTest`, `DecisionFlowTest`, `approve.test.sh`) presses through the real API, `CompleteCall`, product and analysis, and must answer applied with the press record it wrote.

**Extend, don't copy:** the seams follow `ApproveTest`/`ConfirmTest` `CommandSource` switches and `AnalysisProbe`'s properties; the `workflow` issue reuses `ReconcileTest.SqlIssue`; `Pending` keeps its name and store with the new rule; the amount check builds on `_Check.money_or_none`; the Log and Fill failures reach the real `Log`/`Fill` error branches through the writer's and the store's own refusals.

**Ledger inbox:** DW-412 is the Press, Action and Analysis DW-412 tasks, AnalysisTest's forcing and `NamedPress` tests, ApproveTest (8) and (9) and PressTest's `Pending` test. DW-479 is the diagnosis task, the sweep tasks S1-S15 and the humidity-task note above. None declined. The previous plan's deferred item (Approve.cls's stale doc) is DW-478, routed to burndown by the orchestrator: not this story's.

**Footprint:** `Store/Press.cls` and `Product/Analysis.cls` by the DW-412 grants. Extensions for DW-479 (epics.md AC and the epic context's grant, orchestrator 2026-12-08; the frozen intent's "Edit only" list predates it): `ci/tier2/kpis.test.sh`, and the test classes `Test/Flow/ChangesTest.cls`, `Test/Api/StripAreaTest.cls`, `Test/Api/DecisionsAreaTest.cls` (PressTest and ApproveTest are already edited above). `python/ocudocket/items.py` and `python/tests/test_items.py` also change on `OCD-epic13` (`_Check.rows` and 8 test lines): keep this story's changes out of `_Check.rows` and add its tests as new functions, so the merge stays line-disjoint.

## Verification

**Setup:**
- Every call exports `TMPDIR=<tmp>/claude-501/s/851417473519/scratchpad` (or the stage's own scratchpad).
- Fresh tree `D` (`ocd-124`) and the class call C on stack `s124`, as in spec 10.6's Verification "Setup". Only ONE throwaway stack at a time; never a dev slot.
- DW-479 diagnosis (once, first, before any edit): `D0` = a fresh tree of the unchanged HEAD; `bash ci/stack.sh up --name s124 --from "$D0"`; `P` = the `project=` line of `bash ci/stack.sh info --name s124`; `docker update --cpus 0.6 "$(docker compose -p "$P" ps -q iris)"` (this stack's own container only); class call C for `OcuDocket.Test.Flow.ChangesTest` three times (one call each, log `"$TMPDIR/chg-cap-<n>.log"`) and `OcuDocket.Test.Flow.ExecutorTest` once; read every failed assertion line and its method from the logs; then `bash ci/stack.sh down --name s124` (the cap goes with the container) and start `s124` again from `D` for the commands below. A docker call that hangs over 10 s: stop with `## Clarification Needed` `TOOLING: docker hang`.

**Commands:**
- (loop) `python3 -I ci/layers.py check && python3 -I ci/signature.py check && python3 -I ci/clock.py check && python3 -I ci/catalogs.py check && python3 -I ci/contract.py check && python3 -I ci/steps.py check && bash ci/static-checks.sh` -- expected: exit 0.
- (loop) `bash ci/tests/python-unit.test.sh > "$TMPDIR/py.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) Slot A, compile only: `iris_server_info` on `ocudocket-slot-a` (2026.1, web 52860), then `iris_doc_load` and `iris_doc_compile` in namespace `SC` for each changed class. Expected: clean.
- (loop) `bash ci/stack.sh up --name s124 --from "$D" > "$TMPDIR/s124.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) On `s124`, one class per call: `OcuDocket.Test.Flow.ApproveTest`, `ConfirmTest`, `PressTest`, `ChangesTest`, `OcuDocket.Test.Product.AnalysisTest`, `OcuDocket.Test.Api.DecisionsAreaTest`, `OcuDocket.Test.Api.StripAreaTest` -- expected: the total equals the `Test` methods, 0 failed; the DW-479 messages print fractional seconds.
- (loop) `OCD_TIER_STACK=s124 OCD_TIER_URL=<url> OCD_TIER_ROOT="$D" bash ci/tier2/kpis.test.sh > "$TMPDIR/kpis.log" 2>&1; echo rc=$?` -- expected: rc=0, the GET's figure printed with fractions; then `bash ci/tests/kpi-one-reader.test.sh` -- expected: exit 0.
- (loop) `rg -n 'Flow\.Press\)\.Seconds\(\)|\$SECONDS' src/OcuDocket/Test/Flow/ChangesTest.cls src/OcuDocket/Test/Api/StripAreaTest.cls src/OcuDocket/Test/Api/DecisionsAreaTest.cls ci/tier2/kpis.test.sh` -- expected: no output (S1-S6, S13-S15 moved); PressTest and ApproveTest keep only the `start`/`started` lines fed to `Await`/`TimeLeft`.
- (loop) On `s124`, one class per call: `OcuDocket.Test.Tier3.Flow.ApproveFlowTest`, `DecisionFlowTest`, `DecisionStopTest`, `ConfirmFlowTest` -- expected: 0 failed (the real chain binds its press through `NamedPress`).
- (loop) `OCD_TIER_STACK=s124 OCD_TIER_URL=<url> OCD_TIER_ROOT="$D" bash ci/tier3/approve.test.sh > "$TMPDIR/approve.log" 2>&1; echo rc=$?`, then the same for `confirm.test.sh` -- expected: rc=0.
- (once) Full regression on `s124` after `bash ci/stack.sh restore --name s124`: one call for each class and script that `bash ci/tier.sh 2 --list` prints, then a restore, then the same for `bash ci/tier.sh 3 --list` -- expected: every total equals its `Test` methods, 0 failed, scripts rc=0.
- (once) `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done`, then the same for `[n-z]*` -- expected: no RED line.
- (once) `bash ci/stack.sh down --name s124` -- expected: gone from `ci/stack.sh ls`.

**Shared surfaces:** `Store.Press.Pending`'s signature and rule (PressTest, `Analysis.NamedPress`); `PressOf`'s rule (every ApproveTest test: `Approve(uid, optionId, id)`; the tier 3 Approve chain; `DecisionStopTest`'s one `not-open` warning); the `CommandSource` of ApproveTest and ConfirmTest; `AnalysisProbe`; planted `OcuDocket_Flow.CompleteCall` rows (AnalysisTest removes its own by issue uid); the item interface (`EFFECT_LINES`, the amount rule: `test_items.py` and every plug-in's tests); the class docs of `Action`, `Press` and `Analysis`; the DW-479 assertion messages (now fractional; no script parses them); the strings of `kpis.test.sh` that `kpi-one-reader.test.sh` mutates; `^OcuDocket.Test("approve", "slowHeld")` replaces `slowStart`/`slowEnd` (ApproveTest only). Every test added or changed passes on a fresh environment, in either order.

**Planned mutations (Rule 19).** ObjectScript: load the mutated class over the stack's copy, then reload the original; Python: a scratch copy. Never edit the tree.

| Mutation | Red test |
| --- | --- |
| `EFFECT_LINES` check removed (AC 1) | test_items 5-line tests |
| Negative amount accepted (F-11) | test_items negative-amount tests |
| Marker not stripped in `Failed` (F-9) | ApproveTest (6), ConfirmTest coded-reason test |
| `IssueStatus` call outside the Try in `Report` (F-12) | AnalysisTest poll-throws test |
| `AwaitAction`'s Catch removed (F-8) | ApproveTest (5) |
| `Decided` leaves `PressId` empty (DW-412) | AnalysisTest forcing test |
| `NamedPress` takes the first of two candidates (ruling condition 1) | AnalysisTest two-candidate test |
| `PressOf` binds the first outcome-less record of the uid when no PressId (DW-412) | ApproveTest (9) |
| `Pending` ignores the uid (DW-412) | PressTest `Pending` test |
| `Hang 2.5` before `Quit ..Answer(press)` in `Flow.Press.Run`, loaded over the stack's copy, then reloaded (DW-479) | ChangesTest S1 (`<= 5`), its message printing the fractional time |

**Mutations run (Rule 19; each loaded over `s124`'s copy of the class, the named test run alone, red observed, the original reloaded; the tree was never edited, Python mutations ran on a scratch copy):**

- mutation: `EFFECT_LINES` check removed (AC 1) -> `test_an_option_and_a_job_take_effect_lines_up_to_the_cap_and_refuse_one_over` red for kinds and jobs.
- mutation: negative amount accepted (F-11) -> `test_a_negative_option_or_job_amount_is_refused_and_zero_and_none_are_kept` red for option and job, three amounts each.
- mutation: marker not stripped in `Failed` (F-9) -> `ApproveTest.TestACodedReasonOnTheFailedPath...` and `ConfirmTest.TestACodedReasonOnTheFailedPath...` red (outcome code and record code).
- mutation: `IssueStatus` read before the Try in `Report` (F-12) -> `AnalysisTest.TestAStatusPollThatThrows...` red (the throw escapes).
- mutation: `AwaitAction`'s Catch rethrows (F-8) -> `ApproveTest.TestAnApproveWhoseStatusReadThrowsWarnsAndStaysApplied` red (outcome failed, no warning).
- mutation: `Decided` puts an empty `PressId` (DW-412) -> `AnalysisTest.TestTheApproveCarriesTheRecordTheCallOfItsIssueNamesAndNeverAStaleOne` red.
- mutation: `NamedPress` takes the first of two candidates (ruling condition 1) -> `AnalysisTest.TestNamedPressCounts...` ("two pending records are two, and no id is given") and `TestTwoPendingRecordsNamedByTheCalls...` red. `Decided` sends `NamedPress`'s id as it is, so both tests see the mutation.
- mutation: `PressOf` binds the first outcome-less record of the command and uid when no PressId (DW-412) -> `ApproveTest.TestAnApproveNamingNoPressIsRefused...` red.
- mutation: `Pending` ignores the uid (DW-412) -> `PressTest.TestPendingIsTrueOnlyForTheRecordNamed...` red ("a record that rests on another uid is not a match").
- mutation: `Hang 2.5` before `Quit ..Answer(press)` in `Flow.Press.Run` (DW-479) -> `ChangesTest.TestAPressWithNoOutcomeByItsDeadline...` red with the figure `5.516 s` printed.
- mutation: `Action.Log` ends the command when the writer refuses the entry (`$$$ThrowStatus(sc)` after the error log; one mutation of `Flow/Action.cls`, so it serves both) -> `ApproveTest.TestALogThatFailsAfterTheApply...` and `ConfirmTest.TestALogThatFailsAfterTheApply...` red (outcome not applied, candidate not settled or confirmed, no sentence on the record).
- mutation: `Action.Fill` ends the command when the store refuses the fill (`$$$ThrowStatus(sc)` after the error log; one mutation of `Flow/Action.cls`, so it serves both) -> `ApproveTest.TestAFillThatFailsAfterTheApply...` and `ConfirmTest.TestAFillThatFailsAfterTheApply...` red (outcome not applied, the sentence assertion).
- mutation: the line `If result = "refused" Quit sc` removed from `Approve.Run` and from `Confirm.Run` (a refused executor result then takes the failed path), each loaded over the stack's copy -> `ApproveTest.TestAnExecutorThatRefusesBecauseChangesStopped...` and `ConfirmTest.TestAnExecutorThatRefusesBecauseChangesStopped...` red (not refused with changes-stopped, version moved, candidate no longer open, press not ended refused).
- mutation: `AwaitAction` no longer warns when the issue still reads workflow (`If left` made `If 0`) -> `ApproveTest.TestAnApproveWhoseIssueStillReadsWorkflowWaitsActionWithinWarnsAndStaysApplied` red (the one-warning assertion); and `AwaitAction`'s loop cut to 5 polls (`1:1:5` for `1:1:(..#ActionWithin * 5)`) -> the same test red (the wait ended after ActionWithin: 2.263 s).
- mutation: `PressOf` ignores the id it is named and binds the oldest outcome-less record of the command and uid (a walk of `^OcuDocket.Store.PressD` through `Pending`, then the named id is replaced) -> `ApproveTest.TestAnApproveNamingTheLiveRecordBindsItAndLeavesTheStaleOneAlone` red (the live record not ended applied with its entry; the stale record touched).
- mutation: `Store.Press.StatedEffect` MAXLEN 1024 lowered to 512 (throwaway, loaded over the stack's copy, reverted) -> `PressTest.TestARecordHoldsTheLargestEffectACandidateMayStateAndRefusesOneThatIsLonger` red (the 1,005-character record does not save); and MAXLEN raised to 2048 -> the same test red (the 1,025-character effect is not refused by `Begin`, a record is written). Each class reloaded from the tree after its mutation; `ApproveTest` 26, `ConfirmTest` 23 and `PressTest` 16 then ran green in full on `s124`.

**QA stage (2026-12-08, throwaway stack `q124`, torn down):** every AC already had a pinning test with a recorded red; the gap was DW-412's ruling condition 1 (more than one candidate press: the Approve ends `not-open`, no pick, nothing ordered by a message or row ID). Two tests added (QA), each with its mutation observed red and the original reloaded (`git status --short` unchanged: only the two test classes differ):

- (QA) `src/OcuDocket/Test/Flow/ApproveTest.cls` `TestAnApproveNamingNoPressWhileTwoOutcomelessRecordsRestOnTheUidIsRefusedAndPicksNeither`: two outcome-less Approve records rest on the uid, the Approve names none: refused `not-open`, nothing logged, version and rows unchanged, neither record picked. ApproveTest 27 of 27 green.
- mutation: `Action.PressOf` with an empty PressId binds the first outcome-less record of the command and uid (a walk of `^OcuDocket.Store.PressD` through `Pending`) -> `ApproveTest.TestAnApproveNamingNoPressWhileTwoOutcomelessRecordsRestOnTheUidIsRefusedAndPicksNeither` red (outcome not refused, entry written, version moved, record picked).
- (QA) `src/OcuDocket/Test/Product/AnalysisTest.cls` `TestNoCodeThatPicksAPressRecordOrdersByAnIdOrWalksTheRecords`: the compiled source of `Analysis.NamedPress` and `Decided`, `Store.Press.Pending` and `Action.PressOf` holds no ORDER BY, no `$Order`, no walk of the press records by id and no message header, and `NamedPress` reads with the one constant statement and a `?` parameter. AnalysisTest 13 of 13 green.
- mutation: `ORDER BY %ID` appended to `NamedPress`'s SELECT -> `AnalysisTest.TestNoCodeThatPicksAPressRecordOrdersByAnIdOrWalksTheRecords` red ("NamedPress has no ORDER BY").
- Not covered (no way to force): `NamedPress`'s SQL-error branch (warning, count 0); the table is always there on an installed stack.

**Code review 1 (2026-12-08, throwaway stack `cr124` from the patched tree, torn down):** each mutation was loaded over the stack's copy, the class run alone, red observed, and the tree's class loaded back (checked by its definition); Python mutations ran by monkeypatch from a scratch script. The tree was never edited for a mutation.

- (CR) `AnalysisTest.TestAPendingRecordThatNoCallNamesIsNeverCarriedAndWritesNoWarning`: a pending Approve record of the decision that no call names; `Decided` sends no PressId and writes no "open press records" warning (AC 3, "with none it carries none").
- mutation: `Decided` falls back, when `NamedPress` names none, to the first pending Approve record of the candidate (a walk of `^OcuDocket.Store.PressD` through `Pending`) -> `AnalysisTest.TestAPendingRecordThatNoCallNamesIsNeverCarriedAndWritesNoWarning` red ("it carries no press id"); `TestNoCodeThatPicksAPressRecordOrdersByAnIdOrWalksTheRecords` red too.
- mutation: `Store.Press.Pending`'s guard cut to `If (id = "") Quit 0` (no empty command or uid check) -> `PressTest.TestPendingIsTrueOnlyForTheRecordNamedWhenItIsOfTheCommandAndTheUidWithNoOutcome` red ("an empty uid matches nothing, not even a record that rests on no uid").
- mutation: negative amount accepted (`_Check.amount` replaced by `money_or_none`) -> `test_a_negative_option_or_job_amount_is_refused_and_zero_and_none_are_kept` red in all six subtests, the job's now because nothing refuses it (its main cell carries the amount), not because of another rule's wording.
- Runs after the patches, on `cr124` (methods = passed, 0 failed): `AnalysisTest` 14, `PressTest` 16, `ApproveTest` 27 (still-workflow wait 21.489 s, bound 20), `DecisionsAreaTest` 23, `StripAreaTest` 14; `ci/tier2/kpis.test.sh` rc 0 (one call 0.202 s); `ConfirmTest` (header only) compiled on slot A. Local: `ci/tests/python-unit.test.sh` PASS (904), `ci/static-checks.sh` rc 0, layers/signature/clock/catalogs/contract/steps rc 0, `ci/tests/kpi-one-reader.test.sh` rc 0.

**Implementation notes (stage report; the Decided in-stage items above stand):**
- (l) U-56: `NamedPress` reads `OcuDocket_Flow.CompleteCall` with `%SQL.Statement.%ExecDirect` (privilege checked), not `%ExecDirectNoPriv`, so `python/tests/test_lots_source.py`'s fixed list of `%ExecDirectNoPriv` reads (a veto item) is unchanged. The process runs as `_Ensemble`; `AnalysisTest` and `ApproveFlowTest` run the real read.
- (m) The worked maximum measured by `PressTest` on compact JSON is 1,005 characters for 4 lines (250 a line), not the 1,013 of the inference above (74 characters of frame, not 76); both fit 1,024.
- (n) DW-479 diagnosis: not reproduced (see the measured step above); no cause in `Flow/Press.cls` was found, so no `deferred:` item for it is added by this stage. `ci/tier.sh` printing no failed method names (For the lead above) stands.
- (o) Tests changed or added for DW-479 (every row of the sweep): `ChangesTest` (S1-S6), `PressTest` (S7-S8), `ApproveTest` (S9-S12), `StripAreaTest` (S13), `DecisionsAreaTest` (S14), `ci/tier2/kpis.test.sh` (S15, `curl %{time_total}`, 3 decimals). Measured on `s124` with no cap: S1 3.004 s, S6 3.003 s, S7 2.015 s, S9 42.442 s, S11 held 35.000 s, S12 1.418 s, S13 0.010 s, S14 0.015 s, S15 0.200 s.
- (p) Class totals on `s124` (methods = passed, 0 failed): `ApproveTest` 26, `ConfirmTest` 23, `PressTest` 16, `ChangesTest` 26, `AnalysisTest` 12, `DecisionsAreaTest` 23, `StripAreaTest` 14, tier 3 `ApproveFlowTest` 4, `DecisionFlowTest` 5, `DecisionStopTest` 3, `ConfirmFlowTest` 3; `ci/tier3/approve.test.sh` and `confirm.test.sh` rc 0; `ci/tier2/kpis.test.sh` rc 0.

## Auto Run Result

Summary: the effect cap (`EFFECT_LINES` 4) and the non-negative amount rule in `items.py`; `Store.Press.Pending` matches one record by id; `Action.PressOf` refuses an Approve with no PressId and `Failed` strips the coded-error marker; `Action.AwaitAction` and `Analysis.Report` read the status through overridable `IssueStatus` methods, and `Report` wraps its poll in a Try; `Analysis.NamedPress` finds the one pending Approve record that a call of the issue names, and `Decided` puts it on the Approve (DW-412). The failure branches of Approve and Confirm are tested; the DW-479 diagnosis (not reproduced in 3 runs at 0.6 CPU) and the whole-second sweep S1 to S15 moved to `Core.Clock.Ticks()`.

Files changed: `python/ocudocket/items.py`, `python/tests/test_items.py`, `src/OcuDocket/Api/Area.cls` (doc), `Flow/Action.cls`, `Product/Analysis.cls`, `Store/Press.cls`, `ci/tier2/kpis.test.sh`, and the tests `Test/Flow/{ApproveTest,ConfirmTest,PressTest,ChangesTest}.cls`, `Test/Product/{AnalysisProbe,AnalysisTest}.cls`, `Test/Api/{StripAreaTest,DecisionsAreaTest}.cls`, and this spec. Footprint extensions: `ci/tier2/kpis.test.sh`, `Test/Flow/ChangesTest.cls`, `Test/Api/StripAreaTest.cls`, `Test/Api/DecisionsAreaTest.cls` (the DW-479 grant).

Review: 0 high; patches applied 3 (docstring wording, PressTest header figure, six missing mutation lines); deferred 1 (the cap counts lines only, medium, unverified); 11 rejected with the reasons in the Review Triage Log. Follow-up review recommended: false (no patched high, one patched medium or fewer).

Verification: (loop) layers, signature, clock, catalogs, contract, steps and `ci/static-checks.sh` rc 0 after the patches; `ci/tests/python-unit.test.sh` rc 0. (once) `ci/tier.sh 2`: PASS 86 classes, 869 methods, 15 scripts; `ci/tier.sh 3`: PASS 10 classes, 72 methods, 5 scripts (both run before the docstring and header patches, which change no behavior); `ci/tests/*.test.sh` sweep: no RED; `s124` and the tier stacks are down. Mutations: sixteen recorded under Verification, each red then reverted.

Residual risks: for the lead, file the humidity-task entry from Design Notes (owner burndown; recorded as DW-481 in the spec history), and `ci/tier.sh` should print failed method names (it does now print RES lines per its header; the DW-479 diagnosis could not name the hosted red). `NamedPress` uses `%ExecDirect` with privilege checking (Design Notes (l)).

Status: done
Blocking condition: none
