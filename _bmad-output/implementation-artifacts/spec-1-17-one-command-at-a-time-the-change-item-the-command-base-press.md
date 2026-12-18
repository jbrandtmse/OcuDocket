---
title: "Story 1.17: One command at a time: the change item, the command base, press records and the install-time commands"
type: 'feature'
created: '2026-12-02'
status: 'done'
baseline_revision: '9aed981a4160da1ef4b39e58519f476b03f0a216'
baseline_commit: '9aed981a4160da1ef4b39e58519f476b03f0a216'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred:
  - summary: >-
      The Docker path's RESULT FAILED line for a failing step after the install (docker/after-start.cos) has no test.
    evidence: |-
      The default run and --changes check only the success lines. WaitListed's stop messages are tested through a session, and the
      after-start line sets ok=0 with the status text; a run with a failed candidate present at install time would show RESULT FAILED
      with the new-volume text. It needs a second stack (ci/stack.sh reload restores the saved copy first, so a session row would not survive it).
    location: >-
      docker/after-start.cos:5
    severity: medium
---

<intent-contract>

## Intent

**Problem:** Nothing in OcuDocket can change state while the instance runs. There is no change item, no command base, no press record, and no installer step after IPM's transaction. `Store.State` (1.12) holds only the change number and the changes-stopped flag. The status call's `startsFreshAt` is always null. `Context` (1.12) cannot be reloaded.

**Approach:**
- Two production items:
  - the change item `OcuDocket Changes`, one job, which runs each `OcuDocket.Flow.Command` subclass's own `Run` in queue order;
  - an adapterless gate, `OcuDocket Gate`, through which code outside the production sends.
- One press helper writes a press record first, and the change item writes the outcome on it.
- `State` adds the counting press times and the action-applied flag, and the status call works `startsFreshAt` from them.
- `Installer.AfterInstall()` runs after IPM's transaction has ended (from after-start on Docker, from a background job on IPM). It starts the item, sends the commands marked install-time, and waits for every head object's candidates to be listed.
- A new install-tier mode, `--changes`, proves this over HTTP. The addendum records the measurements as E-115 to E-117.

## Boundaries & Constraints

**Always:**
- **Command base (AD-10, AD-2).** `OcuDocket.Flow.Command` is abstract, extends `Ens.Request` and has `Parameter RESPONSECLASSNAME = "OcuDocket.Flow.Outcome"`. It also has:
  - `Parameter Step`;
  - `Parameter InstallOrder As INTEGER = 0`, the install-time convention: 1 or more means the installer sends it, ascending, then by class name;
  - `Parameter Action As BOOLEAN = 0`: an applied press of such a command records that an action was applied;
  - `Property PressId` (empty for a feed or a reconcile);
  - abstract `Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status`.
- **What `Run` returns.** OK means applied. A `CodedError` status with a `contract/codes.json` code means refused with that code. Any other error, or an exception, means failed. Commands are found by `Subclasses.Loaded("OcuDocket.Flow.Command")`, so they are step-filtered.
- **Outcome.** `OcuDocket.Flow.Outcome` (`Ens.Response`) holds `Outcome` (`applied`, `failed` or `refused`), `Code` and `Changed`.
- **Change item.** `OcuDocket.Flow.Changes` (`Ens.BusinessOperation`, no adapter) is declared by `OcuDocket.Ops.ChangesItem` as `OcuDocket Changes`, with `PoolSize` 1 and `Enabled` 0. For each command, in queue order, it does the following:
  1. Loads one `Context`.
  2. If the command is not install-time and `SavedCopy.IsReady()` is false, refuses it with `not-open` without running it. The decision is the pure `Changes.Admits(command, ready)`.
  3. Runs it.
  4. On applied with `changed`, calls `State.Moved()`.
  5. For a press: `Store.Press.End(id, outcome, code)`. An applied or failed press calls `State.Counted(pressedAt)`. An applied `Action` press calls `State.RecordActionApplied()`.
  6. Answers the `Outcome`. The handler always returns OK, so there are no retries.
  7. Logs a failure's status with `$$$LOGERROR`, so no product or IRIS text reaches a caller.
- **Gate.** `OcuDocket.Flow.Gate` (`Ens.BusinessService`, no adapter) is declared by `OcuDocket.Ops.GateItem` as `OcuDocket Gate`, with `PoolSize` 0 and `Enabled` 1.
  - `Gate.Send(command, .outcome, timeout)` sends synchronously and `Gate.Queue(command)` asynchronously, both to `OcuDocket Changes`.
  - They are the only senders outside the production.
  - Every `Ens.Director` call lives in `OcuDocket.Product.Production` (AD-8).
- **Context reload (AD-3).** `Context.Reload()` loads the four fields again, in place. A command that writes a setting calls it before it continues.
- **Press records (AD-10, AD-13, AD-16).** `OcuDocket.Store.Press` (`%Persistent`) holds:
  - `Who`: the full name the installer recorded for the account (`Config.FullName($USERNAME)`), else the account's name;
  - `Channel`: `screen` or `mcp` from the request's `X-OcuDocket-Channel`, else `API`;
  - `Command`: the class name;
  - `RestsOn`: JSON, `{uid, amountShown}` or `{oldValue}`;
  - `StatedEffect`;
  - `PressedAt`: `Clock.Now()`;
  - `Outcome`, `Code` and `LogEntry` (empty until Step 2a);
  - `EndedAt`.
- **Press helper.** `OcuDocket.Flow.Press.Run(command, restsOn, statedEffect, .press) As %Status`:
  1. writes and saves the record before anything else, reading who and the channel once;
  2. sets `command.PressId`;
  3. calls `Gate.Send` and waits up to 120 s;
  4. reopens the record. A refused press returns the `CodedError` of its code. A failed press, or no outcome within the wait, returns `internal`.

  The API answers from the record. Only the change item writes `Outcome`, `Code`, `LogEntry` and `EndedAt`.
- **Full names.** `Installer.EnsureAccount` records the full name it sets with `Config.RecordFullName(name, fullName)`, in `SC`, after the security call succeeds.
- **Instance state (AD-12, AD-13, AD-14).** `State` adds:
  - `Counted(at)`: sets the first press time once, and the latest press time when `at` is later;
  - `FirstPressAt()` and `LatestPressAt()`;
  - `RecordActionApplied()` and `ActionApplied()`;
  - `StartsFreshAt(demo, freshAfter, freshCap)`: empty when `demo` is 0 or nothing is counted; otherwise the earlier of latest + `freshAfter` minutes and first + `freshCap` minutes, as ISO 8601 UTC with `Z`, worked from the stored times with no clock read.

  `Status.Get()` sets `startsFreshAt` from `State.StartsFreshAt(Config.Demo(), Config.FreshAfter(), Config.FreshCap())`, null when empty.
- **After the install (AD-7, AD-12, AD-17).** `Installer.AfterInstall() As %Status` is made of three parts, each callable alone:
  - `StartChanges(.report)`: enable the item, or `UpdateProduction` when it is already enabled; wait up to 60 tries of 1 s for its one job.
  - `SendInstallCommands(.report, commands)`: the default is `InstallCommands()`. Each command is sent with `Gate.Send`. One that does not end applied stops the step, naming it.
  - `WaitListed(timeout, .report, objects)`: the default objects are the loaded custom-object declarations with the new `Parameter CarriesHead = 1`. It polls every 5 s, up to 600 s by default, until no row of `SC_Data.<object>` has `state` `open` or `confirmed` and an empty `listedAt`. A `failed` row, or the time running out, stops the step with a plain message that names the object and the check and says to start again on a new volume.

  Further rules:
  - **Refusals.** It is refused while `$TLevel > 0`, when `Config.InstallEnded()` is empty, and when the product's production is not running.
  - **Empty lists.** An empty list passes at once, and its report line says so.
  - **Output and record.** It writes `STEP ` lines to the current device. It records the outcome and the lines in `^OcuDocket.Config("afterInstall")`, keyed to `installEnded`, but only when `installEnded` is set.
  - **Docker path.** `docker/after-start.cos` calls it after the package load, before `RESULT`. A failure is `RESULT FAILED <message>`.
  - **IPM path.** `Install()` gets a step, `ScheduleAfterInstall()`, just before `RecordInstallEnded`. When the sibling folder does not exist and `$TLevel > 0`, it starts `Job AfterInstallJob($Job)`. That job polls every 1 s (at most 1800 tries) while the installer's process is in a transaction (`%SYS.ProcessQuery` `InTransaction`). Then it calls `AfterInstall()` when `installEnded` is set, and writes nothing otherwise. With the folder present (Docker), nothing is started.
