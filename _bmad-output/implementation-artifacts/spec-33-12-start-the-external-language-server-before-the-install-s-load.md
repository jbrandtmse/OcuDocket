---
title: 'Start the External Language Server before the install''s loads, and fail loudly on -219'
type: 'bugfix'
created: '2026-12-14'
status: 'done'
baseline_revision: '3cde4dac29df998ffed21dace7dbf167f9dbb6af'
baseline_commit: '65027d83ffbf213d125c903aa52b55183396dfa4'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** The product's loader runs one LOAD DATA per dataset file through the External Language Server `%Java Server`. When that server cannot be reached, each statement records SQLCODE -219 and writes no row, and the loader still returns OK. The install then stops at our row check ("SC_Data.Carrier (carriers.csv) holds 0 rows") with nothing that names the cause. The failed-attempt evidence also shows only the newest 5 failed statements, so the first failure (carriers.csv) was not in it.

**Approach:** Just before the dataset load, the installer makes sure `%Java Server` answers. One new helper does this for both install paths, because both run `Installer.Install` (AD-17). The helper tries a bounded number of times, with a pause between tries, and the count and pause are measured. If the server never answers, the install stops with a message that names it, before any LOAD DATA runs. If a statement still gets -219 during the load, the stop message names the files with -219 and keeps the row check's text. The failed-attempt evidence in `ci/stack.sh` prints how many statements failed, plus the first and the last of them.

## Boundaries & Constraints

**Always:** One helper, called from `Installer.Install` only, right before `Dataset.Load`, and only when the plan loads something (`all`, `main`, `bom`). Durations are read through `OcuDocket.Core.Clock.Ticks()` only (AD-3). Every SQL statement is constant text with `?` parameters. The row check in `Dataset.Load` stays as it is, and a load that leaves a table at 0 rows still fails the install. The tries and the pause are parameters, and their basis is written beside them by Story 3.5's rule. New source names the data loader nowhere (the static check allows `DataLoader` only in `Product/Dataset.cls`). `ci/tests/stack-sh.test.sh` stays at 1000 lines or fewer.

