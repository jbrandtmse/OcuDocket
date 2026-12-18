---
title: 'Story 3.0: Epic 2 deferred cleanup: IPM readiness matches Docker, and the after-install wait judges only this install''s rows'
type: 'bugfix'
created: '2026-12-03'
status: 'done'
baseline_revision: 'ebe42ff7a4dbe2d17ed9e47dd3ca99f7707f0b63'
baseline_commit: 'ebe42ff7a4dbe2d17ed9e47dd3ca99f7707f0b63'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['multiple-goals', 'oversized']
deferred:
  - summary: >-
      The architecture spine's AD-17 text, `epics.md` (AR-20, the IsReady story criterion and the line saying ready means the
      installer has ended) and addendum E-115 still describe the IPM path as ready when the installer has ended.
    evidence: |-
      Only the spine's Conventions row Ready was amended at plan time. After this story the IPM branch of IsReady() reads the step
      after the install's passed record for the install that ended last (Config.AfterInstallOutcome()).
    location: >-
      _bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-17)
    severity: low
---

<intent-contract>

## Intent

**Problem:** On the IPM path (no sibling folder) `SavedCopy.IsReady()` answers ready as soon as `Install()` records its end, before the step after the install has run or even when it failed, while on the Docker path the ready marker waits for both (Epic 1 R-9). And `AfterInstall.WaitListed` counts every failed or unlisted head-object row ever written, so a candidate that failed in an earlier life of the instance stops every later install (Epic 2 R-3).

**Approach:** On the IPM path, ready means the step after the install recorded `passed` for the install that ended last (its record is already keyed to `installEnded`). `Install()` records the instant it started, and `WaitListed` counts only rows whose product write time (`lastUpdatedTime`) is at or after that instant.

## Boundaries & Constraints

**Always:** `SavedCopy.IsReady()` stays the one ready method, and the Docker branch (the ready marker) is unchanged. Install-time commands stay admitted while the instance is not ready (`Changes.Admits`, unchanged). With no start instant recorded, `WaitListed` counts every row, as it does today (the safe side). The stop messages (`FailedMessage`, `NotListedMessage`, `UnreadableMessage`) and the poll timing are unchanged. The start instant comes from `OcuDocket.Core.Clock.Now()`. Install-level and destructive checks run only on throwaway stacks from `ci/stack.sh`. Slot A runs only pure tests and tests that put `^OcuDocket.Config` back.

