---
title: "Story 17.5: Epics 10, 11 and 20 clean-up: CI checks (the web spec split is Story 17.6's)"
type: 'chore'
created: '2026-12-09'
status: 'done'
baseline_revision: 'c153dfa5049bd18aacebe7493d8fa082e09e6101'
baseline_commit: 'c153dfa5049bd18aacebe7493d8fa082e09e6101'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-17-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized, multiple-goals]
deferred:
  - summary: >-
      The settle loop of the DW-510 count (re-read each second up to 90 s) is run by no committed test; the fake stack answers the counts.
    evidence: |-
      A single read in place of the loop leaves tier.test.sh green. A class that leaves a transient analysis the product's task completes within a minute would then fail falsely. A real-IRIS case with a delayed completion would settle it.
    location: >-
      ci/tier.sh:open_after_lines
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** Four checks of Epic 20's retrospective (A-3) do not test what Epic 20 changed: no test pairs a real restore with the feed counts (F-5), no `ci/readme.py` case shows a fractional humidity read rounded down as 89% (F-6), a release that switches on `health-view` without step 1 passes every check (F-9), and `ci/linux-static.sh` reuses any Chromium folder and copies ignored files (F-11). Also, one listed record whose detail is not JSON makes every list, decision and job read fail (DW-443), and no committed check sees a tier 2 class that leaves an uncompleted analysis behind (DW-510).

**Approach:** Add each missing check where its subject already lives: the offline install-tier case reads `/v1/feeds` after its restore, the README test gains the 89.58 case, `ci/steps.py` refuses `health-view` without `1` in `release/steps`, `ci/linux-static.sh` keys its Chromium cache to the lock file and copies only git's file list, `Flow.Lists.Listed` skips a record whose detail is not JSON with a logged warning, and `ci/tier.sh` fails a tier 2 class whose uncompleted analyses grow across it.

## Boundaries & Constraints

**Always:**
- In `src/OcuDocket/Flow/Lists.cls`, change only `Listed`: its detail parse and its own doc comment. This is the lead's grant of 2026-12-10. No other method, no `Include` line, no class doc line and no other Flow class changes.
- The `Listed` guard: inside `Try`, parse the detail into a variable and set a flag in `Catch`. After the block, if the flag is set, log a warning naming the object and the uid (not the detail text), then `Continue`. The log is `##class(Ens.Util.Log).LogWarning("OcuDocket.Flow.Lists", "Listed", text)`, the call `$$$LOGWARNING` expands to, wrapped in its own `Try`, so a failed log never fails the read. A `warnings` record's detail is still not parsed.
- Every new SQL statement is constant text with `?` parameters (U-130). Every instant comparison is ISO text `YYYY-MM-DDTHH:MM:SSZ`, as `Api.Feeds.Since` compares.
- `ci/steps.py` keeps six rules (`steps.test.sh` pins 6 PASS lines). The prerequisite is part of `rule_release`, label `(release/steps)`.
- The DW-510 gate runs in tier 2 only. Each class is judged by its own change in `SELECT COUNT(*) FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0`, counted before and after it in the class's own session. When the count grew, it is read again each second for up to 90 s before a FAIL. The tier as a whole is also judged: the count after the scripts against the count before the first class, with the same wait.
- Stacks start only through `ci/stack.sh` (`e175`, `e175r`, …) or `ci/tier.sh` / `ci/install-tier.sh`, one at a time, each torn down when done. Slot C is only for load and compile (`server: ocudocket-slot-c`, `namespace: SC`).