**Never:** No edit to a held file (`src/OcuDocket/Product/Dataset.cls`, `docker/after-start.sh`, `ci/install-tier.sh`, `install.sh`, `ci/static-checks.sh`, `ci/tests/package-files.test.sh`, `ci/tests/install-tier-cli.test.sh`). No change to `%Java Server`'s configuration on an install (its timeouts and JVM arguments stay as shipped, AD-8). No retry of the load itself. No longer wait added anywhere else. Nothing outside the -219 cause (a DW instead). Nothing on the dev slot: the tests that change `%Java Server` run on throwaway stacks only.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Server stopped, can start | first install, plan `all` | the helper's probe starts it. The terminal (IPM) and `/durable/ocudocket/log` (Docker) show `STEP language-server answered after <s> s (try 1 of 3)` before the first `CHECK` line, and the install passes | none |
| Server already running | plan `all` | the same STEP line, with a few seconds at most | none |
| Nothing to load | plan `none` (a repeat) | no probe, no STEP line, the server is left as it is | none |
| Server cannot start | forced down (`JavaHome` that does not exist) | after 3 tries and 2 pauses (about 200 s) the install stops with `NotStartedMessage`, filled. No LOAD DATA ran, no CHECK line printed, every table is at 0 | named failure. On a first install, `RemainsMessage` follows as today |
| -219 during the load | the server answered and then a statement got -219 | the stop message is `LostMessage`, naming every file with -219 in order, then the row check's text without its leading "OcuDocket was not installed: " | named failure, the row check's text kept |
| Load fails without -219 | e.g. a table at 0 rows and no -219 row | the message is unchanged (the row check's own) | unchanged |
| Attempt evidence, n ≤ 10 failed statements | a failed attempt, container running | `LOAD DATA errors, oldest first:`, then `<n> failed statements`, then each `<file> sqlcode=<c> errors=<k>: <first message>` line, oldest first | `none` and `unavailable` as today |
| Attempt evidence, n > 10 | 12 failed statements | the count line, the first 5 lines, `... <n-10> more ...`, the last 5 lines | as above |

</intent-contract>

## Code Map

- `src/OcuDocket/Ops/Installer.cls` -- L77 `Install()`. L85 `Decide(..., .plan)` gives the plan. L97 `declared = 1`. L99 `Dataset.Load`. L107 `WithRemains`. The doc comment (L47-76) lists the steps in order: add the server step there.
- `src/OcuDocket/Ops/LanguageServer.cls` -- NEW: the helper (Ready, Named).
- `src/OcuDocket/Ops/AfterInstall.cls` -- the sibling to extend. L199 `Cause(sc)` (strips "ERROR #n: "): reuse it, do not copy it. L209 `NotStarted` and L62 `StartFailedDetail` set the message pattern ("Its last answer was: {cause}"). L215-255 `StartItem` is the bounded wait counted with `Clock.Ticks()`.
- `src/OcuDocket/Product/Dataset.cls` (held, read-only) -- L345 `Load`: on any error it removes the package folder unless an earlier install ended, so the load cannot be retried. L19 `CheckFailedMessage`.
- `src/OcuDocket/Test/Ops/InstallerTest.cls` -- L18 `Source(method, class)`. L57-110 `TestInstallRecordsItsEndLast` pins the step order with `$Find`: extend it.
- `src/OcuDocket/Test/Product/DatasetZeroRowsTest.cls` -- the pin that a load with 0 rows fails. Unchanged, and must stay green.
- `src/OcuDocket/Test/Ops/LanguageServerTest.cls` -- NEW, tier 2 (by `ci/tier.sh`'s convention).
- `ci/stack.sh` -- L417-429 `load_errors_lines` (the IRIS session text: TOP 5, `ORDER BY r.ID DESC`). L431-438 `load_errors`. L457 the heading in `attempt_block`.
- `ci/tests/stack-sh.test.sh` -- 1000 lines (the cap). L49-50: header. L164-165: the fake session, which prints `$FAKE_DIR/load-errors` for any input that names `%SQL_Diag.Result`. L964-983: rows `loaderr`, `loadnone`, `loadbroken`, `loadoff` and the SQL pin.
- IRIS reference, read-only (cite by name, never paste): `%SQL.Util.Loader` `loadData` gets the gateway first for each statement, through `$system.external.getJavaGateway()` when the statement names no server. Any exception there becomes a result with SQLCODE -219, `%ROWCOUNT` 0 and the message "External Language Server '...' required by this query could not be started". `%External.Server` has `isServerRunning`, `startServer`, `stopServer`, `modifyServer` (only while stopped) and `getServer`. `%SQL.Diag.Result` has `addDiagResult`, `updateStatement`, `updateResult` and the columns `statement` and `sqlcode`.
- Evidence (scratchpad, read-only, not committed): `e33-run3l-shorttoday-up.log`, `e33-run3l-t3.log` L438-439. `e33-12-els-hosted-run.log`: hosted run 49233777049, full log. `e33-12-els-warm.log`, `e33-12-els-06.log`, `e33-12-els-busy.log`, `e33-12-els-busy20.log`: start times. `e33-12-els-control.log`, `e33-12-els-red.log`, `e33-12-els-natural1.log`, `e33-12-els-race.log`: loader runs. `e33-12-els-ipm-red.out`: the IPM install with the server forced down. The scripts: `e33-12-els-*.cos`.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Ops/LanguageServer.cls` -- NEW `Class OcuDocket.Ops.LanguageServer Extends %RegisteredObject`. Parameters:
  - `Server = "%Java Server"`: the server the loader uses when a statement names none.
  - `Tries = 3` and `Pause = 10`, with the basis from Design Notes in their doc comments.
  - `StepLine = "STEP language-server answered after {seconds} s (try {try} of {tries})"`.
  - `NotStartedMessage = "OcuDocket was not installed: the External Language Server {server}, which the dataset load needs, did not answer after {tries} tries in {seconds} s. Its last answer was: {cause}"`.
  - `LostMessage = "OcuDocket was not installed: LOAD DATA could not reach the External Language Server {server} (SQLCODE -219) for {files}."`.

  `ClassMethod Ready(plan As %String, Output mark As %String, Output line As %String, tries As %Integer = {..#Tries}) As %Status`:
  1. Set `mark` and `line` to "". If `plan` is not `all`, `main` or `bom`, return OK at once, with no probe.
  2. Otherwise, for each try from 1 to `tries`, probe: `$system.external.getGateway(..#Server)`, then one call on it (`invoke("java.lang.System", "getProperty", "java.version")`), then `disconnect()`, all in a Try. The probe starts a stopped server, the way the loader does.
  3. On the first answer, set `line` to StepLine (whole seconds since the first try, by `Ticks()`) and `mark` to `SELECT MAX(ID) FROM %SQL_Diag.Result` (0 when the table is empty), and return OK.
  4. After a failed try that is not the last, `Hang ..#Pause`.
  5. After the last try, return NotStartedMessage filled in. `{cause}` is `AfterInstall.Cause()` of the last error status.

  `ClassMethod Named(sc As %Status, mark As %String) As %Status`:
  1. Return `sc` unchanged if it is OK, or if `mark` is "".
  2. Otherwise run the constant query `SELECT statement FROM %SQL_Diag.Result WHERE ID > ? AND sqlcode = -219 ORDER BY ID`. A file is the last `/` part of the first quoted string in a statement, as `ci/stack.sh` reads it.
  3. If no row comes back, return `sc` unchanged. Otherwise return an error: LostMessage with `{files}` joined by ", ", a space, then `AfterInstall.Cause(sc)` without a leading "OcuDocket was not installed: ".

  No method writes to the terminal, and the source never contains the word `DataLoader` -- the helper -- the single place both install paths reach (Rule 2).
- `src/OcuDocket/Ops/Installer.cls` -- Initialize `mark = ""` with the other variables. Just before the `Dataset.Load` line, add `If $$$ISOK(sc) Set sc = ##class(OcuDocket.Ops.LanguageServer).Ready(plan, .mark, .line)` and `If $$$ISOK(sc) && (line '= "") Write !, line`. Just after the `Dataset.Load` line, add `Set sc = ##class(OcuDocket.Ops.LanguageServer).Named(sc, mark)`. Add one sentence about the step to `Install`'s doc comment, at its place in the order -- both paths -- AD-12, AD-17.
- `src/OcuDocket/Test/Ops/InstallerTest.cls` -- in `TestInstallRecordsItsEndLast`, find `LanguageServer).Ready(plan, .mark, .line)` and `LanguageServer).Named(sc, mark)`. Assert declarations < Ready < Load < Named < CompareFigures -- the order pin.
- `src/OcuDocket/Test/Ops/LanguageServerTest.cls` -- NEW, tier 2.
  - `OnBeforeAllTests` saves `getServer(Server)`'s `JavaHome` and `isServerRunning`. `OnAfterAllTests` and every test's cleanup stop the server, put `JavaHome` back with `modifyServer`, and start the server again if it was running, so that a later LOAD DATA test (DatasetZeroRowsTest) finds it as before. A header names the system state it changes.
  - **T1** `TestReadyStartsAStoppedServer`: `stopServer`, then `Ready("all", .mark, .line)` is OK. The server is running. `line` matches StepLine with try 1 of 3. `mark` equals `MAX(ID)` of `%SQL_Diag.Result` (0 when none).
  - **T2** `TestReadyDoesNothingWhenNothingLoads`: `stopServer`. `Ready("none")` and `Ready("refuse:SC_Data.Carrier")` are each OK, with `line` and `mark` empty. The server is still stopped.
  - **T3** `TestReadyStopsNamedWhenTheServerCannotAnswer`: stop the server, set `JavaHome` to `/nonexistent-ocudocket-java`, then call `Ready("all", .mark, .line, 2)`. Assert:
    - it is an error whose text is NotStartedMessage with server `%Java Server` and tries 2, and the cause contains "Connection cannot be established";
    - `mark` and `line` are empty;
    - the elapsed `Ticks()` is at least `Pause` plus 100 s (two failed tries of about 60 s each, measured 60.2 s) and under 150 s, so there is no pause after the last try.

    Restore in all paths.
  - **T4** `TestNamedNamesTheFilesWithMinus219`:
    1. Seed one `%SQL.Diag.Result` row with its own class methods: statement `LOAD DATA FROM FILE '/zz/zz-carriers.csv' INTO SC_Data.Carrier`, sqlcode -219. Set `mark = id - 1`.
    2. Assert that `Named($$$ERROR($$$GeneralError, "OcuDocket was not installed: SC_Data.Carrier (zz-carriers.csv) holds 0 rows after the load, and the dataset's manifest says 3."), mark)` is LostMessage with `{files}` = `zz-carriers.csv`, then a space and "SC_Data.Carrier (zz-carriers.csv) holds 0 rows after the load, and the dataset's manifest says 3.".
    3. Assert that an OK status stays OK, that `mark = id` leaves the error unchanged, and that a seeded -400 row alone is not named.
    4. `%DeleteId` each seeded row after the test.

    If the class methods refuse, use one constant `INSERT INTO %SQL_Diag.Result (statement, sqlcode) VALUES (?, ?)`, and record the choice in Design Notes.
- `ci/stack.sh` -- `load_errors_lines`: remove `TOP 5` and use `ORDER BY r.ID` (oldest first), keeping everything else. `load_errors`:
  - print `<n> failed statements`, then every line when n ≤ 10, otherwise the first 5, `... <n-10> more ...` and the last 5 (shell, from the session's `RES` lines);
  - keep `none` and `unavailable` exactly.

  The heading becomes `LOAD DATA errors, oldest first:`. Update the comments above both functions and the up header's evidence sentence.
- `ci/tests/stack-sh.test.sh` -- update `loaderr`, `loadnone` and `loadbroken` to the new heading, and `loaderr` to its count line `2 failed statements`. Add one row, `loadmany`: 12 `RES` lines in `load-errors` give `12 failed statements`, the 1st to 5th and 8th to 12th lines, `... 2 more ...`, and neither the 6th nor the 7th line. Update the SQL pin to `ORDER BY r.ID` with no `TOP 5`, and no `DESC`. Update header lines L49-50. Stay at 1000 lines or fewer: trim the header or combine checks, and drop no assertion.

**Acceptance Criteria:**
- Given a release tree of the fixed working tree on a bare stack with `%Java Server` stopped, when the README's ipm-manager and ipm-package blocks run, then the output shows `Activate SUCCESS`, the `STEP language-server answered after` line before the first `CHECK SC_Data.` line, and all 17 CHECK lines (IPM path: the consumer `Installer.Install` reads the helper's answer and the load runs after it).
- Given `ci/stack.sh up` of the fixed working tree, when it ends with `attempt=1`, then `/durable/ocudocket/log` in the stack's container holds the `STEP language-server answered after` line before the first `CHECK` line (Docker path, the same consumer).
- Given a fresh bare stack with `%Java Server` forced down (`JavaHome` set to `/nonexistent-ocudocket-java`, server stopped), when the README blocks run on the fixed tree, then the output shows `Activate FAILURE` and the stop message "OcuDocket was not installed: the External Language Server %Java Server, which the dataset load needs, did not answer after 3 tries in <s> s. Its last answer was: ..." with s between 180 and 240. There is no CHECK line. `SELECT COUNT(*) FROM %SQL_Diag.Result WHERE sqlcode = -219` is 0. SC_Data.Carrier is 0. The unfixed tree gave -219 on all 16 statements, loader status 1, 0 rows and the row check's stop (the red, Design Notes).
- Given the existing `DatasetZeroRowsTest`, when it runs alone on the fixed stack, then it passes unchanged: a load with 0 rows still fails at the row check.
- Given every test added or changed, when each runs alone on a fresh stack and the three Ops/Product classes run in reverse order, then all pass. Each named mutation in Verification goes red, and the tree is byte-identical after.

### Review Findings

Code review 1 (2026-12-15), review tier full-opus. Layers that ran: blind-hunter, edge-case-hunter, verification-gap and acceptance-auditor, none failed. 41 raw findings (37 from the layers, 4 from this review's own runs) were grouped into 19 entries: high 0, medium 9, low 10. All 9 mediums and 8 lows are patched in this pass, 1 low closes its mutation lines (Rule 19), 1 low is deferred as wontfix-accepted (DW-786), and 10 findings are rejected (appendix). Rule 3: the QA suite runs the helper against a real instance and a real `%Java Server` (LanguageServerTest), and the install tier now checks the STEP line in real installs.

- [x] [Review][Patch] (med) `InstallerTest` did not pin the `If $$$ISOK(sc)` guard on the `Ready` line or on the step line's `Write`, nor that `Named` runs unguarded. A removed guard (a failed declaration overwritten by the probe's OK) or a guard added to `Named` (the naming switched off) stayed green [src/OcuDocket/Test/Ops/InstallerTest.cls:112] — both lines are in the guarded-step list, and a guarded `Named` line must be absent. m2 and m3 are red.
- [x] [Review][Patch] (med) AC1 and AC2: the STEP line's place before the first CHECK line was pinned only by hand runs [src/OcuDocket/Test/Ops/InstallerTest.cls:114; ci/install-tier/ipm.sh; ci/install-tier/default.sh] — `InstallerTest` pins the `Write` between `Ready` and `Load` (m4 red). The install tier now checks the IPM terminal (`clean`) and the Docker log (`default`) for `STEP language-server answered after <n> s (try <k> of 3)` before the first CHECK line. Both rows were run against real output (the implement's IPM log, and this review's stack log at line 5, 1 s, before line 6): green, and red with the line moved after the first CHECK or missing.
- [x] [Review][Patch] (med) T3 and T4 built their expected stop messages from the parameters under test, so a `NotStartedMessage` without `{tries}` or a `LostMessage` without `{files}` stayed green [src/OcuDocket/Test/Ops/LanguageServerTest.cls] — both now compare literal texts. m7 (T4) and m8 (T3) are red.
- [x] [Review][Patch] (med) T3's bounds moved with `Pause`, so `Pause = 0` passed [LanguageServerTest.cls T3] — the pause is pinned at its decided 10 s. m9 is red.
- [x] [Review][Patch] (med) The matrix row "Server already running" had no test [LanguageServerTest.cls] — new `TestReadyAnswersAtOnceWhenTheServerRuns`: try 1 of 3, under 5 s, the mark, and the server still runs. m12 is red (10 s).
- [x] [Review][Patch] (med) `NotStartedMessage` ended in `{cause}` with no period, so on a first install the remains sentence ran into it ("...cannot be established The install stopped ...") [src/OcuDocket/Ops/LanguageServer.cls:28] — the message ends with one period, and `Ready` strips a period or space at the end of the cause. m11 is red. This is public install text: it joins the other two texts in the lead's veto-window classification.
- [x] [Review][Patch] (med) The basis beside `Tries` and `Pause` stated unmeasured coverage as fact (condition 3) [LanguageServer.cls:14-24] — rewritten:
  - the 60 s try is IRIS's confirmation wait, named, and a try lasts at most that;
  - one measured try ended early;
  - the fast failure's length is not measured (DW-781), and the 20 s coverage is labeled inference;
  - `Pause` is a chosen value;
  - the worst case names its condition.
- [x] [Review][Patch] (med) Tests that stop the server and then probe at once raced the old server's exit. The QA method went red on this review's first stack: "answered after 11 s (try 2 of 3)" for the plan bom [LanguageServerTest.cls] — new `StopServer` waits until the port refuses a connection, and every stop in the class goes through it. Measured: 3 of 6 probes right after a stop failed in 0.01 s with "Communication failure on port". `stopServer` took 0.01 to 8.08 s, and the port was free at most 0.06 s after it returned (16 of 16).
- [x] [Review][Patch] (med) T3's 125 s lower bound could fail a correct implementation. On this review's second fresh stack T3 took 88.2 s: "2 tries in 88 s", with the last cause "Connection cannot be established". So one try ended after about 18 s instead of IRIS's 60 s wait. Four repeats of the same sequence (8 tries) all took 59.2 to 60.2 s, and the cause was not found [LanguageServerTest.cls T3] — the time bounds are now ones a correct run cannot cross:
  - at least 60 + 10 - 5 s (the last try's cause proves a full wait);
  - under 2 x 60 + 2 x 10 - 3 s (an extra pause after full tries).

  The loop's structure (the tries, the end at the first answer, the pause only between tries) is pinned from `Ready`'s source by new `TestReadyPausesOnlyBetweenTries`, as `InstallerTest` pins `Install`'s order. The mutations retry, pause and no pause after the last try are red there. T3 logs `not_started_seconds=`, so the hosted ci-check run records its time.
- [x] [Review][Patch] (low) Nothing checked the seconds in the stop message [LanguageServerTest.cls T3] — they must equal the measured elapsed within 1 s. m10 is red (60 against 129).
- [x] [Review][Patch] (low) `Restore` never checked what it put back [LanguageServerTest.cls Restore] — after each test it asserts the JavaHome and the running state from before the class. DatasetZeroRowsTest then passed in 6.6 s; a broken server would have taken minutes of -219s.
- [x] [Review][Patch] (low) The SQL pin of `stack-sh.test.sh` blocked only `TOP 5` [ci/tests/stack-sh.test.sh:983] — it pins the outer select's start `SELECT r.statement AS stmt, ` and no DESC. `TOP 10` is red.
- [x] [Review][Patch] (low) The status of `%DeleteId` on a seeded row went unchecked [LanguageServerTest.cls DeleteSeeded] — it is asserted OK.
- [x] [Review][Patch] (low) `Probe` counted a failed disconnect as a failed try [LanguageServer.cls Probe] — the disconnect is outside the call's Try, so only the call decides.
- [x] [Review][Patch] (low) The QA method's mark assert could not fail on an empty diagnostics table [LanguageServerTest.cls] — it seeds a row and asserts the mark is at least its ID.
- [x] [Review][Patch] (low) Doc drift: "the rows T4 seeded" (T1 and the QA method seed rows too), and a class header that did not name the QA method [LanguageServerTest.cls] — corrected.
- [x] [Review][Patch] (low) `ci/stack.sh`'s header read as if the password filter applied to the LOAD DATA lines only [ci/stack.sh:26] — reworded: it applies to the whole block.
- [x] [Review][Patch] (low) Stale or missing `mutation:` lines (Rule 19):
  - the retry line still cited 70.1 s against 110 s;
  - AC3's wiring (`Ready`'s status discarded) had no line;
  - AC4 had no line: DatasetZeroRowsTest cannot see this story's code, and T4's "-400 alone" and "a mark at the last row" are its pins.

  All three were re-run in this pass and are written below.
- [x] [Review][Defer] (low) Story 3.5's formula would put the tier 2 limit at about 76 min once this class (about 3 min) joins the larger part; the limit is 72 [.github/workflows/ci.yml:120, held by Epic 21] — deferred as wontfix-accepted (DW-786). The whole tier on one hosted runner took 63.97 min (+3 = 67, under 72), and the last hosted parts took 24 and 43 min.

Not changed and noted for the lead:
- The worst case of the named stop fits the install tier's 300 s package load: 200.75 + 86 (hosted IPM clean) = 287 s.
- T3's hosted time is not measured yet; the ci-check run logs it.

Rejected:
- false: the QA method is uncommitted (blind-hunter, verification-gap). By process, QA does not commit; the lead's commit takes QA's tests.
- false: "did not answer ... Its last answer was" contradicts itself (acceptance-auditor). It is the house wording of `AfterInstall.StartFailedDetail` ("The production's last answer was: {cause} ...").
- false: the 139.2 s of the mutation "no pause after the last try" is arithmetic (edge-case-hunter). It is a measured value: tries measure 59.2 to 60.25 s.
- low: `Probe` has no time bound of its own when a server accepts and never answers (edge-case-hunter). Rejected as wontfix-theoretical: the loader's own gateway call, right after, has the same exposure, and it has never been seen. It becomes real if an install hangs in the STEP language-server step.
- low: `Ready` uses Install's plan while `Load` decides its own (edge-case-hunter). No step between the two `Decide` calls writes a manifest table, and the fix needs the held `Dataset.cls`.
- low: an interrupted T3 leaves the bad JavaHome as the next run's baseline (edge-case-hunter, verification-gap). This runs on throwaway stacks only. It becomes real if OnBeforeAllTests reads `/nonexistent-ocudocket-java`.
- low: `LastId` treats a failed query as an empty table (acceptance-auditor). It is a MAX on a system table under the installer's %All, and the fix would add a guard.
- low: "1 failed statements" when n is 1 (this review). The text `<n> failed statements` is spec-bound.
- spec edit: four spec texts are out of date (blind-hunter, acceptance-auditor). The fixes would edit the spec under review; the real figures are in this section and in Verification.
  - Design Notes' T3 run list leaves out 129.30 and 129.34 s.
  - Tasks still give T3's bounds as 100 and 150 s.
  - Tasks give T4's seed text with `INTO SC_Data.Carrier`, and Design Notes name a `zz-customers.csv` seed at -219.
  - The ordered run is not recorded.
- bookkeeping: the cycle log's four event lines sit under the repro note's last bullet (blind-hunter). The cycle log is the lead's file, and a review writes no cycle-log entry.

## Spec Change Log

## Review Triage Log

### 2026-12-14 — Review pass
- verdicts: 30 findings — high 0, medium 5, low 23, false 2, maybe-false 0; 15 patched, 15 rejected (the intent-alignment layer reported no finding, only readings)
- findings:
  - Blind Hunter
    - `[low]` `[patch]` Probe leaves the gateway connected when `invoke` throws, and `version` is unused — `Probe` now disconnects in the Catch and drops the unused variable.
    - `[low]` `[patch]` `Named` drops a -219 statement with no quoted file — `Named` names it `?` (as `ci/stack.sh` does); T4 pins it.
    - `[low]` `[reject]` `Named` runs only when the load's status is an error — the spec and the matrix keep the row check as the gate ("The row check stays as it is"); by-design, spec-bound.
    - `[low]` `[reject]` `Ready` repeats the plan names `all`, `main`, `bom` — the spec names them; one use, no divergence shown.
    - `[medium]` `[patch]` Test gaps: the join of two files, a statement with no file, the try-2 path, `main`/`bom` — join, mark between rows and the `?` are pinned in T4; try 2 and `main`/`bom` rejected (a pass on try 2 needs a server that fails once then answers, which a stack cannot make; the plan check has its own T2 pin).
    - `[low]` `[patch]` The test header names T3 and T4, not the methods — header rewritten with the method names.
    - `[medium]` `[patch]` `loadmany` does not pin 10 and 11 — now a loop over 10, 11, 12; the `-le 10` mutation goes red at 10.
    - `[low]` `[reject]` The header of `stack-sh.test.sh` is rewrapped — the spec requires the file to stay at 1000 lines or fewer.
    - `[low]` `[reject]` Oldest-first evidence reads every failed statement in the instance — the spec decides this ("the failed statements of the instance"); a failed attempt is on a new container.
    - `[low]` `[reject]` T3 depends on IRIS's own 60 s wait — the spec's basis (measured 60.2 and 60.25 s, 3 runs at 130.2 to 130.3 s, also at 0.6 CPU); an assertion of the pause by another route needs an injected clock, which AD-3 does not allow in the test.
  - Edge Case Hunter
    - `[false]` `[reject]` `Dataset.Load` throws, so `Named` is skipped — `Load` has its own Try/Catch and returns a status for any error; a -219 returns no exception.
    - `[low]` `[reject]` `Named` skips an OK status — same as the by-design row above.
    - `[low]` `[patch]` A -219 statement with no file is dropped — same fix as above (`?`).
    - `[low]` `[reject]` `mark` and `Named` unscoped by job and namespace — an install is the only writer of LOAD DATA diagnostics while it runs; theoretical.
    - `[low]` `[patch]` Gateway leak in `Probe` — same fix as above.
    - `[low]` `[reject]` `tries` below 1 gives a message of 0 tries — `tries` is a parameter default of 3 and the only caller passes none; theoretical.
    - `[low]` `[patch]` `Restore` skips the JavaHome restore and the restart when `stopServer` throws — three separate Try blocks.
    - `[low]` `[reject]` T3 depends on a 60 s failure and the text of the cause — spec basis, measured; see above.
    - `[low]` `[reject]` Evidence of `ci/stack.sh` includes older failed statements — see above.
    - `[false]` `[reject]` The password filter drops lines after the count was printed — the filter only drops a line with "password" in it; the file names and messages of LOAD DATA do not carry it.
    - `[low]` `[patch]` A statement with no quoted path parity with `ci/stack.sh` — same fix as above.
  - Verification Gap
    - `[medium]` `[patch]` `Install`'s wiring is pinned by text only; the step line write and the `Set sc =` could go — `InstallerTest` now pins `Set sc = ...Ready`, `Set sc = ...Named` and the `Write !, line` text; both mutations red.
    - `[medium]` `[patch]` T3's bounds pass a missing pause and a pause after the last try — bounds now 125 and 137 s; both mutations red.
    - `[medium]` `[patch]` `loadmany` boundary (10/11) — see above.
    - `[low]` `[patch]` Mutation lines missing for the STEP line, the pause, `mark`, the boundary, the join — eight lines added to `## Verification`.
    - `[low]` `[patch]` T1 compares `mark` with the test's own `MAX(ID)` and may see an empty table — T1 seeds a row first and asserts `mark` is at least its ID; the `mark = 0` mutation is red.
    - `[low]` `[reject]` `Restore` starts the server and does not wait for it — `Ready` and LOAD DATA probe and start the server themselves, so a later test does not act on an unready server.
    - `[low]` `[reject]` T3's pass depends on a 60 s failure — see above.
    - `[low]` `[patch]` `Probe` assigns `version`, never used — removed.
    - `[low]` `[reject]` The first 5 lines may be earlier, unrelated failures — see above.

## Design Notes

**Governing ADs:** AD-3 (durations through `Clock.Ticks()`; `ci/clock.py check`), AD-8 (the product loader is an allowed non-REST call, and nothing else of the product is touched. `%Java Server`'s configuration is not changed: AD-8 names the only two shipped settings an install changes), AD-12 (the installer's step order: the server step sits inside "load the dataset ... and check row counts"), AD-17 (one installer on both paths: the fix lives in `Installer.Install`, so Docker and IPM both get it), AD-22 (the new test is tier 2, on a throwaway stack). No AC contradicts an AD.

**Footprint:** `src/OcuDocket/Ops/Installer.cls` and the new `src/OcuDocket/Ops/LanguageServer.cls` are product code outside Epic 33's footprint. The cause is in the install (evidence below; U-241), so the lead lists them as footprint extensions. **Needs held-file grant: none.** The held files (`Dataset.cls`, `docker/after-start.sh`, `ci/install-tier.sh`, `install.sh`) need no edit: `Installer.Install` is the one place both paths reach before `Dataset.Load`.

**Rule 2:** `LanguageServer` extends `AfterInstall`'s pattern and reuses its `Cause()`, and the message shape follows `NotStarted`/`StartFailedDetail`. It is a new class because no sibling starts or probes an External Language Server, and it sits in `Ops` with the installer, because it calls no product class. `LanguageServerTest` follows `DatasetZeroRowsTest`'s shape (save, act, restore in all paths). **Consumed-by:** `Installer.Install` (this story, both paths). **Consumes:** `%External.Server`/`$system.external` (`getGateway`, `stopServer`, `modifyServer`, `getServer`, `isServerRunning`), `%SQL_Diag.Result`. The Integration ACs are the first three ACs above: a real install on a real instance, never a mock. **Rule 17:** `LEDGER slice` for this key is empty: no owned DW entries.

**Red first (on `ocd-epic-33-e33els`, a bare stack of head e4e325be, capped at 0.6 CPU from the second measurement on).** The loader was run directly on the 16 main files of the supplied dataset (host cache, copied to `/tmp/ocd-ds`), inside a transaction that was then rolled back:
- Control, server stopped but able to start: `RES running_before=0 loader_sc=1 secs=25.0`, every table at its count, every statement sqlcode 0.
- Forced down (`JavaHome` `/nonexistent-java`, server stopped):
  ```
  RES running_before=0 loader_sc=1 secs=887.5
  RES counts Carrier=0 Customer=0 Location=0 Product=0 Supplier=0 SalesOrder=0 SalesOrderLine=0 PurchaseOrder=0 PurchaseOrderLine=0 SalesShipment=0 SalesShipmentLine=0
  RES diag locations.csv:-219/ carriers.csv:-219/ products.csv:-219/ customers.csv:-219/ suppliers.csv:-219/ inventoryThresholds.csv:-219/ productInventory.csv:-219/ salesOrders.csv:-219/ salesOrderLines.csv:-219/ salesShipments.csv:-219/ salesShipmentLines.csv:-219/ purchaseOrders.csv:-219/ purchaseOrderLines.csv:-219/ supplyShipments.csv:-219/ supplyShipmentLines.csv:-219/ demandPlan.csv:-219/
  ```
  -219 on all 16 statements, 0 rows, OK status: about 55 s per statement.
- The row check catching it, through the real IPM install. This used the README blocks on the unfixed tree, with `JavaHome` set to `/tmp/e33java`, a java that exits 1. The run took 1054 s (`e33-12-els-ipm-red.out`). Each of the 17 statements (16 by LoadData, then LoadBOM's bom.csv) printed:
  ```
  [SQLCODE: <-219>:<External Language Server required by this query could not be started>]
  [%msg: <External Language Server '' required by this query could not be started. Please ensure all gateway dependencies are setup properly>]
  0 Rows Affected
  ```
  It ended:
  ```
  BOM Loaded.
  [ocudocket]	Activate FAILURE
  ERROR! OcuDocket was not installed: SC_Data.Carrier (carriers.csv) holds 0 rows after the load, and the dataset's manifest says 3. The install stopped after it began writing to the product, ...
  ```
  This is the local failure's message word for word.

**What was running when it happened locally (run3l, head a3b48f33, 2026-12-14 23:16 UTC).**
- Tier 3 was running `ci/tier3/short-today.test.sh`, which starts its own stack, `ocd-epic-33-shorttoday65075`. `ci/tier.sh`'s own tier 3 stack was up beside it, so this lane had 2 stacks. Other lanes' stacks on the machine at that moment are not recorded (`docker ps` now cannot tell).
- The line printed before short-today: "docker 40% used, 296249 MB free; tmp 87% used, 249333 MB free; memory 43256 MB available". The Docker VM has 16 CPUs and 64 GB.
- The first attempt took 241 s and failed with carriers.csv at 0 rows. The newest five failures were purchaseOrderLines.csv (sqlcode 0, 3075 FK errors), then purchaseOrders, salesShipmentLines, salesShipments and salesOrderLines (-219, 0 errors). Statement 13 (purchaseOrderLines) reached the server, so the server came up during the load.
- Five or more -219s inside 241 s means each failed in well under the 55 to 60 s that a start that cannot succeed takes. So the local failure was a fast one. What caused it was not reproduced: CPU contention did not (24 busy loops at 0.6 CPU, server stopped: all 16 loaded, `e33-12-els-natural1.log`), and neither did a second process starting the server as the load began (`e33-12-els-race.log`). This is recorded as not measured. The STEP line will record the real start times from now on.

**Hosted run 49233777049 (searched 2026-12-14; the log is still available, 12,259 lines):** there is no `-219`, no "External Language" and no "LOAD DATA errors" in it. Its head 6bf04144 predates Story 33.10's error block (`git show 6bf04144:ci/stack.sh` has no "LOAD DATA errors"), so whether it was -219 cannot be told from the log. It has the same signature: the first attempt of `stop-buying.test.sh` exited 1 after 191 s with SC_Data.Carrier (carriers.csv) at 0 rows of 3, the container logged "Skipped rolling back 490 update(s)" (local: 508), and disk was at 95.49%.

**Measured start times of `%Java Server` (head e4e325be, local Docker VM with 16 CPUs, time from the start call until a `getJavaGateway()` call answers):**

| Condition | Runs | Median | Max |
| --- | --- | --- | --- |
| Cold (first start, 6 s after boot), full CPU | 1 | 1.031 s | 1.031 s |
| Warm, full CPU | 5 | 1.044 s | 1.056 s |
| Warm, 0.6 CPU | 5 | 1.038 s | 1.114 s |
| 0.6 CPU, 6 busy loops | 3 | 4.005 s | 4.012 s |
| 0.6 CPU, about 20 busy loops | 3 | 14.70 s | 24.21 s |
| A start that cannot succeed (`ERROR #5023: Remote Gateway Error: Connection cannot be established`) | 2 | 60.2 s | 60.25 s |

**Wait and retry, with the basis (Story 3.5's rule).**
- One try is one probe, and IRIS's own start wait bounds it: about 60 s, measured 60.2 and 60.25 s.
- The slowest measured success, 24.21 s (0.6 CPU, about 20 busy loops, 3 runs, median 14.70 s), fits inside one try with a 2.5 times headroom. So no wait is added for a slow start.
- `Tries = 3` (the first try and 2 retries) and `Pause = 10` s cover a fast failure that clears within about 20 s. The pause is 2 times `%Java Server`'s `ConnectionTimeout`, which is 5 s as shipped (read from `getServer`).
- That the local fast failure cleared within one load is measured: statement 13 of 16 loaded. Its exact duration is not (inference: under 241 s).
- Worst case before the named stop: 3 x 60.25 + 2 x 10 = 200.75 s, rounded to "about 200 s". The success path adds about 1 s (median 1.04 s).
- `install.sh`'s 3060 s ceiling budgets the package load at 300 s. The hosted `ipm_clean_seconds` is 86. A 24 s start fits inside it, so `install.sh` (held) needs no change.

**Decided in-stage:**
- The retry is on the server's answer before the first LOAD DATA, not on the load. `Dataset.Load` removes the package folder on any error of a first install, and a partly loaded set of tables cannot be loaded again. A -219 that still happens during the load is the named failure `LostMessage`, with no retry.
- The helper probes with `getGateway` and does not call `startServer` first. The probe starts a stopped server the way the loader does, so one call both starts and proves it answers.
- The step runs right before `Dataset.Load`, after the declarations. It is as close to the first LOAD DATA as possible, so a stop there carries `RemainsMessage`. Running it before any write was considered and rejected: the declarations take minutes, and the server's state then is what matters.
- The new message texts are `NotStartedMessage`, `LostMessage` and `StepLine`, as above. They are install output that the AC requires ("a named failure"), worded like the existing `OcuDocket was not installed:` messages. The lead may classify them under the veto window for public text.
- The "whole block" of condition 3 is read as the failed statements of the instance: their count, then every one of them up to 10, otherwise the first 5 and the last 5. Each line keeps the statement's first message.
- Raising `%Java Server`'s `InitializationTimeout` or `ConnectionTimeout` at install was rejected: it changes a shipped system setting (AD-8).

- The T4 seed rows are `LOAD DATA FROM FILE '/zz/zz-carriers.csv'` and `LOAD DATA FROM FILE '/zz/zz-customers.csv'`, without `INTO SC_Data.<table>`: the layers check (AD-1 (c), `ci/layers.py`) reads `LOAD DATA ... INTO SC_` in a test outside `Test/Product` as a reach into the product's tables. `Named` reads only the first quoted string, so the shorter text pins the same behavior. The seed uses the class methods (`addDiagResult`, `updateStatement`, `updateResult`), which accepted it.
- The `loadmany` row is a loop over 10, 11 and 12 failed statements (the edge of the all-lines branch, the first omitted line, and the spec's 12). Each builds its expected block in a variable and compares the whole block of the stderr in one assert (the count line, then every line up to 10, otherwise lines 1 to 5, the omitted count and the last 5, in order). The header comment of `stack-sh.test.sh` was joined onto fewer lines to stay at 1000 lines.
- T4 seeds three rows (carriers and locations at -219, then one `LOAD DATA` with no file at -219) so the join of two files in order, the mark between them and the `?` for a statement without a file (the way `ci/stack.sh` prints it) are pinned. T1 seeds one row first, so a `mark` that is always 0 cannot pass.
- T3's bounds are 125 s (at least) and 137 s (under): two failed tries of about 60.2 s plus the pause give 130.2 s (3 runs: 130.3, 130.3, 130.2), no pause 120.2 s, a pause after the last try 139.2 s. The earlier bounds (110 s and 150 s) passed both of those defects.

**Proposed DW entries (for the lead to file; condition 5, no new scope):**
- (a) The cause of the fast -219 (local run3l and maybe hosted 49233777049) is not reproduced. CPU contention and a concurrent start were ruled out. The STEP line's seconds and `LostMessage` will name it the next time it happens.
- (b) LOAD DATA's rollback logs "Skipped rolling back N update(s)" (96 in the control here, 508 locally, 490 hosted). The rows did roll back (all counts 0 after `TROLLBACK` in the control). Observation only: not this cause.

**Repro note for the cycle log (condition 6, not filed anywhere):** Product: Supply Chain Orchestrator Community 2026.1-1.7.3 (IRIS 2026.1 Build 234U), the product's dataset loader. Steps:
1. On a bare container, stop `%Java Server` and set its `JavaHome` to a folder that does not exist (`$system.external.modifyServer`).
2. Run the product's dataset loader `LoadData` on a folder of the 16 standard CSV files.

Observed: the status is 1 (OK). Every LOAD DATA records SQLCODE -219 "External Language Server ... could not be started" with 0 rows, about 55 s each (887.5 s in all), and every table stays empty. Expected: a status that is an error when a LOAD DATA statement fails with -219, so that a caller does not take an empty load for a successful one.

## Verification

Throwaway environment:
- Set `SCR=<tmp>/claude-501/s/808540221120/scratchpad; export TMPDIR=$SCR OCD_STACK_ROOT=$SCR`.
- First check that `docker compose ls -a | grep -E 'ocd-epic-33|ocd-it'` shows nothing, and keep one stack at a time. If the cap refuses, prefix `OCD_STACK_CAP=8`.
- Never the dev slot: T3 and the forced-down install change `%Java Server`.
- A class runs through `bash ci/stack.sh session --name <s> SC` with `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Set ^UnitTestRoot = "/tmp/ocd-unit"` and `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")`.
- The README blocks run as in `$SCR/e33-12-els-ipm-manager.cos` (in %SYS) and `$SCR/e33-12-els-ipm-package.cos` (in SC), fed to `ci/stack.sh session --dir <bare stack dir>`. A forced-down state is `$SCR/e33-12-els-break.cos` (with the path changed to `/nonexistent-ocudocket-java`). The stop script is `$SCR/e33-12-els-stop.cos`.
- A run longer than 180 s writes to `$SCR/e33-12-*.log` and is waited on, never started twice.

**Commands:**
- `bash -n ci/stack.sh` (loop) -- rc 0.
- `bash ci/tests/stack-sh.test.sh > $SCR/e33-12-stacksh.log 2>&1; echo rc=$?; wc -l < ci/tests/stack-sh.test.sh` (loop) -- rc 0, no FAIL, 1000 lines or fewer.
- `bash ci/tests/install-tier-cli.test.sh > $SCR/e33-12-itcli.log 2>&1; echo rc=$?` (loop) -- rc 0.
- `python3 -I ci/clock.py check && python3 -I ci/layers.py check` (loop) -- every rule PASS.
- `grep -rlE 'DataLoader' src` (loop) -- prints only `src/OcuDocket/Product/Dataset.cls`.
- `bash ci/stack.sh up --name e33-12a > $SCR/e33-12-up-a.log 2>&1; echo rc=$?` (loop) -- rc 0, `attempt=1`. Then `docker exec <its container> cat /durable/ocudocket/log | grep -nE '^(STEP language-server|CHECK )' | head -3` shows the STEP line first (Docker path AC). Record its seconds.
- `LanguageServerTest` alone on `e33-12a` (loop) -- 4 of 4 pass. T3's seconds recorded.
- `InstallerTest` alone on `e33-12a` (loop) -- all pass.
- `DatasetZeroRowsTest` alone on `e33-12a` (loop) -- passes.
- `DatasetZeroRowsTest`, `InstallerTest`, `LanguageServerTest` in that order, one per call, on `e33-12a` (once) -- all pass. Then `docker update --cpus 0.6` on `e33-12a`'s container and `LanguageServerTest` once more (once) -- 4 of 4, T1's seconds recorded. Then `bash ci/stack.sh down --name e33-12a`.
- IPM path, server stopped (once):
  1. `bash ci/stack.sh up --bare --name e33-12i`, then the stop script in %SYS.
  2. Run the README blocks -- `Activate SUCCESS`, the STEP line before the first `CHECK SC_Data.` line, 17 CHECK lines.
  3. Run a session that seeds two `%SQL.Diag.Result` rows (sqlcode -219) and feeds `sed -n '/^load_errors_lines() {/,/^}/p' ci/stack.sh`'s heredoc body -- `RES` lines oldest first, then `RES end`. Delete the seeded rows.
  4. Run `down`.
- IPM path, forced down (once): `bash ci/stack.sh up --bare --name e33-12f`, the forced-down state, then the README blocks `> $SCR/e33-12-ipm-forced.log` -- the third AC (message, 180 to 240 s, no CHECK, no -219 row, Carrier 0). Then `down`.
- `bash ci/static-checks.sh > $SCR/e33-12-static.log 2>&1; echo rc=$?` (once) -- rc 0.
- The lead runs local tier 2 (both parts) and tier 3, and then the one `ci-check/epic33-run-3`.

Shared surfaces:
- `InstallerTest.TestInstallRecordsItsEndLast` (Install's step order).
- `stack-sh.test.sh`'s LOAD DATA rows and SQL pin (the heading changes from "newest first" to "oldest first"; no other file names it).
- `%Java Server`'s state and configuration: `LanguageServerTest` changes them and restores them, and `DatasetZeroRowsTest` needs the server.
- `%SQL_Diag.Result`: T4 adds and deletes rows.
- The install's STEP lines: a new label `language-server`. `listed-install.test.sh` and `install-tier/offline.sh` match only their own labels. Code review 1 added rows that match it in `ci/install-tier/ipm.sh` (`clean`, the terminal) and `ci/install-tier/default.sh` (the Docker log), both before the first CHECK line.

Every test added or changed passes on a fresh environment, in either order.

mutation (order): in `Installer.Install`, the `Ready` line moved after the `Dataset.Load` line → `InstallerTest` red at "the server answers before the load".
mutation (retry): `Ready`'s loop bound `tries` replaced by 1 → `TestReadyPausesOnlyBetweenTries` red at "Ready tries up to tries times" (code review 1; T3 took 69.2 s, inside its new bounds).
mutation (named stop): `Ready` returns `$$$OK` after its last try → T3 red at "is an error".
mutation (nothing to load): `Ready`'s plan check removed → T2 red at "the server is still stopped".
mutation (-219 named): `Named` returns `sc` → T4 red at the full-text assert (the lost message with the file).
mutation (row check kept): `Named` drops the text after LostMessage → T4 red at the same full-text assert (the row check's text missing from it).
mutation (first and last): `load_errors` prints only the newest 5 lines (`tail -n 5`) → `stack-sh.test.sh` red at `loadmany`.
mutation (count): the `<n> failed statements` line removed → `stack-sh.test.sh` red at `loaderr` and `loadmany`.
mutation (boundary): `load_errors`'s `-le 10` replaced by `-le 5` → `stack-sh.test.sh` red at the 10 failed statements case.
mutation (pause): `Ready`'s `If attempt < tries Hang ..#Pause` line removed → `TestReadyPausesOnlyBetweenTries` red at "a failed try that is not the last is followed by the pause" and "that pause is Ready's only wait" (code review 1).
mutation (no pause after the last try): `Ready`'s `attempt < tries` guard removed → `TestReadyPausesOnlyBetweenTries` red at "a failed try that is not the last is followed by the pause" (code review 1); T3's upper bound (137 s) also catches it when both tries run IRIS's full wait (139.2 s measured).
mutation (mark): `Ready` sets `mark = 0` → T1 red at "the mark is the highest ID of the diagnostics" and at "at least the ID of a row that was there before" (0 against 23).
mutation (join and order): `Named` joins with "," instead of ", " → T4 red at the full-text assert of both files.
mutation (no file): `Named`'s `?` for a statement without a file removed → T4 red at "named with a question mark".
mutation (step line written): `Install`'s `Write !, line` replaced by `Set line = line` → `InstallerTest` red at "the step line is written when the server answered".
mutation (status replaced): `Install`'s `Set sc = ...Named(sc, mark)` replaced by `Do ...Named(sc, mark)` → `InstallerTest` red at "the named status replaces the load's status".
mutation (plans that load, QA): `Ready`'s plan check without `&& (plan '= "bom")` → `LanguageServerTest.TestReadyProbesForEveryPlanThatLoads` red at the three asserts of the plan bom (the probe did not start the server, no step line, no mark); original reloaded, method green again.
(QA) Test added: `src/OcuDocket/Test/Ops/LanguageServerTest.cls` method `TestReadyProbesForEveryPlanThatLoads` (all, main, bom each probe), the class 5 of 5 on a fresh stack (T3 130.3 s).
Code review 1 mutations (each loaded into the review's stack `e33-cr` or `e33-cr2`, the test run alone, then the tree's file loaded back; the tree untouched):
mutation (probe unguarded, CR): `Install`'s `If $$$ISOK(sc)` removed from the `Ready` line → `InstallerTest` red at "runs only after every step before it succeeded: If $$$ISOK(sc) Set sc = ##class(OcuDocket.Ops.LanguageServer).Ready(plan, .mark, .line)".
mutation (naming guarded, CR): `If $$$ISOK(sc)` added before the `Named` line → `InstallerTest` red at "the naming runs whatever the load's status, so a failed load is named".
mutation (step line after the load, AC1/AC2, CR): the `Write !, line` line moved below the `Dataset.Load` line → `InstallerTest` red at "the step line is written after the probe and before the load, so it comes before the first CHECK line"; the install tier's two new rows read red on the same move made in copies of the real IPM output and of the stack's `/durable/ocudocket/log`.
mutation (probe's status discarded, AC3 wiring, CR): `Set sc = ...Ready(` replaced by `Do ...Ready(` → `InstallerTest` red at "the probe's status is the install's status".
mutation (no -219 row keeps the status, AC4, CR): `Named`'s `If files = "" Quit sc` removed → T4 red at "a statement with -400 alone is not named" and "a mark at the last row leaves the error unchanged".
mutation (lost message without its files, CR): `LostMessage` without ` for {files}` → T4 red at its three literal-text asserts.
mutation (fixed try count in the message, CR): `NotStartedMessage`'s `{tries}` replaced by 3 → T3 red at the literal head "...did not answer after 2 tries in ".
mutation (pause of 0 s, CR): `Pause = 0` → T3 red at "the pause between tries is the decided 10 s".
mutation (seconds of the last try only, CR): `started` reset before each probe → T3 red at "they are the seconds the tries took" (60 against 129).
mutation (no closing period, CR): `NotStartedMessage` without its final "." → T3 red at "the message ends with one period".
mutation (a wait before the first try, matrix row "Server already running", CR): `Hang ..#Pause` before the loop → `TestReadyAnswersAtOnceWhenTheServerRuns` red at "after a few seconds at most: 10".
mutation (any TOP on the evidence query, CR): `SELECT TOP 10 r.statement` in `load_errors_lines` → `stack-sh.test.sh` red at the SQL pin.
Code review 1 runs: on fresh stack `e33-cr2` (attempt=1; its log has the STEP line at line 5, 1 s, before the first CHECK at line 6) `LanguageServerTest` 7 of 7 (T3 130.4 s), then at 0.6 CPU 7 of 7 (T3 130.6 s), then `InstallerTest` 17 of 17 and `DatasetZeroRowsTest` 1 of 1 (6.6 s), in that reverse order on the same stack. An earlier run of the class on `e33-cr2`, before the T3 bounds changed, gave T3 88.2 s (red at the old 125 s floor). On `e33-cr`, before `StopServer`, the QA method gave "try 2 of 3" (red). `stack-sh.test.sh` 176 PASS, 1000 lines; `install-tier-cli.test.sh` rc 0; `ci/clock.py` and `ci/layers.py` PASS; `ci/static-checks.sh` rc 0; `ci/tests/python-unit.test.sh` rc 0, 1858 tests.
Each mutation runs on a scratch copy (classes loaded into `e33-12a` or `e33-12b`, then the tree's file reloaded). Restore with `cp`, and check that `git status --short` and `git diff --stat` are unchanged.

## Auto Run Result

Status: done
Blocking condition: none

Summary: `Installer.Install` now calls `OcuDocket.Ops.LanguageServer.Ready` right before `Dataset.Load` and `Named` right after it. `Ready` probes `%Java Server` up to 3 times with a 10 s pause (basis from Story 3.5's rule in Design Notes), writes `STEP language-server answered after <s> s (try <n> of 3)`, or stops with `NotStartedMessage` before any LOAD DATA runs. `Named` turns a -219 during the load into `LostMessage` with the files, keeping the row check's text. `ci/stack.sh` prints `<n> failed statements`, then all lines up to 10, otherwise the first 5, `... <n-10> more ...` and the last 5, oldest first.

Files changed:
- `src/OcuDocket/Ops/LanguageServer.cls` (new): the helper, `Ready`, `Named`.
- `src/OcuDocket/Ops/Installer.cls`: the two calls and the doc sentence (product code outside Epic 33's footprint: a footprint extension).
- `src/OcuDocket/Test/Ops/LanguageServerTest.cls` (new, tier 2): T1 to T4.
- `src/OcuDocket/Test/Ops/InstallerTest.cls`: the step order and the text pins.
- `ci/stack.sh`: the LOAD DATA block (count, first 5, last 5, oldest first).
- `ci/tests/stack-sh.test.sh`: `loaderr`, `loadnone`, `loadbroken`, the SQL pin, `loadmany` for 10, 11 and 12 (1000 lines).

Red before (unchanged tree, bare stack, `JavaHome` `/nonexistent-ocudocket-java`, README IPM blocks): 17 statements with `SQLCODE: <-219>`, no `CHECK` line, `RES n219=17`, `RES carrier=0`, then `Activate FAILURE` and `ERROR! OcuDocket was not installed: SC_Data.Carrier (carriers.csv) holds 0 rows after the load, and the dataset's manifest says 3.` (about 17 minutes).
Green after: Docker path (`ci/stack.sh up`, attempt=1): `/durable/ocudocket/log` line 5 `STEP language-server answered after 1 s (try 1 of 3)`, line 6 the first `CHECK`. IPM path, server stopped: the STEP line (1 s) at line 19, then 17 `CHECK` lines and `Activate SUCCESS`. IPM path, forced down: `Activate FAILURE`, no CHECK line, `OcuDocket was not installed: the External Language Server %Java Server, which the dataset load needs, did not answer after 3 tries in 199 s. Its last answer was: Remote Gateway Error: Connection cannot be established`, 0 `-219` rows, Carrier 0.

Review findings: 30 reported, 15 patched, 15 rejected, none deferred (see the Review Triage Log). Patches: the tighter T3 bounds (125 to 137 s), T1 seeds a row, T4 seeds three rows (two files in order, the mark between them, `?` for no file), `Restore` in three Try blocks, `Probe` disconnects after a failed call, `loadmany` for 10, 11 and 12, `InstallerTest` text pins for the three calls, eight new mutation lines.

Follow-up review recommended: true. Risk: T3's lower and upper bounds (125 and 137 s) rest on a 60 s IRIS wait measured on one local Docker VM (130.2 to 130.3 s in 4 runs, also at 0.6 CPU); a hosted runner that fails the start faster or slower would turn T3 red for no defect in the code. Patched mediums: 4 entries.

Verification performed: `bash -n ci/stack.sh`; `stack-sh.test.sh` 176 PASS, no FAIL, 1000 lines; `install-tier-cli.test.sh` rc 0; `ci/clock.py` and `ci/layers.py` all PASS; `grep -rlE 'DataLoader' src` only `Product/Dataset.cls`; `ci/static-checks.sh` rc 0; `ci/tests/python-unit.test.sh` 1858 tests pass; on fresh stacks `LanguageServerTest` (4 of 4, also at 0.6 CPU: T3 130.2 s), `InstallerTest` and `DatasetZeroRowsTest` pass, each alone. Every mutation line above was seen red and the tree restored byte-identical.

Residual risks: the cause of the fast -219 seen locally is not reproduced (DW (a)); `Probe`'s disconnect after a failed call is not pinned by a test; the three message texts are public install output for the lead's veto-window classification; tier 2 (full) and tier 3 are the lead's.