- **Roles (AD-16, U-9).**
  - `OcuDocket_App` becomes `%DB_SC:RW` (the API writes press records and enqueues).
  - The anonymous `/ocudocket` application moves to a new role, `OcuDocket_Screen` (`%DB_SC:R`, declaration `OcuDocket.Ops.ScreenRole`, step `0`).
  - `OcuDocket_User` keeps exactly `OcuDocket_Api:U,%Ens_Portal:U`.
- **Tests.** Test-only commands, areas and head objects are made at run time (`ClassFixture`) or written into the `--changes` tree copy, and never committed. Instance tests run only on `ci/stack.sh` stacks. Tests that change `^OcuDocket.Config`, `^OcuDocket.State` or `^OcuDocket.Test` save them first and put them back.

**Never:**
- an edit to the product's production class, `SaveToClass`, or an item started inside IPM's transaction;
- any new resource or role for `OcuDocket_User`, and any `%Ens_*` grant to a role of ours;
- a committed test-only command, area, head object or declaration;
- a password, or the credential, in any output, log, press record or answer;
- an edit to `contract/`, the root `README.md`, `release/steps`, `irislib/` or `irissys/`;
- the recompute, the reconcile, the cube build, the executor, the decision log, or a refusal while changes are stopped (Epic 10);
- the demo setting's effects (1.13);
- a write of a setting from outside the change item (tests write through test commands too).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Setting reload | Test command A writes `minimum-days` 14 through `DataApi`, calls `Reload()`, and is applied only when its context then says 14. Control B writes 15, skips `Reload()`, and is applied only when its context says 15. C writes 21 back, the same way as A | A applied; B failed (its context still says 14); C applied | failed outcome |
| Queue order | 5 test commands queued at once with `Gate.Queue`, each `Hang 0.2`, logging its number and an overlap count in `^OcuDocket.Test` | Order 1..5, overlap never above 1 | none |
| Not a press | Test feed command through `Gate.Send` with `changed` 1 | No `Store.Press` row; change number +1 | none |
| Not ready | `Changes.Admits(cmd, 0)` | 0 for `InstallOrder` 0; 1 for `InstallOrder` 1; 1 for both when ready | none |
| Install order | Two test commands with orders 2 and 1 | `InstallCommands()` lists order 1, then 2 | none |
| Press applied | HTTP POST as `sam`, header `screen`, test press (`changed` 1) | 200 from the record: Who `Sam`, Channel `screen`, the command, rests-on, effect, `applied`; the command saw its own record; state version change part +1 | none |
| Channel values | Header `mcp`; `bogus`; none | `mcp`; `API`; `API` | none |
| Who without full name | Account `ocdzzpress` made by `EnsureAccount` with an empty full name | Who `ocdzzpress` | none |
| Not open | Test press whose `Run` returns `CodedError("not-open")` | 409 `{code:"not-open"}`; record `refused`/`not-open`; change part unchanged; not counted | `CodedError` |
| Failed | Test press whose `Run` returns an error | 500 `internal` with no failure text; record `failed`; counted | `internal` |
| Action applied | Applied test press with `Action` 1; a refused one | `ActionApplied()` 1; the refused one leaves it as it was | none |
| Starts fresh | Demo record 1, after 5, cap 30; presses applied, failed, refused | `startsFreshAt` = min(latest counting + 5 min, first counting + 30 min); refused ignored; cap 1 makes the cap branch win | none |
| Nothing due | Demo 1 and nothing counted; demo 0 with presses | null | none |
| After install, marked | `--changes` tree: head object `OcuZzHead` (`CarriesHead` 1), `ZzWrite` (order 1: an open head record), `ZzList` (order 2: sets its `listedAt`) | Install passes; STEP lines show both sent in order and the wait passed; one job | none |
| After install, none | Shipped tree (default run) | STEP lines say no install-time command and no head object is declared; passes | none |
| Candidate failed | `--changes` stack: an `OcuZzHead` row with state `failed`, `WaitListed(5, .r)` | Stop message naming `OcuZzHead`, the check, "new volume" | `%Status` |
| Not listed | An open row with no `listedAt`, `WaitListed(5, .r)` | Stop message naming `OcuZzHead` and the time limit | `%Status` |
| In a transaction | `AfterInstall()` inside `TSTART` | Refused; nothing enabled or sent | `%Status` |
| IPM path | `--ipm clean` | `afterInstall` recorded passed; one `OcuDocket Changes` job; the job polled at least once while IPM's transaction was open | n/a |
| IPM refused | `--ipm manifest`, `--ipm other` | No `OcuDocket *` item, no OcuDocket job; the rest of the nothing-remains list holds | n/a |
| After restore | `ci/stack.sh restore` on the `--changes` stack | One job; a press applies; counted times, action flag and press rows gone; `startsFreshAt` null | none |
| Credential | A probe route as `sam` calls `Client.Credentials` | Fails (the password is in `SCSECONDARY`); `ZzWrite`, run as `_Ensemble`, wrote through `DataApi` | none |

</intent-contract>

## Code Map

**Built in 1.12 (extend):**
- `src/OcuDocket/Store/State.cls:1-32`: `ChangeNumber`, `Moved`, `StopChanges`, `ChangesStopped` on `^OcuDocket.State`. Add the press times, the action flag and `StartsFreshAt`.
- `src/OcuDocket/Api/Status.cls:33`: `SetOrNull(data, "startsFreshAt", "")`. Update the doc comment at :22-24.
- `src/OcuDocket/Core/Context.cls:23-42`: `Load`. Add the instance method `Reload()`, which reuses `Load`'s body (do not copy it).
- `src/OcuDocket/Core/Config.cls`: `InstallEnded()`, `Demo()`, `FreshAfter()`, `FreshCap()`. Add `RecordFullName`/`FullName` (key `^OcuDocket.Config("fullName", name)`).
- `src/OcuDocket/Core/SavedCopy.cls`: `Folder()` :9, `IsReady()` :39. Use the same predicate, "the folder exists", to choose the IPM job.

**Product and Ops (extend):**
- `src/OcuDocket/Product/Production.cls`: `EnsureItem` :11, `HasItem` :31. Add `IsRunning()`, `StartItem(name)`, `IsItemRunning(name)` and `CreateService(name, .service)`.
  - `IsItemRunning(name)`: at least one row of `Ens.Util.Statistics:EnumerateJobStatus(name)`. Measured on slot A: each running product item lists one row per pool job.
- `src/OcuDocket/Ops/ProductionItemDeclaration.cls`: `ItemName`, `ItemClass`, `PoolSize`, `Enabled`. `ChangesItem` and `GateItem` are two subclasses of it (step `0`).
- `src/OcuDocket/Ops/CustomObjectDeclaration.cls`: add `Parameter CarriesHead As BOOLEAN = 0`.
- `src/OcuDocket/Ops/AppRole.cls:11`: `%DB_SC:R` becomes `%DB_SC:RW`. `ScreenRole.cls` is new, a sibling of `AppRole` (`RoleDeclaration`).
- `src/OcuDocket/Ops/Installer.cls`:
  - `Install()` :43-66. Add `ScheduleAfterInstall()` just before :57.
  - `EnsureAccount` :216 switches to `%SYS`. Record the full name after returning to `SC`: `Config` does not exist in `%SYS`.
  - `EnsureUser` :206 sets the full name "Sam".
- `src/OcuDocket/Product/Client.cls:56` `Credentials`: `Ens.Config.Credentials`. The password is read from `^Ens.SecondaryData.Password`.
- `module.xml:36`: `/ocudocket` `MatchRoles=":OcuDocket_App"` becomes `":OcuDocket_Screen"`. `/ocudocket/api` :27 is unchanged.
- `docker/after-start.cos:4-5`: add one line between the package load and `RESULT`, in the same `If ok { Try ... }` style: `Zn "SC"`, then `AfterInstall()`. A failure sets `ok=0` and `why` to its text with no `ERROR #` prefix. `after-start.sh:71` already passes `STEP` lines through. No test pins the text of `after-start.cos` (checked `ci/tests/`).

**IRIS facts:**
- `Ens.Director`:
  - `CreateBusinessService` (:1451) makes no resource check. It needs a registered, enabled item, a running production and no quiescence. Spike C T5c ran it with an adapterless item of `PoolSize` 0.
  - `EnableConfigItem(name,1,1)` (:1562) errors when the item is already enabled. It saves only the configuration (`%Save`, no `SaveToClass`), then `UpdateProduction`.
