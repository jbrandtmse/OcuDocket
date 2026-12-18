---
title: 'Give the External Language Server a start and a time budget, and show its state when it gives up'
type: 'bugfix'
created: '2026-12-15'
status: 'done'
baseline_revision: '4591476bf9333eb9c1464be3e00ab21d4d68ff65'
baseline_commit: 'f428c37e5010b3aef2df993085b3a74c33572296'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred:
  - summary: >-
      The {cause} text of the stop message is not capped, so a long last answer could push the state or RemainsMessage past the Docker RESULT line's 1000 characters.
    evidence: |-
      Every measured cause is under 60 characters ("Remote Gateway Error: Connection cannot be established"); no longer one was seen. It would be settled by a real failure whose cause is over about 200 characters.
    location: >-
      src/OcuDocket/Ops/LanguageServer.cls Ready
    severity: medium (unverified)
  - summary: >-
      The 350-character cut of the state sentence cannot be seen red with the real log, and a cut sentence ends with an ellipsis, not a period.
    evidence: |-
      Records are cut to 80 characters, so the sentence stays near 330. The spec fixes the cut; T3 pins the per-record bound instead.
    location: >-
      src/OcuDocket/Ops/LanguageServer.cls State
    severity: low
---

<intent-contract>

## Intent

**Problem:** Story 33.12's `LanguageServer.Ready` gives up after a fixed 3 tries, which is about 35 s when each try fails fast. On hosted run 49472103351 the `--offline` first install stopped this way ("did not answer after 3 tries in 35 s ... Connection cannot be established"). A try fails fast when another socket holds the server's port: IRIS then does not start the server, and it only tries to connect for 5 s. A hold like that can end within about 60 s. The stop message also says nothing about the server's own state, so the cause cannot be read from a failed run.

**Approach:** `Ready` keeps its probe, which IRIS's own path uses to start the server whenever it can. The try count becomes a time budget whose basis is measured, so a short hold no longer stops the install. When `Ready` gives up, the stop message adds the server's state: whether its Java process runs, whether its port is in use, and the newest records of its activity log. The text stays short enough for the Docker path's 1000-character RESULT line.

## Boundaries & Constraints

**Always:** Durations come only from `OcuDocket.Core.Clock.Ticks()` (AD-3). Every SQL statement is constant text with `?` parameters. A try starts only while the elapsed time is under the budget, and nothing pauses after the last try. `Ready`'s probe stays the way the server is started: the loader's own path, `$system.external.getGateway`, issues the start whenever IRIS's port check allows one. The state is read only on a give-up, never on the success path. The state sentence is at most 350 characters, so that the whole Docker RESULT text (cut at 1000 in `docker/after-start.cos`) still ends with `Installer`'s RemainsMessage. Budget, pause and their basis are parameters, with the basis written beside them by Story 3.5's rule.

**Never:** No change to `%Java Server`'s configuration (port, timeouts, JavaHome, LogFile, JVM arguments) on an install (AD-8). No call to an `[Internal]` IRIS method from product code (for example `%Net.Remote.Utility.CheckLocalPortFree`): the port check is our own server-mode `Open` of a `|TCP|` device. No `$ZF` callout in product code. No launch of the JVM outside IRIS's own start path. No retry of the load itself, and no change to `Named`, `Dataset.cls` (held) or the row check. No edit of a held file. Nothing on the dev slot: tests that stop the server or hold its port run on throwaway stacks only. Nothing outside the fast %Java Server failure (DW-781): anything else becomes a DW entry.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Server stopped, port free | plan `all` | the first try starts it (about 1 s). Output: `STEP language-server answered after 1 s (try 1, budget 150 s)` | none |
| Port held, then let go within the budget | another socket holds the port for 40 s | tries every 15 s (each 5 s, then the 10 s pause). The first try after the hold ends starts the server. Output: `STEP language-server answered after <s> s (try <n>, budget 150 s)` with n > 1, and the install goes on | none |
| Port held past the budget | the port stays held | the last try starts before 150 s and the stop comes at about 140 to 155 s. The message is NotStartedMessage, with the state "...its Java process was not running, its port 53274 on 127.0.0.1 was in use by another socket, and its activity log had no record since the first try." | named failure. On a first install, RemainsMessage follows |
| Server cannot start | JavaHome set to a folder that does not exist, port free | each try is a start with IRIS's 60 s confirmation wait. Tries start at about 0, 70 and 140 s, and the stop comes at about 200 s. The state: Java not running, port free, and the newest activity-log records (at most 2) | named failure |
| Nothing to load | plan `none` or `refuse:...` | no probe, no line, no state | none |
| No `/proc` | an instance whose OS has no `/proc` (IPM path on another OS) | the state says the Java process "could not be read" | none |

</intent-contract>

## Code Map

- `src/OcuDocket/Ops/LanguageServer.cls` -- the class to change:
  - L14-22: `Tries`, the count that becomes the budget.
  - L24-26: `Pause`, 10 s, kept.
  - L29: `StepLine`.
  - L34: `NotStartedMessage`.
  - L49-71: `Ready`'s loop. Its signature parameter `tries` becomes `budget`.
  - L75-88: `Probe`, unchanged.
  - L91-97: `LastId`, the shape for one more MAX query.
  - `Named` is unchanged.
