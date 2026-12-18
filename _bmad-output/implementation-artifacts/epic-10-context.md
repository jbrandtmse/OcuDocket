# Epic 10 Context: Approve and Confirm, applied all or nothing and logged

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Epic 10 is the server side of build step 2a. Epic 11 built the screen side beside it, and both work to the contract Epic 9 fixed. An Approve or a Confirm from any channel (Sam's screen, the MCP server, the API) goes through the product's issue flow or the change item. It applies its action through the product's data API in full or not at all, is refused on anything no longer open, and leaves a decision log entry with who, when, the channel and the effect before and after. The epic owns:

- the executor and the change journal
- the decision half of the analysis process and the `OcuDocket Workflow` item
- press handling for Approve and Confirm
- the decision log, with its copy of each settled decision
- the `Decisions`, `Strip` and `Log` calls
- the reconcile's bounds, which keep every open item in step with every action

Every later decision kind and job (Epics 12 onward) only adds a plug-in on top of this.

## Stories

- Story 10.0: Epic 9 Deferred Cleanup (done)
- Story 10.1: Apply a change plan all or nothing through the executor and its journal (done)
- Story 10.2: Keep the decision log, with the copy of each settled decision (done)
- Story 10.3: Raise each decision through the product's issue flow, ready to decide (done)
- Story 10.4: Serve the decision list, one decision, its rows and the strip (done)
- Story 10.5: Approve a decision, applied all or nothing and logged (done)
- Story 10.6: Confirm a job through the change item (done)
- Story 10.7: Keep every open item in step with every action, and settled items settled (done)
- Story 10.8: Epic 9 deferred cleanup, part 2: the on-time members and the repeat install (done)
- Story 10.9: Settled items stay settled until a reset, the README says there is no Undo, and the issue flow's comment is capped

## Requirements & Constraints

- **All or nothing.** An action completes in full or leaves the data as it was. A failed put-back sets changes-stopped, and every command from a person is then refused on every channel until a restore. A failed or not-put-back log entry is written after the rollback, never inside it, and no applied change is left without its entry.
- **Refusals.** A press on anything not open (settled, confirmed, failed, withdrawn, approved elsewhere, in flight) or whose amount shown no longer holds is refused `not-open` (409). It leaves no press record and changes or logs nothing. A failed press is a 200 with `outcome: failed`. A press has one 45 s deadline, after which it answers `no-outcome` (503).
- **Settled stays settled (10.9, FR-11, AD-27, DW-430).** None of these comes back before a restore, even when a later action makes its kind's condition true again:
  - a decision that was settled (by any option, leave-as-is included), withdrawn or failed
  - a job that was confirmed, withdrawn or failed

  After a restore each is back as on a fresh install: open, listed and with its capture-time issue.
- **DW-429 (10.9).** A test at unit or tier level, using the test-only kind and job, shows each of those states back open and listed after `reset.sh`. Today only the recorded storm warning is covered, by `ci/tier3/listed-install.test.sh` check iii. The browser case is DW-422 (Story 19.4), not this epic's.
- **No Undo (10.9, FR-34).** No call, command or screen offers Undo, and leave-as-is logs "Recorded". 10.9 adds its own file under `docs/readme/`, beside `35-decisions.md`, saying plainly that there is no Undo and that an approved decision stands until a reset.
- **The `completeissueworkflow` comment (10.9, DW-431).** `Product/Issues.Complete` caps any comment at 512 characters, and a test pins the cap. The reported failure is that a longer comment answers HTTP 500 although the decision is applied, and `closeissue` then answers 200 and leaves the issue open. On an error answer, the call reads the issue state again and treats an applied decision as success. `Api/DecisionsComplete` passes no comment today. Never file this on the external tracker.
- **Feed doc fix (10.9, DW-406).** This is a one-line fix to step 4 of the `Flow/Feed.cls` class doc. It should say that the prune runs only after successful writes, that it keeps feed events, and that Story 20.5's `PruneForecasts` does the forecast prune. Epic 20 has merged, so `Feed.cls` is free to edit.
- **Tests.** The executor, journal and API reads are tier 2. Presses are tier 3 (`ci/tier3/approve.test.sh`, `confirm.test.sh`), using the test-only decision kind and job, which only the test configuration loads. Test stacks come only from `ci/stack.sh`, with the weather source pinned to the stand-in or `https://weather-source.invalid`.

## Technical Decisions

- **Documented calls only.** A decision is taken only through `completeissueworkflow` and withdrawn only through `closeissue`. Only `OcuDocket.Product` calls the product (the AD-1 scan), and no layer writes an `SC_` table. `OcuDocket.Product.Analysis` is the one class that names `SC.Core.Util.IssueUtil`, and it calls only `WorkflowActionStatus`.
- **Press path.** The `Decisions` area sends `CompleteCall` through the gate, and a job of the change item makes the one `completeissueworkflow` call. Confirm never calls it. `OcuDocket.Flow.Action` holds the steps a press shares, and `Flow.Approve` and `Flow.Confirm` extend it. The only writer of the log is `OcuDocket.Store.DecisionLog.Write`, which is called only from `Flow.Action`.
- **One writer for each thing.** `CandidateWriter` alone writes a candidate's state, `issueUid` and `listedAt`. `Store.State` owns the change number and changes-stopped. The reconciler alone calls `kpiissues`, `runissueanalysis` and `closeissue`.
- **Why a settled item stays gone.** A candidate's uid is `<kind>__<subject>`, and a row that is settled, withdrawn or failed is never written again. `kpiissues` never raises a closed record's issue again (E-45).
- **Restore (AD-12).** A reset restores the copy saved at install, which was captured after every candidate was listed. `reset.sh` is the only writer of the `restore` flag, and nothing inside the instance starts a restore. "Back after a restore" is a property of the saved copy, not of code that raises items again. A restore also empties the decision log and leaves nothing waiting in the product.
- **Reconcile bounds (from 10.7).**
  - The reconcile catches errors per kind in steps 1 and 3 to 6, so one kind's error never stops the others. A step 2 cube error still stops the run.
  - After `Budget` = 8 s it starts no further kind's work. The next run starts with the first kind left.
  - A kind that keeps failing warns at most once every 600 s.
  - The memory is the change item job's private global.
  - Two withdrawals in one reconcile are measured in the addendum as E-144: both issues are closed through `closeissue` with nothing left waiting.
- **Constant SQL text.** Every `%ExecDirectNoPriv` read takes literal SQL text written in ObjectScript. The allow list in `python/tests/test_lots_source.py` stays exact by file and count.
- **Open on the burndown, not 10.9's:** DW-412, DW-417 and DW-418.

## Cross-Story Dependencies

- **10.9 is the last story.** Epic 10 merges after it (ruling U-130).
- **Moved out of Epic 10:**
  - Story 10.10 (DW-363, the seven reads that still take non-constant SQL text, and DW-419, the Approve's progress line measured on the real screens) is now part of Story 17.1.
  - The minimum-days recompute check is now Story 16.2's.
- **The Flow classes are Epic 10's to edit.** That includes `Changes`, `Reconcile`, `Reconciler`, `Recompute` and `Feed`, since Epics 7 and 20 have merged.
- **Other epics.**
  - Epic 11, the screen, is merged.
  - Epic 17 adds the log views.
  - Epic 22 adds the shape of the log's `record` block without editing any Epic 10 file.
  - Epics 12 to 15 add kinds and jobs as plug-ins only.