- `ProcessInput` commits the caller's open transactions.
- Production jobs run as `_Ensemble`, which holds `%All` (measured on slot A).
- `%SYS.ProcessQuery` has `InTransaction` (:198).
- Measured on slot A (read-only):
  - `^Ens.Queue`, the message header and body, `^Ens.Config.CredentialsD` and `^OcuDocket.State` are in database `SC` (`%DB_SC`).
  - `^Ens.SecondaryData.Password` is in `SCSECONDARY` (`%DB_SCSECONDARY`, no public permission), so `%DB_SC:RW` does not expose the service password.
  - `%DB_IRISSYS` has no public permission, so the API process cannot read `Security.Users` (inference from the permission). Hence the installer's full-name record.
  - The product's production runs with 7 items.
- The head (AD-6): `uid`, `kind`, `subject`, `state`, `issueUid`, `listedAt`. Tables are `SC_Data.<ObjectName>` (as `SC_Data.OcuZzSeed` in `--adapter`).
- `contract/codes.json` has `not-open`, and `common.json` declares `X-OcuDocket-Channel`, so the contract needs no change.

**Tests to extend:**
- `src/OcuDocket/Test/Store/StateTest.cls` (pure, runs on slot A, saves `^OcuDocket.State`).
- `src/OcuDocket/Test/Ops/InstallerTest.cls`:
  - :34 pins `%DB_SC:R`;
  - :42-64 pin `Install()`'s order;
  - :65 lists its steps, in which `ScheduleAfterInstall()` goes before `RecordInstallEnded()`.
- `src/OcuDocket/Test/Core/ConfigTest.cls` (save and restore at :7-21).
- `src/OcuDocket/Test/Core/ClassFixture.cls` (`Source`, `Create`, `Remove`).
- `src/OcuDocket/Test/Product/ProductionTest.cls`: the probe-item pattern.
- `src/OcuDocket/Test/Api/AreaTest.cls:11-68`: run-time classes.

**CI:**
- `ci/install-tier.sh`:
  - header and usage :5, :34-111;
  - flags :149-182, plus the single-mode check :181;
  - `--adapter` :1086-1319, the copy-and-probe pattern (`atree`, its cleanup trap, `adapter_lines`, `iris_script` :289, `http` :250, `json` :258, `token` :271);
  - `--ipm`: `remains` :1590-1610 (12 `RES` lines) and `nothing_remains` :1614 (the count of 12 grows to 14); the clean case :1640-1712;
  - `check_envelope` :1865 stays `<rn>-0`: no shipped install-time command, and the tests put `^OcuDocket.State` back.
- `.github/workflows/ci.yml:107`: add `--changes` after `--adapter`. The timeout stays 45.
- `ci/tests/package-files.test.sh`:
  - :96-100 pin `MatchRoles`;
  - :284-287 pin the order of the install steps (add `--changes` after `--adapter`).
- `addendum.md` (`_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/`): the last row is E-114 at :218, and section 3 is at :220.
- `ci/tests/addendum.test.sh`: the range at :78 is `range(89,115)`, the order checks are at :96-104, the summary at :173, and the fake-E-115 fixture at :259 moves to E-118.

## Tasks & Acceptance

**Execution** (in dependency order):
1. `src/OcuDocket/Store/State.cls` -- add `Counted`, `FirstPressAt`, `LatestPressAt`, `RecordActionApplied`, `ActionApplied` and `StartsFreshAt` as stated under Always. `src/OcuDocket/Api/Status.cls` -- set `startsFreshAt` from it. `src/OcuDocket/Core/Context.cls` -- add `Reload()`. `src/OcuDocket/Core/Config.cls` -- add `RecordFullName` and `FullName`. Tests:
   - `Test/Store/StateTest.cls`: counted first and latest (an earlier `at` leaves latest alone); the action flag; `StartsFreshAt`'s after branch, cap branch, nothing counted and demo 0.
   - `Test/Core/ConfigTest.cls`: the full-name record wins; with none, empty.