- `src/OcuDocket/Ops/Installer.cls` L102-105 -- calls `Ready(plan, .mark, .line)` and writes `line`. It is unchanged (the signature's 4th argument is optional), and `InstallerTest`'s text pins (L74-75, L112-117) stay green.
- `src/OcuDocket/Ops/AfterInstall.cls` `Cause(sc)` -- reused for `{cause}`, as today.
- `src/OcuDocket/Test/Ops/LanguageServerTest.cls` -- the tests to extend:
  - L76-93 `StopServer` (the client-side port poll).
  - L131, L148, L163: StepLine regexes.
  - L187-198 `TestReadyPausesOnlyBetweenTries`: source pins on the old loop text.
  - L207-234 T3: `Ready(..., 2)` with bounds of at least 65 s and under 137 s.
- `src/OcuDocket/Test/Flow/WeatherStandIn.cls` L119-140 `Start` -- the pattern to follow for the port holder: an XData script written to a scratch folder and run with `$ZF(-100, "/ASYNC", irispython, ...)`, with a stop file.
- `ci/install-tier/default.sh` L94 and `ci/install-tier/ipm.sh` L198 -- the awk regex `^STEP language-server answered after [0-9]+ s \(try [1-3] of 3\)$`, which must follow the new StepLine.
- The limit: `ci/install-tier/default.sh` L100 (the README install over 300 s fails) and the `install.sh` header L14-15 ("the package load 300 s (the install tier's limit)" inside its 3060 s ceiling).
- IRIS reference, read-only (cite by name, never paste):
  - `%External.JavaGateway.getGateway` calls `%Net.Remote.Gateway.%Connect` with the server's `ConnectionTimeout` (5 s).
  - `%Connect` calls `%Net.Remote.Service.SpawnGateway` (start, then a 60 s confirmation `%Ping`) only when `%Net.Remote.Utility.CheckLocalPortFree` can open a server socket on the server's port. Otherwise it only connects, and a failure after the timeout is "Connection cannot be established".
  - `%Net.Remote.Service.StartGatewayObject` (behind `startServer`) makes the same port check. On a held port it pings for 10 s and launches nothing.
  - `%Net.Remote.Service.Log` writes each start step to the table `%Net_Remote.ActivityLog` (DateTime, RecordType, GatewayName, Text), which can be read from SC.
  - The JVM is `java ... com.intersystems.gateway.JavaGateway <port> ...`, launched by `RunStartCmd`.
- Evidence (scratchpad, not committed): `e33-13-red-ready.log` and `e33-13-ipm-red.out` (the reds), `e33-13-red-start.log`, `e33-13-timewait-until.log`, `e33-13-cold06.log`, `e33-13-warm06.log`, `e33-13-churn.txt`. The hosted run-3 job logs are `e33-13-run3-job-*.log` and `e33-run3-install-probes.log` (L1049).

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Ops/LanguageServer.cls`:
  - Replace `Tries` with `Parameter Budget = 150`, the seconds in which a try may start. Its doc comment carries the basis from Design Notes.
  - Keep `Pause = 10`. Rewrite its comment: in the held-port case it spaces the 5 s tries 15 s apart.
  - `StepLine = "STEP language-server answered after {seconds} s (try {try}, budget {budget} s)"`.
  - `NotStartedMessage` keeps its text up to `{cause}.` and ends with ` {state}`.
  - `Ready(plan, Output mark, Output line, budget As %Integer = {..#Budget})`:
    - Before the first try, read the highest ID of `%Net_Remote.ActivityLog` (`since`).
    - Loop: probe. On an answer, stop. Otherwise, if the elapsed `Ticks()` plus `Pause` is under `budget`, `Hang ..#Pause` and probe again. If not, stop trying.
    - Count the tries for `{try}`/`{tries}`.
    - On a give-up, fill `{state}` with `State(since)`.
  - Add `ClassMethod State(since As %Integer) As %String [ Private ]`, which returns one sentence: "When it gave up, its Java process {was running|was not running|could not be read}, its port {port} on {address} {was in use by another socket|was free}, and its activity log {had no record since the first try|showed, newest last: <r>; <r>}."
    - Java: scan `/proc/<digits>/cmdline` for `com.intersystems.gateway.JavaGateway` followed by the port. "could not be read" when `/proc/` does not exist.
    - Port: a server-mode `Open` of a free `|TCP|` device on the server's `Port` with `/BINDTO=` its `BindToIPAddress` and timeout 0, then `Close`. In use when the `Open` fails.
    - Log: `SELECT TOP 2 DateTime, Text FROM %Net_Remote.ActivityLog WHERE GatewayName = ? AND ID > ? ORDER BY ID DESC`, shown oldest first as `<hh:mm:ss> <text>`, each text cut to 80 characters with "...".
    - The whole sentence is cut to 350 characters, ending "...".
    - Every read is in a Try. A read that fails reads as "could not be read".
  - The class doc comment is updated (budget, state).
- `src/OcuDocket/Test/Ops/LanguageServerTest.cls`:
  - Add an XData holder script and `HoldPort(seconds)`/`ReleasePort()`, following `WeatherStandIn.Start`. The script binds a socket to the server's address and port without listening, writes `held` to its folder, and exits at the folder's `stop` file or after `seconds`. Cleanup (`OnAfterOneTest`) releases it and waits until the port is free before `Restore`.
  - New **T5** `TestReadyWaitsOutAHeldPort`: stop the server, hold the port 40 s, then `Ready("all", .mark, .line)`. It is OK, the line matches the new StepLine with try > 1 and seconds ≥ 35, and the server runs. This is the pin of the fix: the old 3 tries give up at 35 s.
  - New **T6** `TestReadyGivesUpWithTheStateWhenThePortStaysHeld`: hold 120 s, then `Ready("all", .mark, .line, 30)`. It is an error whose text equals the literal NotStartedMessage with 2 tries and the measured seconds (±1), the last answer "Remote Gateway Error: Connection cannot be established", and the literal state "When it gave up, its Java process was not running, its port <port> on <address> was in use by another socket, and its activity log had no record since the first try." It took under 30 + 6 s. `mark` and `line` are empty.
  - T3: call with budget 75 (2 tries) and keep its bounds. Assert the state's head "When it gave up, its Java process was not running, its port <port> on <address> was free, and its activity log showed, newest last: ". The whole status text is at most 650 characters, so with the 40-character prefix and RemainsMessage it fits the 1000-character RESULT line.
  - `TestReadyPausesOnlyBetweenTries`: re-pin the new loop's text: the probe, the end at the first answer, the pause guarded by the budget test, one `Hang`.
  - The three StepLine regexes become `^STEP language-server answered after [0-9]+ s \(try 1, budget 150 s\)$`.
  - Update the class header (the holder is a process it starts and stops).
- `ci/install-tier/default.sh` L94 and `ci/install-tier/ipm.sh` L198 -- the regex becomes `^STEP language-server answered after [0-9]+ s \(try [0-9]+, budget [0-9]+ s\)$`. Update the header sentences that describe the line (default.sh L9, ipm.sh L9) if they quote it.

**Acceptance Criteria:**
- Given a bare stack of the unchanged tree with the server's port held by a bound socket, when the README IPM blocks run, then they show `Activate FAILURE` and "did not answer after 3 tries in 35 s. Its last answer was: Remote Gateway Error: Connection cannot be established." (the red, recorded below). Given the fixed tree and a hold of 90 s started just before the package block, when the blocks run, then they show the STEP line with try > 1, then 17 CHECK lines and `Activate SUCCESS` (the consumer `Installer.Install` on the IPM path).
- Given `ci/stack.sh up` of the fixed tree, when it ends with `attempt=1`, then `/durable/ocudocket/log` holds `STEP language-server answered after <s> s (try 1, budget 150 s)` before the first CHECK line, and the install tier's `default.sh` row reads it (Docker path).
- Given a bare stack with `JavaHome` set to `/nonexistent-ocudocket-java` and the server stopped, when the README blocks run on the fixed tree, then the stop message holds "did not answer after 3 tries in <s> s" with s between 180 and 240, the state "its Java process was not running, its port 53274 on 127.0.0.1 was free, and its activity log showed, newest last:", and no CHECK line. The forced-down case is still a named stop under the budget.
- Given each test added or changed, when it runs alone on a fresh stack and LanguageServerTest, InstallerTest and DatasetZeroRowsTest run in reverse order, then all pass. Each named mutation goes red, and the tree is byte-identical after.

### Review Findings

Code review 1 (2026-12-15, `f428c37e..67f0db61`, QA added no test). Four layers (blind, edge-case, verification-gap, acceptance). 37 raw findings, grouped into 13 entries: 0 high, 5 medium, 8 low. 11 more were rejected (listed at the end). Each entry gives its severity, fix-risk, footprint and disposition.

- [x] [Review][Patch] (medium, fix-risk low, in-story) `TestJavaRunningSeesTheServersJvm`: the first JVM check runs right after `StopServer`, which waits only for the port. The JVM can still be in `/proc` then, and the second check already polls for that reason. Both checks now use one poll, `JavaAfterStop`. [src/OcuDocket/Test/Ops/LanguageServerTest.cls:245]
- [x] [Review][Patch] (medium, fix-risk low, in-story) T3's 650-character bound does not pin the RESULT-line claim. RemainsMessage is 324 to 394 characters, depending on how many Ocu custom objects the steps that are on declare (1 to 5): 324 on a step-0 stack, 380 on run 49472103351, 394 with all 5. So 39 + 650 + 1 + 324 is already 1014. T3 now builds the Docker RESULT text (after-start.cos's prefix, the text, a space and `Installer.Remains()` for the instance it runs on) and asserts it is at most 1000. It came to 872 on the step-0 stack; with all 5 objects it would be 942. [src/OcuDocket/Test/Ops/LanguageServerTest.cls:434]
- [x] [Review][Patch] (medium, fix-risk low, in-story) `Budget`'s basis comment overstated its factors. The 67.3 s was probed about every 6 s, but Ready's tries are 15 s apart, so a 61.31 s clear is answered by about 77.4 s, or 100.5 s with the slowest start: factors 1.94 and 1.49, not 1.75. The comment also gave 200.75 s as the worst case (the bound is the budget plus one try, about 210 s), said a try "fails at once" after 5 s, did not state the 300 s relation, and dropped the 18 s try. The comment is corrected; 150 is unchanged. [src/OcuDocket/Ops/LanguageServer.cls:16-33]
- [x] [Review][Patch] (low, fix-risk low, in-story) T6's budget 30 sits on the boundary between 2 and 3 tries: two 5 s tries and the pause make exactly 20 + 10 = 30. Budget 25 gives the same 2 tries with about 10 s and 5 s of margin. Its time bound becomes 25 + 6 s. [src/OcuDocket/Test/Ops/LanguageServerTest.cls:380]
- [x] [Review][Patch] (low, fix-risk low, in-story) `Records`: `%ExecDirect` returns a negative `%SQLCODE` instead of throwing, so a log that cannot be read showed as "had no record since the first try". It now shows as "could not be read", as the method's contract says. `LastLogId` already reads 0 then. [src/OcuDocket/Ops/LanguageServer.cls:221]
- [x] [Review][Patch] (low, fix-risk low, in-story) The STEP language-server line (seconds, try) never reached a hosted job log on the Docker path, so a hold that was ridden out left no trace, and DW-791's reopen probe could not be seen. `default.sh`'s pass message now carries the line. [ci/install-tier/default.sh:94]
- [x] [Review][Patch] (low, fix-risk low, in-story) T3 checked the records only by length. Each record must now match `<hh:mm:ss> <text of 1 to 80 characters>`. [src/OcuDocket/Test/Ops/LanguageServerTest.cls:439]
- [x] [Review][Patch] (low, fix-risk low, in-story) The class header said the cleanup waits until the port is free. `ReleasePort` also ends when the server runs, and it keeps the holder's folder when the port stays held. The header now says so. [src/OcuDocket/Test/Ops/LanguageServerTest.cls:11-12]
- [x] [Review][Patch] (low, Rule 19 tracking) AC4's evidence named "8 of 8". The class has 10 test methods. Verification now records this review's fresh-stack class run and its total. [spec `## Verification`]
- [x] [Review][Defer] (low, fix-risk med, spec-bound) A Ready success near the end of the budget can push a hosted Docker install over 300 s: about 174 s in Ready plus the 163 s hosted install. The measured hold gives about 240 s. — DW-791 `wontfix-accepted`, reopen_if: a STEP language-server line over 100 s on any run.
- [x] [Review][Defer] (medium unverified, fix-risk med, out-of-footprint) The uncapped `{cause}`, and the thin margin of the RESULT line. With 4 objects (380 characters), RemainsMessage stays whole only for a last answer of up to about 65 characters at the state's 350 cap, or about 125 at the measured 290-character state. With all 5 objects (394) and the state at its cap, even the measured 54-character answer gives 1003. Every state measured (at most about 332 characters) still fits, at 985. The state sentence itself stays whole for a last answer of up to about 445 characters. — DW-792 `escalated owner=burndown`; settle with a give-up whose last answer is over 65 characters, or a decision on a 340 cap or on after-start.cos's cut. This replaces the "about 200" threshold in frontmatter deferred[0]. EC3 (edge-case), AA5 (acceptance).
- [x] [Review][Defer] (medium, spec-bound) The state says the port was "in use by another socket", but not the holder's TCP state (TIME_WAIT, established, listening) or its peer. So DW-781's residual, what held the hosted port, cannot be named from the next occurrence. Reading `/proc/net/tcp` would name it. — occurrence appended to DW-781 (owner 30-3).
- [x] [Review][Defer] (low) State's 350-character cut cannot be seen red with the real log. — DW-793 `wontfix-accepted` (frontmatter deferred[1]). T3's composed RESULT assert is the pin that matters.

Rejected:
- `low` BH8: no upper time bound in T5. A bound that stays safe on a hosted runner (hold drift, a start of up to 24 s) cannot tell a 1 s longer pause apart. The pause value is pinned by T3's `#Pause` assert and the single `Hang` by the source pin.
- `low` EC2: a newest record over 80 characters makes the sentence end "....". The newest records measured are short ("An error occurred while trying to start the Gateway Server", "Gateway Server stopped"), and the fix adds a branch.
- `low` EC4: an empty BindToIPAddress. The state then says "could not be read", which is true. The shipped server binds 127.0.0.1, and AD-8 keeps it.
- `low` EC5: the `|TCP|<port+1>` device name could already be open in the caller. Not shown reachable: the probe's gateway is disconnected before State runs.
- `low` EC6: "after 1 tries". Not reachable at 150 s: one try would have to last over 140 s.
- `low` EC8: T3 with budget 75 gives 1 try when the first try lasts over 65 s, and 3 when two tries end early. A larger budget gains only about 1.75 s before the 137 s "no pause after the last try" pin. The measured tries are at most 60.25 s, and hosted run-3's T3 took 130.0 s.
- `low` EC9: ReleasePort could wait about 1000 s while the port stays held. That wait is bounded by the holder's own lifetime (at most 120 s), after which the port is free.
- `low` EC10: ReleasePort throwing would skip Restore. No call in it was shown to throw: `IsGatewayRunning` returns a status, and a timed `Open` does not throw.
- `low` EC11: HoldPort ignores the returns of CreateDirectoryChain and `%Save`. This only adds noise after a first failure.
- `low` AA8 (public wording, spec-fixed; for the lead's veto-window call): "When it gave up" reads as the server giving up. "When the install gave up" or "At the stop" would read better. "its Java process was running ... in use by another socket" contradicts itself when the JVM holds the port. The 80-character cut drops the folder from "Java executable not found in the given ...". US spelling is clean.
- `low` AA9 and Rule 2: the spec contradicts itself (Tasks and the first "Decided in-stage" note say the holder "binds without listening"; it listens with a filled backlog; Design Notes says 9 tests; there are 10). The fix would edit the spec under review, so the lead corrects it. The test helpers `PortIsFree` and `LogId` are near-copies of the private `PortFree` and `LastLogId`. They are kept as independent test oracles rather than adding public product surface.

## Spec Change Log

- 2026-12-15 (lead, after the code review): where Tasks and Decided in-stage say the test's port holder "binds without listening", read: it binds with SO_REUSEADDR, listens with backlog 0 and fills the backlog with connections it never accepts (implement's Design Notes); where Design Notes count 9 tests in LanguageServerTest, read 10.

## Review Triage Log

### 2026-12-15 - Review pass
- verdicts: 36 findings reported (blind 7, edge-case 13, verification-gap 9, intent-alignment 7), grouped into 21 rows by root cause - high 0, medium 2, low 9, false 9, maybe-false 1
- findings:
  - `[maybe-false]` `[defer]` BH1 and EC6 and EC13: the `{cause}` text is not capped, so a long last answer could push the state or RemainsMessage past the RESULT line's 1000 characters - every measured cause is under 60 characters; no long one was shown reachable; settled by a cause longer than about 200 characters on a real failure (deferred, medium unverified).
  - `[low]` `[defer]` BH2, EC7, VG2: the 350-character cut ends the sentence with "..." and cannot fail with the real log (records are cut to 80) - the spec fixes the cut; the per-record asserts in T3 pin the bound; deferred.
  - `[false]` `[reject]` BH3: the budget does not bound the whole step (200 s worst case) - the spec states it (AC3: 180 to 240 s) with its arithmetic under 300 s.
  - `[low]` `[reject]` BH4, EC8: T3 with budget 75 could see 3 tries after two early-ending tries - needs two tries under 32 s each in a row (one in about 25 seen); the spec fixes budget 75 and 2 tries.
  - `[medium]` `[patch]` BH5, VG4, EC9: `ReleasePort` finished silently with the port held and left the holder's folder - patched: it asserts when the port is neither free nor taken by the running server, and deletes the folder. The first version of the assert failed in T5 (the server takes the port once the holder lets go), which also showed the 20 s wait of every T5 run; the final version stops at either.
  - `[medium]` `[patch]` BH6 (untested Java branch), VG1, EC1, EC2: no test saw a running JVM, so the /proc scan was never shown to find one - patched: `JavaRunning` is public and `TestJavaRunningSeesTheServersJvm` asserts 0 stopped, 1 running, 0 stopped again; mutation seen red. The scan finds the JVM, so EC1's trailing-slash and EC2's read-limit worries do not occur on the measured command line.
  - `[low]` `[reject]` EC2 (command line over 32000 characters): no JVM command line of this size is shown reachable (wontfix-theoretical).
  - `[false]` `[reject]` BH6 (a "; " inside a record text breaks the record count): the texts of the log are cut by the product, and T3 only reads them on a real failure; cosmetic.
  - `[low]` `[reject]` BH7: the state says "in use by another socket" even when the server's own JVM holds the port - the wording is fixed by the spec, and the Java part of the same sentence says the JVM runs.
  - `[low]` `[reject]` BH7 (no record type or date): the spec fixes "<hh:mm:ss> <text>".
  - `[false]` `[reject]` EC3: an empty BindToIPAddress - the shipped server binds 127.0.0.1, AD-8 forbids changing it, and the state then says "could not be read" and "?".
  - `[low]` `[reject]` EC4 and EC5: a failed query that returns instead of throwing reads as "no record" - not shown reachable for a constant query on an existing table; the fix adds guards.
  - `[low]` `[reject]` EC10 and EC11: the holder exits early or HoldPort fails and the test goes on - test-only noise after a first failure.
  - `[low]` `[reject]` EC12: the holder is not a plain bound socket - recorded under Design Notes (Decided in-stage); a plain socket cannot bind after a stop.
  - `[false]` `[reject]` VG3: T6's bound pin depends on rows it did not create - T6 stops the server itself, which writes them; the observed red shows them. Patched anyway with an assert that the log holds a record before the hold.
  - `[low]` `[reject]` VG5: the install-tier rows have no committed test - the install tier is their test; the ipm.sh mutation is now recorded.
  - `[false]` `[reject]` VG other: `TestReadyPausesOnlyBetweenTries` pins source text - redundant to T3 and T6, kept as the spec requires.
  - `[false]` `[reject]` VG other: no test for a missing /proc or an unreadable log - the matrix row is the "could not be read" text, which needs an OS without /proc (reject, not reachable on the stack).
  - `[false]` `[reject]` VG other: "after 1 tries" for a budget below the pause - cosmetic, and not reachable at 150.
  - `[false]` `[reject]` IA 1 to 7 (descriptive, seven rows): readings A and D implemented as intended; the hold is synthetic by design (the spec says what was and was not measured on a hosted runner); the 1000-character argument rests on the 350 bound and the measured texts; reading B (a hard cap) is the spec's choice; `State`'s `PortFree` opens and closes a socket at the moment the install stops, which does no harm.

## Design Notes

**Governing ADs:**
- AD-3: the budget is measured with `Clock.Ticks()`, and `ci/clock.py check` holds.
- AD-8: `%Java Server`'s shipped settings are not changed. The cause cannot be removed by moving its port, so it is waited out.
- AD-12: the step's place in the install is unchanged.
- AD-17: one installer, both paths. `Installer.Install` is unchanged, and the fix is in `Ready`.
- AD-22: the tests are tier 2, on throwaway stacks.

No AC contradicts an AD.

**Footprint:** `src/OcuDocket/Ops/LanguageServer.cls` is product code outside Epic 33's footprint. The cause, a fixed try count, is in it (evidence below), so it is a footprint extension. `ci/install-tier/default.sh` and `ipm.sh` are in `ci/**` and are not held. **Needs held-file grant: none.** `Installer.cls`, `Dataset.cls`, `docker/after-start.*`, `install.sh` and `ci/install-tier.sh` need no edit.

**Rule 2:** `State` extends `Ready`/`LastId`'s shape (a constant MAX/TOP query). The holder follows `WeatherStandIn.Start` (XData script, `$ZF(-100,"/ASYNC")` irispython, stop file). It is a copy of about 10 lines, because the stand-in is an HTTP server with modes and the holder only binds one socket. **Consumed-by:** `Installer.Install` (this story, both paths). **Consumes:** `$system.external` (`getGateway`, `getServer`, `stopServer`, `modifyServer`, `isServerRunning`), `%Net_Remote.ActivityLog`, `/proc`. The Integration ACs are the first three ACs: real installs on a real instance. **Rule 17:** `LEDGER slice` for this key is empty. DW-781 (owner `30-3-...`) is this story's cause, and the ruling puts it here. Its residual is what held the hosted port, which the new state names on the next occurrence. The lead appends the trailer.

**Cause (condition 1): does a try start the server, or only probe it?** Each try runs `Probe`, that is `$system.external.getGateway("%Java Server")`, which runs `%External.JavaGateway.getGateway` and then `%Net.Remote.Gateway.%Connect`.
- `%Connect` issues the start (`SpawnGateway`) only when `%Net.Remote.Utility.CheckLocalPortFree` can bind a server socket on 127.0.0.1:53274. In that case each try does re-issue the start, and a start that cannot succeed takes IRIS's 60 s confirmation wait (33.12).
- When anything else holds the port, there is no start. The try only connects, for `ConnectionTimeout` = 5 s, and fails with "Remote Gateway Error: Connection cannot be established".

Measured on the unchanged head 288c2e90 (local Docker VM, 16 CPUs):
- With the port held, `Ready` gave up in 35.05 s with exactly the hosted text. `%Net_Remote.ActivityLog` got no record and no Java process ran, so the server was never asked to start.
- An explicit `$system.external.startServer` on the held port took 60.22 s and failed the same way. It logged "Starting Java Gateway Server '%Java Server'" and, 10 s later, "An error occurred while trying to start the Gateway Server", and launched no JVM. `StartGatewayObject` makes the same port check.
- So an earlier or extra start cannot help while the port is held. The fix is to wait out the hold: the budget below.

The "start issued once before IRIS is ready" theory does not apply. `Ready` runs inside `Installer.Install` after the declarations, on a running IRIS: on Docker in after-start, and the capture restart comes after the install. Hosted run-3 has the same signature: 3 tries of about 5 s plus 2 pauses of 10 s, which is 35 s, and the same text.

**What held the hosted port (inference, not measured on the runner).** Port 53274 lies inside the container's ephemeral port range, 32768-60999 (`/proc/sys/net/ipv4/ip_local_port_range`). Measured locally:
- An ordinary loopback connection whose local port is 53274 makes the port "in use" to IRIS while it is open, and for 60 s after the client closes it (TIME_WAIT). The port was free 61.31 s after the close.
- In a run of probes after such a close (`e33-13-timewait-until.log`), tries 1 to 11 each failed in 5.01-5.03 s, and try 12 started the server and answered 67.3 s after the probing began.
- During an IPM package load, about 10 loopback ephemeral ports were in use at once (13 distinct ports in 53 samples, one per second).

A collision is therefore rare but possible, and it clears within about 60 s when it is a TIME_WAIT. An established connection lasts as long as the connection does. The new state line names the case on the next occurrence.

**The server's own log on a fast failure.** `%Java Server`'s `LogFile` is empty as shipped, so the JVM writes no log of its own, and setting one is a configuration change (AD-8). Its log is IRIS's External Language Server activity log, `%Net_Remote.ActivityLog`, which the Management Portal shows. It is readable from SC, and its rows reset with the capture restore.
- On the forced fast failure it holds no record at all for the 35 s of tries, because no start was issued. `messages.log` has nothing either: its only gateway line is `Gateway "%Java Server" is stopped.` at boot.
- On an explicit start against the held port it holds "Starting Java Gateway Server '%Java Server'", then "An error occurred while trying to start the Gateway Server".
- On a normal start it holds "Starting ..." and "Executing O.S. command: java -Xrs ... com.intersystems.gateway.JavaGateway 53274 ...".

**The reds (verbatim).** `Ready` on the unchanged code, port held by a bound socket (`e33-13-red-ready.log`):
```
RES free_before=0
RES ready_s=35.05 ok=0 line=
RES text ERROR #5001: OcuDocket was not installed: the External Language Server %Java Server, which the dataset load needs, did not answer after 3 tries in 35 s. Its last answer was: Remote Gateway Error: Connection cannot be established.
RES actlog_end
```
The README IPM blocks on a bare stack with the port held (`e33-13-ipm-red.out`, 57 s):
```
[ocudocket]	Activate FAILURE
ERROR! OcuDocket was not installed: the External Language Server %Java Server, which the dataset load needs, did not answer after 3 tries in 35 s. Its last answer was: Remote Gateway Error: Connection cannot be established. The install stopped after it began writing to the product, so the service account ocudocket_service and the custom object OcuSetting with its records may remain. ...
```

**Budget and basis (Story 3.5's rule).** Measured on the local Docker VM (16 CPUs), head 288c2e90. A start is timed from the probe until the server answers:

| Condition | Runs | Median | Max |
| --- | --- | --- | --- |
| Cold (first start after a container restart), 0.6 CPU | 3 | 1.046 s | 1.047 s |
| Warm, 0.6 CPU | 5 | 1.047 s | 1.053 s |
| 0.6 CPU, about 20 busy loops (33.12) | 3 | 14.70 s | 24.21 s |
| Port held by a closed loopback socket (TIME_WAIT) until the server answers | 1 | 67.3 s | 67.3 s (port free at 61.31 s in a second run) |

Hosted run-3:
- The IPM job's 4 probes answered in 0-1 s on try 1.
- The failing `--offline` install made 3 tries in 35 s, each about 5 s.
- `ipm_clean_seconds=56`, and the default install's `install_seconds` were at most 163.

The budget:
- Factor 2 over the measured clear-and-answer, 67.3 s, gives 134.6 s. Rounded up to the next 30 s, that is **150 s**.
- It also covers a TIME_WAIT clear followed by the slowest measured start (61.31 + 24.21 = 85.5 s) with a factor of 1.75.
- About 200 s is not supported: no measured case needs more than 85.5 s.
- `Pause` stays 10 s, a chosen value. In the held-port case it spaces the tries 15 s apart, so an answer comes at most about 15 s after the hold ends.

Under the install tier's 300 s limit (`ci/install-tier/default.sh` L100; `install.sh` L14-15):
- The measured hold adds about 67 s to a passing install: 163 + 67 = 230 s on the hosted Docker path, and 56 + 67 = 123 s for the IPM package load.
- The worst give-up is the budget plus one 60.25 s start try, about 210 s. That is under 300 s with the hosted IPM load before the step.
- A success right at the budget's edge (150 s plus a 24 s start) on the Docker path would pass 300 s (163 + 175). That needs a hold of more than 135 s, which nothing measured shows (inference).

**Give-up state (condition 4).** The state is in the stop message itself, so both paths show it where they show the stop: the IPM terminal's `ERROR!` line, and the Docker RESULT line, which `install.sh` and `ci/stack.sh`'s attempt evidence print. Its parts:
- the Java process: a `/proc` scan, so no callout;
- the port: our own bind test;
- the activity log's newest 2 records since the first try;
- the last answer, which is already in the message.

It is bounded at 350 characters. The prefix "the package did not load: ERROR #5001: " is about 40 characters, the head with the last answer about 245, and RemainsMessage about 320, so the total is about 957, within the RESULT line's cut at 1000.

**Decided in-stage:**
- The probe stays the start, and no explicit `startServer` is added. On a free port the probe is IRIS's own start, the loader's path. On a held port no start can launch the JVM (measured above). An explicit start would make each held-port try 60 s instead of 5 s.
- The port state was added to the state. It is the measured cause signal, and the AC's "whether the Java process runs" alone cannot tell a held port from a dead start.
- StepLine becomes "(try {try}, budget {budget} s)". "of 3" has no meaning with a budget. The two install-tier rows and three test regexes follow it, and no other file pins the text (searched `ci`, `src`, `docs`, `python`).
- The 350-character bound and the 2 records come from the 1000-character cut in `docker/after-start.cos`.
- The new and changed texts (`StepLine`, the state sentence) are public install output. The lead classifies them under the veto window for public text.
- The test's holder binds without listening, which is deterministic. It stands for the measured loopback case: IRIS sees both as "in use", and both give 5 s tries with the same text.
- (implement) The holder binds with SO_REUSEADDR and listens with backlog 0, then fills the backlog with three connections it never accepts. A plain bound socket without SO_REUSEADDR cannot bind after `StopServer`: the stopped server leaves a TIME_WAIT on its own port for up to 60 s. With SO_REUSEADDR and no listen, IRIS's own open succeeds, so the port is not held. The filled backlog makes IRIS read the port as in use, and a try fails after 5 s with the same text.
- (review) `JavaRunning` lost `[ Private ]` so that `TestJavaRunningSeesTheServersJvm` pins the /proc scan against a running JVM; the class has 9 tests, not 8. `ReleasePort` asserts when the holder does not let go and deletes the holder's folder; the server running counts as the port taken.

**Proposed DW entries (no new scope):**
- (a) A success at the budget's edge could push a hosted Docker install over default.sh's 300 s limit. It needs a hold of more than 135 s, which is not measured. reopen_if: a STEP language-server line with more than 100 s on any run.
- (b) Tier 2 gets about 75 s longer (T5 about 50 s, T6 about 25 s). DW-786's arithmetic was 67 of 72 min for the larger part, so this gives about 68.3. `ci.yml` is held by Epic 21, and the lead re-checks it.

## Verification

Throwaway environment:
- Set `SCR=<tmp>/claude-501/s/808540221120/scratchpad; export TMPDIR=$SCR OCD_STACK_ROOT=$SCR`.
- First check that `docker compose ls -a | grep -E 'ocd-epic-33|ocd-it'` shows nothing, and keep one stack at a time. If the cap refuses, prefix `OCD_STACK_CAP=8`.
- Never the dev slot: the tests stop `%Java Server`, change its JavaHome and hold its port.
- A class runs through `bash ci/stack.sh session --name <s> SC` with `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Set ^UnitTestRoot = "/tmp/ocd-unit"` and `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")`.
- The README IPM blocks are `$SCR/e33-12-els-ipm-manager.cos` (%SYS) and `$SCR/e33-12-els-ipm-package.cos` (SC). The forced-down state is `$SCR/e33-12-els-break.cos` with the path `/nonexistent-ocudocket-java`.
- The port holder for the install-level checks is `/tmp/e33hold.py` in the container (bind 127.0.0.1:53274, `bound <seconds>`; the text is in this spec's evidence run), started with `docker exec -d`.
- A run longer than 180 s writes to `$SCR/e33-13-*.log` and is waited on, never started twice.

**Commands:**
- `python3 -I ci/clock.py check && python3 -I ci/layers.py check` (loop) -- every rule PASS.
- `bash -n ci/install-tier/default.sh && bash -n ci/install-tier/ipm.sh` (loop) -- rc 0.
- `bash ci/tests/install-tier-cli.test.sh > $SCR/e33-13-itcli.log 2>&1; echo rc=$?` (loop) -- rc 0.
- `grep -rn 'of 3)' ci src/OcuDocket/Ops src/OcuDocket/Test/Ops` (loop) -- no StepLine pin left.
- `bash ci/stack.sh up --name e33-13a > $SCR/e33-13-up-a.log 2>&1; echo rc=$?` (loop) -- rc 0, `attempt=1`. Then `docker exec <container> grep -nE '^(STEP language-server|CHECK )' /durable/ocudocket/log | head -2` shows the new STEP line first (AC2).
- `LanguageServerTest` alone on `e33-13a` (loop) -- every test passes (10 of 10). Record T3's, T5's and T6's seconds.
- `InstallerTest` alone on `e33-13a` (loop) -- all pass.
- `DatasetZeroRowsTest`, `InstallerTest`, `LanguageServerTest`, in that order, one per call, on `e33-13a` (once) -- all pass. Then `docker update --cpus 0.6 <container>` and `LanguageServerTest` again (once) -- all pass. Then `bash ci/stack.sh down --name e33-13a`.
- IPM path, held then let go (once), AC1 green:
  1. `up --bare --name e33-13h`, then the manager blocks.
  2. Write `/tmp/e33hold.py` and run `docker exec -d <c> python3 /tmp/e33hold.py bound 90`.
  3. Run the package block `> $SCR/e33-13-ipm-held.log`. Expect `Activate SUCCESS`, a STEP line with try > 1 before the first `CHECK SC_Data.`, and 17 CHECK lines.
  4. `down`.
- IPM path, forced down (once), AC3: `up --bare --name e33-13f`, the manager blocks, the break script, then the package block `> $SCR/e33-13-ipm-forced.log`. Expect `Activate FAILURE`, 180 to 240 s, the state head, no CHECK line, and Carrier 0. Then `down`.
- `bash ci/static-checks.sh > $SCR/e33-13-static.log 2>&1; echo rc=$?` (once) -- rc 0.
- `bash ci/tests/python-unit.test.sh > $SCR/e33-13-pyunit.log 2>&1; echo rc=$?` (once) -- rc 0.
- The lead runs local tier 2 (both parts) and tier 3, then the one `ci-check/epic33-run-4`.

Shared surfaces:
- The STEP language-server line's text, pinned by `ci/install-tier/default.sh` L94, `ci/install-tier/ipm.sh` L198 and `LanguageServerTest`.
- `NotStartedMessage`, pinned by LanguageServerTest T3 and T6.
- `%Java Server`'s state, JavaHome and port: LanguageServerTest changes them and restores them, the holder is released and the port waited free in cleanup, and `DatasetZeroRowsTest` needs the server.
- `%SQL_Diag.Result` (seeded rows, as before). `%Net_Remote.ActivityLog` is read only.
- Tier 2's time (Proposed DW (b)).

Every test added or changed passes on a fresh environment, in either order.

Mutations to demonstrate, each with its pinning test (implement writes the observed red next to each):
- mutation (budget, the fix): `Ready`'s budget test replaced by a 3-try count → T5 red ("answered" fails at about 35 s, as the red above).
  mutation: observed red. The guard replaced by `If attempt '< 3 Quit`: TestReadyWaitsOutAHeldPort fails, Ready gave up with "did not answer after 3 tries in 35 s ... Connection cannot be established", and its line, try, seconds and running-server asserts failed. Reverted, file byte-identical (cmp).
- mutation (no pause after the last try): the `elapsed + Pause < budget` guard replaced by `elapsed < budget` → `TestReadyPausesOnlyBetweenTries` red. T6's time bound also catches it.
  mutation: observed red. The guard without `+ ..#Pause`: TestReadyPausesOnlyBetweenTries fails at the guard assert, and T6 fails at its literal text ("after 3 tries in 35 s", held_port_give_up_seconds=35.0). Reverted, byte-identical.
- mutation (state dropped): `{state}` filled with "" → T6 red at the literal text, and T3 red at the state head.
  mutation: observed red. `{state}` filled with "": T6 fails at "then the last answer and the state of the server", and T3 fails at "then the state of the server". Reverted, byte-identical.
- mutation (port state): the bind test always says "was free" → T6 red.
  mutation: observed red. `Set free = ''$Test, free = 1` in PortFree: T6 fails at the literal state text. Reverted, byte-identical.
- mutation (activity log): the `ID > ?` bound removed → T6 red ("had no record since the first try").
  mutation: observed red. The bound argument `since` replaced by 0 (the same as no bound): T6 fails, the state read "its activity log showed, newest last: ... Shutting down the Gateway Server; ... Gateway Server stopped." instead of "had no record since the first try". Reverted, byte-identical.
- mutation (bound): the 350-character cut removed and the record cut raised to 1000 → T3 red at the 650-character total.
  mutation: observed, with a deviation. With both cuts removed T3's whole text was 548 characters, under 650: the forced-down records are short (about 120 and 50 characters), so the 650 bound is not reached and did not go red. T3 therefore also asserts that the state is at most 350 characters, that it shows at most 2 records and that each record is a time, a space and at most 80 characters. With the same mutation T3 fails at "record 1 is a time, a space and at most 80 characters". Reverted, byte-identical. The 350-character cut alone cannot be seen red with the real log, whose records stay short.
- mutation (step line): StepLine without `{budget}` → T1 red at its regex, and `default.sh`'s row red on a copy of the stack log.
  mutation: observed red. StepLine `(try {try})`: TestReadyStartsAStoppedServer fails at "the line is the step line, try 1: STEP language-server answered after 1 s (try 1)". The awk of `default.sh`'s row on a copy of the stack log reads found=1 for `(try 1, budget 150 s)` and found=0 for `(try 1)`. Reverted, byte-identical.
- mutation (Java part of the state, review pass): `JavaRunning` returns 0 at once → `TestJavaRunningSeesTheServersJvm` red.
  mutation: observed red. `Quit 0` at the head of `JavaRunning`, loaded into the stack from a scratchpad copy: the test fails at "the JVM of the running server is found" and passes the stopped-server asserts. The real class loaded again, the test passes, `git status --short` unchanged.
- mutation (install-tier row of ipm.sh, review pass): the old regex `(try [1-3] of 3)` on a log with `(try 6, budget 150 s)` → the row's awk reads found=0, rc=1; the new regex reads rc=0 (`e33-13-ipm-sample.txt`).

### QA (2026-12-15, fix-forward pass: no forced-down install, tier 2 or tier 3 re-run)

Files created (QA): none. Every AC already has a pinning test whose red the implement pass observed (mutations above); no test was added.
- AC1 (held then let go; the red on the unchanged tree): `TestReadyWaitsOutAHeldPort` (T5), `TestReadyGivesUpWithTheStateWhenThePortStaysHeld` (T6), `TestReadyPausesOnlyBetweenTries`, and the `ipm.sh` row.
- AC2 (STEP line before the first CHECK, Docker path): `TestReadyStartsAStoppedServer`, `TestReadyProbesForEveryPlanThatLoads`, `TestReadyAnswersAtOnceWhenTheServerRuns` (regex with `try 1, budget 150 s`), and the `default.sh` row.
- AC3 (forced down, a named stop with the state): `TestReadyStopsNamedWhenTheServerCannotAnswer` (T3).
- AC4: the mutations above.

mutation (QA, install-tier rows): the regex of `ci/install-tier/default.sh` L94 and `ci/install-tier/ipm.sh` L198 put back to `(try [1-3] of 3)`, run on a log holding `STEP language-server answered after 76 s (try 6, budget 150 s)` before a CHECK line → default.sh's awk reads found=0 (green: 1), ipm.sh's awk exits 1 (green: 0). Both files restored with `git checkout`; `git status --short` shows only the cycle log (not ours); `bash ci/tests/install-tier-cli.test.sh` rc 0 and `bash -n` of both files rc 0 afterward.

### Code review 1 (2026-12-15, the patched tree, fresh stack `e33-13cr`)

- `ci/stack.sh up` attempt=1. The log shows `STEP language-server answered after 1 s (try 1, budget 150 s)` before the first CHECK line (AC2).
- `LanguageServerTest` alone: 10 of 10 pass. T6 20.1 s, T3 129.8 s, T5 answered after 46 s on try 4. T3's composed RESULT text was 872 characters (step-0 stack, 1 custom object).
- Then on the same stack, each alone:
  - T6 with the real class: passed, 20.0 s.
  - `TestJavaRunningSeesTheServersJvm` with the server running before it: passed. This is the case where the first check could race the JVM's exit.
  - `DatasetZeroRowsTest`: passed (the server is back).
  - `InstallerTest`: passed.
- Stack down. `docker compose ls -a | grep -E 'ocd-epic-33|ocd-it'` is empty.
- `ci/clock.py check` and `ci/layers.py check`: PASS. `bash -n` of both install-tier files: rc 0. `install-tier-cli.test.sh`: rc 0.
- F-14: `ci/tests/python-unit.test.sh` rc 0 (1858 tests). `ci/static-checks.sh` rc 0.
- The new grep in `default.sh` reads `STEP language-server answered after 1 s (try 1, budget 150 s)` from the saved stack log `e33-13-stacklog.txt`.
- Mutations: each mutant is a scratchpad copy of the class, loaded into the stack. The working tree was never changed, the real class was loaded again afterward, and `cmp` with the tested copy matches.
  - mutation (record format, review 1): `Set record = text` (the time dropped) → T3 red only at "record 1/2 is a time, a space and 1 to 80 characters".
  - mutation (RESULT fit, review 1): the record cut raised to 1000 and TOP 3, with the 350 cut kept → T3's composed check stayed green at 932 (the 350 cut caps the state), and "ends with one period" and "at most 2 records" went red. With the 350 cut also removed and TOP 4 → T3 red at "the Docker RESULT text with RemainsMessage is at most the 1000 characters the line keeps: 1035".
  - mutation (no pause after the last try, T6 at budget 25, review 1): the guard without `+ ..#Pause` → T6 red: "after 3 tries in 35 s", and "under the budget plus one try, 25 + 6 s: 35.02".
  - The `%SQLCODE` check in `Records` has no pin. It needs an account without SELECT on `%Net_Remote.ActivityLog`, which the tier 2 stack does not have.

## Auto Run Result

Status: done
Blocking condition: none

Implemented (baseline 4591476bf9333eb9c1464be3e00ab21d4d68ff65):
- `src/OcuDocket/Ops/LanguageServer.cls`: `Budget = 150` replaces `Tries`; `Ready(plan, mark, line, budget)` probes while the elapsed `Ticks()` plus the pause is under the budget and pauses only between tries; `StepLine` is `(try {try}, budget {budget} s)`; on a give-up `NotStartedMessage` ends with `State(since)` (Java process by a /proc scan, port by a server-mode `Open`, the newest 2 activity-log records since the first try, at most 350 characters); `JavaRunning` is public.
- `src/OcuDocket/Test/Ops/LanguageServerTest.cls`: port holder (XData script, `HoldPort`, `ReleasePort`), T5 `TestReadyWaitsOutAHeldPort`, T6 `TestReadyGivesUpWithTheStateWhenThePortStaysHeld`, `TestJavaRunningSeesTheServersJvm`, T3 with budget 75 and the state asserts, the loop source pin and the StepLine regexes re-pinned (10 tests).
- `ci/install-tier/default.sh` and `ci/install-tier/ipm.sh`: the STEP language-server regex follows the new line.

Review: 4 layers, 36 findings, 21 rows. Patched 2 medium (a running JVM was never seen by the /proc scan test; `ReleasePort` could leave the port held silently), plus the T6 precondition. Deferred 2 (the uncapped `{cause}` text, medium unverified; the 350-character cut cannot be seen red with the real log, low). The rest are rejected with reasons in the triage log.

Verification (final tree, fresh stack e33-13a): `ci/stack.sh up` attempt=1 and the log line `STEP language-server answered after 1 s (try 1, budget 150 s)` before the first CHECK; DatasetZeroRowsTest, InstallerTest and LanguageServerTest all passed, LanguageServerTest again at 0.6 CPU (T5 answer 46 s on try 4, T6 20.0 s, T3 130.7 s); IPM path with a 90 s hold: `STEP language-server answered after 76 s (try 6, budget 150 s)`, 17 CHECK lines, `Activate SUCCESS`; forced down (JavaHome missing): `Activate FAILURE` after 199 s with the state sentence and no CHECK line; held-port red on the unchanged code (35.06 s, "did not answer after 3 tries in 35 s"); `ci/clock.py`, `ci/layers.py`, `bash -n`, `install-tier-cli.test.sh`, `stack-sh.test.sh`, `ci/static-checks.sh`, `python-unit.test.sh` all rc 0. All stacks are down.

Follow-up review recommended: true. Two medium entries were patched; the unverified risk is the new `ReleasePort` assert that runs in `OnAfterOneTest` (it passed in every run here, and the holder's behavior on a hosted runner is not measured).

Residual risks: a long `{cause}` could push RemainsMessage past the RESULT line's 1000 characters (deferred); the budget basis is local (Proposed DW (a) and (b) above); tier 2 is about 75 s longer.