**Never:**
- Edit `demo/**`, `ci/install-tier/lib.sh`, `ci/install-tier.sh`, `ci/tests/install-tier-cli.test.sh`, `ci/tests/addendum.test.sh`, `install.sh`, `docker-compose.yml`, `.env.example`, `release/steps`, `.github/**`, `contract/**`, `python/ocudocket/engine/**`, `src/OcuDocket/Core/Config.cls`, `src/OcuDocket/Api/Feeds.cls`, `src/OcuDocket/Product/**`, `web/**`, or any Epic 31 path.
- Plan or touch the web spec split, `ChangedFigures` or DW-476 (Story 17.6). Fix DW-507 (`Production.IsItemRunning`).
- Edit an existing tier 2 class to make the DW-510 gate pass. Weaken an assertion. Add public product text.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| F-5, after the restore | offline case, after the "after a reset" task-3 checks | `countingSince` of `GET /v1/feeds` equals `restoredAt` of `GET /v1/status`. Once ≥ 1 attempt has followed the restore (wait ≤ 90 s), `attempts.value` lies between the stored `SC_Data.OcuFeedEvent` rows counted before and after the read, and no stored event's `attemptedAt` is older than `restoredAt`. Prints `feeds_restore_seconds=` | FAIL line with both instants or the three counts |
| F-6 | README copy, `humid-period.highest` = `89.58` | stating `89%` passes `ci/readme.py check`; `90%` fails naming the marker and "89% rounded down" | exit 1 |
| F-9 | `release/steps` = `0`, `health-view` | `ci/steps.py check` exit 1: `FAIL steps (release/steps): … health-view … step 1 …`; `ci/static-checks.sh` fails with that line | a list holding `1` and `health-view` passes |
| F-11, cache | `/cache/pw` holds a `chromium*` folder; marker `/cache/pw.lock` absent, or the sum of another lock file | `npx playwright install` runs; the marker is cleared before it and written (the lock file's sum) only after it exits 0 | a failed install leaves no marker, rc 1 |
| F-11, copy | a tree with a tracked file, an untracked unignored file, an ignored file (`.env`, `node_modules/x`), a deleted tracked file | `/work` holds the first two only. The list is `git ls-files --cached --others --exclude-standard -z` made on the host, skipping paths that no longer exist | the list cannot be made: FAIL setup, exit 1 |
| DW-443, list | listed decisions A, B and job J; B's detail is `{not json` (read back) | `GET /v1/decisions` 200 with A only, count "1 decision"; `GET /v1/strip` 200 with J; one warning from `OcuDocket.Flow.Lists:Listed` naming B's uid | none |
| DW-443, one | the same | `GET /v1/decisions/<B>` and `/<B>/rows` 404 `not-found`; `GET /v1/decisions/<A>` 200 | none |
| DW-443, job | J's detail spoiled | strip 200 without J; `GET /v1/strip/<J>/rows` 404 | none |
| DW-510, class | class X leaves 1 uncompleted analysis; the next class's clean-up lowers the count | FAIL naming X with its before and after counts and the rows' IssueUid / CandidateUid; the next class is not blamed | count not read: FAIL naming the class |
| DW-510, settle | a class's count is up by 1 at its end and back within 90 s | pass | none |

</intent-contract>

## Code Map

- `ci/install-tier/offline.sh` -- L1-26: the header to extend. L64 `session`, L65 `in_stack`. L100 `oapi`. L223-241: the restore (`ci/stack.sh restore`, `wait_status`), the recut and `task_three_checks "after a reset"`. The new check goes after L234 and inside the recut branch. L242-257: the seconds lines. lib.sh `http` L125, `json` L133 and `wait_status` L153 are read-only (contended). For a reading of `restoredAt`, follow `ci/install-tier/default.sh` L171 and L465-469.
- `src/OcuDocket/Api/Feeds.cls` L45-63 -- `Since` gives restoredAt, else installEnded, never later than `FirstAttempt` (`MIN(%EXACT(attemptedAt))` of `SC_Data.OcuFeedEvent`). Read-only.
- AD-20: "the saved copy holds … no feed event, and after a restore the first fetch follows at once". The E20 retro behavior check (r20) saw `countingSince` equal to `restoredAt` with 0 attempts, then 1 attempt.
- `ci/readme.py` L203-222 -- already floors an AREAS percent (Story 15.2). Read-only.
- `python/tests/test_readme_humidity.py` L198-214 -- `check_copy_with_highest` and the 95.6 cases. The 89.58 cases go beside them, and `WholePercentDown` L169-174 stays.
- `ci/steps.py` -- L6-20 the module doc, L28 `STEPS`, `rule_release` (`release/steps:%d names %r`), `check()` prints `FAIL steps (<label>): …`. The prerequisite (health-view needs 1) is as `src/OcuDocket/Ops/FeedHealthCube.cls` L4 states it. `src/OcuDocket/Core/Config.cls` L183-193 `LiveSteps` adds `OCUDOCKET_STEPS`; read-only.
- `ci/tests/steps.test.sh` L73-76 -- the release/steps mutants (`mutant`, `allowed`); header L2-12.
- `ci/static-checks.sh` L72-75 pins `release/steps` to the line `0`. L272 prints the `steps.py` FAIL lines (first 3). It is unchanged.
- `ci/tests/static-checks.test.sh` L130 -- the `ci/steps.py check fails` mutant to copy. Header L4.
- `ci/linux-static.sh` -- L62-71 `copy_tree` (tar of `/src` with excludes), L73 `lock_sum`, L75-87 `save_modules`/`need_modules` (the lock-keyed pattern to extend), L89-92 `need_chromium` (any `chromium*`), L98-102 `step_web_install`, L162-166 `inside`, L219-238 the host side (`cache`, `args=(--rm --name "$name" -v "$root:/src:ro" …)`). A worktree's `.git` is a file that points outside the mount, so the file list must be made on the host and passed in read-only (an added `-v` after the pinned `args` text).
- `ci/tests/linux-static.test.sh` -- `full_run` L111-127 cuts the inside part out with `sed` and stubs functions; the new cases do the same for `need_chromium` and `copy_tree` and the host's list function. The pin `(e)` L94 greps the `args=(…)` prefix.
- `src/OcuDocket/Flow/Lists.cls` L268-291 `Listed` (L286 the unguarded `{}.%FromJSON(row.%Get("detail"))`). Readers, all read-only: `DecisionList` L31, `Remaining` L160, `Strip` L175 and `Find` L295 (→ `Decision` L104, `Job` L134, `Rows` L236). Callers: `Api/Decisions.cls` L44, 50, 58, 98, 133; `Api/Strip.cls` L37, 43, 71; `Flow/Approve.cls` L139; `Flow/Confirm.cls` L139. Routes: decisions `/`, `/:uid`, `/:uid/rows`; strip `/`, `/:uid/rows`. `Shape.ItemOf` L312-316 parses the detail again (so an entry cannot be served without it).
- `src/OcuDocket/Test/Api/ListsCase.cls` -- `Put` L144, `PutJob` L152, `Get` L191 (router `Capture.Dispatch`), `ListNow` L200 (PATCH through `Product.Client` + `DataApi.PathOf`: the pattern for writing a spoiled detail), `Clean` L103, `Guard` L213, `Seed` L171. `DecisionsAreaTest.cls` L62-97 is the sibling test shape. `Test/Product/AnalysisTest.cls` L99 and `Test/Flow/ShippingRulePlanTest.cls` L362 count event-log rows with `ID > mark` (the pattern for the warning count).
- `ci/tier2/decisions.test.sh` -- L1-29 header (steps 1-8). L47 `session`. L52-63 cleanup (`Unseed`). L69-87 Seed. The new step 9 goes after step 8.
- `ci/tier.sh` -- L163 `session`. L223-227 `first.cos`. L228-234 the per-class session (output discarded today). L266-269 scripts. L271-278 totals. `irislib` `Ens.BusinessProcess` gives `%IsCompleted` (12.6 counted `OcuDocket_Product.Analysis WHERE %IsCompleted = 0`).
- `ci/tests/tier.test.sh` L150-185 -- the fake `ci/stack.sh` (`session` answers by grepping its stdin: `RES weather`, `RES class`, `RES first`, `RES unit`), and the `sessions-*` copies L188-191. The new answers go there, defaulting to equal counts.
- `src/OcuDocket/Test/Ops/AfterInstallTest.cls` `TestAnAnalysisItemThatRunsAlreadyIsRestarted` -- the existing observer (DW-507). Run it; do not edit it.

## Tasks & Acceptance

**Execution:**
- [ ] `ci/install-tier/offline.sh` -- after `task_three_checks "after a reset"`, read the status as sam (`restoredAt`), then `/v1/feeds` (`countingSince`, `attempts.value`). Count the stored feed events in a session, before and after each feeds read: the total, and those whose `%EXACT(attemptedAt)` is below `restoredAt` (a `?` parameter). Poll each 5 s, for up to 90 s, until `attempts.value` ≥ 1. PASS or FAIL: `countingSince` = `restoredAt`; 0 events older than it; before ≤ attempts ≤ after. Print `feeds_restore_seconds=` (also to `GITHUB_STEP_SUMMARY`) and extend the header. -- F-5 (AC 1).
- [ ] `python/tests/test_readme_humidity.py` -- two cases with `check_copy_with_highest("89.58", …)`: `89%.` returns 0, and `90%.` returns 1 with `FAIL .*humid-period\.highest.* says 89\.58 \(89% rounded down\)`. Add one docstring line. -- F-6 (AC 2).
- [ ] `ci/steps.py` -- `NEEDS = {"health-view": "1"}`. `rule_release` adds `release/steps switches on health-view without step 1 (health-view needs step 1)` when the needed step is missing (step 0 is always on). Add a module doc line. -- F-9 (AC 3).
- [ ] `ci/tests/steps.test.sh` -- a `mutant` "release/steps switches on health-view without step 1" (`printf '0\nhealth-view\n'`) wanting `health-view without step 1`, and an `allowed` case for `0`, `1`, `health-view` and for `0`, `health-view`, `1`. Add a header line. -- AC 3.
- [ ] `ci/tests/static-checks.test.sh` -- a `mutant` "health-view switched on without step 1" (`printf '0\nhealth-view\n' > release/steps`) wanting `health-view without step 1`. Add a header line. -- AC 3, the planted failure.
- [ ] `ci/linux-static.sh` -- `need_chromium` reuses `/cache/pw` only when `/cache/pw.lock` equals `lock_sum`. Otherwise it removes the marker, runs the playwright line, and writes the marker only after exit 0. `step_web_install` keeps the marker the same way. The host writes the file list (`git -C "$root" ls-files --cached --others --exclude-standard -z`, skipping paths that no longer exist) to a file under `$TMPDIR` (removed by the script's own exit trap) and mounts it read-only. `copy_tree` tars exactly that list, and the `git init` step stays. The header L5-9 says what is copied and how the cache is keyed. -- F-11 (AC 4).
- [ ] `ci/tests/linux-static.test.sh` -- cut-out cases on temporary folders, with the playwright line stubbed (it records a call and can fail): there is no marker, or the marker holds another sum → install + marker; equal marker → no install; the install fails → no marker, rc 1. Make the list in a temporary git repo (tracked, untracked, `.env`, `node_modules/x`, a deleted tracked file) and copy it → only the tracked and untracked files. Add two mutants: the old `ls | grep chromium` and a list without `--exclude-standard`. Add header lines. -- AC 4.
- [ ] `src/OcuDocket/Flow/Lists.cls` -- the `Listed` guard as under Always. The doc comment: a record whose detail is not JSON is not listed, and a warning names it. -- DW-443 (AC 5).
- [ ] `src/OcuDocket/Test/Api/ListedDetailTest.cls` (new, extends `ListsCase`). `ClassMethod Spoil(uid, detail = "{not json")` PATCHes the detail through the data API, as `ListNow` does, and reads it back (#50); if the product refuses it, an SQL `UPDATE` of the record's detail, read back. Tests: the I/O rows DW-443 list, one and job, through `..Get`; the warning counted in `Ens_Util.Log` (constant SQL: `ID > ?` mark, SourceClass, SourceMethod, `Text [ ?`) up by one per list read; a read-back precondition. The class doc states what it pins and "STACK ONLY". -- DW-443 (AC 5).
- [ ] `ci/tier2/decisions.test.sh` -- step 9, after step 8: `Spoil` the seeded `open` decision, then as sam `GET /v1/decisions` 200, validating against `listDecisions`, without that uid and with the other seeded ones; `GET /v1/decisions/<uid>` 404 `not-found`. Add a header line; the cleanup's `Unseed` removes the record. -- DW-443 over real HTTP (Rule 3).
- [ ] `ci/tier.sh` -- tier 2 only. Each class's session writes `RES open-before <n>` before `DebugRunTestCase`. After it, it reads the count each second while it is above `before` (90 s at most), then writes `RES open-after <n>` and `RES open-row <IssueUid> <CandidateUid>` for each uncompleted row, each line on one line. FAIL `tier 2: <class> left <k> uncompleted analyses (<b> before it, <a> after it): <rows>` when a > b, and `tier 2: <class>: the uncompleted analyses were not counted` when a count is missing. The same check runs for the tier: in `first.cos`, and in one session after the scripts. Header L16-26: the gate. -- DW-510 (AC 6).
- [ ] `ci/tests/tier.test.sh` -- the fake answers `RES open-before`/`open-after` (default `0 0`; `FAKE_OPEN` per class and for the tier session). Pins: ZzAA 0→1 then ZzBB 1→0 → exit 1, FAIL names ZzAA only; equal counts pass (the existing two-class run stays green); a missing `open-after` → FAIL naming the class; tier start 0 and end 1 → FAIL; the per-class session's count SQL is constant and holds `%IsCompleted = 0`; tier 3 sessions hold no count. Header lines. -- AC 6.

**Acceptance Criteria:**
- AC 1: Given the offline case after its restore, when it reads `/v1/feeds`, then `countingSince` equals `restoredAt` and the attempts are exactly the events stored after the restore, with at least one attempt.
- AC 2: Given a humid-period highest of 89.58, when `ci/readme.py check` compares a README stating `89%`, then it passes, and `90%` fails naming the marker.
- AC 3: Given `release/steps` with `health-view` and no `1`, when `ci/steps.py check` or `ci/static-checks.sh` runs, then it fails with a line naming both steps. With `1` listed it passes.
- AC 4: Given `ci/linux-static.sh`, when it decides on Chromium and copies the tree, then it reuses the cache only under a marker equal to the lock file's sum, written after a complete install, and copies only git's tracked plus unignored new files. `ci/linux-static.sh --step static-checks` passes on this worktree.
- AC 5: Given a listed record whose detail is not JSON, when the decision list, the strip, one decision or a job's rows are read through the API, then the record is absent (not-found by its uid; the Approve recheck reads the same `Find`), every other record is served, and one warning per read names it.
- AC 6: Given a tier 2 class that leaves an uncompleted analysis, when `ci/tier.sh 2` runs it, then the tier fails naming that class, whatever class runs after it.

### Review Findings

Code review 2026-12-10 (cr spawn 1, full-opus, layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). Fields: severity | fix-risk | footprint | spec-status. All in-story, spec-clear.

- [x] [Review][Patch] F-5's lower bound fails on a healthy stack when the feeds read falls between a fetch's stored event and its cube build (attempts come from FeedHealthCube via the KPI; Flow.Feed stores the event at step 2 and builds the cube at step 5; one fetch a minute) -- medium | low: the poll's break condition | in-story [ci/install-tier/offline.sh:253-258]
- [x] [Review][Patch] A count before a class (or before the first class) that cannot be read is pinned by no test: removing open_check's `case $b` guard leaves tier.test.sh green and lets the class pass (I/O row "count not read: FAIL naming the class") -- medium | low: a fake answer and one case | in-story [ci/tests/tier.test.sh fake; ci/tier.sh open_check]
- [x] [Review][Patch] The constant-SQL check reads the run the previous case left in `$open_dir`, which has no row session, so the rows query is never inspected (Rule 19 hermeticity) -- medium | low: a run of its own | in-story [ci/tests/tier.test.sh:310-321]
- [x] [Review][Patch] The offline feed-event counts write `+r.%Get("n")` without the SQLCODE guard tier.sh has, and the fake session ignores the SQL, so a lost `restoredAt` binding (older always 0) stays green -- low | low | in-story [ci/install-tier/offline.sh:232-233; ci/tests/feeds-restore.test.sh]
- [x] [Review][Patch] `feeds_restore_seconds` stays "not run" when the status read fails and the check returns early -- low | low | in-story [ci/install-tier/offline.sh:247-250]
- [x] [Review][Patch] `save_modules` keeps the old marker while it rewrites the tar, so a failed save leaves a partial tar under a marker, against the new header -- low | low | in-story [ci/linux-static.sh:79-81]
- [x] [Review][Patch] `copy_tree` recurses into a listed folder (an untracked nested repository is listed as `dir/`), copying its `.git` and ignored files -- low | low | in-story [ci/linux-static.sh:70]
- [x] [Review][Patch] `step_web_install`'s switch to `install_chromium` has no test: the old raw playwright line keeps linux-static.test.sh green -- low | low | in-story [ci/tests/linux-static.test.sh]
- [x] [Review][Patch] The linux-static.test.sh header says "three mutants" and lists four -- low | low | in-story [ci/tests/linux-static.test.sh:271-273]
- [x] [Review][Patch] The DW-510 FAIL lists the uncompleted rows oldest first and keeps 10, so after an earlier failure it names older rows before the class's own; the header does not state the cap -- low | low | in-story [ci/tier.sh open_rows_lines, header]
- [x] [Review][Patch] `cat $(grep -l IsCompleted …)` reads stdin when no session matches (the regression it pins), and can hang -- low | low | in-story [ci/tests/tier.test.sh:315-316]
- [x] [Review][Patch] The 90 s default of the settle wait is pinned by no test: `:-90` to `:-0` keeps every suite green -- low | low | in-story [ci/tier.sh:202]
- [x] [Review][Patch] The steps.test.sh header lists "health-view without step 1" among what passes -- low | low | in-story [ci/tests/steps.test.sh:11]
- [x] [Review][Patch] feeds-restore.test.sh's fake `sleep` adds 5 s to a clock that also counts real time, so on a slow host fewer polls fit and the "stays at 0" case can fail -- low | low | in-story [ci/tests/feeds-restore.test.sh:62,90]
- [x] [Review][Patch] AC 3's "with step 1 listed it passes" (the two `allowed` cases) has no `mutation:` line -- low | low | in-story [spec ## Verification]

Rejected:
- `low` Acceptance Auditor, Edge Case Hunter: a re-read session of the settle wait that answers nothing ends the wait as "not counted" -- needs a grown count and a failed session at once; the fix adds a branch.
- `low` Edge Case Hunter: the settle wait can overrun 90 s by one session start -- negligible.
- `false` Acceptance Auditor, Blind Hunter, Verification Gap: the `deferred:` entry and DW-537 still say the settle loop is untested -- record-keeping, not code: QA's three settle cases cover it; the frontmatter is build-auto's and DW-537 is the lead's to adjudicate.
- `false` Acceptance Auditor: `open_before_lines` "leaves the count in before" and the `Set reread=` line -- the session does set `before`; the reread line is harmless and labels the session.
- `false` Blind Hunter: the warnings branch of `Listed` is untested -- warning records carry no detail, so parsing one would skip it, and `StripAreaTest` L76 asserts the served warnings.
- `low` Blind Hunter: an analysis queued after a class is counted against the next class; scripts are judged only as the tier -- spec-bound (Design Notes 3, the tier-wide count); the tier still fails.
- `false` Verification Gap: QA's work is uncommitted -- the lead's rework or bookkeeping commit carries it.
- `low` Blind Hunter: the first `tar`'s status is unchecked -- a file must vanish between the list and the copy.
- `low` Edge Case Hunter: a failed write of the list with git exiting 0; two runs sharing the cache; an empty `lock_sum`; a TMPDIR holding `/cache`, `#` or `&` -- unlikely, each fix adds guards or locking.
- `low` Edge Case Hunter: an older uncompleted analysis completing while a class leaks one offsets the count -- an older one exists only after an earlier class already failed the tier; spec-bound (Design Notes 3).
- `low` Edge Case Hunter: a detail that parses as a JSON array -- checked on slot C: `[1]` gives group 1 and `[]` an empty group, so the record is in no group and read by no reader; the candidate writer writes objects; residual risk already recorded.
- `false` Edge Case Hunter: `Listed`'s warning makes the class doc's "reads only" false and floods the log -- "log entry" is the decision log's, `Listed`'s doc names the event-log warning, and the status call does not read the lists (Design Notes 2).
- `low` Edge Case Hunter: `OCUDOCKET_STEPS` can switch on health-view without step 1 -- spec-bound (Decided in-stage 1, AD-23).
- `low` Blind Hunter: the early-return paths of the offline check are not exercised -- each still ends in a FAIL line.

## Spec Change Log

## Review Triage Log

### 2026-12-10 - Review pass
- verdicts: 19 findings (the four layers' findings grouped by claim, one row each) - high 0, medium 1, low 16, false 1, maybe-false 1
- findings:
  - `[low]` `[reject]` Intent audit, Blind Hunter, Edge Case Hunter, Verification Gap: the F-5 check runs only when Playwright is installed (it sits in the restore branch, as the spec's Code Map places it; the hosted install-probes job installs Playwright) - spec-bound, no change
  - `[low]` `[reject]` Intent audit, Edge Case Hunter: AC 1 asserts a bound (before <= attempts <= after) not equality - the spec's I/O row states the bound
  - `[low]` `[reject]` Intent audit: no hermetic test for the offline feeds check, AC 4 and AC 6 pinned on stand-ins - spec's Verification names the real runs and they were made
  - `[false]` `[reject]` Intent audit, Blind Hunter: a warnings-group record with non-JSON detail is still listed - the spec says a warnings record's detail is not parsed
  - `[low]` `[reject]` Intent audit: warning count not pinned on the one-decision and rows reads - the spec's I/O rows pin it for the list and strip reads
  - `[low]` `[reject]` Intent audit, Blind Hunter, Edge Case Hunter: DW-510 compares counts, so a leak offset by an older analysis completing in the window goes unnamed, and the row list holds the first 10 uncompleted rows - Design Notes 3 decides per-class change; an older open analysis would itself have failed its own class
  - `[low]` `[reject]` Blind Hunter: string comparison of attemptedAt against restoredAt - both are the ISO text the spec fixes, as Api.Feeds.Since compares
  - `[low]` `[reject]` Blind Hunter, Edge Case Hunter: other bad details (array, scalar, empty, group not a string) - the spec says "not JSON"; an empty detail is caught; the rest need corrupt data of another kind and a fix that adds guards
  - `[low]` `[reject]` Blind Hunter: one warning per bad record per read can flood the log - Design Notes 2 decides it (corrupt product data only)
  - `[low]` `[reject]` Blind Hunter: spec Auto Run Result and `$S` paths, step_web_install marker untested, `steps.py` re-read and dead `needed != "0"` guard - cosmetic
  - `[low]` `[reject]` Blind Hunter: the old tar excluded `__pycache__` and `web/test-results` - both are in .gitignore, so git's list leaves them out
  - `[maybe-false]` `[reject]` Edge Case Hunter: attempts could trail the stored events and give a false FAIL - Feeds.cls reads the KPI value live; the run was green; would only be low
  - `[low]` `[reject]` Edge Case Hunter: empty `lock_sum` if web/package-lock.json is missing - the file is tracked and `npm ci` needs it
  - `[low]` `[patch]` Edge Case Hunter: the file list is made by `mktemp` at mode 0600 and the container user (uid 1001) may not read it on a Linux host - real; fixed: `chmod 0644` after `mktemp` in `ci/linux-static.sh`, FAIL setup if it fails; static-checks step re-run in the container passes
  - `[low]` `[patch]` Verification Gap: the deleted-file guard in `make_file_list` is not pinned - fixed: `copy_check` asserts the list holds no `gone.txt` and a `behavior_mutant` drops the guard; mutation line written
  - `[low]` `[reject]` Verification Gap: the host wiring of the file list (mount, trap removal, FAIL setup) has no committed test - needs a fake docker harness, more than a direct fix; reopen_if: a run of `ci/linux-static.sh` loses the mount or leaks a list file
  - `[medium]` `[defer]` Verification Gap: the settle loop of `open_after_lines` is not run by any committed test (the fake answers the count) - the lead's full `ci/tier.sh 2` and the one real mutation exercise the persisting case only; needs a real IRIS timing case
  - `[low]` `[patch]` Verification Gap: sub-pins with no mutation line (tier-wide block, `make_file_list` failure) - fixed: both mutations applied, red, reverted; lines written. The AC 1 between-bound pin has no recorded mutation (needs a stack run); noted as residual risk
  - `[low]` `[reject]` Verification Gap: the totals check of `tier.test.sh` no longer pins "last session" - intended by the new tier-end session

## Design Notes

**ADs:**
- AD-20: the saved copy holds no feed event; the health view counts since the latest restore (AC 1).
- AD-12: a restore copies the saved copy back.
- AD-15: humidity is a whole percent rounded down, U-128 (AC 2).
- AD-23: one `release/steps`, which no story edits; an instance may switch on more steps by configuration (AC 3).
- AD-22: the tiers. Stacks only through `ci/stack.sh` (AC 4, AC 6).
- AD-28 and AD-14: one shape per item, served in the envelope; not-found for an unlisted uid (AC 5).
- U-130: constant SQL.

No AC contradicts an AD.

**F-13 check:** none of the six items conflicts with an AD or touches a contended path: `lib.sh`, `install-tier.sh` and `install.sh` are only called. No owner answer is turned into an AC here.

**Decided in-stage:**
1. F-9 is a static check in `ci/steps.py`, not an install refusal. `install.sh` is shared with Epic 31. A refusal in `Config.Record` would be new install-error text (a veto item) in a file outside the grant. AD-23 keeps `OCUDOCKET_STEPS` for lanes and tests, so a hand-set value is not refused (as today).
2. DW-443 skips the record and logs a warning. It cannot be listed without its detail: `Listed` takes the group from the detail, and `Shape.ItemOf` parses the detail again. Every reader already handles an unlisted uid: absent from the list, the strip and the count, and not-found for one decision, rows, Approve and Confirm. The warning is a direct `Ens.Util.Log.LogWarning` call: the macro needs an `Include` line outside the grant. A corrupt record logs once per listing read (bounded by API reads; corrupt product data only, the E10 retro's trigger).
3. DW-510 is in `ci/tier.sh`, per class. A tier 2 script runs after every class, so a later class's clean-up could hide an orphan. Judging each class by its own change makes it order-independent. The 90 s wait covers analyses that the product's minute task completes. Tier 3 is left out: its classes drive the issue flow, the gate is unmeasured there, and the entry names tier 2.
4. F-5 runs after the reset's task-3 checks: no second restore, and at most 90 s more.
5. Rule 2 (extend, don't copy): the 89.58 cases extend `check_copy_with_highest`. `ListedDetailTest` extends `ListsCase` (`Put`, `Get`, `Clean`), and `Spoil` follows `ListNow`. The chromium marker follows `need_modules`. The steps prerequisite extends `rule_release`. The tier gate extends the per-class session and `first.cos`. The offline reads reuse lib.sh's `http`, `json` and `wait_status`.
6. Plan-stage measurement: a fresh `e175` (step 0, working tree) held 0 analyses. `AfterInstallTest` alone passed (177 s), and the count was still 0 right after. `e175` was taken down.

**Integration ACs (Rule 1/2):** no new service or module. Consumes: lib.sh helpers, `ci/stack.sh session` and `restore`, `ListsCase` and `Capture.Dispatch`, `Product.Client` and `DataApi`, `Ens.Util.Log`. Integration AC: `Api.Decisions` (consumer) reads `Lists.Listed` and answers 200 without the spoiled record over real HTTP (`decisions.test.sh` step 9). Consumed-by: the hosted static job (`ci/tests/*.test.sh`), the tier2 job (`ci/tier.sh 2`, with the lead's full run), the install-probes job (`--offline`).

**Ledger:** DW-443 → the `Lists.cls`, `ListedDetailTest` and `decisions.test.sh` tasks (AC 5). DW-510 → the `tier.sh` and `tier.test.sh` tasks (AC 6). DW-507 is not this story's.

**Footprint (report):** granted: `src/OcuDocket/Flow/Lists.cls` (`Listed` only). New, Epic 17's: `src/OcuDocket/Test/Api/ListedDetailTest.cls`. Extensions (not contended, not shared code): `ci/install-tier/offline.sh`, `python/tests/test_readme_humidity.py`, `ci/steps.py`, `ci/tests/steps.test.sh`, `ci/tests/static-checks.test.sh`, `ci/linux-static.sh`, `ci/tests/linux-static.test.sh`, `ci/tier2/decisions.test.sh`, `ci/tier.sh`, `ci/tests/tier.test.sh`.

## Verification

`$S` is the implementing session's scratchpad. `$BASE` is the `baseline_revision` the implement stage records. `$S/t175` is built from HEAD, so it holds the CI and product files but not this story's uncommitted classes: the CI scripts run from the checkout. Each command is its own foreground call with `timeout: 600000`, `TMPDIR=$S` is exported, and long output goes to `$S/<name>.log` (`; echo rc=$?`). A command the harness moves to the background is waited for (its notification); nothing stateful starts meanwhile.

**Running one class on a stack:** pipe these lines to `bash ci/stack.sh session --name <stack> SC`, one class per call:
- `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`
- `Set ^UnitTestRoot = "/tmp/ocd-unit"`
- `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test", "<class>", "/nodelete")`
- `Halt`

Expect `All PASSED` with the method count. The uncompleted count is `SELECT COUNT(*) n FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0`.

**Commands:**
- (loop) `python3 -I ci/steps.py check`, then `bash ci/tests/steps.test.sh` -- rc=0, 6 PASS rules, no FAIL.
- (loop) `bash ci/tests/static-checks.test.sh > $S/sc-test.log 2>&1` -- rc=0.
- (loop) `cd python && python3 -m unittest tests.test_readme_humidity` -- OK; then `bash ci/tests/readme.test.sh` -- rc=0.
- (loop) `bash ci/tests/linux-static.test.sh` -- rc=0.
- (loop) `bash ci/tests/tier.test.sh` -- rc=0.
- (loop) The compile gate is the `e175` install below (it compiles the whole package from the working tree). Slot C (`server: ocudocket-slot-c`, `namespace: SC`, identity checked with `iris_server_info`) may be used to load and compile the two classes first, if the epic's package is loaded there; a silent slot is a `TOOLING:` stop.
- (loop) `TMPDIR=$S bash ci/stack.sh up --name e175` (the working tree; `attempt=1`). Then, one per call: `OcuDocket.Test.Api.ListedDetailTest` (all pass), with the count before and after it equal; then `OcuDocket.Test.Ops.AfterInstallTest` (15 of 15); then `OcuDocket.Test.Api.DecisionsAreaTest` (unchanged count). Then `OCD_TIER_STACK=e175 OCD_TIER_URL=<url> OCD_TIER_ROOT=$PWD bash ci/tier2/decisions.test.sh > $S/dec2.log 2>&1` -- `decisions_fails=0`, step 9 PASS. Then `ci/stack.sh down --name e175`.
- (loop) DW-510 on a real tier. Run `TMPDIR=$S bash ci/release-tree.sh $S/t175`, then copy it to `$S/t175-few`, keeping every file except `src/OcuDocket/Test/**/*Test.cls` and `ci/tier2/*.test.sh`, but keeping `Flow/QuietStopBuyingTest.cls` and `Flow/StopBuyingListTest.cls` (tar with a file list; no `rm`). Then `TMPDIR=$S bash ci/tier.sh 2 --from $S/t175-few > $S/tier-few.log 2>&1` -- rc=0, `PASS tier 2: 2 classes, 6 methods, 0 scripts`, and both classes counted.
- (once) `TMPDIR=$S bash ci/install-tier.sh --tree $S/t175 --offline > $S/offline.log 2>&1` -- rc=0, the new PASS lines, `feeds_restore_seconds=` printed (report it; if it is above 30, say so for the lead: the install-probes timeout in `ci.yml` is not this story's edit).
- (once) `TMPDIR=$S bash ci/linux-static.sh --step static-checks > $S/ls.log 2>&1` -- `PASS static-checks` (the copy from git's list is complete); report `/work` holds no `.env`.
- (once) Each its own call: `bash ci/static-checks.sh`, `bash ci/tests/python-unit.test.sh`, `bash ci/tests/package-files.test.sh`, `bash ci/tests/install-tier-cli.test.sh`, `bash ci/tests/storm-checks.test.sh` -- pass.
- (once) `git diff -U0 "$BASE" -- src/OcuDocket/Flow` -- only hunks inside `Listed` (L268-291) of `Lists.cls`. `git diff --name-only "$BASE" -- demo ci/install-tier/lib.sh ci/install-tier.sh install.sh docker-compose.yml .env.example release .github contract web src/OcuDocket/Core src/OcuDocket/Api src/OcuDocket/Product python/ocudocket` -- empty. `docker compose ls -a | grep ocd-epic-17` -- empty.
- The full `ci/tier.sh 2` (about 32 min) is the lead's gate, not a stage command. Report every class the new gate names.

**Shared surfaces:**
- the `release/steps` rule set: `steps.test.sh` (6 rules) and `static-checks.test.sh`;
- the fake stack and the session shapes of `ci/tests/tier.test.sh`;
- the tier 2 roster: one class more in `ci/tier.sh 2 --list`, and the gate now applies to every tier 2 class;
- `ci/tier2/decisions.test.sh` (step 9 after the fingerprint step 7, so its reads-change-nothing pin is unaffected);
- the offline case and its hosted install-probes time (`package-files.test.sh` pins the timeouts; unchanged);
- `linux-static.test.sh`'s pins (the `args=(…)` prefix kept);
- `AfterInstallTest`'s restart method, run after the new class;
- `test_readme_humidity.py` and `readme.test.sh`.

No `expected/`, FigureGateTest pin, menu or contract changes. Every test added or changed passes on a fresh environment, in either order: `ListedDetailTest` cleans after each test (`ListsCase`), and the gate is a per-class change by construction.

**Mutations (Rule 19; files backed up in `$S`, restored with `cp`, then `git status --short` and `git diff --stat` unchanged):**
- AC 1: in a copy of the tree (`$S/t175m`), `Api/Feeds.cls` `Since` returns `installEnded` → the offline case is red at the `countingSince` line. Second: right after the restore, a scratch copy of `offline.sh` inserts one `SC_Data.OcuFeedEvent` dated before `restoredAt` → red (an older event; `countingSince` moves back).
- AC 2: `ROUND_FLOOR` → `ROUND_HALF_UP` in `ci/readme.py` → the 89% case is red.
- AC 3: the `NEEDS` check removed from `rule_release` → the new `steps.test.sh` mutant and the `static-checks.test.sh` mutant are red.
- AC 4: `need_chromium` back to `ls … | grep -q '^chromium'` → the marker cases are red. `--exclude-standard` dropped → the copy case is red (`.env` copied).
- AC 5: the guard replaced by the original one-line parse → `ListedDetailTest` is red (`GET /v1/decisions` 500 `internal`), and on `e175r` so is `decisions.test.sh` step 9. Second: the log call removed → only the warning test is red.
- AC 6: in `$S/t175-few`'s copy, `src/OcuDocket/Test/Flow/ShippingRulePlanTest.cls` with `QuietStopBuying = 0` is added (12.6 measured 3 orphans) → `ci/tier.sh 2 --from` is red, naming `ShippingRulePlanTest` with its rows. In `tier.test.sh`, the per-class FAIL removed → the ZzAA case is red.

If an existing tier 2 class trips the gate after its 90 s wait, do not edit it: stop with `## Clarification Needed`, naming the class and its rows.

**Mutation results (Rule 19; each applied, red observed, reverted with `cp` from `$S`, tree byte-identical):**
- mutation (AC 1, pin: offline case `GET /v1/feeds` checks): in `$S/t175m`, `Api/Feeds.cls` `Since` returns `installEnded` -> `install-tier.sh --offline` FAIL "after a reset: GET /v1/feeds answered 200 with countingSince '2026-12-10T04:19:09Z', the restoredAt of GET /v1/status is '2026-12-10T04:22:58Z'" (1 check failed). Second, a scratch checkout copy (`$S/cicopy`) of `offline.sh` that creates one `OcuFeedEvent` dated 2000-01-01 right after the restore -> 2 FAILs: countingSince '2000-01-01T00:00:00Z' (not the restoredAt) and "1 of 2 stored feed events were attempted before the restore". The unmutated run passes all three feeds lines, `feeds_restore_seconds=6`.
- mutation (AC 2, pin: `test_readme_humidity.py` 89.58 cases): `ROUND_FLOOR` -> `ROUND_HALF_UP` in `ci/readme.py` -> 4 failures of 16 (the 89% case among them: 89.58 reads 90). Reverted.
- mutation (AC 3, pins: `steps.test.sh` mutant "health-view without step 1", `static-checks.test.sh` mutant): the `NEEDS` loop of `rule_release` emptied -> `steps.test.sh` FAIL "release/steps switches on health-view without step 1: rc 0, wanted a FAIL line with 'health-view without step 1'"; on a copy of the tree with that `steps.py` and `release/steps` = `0`, `health-view`, `ci/static-checks.sh` prints no steps FAIL line naming both steps (the `static-checks.test.sh` mutant wants one). Reverted.
- mutation (AC 4, pins: `linux-static.test.sh` `behavior_mutant` cases): `need_chromium` back to `ls /cache/pw | grep -q '^chromium'` -> "chromium: no marker, a Chromium folder (wanted rc=0 calls=1 ...)" red. `rm -f /cache/pw.lock` removed -> "chromium: a failed install after another marker (wanted rc=1 calls=1 marker=none)" red. `--exclude-standard` dropped from the list -> "copy: /work holds: ./.env ./.gitignore ./node_modules/x ..." red. Each runs inside the test on an edited copy of the script.
- mutation (AC 5, pins: `ListedDetailTest`, `decisions.test.sh` step 9): the guard replaced by the original one-line parse, on stack `e175r` -> `ListedDetailTest` red (3 of its 4 tests: `GET /v1/decisions` 500 `internal`, then `<INVALID OREF>` on the answer) and `decisions.test.sh` step 9 red (4 FAIL lines: 500 on the list, no validation, no list check, the decision answers 500 not 404). Second: only the `LogWarning` line removed (`ci/stack.sh reload`) -> only the warning assertions are red (`one warning of Listed names its uid`, `no other warning`, `the read of the strip adds one warning`, `and so does the next read`, `one warning names the job`); every not-found and 200 assertion stays green. Reverted.
- mutation (AC 6, pins: `tier.test.sh` ZzAA case, a real tier): `ShippingRulePlanTest` with `QuietStopBuying = 0` added to `$S/t175-few` -> `ci/tier.sh 2 --from` FAIL "tier 2: OcuDocket.Test.Flow.ShippingRulePlanTest left 3 uncompleted analyses (0 before it, 3 after it): IssueUid ... CandidateUid stop-buying__all; ..." (and the tier as a whole, 0 -> 3), the other five classes not named. In `tier.sh`, the per-class `open_check` call disabled -> `tier.test.sh` "a class that leaves an analysis" and "a missing count" red. Reverted.
- mutation (AC 4, review pass: the deleted-file guard of `make_file_list`): the existence test removed so the list holds every listed path -> `linux-static.test.sh` red on "copy: the list holds gone.txt" (the new `behavior_mutant`). `PIPESTATUS` check of `make_file_list` replaced by `true` -> red on "copy: a folder that is no repository gave a list". Reverted with `cp`, `cmp` identical.
- mutation (AC 6, review pass: the tier as a whole): the tier-wide block of `ci/tier.sh` disabled (`if false && ...`) -> `tier.test.sh` red on "the tier's count: rc 0". Reverted with `cp`, `cmp` identical.

**QA (Story 17.5, qa spawn 1) - tests added or changed (QA):**
- (QA) `ci/tests/feeds-restore.test.sh` (new, hermetic): cuts `feed_event_counts` and `feeds_after_restore` out of `ci/install-tier/offline.sh`, with `json` from `lib.sh`, and runs them against a fake `http`, `session` and `sleep`: a consistent answer passes three checks; a `countingSince` other than `restoredAt`, a stored event older than `restoredAt`, attempts below the events stored before the read, attempts above the events stored after it, and an attempts count that stays 0 for the 90 s poll each fail on their own line. The unit-level harness is what makes the AC 1 between-bound demonstrable without a stack.
- (QA) `ci/tests/tier.test.sh` (DW-537): three cases for the settle wait of the DW-510 count (a count high after the class that drops after two re-reads passes with exactly two re-read sessions and no row read; a count that never drops fails naming the class after more than one re-read; the tier's end count settles the same way); the constant-SQL pin now covers the re-read and row sessions as well; the fake answers re-reads (`FAKE_SETTLE`) and rows by class.
- (QA) `ci/tier.sh` changed so that the wait can be run by a hermetic test: the 91-read COS loop is now one count read in the class's own session, then `open_settle` (bash) re-reads the count in a session of its own each second while it is above the count before, for `OCD_TIER_SETTLE_SECONDS` (90 by default; test-only, documented in the script's header), then one session reads the rows. Behavior is unchanged: the same 90 s wait, the same FAIL text with the rows. Run for real on a stack (`ci/tier.sh 2 --from` a tree of six classes with `QuietStopBuying = 0` in `ShippingRulePlanTest`): FAIL naming that class, 0 before and 2 after it, with both rows, after the full wait, and the tier-wide FAIL (0 to 2); the other five classes not named; the stack removed.

**QA mutations (Rule 19; each applied, red observed, restored with `cp` or `git checkout`, tree unchanged):**
- mutation (DW-537, pin: the three settle cases of `tier.test.sh`): the loop of `open_settle` cut to a single read (`[ "$SECONDS" -lt "$end" ] || break` replaced by `break`) -> "a count that settles: rc 1, 0 re-reads, 1 row reads", "a count that never settles: 0 re-reads" and "a tier count that settles" red.
- mutation (AC 1, the between-bound, pin: `feeds-restore.test.sh`): the `-le "$total"` clause of the attempts bound removed -> "attempts above the upper bound" red; the `-ge` clause against the count before the read removed -> "attempts below the lower bound" red. Two more: the `older = 0` test made always true -> "older event" red; the `countingSince = restoredAt` test made `true` -> "countingSince" red.
- mutation (AC 2): `ROUND_FLOOR` -> `ROUND_HALF_UP` in `ci/readme.py` -> `tests.test_readme_humidity` 4 failures of 16.
- mutation (AC 3): `NEEDS = {}` in `ci/steps.py` -> `steps.test.sh` red ("health-view without step 1") and `static-checks.test.sh` red ("health-view switched on without step 1").
- mutation (AC 4): `--exclude-standard` dropped from `make_file_list` in `ci/linux-static.sh` -> `linux-static.test.sh` red ("copy: /work holds: ./.env ./.gitignore ./node_modules/x ...").
- mutation (AC 5, on a throwaway stack `e175q`): `Lists.cls` replaced by the baseline's (the one-line parse), `ci/stack.sh reload` -> `ListedDetailTest` red (the list is not served, the decision is not found, the strip is not served, `<INVALID OREF>`); green before the mutation (`All PASSED`). `Lists.cls` restored with `git checkout`; the stack removed.
- mutation (AC 6): the per-class `open_check` call of `ci/tier.sh` replaced by `:` -> `tier.test.sh` red on "a class that leaves an analysis", "a missing count" and "a count that never settles".

**Code review mutations (Rule 19, cr spawn 1; each applied, red observed, restored with `cp`, `cmp` identical):**
- mutation (AC 1, pin: `feeds-restore.test.sh` "attempts that catch up"): the poll's break condition in `offline.sh` back to `[ "$attempts" -ge 1 ] && break` -> red ("attempts that catch up (1 reads)": the attempts 1 below the 2 events stored before the read fail at once).
- mutation (AC 1, pin: `feeds-restore.test.sh`, the bound instant): `feed_event_counts`'s heredoc quoted (`<< 'LINES'`, so `$1` is not bound) -> every case red ("the stored feed events could not be counted").
- mutation (AC 6, pin: `tier.test.sh` "a missing count before"): the `case $b` guard of `open_check` deleted -> red (rc 0, no FAIL for the class or the tier).
- mutation (AC 6, U-130, pin: `tier.test.sh` constant-SQL case): the rows query given a parameter (`%IsCompleted = ? ... ",0)`) -> red (9 calls, 8 literals in the row read and the rest).
- mutation (AC 6, pin: `tier.test.sh` "the settle wait is 90 s"): `${OCD_TIER_SETTLE_SECONDS:-90}` -> `:-0` -> red.
- mutation (AC 4, pins: `linux-static.test.sh` behavior mutants, run inside the test): `step_web_install` back to the raw playwright line -> "web-install, a failed install after an equal marker" red; `--no-recursion` dropped from `copy_tree` -> "/work holds ... ./nested/.git/HEAD ..." red.
- mutation (AC 3, pin: `steps.test.sh` `allowed` "release/steps lists health-view, then step 1"): `rule_release` made to want step 1 before health-view (`needed not in listed[:listed.index(step)]`) -> red ("FAIL steps (release/steps): ... health-view without step 1"); the order-free rule passes both orders.

## Auto Run Result

Status: done
Blocking condition: none

Summary: F-5 (offline case reads /v1/feeds after the restore), F-6 (89.58 reads 89%), F-9 (`health-view` needs step 1 in `release/steps`), F-11 (`ci/linux-static.sh` keys the Chromium cache to the lock sum and copies git's file list), DW-443 (`Lists.Listed` skips a record whose detail is not JSON, with a warning) and DW-510 (`ci/tier.sh` judges each tier 2 class's change in uncompleted analyses, and the tier as a whole).

Files changed: `ci/install-tier/offline.sh`, `python/tests/test_readme_humidity.py`, `ci/steps.py`, `ci/tests/steps.test.sh`, `ci/tests/static-checks.test.sh`, `ci/linux-static.sh`, `ci/tests/linux-static.test.sh`, `src/OcuDocket/Flow/Lists.cls` (`Listed` only), `src/OcuDocket/Test/Api/ListedDetailTest.cls` (new), `ci/tier2/decisions.test.sh` (step 9), `ci/tier.sh`, `ci/tests/tier.test.sh`. Footprint extensions (not contended, not shared code): all of these except `Lists.cls` (granted) and `ListedDetailTest.cls` (new). No existing tier 2 class was edited.

Review: 4 layers, 19 findings logged; patches 3 (all low), deferred 1 (medium, unverified), the rest rejected with reasons in the triage log. Follow-up review recommended: false (no high patched, fewer than two medium).

Verification: hermetic suites green (steps, static-checks, linux-static, tier, readme, python-unit, package-files, install-tier-cli, storm-checks, `ci/static-checks.sh`). On a throwaway stack: `ListedDetailTest` 4 of 4, `AfterInstallTest` 15 of 15, `DecisionsAreaTest` 23 of 23, counts of uncompleted analyses 0 before and after, `decisions.test.sh` step 9 passing. Offline case passes, `feeds_restore_seconds=6`. `ci/linux-static.sh --step static-checks` passes (re-run after the review patch). Full `ci/tier.sh 2`: `PASS tier 2: 98 classes, 958 methods, 17 scripts`, no existing class tripped the DW-510 gate. Rule 19 mutation lines are in `## Verification`.

Residual risks: the F-5 check is skipped when Playwright is absent (as the task-3 checks are); `feeds_restore_seconds` measures the check's own duration; the AC 1 between-bound has no recorded mutation; a detail that parses as a non-object JSON value is not skipped.
