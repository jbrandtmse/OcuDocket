---
title: 'Check the recompute''s status before a minimum-days change states its figures'
type: 'bugfix'
created: '2026-12-13'
status: 'done'
baseline_revision: '2ce160754f29dde6e84192b94cf5964173e66591'
baseline_commit: '2ce160754f29dde6e84192b94cf5964173e66591'
review_loop_iteration: 0
followup_review_recommended: false
context: []
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** `OcuDocket.Flow.MinimumDays.Run` calls `RecomputeAfter(context)` and drops its status (`src/OcuDocket/Flow/MinimumDays.cls:87`). When the recompute fails, the cube of the shippable stock keeps its last build, the after-read still runs, and the change answers "applied" with a sentence such as "Shippable stock: 53,123 units → 53,123 units" that the change did not produce (DW-691, Epic 16 retro item 1, FR-11).

**Approach:** Option (a): keep the status of `RecomputeAfter`, and when it is an error skip the after-read, so the entry, the press record and the answer state the minimum days alone (the existing `log.effect.line` branch of `EffectOf`) with no figure moved. The change stays applied. A red-first test forces the recompute to fail inside the real `RecomputeAfter`.

## Boundaries & Constraints

**Always:** The change stays applied when only the recompute failed (outcome `applied`, changed 1, the setting reads the new value). The answer's sentence and the entry's effect come from the existing catalog keys through `OcuDocket.Text` (AD-15); the entry is written by `Log` and the record filled by `Fill` (AD-13). The failure stays logged in the event log by `Action.RecomputeAfter`. The red of the new test is observed on the unfixed code before `MinimumDays.cls` changes. US spellings.

**Never:** Edit `src/OcuDocket/Flow/Action.cls` (held by Epic 33), `Approve.cls` or `Confirm.cls`. Add a second plan or any put-back path (AD-11: the executor is the only code that puts back). Add a catalog key, a contract field, or any change under `contract/`, `src/OcuDocket/Api/` or `web/`. Run tests on a dev slot.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Recompute succeeds | 21 → 14, `RecomputeAfter` returns OK | Unchanged: sentence "Minimum days: 21 → 14. Shippable stock: X units → Y units.", entry with 2 figures, the KPI among the moved figures | No error expected |
| Recompute fails (DW-691) | 21 → 14, `Recompute` returns an error inside the real `RecomputeAfter` | Area answer 200 `applied`, sentence "Minimum days: 21 → 14.", `moved` empty; entry `done`, effect the same sentence, 1 figure (the minimum-days line), no "Shippable stock"; press record Sentence the same, Moved `[]`; setting reads 14; after-read not run | Event log holds one "The recompute after the command failed" line; a reconcile is still queued |
| Recompute OK, reconcile not queued | `RecomputeAfter` returns the reconcile's error | Same as "Recompute fails": minimum days alone (same branch) | Event log "The reconcile after the command was not queued" (existing) |
| Before-read fails | existing `figuresFail` seam | Unchanged: minimum days alone | Existing |
| Set fails | existing executor fault seam | Unchanged failed path (`Fail`) | Existing |

</intent-contract>

## Code Map

