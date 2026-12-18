---
title: 'Epic 33 burn-down'
type: 'bugfix'
created: '2026-12-13'
status: 'done'
baseline_revision: '0adbe55276c163368c93821817d3f4df52850162'
baseline_commit: '0adbe55276c163368c93821817d3f4df52850162'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Epic 33's stories left four small test defects. (1) DW-688: the `ApproveTest` outside-the-wait doc comment says the deadline sum leaves "5 s", but its own arithmetic is 50 - 5 - 30 - 5 = 10. (2) DW-703: `DataApiTest.TestThreeCallersTakeNoMoreLicenseUnits` judges its positive control by `LUConsumed() = before + 1` exactly. That total includes Grace units, which expire on their own clock, so the control can miss (the cause of DW-170, here in the tier 2 sampler). (3) DW-711: `ApproveTest`, `ApproveFlowTest`, `ci/tier3/approve.test.sh` and `ci/tier3/web-jobs.test.sh` drop the status of `CandidateKpiFixture.Unplant` (called with `Do`). A failed web-job recycle during an unplant then shows up only as later 500s on the shared tier stack. (4) Epic 12 retro A-1: no test measures the seconds a real-kind Approve spends outside its wait. The E-146 margin (5 + 30 + 5 + 4 = 44 s under the 50 s press deadline) was measured with the test kind only.

**Approach:** Fix each entry at its cause, in test and CI code only. Correct the comment. Judge the license control and the readers by the *active* units, which are the user-list rows whose Type is not Grace, and name the holders, as `ci/install-tier/license.sh` does. Make every remaining `Unplant` caller return or assert the status, as Story 33.7 did for the other callers. Give `stop-buying.test.sh` a watcher session, the same watcher `approve.test.sh` check 5 uses, so that it prints the before-wait, after-wait and outside-wait seconds of its real-kind Approve. The spec records them against E-146.

## Boundaries & Constraints

**Always:**
- Touch only the files the Code Map names, all in `src/OcuDocket/Test/**` and `ci/tier3/**`. No product code, and no file in `held-files.txt`.
- Every fix keeps its assert falsifiable and is shown red under the named mutation (Rule 19). Restore by `cp` or `git checkout --`, then show `git status --short` / `git diff --stat` unchanged.
- Every new SQL is constant text with `?` parameters (U-130). Test code reads durations only through `Core.Clock.Ticks()` (AD-3). `python3 -I ci/clock.py check` passes.
- Comments state the contract, never the history (Rule 14).
- One throwaway stack at a time (`ci/stack.sh`, names start `e33-9`). Each is taken down when its work is done, and `docker compose ls -a | grep ocd-epic-33` is empty at the end.