2. `src/OcuDocket/Flow/Command.cls`, `Outcome.cls`, `Changes.cls`, `Gate.cls`, `Press.cls`; `src/OcuDocket/Store/Press.cls` (new) -- as stated under Always, with `Changes.Admits` pure and a `MessageMap` from `OcuDocket.Flow.Command` to the handler. `src/OcuDocket/Product/Production.cls` -- add `IsRunning`, `StartItem`, `IsItemRunning` and `CreateService`. `src/OcuDocket/Ops/ChangesItem.cls`, `GateItem.cls`, `ScreenRole.cls` (new); `Ops/AppRole.cls` (`%DB_SC:RW`); `Ops/CustomObjectDeclaration.cls` (`CarriesHead`); `module.xml` (`:OcuDocket_Screen`); `ci/tests/package-files.test.sh` (the screen's `MatchRoles`).
3. `src/OcuDocket/Ops/Installer.cls`:
   - `AfterInstall`, `StartChanges`, `InstallCommands`, `SendInstallCommands`, `HeadObjects`, `WaitListed`, `ScheduleAfterInstall`, `AfterInstallJob`, as stated under Always;
   - `EnsureAccount` records the full name.

   `docker/after-start.cos` -- the `AfterInstall()` line. `Test/Ops/InstallerTest.cls` -- update:
   - `AppRole` `%DB_SC:RW`, and pins for `ScreenRole`;
   - the step order, with `ScheduleAfterInstall()` just before `RecordInstallEnded()`.
4. `src/OcuDocket/Test/Flow/ChangesTest.cls` (new; stacks only) -- makes its test commands with `ClassFixture` and removes them. It saves and restores `^OcuDocket.State`, and kills `^OcuDocket.Test`. It waits by iteration count, never by the clock. Rows: Setting reload, Queue order, Not a press, Not ready, Install order.
5. `src/OcuDocket/Test/Ops/AfterInstallTest.cls` (new; stacks only; saves and restores `^OcuDocket.Config`) -- covers:
   - In a transaction (`TSTART`, then refused, then `TROLLBACK`);
   - an empty `installEnded`: refused, and `^OcuDocket.Config("afterInstall")` not written;
   - `SendInstallCommands(.r, [])` and `WaitListed(5, .r, [])`: each passes, and its report line says nothing is declared.
6. `ci/install-tier.sh --changes` (new mode; header, usage and flag) -- follows `--adapter`'s pattern: a copy `<tree>-changes` and a stack `changes$$`, always removed. The copy holds these probes, none committed:
   - `OcuDocket.Test.Ops.ZzHead` (`CustomObjectDeclaration` `OcuZzHead` with the head attributes, `CarriesHead` 1);
   - `OcuDocket.Test.Flow.ZzWrite` and `ZzList` (orders 1 and 2, writing through `DataApi`);
   - press commands `ZzApplied` (`changed` 1; refused when its record cannot be opened by `PressId`), `ZzRefused`, `ZzFailed` and `ZzAction` (`Action` 1);
   - a test area `OcuDocket.Test.Api.ZzPress` (`Prefix` `zz-press`, step `0`). Its POST routes call `Press.Run` and reply with the record. Its GET `/credential` route replies only whether `Client.Credentials` succeeded.

   Checks, over HTTP with `curl` and in sessions, printing no secret:
   - the install's STEP lines;
   - one job;
   - the Press applied, Channel values, Who without full name (`ocdzzpress` with a generated password, never printed), Not open, Failed and Action applied rows;
   - Starts fresh and Nothing due, setting the demo and cap records in a session (expected instants worked by `python3` from `FirstPressAt`/`LatestPressAt`);
   - Candidate failed and Not listed, through `WaitListed` in a session;
   - Credential;
   - then `ci/stack.sh restore` and the After restore row.

   It prints `changes_seconds=`. `.github/workflows/ci.yml` -- the `--changes` step after `--adapter`. `ci/tests/package-files.test.sh` -- the step order.
7. `ci/install-tier.sh` default run -- the README install's output holds `STEP changes started`, `STEP install-commands none declared` and `STEP listed none declared` (the After install, none row). `--ipm` -- `clean` waits by iteration count (`sleep 1`, at most 120 tries) for the IPM path row. `remains` adds two lines: `RES items` (the configuration items named `OcuDocket *`) and `RES jobs` (`OcuDocket Changes` jobs). `nothing_remains` expects 14 lines.
8. `addendum.md` -- a new section, "The change item (Story 1.17)", with rows:
   - E-115: the item started after the transaction on both paths, the job's poll count, the item and its job after the capture restart and after a restore, the 9 items;
   - E-116: what the API process needs to write a press and to send (`%DB_SC:RW`, no `%Ens_*` resource), the `Security.Users` read refused in it, the credential refused in it and read by the change item;
   - E-117: queue order and timings, the press round trip, `changes_seconds`, and the default run's times.

   Section 3 is unchanged: none of its items is settled by these rows ("more than two presses at the same moment" stays open, because the queue test sends commands, not presses). `ci/tests/addendum.test.sh` -- range `range(89,118)`, E-115 to E-117 after E-114 in order, a `has()` fact for each, and the fixture moved to E-118.

**Acceptance Criteria:**
- Given the repository, when `ci/static-checks.sh`, `ci/tests/package-files.test.sh`, `ci/tests/addendum.test.sh`, `ci/tests/layers.test.sh` and `ci/tests/clock.test.sh` run, then all pass. The clock and layer scans pass with the new classes. `module.xml` gives `/ocudocket` `:OcuDocket_Screen`. The install job runs `--changes` after `--adapter`. E-115 to E-117 follow E-114.
- Given slot A, when `StateTest`, `ConfigTest` and `InstallerTest` run, one call each, then all pass.
- Given a stack installed by the default run, when the unit runner executes every `OcuDocket.Test.*Test` class, then all pass, including `ChangesTest` and `AfterInstallTest`. The method count equals the `Test` methods. The install output shows the After install, none row. `check_envelope` passes.
- Given `ci/install-tier.sh --changes`, when it runs, then every row it names holds. In particular, the test press area (consumer of `Press.Run`, the gate and the change item) answers each press over HTTP from its record, and the HTTP status call (consumer `OcuDocket.Api.Status`, reading `State` and `Config`) shows `startsFreshAt` and the moved state version (Integration ACs). No stack of its own is left.
- Given bare stacks, when `--ipm clean`, `--ipm manifest` and `--ipm other` run, then the IPM path row holds after the clean install, and the IPM refused row holds after each refusal.
- Given fresh trees, when `--stack`, `--rules`, `--adapter`, `--screen` and `--no-bash` run, then each passes, and `/ocudocket/` still serves the screen under `OcuDocket_Screen`.

### Review Findings

Code review 2026-12-02 (stage `cr`; four layers, full tier: Blind Hunter, Edge Case Hunter, Verification Gap, Acceptance Auditor; 61 raw findings, 20 entries after grouping, 33 rejected).

- [x] [Review][Patch] (medium) `ChangesTest` wrote `minimum-days` from the test process, outside the change item (spec Never, AD-10), and ignored the read's status [src/OcuDocket/Test/Flow/ChangesTest.cls:OnAfterAllTests] — now written back with the setting command through the gate; the read is asserted.
- [x] [Review][Patch] (medium) The transaction row's "nothing enabled or sent" could not fail: the record was read after `TROLLBACK` and no command was marked [src/OcuDocket/Test/Ops/AfterInstallTest.cls:TestItIsRefusedInsideATransactionAndStartsNothing] — a run-time command of install order 1 is declared; the test asserts it is not sent, the transaction is still open and nothing is recorded, read before the rollback.
- [x] [Review][Patch] (medium) The job's give-up guard (`If 'left Quit`, the earlier MED) had no test [src/OcuDocket/Ops/Installer.cls:AfterInstallJob] — `AfterInstallJob` takes an optional poll limit (default `JobPolls`); new `TestTheJobRunsNothingWhenTheInstallerStaysInItsTransaction` holds a transaction while a 2-poll job gives up.
- [x] [Review][Patch] (low) "One context per command" was unpinned [src/OcuDocket/Test/Flow/ChangesTest.cls:TestASettingIsSeenAfterAReloadAndNotBefore] — step D: a command that does not reload is applied only when its own context already says B's 15.
- [x] [Review][Patch] (low) The setting test relied on the stack not holding 14 [ChangesTest.cls] — asserted.
- [x] [Review][Patch] (low) The install-order unit test could not tell a name sort from an order sort [ChangesTest.cls:First/Second] — the order-1 command's name now sorts after the order-2 one.
- [x] [Review][Patch] (low) `PressTest` left rows behind when a test ended early [src/OcuDocket/Test/Flow/PressTest.cls] — `OnAfterOneTest` deletes the class's rows.
- [x] [Review][Patch] (low) `AfterInstallTest` killed `^OcuDocket.Test` instead of saving and restoring it (spec Tests rule) [AfterInstallTest.cls] — saved and put back.
- [x] [Review][Patch] (low) `InstallerTest`'s guard-order checks passed when the guard text was gone ($Find 0) [src/OcuDocket/Test/Ops/InstallerTest.cls:TestAfterInstallRunsItsPartsInOrder] — each position must be found.
- [x] [Review][Patch] (low) `Gate.Send`'s doc said a timeout is an error status; `SendRequestSync` returns OK with no response [src/OcuDocket/Flow/Gate.cls] — comment corrected.
- [x] [Review][Patch] (low) The gate repeated the change item's name [Gate.cls: Parameter Target] — read from `OcuDocket.Ops.ChangesItem`.
- [x] [Review][Patch] (low) `Installer`'s `AppRole` doc still said read only [src/OcuDocket/Ops/Installer.cls:12] — corrected.
- [x] [Review][Patch] (low) `WaitListed`'s unreadable-table stop was an inline text off the house form, and an unreadable open count waited the whole 600 s and then said "not listed" [Installer.cls:WaitListed] — `UnreadableMessage` parameter, used for both counts (public text for the lead's veto window).
- [x] [Review][Patch] (low) `StartItem` repeated `HasItem`'s item loop (Rule 2) [src/OcuDocket/Product/Production.cls] — `HasItem` returns `enabled`; `StartItem` extends it.
- [x] [Review][Patch] (low) `--changes`' restore row read `startsFreshAt` null with the demo setting off (the restore brings back demo 0), so it could not fail [ci/install-tier.sh] — demo, after and cap are set again first.
- [x] [Review][Patch] (low) `WaitListed`'s `confirmed` state was never exercised [ci/install-tier.sh --changes] — a confirmed, unlisted row must stop it.
- [x] [Review][Patch] (low) `RES items` / `RES jobs` of the nothing-remains list had no positive control [ci/install-tier.sh --ipm clean] — the clean case's remains read 2 items and 1 job.
- [x] [Review][Patch] (low) `--ipm clean` could stop waiting between the job's record and its poll count (flake) [ci/install-tier.sh] — the loop waits for a number after `passed|`.
- [x] [Review][Patch] (low) E-117 described the tree before QA's tests and did not name `changes_seconds` [addendum.md E-117, ci/tests/addendum.test.sh] — re-measured on the reviewed tree.
- [x] [Review][Defer] (low) `--changes` copies the per-block session helper (third copy, beside `rules_lines` and `adapter_lines`) and the job-count snippet appears three times in the tier [ci/install-tier.sh] — deferred: wontfix-accepted (DW-50), the hoist renames 25 call sites across three tiers.

Fix-risk and footprint: every patch above is low fix-risk and in-story (test-only, comment, or a local change covered by the tier runs below); DW-50 is low, in-story.

Verification after the patches (reviewed tree): slot A compile of the seven changed classes clean, `InstallerTest` 10/10; `ci/static-checks.sh` and every `ci/tests/*.test.sh` pass; on fresh-tree stacks, each removed: the default run with `--down` (94 checks, 229 methods in 33 classes), `--changes` (32 checks, `changes_seconds` 74), `--ipm clean` (24 checks, polls 1).

**Rejected** (one line each):
- `false` Every AC lacks a recorded mutation (Verification Gap) — Rule 19 asks one per AC, and each AC has one.
- `false` Who is stored by the change item, not the press helper (Acceptance Auditor) — it is stored through `Store.Press` before the command is sent, which is what the AD-16 ruling requires.
- `false` The production may still be starting when after-start calls `AfterInstall` (Edge Case Hunter) — measured on a stack: the product's production starts inside the instance's startup (12:44:51.965) before after-start begins (12:44:52), and `AfterInstall` runs about 20 s later.
- `false` On a reload the running change-item job keeps the old code (Acceptance Auditor) — each message calls into the recompiled class's routine afresh, so the next command runs the new code.
- `low` An undelivered press leaves an open record and no event-log line (Blind Hunter, Edge Case Hunter) — only the change item ends a record (spec); the open record is the trace; it needs a stopped production.
- `low` A timed-out press can apply later (Edge Case Hunter) — specified ("no outcome within the wait returns internal").
- `low` A press waits twice, up to 240 s (Edge Case Hunter, Acceptance Auditor) — the AD-16 ruling's lookup; the queue holds short commands.
- `low` A failed command's partial writes do not move the state version (Edge Case Hunter) — the spec moves it on applied only.
- `low` A `Run` that never returns blocks the queue (Edge Case Hunter) — no shipped command; theoretical.
- `low` `Press.End` failing after an applied command (Edge Case Hunter) — no reachable failure; the record was written by the same instance just before.
- `low` `Who` MAXLEN 128 and `RestsOn` 4096 (Edge Case Hunter) — only our own callers press; account names that long are not made by the installer.
- `low` `StartItem`'s error text is discarded (Edge Case Hunter) — the stop message is the listed public text; rare.
- `low` `IsItemRunning` may count a dead job's row (Edge Case Hunter) — unproven; would need the job monitor's status for a crashed job.
- `low` `WaitListed` with a timeout below 0 or not a multiple of 5 (Edge Case Hunter) — callers pass 5 and 600.
- `low` Install-time waits against the 300 s install budget (Edge Case Hunter) — no install-time command ships; Epic 3 measures its own.
- `low` A direct `Install()` at `$TLevel` 0 with no sibling folder starts nothing (Edge Case Hunter, twice) — decided in-stage ("Unsupported path").
- `low` `Job` with no timeout (Edge Case Hunter) — a process limit on the installer's own instance; decided at the implement review.
- `low` `%SYS.ProcessQuery` open failing while the installer is still in its transaction (Edge Case Hunter) — no reachable failure shown (same account, measured); a guard adds a branch.
- `low` A rolled-back re-install's earlier `installEnded` (Edge Case Hunter) — decided at the implement review; the step runs for an install that exists.
- `low` The IPM-path outcome only in `^OcuDocket.Config`, and nothing written when the polls run out (Blind Hunter, Edge Case Hunter) — the spec's "IPM-path limit"; 30 minutes in IPM's transaction is not an everyday case.
- `low` Overlapping `AfterInstall` runs are not serialized (Blind Hunter) — needs two installer runs inside one job's window; a lock adds machinery.
- `low` `--ipm clean` polls 0 if IPM commits before the job's first poll (Edge Case Hunter) — the spec's matrix row; measured 1 on every run.
- `low` A past `startsFreshAt` stays until a restore (Edge Case Hunter) — AD-14: the host check restores when the instant is not later than the server's time.
- `low` No refusal while changes are stopped (Edge Case Hunter) — Epic 10 (spec Never).
- `low` The production-not-running stop has no behavioral test (Verification Gap) — it needs a tier mode with the product's production stopped; the message is a listed parameter.
- `low` after-start's `STEP after-install FAILED` and "the step after the install did not run: ..." are not in the listed public text (Acceptance Auditor) — they follow after-start.cos's existing STEP/RESULT lines; listed for the lead's veto window.
- `low` `^OcuDocket.Config` has a second writer class (Acceptance Auditor) — the afterInstall keys have one writer, `Installer`; no convention names `Config` as the only writer.
- `low` Ready check before the context load (Acceptance Auditor) — decided at the implement review (the ready check must not wait for a context).
- `low` `PressTest` ran on slot A (Acceptance Auditor) — a pure class that deletes its rows; no code depends on a row ID (AD-13).
- `low` Probe rows written by `DataApi` from a session in `--changes` (Acceptance Auditor) — probe-object rows on a throwaway stack, not a kind's candidates; the spec's test rule names settings.

## Spec Change Log

## Review Triage Log

### 2026-12-02 - Review pass
- verdicts: 48 findings - high 0, medium 7, low 39, false 2, maybe-false 0
- findings:
  - Blind Hunter:
    - `[low]` `[reject]` One press can wait twice (the name lookup, then the command), up to 240 s behind a long command - the queue holds short commands only; the fix adds a parameter and a deadline.
    - `[low]` `[reject]` A press whose wait ran out answers internal while the command may apply later - the specified behavior ("no outcome within the wait returns internal"); only the change item writes the record's outcome.
    - `[medium]` `[patch]` `AfterInstallJob` ran the step after its 1800 polls ran out with the installer still in the transaction - real (the loop fell through); fixed: the job quits unless the process left the transaction.
    - `[low]` `[reject]` The IPM row requires the job to poll at least once - the row is the spec's own matrix row; measured 1 on every run.
    - `[low]` `[reject]` A direct `Install()` outside a transaction and with no sibling folder starts nothing - decided in-stage under Design Notes ("Unsupported path").
    - `[low]` `[reject]` `cp` failure in the `--changes` tier is not checked - a failed copy fails the stack start at once; not worth a guard.
    - `[low]` `[reject]` `%DB_SC:RW` is wide - the privilege plan is the lead's ruling U-24 and the spine's State convention.
    - `[low]` `[reject]` No no-instance tests for the press path - stack-only by the spec; AC 4 carries its mutations.
    - `[low]` `[reject]` Full-name key is case-sensitive - the installer passes the names it makes, in the case the account holds.
    - `[low]` `[patch]` E-117 lost a verb - fixed ("the cap branch won").
    - `[false]` `[reject]` E-115's intro against the unit run - the slot ran the three pure classes and the stacks ran the rest; the rows say "the same stacks".
    - `[low]` `[patch]` Stale and mangled comments in `addendum.test.sh` - bullets reordered, "E-118 on", comma fixed.
    - `[low]` `[patch]` An applied command was recorded failed when `State.Moved()` threw - `Moved()` now has its own Try, outside the command's.
  - Edge Case Hunter:
    - `[low]` `[reject]` A timed-out press leaves its record open - same as the second Blind Hunter row.
    - `[low]` `[reject]` Over-long rests-on or stated effect fails the save as internal - only our own callers press; Epic 11 defines its bad-request rows.
    - `[false]` `[reject]` The lookup applied with an empty name skips the installer's record - the installer records the same full name it sets; with none set there is none to fall back to, and the spec says the name stays.
    - `[low]` `[reject]` A failed command's partial change does not move the state version - the spec moves it only on applied.
    - `[low]` `[patch]` `Moved()` throwing marks an applied command failed - same root cause as the Blind Hunter `Moved()` row.
    - `[low]` `[reject]` A command that leaves a transaction open or a namespace changed - theoretical; the shipped commands do neither.
    - `[low]` `[reject]` `Press.End` failing leaves an applied press uncounted - no reachable failure; the record was just written by the same process.
    - `[low]` `[reject]` Install with no folder and `$TLevel` 0 starts nothing - same as the direct-`Install()` row.
    - `[low]` `[reject]` `Job` failing to start - a process limit on the installer's own instance; not worth a branch.
    - `[medium]` `[patch]` Job exhaustion runs the step in the transaction - same root cause as the Blind Hunter job row.
    - `[low]` `[reject]` A stale `installEnded` after a rolled-back install - the job runs the step for an install that exists on disk; no data is lost.
    - `[low]` `[reject]` Process id reuse - the job reads `InTransaction` of a process that is the installer's for the minutes the job lives.
    - `[low]` `[reject]` `CountRows` -1 for the open count reads as waiting - the table was just counted for `failed`; the message after the time is still plain.
    - `[low]` `[reject]` `WaitListed` with a timeout of 0 - the default is 600; callers name positive times.
    - `[low]` `[reject]` An abstract marked command cannot be made - no abstract command is marked.
    - `[low]` `[reject]` `Gate.Send` with timeout 0 - the callers pass 60, 120 or 600.
    - `[low]` `[reject]` A stored press time that does not parse - written only by `Counted` from the clock.
    - `[low]` `[reject]` The tier loop waits all 120 tries when the record says failed - a failing run only.
    - `[low]` `[reject]` Polls above 0 race - same as the Blind Hunter poll row.
    - `[low]` `[reject]` `ChangesTest` reads `.Outcome` of an empty outcome - the gate's status is asserted first and the stack always answers.
    - `[low]` `[reject]` Claim: IPM runs the step on every install - same as the direct-`Install()` row.
    - `[low]` `[reject]` Claim: the job's installEnded check is not keyed to its install - same as the stale-record row.
  - Verification Gap Reviewer:
    - `[medium]` `[defer]` The Docker path's `RESULT FAILED` for a failing step has no test - needs a second stack with a failed candidate present at install time; deferred with its severity, the rest of the stop is tested through `WaitListed`.
    - `[medium]` `[patch]` The Docker-path guard of `ScheduleAfterInstall` had a source-text test only - `--changes` now reads `^OcuDocket.Config("afterInstall","polls")` (empty on the Docker path); mutation: the guard removed.
    - `[medium]` `[patch]` The installer's record of the full name was never read after the install - `--changes` now reads `Config.FullName("sam")`; mutation: `EnsureAccount` records nothing.
    - `[medium]` `[patch]` The refuse side of `Handle`'s `Admits` call was unverified - `ChangesTest` holds the stack's ready marker away and sends a command of order 0 and of order 1; mutation: `Handle` ignores `Admits`.
    - `[low]` `[reject]` Assertions without their own recorded mutation - the rule asks one mutation per AC and each AC has its mutations recorded.
    - `[medium]` `[patch]` `ContextTest` asserted `context = same` - removed (the other assertions carry the in-place check).
    - `[low]` `[reject]` The `/security` probe has no positive control - the change item's own read of `Security.Users` (the Who rows) is the control.
    - `[low]` `[reject]` `InstallerTest`'s order checks read source text - the behavior is pinned by the STEP lines and `--ipm clean`.
    - `[low]` `[patch]` One read of the job count after `stack up` - now a loop of up to 60 tries.
    - `[low]` `[reject]` Tier rows depend on earlier rows of the same script - a script runs in order by design.
    - `[low]` `[reject]` Untested error paths (a throwing `Run`, a gate timeout, an unreadable table, a failed record) - theoretical here, and the shape is that of the other paths.
    - `[low]` `[reject]` A timed-out press can still apply later - same as the second Blind Hunter row.
  - Intent Alignment Auditor:
    - `[low]` `[reject]` Descriptive report, no defect claimed: it names the extra `FullNameLookup` command (the lead's AD-16 ruling), the probe route standing in for the product's press route (the spec says so), and `Admits` before the context load (the ready check must not wait for a context).

## Design Notes

**Lead rulings (U-24, veto window, 2026-12-02):** keep the privilege plan (`OcuDocket_App` %DB_SC:RW; new read-only `OcuDocket_Screen` for `/ocudocket`; `OcuDocket_User` unchanged), the change item reading the service credential, the IPM background job, the stored data and the listed public text. **AD-16 "Who" is kept as written (U7 step 1, comply; no AD amendment):** the press helper writes the record first (with the account name), then obtains the account's full name through the gate (a synchronous request to a production host, whose job runs as `_Ensemble`) and stores it on the record before the command is sent; when no full name can be read, the name stays. The API gets no read of `IRISSYS`. If this proves impossible on a stack, HALT with an intent gap naming AD-16; never grant a privilege and never narrow AD-16 yourself.

**Governing ADs:** AD-2 (commands and items found by convention), AD-3 (one context per command; `Reload` after a setting write; `Clock.Now` for times), AD-7 (the install waits for `listedAt`; a failed candidate stops it with "new volume"), AD-8 (items through the configuration; `Ens.Director` only in `Product.Production`), AD-10 (one item, one job; press record first; feeds have none; one refusal code), AD-12 (installer steps; the restore instant; a restore clears the state), AD-13 (`Store` owns press records and state), AD-14 (no new status field; the state version moves at a command's end), AD-16 (who and channel; API privileges through `OcuDocket_App`; U-9), AD-17 (nothing started inside IPM's transaction; one ready check), AD-22/AD-23 (tiers; stacks only). Conventions: State, Instance state, State version, Ready, Errors on the wire, Product-side names, Declarations, Product adapter, Service account, Stacks, Test classes. No AC contradicts an AD's Rule. AD-10's "sent to `OcuDocket Changes`" holds: the gate forwards to it.

**Decided in-stage (reversible):**
- **Gate item.** `CreateBusinessService` needs a registered, adapterless service item (spike C T5c).
- **Item enabled late.** The item is declared with `Enabled` 0 and enabled by `AfterInstall`, so no update inside the transaction can start it.
- **IPM job.** The job waits on the installer process's `InTransaction`, not on a lock released late, so it rests on a readable fact instead of the earlier plan's guess about deferred unlocks. It starts only inside a transaction, before `installEnded` is written, so it cannot race the record.
- **Unsupported path.** With no sibling folder and no open transaction, nothing is scheduled, and the caller runs `AfterInstall()` itself.
- **"For its first run."** Read as the installer's first commands: every installer run (install, IPM re-run, `ci/stack.sh reload`) sends the marked commands once, as AD-17's reload ("no command runs before the installer's first recompute") needs. Marked commands must be safe to repeat, as AD-7's recompute and reconcile are.
- **Install-time convention.** `InstallOrder`, an integer: Epic 3 needs the recompute before the reconcile, and class names would order them only by luck.
- **Not ready.** The refusal uses `not-open`, the one refusal code. The change item is `IsReady()`'s first consumer.
- **Where the press flows are tested.** Over real HTTP in `--changes` (the outermost surface, Rule 3), so `Capture` gains no header support.
- **No cube build.** None is built here: no cube has a command yet. The credential is measured through `ZzWrite` and the probe route (E-116).
- **`check_envelope`.** It keeps `<rn>-0`.
- **CI timeout.** It stays 45: the job ran about 12 min before this story, and `--changes` adds about 3 (inference, measured as E-117).
- **Timeouts.** Press 120 s; item start 60 × 1 s; listed wait 5 s/600 s; IPM job 1800 × 1 s; the tier's IPM wait 120 × 1 s.
- **IPM-path limit.** An `AfterInstall` failure on the IPM path is recorded in `^OcuDocket.Config("afterInstall")` only: IPM's install has already returned. The stop with "new volume" is proven on the Docker path and by `WaitListed`.

**For the lead: veto-window items.**
1. **Privileges.**
   - `OcuDocket_App` goes from `%DB_SC:R` to `%DB_SC:RW`, which the spine's State convention ("press records, which the API writes") requires.
     - Safer alternative, not taken: a privileged routine application that grants write only inside `Press.Run` and `Gate`. It is unmeasured on 2026.1 and is new security machinery.
   - A new role, `OcuDocket_Screen` (`%DB_SC:R`), for the anonymous `/ocudocket`, so the anonymous application gains no write.
     - Simpler alternative, less safe: leave the screen on the writing `OcuDocket_App`.
   - The change item's job (`_Ensemble`) reads the service credential when a command calls `DataApi`. It is the place AD-10 puts every write. `%DB_SC:RW` does not expose the password to the API (measured: `SCSECONDARY`).
   - U-9 holds. If E-116 finds that the API process needs any `%Ens_*` resource to send, that is an intent gap, never a grant.
2. **AD-16 wording (security, stored data, possible AD amendment).** `Who` comes from the full name `EnsureAccount` records for the accounts the installer makes ("Sam"; 1.13's "Demo visitor"). An account made by hand shows its name, and a full name changed later shows only after the next installer run.
   - Alternative, less safe: give the API process a read of `IRISSYS` so it can read `Security.Users`.
   - If the lead keeps this, AD-16's sentence "the press helper reads it once" needs the Rule 20 wording "from the installer's record".
3. **Security.** The installer starts a background job on the IPM path.
4. **Stored data.**
   - New table `OcuDocket_Store.Press`.
   - New `^OcuDocket.State` keys: first and latest press times, and the action flag.
   - New `^OcuDocket.Config` keys: `fullName(<name>)` and `afterInstall`.
   - Command and outcome messages in the interoperability message store. On the IPM path nothing clears them, nor the press rows.
   - `^OcuDocket.Test`, written only on stacks.
5. **New public text** (install output).
   - Report lines:
     - `STEP changes started` / `STEP changes already running`;
     - `STEP install-commands none declared` / `STEP install-commands sent <class> applied`;
     - `STEP listed none declared` / `STEP listed every candidate is listed`.
   - Stops:
     - "OcuDocket was not installed: the product's production is not running.";
     - "OcuDocket was not installed: the change item OcuDocket Changes did not start.";
     - "OcuDocket was not installed: the install-time command <class> did not end applied.";
     - "OcuDocket was not installed: a candidate of <object> failed while the install waited for every candidate to be listed. Start again on a new volume.";
     - "OcuDocket was not installed: a candidate of <object> was not listed within <n> seconds. Start again on a new volume.".
   - Internal refusals:
     - "The step after the install cannot run inside a transaction.";
     - "The step after the install runs only after an install has ended.".
6. **Rule 20 spine items** (the lead writes them):
   - Conventions rows: Commands (the base, `Run(context, .changed)`, `InstallOrder`, `Action`, refusal by `CodedError`, the gate as the outside sender); Press records (fields, channel values, the `Who` source); After install (`AfterInstall`, after-start, the IPM job on `InTransaction`, `CarriesHead`).
   - Amend the Instance state row (press times, action flag, `StartsFreshAt`) and the Screen build and serving row (`OcuDocket_Screen`).
   - Structural Seed: the `OcuDocket Gate` item and the role `OcuDocket_Screen`.

**(Inference) risks the tiers measure** (a failure is an `intent gap` for the lead):
- the item's configuration survives the capture's restart and a restore (the tables, not the class XData; no `LoadFromClass` in `Ens.Director`);
- the API process, with `%DB_SC:RW` and no `%Ens_*` resource, sends through the gate;
- `InTransaction` reads 1 for the IPM process during Activate (if it reads 0, the job's poll count is 0 and the IPM path row fails).

**Rule 1/2.**
- **Integration ACs:**
  - `--changes`: the test press area consumes `Press.Run`, the gate and the change item over HTTP; `OcuDocket.Api.Status` consumes `State` and `Config` for `startsFreshAt` and the state version.
  - Default run: after-start consumes the change item through `AfterInstall`.
- **Consumed-by:**
  - 1.13: "Demo visitor" as `Who` through `EnsureAccount`'s record; `startsFreshAt` for `ocu-demo-reset-info`; a test press;
  - 1.14: its comparison runs inside `Install()`, before `AfterInstall`;
  - 1.15: the signature test pins `Flow.Command`, `InstallOrder`, `CarriesHead`, `Press.Run`, `Gate` and `AfterInstall`;
  - Epics 2 and 3: the recompute and the reconcile marked `InstallOrder`; head objects marked `CarriesHead`; settings through `Reload`; the cube build inside the item;
  - Epic 10: the refusal while changes are stopped;
  - step 2a and Epic 11: Approve, Confirm and the minimum days through `Press.Run`; `LogEntry`; `ActionApplied` for the task marks;
  - Epic 18: `startsFreshAt`;
  - step 1 task 3: feed commands sent inside the production.
- **Consumes:**
  - 1.12: `Context`, `State`, `Config.Demo`, `Config.FreshAfter` and `Config.FreshCap`, `Clock.Now`;
  - 1.11: `ProductionItemDeclaration`, `Production`, `DataApi`, the credential, `CustomObjectDeclaration`;
  - 1.10: `Subclasses.Loaded`;
  - 1.9: `--ipm` and `remains`;
  - 1.3: `IsReady`, `ci/stack.sh`;
  - 1.2: `Area`, `ErrorWriter`, `CodedError`;
  - 1.1: `Installer`, `module.xml`, after-start.
- **Extend, don't copy:**
  - `Production` gains the start methods;
  - `ProductionItemDeclaration` serves both items, and `RoleDeclaration` the screen role (beside `AppRole`);
  - `Context.Reload` reuses `Load`;
  - `EnsureAccount` records the full name;
  - test commands use `ClassFixture` as `AreaTest` and `ProductionTest` do;
  - `--changes` follows `--adapter`'s copy and probes and the tier's helpers.

**Ledger inbox:** none.

## Verification

Export `TMPDIR` as the stage's session scratchpad. Make temporary folders with `mktemp -d "$TMPDIR/ocd.XXXXXX"`, and never remove them (Rule 22). Restore a mutated file with `cp` or `git checkout --`, then check `git status --short`.

A fresh tree:
```
idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-117-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"
```

**Commands** (each in its own foreground call with `timeout: 600000`; one test-runner call at a time):
- (loop) `bash ci/static-checks.sh`. Then, one call each: `bash ci/tests/package-files.test.sh`, `bash ci/tests/addendum.test.sh`, `bash ci/tests/layers.test.sh`, `bash ci/tests/clock.test.sh`. Expected: exit 0, and every mutant red.
- (loop) Slot A:
  1. `iris_server_info` (`server: "ocudocket-slot-a"`) reports 2026.1;
  2. `iris_doc_load` and `iris_doc_compile` of `src/OcuDocket` (`namespace: "SC"`) show no errors;
  3. one `iris_execute_tests` call each: `OcuDocket.Test.Store.StateTest`, `OcuDocket.Test.Core.ConfigTest`, `OcuDocket.Test.Ops.InstallerTest`.

  Never run `ChangesTest`, `AfterInstallTest`, installer steps, `AfterInstall` or production changes on the slot.
- (loop) A fresh tree, then `bash ci/install-tier.sh --tree "$D" --changes`. Expected: every check passes, and `ci/stack.sh ls` lists none of its stacks.
- (loop) A fresh tree, then `bash ci/install-tier.sh --tree "$D" --down`. Expected: pass; `RES unit` shows no failure, and the count equals the `Test` methods.
- (loop) A fresh tree, then `bash ci/install-tier.sh --tree "$D" --ipm clean`. Expected: pass.
- (once) One call each, each on a fresh tree: `--ipm manifest`, `--ipm other`, `--stack`, `--rules`, `--adapter`, `--screen`, `--no-bash`. Expected: pass.
- (once) Every other `ci/tests/*.test.sh`, one command per file. Expected: pass.

**Planned mutations** (Rule 19; record each as `mutation:` once observed):
- AC 1: `module.xml` keeps `:OcuDocket_App` on `/ocudocket`, then `package-files.test.sh` is red; the E-116 row removed, then `addendum.test.sh` is red.
- AC 2: `StartsFreshAt` ignores the cap, then `StateTest` is red on the cap branch; `Config.FullName` ignores the record, then `ConfigTest` is red; `AppRole` stays `%DB_SC:R`, then `InstallerTest` is red.
- AC 3: `ChangesItem` `PoolSize` 2, then `ChangesTest` is red on overlap; `Admits` always 1, then red on Not ready; `AfterInstall` without the `$TLevel` guard, then `AfterInstallTest` is red.
- AC 4:
  - `Press.Run` saves the record after the send, then `--changes` is red (`ZzApplied` refuses);
  - `Who` = `$USERNAME`, then red on "Sam";
  - `Changes` skips `State.Moved()`, then red on the change part;
  - refused presses counted, then red on `startsFreshAt`.
- AC 5: `ScheduleAfterInstall` starts no job, then `--ipm clean` is red on the job; the job skips its wait loop, then red on the poll count.
- AC 6: `ScreenRole` not declared (`MatchRoles` names a missing role), then `--screen` is red.

**Observed mutations** (Rule 19; each applied, run, seen red, reverted; the tree was byte-identical after):
- mutation: `module.xml` keeps `:OcuDocket_App` on `/ocudocket` -> `package-files.test.sh` red ("screen application MatchRoles is ':OcuDocket_App', not ':OcuDocket_Screen'").
- mutation: the E-116 row removed -> `addendum.test.sh` red ("E-116 is missing", in its mutant list).
- mutation: `StartsFreshAt` ignores the cap -> `StateTest` red on `TestStartsFreshAtTakesTheCapBranchWhenItIsEarlier` (slot A).
- mutation: `Config.FullName` ignores the record -> `ConfigTest` red on `TestAFullNameRecordWinsAndWithNoneTheNameIsEmpty` (slot A).
- mutation: `AppRole` stays `%DB_SC:R` -> `InstallerTest` red on `TestTheRoleDeclarationsNameWhatTheInstallerShares` (slot A).
- mutation: `ChangesItem` `PoolSize` 2 (set on a stack's configuration, two jobs) -> `ChangesTest` red on "never two at the same moment".
- mutation: `Changes.Admits` always 1 -> `ChangesTest` red on "not ready: a command of install order 0 is not admitted".
- mutation: `AfterInstall` without the `$TLevel` guard -> `AfterInstallTest` red on "it is refused" inside a transaction.
- mutation: `Store.Press.Begin` does not save the record before the send (the record cannot be opened by its `PressId`) -> `--changes` red (500 on every press, 12 checks).
- mutation: no `Press.Run` full-name lookup, so `Who` is the account name `sam` -> `--changes` red on "Who Sam" (4 checks).
- mutation: `Changes` skips `State.Moved()` -> `--changes` red on "the change part of the state version moved by one".
- mutation: refused presses counted -> `--changes` red on "not open: ... the press was not counted" (the row needed a pause before the refused press to see a later instant: added). The first run of this mutant passed, which is why the pause is there.
- mutation: `ScheduleAfterInstall` starts no job -> `--ipm clean` red on the step after the install ('RES after |', jobs '0').
- mutation: the job's wait loop runs zero times -> `--ipm clean` red on the same row.
- mutation: `ScreenRole` step off (the role is never made) -> `--screen` red: the stack's install does not complete.
- mutation: `Changes.Handle` ignores `Admits` (the production item restarted) -> `ChangesTest` red on `TestAnInstanceThatIsNotReadyRefusesACommandThatIsNotMarkedForTheInstall` (stack).
- mutation: `ScheduleAfterInstall` without the sibling-folder guard -> `--changes` red on "the full name record and the job's poll record".
- mutation: `EnsureAccount` does not call `RecordFullName` -> `--changes` red on the same check (`RES fullname` empty).

**QA additions** (QA stage, 2026-12-02; tests run on the throwaway stack `qa117`, torn down; `PressTest` on slot A):
- (QA) `src/OcuDocket/Test/Flow/PressTest.cls` (new; pure, runs on slot A): the channel values, `Store.Press.Begin`, `End` and `SetWho`.
- (QA) `src/OcuDocket/Test/Flow/ChangesTest.cls` (extended, 6 methods): press record before the command and ended only by the change item, counted at the press time, action flag, refused code and not counted, failed with no text and nothing moved, Who fallback to the installer's record then the account name.
- (QA) `src/OcuDocket/Test/Ops/AfterInstallTest.cls` (extended, 3 methods, 3 test commands made at run time): install-time commands sent once in list order, a failed or refused command stops the step and is named, a running change item is not started again.
- mutation: `Flow.Press.Run` ends the record itself right after the lookup -> `ChangesTest` red on `TestAPressRecordExistsBeforeItsCommandRunsAndOnlyTheChangeItemEndsIt` (stack).
- mutation: `Flow.Press.Run` never returns the refusal's code -> `ChangesTest` red on `TestARefusedPressReturnsItsCodeAndIsNeitherCountedNorMovesTheStateVersion` and `TestWhoFallsBack...` (stack).
- mutation: `Flow.Press.FindFullName` drops the installer's record -> `ChangesTest` red on `TestWhoFallsBackToTheInstallersRecordAndThenToTheAccountName` (stack). The `--changes` tier only reached the gate path (the record was killed there).
- mutation: `Changes.EndPress` counts the end instant, not the press instant -> `ChangesTest` red on `TestAPressIsCountedAtItsPressTimeAndNotAtItsEnd` (stack).
- mutation: `Changes.Handle` no longer zeroes `changed` unless applied -> `ChangesTest` red on the failed and the refused press tests (stack).
- mutation: `Changes.EndPress` records the action flag for any outcome -> `ChangesTest` red on `TestAnApplicationOfAnActionIsRecordedAndOfAnythingElseIsNot` (stack).
- mutation: `Installer.SendInstallCommands` goes on after a command that did not end applied -> `AfterInstallTest` red on `TestACommandThatDoesNotEndAppliedStopsTheStepAndIsNamed` (stack).
- mutation: `Installer.StartChanges` ignores a running item -> `AfterInstallTest` red on `TestAChangeItemThatRunsAlreadyIsNotStartedAgain` (stack).
- mutation: `Flow.Press.Channel` lower-cases the header -> `PressTest` red on `TestTheChannelIsScreenOrMcpFromTheHeaderElseApi` (slot A).

**Review additions** (code review, 2026-12-02; each mutation applied in a copy of the release tree on the throwaway stack `m117`, or restored from a scratch copy, so the working tree was not left changed):
- mutation: `AfterInstall` refuses a transaction only after it has sent the install-time commands (the status is still the refusal) -> `AfterInstallTest` red on `TestItIsRefusedInsideATransactionAndStartsNothing` ("the install-time command is not sent", "the transaction is still open"); "it is refused" stayed green, which is why the new assertions are there.
- mutation: `AfterInstallJob` without `If 'left Quit` -> `AfterInstallTest` red on `TestTheJobRunsNothingWhenTheInstallerStaysInItsTransaction` ("it sent no install-time command", "and recorded no step after the install").
- mutation: E-117 back to "215 methods in 32 classes" -> `addendum.test.sh` red ("E-117 lacks '229 methods in 33 classes'").

**Shared surfaces:**
- the roles `OcuDocket_App` and `OcuDocket_Screen` (`InstallerTest`, `package-files.test.sh`);
- `Install()`'s step order (`InstallerTest`);
- `module.xml` and the install job's steps (`package-files.test.sh`);
- the product's production configuration (9 items after an install; `ProductionTest` adds and removes its probe);
- `^OcuDocket.State`, with its new keys (`StateTest`, `StatusTest`, `StateVersionTest`, `check_envelope`'s `<rn>-0`);
- `^OcuDocket.Config` keys (`ConfigTest`);
- `OcuDocket_Store.Press` rows;
- the queue of `OcuDocket Changes` (tests leave it empty);
- `^OcuDocket.Test`;
- the `--ipm` nothing-remains list (12 to 14 lines);
- the addendum rows (`addendum.test.sh`);
- `OcuZzHead`, a permanent probe object on the `--changes` stack only;
- the machine's `ocd-*` count (one `changes` stack).

Every test added or changed passes on a fresh environment, in either order. Destructive checks (restores, roles, accounts, production changes, custom objects, the clock) run only on stacks that `ci/stack.sh` starts and the tier removes. On slot A only the three pure classes above run, and each puts back what it changed.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The change item `OcuDocket Changes` (one job) and the gate `OcuDocket Gate` are in the production. `OcuDocket.Flow.Command` is the command base, with `Outcome`, `Changes`, `Gate` and the `Press` helper. `OcuDocket.Store.Press` holds the press records. `State` counts press times and the action flag and works `startsFreshAt`, which `Status` now reports. `Context.Reload()`, `Config.RecordFullName`/`FullName`, the production's start methods, `Installer.AfterInstall` (with `StartChanges`, `SendInstallCommands`, `WaitListed`, `ScheduleAfterInstall`, `AfterInstallJob`), the Docker call in `after-start.cos`, the `OcuDocket_Screen` role (`/ocudocket` moves to it) and `OcuDocket_App` at `%DB_SC:RW` are in. `Who` follows the lead's AD-16 ruling: the press helper sends `OcuDocket.Flow.FullNameLookup` through the gate (the change item reads the full name from the security tables) and falls back to the installer's record. `ci/install-tier.sh --changes` is new; the default run and `--ipm` have the new rows; the addendum holds E-115 to E-117. No intent gap: the item and its job survived the capture's restart and a restore, the API sent through the gate with `%DB_SC:RW` and no `%Ens_*` resource, and `InTransaction` read above 0 during IPM's install.

**Files changed.**
- `src/OcuDocket/Flow/{Command,Outcome,Changes,Gate,Press,FullNameLookup}.cls`, `Store/Press.cls`, `Ops/{ChangesItem,GateItem,ScreenRole}.cls`: new.
- `Store/State.cls`, `Api/Status.cls`, `Core/{Context,Config}.cls`, `Product/Production.cls`, `Ops/{AppRole,CustomObjectDeclaration,Installer}.cls`: extended.
- `Test/Flow/ChangesTest.cls`, `Test/Ops/AfterInstallTest.cls`: new; `StateTest`, `ConfigTest`, `ContextTest`, `StatusTest`, `InstallerTest`: extended.
- `module.xml`, `docker/after-start.cos`, `ci/install-tier.sh`, `.github/workflows/ci.yml`, `ci/tests/{package-files,addendum}.test.sh`, `addendum.md`: the screen's role, the Docker step, the `--changes` tier and its rows.

**Review.** 48 findings (high 0, medium 7, low 39, false 2). Patched: the job running the step after its polls ran out in the transaction; `Moved()` failing an applied command; the Docker-path guard, the full-name record and the not-ready refusal now pinned by `--changes` and `ChangesTest` with recorded mutations; a vacuous assertion in `ContextTest`; a one-shot job count read; addendum wording. Patched entries by verdict: medium 5, low 4. Deferred: 1 (the Docker `RESULT FAILED` path, medium). Every rejected finding and its reason is in the Review Triage Log.

**Follow-up review recommended: true.** Unverified risk: two or more medium entries were patched after the layers ran, among them the job's exhausted-poll guard (`AfterInstallJob`) and the new `ChangesTest` method that holds the stack's ready marker away; the tiers ran green, but no second review layer saw the patched code.

**Verification.** `ci/static-checks.sh` and all 20 `ci/tests/*.test.sh` pass. Slot A: `StateTest` 11, `ConfigTest` 24, `InstallerTest` 10, all pass. Install tier, each on a fresh tree, no stack left: `--changes` (30 checks, `changes_seconds` 68), the default run with `--down` (94 checks, 215 methods in 32 classes), `--ipm clean` (polls 1), `--ipm manifest`, `--ipm other`, `--stack`, `--rules`, `--adapter`, `--screen` pass. `--no-bash` skipped by the tier: the default port 52773 is taken on this host by another instance, which was left alone. Mutations are recorded under `## Verification`.

**Residual risks.** The IPM path's "polled at least once" row rests on the job starting inside IPM's transaction (measured 1 on every run). The Docker `RESULT FAILED` path for a failing step is deferred. A direct `Installer.Install()` with no transaction and no sibling folder starts nothing (decided in-stage).