**Never:** no new field in the status call (`contract/status.json` is closed, and Epic 3 adds nothing to `contract/`). No edit to `ci/seams.txt` (the `ready` seam signature stays `ClassMethod IsReady() As %Boolean`). No new column on a head object. No change to `docker/*` or to the healthcheck. No contended path. No other clock read.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| IPM, step not yet run | no folder; `installEnded` set; no `afterInstall` record, or one whose `for` differs from `installEnded` | `IsReady()` 0 | none |
| IPM, step failed | `afterInstall` = `failed`, `for` = `installEnded` | `IsReady()` 0 and `Config.AfterInstallOutcome()` = `failed` | none |
| IPM, step passed | `afterInstall` = `passed`, `for` = `installEnded` | `IsReady()` 1 | none |
| IPM, repeat install | a new `installEnded`, while the record still names the earlier one | `IsReady()` 0 until the new step records `passed` | none |
| Docker | folder exists | the marker alone decides, whatever `afterInstall` says (existing tests) | none |
| Older rows | a failed row and an open row with no `listedAt`, both written before `since` | `WaitListed` passes and says `STEP listed every candidate is listed` | none |
| Newer failed row | a failed row written at or after `since` | stops with `FailedMessage` | as today |
| Newer unlisted row | an open row with no `listedAt`, written at or after `since`, still unlisted when the time runs out | stops with `NotListedMessage` | as today |
| No start instant | `since` empty | every row counts (today's behavior) | none |
| Consumer: change item | IPM path, step not passed | `OcuDocket Changes` refuses a command that is not install-time with `not-open`, and runs an install-time command (`Admits` reads `IsReady()`, unchanged) | as today |

</intent-contract>

## Code Map

- `src/OcuDocket/Core/SavedCopy.cls` L35-L44 -- `IsReady()`. The IPM branch is L43 (`InstallEnded() '= ""`): the gap R-9 names.
- `src/OcuDocket/Core/Config.cls` L228-L239 -- `RecordInstallEnded()` and `InstallEnded()`, the siblings that the new `RecordInstallStarted()` / `InstallStarted()` / `AfterInstallOutcome()` extend.
- `src/OcuDocket/Ops/AfterInstall.cls` L87-L96 -- `RecordAfterInstall`, the only writer of `^OcuDocket.Config("afterInstall")` (`passed`|`failed`) and `("afterInstall","for")` = the `installEnded` it ran for. It is read only from now on. L181-L220 is `WaitListed` (the failed count at L198, the open count at L204). L222-L237 is `CountRows(object, condition)`, a concatenated `SELECT COUNT(*)`.
- `src/OcuDocket/Ops/Installer.cls` L76-L104 -- `Install()`. Its first lines are `RecordPythonStamp()` and then `Config.Record()`, and its last step is `RecordInstallEnded()`. `ScheduleAfterInstall` (L448) and `AfterInstallJob` (L462) are the IPM path's after-install job, unchanged.
- `src/OcuDocket/Flow/Changes.cls` L20-L24 and L32 -- `Admits(command, IsReady())`: the consumer of readiness. Unchanged.
- `src/OcuDocket/Test/Core/SavedCopyTest.cls` L109-L127 -- two IPM tests that pin ready = install ended, which this story replaces. Its setup and teardown (L10-L33) save and restore only `installEnded`.
- `src/OcuDocket/Test/Core/ConfigTest.cls` L183-L198 -- the `InstallEnded` tests, the pattern for the new ones (the whole `^OcuDocket.Config` is saved and restored).
- `src/OcuDocket/Test/Ops/StepOneDeclarationsTest.cls` L182-L254 -- the round-trip test whose `WaitListed` asserts (L233-L243) use rows written after the stack's install. Helpers: `Make` (L114), `SqlRow` (L95), and cleanup in `OnAfterOneTest`. It runs on a stack only.
- `src/OcuDocket/Test/Ops/InstallerTest.cls` L54-L107 -- `TestInstallRecordsItsEndLast`, the source-order needles of `Install()`.
- `ci/install-tier/ipm.sh` L237-L262 -- the `clean` case reads `IsReady()` 1 (L237-L242) BEFORE it waits for `afterInstall` `passed` (L247-L261). Under the new rule that order races, so it must change. Header L9-L19.
- `irislib/SC/Core/Data/TimeStampedData.cls` -- the product's `recordCreatedTime` (on insert) and `lastUpdatedTime` (on insert and update), computed from `$ZTIMESTAMP` (UTC), `%DateTime`. Addendum E-130 (spec 2.3) lists both on every custom object's definition. Whether a custom object's `lastUpdatedTime` is UTC, ODBC-shaped, comparable with a bound string, and moved by a data API `Update` is an (inference) until it is measured (Task 1).

## Tasks & Acceptance

**Execution:**
1. Measure first, on a throwaway stack (`ci/stack.sh up --name m30`, removed with `down`). Run `Installer.RunDeclarations()` with `^OcuDocket.Config("steps")` = `"0 1"`, saving and restoring `^OcuDocket.Config`. Then create one `OcuHumidPeriod` row through `DataApi.Create`, read `lastUpdatedTime` by SQL next to `Clock.Now()`, `Update` its `listedAt` after `Hang 2`, and read it again. Record under Design Notes: the column's form, that it is UTC, that `Update` moves it, and that `COUNT(*) ... WHERE lastUpdatedTime >= ?` with a bound value counts correctly. Delete the row. If `lastUpdatedTime` is not moved by an update, use the column that records the latest write and say why. If no column records the write time, HALT `blocked` with the measurement.
2. `src/OcuDocket/Core/Config.cls` -- add `RecordInstallStarted()` (`^OcuDocket.Config("installStarted")` = `Clock.Now()`), `InstallStarted()`, and `AfterInstallOutcome()`. The outcome method answers `passed` or `failed` when `installEnded` is set and `("afterInstall","for")` equals it, and empty otherwise. These extend the `InstallEnded` siblings.
3. `src/OcuDocket/Core/SavedCopy.cls` -- the IPM branch of `IsReady()` becomes `AfterInstallOutcome() = "passed"`. Rewrite the doc comment (contract only).
4. `src/OcuDocket/Ops/Installer.cls` -- `Install()` calls `Do ##class(OcuDocket.Core.Config).RecordInstallStarted()` right after `RecordPythonStamp()` and before `Config.Record()`. Add one sentence to the doc comment.
5. `src/OcuDocket/Ops/AfterInstall.cls` -- `WaitListed` gains a last argument `since As %String = {##class(OcuDocket.Core.Config).InstallStarted()}`. `CountRows` gains `since As %String = ""`: when it is not empty, it adds `AND (lastUpdatedTime IS NULL OR lastUpdatedTime >= ?)`, binding `since` in the form Task 1 measured (expected `$Translate(since, "TZ", " ")`). Both counts in `WaitListed` pass `since`. Update the doc comments to say that only rows written since the install started count, and that an empty `since` counts every row.
6. `src/OcuDocket/Test/Core/SavedCopyTest.cls` -- setup and teardown also save and restore the `^OcuDocket.Config("afterInstall")` subtree (by `Merge`). Rewrite the two IPM tests to cover the first four matrix rows: not ready with `installEnded` alone, not ready with a `passed` record for another instant, not ready with `failed` for this one, and ready with `passed` for this one. The method count stays 10.
7. `src/OcuDocket/Test/Core/ConfigTest.cls` -- add `TestInstallStartedIsEmptyUntilRecorded` (the form is ISO 8601 UTC with Z) and `TestAfterInstallOutcomeBelongsToTheInstallThatEnded` (empty with no record, empty for another instant, `passed`, `failed`). 27 becomes 29.
8. `src/OcuDocket/Test/Ops/StepOneDeclarationsTest.cls` -- add `TestTheWaitJudgesOnlyRowsWrittenSinceTheInstallStarted`. Like the round-trip test, it first asserts that an install has ended and runs `Installer.RunDeclarations()`. Through `Make`, create a failed period and an open period with no `listedAt`, then `Hang 2` and take `since` = `Clock.Now()`. Then: `WaitListed(5, .report, head, since)` passes. With `since` from before the rows, it fails with `FailedMessage`. With `^OcuDocket.Config("installStarted")` set to the later `since` and no argument given, it passes (the default reads the record). After `Hang 2`, a failed row created past `since` fails with `FailedMessage`. Restore it all through the class's existing cleanup. 8 becomes 9.
9. `src/OcuDocket/Test/Ops/InstallerTest.cls` -- in `TestInstallRecordsItsEndLast`, assert that `Config).RecordInstallStarted()` is found after the stamp and before `Config).Record()`. The method count stays 17.
10. `ci/install-tier/ipm.sh` -- in `clean`, move the `IsReady()`/`Folder()` check after the `afterInstall` `passed` wait. Then, on the same stack, set `^OcuDocket.Config("afterInstall")` to `failed`, expect `IsReady()` 0, put back `passed`, and expect 1. Each is a `pass`/`fail` line. Update the header lines.

**Acceptance Criteria:**
- Given an IPM-path instance (no sibling folder) whose step after the install has not recorded `passed` for the install that ended last, when `SavedCopy.IsReady()` is asked, then it answers 0, and it answers 1 only once that step has passed. `SavedCopyTest` pins this on slot A and goes red when the IPM branch reads `InstallEnded()` alone (R-9). And on a real IPM clean install (`--ipm clean`), `IsReady()` reads 1 once the step has recorded `passed`, and 0 with the record forced to `failed`.
- Given a failed row and an unlisted row written before the install started, when the step after the install waits, then it passes, and a row of either kind written since the start still stops it with the existing message. `StepOneDeclarationsTest` pins this on a stack and goes red when every row is counted (R-3).
- Given this story's changes, when the install tier (default, `--demo`, `--ipm clean`, `--stops after-install`) and tier 2 run on throwaway stacks, then all pass. Every new case runs on a throwaway stack only.

### Review Findings

Code review 2026-12-04 (full, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 29 raw findings: 19 grouped into 12 entries (high 1, medium 3, low 8), and 10 rejected, plus the rejected parts of two grouped findings).

- [x] [Review][Patch] [high, AD-7] Every `Install()` moved the start forward, so a repeat on the volume of a stopped install no longer saw that install's failed candidate. AD-7 says "A stopped install is not repeated on its volume, because its failed candidate stays failed". On the Docker path a restart re-runs the first install (`docker/after-start.sh`: no flag and no `saved/`), so the wait would pass and the saved copy would hold a failed candidate (E-55). A repeat that started before the earlier install's step had judged also moved the window. Fix: `RecordInstallStarted()` keeps an earlier instant while the install that ended last has no passed step after it. Fix-risk med: install-path semantics, though no CI case repeats after an install whose step did not pass. [src/OcuDocket/Core/Config.cls:243]
- [x] [Review][Patch] [medium, Rule 19] `TestTheWaitJudgesOnlyRowsWrittenSinceTheInstallStarted` asserted that the whole `OcuHumidPeriod` table was empty, a state it did not create (Story 3.1's install-time rows would turn it red). Fix: assert only that the test's own uids are absent. Fix-risk low. [src/OcuDocket/Test/Ops/StepOneDeclarationsTest.cls:268]
- [x] [Review][Patch] [medium, Rule 19] No test showed that an older row updated since the start counts (the Design Notes' reason for `lastUpdatedTime`), so `recordCreatedTime` in `CountRows` stayed green. Fix: update an older open period after the instant and expect `NotListedMessage`. Fix-risk low. [src/OcuDocket/Test/Ops/StepOneDeclarationsTest.cls:259]
- [x] [Review][Patch] [low] The `IsReady()` doc comment said the instance is not ready "while a repeat install has not yet been followed by a passing step", but while the repeat's own `Install()` runs, the install that ended last is still the earlier one (DW-16). Fix: state the contract as the code keeps it. [src/OcuDocket/Core/SavedCopy.cls:38]
- [x] [Review][Patch] [low] The `ipm.sh` header did not mention the start-record field of the `clean` ready line. [ci/install-tier/ipm.sh:18]
- [x] [Review][Patch] [low] The `AfterInstall.Run` doc comment said it waits until every candidate is listed, with no "written since the install started". [src/OcuDocket/Ops/AfterInstall.cls:39]
- [x] [Review][Patch] [low] The `If ended = "" Quit ""` guard of `AfterInstallOutcome()` was unpinned: the "no install that has ended" assertion passed through the `for` mismatch instead. Fix: add a record with no `for` and no install that has ended. [src/OcuDocket/Test/Core/ConfigTest.cls:210]
- [x] [Review][Patch] [low] `InstallStarted() = since`, right after setting the node, could fail only if the getter read another node. Fix: remove it. [src/OcuDocket/Test/Ops/StepOneDeclarationsTest.cls:287]
- [x] [Review][Patch] [low] The `--changes` install-tier case calls `WaitListed(5,.rep)` with the new default `since`, and is the one case whose install-time command writes a head row the real step judges, but it was not run. Fix: run it once on the final tree. [ci/install-tier/changes.sh:429]
- [x] [Review][Defer] [medium] On the IPM path, presses are now refused `not-open` until the background step after the install records `passed`, and a failed step is visible only in `^OcuDocket.Config("afterInstall")`. Meanwhile `docs/readme/40-ipm.md` tells the reader to sign in right after the install. [docs/readme/40-ipm.md:38] — deferred: public-facing text outside the footprint (veto window), escalated for the decision sheet (DW-147).
- [x] [Review][Defer] [low] The IPM path still answers ready while a repeat `Install()` runs, until `RecordInstallEnded()`. This is pre-existing (DW-16, wontfix-accepted); only the doc comment was new (patched above). [src/OcuDocket/Core/Config.cls:258] — deferred: DW-16 occurrence.
- [x] [Review][Defer] [low] Task 1's measurement of `lastUpdatedTime` (UTC, its form, moved by an update, comparable with a bound value) is only in these Design Notes, not in an addendum E-row. [_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md] — deferred: planning artifact (lead); wontfix-accepted with a reopen probe (DW-148).
- [x] [Review][Defer] [low] AD-7's text "It stops, naming the check, when any candidate is failed" no longer matches. Under A-7 (this story), a failed candidate written before the start of the earliest install not yet followed by a passing step does not stop the wait. [_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md:195] — deferred: a spine text amendment is the lead's (Rule 20, veto window), as with DW-145 (DW-149).

**Rejected:**
- edge: `testOffset` present while `Install()` runs. Low: only tests set the node and each kills it, and the proposed guard would add a second clock read (AD-3).
- edge: a condition with a top-level OR. False: both callers pass fixed conditions with no top-level OR.
- edge: a malformed `since`. False: `since` is only `Clock.Now()` output, the empty string, or a test literal.
- edge: the IPM job gives up and leaves no record. Low: `JobPolls` is 1800 (30 minutes of IPM's transaction), the spec names it as a residual risk, and the fix adds branches to Story 1.17's job.
- edge: the window between Kill and Set in `RecordAfterInstall`. Low: the writer is unchanged, and a second run for the same install happens only by hand.
- edge: an earlier-life failed row updated after `since`. False: AD-27 never writes a failed record again.
- edge (claim): NULL `lastUpdatedTime` rows of any age count. False: the doc comment states it, and product rows always carry the column (Task 1). The refused-run part is fixed by the high patch above.
- verification-gap: the new test neither saves nor clears `testOffset`. Low: it can only cause a false failure after an interrupted run of another test.
- verification-gap: AC 3 has no mutation. False: AC 3 is a run gate, and its line says why.
- blind: `ipm.sh clean` reads no readiness after its real repeat install. Low: `SavedCopyTest` pins the matrix row, and the fix adds a wait loop to an install-tier case. Its race part (the third run moving the second run's window) is closed by the high patch.
- blind: the pass line `STEP listed every candidate is listed` overstates. Spec-bound: the matrix row "Older rows" pins that text. The doc-comment part is patched above.
- acceptance: the claim that "a row written in the start's own second counts" holds only if `Clock.Now()` truncates. Maybe-false, and at most low, since head rows are written long after the start. To settle it, check whether `$ZDateTime` with precision 0 rounds.

## Spec Change Log

## Review Triage Log

### 2026-12-04 — Review pass
- verdicts: 22 findings — high 0, medium 2, low 20, false 0, maybe-false 0
- findings:
  - `[low]` `[reject]` Blind: the new `mutation:` lines repeat the earlier mutation bullets — a fix edits this build's spec.
  - `[low]` `[defer]` Blind: the spine's AD-17 text (and `epics.md` AR-20, the `IsReady` story criterion and the addendum E-115) still say the installer has ended on the IPM path — the Conventions row was already amended at plan time; the rest are planning artifacts and an AD, which only the lead may amend (Rule 20). Deferred to the lead.
  - `[low]` `[reject]` Blind: no install-tier check of readiness across a repeat install — the repeat-install matrix row is pinned by `SavedCopyTest`; an install-tier case would add a second install to the run for no new branch.
  - `[low]` `[reject]` Blind: a failed step leaves the IPM instance not ready with no stated recovery — this is the intent ("failed means not ready"); the repeat install is the recovery.
  - `[low]` `[reject]` Blind: the forced-failed record stays if a later `ipm.sh` session fails — the put-back is the next unconditional command and the stack is torn down on failure.
  - `[low]` `[reject]` Blind: an empty or advanced `installStarted` — an empty record counts every row by the spec; a refused repeat install moves it forward only until the next install records its own, and the earlier install's step has already run.
  - `[low]` `[reject]` Intent audit, reading A3 (ready also needs the job running): weak reading the intent does not support; descriptive finding, no action.
  - `[low]` `[reject]` Intent audit: tests call the methods directly with hand-set globals and not through `Changes.Handle` — the spec's Integration AC pins `Changes.Admits` on Docker stacks by `ChangesTest` and `Admits` is unchanged; `ipm.sh` exercises the real record.
  - `[low]` `[reject]` Edge: the job gives up or dies, no record, never ready — by-design (spec-bound): ready is the step's passed record.
  - `[low]` `[reject]` Edge: `RecordAfterInstall` Kill-then-Set window — the writer is unchanged by this story (AD-13) and a re-run only follows a repeat install.
  - `[low]` `[reject]` Edge (also Verification gap): `Clock.Now()` honors `^OcuDocket.Clock("testOffset")` against the product's real write time — AD-3 and the spec require `Clock.Now()`; the offset is a test node never set in an install.
  - `[low]` `[reject]` Edge: a repeat install refused after `RecordInstallStarted` moves it forward — same as above, no reachable harm.
  - `[low]` `[reject]` Edge: a top-level OR in a `CountRows` condition — both callers pass fixed conditions with no top-level OR.
  - `[low]` `[reject]` Edge: a malformed `since` — `since` is only ever `Clock.Now()` output or the empty string.
  - `[low]` `[reject]` Edge (also Verification gap): the NULL `lastUpdatedTime` arm and the `>=` boundary are unpinned — product rows always carry a write time (Task 1), so a NULL row needs a hand-made fixture; a design choice on the safe side, not an AC.
  - `[low]` `[reject]` Edge: an instance installed before this change reads not ready until a repeat install — nothing is released yet; no upgrade path exists.
  - `[low]` `[reject]` Edge: the repeat-install matrix row has no install-tier check (same as the blind finding above).
  - `[medium]` `[patch]` Verification gap: `Install()` recording `installStarted` is pinned only by a source-text needle — patched: the `ipm.sh` `clean` ready line now also reads that `installStarted` is set and not after `installEnded` on a real IPM install (`RES ready 1||passed|1`).
  - `[medium]` `[patch]` Verification gap: the Docker branch ignoring `afterInstall` is unpinned (an `||` mutation stays green) — patched: `TestIsReadyOnTheDockerPathFollowsTheMarker` now sets a passed record with no marker (not ready) and a failed record with the marker (ready); mutation observed red.
  - `[low]` `[patch]` Verification gap: the `ipm.sh` half of AC 1 has no `mutation:` line, and AC 3 has none — patched: the `ipm.sh` mutation is recorded (observed red on a mutated tree); AC 3 is stated as run-pinned.
  - `[low]` `[reject]` Verification gap: the `InstallStarted() = since` assertion is tautological and the test relies on `Rows = 0` and a clean clock offset — the wait call right after it is the real check; the `Rows` guard follows the sibling round-trip test.
  - `[low]` `[reject]` Verification gap: the refused-repeat-install `installStarted` move is untested — same as the edge finding above.

## Design Notes

**Governing ADs:** AD-17 (one ready method in `OcuDocket.Core`; the IPM branch is "the installer has ended"), AD-12 (on both paths the installer's steps end with the install-time commands and the wait until every candidate is listed), AD-7 (the wait stops on a failed candidate), AD-27 (a failed, settled or withdrawn record is never written again, so its write time stays old), AD-3 (the start instant is a time OcuDocket records, through `Clock.Now()`), AD-13 (`AfterInstall.RecordAfterInstall` stays the one writer of the after-install record; `Config` only reads it) and AD-22 (install and destructive cases run on throwaway stacks).

**No AD conflict.** AD-12 lists the commands and the wait among "the installer's steps, on both paths", so "the installer has ended" in AD-17 includes the step after the install. The Conventions row **Ready** still says "the `installEnded` record ... (IPM path)". **For the lead (Rule 20, apply-and-report):** that row should read "the step after the install recorded `passed` for the install that ended last (`Config.AfterInstallOutcome()`)". This plan does not edit the spine.

**Decided in-stage:**
- The status call is out of scope for R-9: it carries no readiness field (`StatusPayload` has `additionalProperties: false`), and its answer does not depend on readiness on either path. It already answers the same on both paths, so nothing changes there.
- "Failed when it failed": on the Docker path a failure leaves no marker and a `failed` file that only `install.sh` reads. On the IPM path `IsReady()` is 0 and `AfterInstallOutcome()` says `failed`. No new caller-facing surface is added.
- "Written since the install started" uses the product's `lastUpdatedTime` against a new `installStarted` record, the first thing `Install()` records after the Python stamp. Why not the alternatives: a head-object column would change stored data (a veto category); `installEnded` misses rows written during a repeat install before its end; a `MAX(%ID)` mark judges creation, not writes, and would hide an older open row that this install updates. `installStarted` is install bookkeeping beside `installEnded`, not business data.
- Rows with a NULL `lastUpdatedTime` count (the safe side; product default 2).

**Measured (Task 1, throwaway stack `m30`, removed):** after `RunDeclarations()` with steps `0 1`, one `OcuHumidPeriod` row made through `DataApi.Create`:
- `lastUpdatedTime` and `recordCreatedTime` read by SQL as `%DateTime` text of the form `YYYY-MM-DD HH:MM:SS.mmm` (a space, no `T` or `Z`, milliseconds).
- They are UTC: they read `2026-12-04 03:53:01.419` beside `Clock.Now()` = `2026-12-04T03:53:01Z` and `$ZTimeStamp` of the same instant.
- On insert both columns are equal. A `DataApi.Update` of `listedAt` after `Hang 2` moved `lastUpdatedTime` (`03:53:01.419` to `03:53:03.484`) and left `recordCreatedTime` alone. Rows an update touches therefore count as written since.
- `COUNT(*) ... WHERE uid = ? AND (lastUpdatedTime IS NULL OR lastUpdatedTime >= ?)` with a bound string counts correctly: bound `$Translate(Clock.Now(), "TZ", " ")` taken between the create and the update counted the row (1), a bound of `2099-01-01 00:00:00` counted 0, and a bound from before the create counted 1. A bound is a whole second, the column holds milliseconds, so a row written in the start's own second counts (the safe side). The `T`/`Z` form does not compare with the column's space form, so the bound is translated.
- The probe row was deleted (the table held 0 rows afterwards) and `^OcuDocket.Config` was put back.

**Extend, don't copy (Rule 2):** the new `Config` methods extend `RecordInstallEnded`/`InstallEnded`, `CountRows` gains an argument instead of being copied, and the new tests reuse `StepOneDeclarationsTest`'s `Make` and cleanup and `SavedCopyTest`'s double `SavedCopyFolder`.

**Integration ACs (Rule 1/2):** this story introduces no service. Consumed-by: `OcuDocket.Flow.Changes` (`Admits`, existing: a command that is not install-time is refused `not-open` until ready; pinned on Docker stacks by `ChangesTest`), Story 3.1 (its install-time recompute is admitted before ready and is the first writer of head rows the wait judges), and Epic 7's weather service (no fetch until ready, AD-20). Consumes: Stories 1.3 (ready), 1.17 (the step after the install), 2.3 (`OcuHumidPeriod` head) and 2.6 (`Ops/AfterInstall.cls`).

**Ledger inbox:** none.

## Verification

Export `TMPDIR` as the session scratchpad. Make folders only with `mktemp -d "$TMPDIR/ocd.XXXXXX"` and never remove them (Rule 22). Build the after tree from the working tree as in Story 2.6: a `GIT_INDEX_FILE` in the scratchpad, `git add -A`, `git write-tree`, then `bash ci/release-tree.sh <new folder> --ref <tree>`. Give each install-tier run its own `cp -R` copy under a new folder name. Run each command in its own foreground call with `timeout: 600000`, one stateful run at a time, with its log in the scratchpad. When the harness moves a run to the background, wait for it (common.md) and never start it again. A stack session runs one class with `Set ^UnitTestRoot="/tmp/ocd-unit"`, `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")` and `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")`.

**Commands:**
- (loop) Slot A: first `iris_server_info` (`server: "ocudocket-slot-a"`), which must report 2026.1 on port 1960. Then `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of `Core.Config`, `Core.SavedCopy`, `Ops.AfterInstall`, `Ops.Installer` and the four test classes. Then one `iris_execute_tests` call per class: `OcuDocket.Test.Core.SavedCopyTest` (10/10), `OcuDocket.Test.Core.ConfigTest` (30/30 after code review; 29/29 before) and `OcuDocket.Test.Ops.InstallerTest` (17/17). Expected: every class passes, and its count equals its `Test` methods.
- (loop) `bash ci/static-checks.sh` -- exit 0. The clock check finds no new clock read. `python3 -I ci/signature.py print | diff - ci/seams.txt` prints nothing.
- (loop) `bash ci/stack.sh up --name s30 > "$TMPDIR/s30.log" 2>&1; echo rc=$?`, then one `ci/stack.sh session --name s30 SC` per class: `OcuDocket.Test.Ops.StepOneDeclarationsTest` (9/9) twice, then `OcuDocket.Test.Ops.AfterInstallTest`. After that, `bash ci/stack.sh down --name s30`, and `ci/stack.sh ls` lists no `s30`. Expected: all pass.
- (loop) `bash -n ci/install-tier/ipm.sh`, then `bash ci/tests/install-tier-cli.test.sh` and `bash ci/tests/tier-checks.test.sh` -- exit 0.
- (once) `bash ci/install-tier.sh --tree "$D" --ipm clean --down > "$TMPDIR/ipm-clean.log" 2>&1; echo rc=$?` -- rc=0, FAIL 0, and the new `IsReady()` lines pass after the `afterInstall` `passed` line.
- (once) `bash ci/install-tier.sh --tree "$D" --down` (the default install) -- rc=0, FAIL 0.
- (once) `bash ci/install-tier.sh --tree "$D" --demo --down` -- rc=0, FAIL 0.
- (once) `bash ci/install-tier.sh --tree "$D" --stops after-install --down` -- rc=0, FAIL 0.
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- PASS, methods equal the `Test` methods (4 more than the run before this story after code review; 3 before it), `status_fails=0`, and no stack is left.
- (once, code review) `bash ci/install-tier.sh --tree "$D" --changes --down` -- rc=0, FAIL 0: the one case whose install-time command writes a head row that the real step's `WaitListed` judges with the default `since`.

**Shared surfaces:** `^OcuDocket.Config` gains the node `installStarted`. Tests that save and restore the whole record are unaffected. The IPM meaning of `IsReady()` changes, which `SavedCopyTest` and `ipm.sh` `clean` assert. Method counts change: `ConfigTest` 27 to 30 (29 before code review) and `StepOneDeclarationsTest` 8 to 9, and the tier 2 totals rise by 4 methods (3 before code review). `installStarted` moves only after an install whose step passed (code review, AD-7). The `ipm.sh` `clean` PASS count changes. `InstallerTest`'s `Install()` needles change. The `ready` seam in `ci/seams.txt` does not change. Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; apply each, observe red, revert with `git checkout --` or `cp`, then check `git status --short`):**
- AC 1: the IPM branch of `IsReady()` put back to `InstallEnded() '= ""` -> `SavedCopyTest` red on slot A.
- AC 2: `WaitListed` passing an empty `since` to both counts -> `StepOneDeclarationsTest` `TestTheWaitJudgesOnlyRowsWrittenSinceTheInstallStarted` red on a stack (`s30b`, removed).
- AC 3: pinned by the install-tier and tier 2 runs, not by a mutation.
- mutation: AC 1 `SavedCopyTest` -- the IPM branch of `IsReady()` put back to `InstallEnded() '= ""`: `TestIsReadyOnTheIpmPathFollowsTheStepAfterTheInstall` and `TestIsReadyWithNoSiblingFolderFollowsTheStepAfterTheInstall` red on slot A (8 of 10 pass); reverted, tree byte-identical.
- mutation: AC 1 `SavedCopyTest` Docker branch -- `Quit Exists(marker) || (AfterInstallOutcome() = "passed")`: `TestIsReadyOnTheDockerPathFollowsTheMarker` red on slot A (9 of 10 pass); restored from a copy, `git diff --stat` unchanged.
- mutation: AC 1 `ci/install-tier/ipm.sh` `clean` -- the IPM branch of `IsReady()` put back to `InstallEnded() '= ""` in a tree built from the working tree: the line "with the record forced to failed" read `RES ready 1|failed` and failed (install-tier exit 1, one FAIL); the final tree passes with no FAIL. The mutation was in the tree built for the run only; the working tree was restored from a copy.
- mutation: AC 3 -- none: pinned by the install-tier and tier 2 runs themselves.
- mutation: AC 2 `TestTheWaitJudgesOnlyRowsWrittenSinceTheInstallStarted` -- both `CountRows` calls in `WaitListed` given an empty `since`: the test red on stack `s30b` at "a failed row and an unlisted row written before the instant pass the wait" (the other 8 pass); reverted, `s30b` removed, `ci/stack.sh ls` empty.
- mutation: (QA) Task 2 / matrix row "repeat install", `Config.AfterInstallOutcome()` ignoring the `for` record (`If 0 Quit ""` in place of the `for` comparison): `ConfigTest` `TestAfterInstallOutcomeBelongsToTheInstallThatEnded` red at "a record for another instant: empty" (28 of 29 pass) and `SavedCopyTest` `TestIsReadyOnTheIpmPathFollowsTheStepAfterTheInstall` red at "a passed record for an earlier install" (9 of 10 pass), on slot A; restored with `git checkout --`, `git status --short` empty.
- mutation: (QA) Task 2 `Config.RecordInstallStarted()` writing an empty value: `ConfigTest` `TestInstallStartedIsEmptyUntilRecorded` red at "the record is ISO 8601 UTC with Z" on slot A; restored, tree clean.
- mutation: (QA) Task 4/9 `Install()` calling `RecordInstallStarted()` after `Config.Record()` instead of before: `InstallerTest` `TestInstallRecordsItsEndLast` red at "records the instant it started before the as-of date, dataset and steps" (16 of 17 pass) on slot A; restored, tree clean.
- mutation: (QA) Task 5 `WaitListed` default `since` of `""` instead of `Config.InstallStarted()`: `StepOneDeclarationsTest` `TestTheWaitJudgesOnlyRowsWrittenSinceTheInstallStarted` red at "with no argument the wait reads the install's recorded start" and "an unlisted row written since stops the wait" on throwaway stack `q30` (mutated class loaded into the stack's container from a copy; the working tree was not touched); restored, class passed 9/9 again.
- mutation: (QA) Task 5 `CountRows` binding `since` without `$Translate(since, "TZ", " ")`: the same test red at "an unlisted row written since" and "a failed row written since" on stack `q30`; restored, `q30` removed with `down`, `ci/stack.sh ls` lists no `q30`.
- mutation: (CR) AD-7, `Config.RecordInstallStarted()` without its guard, so the start always moves: `ConfigTest` `TestInstallStartedStaysUntilTheStepAfterAnInstallHasPassed` red on slot A at "an install that has not ended: the earlier start stays", "the step after the install that ended last failed: the earlier start stays ..." and "a passed step for an earlier install only: the earlier start stays". Restored from a copy, `git diff --stat` unchanged; `ConfigTest` 30/30.
- mutation: (CR) `Config.AfterInstallOutcome()` without `If ended = "" Quit ""`: `ConfigTest` `TestAfterInstallOutcomeBelongsToTheInstallThatEnded` red on slot A at "a record with no for and no install that has ended: empty". Restored from a copy, `git diff --stat` unchanged.
- mutation: (CR) AC 2, `CountRows` judging `recordCreatedTime` instead of `lastUpdatedTime`. A scratchpad copy was loaded into stack `cr30`'s container; the working tree was not touched. `StepOneDeclarationsTest` `TestTheWaitJudgesOnlyRowsWrittenSinceTheInstallStarted` went red at "an older unlisted row updated since counts as written since" and nowhere else. With the original loaded back, the class passed 9/9; `cr30` was removed with `down`, and `ci/stack.sh ls` is empty.
- (CR) Runs after the review patches: on slot A, `ConfigTest` 30/30 and `SavedCopyTest` 10/10. On stack `cr30`, `StepOneDeclarationsTest` 9/9 twice and `AfterInstallTest` 8/8. `ci/static-checks.sh` exits 0, the seams signature is unchanged, and `bash -n ci/install-tier/ipm.sh` passes. `--changes` on the final tree: rc 0, 32 PASS, 0 FAIL, stack removed. Not rerun: default, `--demo`, `--ipm clean`, `--stops after-install` and tier 2. Each runs only first installs and repeats after a passed step, where `RecordInstallStarted()` behaves as before, and the `ipm.sh` patch is a header comment.
- (QA) No test file was created: every matrix row and AC already had a pinning test. The "Consumer: change item" row is pinned by `ChangesTest` on Docker stacks (`Admits` reads `IsReady()` unchanged; the IPM-path readiness itself by `SavedCopyTest` and `ipm.sh`).

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** On the IPM path ready now means the step after the install recorded passed for the install that ended last (Config.AfterInstallOutcome(), read by SavedCopy.IsReady(); the Docker branch is unchanged). Install() records the instant it started (Config.RecordInstallStarted, right after the Python stamp), and AfterInstall.WaitListed counts only rows whose lastUpdatedTime is at or after it (an empty instant counts every row). Task 1 measured lastUpdatedTime on a throwaway stack: UTC, a space-separated form with milliseconds, moved by an update, comparable with a bound string (Design Notes).

**Files changed.**
- src/OcuDocket/Core/Config.cls: RecordInstallStarted, InstallStarted, AfterInstallOutcome.
- src/OcuDocket/Core/SavedCopy.cls: the IPM branch of IsReady() reads the step's passed record.
- src/OcuDocket/Ops/Installer.cls: Install() records its start.
- src/OcuDocket/Ops/AfterInstall.cls: WaitListed and CountRows take since.
- src/OcuDocket/Test/Core/SavedCopyTest.cls, ConfigTest.cls, Test/Ops/StepOneDeclarationsTest.cls, InstallerTest.cls: tests for the matrix rows (method counts 10, 29, 9 and 17).
- ci/install-tier/ipm.sh: clean checks readiness after the step's passed wait, forces the record to failed and back, and reads the start record.
- This spec: Design Notes (Task 1), Verification mutation lines, triage log.

**Review.** 22 findings: high 0, medium 2, low 20. Patched 3 (two medium, one low): the start record is now read on a real IPM install, the Docker branch is pinned against the step's record, and the ipm.sh mutation line is recorded. Deferred 1 (the spine AD-17 text and planning documents that still say the installer has ended; for the lead). Rejected 18, each with its reason in the Review Triage Log.

**Follow-up review recommended:** false (no high patched; two medium patched).

**Verification.** Slot A: SavedCopyTest 10/10 (also after the patch), ConfigTest 29/29, InstallerTest 17/17 (before the patch, unchanged since). ci/static-checks.sh, the install-tier CLI test, tier-checks test and the seams signature check exit 0. Stack s30: StepOneDeclarationsTest 9/9 twice and AfterInstallTest passed (before the review patches, which did not touch them). Install tier --ipm clean on the final tree: rc 0, no FAIL; tier 2: PASS, 39 classes, 311 methods. The default, --demo and --stops after-install install-tier runs passed before the review patches; the patches changed only ipm.sh and one test class, so they were not run again. Mutations observed red: IPM branch back to InstallEnded() (SavedCopyTest on slot A, and ipm.sh clean on a mutated tree), WaitListed with an empty since (StepOneDeclarationsTest on a stack), and the Docker branch reading the step's record (SavedCopyTest).

**Residual risks.** Only Install() records installStarted; another caller of WaitListed that relies on the default reads whatever was last recorded. If the after-install job gives up or dies, an IPM instance stays not ready until a repeat install (the intent's meaning of failed). Story 3.1's install-time recompute must write its head rows after Install() records its start. A fresh worktree needs npm ci in web/ before the install-tier runs.