**Never:**
- Raise a limit, loosen an exact assert into one that cannot fail, or add a bound to the real-kind timing (A-1 measures and records it, and only fails when the reading is missing).
- Edit `ci/install-tier/log.sh` (held by Epic 26; see Design Notes), `Press.Deadline`, `Action.OutsideWait` or a planning artifact.
- Touch the dev slot for tests, or commit a scratch harness.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| DW-703 control, healthy | baseline settles on active units; `Hold` logs in `ocudocket-control` | seen: active ≥ before + 1 AND a non-Grace holder `ocudocket-control…` with LU ≥ 1 that the baseline sample did not hold | red names before, the reading and every holder `<id> <LU> <Type>` |
| DW-703 control, another holder appears in the window (scratch copy: a second job that runs `$SYSTEM.License.Login("ocudocket-other")`, sets `^IRIS.TempOcuDocketTest("other")` and holds until `release` is started after the first baseline settles, and the test waits for `other` before it starts the control's job) | the exact total reads before + 2 for the whole window | old class red at "the sampler saw the control's unit"; new class (same scratch change) green | the scratch copy is loaded on the stack only, never written to the tree |
| DW-703 Grace row present | the user list holds a Type Grace row | its LU is outside the active count, both in the baseline and in every reading | none |
| DW-703 readers | 3 jobs × 100 reads | active units never above the settled active baseline | red names the peak and the holders |
| DW-711 Unplant fails | `CandidateKpiFixture.Unplant` returns an error | `ApproveTest` teardown error is logged (class red); `ApproveFlowTest` asserts it in `Plant` and the settle test, and returns it from `OnAfterAllTests` / `Unstage`; `approve.test.sh` prints `approve_cleanup_fails=1` and exits non-zero; `web-jobs.test.sh` step 2 fails with the error text | the cleanup still puts everything else back |
| A-1 stop-buying press | the watcher session started before the press | prints `stop_buying_approve_start_seconds=`, `_before_wait_seconds=`, `_left_workflow_seconds=`, `_after_wait_seconds=`, `_outcome_seconds=`, `_outside_wait_seconds=` and `stop_buying_watch …` lines | FAIL "the Approve's timing was not read" when the watcher saw no press, no end, or the outside seconds is `-` |

</intent-contract>

## Code Map

- `src/OcuDocket/Test/Flow/ApproveTest.cls` -- L521-528: the doc comment of `TestAnApproveWhoseIssueHasLeftTheWorkflowSpendsLessThanOutsideWaitSecondsOutsideItsWait`. L526 says "which is 5 s", while `room` at L550 = Deadline 50 - Budget 5 - Timeout 30 - 5 = 10 (DW-688). L213-217: `OnAfterAllTests` calls `Do ..TearDown()`. L221-233: `TearDown()` returns nothing and calls `Do $ClassMethod(..#Fixture, "Unplant")` (DW-711). L162: the failure path of `OnBeforeAllTests` (it already returns its own error, so it stays as it is).
- `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls` -- L73-84 `OnAfterAllTests` (`Do ..Unplant()` at L76). L128-136 `Plant` (`Do $ClassMethod(..#Fixture, "Unplant")` at L131). L139-144 `Unplant()` returns nothing. L689-711 `Unstage()` returns nothing, with `Do` Unplant at L692. L949-952 `TestTheSettleOfTheCandidatesLeavesNothingForARecomputeToRaise` (`Do ..Unplant()` at L952). L420-492 `Watch(n, seconds)` (doc L420-429, method L430): its body reads the stage's uid and the marks from `^OcuDocketTierApprove`, and A-1 reuses it. L397 `PressOf`, L113 `LastPressId`. Class header L19-33 lists the methods `approve.test.sh` uses.
- Sibling for DW-711 (Story 33.7, follow it exactly): `src/OcuDocket/Test/Tier3/Flow/ConfirmFlowTest.cls` L62-74 (`OnAfterAllTests` returns `..Unplant()`'s status), L116-124 (`Plant` asserts `Unplant`), L126-134 (`Unplant() As %Status`), L327-345 (`Unstage() As %Status`). `src/OcuDocket/Test/Flow/ConfirmTest.cls` L206-225 (`OnAfterAllTests` returns `..TearDown()`; `TearDown() As %Status`). `ci/tier3/confirm.test.sh` L44-60 (a trap that prints `confirm_cleanup_fails=1` and makes the exit non-zero).
- `ci/tier3/approve.test.sh` -- L72-81 `cleanup`: `Do ##class($flow).Unstage()`, with the result thrown away. Header L10 ("A trap puts everything back (Unstage), also on a failure"). Check 5's watcher, at L139-142 (`watched`, `between`) and L250-275, is the model for A-1. The literal lines pinned by `ci/tests/press-deadline-pins.test.sh` are not touched.
- `ci/tier3/web-jobs.test.sh` -- L41-57 `cleanup` (`Do … Unstage()` at L48), and L133-140 step 2 (`Do … Unstage()` plus the plug-in file check). Its comment "Unstage returns no status" becomes false. Header L14-16.
- `src/OcuDocket/Test/Product/DataApiTest.cls` -- L118-130 `Holders()` (UserId and LU only). L132-146 `Settle()` (on `LUConsumed()`). L161-213 the test: L173 holds the exact control check, and L195/L208 the readers' peak on `LUConsumed()`. L149-159 `Hold`. The header L1-4 describes the test.
- `ci/install-tier/license.sh` (read-only pattern) -- L5-12 the sample: Type is User, CSP or Grace. L16-25 `lu_active` (the sum of LU over non-Grace rows). L137-153 `lu_control_seen` (active ≥ before + 1 and a new non-Grace holder `<account>@…` with LU ≥ 1, compared by id). L78-97 `portal_sign_in`, and L206-215 the sign-out with `IRISLogout=end`, which leaves a Grace row in some runs (E-122).
- `ci/tier3/stop-buying.test.sh` -- a real-kind Approve on its own stack (`stopbuy$$`, assembled from the working tree, test classes included; `facts` already calls `ApproveFlowTest.Facts`). L220-235 check 3 posts the Approve of `stop-buying__all`. L287-297 check 5 polls until the issue is closed. The record table is `SC_Data.OcuCandidate`, the same as `CandidateKpiFixture.#Object`, so `ReconcileTest.Row(uid, CandidateKpiFixture)` inside `Watch` reads this record too. Header L12-30.
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls` L778-789 `Unplant() As %Status` (method at L781) -- the mutation target for DW-711, not changed.
- `ci/install-tier/log.sh` L38-43 (held by Epic 26) -- calls `Do … Unstage()` and takes its own stack down on the next line. It is not changed.

## Tasks & Acceptance

**Execution:**
- [ ] `src/OcuDocket/Test/Flow/ApproveTest.cls` -- L526: "which is 5 s" → "which is 10 s" (DW-688, comment only). `TearDown() As %Status`: `Set sc = $ClassMethod(..#Fixture, "Unplant")`, and everything else is put back all the same. The doc comment says the status is the fixture's Unplant (the plug-in files and the web jobs' recycle). Then `Quit sc`, and `OnAfterAllTests` becomes `Quit ..TearDown()` (DW-711, the ConfirmTest shape).
- [ ] `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls` -- DW-711: `Unplant() As %Status` returns the fixture's status. `Plant` asserts `$$$AssertStatusOK($ClassMethod(..#Fixture, "Unplant"), "the plug-ins planted before are removed and the web jobs recycled")`. `OnAfterAllTests` returns `..Unplant()`'s status. `Unstage() As %Status` returns the fixture's Unplant status, after putting everything else back. The settle test asserts `..Unplant()`. Doc comments are updated to match. A-1: move `Watch`'s body into `ClassMethod WatchUid(uid As %String, pressMark As %Integer, queueMark As %Integer, seconds As %Integer = 75)`. `Watch(n, seconds)` becomes one line that calls it with `..StageUid(n)` and the two `^OcuDocketTierApprove` marks, and its output is byte-for-byte as before. Name `WatchUid` for `ci/tier3/stop-buying.test.sh` in the class header.
- [ ] `ci/tier3/approve.test.sh` -- the trap reads `Set sc = ##class($flow).Unstage()` and writes `RES unstaged ok|<error text>`. Anything but `ok` prints `FAIL approve: the cleanup did not finish quietly: …` and `approve_cleanup_fails=1`, and makes the exit non-zero, exactly as `confirm.test.sh` L44-60 does. Update the header sentence.
- [ ] `ci/tier3/web-jobs.test.sh` -- step 2: `Set sc = … Unstage()`. The RES line is `ok` only when sc is OK and no plug-in file is left; otherwise it names the error and/or the files left. The trap's unstage reports a failing status as `FAIL web jobs: the cleanup did not finish quietly: …` and makes the exit non-zero. Replace the "Unstage returns no status" comment.
- [ ] `src/OcuDocket/Test/Product/DataApiTest.cls` -- DW-703: `ClassMethod Sample(Output holders As %String) As %Integer` takes one read of `%SYSTEM.License:UserList`. It returns the sum of LU over the rows whose Type is not `Grace` (-1 when the query fails or returns no row), and sets `holders` to `<UserId> <LU> <Type>; …`. `Holders()` returns that text. `Settle()` settles on `Sample()`. The control is seen when the active count is ≥ before + 1 and `holders` holds a non-Grace row whose UserId starts with `ocudocket-control` with LU ≥ 1 and that the baseline sample did not hold, compared by id as `lu_control_seen` does. The readers' peak is the highest `Sample()`, judged `'> before`. Update the header and doc comments to say active units, and why. -- This fixes the cause: Grace units never enter a count that is compared.
- [ ] `ci/tier3/stop-buying.test.sh` -- A-1: just before check 3's press, read the marks in a session (`ApproveFlowTest.LastPressId()` and `RecomputeTest.HeaderMark()`). Start `Do ##class($flow).WatchUid("$uid", <pressMark>, <queueMark>)` in a background session into `$scratch/watch.out`, as `approve.test.sh` L250-253 does. After check 5, run `wait` on the watcher and print `stop_buying_approve_start_seconds=`, `stop_buying_before_wait_seconds=` (approve-start → settled), `stop_buying_left_workflow_seconds=`, `stop_buying_after_wait_seconds=` (left-workflow → outcome), `stop_buying_outcome_seconds=` and `stop_buying_outside_wait_seconds=` (settled + (outcome − left-workflow): the press record's write to the outcome, less the wait), plus the `stop_buying_watch …` lines. FAIL "the Approve's timing was not read" when the press line or the end line is missing, or the outside value is `-`. Copy `watched` and `between` from `approve.test.sh` (see Design Notes). Add the lines to the header's "It prints".
- [ ] Spec (this file) -- under Auto Run Result, record the measured A-1 values and the E-146 sentence (Design Notes template) for the lead.

**Acceptance Criteria:**
- Given the fixed `DataApiTest` alone on a fresh stack, when it runs, then it passes, and its log shows the holders with their Type.
- Given a scratch copy of the old `DataApiTest` in which a second job that runs `$SYSTEM.License.Login("ocudocket-other")`, sets `^IRIS.TempOcuDocketTest("other")` and holds until `release` is started after the first baseline settles, and the test waits for `other` before it starts the control's job (so a second holder is there for the whole control window), when it runs, then it is red at "the sampler saw the control's unit". Given the same change on a scratch copy of the fixed class, when it runs, then it is green.
- Given the fixed `DataApiTest`, when `Hold` is mutated to set `held` to 1 without `$SYSTEM.License.Login`, then it is red at "the sampler saw the control's unit". When one reader job is mutated to call `$SYSTEM.License.Login("ocudocket-reader")`, then it is red at "never went above".
- Given `CandidateKpiFixture.Unplant` mutated to return an error, when `ApproveTest` runs alone, then the run reports the `OnAfterAllTests` error. When `web-jobs.test.sh` runs, then step 2 fails naming the error and the exit is non-zero. When `approve.test.sh` runs, then it prints `approve_cleanup_fails=1` and exits non-zero.
- Given the unmutated tree, when `ApproveTest`, `ApproveFlowTest`, `approve.test.sh` and `web-jobs.test.sh` run, then all are green, and check 5 prints the same `approve_queued_*` lines as before.
- Given `stop-buying.test.sh` on the working tree, when it runs, then it passes with `stop_buying_fails=0` and prints the six timing lines with numbers. When the watcher is given a wrong uid, then it fails at "the Approve's timing was not read".
- Given the new `ApproveTest` comment, when it is read beside L550, then its numbers match the `room` expression (10 s).

### Review Findings

Code review 1 (2026-12-14, full-opus: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 31 rows, 11 entries kept (0 high, 3 medium, 8 low), 11 rejected (appendix).

- [x] [Review][Patch] [medium] The readers' check no longer sees a unit a caller leaves in Grace (blind+edge+acceptance) [src/OcuDocket/Test/Product/DataApiTest.cls:228] — `Sample` drops every Grace row, so a `DataApi.Get` (HTTP Basic through `Client.Send`) whose session ends into Grace passes, while `LUConsumed()` used to count it and `ci/install-tier/license.sh` still does (`lu_rise` takes a new holder whatever its type; `lu_anon_verdict` fails on a new holder in Grace). Grace never made the readers' `'>` check red (a sign-out keeps the total, an expiry lowers it), so the exclusion bought nothing there. Fix: the readers' reading adds the LU in Grace of holders the baseline did not hold (`NewGrace`). fix-risk low (one pure helper, pinned by the canned test). in-story, spec-clear by Decided in-stage 6 ("the readers' check stays strict") and the epic's no-weakened-assert standard.
- [x] [Review][Patch] [medium] The DW-703 counting rules have no committed test that can fail (blind+verification+acceptance) [src/OcuDocket/Test/Product/DataApiTest.cls:131] — no recorded run held a Grace row, so dropping the Grace term in `Sample` or `NewHolder`, or putting back the exact `= before + 1`, leaves every committed run green (the second-holder proof is a scratch copy only). Fix: the count is a pure `Active(holders)`, the control decision a pure `ControlSeen(before, baseline, holders)`, the rows are parsed once (`Rows`, shared by `Active`, `NewHolder`, `NewGrace`), and `TestTheLicenseRowsAreCountedByTypeAndHolder` pins them on canned holders texts, the pattern of `ci/tests/tier-checks.test.sh`'s canned license rows. fix-risk low. in-story.
- [x] [Review][Patch] [medium] The A-1 timing check passes with approve-start missing (blind+verification) [ci/tier3/stop-buying.test.sh:347] — `outside` does not use approve-start, so `stop_buying_approve_start_seconds=-` and `stop_buying_before_wait_seconds=-` pass, while AC 6 asks for the six lines with numbers. Fix: the pass also needs approve-start read. fix-risk low. in-story.
- [x] [Review][Patch] [low] The header says the readings count from the press record's write; they count from the watcher's first poll that sees it (blind+acceptance) [ci/tier3/stop-buying.test.sh:34]
- [x] [Review][Patch] [low] `stop_buying_before_wait_seconds` is not the before part of `stop_buying_outside_wait_seconds` (it starts at the approve start), and the outside one-liner passes the settled reading twice (blind+acceptance) [ci/tier3/stop-buying.test.sh:339] — the header now says outside = approve start + before + after; the one-liner takes two arguments.
- [x] [Review][Patch] [low] The header leaves out two timing FAILs (the marks not read, the watcher not polling before the press) (blind+acceptance) [ci/tier3/stop-buying.test.sh:36]
- [x] [Review][Patch] [low] The "It prints" sentences were not updated: stop-buying's six lines, and the non-zero exit on a failed cleanup with `approve_cleanup_fails=1` / `web_jobs_cleanup_fails=1`; two header lines run far past the wrap width (blind+acceptance) [ci/tier3/stop-buying.test.sh:37, ci/tier3/approve.test.sh:31, ci/tier3/web-jobs.test.sh:16]
- [x] [Review][Patch] [low] After a failed `$SYSTEM.License.Login` (held never set) both control messages show empty holders (edge) [src/OcuDocket/Test/Product/DataApiTest.cls:211] — the holders are read again when the loop took none.
- [x] [Review][Patch] [low] `Holders()` has no caller (edge) [src/OcuDocket/Test/Product/DataApiTest.cls:137] — the empty-holders read above calls it.
- [x] [Review][Patch] [low] `holders [ ..#Control` cannot fail on its own: `NewHolder` already needed that row in the same text (verification) [src/OcuDocket/Test/Product/DataApiTest.cls:213] — removed; the control's red is the assertion above it, which names every holder.
- [x] [Review][Patch] [low] `NewHolder` takes a control row that was in Grace in the baseline and is active again as new, unlike `lu_control_seen` (any baseline id is known), and the spec does not record it (acceptance) [src/OcuDocket/Test/Product/DataApiTest.cls:151] — kept: it is `lu_rise`'s rule ("one that was in Grace and is active again is" new), it avoids a false red on a second run in one stack, and the canned test now pins it.

Patches verified (review): `DataApiTest` alone on a fresh default stack (`e33-9c2`, attempt 1) green, 8 tests (holders `00 1 User; ocudocket-control@00 1 User`, 4 readings, peak 1); the six mutations below red at their named assertions, then the tree's class reloaded and green; stack down. `stop-buying.test.sh` green (`stop_buying_fails=0`, rc 0, 166 s): approve-start 0.208, before-wait 2.157, left-workflow 5.085, after-wait 1.344, outcome 6.429, outside 3.709 (= 0.208 + 2.157 + 1.344); with the approve-start mutation red, tree restored identical. `bash -n` on the three scripts, `press-deadline-pins.test.sh` (`press_deadline_pins_fails=0`), `python3 -I ci/clock.py check`, `bash ci/static-checks.sh` (rc 0) and `bash ci/tests/python-unit.test.sh` pass. The first `up` of the review failed to compile `DataApiTest` (`Quit:key = ""` needs parentheses); fixed before the run above.

Rejected:
- `low` Edge: the readers' check fails falsely when another identity takes a unit or a baseline Grace row is used again in the window — nothing signs in on a tier 2 stack during the class, and Decided in-stage 6 keeps the readers strict with no allowance for a new holder.
- `low` Edge: the control fails falsely when a baseline holder other than the test process signs out or times out inside the 8 s window (active falls by its unit) — every recorded baseline held only `00`; the fix is a guard for a state not shown; the red names every holder, so a hosted occurrence is diagnosable.
- `low` Edge: `ci/install-tier/log.sh` drops `Unstage`'s status — held by Epic 26, and its stack goes down on the next line (Decided in-stage 2).
- `low` Edge (two rows): an exception thrown inside `Unstage` reads as ok (the session line after the call still runs) — outside DW-711's status path (a failed recycle returns a status, now read); the trap is Story 33.7's shape, which the spec names; step 2's fix needs a guard.
- `low` Blind: the `RestartItem` and `StartItem` statuses in `Unplant`, `Unstage` and `TearDown` are still dropped — a failed restart leaves the change item stopped, which the next press fails on loudly (not DW-711's silent 500s); the returned status is the fixture's Unplant as the spec and the ConfirmFlowTest sibling define it.
- `low` Blind+acceptance: nothing clears `^OcuDocketTierApprove("watching")` — every run installs a new `stopbuy<pid>` stack; the fix adds a guard for a reuse that cannot happen.
- `low` Verification: `approve.test.sh` check 5 does not check its approve-start reading — unchanged by this story (it printed it unchecked before), and `Watch` passes the same two marks it read before.
- `false` Verification: the `web-jobs.test.sh` trap's `rc=1` never decides the exit — no bad outcome follows; it is the spec'd confirm.test.sh shape.
- `low` Acceptance: the Never clause, AC 6 and the A-1 I/O row do not name the two new timing FAILs — the fix edits the spec; the header now names them. For the lead: both mean the reading cannot be trusted (no marks, or a watcher whose zero could be late), and neither bounds the seconds.
- `low` Verification+acceptance: the E-146 sentence's parts do not add up (2.226 + 1.440 = 3.666, not 3.706; earlier 2.248 + 1.260 = 3.508, not 3.549) — the fix edits the spec and the addendum. For the lead: the before figure starts at the approve start (0.040 s and 0.041 s after zero); "3.706 s outside its wait (2.266 s before it from the press record, 1.440 s after it)" adds up.
- `low` Verification: the record leaves out a third valid reading — the "A-1 ready" mutation run (`e33-9-stopbuy-mut2.log`: the press made late, the Approve path unchanged) read outside 4.986 s, approve-start 1.353 s, after-wait 1.374 s, under both bounds — the fix edits the spec's record; for the lead's E-146 line.

## Spec Change Log

## Review Triage Log

### 2026-12-13 — Review pass
- verdicts: 26 findings — high 0, medium 5, low 17, false 3, maybe-false 1
- findings:
  - `[low]` `[reject]` Blind: `Holders()` has no caller — the spec's Approach keeps it (it returns Sample's text); a one-line helper, no harm named.
  - `[low]` `[reject]` Blind: `NewHolder` has no test of its own — the control mutations (Hold without Login, the second-holder scratch copy) reach it and go red; a canned-string test adds surface for no new proof.
  - `[maybe-false]` `[reject]` Blind: a Grace row revived by a repeat login would raise the active total of the readers' check — no reader logs in, and the reader mutation shows a Login is what raises it; if true it is low (a test-only false red, the stricter side).
  - `[low]` `[patch]` Blind: `web-jobs.test.sh` prints no cleanup counter beside its FAIL — patched: it prints `web_jobs_cleanup_fails=1` (shown in a mutated run, rc 1).
  - `[low]` `[reject]` Blind: the watcher's poll adds load and an early error line passes — a 0.1 s SQL poll is the check 5 watcher as is; the check also needs the press, end and outside readings.
  - `[low]` `[reject]` Blind: other `TearDown` call sites, the first `Plant` assert and the `Watch` doc comment — `ApproveTest.OnBeforeAllTests` keeps its own error (Decided in-stage 3), the first `Plant` assert is green on a fresh stack, and the class header already names `WatchUid`.
  - `[low]` `[reject]` Edge: `ci/install-tier/log.sh` still discards `Unstage`'s status — held by Epic 26, and its stack is taken down on the next line (Decided in-stage 2).
  - `[low]` `[reject]` Edge: the same `log.sh` claim, filed against the intent's "every remaining caller" — same root, same ruling.
  - `[low]` `[reject]` Edge: `ApproveTest` L162 `Do ..TearDown()` — the path already returns the setup error (Decided in-stage 3).
  - `[low]` `[patch]` Edge: no `web_jobs_cleanup_fails=` line — same root as the Blind row; patched.
  - `[low]` `[patch]` Edge: an empty press or queue mark starts the watcher at mark 0 — patched: `stop-buying.test.sh` fails "the press mark and the queue mark were not read" when either is empty.
  - `[low]` `[reject]` Edge: the watcher is not killed when the script aborts — it ends in at most 75 s inside a stack that is torn down.
  - `[low]` `[patch]` Edge: an empty `outside` value passes the timing check — patched: the pass needs `-n` and not `-`.
  - `[medium]` `[patch]` Edge: a late-starting watcher moves zero past the press record's write and understates the readings — patched with the ready handshake (`WatchUid`'s `announce`, the script waits for it before the press); falsified by the "A-1 ready" mutation. Same root as the verification-gap row on readiness.
  - `[medium]` `[patch]` Edge: all readers' samples can fail and the peak check still passes — patched: the test counts the readings and asserts at least one; falsified by the "DW-703 reads" mutation.
  - `[low]` `[reject]` Edge: the holders text of the control assertion is stale when the control was never seen — that case already fails "the sampler saw the control's unit".
  - `[medium]` `[patch]` Gap: `ApproveFlowTest`'s three new status asserts had no mutated run — patched: the "DW-711 ApproveFlowTest" mutation ran and went red at all three.
  - `[medium]` `[patch]` Gap: the watcher starts with no readiness signal and its arithmetic is unpinned — readiness patched (handshake plus mutation); the arithmetic stays unbounded by the spec (Decided in-stage 4) and was checked by hand against the watch lines (2.289 + (6.158 - 4.898) = 3.549; 2.266 + (6.420 - 4.980) = 3.706).
  - `[medium]` `[patch]` Gap: the readers' check passes when no sample succeeds — same root as the Edge row; patched.
  - `[low]` `[reject]` Gap (other): the mutated script runs showed no `rc=` line — the re-run of the `web-jobs.test.sh` mutation printed rc=1 and the FAIL, cleanup and counter lines.
  - `[low]` `[reject]` Gap (other): `Holders()` is dead test code — same as the Blind row.
  - `[low]` `[reject]` Gap (other): the `RES watch end` grep cannot fail alone — it guards a crashed session; the press and outside conditions carry the check.
  - `[false]` `[reject]` Gap (other): DW-688 has no mutation — a comment only (Decided in-stage 1); its check is the reading AC.
  - `[false]` `[reject]` Intent: the real-kind figure is unrun and derived — the script ran twice (outside 3.549 s and 3.706 s) and the arithmetic matches the watch lines.
  - `[low]` `[reject]` Intent: `Sample` and `NewHolder` have no test apart from the one that holds them — same as the Blind row.
  - `[false]` `[reject]` Intent: no test forces a failing `Unplant` — the mutation forces it in `ApproveTest`, `ApproveFlowTest`, `web-jobs.test.sh` and `approve.test.sh`, and each goes red.

## Design Notes

**Governing ADs:** AD-3 (durations only through `Core.Clock.Ticks`, inside `WatchUid`), AD-9 and AD-10 (the press deadline and the Approve's wait, which A-1 measures), AD-22 and AD-23 (tier 2 and tier 3 on `ci/stack.sh` throwaway stacks). Conventions "Step 2a calls and the press deadline" and "Reconcile bounds". Addendum E-146 (the 44 s sum). AD check of the siblings (U-214): the ConfirmFlowTest/ConfirmTest status shape and approve.test.sh check 5's watcher break no AD. License.sh's active-unit rule follows E-122.

**Ledger (Rule 17):** DW-688 → task 1 (comment). DW-703 → the `DataApiTest` task and ACs 1-3. DW-711 → the ApproveTest, ApproveFlowTest, approve.test.sh and web-jobs.test.sh tasks and AC 4. Epic 12 A-1 → the stop-buying task and AC 6. No entry is declined.

**Decided in-stage:**
1. DW-688 is a doc comment and has no behavior, so it has no mutation. Its check is the reading AC: the numbers match L550's `room`. The epics AC's "named mutation" clause is met for every entry that has behavior.
2. `ci/install-tier/log.sh` keeps its `Do … Unstage()`. Its stack is taken down on the next line, so no later request can meet a stale web job, which is the harm DW-711 names. The file is also held by Epic 26. No grant is needed.
3. `ApproveTest.OnBeforeAllTests` L162 keeps `Do ..TearDown()`. That path already returns its own error, as `ConfirmTest` L125 does.
4. A-1 adds no bound on the real kind's seconds. The retro action is "print and record". A reading over the reserve (after-wait > `OutsideWait` - 0.2 = 3.8 s) or over the room (outside > 10 s) goes to the lead in the Auto Run Result as a finding. It is not fixed here.
5. `watched` and `between` are copied into `stop-buying.test.sh` (two one-line helpers, Rule 2). Every `ci/tier3/*.test.sh` stands alone, and a sourced helper file would add a file and a coupling for two lines. `WatchUid` extends `Watch` and does not copy it.
6. The DW-703 control check compares holders by id and needs LU ≥ 1, non-Grace (`lu_control_seen`). The readers' check stays strict: the active count is never above the baseline, with no allowance for a new holder. The sampler is the test process itself, which already holds its unit in the baseline. This differs from the install tier, where the sampler's own session appears.

**E-146 sentence for the lead (Needs planning change: addendum E-146, add after the Story 33.6 sentence):** "Story 33.9 (Epic 12 A-1): a real-kind Approve (`ci/tier3/stop-buying.test.sh`, stop buying, cancel) on a fresh local stack spent 3.706 s outside its wait (2.226 s before it, 1.440 s after it; `stop_buying_outside_wait_seconds`; an earlier run of the same script read 3.549, 2.248 and 1.260 s), against the reserve `OutsideWait` - 0.2 = 3.8 s after the wait and the room 50 - 5 - 30 - 5 = 10 s; hosted values come from the epic's ci-check tier 3 log." The numbers are filled (story 33.9, implement). They are local (inference for a hosted runner).

**Held files:** none needed. No file in the Code Map's edit list is in `held-files.txt`.

**Integration ACs:** none. This is a test-only change with no new service. `Consumes:` `CandidateKpiFixture.Unplant`, `%SYSTEM.License:UserList`, `ApproveFlowTest.WatchUid` (by `stop-buying.test.sh`). `Consumed-by:` none.

## Verification

Throwaway environment: `SCR=<tmp>/claude-501/s/808540221120/scratchpad; export TMPDIR=$SCR OCD_STACK_ROOT=$SCR`. Check that `docker compose ls -a | grep ocd-epic-33` is empty first, and keep one stack at a time; if the cap refuses, prefix `OCD_STACK_CAP=8`. A class runs through `bash ci/stack.sh session --name <s> SC` with `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Set ^UnitTestRoot = "/tmp/ocd-unit"`, `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")`. A script runs with `OCD_TIER_STACK=<s> OCD_TIER_URL=$(bash ci/stack.sh info --name <s> | sed -n 's/^url=//p') OCD_TIER_ROOT=$PWD`. Each long run writes `> "$SCR/e33-9-<name>.log" 2>&1; echo rc=$?`. Mutations are loaded from a scratch copy (`ci/stack.sh reload`), or applied and restored by `cp`. Stacks: `e33-9a` (tier 2 classes) up, then down; `e33-9b` (tier 3 class and scripts) up, then down; `stop-buying.test.sh` starts and takes down its own stack (it counts as the one stack while it runs).

**Commands:**
- `DataApiTest` alone on `e33-9a` (loop) -- expected: all pass; the log shows `<id> <LU> <Type>` holders.
- `DataApiTest` scratch copies (`e33-9-dataapi-old.cls` from `git show HEAD:…`, and `e33-9-dataapi-new.cls` from the fixed file), each with a second job that runs `$SYSTEM.License.Login("ocudocket-other")`, sets `^IRIS.TempOcuDocketTest("other")` and holds until `release` is started after the first baseline settles, and the test waits for `other` before it starts the control's job, loaded and run one at a time on `e33-9a`, then the tree file reloaded (once) -- expected: the old copy red at "the sampler saw the control's unit"; the new copy green.
- Grace check on `e33-9a` (once) -- a portal sign-in of `sam` and `IRISLogout=end` (as `license.sh` L78-97 and L206-215 do), up to 3 tries, then one session prints `LUConsumed()`, `DataApiTest.Sample(.h)` and `h`. Expected: when a Grace row shows, the active count is the total less its LU. When none shows in 3 tries, record that (E-122: the unit is sometimes gone within 2 s).
- `ApproveTest` alone on `e33-9a` (loop) -- expected: all pass.
- `ApproveFlowTest` alone on `e33-9b` (loop) -- expected: all pass.
- `ci/tier3/web-jobs.test.sh` on `e33-9b` (loop) -- expected: `web_jobs_fails=0`, rc 0.
- `ci/tier3/approve.test.sh` on `e33-9b` (once) -- expected: `approve_fails=0`, no `approve_cleanup_fails`, rc 0, and the `approve_queued_*` lines printed as before.
- `ci/tier3/stop-buying.test.sh` with `OCD_TIER_ROOT=$PWD`, after `e33-9b` is down (loop) -- expected: `stop_buying_fails=0`, six timing lines with numbers. Record them.
- `bash ci/tests/press-deadline-pins.test.sh` (loop) -- expected: PASS.
- `python3 -I ci/clock.py check` (loop) -- expected: every rule PASS.
- `bash -n` on the three changed scripts (loop) -- expected: rc 0.
- `bash ci/static-checks.sh` (once) -- expected: rc 0.

mutation (DW-703 control): `Hold` sets `held` to 1 without `$SYSTEM.License.Login` → `TestThreeCallersTakeNoMoreLicenseUnits` red at "the sampler saw the control's unit".
mutation (DW-703 readers): `Reader` calls `$SYSTEM.License.Login("ocudocket-reader")` first → red at "never went above".
mutation (DW-711 classes): `CandidateKpiFixture.Unplant` ends `Quit $$$ERROR($$$GeneralError,"e33-9 unplant")` → `ApproveTest` red at its `OnAfterAllTests` error.
mutation (DW-711 scripts): the same mutation → `web-jobs.test.sh` step 2 FAIL naming the error, rc ≠ 0. `approve.test.sh` (once): `approve_cleanup_fails=1`, rc ≠ 0.
mutation (A-1): the watcher is started with uid `stop-buying__zz` → `stop-buying.test.sh` FAIL "the Approve's timing was not read" (once).
mutation (A-1 ready): `WatchUid` does not set `^OcuDocketTierApprove("watching")` → `stop-buying.test.sh` FAIL "the watcher was not polling before the press", `stop_buying_fails=1`, rc 1 (once; tree restored by `cp`, identical).
mutation (DW-711 ApproveFlowTest): `CandidateKpiFixture.Unplant` ends `Quit $$$ERROR($$$GeneralError,"e33-9 unplant")` → `ApproveFlowTest` red at "the plug-ins planted before are removed and the web jobs recycled" (`Plant`), at "the plug-ins are removed and the web jobs recycled" (the settle test) and at the `OnAfterAllTests` status.
mutation (DW-703 reads): the readers' loop sets `now` to -1 instead of `Sample(.peakHolders)` → `TestThreeCallersTakeNoMoreLicenseUnits` red at "the license user list was read while the jobs ran: 0 readings".
mutation (DW-703 Grace, review): `Active` adds every row's LU (its `'= "Grace"` test dropped) → `TestTheLicenseRowsAreCountedByTypeAndHolder` red at "a unit in Grace is not an active unit" (canned rows; no live run has held a Grace row).
mutation (DW-703 control rule, review): `ControlSeen` needs `Active(holders) = (before + 1)` (the DW-703 defect) → red at "another new holder in the window does not hide the control".
mutation (DW-703 control in Grace, review): `NewHolder` drops its `(type '= "Grace")` term → red at "a control row in Grace is not the control's unit".
mutation (DW-703 readers' Grace, review): `NewGrace` returns 0 → red at "a unit in Grace of a holder the baseline did not hold counts for the readers".
mutation (DW-703 control and readers, re-run by the review on the patched class): `Hold` sets `held` to 1 without `Login` → red at "the sampler saw the control's unit … (read 1)"; `Reader` logs in as `ocudocket-reader` → red at "never went above 1: 2", holders at the peak `00 1 User; ocudocket-reader@00 1 User`.
mutation (A-1 approve start, review): `WatchUid`'s approve-start test needs `+result.n > 999999` → `stop-buying.test.sh` `stop_buying_approve_start_seconds=-`, `FAIL timing: the Approve's timing was not read`, `stop_buying_fails=1`, rc 1 (outside still read, 4.082 s: the check before the review passed it); tree restored by `cp`, identical.

Shared surfaces: the output of `approve.test.sh` (new `approve_cleanup_fails=` on a failed cleanup) and of `web-jobs.test.sh` (new failure text); `stop-buying.test.sh` (six new lines and one new FAIL); the `ApproveFlowTest.Unplant`, `Unstage` and `Watch` signatures (callers: `approve.test.sh`, `web-jobs.test.sh`, and `ci/install-tier/log.sh`, whose `Do` still compiles against a method that returns a value); `ci/tests/press-deadline-pins.test.sh` pins approve.test.sh literals, which are unchanged, and runs above; the `ci.yml` tier 3 time-limit comment cites stop-buying's 421 s, and the watcher runs beside the checks and adds no wall time (compare `stop_buying_seconds`); `ci/tests/addendum.test.sh` pins the addendum's E-105/E-122 text, which this story does not change. Standing criterion: every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** DW-688: the `ApproveTest` comment says 10 s. DW-703: `DataApiTest` judges the control and the readers by the active units (the license user list's non-Grace rows), names the holders with their Type, and the readers' check also asserts that a reading was taken. DW-711: `ApproveTest.TearDown`, `ApproveFlowTest.Unplant` and `Unstage` return the fixture's Unplant status, `OnAfterAllTests` in both classes returns it, `Plant` and the settle test assert it, and `approve.test.sh` and `web-jobs.test.sh` print a FAIL (with `approve_cleanup_fails=1` and `web_jobs_cleanup_fails=1`) and exit non-zero. A-1: `ApproveFlowTest.WatchUid` (the body of `Watch`, with an `announce` flag) times the real-kind Approve of `stop-buying.test.sh`, which waits for the watcher before the press.

**Files changed.**
- `src/OcuDocket/Test/Flow/ApproveTest.cls` -- comment (10 s) and `TearDown() As %Status`.
- `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls` -- status returns and asserts, `WatchUid`.
- `src/OcuDocket/Test/Product/DataApiTest.cls` -- `Sample`, `NewHolder`, active-unit control and readers.
- `ci/tier3/approve.test.sh`, `ci/tier3/web-jobs.test.sh` -- cleanup status, FAIL and non-zero exit.
- `ci/tier3/stop-buying.test.sh` -- watcher, handshake, six timing lines, the timing check.
- This spec. No footprint extension, no held file, no product code.

**Review.** 26 findings: high 0, medium 5, low 17, false 3, maybe-false 1. Patched (grouped into 3 medium and 4 low entries): the ready handshake, the readers' reading count, the `ApproveFlowTest` mutation run, the web-jobs cleanup counter, the empty-mark guard and the empty-outside guard. Deferred: none. Every rejected finding and its reason is in the Review Triage Log. Follow-up review recommended: true, because three medium entries were patched after the first review, and the handshake loop (30 tries, each a session) and the readers' reading count each ran once after their patch.

**Red and green per entry.**
- DW-688: comment only, no mutation; the comment's 50 - 5 - 30 - 5 = 10 matches `room`.
- DW-703: old class with a second holder (`ocudocket-other`) red at "the sampler saw the control's unit, 1 plus 1"; the fixed class green with the same change (`1 active units plus 1 (read 3) and a new holder ocudocket-control`). `Hold` without `Login`: red at the same text. A reader that logs in: red at "never went above" (peak 2). Readings off (`now` = -1): red at "the license user list was read while the jobs ran: 0 readings". Fixed class alone: green, holders `00 1 User; ocudocket-control@00 1 User`. No Grace row showed in 3 tries (E-122: the unit is gone within about 2 s), so the Grace exclusion was not met by a live row.
- DW-711: `Unplant` returning `ERROR #5001: e33-9 unplant` gives `ApproveTest` red at `OnAfterAllTests`; `ApproveFlowTest` red at `Plant`, the settle test and `OnAfterAllTests`; `web-jobs.test.sh` `FAIL web jobs: the stack was not unstaged: ...`, `web_jobs_fails=1`, `FAIL web jobs: the cleanup did not finish quietly: ...`, `web_jobs_cleanup_fails=1`, rc 1; `approve.test.sh` `approve_cleanup_fails=1`, rc 1. Unmutated: `ApproveTest`, `ApproveFlowTest`, `web-jobs.test.sh` (`web_jobs_fails=0`) and `approve.test.sh` (`approve_fails=0`, the `approve_queued_*` lines as before) green.
- A-1: wrong uid `stop-buying__zz` gives `FAIL timing: the Approve's timing was not read` (rc 1); `WatchUid` without its announce line gives `FAIL timing: the watcher was not polling before the press`, `stop_buying_fails=1`. Unmutated: `stop_buying_fails=0`.

**A-1 measured (local stack, `ci/tier3/stop-buying.test.sh`, last run; the run before it is in parentheses).**
```
stop_buying_approve_start_seconds=0.040 (0.041)
stop_buying_before_wait_seconds=2.226 (2.248)
stop_buying_left_workflow_seconds=4.980 (4.898)
stop_buying_after_wait_seconds=1.440 (1.260)
stop_buying_outcome_seconds=6.420 (6.158)
stop_buying_outside_wait_seconds=3.706 (3.549)
stop_buying_seconds=161 (140)
```
After the wait 1.440 s is under the reserve of 3.8 s, and outside 3.706 s is under the room of 10 s. No reading is a finding for the lead. The E-146 sentence in Design Notes is filled with these numbers (Needs planning change: addendum E-146, add after the Story 33.6 sentence). The values are local (inference for a hosted runner).

**Verification performed.** `DataApiTest` alone green (4 readings; holders with Type in the log); `ApproveTest`, `ApproveFlowTest` alone green; `web-jobs.test.sh`, `approve.test.sh`, `stop-buying.test.sh` green; `ci/tests/press-deadline-pins.test.sh` `press_deadline_pins_fails=0`; `python3 -I ci/clock.py check` all PASS; `bash -n` on the three scripts rc 0; `bash ci/static-checks.sh` rc 0. Each mutation was applied, seen red and restored (`git status --short` unchanged). Stacks `e33-9a` to `e33-9d` and each `stopbuy` stack were taken down.

**Residual risks.** The handshake adds up to 30 one-second sessions to `stop-buying.test.sh` only when the watcher is slow to start. The readings are local; the hosted tier 3 log gives the hosted ones. `NewHolder` relies on the control showing as `ocudocket-control@<host>` in `%SYSTEM.License:UserList`, which held on this image. `ci/install-tier/log.sh` (held by Epic 26) still discards `Unstage`'s status, and its stack goes down on the next line.