- `src/OcuDocket/Flow/MinimumDays.cls` -- the command. `Run` lines 87-97: `Do ..RecomputeAfter(context)` then the after-read `If $$$ISOK(read) { Set read = ..Figures(context, .after) ... }`. `EffectOf` (line 153) and `StockLine` (line 143) already give the minimum days alone and no stock line when `after` is `""`. Class doc comment lines 16-23 describe step 4 and the sentence: update them to name the failed recompute. NOT held.
- `src/OcuDocket/Flow/Action.cls` -- HELD, read only. `RecomputeAfter` (line 209) calls `..Recompute(context, .queued)` (line 228), logs "The recompute after the command failed: ..." on error, queues a reconcile when none was queued, and returns the error. `MovedOf` (line 95), `Fill` (line 270).
- `src/OcuDocket/Test/Flow/MinimumDaysTest.cls` -- tier 2 class. XData `CommandSource` (line 44) generates the test command `OcuDocket.Test.Flow.ZzMinimumDaysCommand` (a subclass of MinimumDays) with fault seams under `^OcuDocket.Test("minimumDays", ...)`; `Clean` kills `^OcuDocket.Test`. Patterns: `TestAChangeWhoseKpiReadFailsStatesTheMinimumDaysAlone` (line 605), `TestTheAreaAnswersAChangeWhoseSetFailsAsFailed` (line 591: the area's `Pressed` through `Capture.Call` with `..#Command`), `TestTheAreaWritesThePressRecordWithTheOldValueAndTheStatedEffect` (newest press row by `Command = ?`), `TestAChangeTo14IsAppliedLoggedAndEveryFigureFollows` (reconcile mark and `RecomputeTest.Settle`). 13 Test methods today.
- `src/OcuDocket/Test/Flow/ApproveTest.cls` -- HELD, read only. Its `CommandSource` overrides `ClassMethod Recompute` with a `recomputeFail` node (lines 75-82); `TestARecomputeOrAKpiReadThatFailsAfterTheApplyLeavesTheOutcomeApplied` (line 949) proves the override is reached through the real `RecomputeAfter` and that a reconcile is still queued.
- `src/OcuDocket/Test/Flow/RecomputeTest.cls` -- helpers `LogMark()` (line 412), `Logged(mark, text)` (line 420), `Settle(mark)`.
- `src/OcuDocket/Test/Flow/ChangesTest.cls` -- helpers `LastHeader()`, `SentSince(mark, class)`.
- `src/OcuDocket/Api/Settings.cls` -- `Pressed(old, new, class)` (line 139) answers `PressAnswer` from the press record when its outcome is applied or failed. Unchanged.
- `src/OcuDocket/Ops/ShippableStockKpi.cls` -- the figure is the cube's last build, so a failed recompute leaves it at the old days (why the after-read is stale).
- `src/OcuDocket/Test/Tier3/Flow/MinimumDaysFlowTest.cls`, `src/OcuDocket/Test/Api/SettingsAreaTest.cls` -- shared-surface classes, unchanged, run as regression.

## Tasks & Acceptance

**Execution:**
1. `src/OcuDocket/Test/Flow/MinimumDaysTest.cls` -- in XData `CommandSource`, add `ClassMethod Recompute(context As OcuDocket.Core.Context, Output queued As %Boolean) As %Status` that sets `queued = 0` and returns `$$$ERROR($$$GeneralError, "The recompute is made to fail.")` when `$Get(^OcuDocket.Test("minimumDays", "recomputeFail"))`, else `Quit ##super(context, .queued)` (the ApproveTest pattern). Add `Method TestAChangeWhoseRecomputeFailsStatesTheMinimumDaysAlone()`: Guard; take `LogMark()` and `LastHeader()`; set the node; call the area as line 591 does (`Capture.Call("OcuDocket.Api.Settings", "Pressed", ..., 21, 14, ..#Command)`); kill the node; assert the answer `200|applied|Minimum days: 21 → 14.|0` (status, outcome, sentence, `moved` size; the arrow written as `$Char(8594)`, as `TestAChangeWhoseKpiReadFailsStatesTheMinimumDaysAlone` does, Rule 14); the setting reads 14; the newest entry `done`, effect the same sentence, `figures.%Size()` 1, and its effect does not contain "Shippable stock"; the newest press row of `..#Command`: Sentence the same and Moved `[]`; `Logged(mark, "The recompute after the command failed") = 1`; `SentSince(header, "OcuDocket.Flow.Reconcile") >= 1`; then `$$$AssertStatusOK(RecomputeTest.Settle(header))` so the queued reconcile has run before the test ends. Add a sentence on the new seam to the class doc comment. -- DW-691 red-first pin; extends the existing seam XData, adds no class.
2. Run the new test on the unfixed code (Verification step 2) and record the red: which assertions failed and what they read.
3. `src/OcuDocket/Flow/MinimumDays.cls` -- keep the status: `Set recomputed = ..RecomputeAfter(context)`; run the after-read only when `$$$ISOK(read) && $$$ISOK(recomputed)`. Update the class doc comment (step 4 and the sentence paragraph): on a failed recompute the after-read is skipped and the entry and the answer state the minimum days alone; the change stays applied. No new log line (RecomputeAfter already logs). -- DW-691 fix, smallest change.

**Acceptance Criteria:**
- DW-691: Given a change from 21 to 14 whose recompute fails inside the real `RecomputeAfter`, when the settings area's `Pressed` runs it, then the answer is 200 `applied` with the sentence "Minimum days: 21 → 14." and no figure moved, the decision log entry is `done` with that effect and only the minimum-days figure, the press record holds the same sentence and Moved `[]`, the event log names the failed recompute once, and a reconcile is still queued.
- Given the same test on the code before step 3, when it runs, then it is red on the answer's sentence and the entry's figures (the stale "Shippable stock: X units → X units" pair), and the red is recorded under Verification.
- Given a change whose recompute succeeds, when it runs, then every existing `MinimumDaysTest` method stays green (sentence with the stock pair, the KPI moved).

### Review Findings

Code review 2026-12-13 (full; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 20 raw rows, 8 entries, 5 rejected. No high, no in-story medium.

- [x] [Review][Patch] The `queueFail` seam's doc comments misdescribe it: its `QueueReconcile` replaces `Action.QueueReconcile` (so Action's "not queued" log line is not written in that test), its `Recompute` answers OK without recomputing, and RecomputeAfter calls the queue whenever the recompute queued none, also after a failed one (low; fix-risk low: comments only; in-story) [src/OcuDocket/Test/Flow/MinimumDaysTest.cls:5-15,96-102]
- [x] [Review][Patch] "Changed 1" (Boundaries: the change stays applied) is not pinned by the new tests: `Changes.Handle` answers applied whatever `changed` is, so `Set changed = 0` on a failed recompute would stay green; assert that the press record's state version moved past the one before the press (low; fix-risk low: one assertion, the change item has one job so no command interleaves; in-story) [src/OcuDocket/Test/Flow/MinimumDaysTest.cls:108-135]
- [x] [Review][Patch] Ragged wrapping and hard-to-parse wording in the new doc comments ("an error of it", lines of 160-177 characters, short leftover lines) (low; fix-risk low: comments only; in-story) [src/OcuDocket/Flow/MinimumDays.cls:16-28; src/OcuDocket/Test/Flow/MinimumDaysTest.cls:5-18]
- [x] [Review][Patch] AC 1's "only the minimum-days figure" is pinned by count, not by which figure; assert the one figure is the minimum days 21 days to 14 days (low; fix-risk low: one assertion, the pattern of `TestAChangeTo14IsAppliedLoggedAndEveryFigureFollows`; in-story) [src/OcuDocket/Test/Flow/MinimumDaysTest.cls:121]
- [x] [Review][Patch] The DW-691 tests do not check that the before-read held the shippable stock: on a stack whose KPI cannot be read, both would be green on the unfixed code; assert the KPI is readable (the class's own pattern at the invalid-value test) and that the before-read logged no failure (low; fix-risk low: two assertions; in-story) [src/OcuDocket/Test/Flow/MinimumDaysTest.cls:108-113]
- [x] [Review][Patch] "No figure moved" cannot fail on its own: neither seam rebuilds the cube, so `moved` is `[]` with or without the fix, and the realistic failure (`Recompute.Apply` answers an error after `BuildOwnCubes`, e.g. a failed write) is untested; add a `recomputeFailAfterBuild` seam (calls `##super`, then fails) and a test through the same helper (low; fix-risk low: test only, about 10 lines; in-story) [src/OcuDocket/Test/Flow/MinimumDaysTest.cls:61-67]
- [x] [Review][Patch] AC 1's clauses "the event log names the failed recompute once" and "a reconcile is still queued" have no recorded mutation, although a `MinimumDays.cls` mutation reaches them (`Set recomputed = ..Recompute(context, .queued)`, bypassing `RecomputeAfter`): apply it, observe red, record the line under Verification (low, Rule 19 mutation line; fix-risk low: tracking line only; in-story) [src/OcuDocket/Flow/MinimumDays.cls:90]
- [x] [Review][Defer] Approve and Confirm drop `RecomputeAfter`'s status the same way [src/OcuDocket/Flow/Approve.cls:104, src/OcuDocket/Flow/Confirm.cls:86] — deferred: pre-existing, out of footprint, already DW-692 (escalated, owner burndown); occurrence appended

**Rejected:**
- edge-case-hunter 1 (`low`): a failed context reload, or a value read back that is not the new one, recomputes on the old settings and can state a pair the change did not produce: pre-existing (not caused by this change), logged by `Run`, unlikely (the executor's set just read back done), and the fix adds a guard branch; adjudicated the same way at implement.
- edge-case-hunter 4 + verification-gap other 2 (`low`): on an already-red run, an empty `Newest()` raises INVALID OREF and a throw before `Settle` can leave the queued reconcile to the next test: red-path only (no false green), the failure is reported in the right test first, and the fix adds guards.
- verification-gap 3 (`low`): `ChangesTest.SentSince` also counts reconciles the Reconciler item's timer sends, so "a reconcile is still queued" depends on timing: the clause pins the held `Action.RecomputeAfter`, the success-path test uses the same shared helper, and the fix adds a sender-filtered query; for the same reason no "no reconcile queued" assertion is added to the `queueFail` case.
- acceptance-auditor 3 (`low`): the answer assertion `$Translate`s the arrow, unlike Task 1's text, and the Spec Change Log is empty: the fix edits the spec under review; the reason is recorded under Verification (the capture's device writes the arrow as `?`).
- acceptance-auditor 4 (`low`): the recorded red-first reading writes the arrow as `->`, not the `?` the capture printed: the fix edits the spec under review; the red is genuine on the entry, no-stock and press assertions, which do not go through the capture device.

## Spec Change Log

## Review Triage Log

### 2026-12-13 — Review pass
- verdicts: 11 findings — high 0, medium 1, low 10, false 0, maybe-false 0
- findings:
  - `[low]` `[patch]` Blind 1 / Edge 2 / Edge 4: the doc comment claims the cubes were not rebuilt, but an error of `RecomputeAfter` can also be the reconcile queue's — doc comment narrowed to say an error of `RecomputeAfter` (recompute failed or reconcile not queued) skips the read.
  - `[medium]` `[patch]` Edge 3 / Gap "other": the matrix row "Recompute OK, reconcile not queued" had no test — added `TestAChangeWhoseReconcileIsNotQueuedStatesTheMinimumDaysAlone` and the `queueFail` seam, sharing one helper with the recompute test; green 15 of 15, red under mutation.
  - `[low]` `[patch]` Gap 2: AC 3 had no `mutation:` line — recorded (after-read always skipped -> three success-path tests red).
  - `[low]` `[reject]` Blind 2a: "the assertion does not prove `Figures` was not called" — the answer, entry (figure count 1) and press assertions fail when the after-read runs (mutation 1), so the read's effect is pinned; a call counter adds a seam for no extra reach.
  - `[low]` `[reject]` Blind 2b: `figuresFail` reads `$Data`, `recomputeFail` reads `$Get` — cosmetic; the new seam follows ApproveTest's `recomputeFail` pattern.
  - `[low]` `[reject]` Blind 1 (second part) / Blind 3: skipping the read when only the queue failed, and no trace of why figures are missing — by design: the spec decides any error of `RecomputeAfter` states no figures (never false), adds no log line (RecomputeAfter logs) and no catalog key.
  - `[low]` `[reject]` Edge 1: a context reload that fails leaves a recompute at the old days that answers OK — exists before this change, logged, and its fix (a stale guard) adds a branch for an unreached case; not caused by this story.
  - `[low]` `[reject]` Gap 1a: "logged once" and "reconcile queued" assertions have no `MinimumDays.cls` mutation — they pin unchanged `Action.RecomputeAfter` behavior; mutating the held `Action.cls` is out of scope (noted under Verification).
  - `[low]` `[reject]` Gap 1b: `SentSince` could count a stray reconcile and no `Settle` before `header` — `OnBeforeOneTest` returns the setting to 21 before the test and `header` is taken after that, as in `TestAChangeTo14IsAppliedLoggedAndEveryFigureFollows`.
  - `[low]` `[reject]` Gap "other": `Approve.cls` and `Confirm.cls` drop the status the same way — already DW-692 (lead filed); the spec forbids editing them.
  - `[low]` `[reject]` Intent audit (descriptive, no defect): the fault is injected at `Recompute`, so the cube is not read; the spec's Decided in-stage names this choice. Siblings are DW-692.

## Design Notes

**Option chosen: (a), the result states no figures.** Basis: (a) changes one call and one condition in `MinimumDays.Run` and reuses the existing minimum-days-alone branch of `EffectOf`/`StockLine` and the existing `log.effect.line` key; no new text, no new path. (b) would need a second set plan to put the setting back after the executor's plan was done (a second put-back path, which AD-11 and the epic context forbid: "Story 34.1 adds no second rollback path"), a second context reload and recompute at the old value (the recompute that just failed), a new failure sentence and a changed outcome. The lead's expectation is confirmed by the code.

**The press answer stays "applied", and that is honest.** The setting was written by the executor and reads 14; the state version moves and the action is counted as applied. The answer states only what is known: the minimum days moved. It states no shippable-stock figure and marks no KPI "Changed" (FR-11: never state a cube figure the change did not produce). The failure is in the event log (RecomputeAfter's line), and a reconcile still follows.

**The after-read after a failed recompute:** under (a) it does not run, so `after` stays `""`: no "before → after" stock pair and `moved` stays `[]`.

**Residual (for the lead, not in scope):** after a failed recompute the shippable-stock tile still serves the cube's last build (the old days' figure) while its muted line names the new minimum days (`ShippableStockKpi` reads the line from the settings), until the next command that recomputes. The answer no longer claims the figure followed; the tile's own mismatch is a separate item.

**Seen, not in scope:** `src/OcuDocket/Flow/Approve.cls:104` and `src/OcuDocket/Flow/Confirm.cls:86` drop `RecomputeAfter`'s status the same way; their sentence does not quote the after-read, but their `moved` (the "Changed" marks) is still worked from an after-read of a cube a failed recompute did not rebuild. For a ledger entry; not fixed here.

**Decided in-stage:**
- The test forces the failure by overriding `Recompute` (the inner call), not `RecomputeAfter`, so the real `RecomputeAfter` runs, returns the error, logs it and queues the reconcile: the test pins the real status path. Override reach is proven by ApproveTest's same override, and `Run` calls `..RecomputeAfter(context)` on the command object, so the subclass's `Recompute` is the one called.
- Any error of `RecomputeAfter` (also a recompute that succeeded but whose reconcile could not be queued) states no figures: the status does not say which part failed, and stating none is never false.
- No log line is added in `MinimumDays`: `RecomputeAfter` already logs the failure; the test pins exactly one line.
- The new test lives in `MinimumDaysTest` (its seam XData already builds the command); no new test class.
- The test goes through the area's `Pressed` (the API answer, the outermost surface) rather than `Gate.Send`.

**Governing ADs:** AD-10 (one command, the press record answers, one recompute that every recomputing command calls), AD-11 (the executor is the only put-back; no second rollback path), AD-13 (`Log` and `Fill` stay the only writers), AD-3 (the reload before the recompute is unchanged; no clock read added), AD-15 (sentences from the existing catalog keys). Conventions: "Settings" (only `minimum-days` changes, through `Flow.MinimumDays`). The "Press answer sentence" row covers Approve and Confirm only; not affected.

**Integration ACs (Rule 1/2):** no new service, module or shared component. Consumes: `Action.RecomputeAfter` (Epic 10), `Api.Settings.Pressed` (Story 16.2), the `MinimumDaysTest` seam XData (Story 16.2). Consumed-by: none new; the settings screen (Story 16.3) reads the same `PressAnswer`. Extends (Rule 2): the test seam extends `MinimumDaysTest`'s `CommandSource`, after ApproveTest's `Recompute` override; the fix extends `Run`'s existing minimum-days-alone branch.

**Footprint:** `src/OcuDocket/Flow/MinimumDays.cls`, `src/OcuDocket/Test/Flow/MinimumDaysTest.cls` only. No footprint extension, no `contract/`, `OcuDocket.Api` or `web/` change (AD-28). Constant SQL (U-130): only the existing helpers' constant statements and the `SELECT TOP 1 %ID FROM OcuDocket_Store.Press WHERE Command = ? ORDER BY %ID DESC` already used in this class. F-13: no owner answer is turned into an AC here.

## Verification

**Setup:** `SCRATCH` is the stage's session scratchpad; export `TMPDIR="$SCRATCH"` and `OCD_STACK_ROOT="$SCRATCH"` for every `ci/` call; scratch files start with `e34-`. One stack at a time for this worktree: `docker compose ls -a | grep ocd-epic-34` must print nothing before an `up`. If `up` refuses at its cap, run that one call with `OCD_STACK_CAP=8`. A session run of class `<C>` is `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<C>","/nodelete")\n' | bash ci/stack.sh session --name e341 SC > "$SCRATCH/e34-<short>.log" 2>&1; echo rc=$?`. One runner call per tool call, `timeout: 600000`; a call moved to the background is waited for, never started twice.

**Commands:**
1. (loop) Red-first, with only task 1 on disk: `bash ci/stack.sh up --name e341 > "$SCRATCH/e34-up1.log" 2>&1; echo rc=$?` -- expected: rc=0, `url=` printed.
2. (loop) Session run `OcuDocket.Test.Flow.MinimumDaysTest` -- expected: RED in `TestAChangeWhoseRecomputeFailsStatesTheMinimumDaysAlone` only (the answer's sentence and the entry's figures state the stock pair); the other 13 pass. Record the failing assertions here as `red-first:`. Then `bash ci/stack.sh down --name e341` -- expected: removed.
3. (loop) With task 3 applied, on a fresh stack: `bash ci/stack.sh up --name e341 > "$SCRATCH/e34-up2.log" 2>&1; echo rc=$?` -- expected: rc=0.
4. (loop) Session run `OcuDocket.Test.Flow.MinimumDaysTest` alone first (E16 B-1) -- expected: 14 of 14 Test methods pass.
5. (loop) Session run `OcuDocket.Test.Api.SettingsAreaTest` -- expected: 5 of 5 pass.
6. (loop) `bash ci/stack.sh restore --name e341`, then session run `OcuDocket.Test.Tier3.Flow.MinimumDaysFlowTest` -- expected: 1 of 1 pass.
7. (loop) `bash ci/stack.sh down --name e341`, then `docker compose ls -a | grep ocd-epic-34` -- expected: nothing listed.
8. (once) `bash ci/static-checks.sh > "$SCRATCH/e34-static.log" 2>&1; echo rc=$?` -- expected: rc=0.

**Mutations to record (Rule 19; apply on the stack via a scratch copy and `ci/stack.sh reload --name e341`, observe red, restore with `git checkout -- <file>` or `cp`, confirm `git status --short` and `git diff --stat` unchanged):**
- AC 1 (DW-691): `&& $$$ISOK(recomputed)` removed from the after-read's condition → `TestAChangeWhoseRecomputeFailsStatesTheMinimumDaysAlone` red (sentence, figures).
- AC 1 (stays applied): on a failed recompute `Quit ..Fail(...)` → the same test red on `applied`.

**Results (stack `e341`, implement stage):**

- red-first: on the unfixed code (`MinimumDays.cls` untouched, task 1 only), `TestAChangeWhoseRecomputeFailsStatesTheMinimumDaysAlone` failed on four assertions and the other 13 methods passed (the run's 14th, this one, was the only red). The answer assertion read `200|applied|Minimum days: 21 -> 14. Shippable stock: 53,123 units -> 53,123 units.|0` (the stale pair: the cube was not rebuilt, so before and after are the same figure); the entry assertion read `done|<the same sentence>|2` (two figures, the minimum days and the shippable stock); "its effect names no shippable stock" failed; the press record assertion read `applied|<the same sentence>|[]` (Moved was already `[]`, because the stale pair does not differ, so the sentence is what failed there). The passing assertions of that run: the setting reads 14, the event log names the failed recompute once, a reconcile was queued and ran. That first red run also failed the answer assertion for a second reason, a test bug: the capture's device writes the arrow as `?` (LogAreaTest and ListsCase handle it the same way), so the expected answer sentence is now `$Translate`d. Mutation 1 below is therefore the red of the final test on the unfixed logic (the four assertions above).
- Green with task 3: `MinimumDaysTest` 14 of 14 (alone first), `SettingsAreaTest` 5 of 5, `Tier3.Flow.MinimumDaysFlowTest` 1 of 1 (after `restore` and `reload`). Stack `e341` torn down; `docker compose ls -a | grep ocd-epic-34` prints nothing. Command 8 (static checks) is the parent's (once).
- mutation: AC 1 (DW-691), `&& $$$ISOK(recomputed)` removed from the after-read's condition in `Run` -> `TestAChangeWhoseRecomputeFailsStatesTheMinimumDaysAlone` red on the answer's sentence, the entry (sentence and 2 figures), "its effect names no shippable stock" and the press record's sentence; the other 13 pass; restored with `cp`, `git status --short` and `git diff --stat` identical to before.
- mutation: AC 1 (stays applied / no put-back path), on a failed recompute `Quit ..Fail(context, press, at, "failed", ...)` after `RecomputeAfter` -> the same test red on the answer (`failed`, the failure sentence, not `applied`), the entry (failed entry with no figures) and the press record (failed); restored with `cp`, tree identical to before. The "setting reads 14" assertion stayed green under this mutation (`Fail` puts nothing back), so the `applied` outcome is pinned by the answer, entry and press assertions, not by it.
- Review pass (after the patches): `MinimumDaysTest` 15 of 15 (the new method `TestAChangeWhoseReconcileIsNotQueuedStatesTheMinimumDaysAlone` covers the matrix row "Recompute OK, reconcile not queued" through a `queueFail` seam in the command source: its `Recompute` answers OK with nothing queued and its `QueueReconcile` fails), `SettingsAreaTest` 5 of 5, `Tier3.Flow.MinimumDaysFlowTest` 1 of 1, `ci/static-checks.sh` rc=0.
- mutation: the same condition without `&& $$$ISOK(recomputed)` -> both `TestAChangeWhoseRecomputeFailsStatesTheMinimumDaysAlone` and `TestAChangeWhoseReconcileIsNotQueuedStatesTheMinimumDaysAlone` red (answer, entry, no-stock and press assertions); the other 13 pass; restored with `cp`, `git diff --stat` identical.
- mutation: AC 3 (a succeeding recompute still states the stock pair), the after-read always skipped (`If 0 && ...`) -> `TestAChangeTo14IsAppliedLoggedAndEveryFigureFollows`, `TestThePressHelperAnswersTheAppliedChangeWithinItsDeadline` and `TestTheWayBackTo21IsAppliedAndTheKpiReadsAsBefore` red; restored with `cp`, `git diff --stat` identical.
- The assertions "the event log names the failed recompute once" and "a reconcile is still queued" pin behavior of the held `Action.RecomputeAfter` that this story leaves unchanged; they are not pins of `MinimumDays.cls`, and `Action.cls` is not mutated here.

**Shared surfaces:** the decision log entries and press records of the minimum-days command, the event log (`Ens_Util.Log`), the queued reconciles, the state version and press counters, the `minimum-days` setting and the shippable-stock cube (left at the old build by the forced failure until `OnAfterOneTest`'s `Put(21)` recomputes), and the test command class `ZzMinimumDaysCommand` (its new `Recompute` override calls `##super` unless the node is set). Tests that assert on them: `MinimumDaysTest`, `SettingsAreaTest`, `MinimumDaysFlowTest`. Every test added or changed passes on a fresh environment, in either order. Destructive checks run only on the throwaway stack `e341`, never on slot B.

### QA stage (2026-12-13, stack `q341`, torn down)

(QA) Test files created: none. Every AC already has a pinning test; no gap found.

- Run on one fresh stack: `MinimumDaysTest` 15 of 15, `SettingsAreaTest` 5 of 5, then after `reload` and `restore` `Tier3.Flow.MinimumDaysFlowTest` 1 of 1. `docker compose ls -a | grep ocd-epic-34` prints nothing.
- mutation: AC 1 (DW-691), `&& $$$ISOK(recomputed)` removed from the after-read's condition -> `TestAChangeWhoseRecomputeFailsStatesTheMinimumDaysAlone` and `TestAChangeWhoseReconcileIsNotQueuedStatesTheMinimumDaysAlone` red (answer, entry, no-stock and press assertions); the other 13 green (re-observed in QA).
- mutation: AC 1 (stays applied, no put-back path), `If $$$ISERR(recomputed) Quit ..Fail(...)` after `RecomputeAfter` -> the same two tests red (answer, entry, press record); the other 13 green (re-observed in QA).
- mutation: AC 3 (a succeeding recompute still states the stock pair), the after-read skipped with `If 0 && ...` -> `TestAChangeTo14IsAppliedLoggedAndEveryFigureFollows`, `TestThePressHelperAnswersTheAppliedChangeWithinItsDeadline` and `TestTheWayBackTo21IsAppliedAndTheKpiReadsAsBefore` red (re-observed in QA).
- Each mutation was applied to the working tree from a scratchpad backup, loaded with `ci/stack.sh reload`, and restored with `cp`; `git status --short` and `git diff --stat` were identical to before after the last restore.
- Tier 3 decision (Rule 3): no forced-failure case in `MinimumDaysFlowTest`. The class presses the real command over the real chain on an installed stack and has no fault seam; a failing recompute there needs a product-code seam or a stubbed cube, which the story forbids (no edit of `Action.cls`, no production test hook). The tier 2 pin goes through the area's `Pressed` (the outermost surface the story changes: `Api.Settings`, which builds the answer from the press record) with the real `Action.RecomputeAfter`, so it is the lowest tier that reaches the real status path. The tier 3 class stays as the success-path regression (one run, green). The settings screen only renders the `PressAnswer` (an empty `moved` and a sentence), already covered by the web specs of Story 16.3; no change there.

### Code review stage (2026-12-13, stack `c341`, torn down)

- Patched (review findings above): the `recomputeFailAfterBuild` seam and `TestAChangeWhoseRecomputeFailsAfterItsBuildMovesNoFigure`; in `AssertMinimumDaysAlone`, the KPI-readable precondition, no before-read failure logged, the one figure named (21 days to 14 days) and the press record's state version past the one before the press; the seam and method doc comments corrected and rewrapped; `MinimumDays.cls` doc comment rewrapped (comment lines only, no code line changed).
- Run on one fresh stack: `MinimumDaysTest` 16 of 16 (alone, first), then after the mutations below and the restore (`reload`), `SettingsAreaTest` 5 of 5. `Tier3.Flow.MinimumDaysFlowTest` not re-run: no code line of `MinimumDays.cls` changed in this pass and the tier 3 class does not use the test class. `docker compose ls -a | grep ocd-epic-34` prints nothing. F-14: `ci/tests/python-unit.test.sh` rc=0 (1744 tests), `ci/static-checks.sh` rc=0.
- mutation: AC 1 (the event log names the failed recompute once; a reconcile is still queued), `Set recomputed = ..Recompute(context, .queued)` in place of `..RecomputeAfter(context)` -> `TestAChangeWhoseRecomputeFailsStatesTheMinimumDaysAlone` red on "the event log names the failure once" and "a reconcile was still queued", `TestAChangeWhoseRecomputeFailsAfterItsBuildMovesNoFigure` red on "the event log names the failure once" (its real recompute queued its own reconcile), `TestAChangeWhoseReconcileIsNotQueuedStatesTheMinimumDaysAlone` red on the answer, entry, no-stock and press assertions; the other 13 green.
- mutation: AC 1 / Boundaries (the change stays applied, changed 1), `If $$$ISERR(recomputed) Set changed = 0` after `RecomputeAfter` -> the three minimum-days-alone tests red on "and holds a state version past the one before the press" only; the other 13 green.
- mutation: AC 1 (no figure moved), the after-read always run (`If $$$ISOK(read) {`) with `If $$$ISERR(recomputed) Set after = ""` before the effect (sentence and stock line still alone) -> `TestAChangeWhoseRecomputeFailsAfterItsBuildMovesNoFigure` red on the answer's and the press record's moved figures; the other 15 green (the two seams that build nothing leave `moved` empty, as the review found).
- Each mutation was copied in from a scratchpad file, loaded with `ci/stack.sh reload`, and the file restored with `cp`; `git status --short` and `git diff --stat` were identical to before.

## Auto Run Result

Status: done
Blocking condition: none

- Summary: `MinimumDays.Run` keeps the status of `RecomputeAfter` and runs the after-read only when it is OK; a failed recompute (or an unqueued reconcile) states the minimum days alone, the change stays applied, nothing else changes (option (a); no second put-back path).
- Files changed: `src/OcuDocket/Flow/MinimumDays.cls` (the fix and its doc comment); `src/OcuDocket/Test/Flow/MinimumDaysTest.cls` (the `recomputeFail` and `queueFail` seams and two tests over one helper); this spec. No footprint extension.
- Review: patches applied 3 (doc comment narrowed, the reconcile-not-queued test, the AC 3 mutation line); deferred 0; rejected 8 with the reasons in the triage log.
- Follow-up review recommended: false (patched: 1 medium, 2 low).
- Verification: red-first recorded; `MinimumDaysTest` 15 of 15, `SettingsAreaTest` 5 of 5, `Tier3.Flow.MinimumDaysFlowTest` 1 of 1, `ci/static-checks.sh` rc=0; the throwaway stack e341 is down.
- Residual risks: the shippable-stock tile still serves the last build after a failed recompute (DW-693); Approve and Confirm drop the status the same way (DW-692).
