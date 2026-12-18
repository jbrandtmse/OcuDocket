---
title: "Story 1.12: One command at a time: the context, the clock, the change item's groundwork (configuration, clock scan, instance state, state version)"
type: 'feature'
created: '2026-12-01'
status: 'done'
baseline_revision: 'cbd3f3e1cbd209d28dad1f9a61676ae82c90f79d'
baseline_commit: 'cbd3f3e1cbd209d28dad1f9a61676ae82c90f79d'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Nothing in OcuDocket can change state while the instance runs. There is no change item, no command base class, no press record and no instance state. The state version's change number is a literal 0, and the status call hard-codes `startsFreshAt` null and `changesStopped` false. Each request reads the as-of date on its own, and there is no context. The clock has one method but no CI check guards it. `Config` does not read the demo setting, the two restore intervals or the weather values. `ci/stack.sh session` can cut its output short on macOS (DW-30).

**Approach:**
- `Config` grows the new values, recorded at install like the as-of date.
- A request or a command loads one `Context` (dataset, as-of date, horizon, settings). The router loads it once per request, and the envelope reads its as-of date from it.
- `ci/clock.py` scans for clock reads, and `Clock.Now()` gets a test offset.
- Two production items:
  - the change item `OcuDocket Changes`, a business operation with one job, which runs each `OcuDocket.Flow.Command` subclass's own `Run`;
  - an adapterless gate, `OcuDocket Gate`, through which code outside the production sends commands.
- The press helper writes a press record before anything else. The change item writes the outcome on it.
- `OcuDocket.Store.State` holds the change number, the counting press times, the changes-stopped flag and the action-applied flag. `Status` reports from it.
- After IPM's transaction has ended, one installer step starts the item, sends the commands marked install-time, and waits for every candidate to be listed.
- A new install-tier mode, `--changes`, proves all of this on a stack. The addendum records the measurements from E-115.

## Boundaries & Constraints

**Always:**
- **Configuration (AR-10, AD-17).**
  - `OcuDocket.Core.Config` stays the only reader of `OCUDOCKET_*` values.
  - New values:

    | Variable | Default |
    | --- | --- |
    | `OCUDOCKET_DEMO` | `0`; `1` turns the demo setting on |
    | `OCUDOCKET_FRESH_AFTER` | 5 minutes |
    | `OCUDOCKET_FRESH_CAP` | 30 minutes |
    | `OCUDOCKET_WEATHER_MINUTES` | 10 minutes |
    | `OCUDOCKET_WEATHER_SOURCE` | empty (`Parameter DefaultWeatherSource`). Step 1 task 3 sets the address once the spine's Confirm row on the weather source's terms has passed |

  - `Config.Record()` validates each value and records it in `^OcuDocket.Config` (`demo`, `freshAfter`, `freshCap`, `weatherMinutes`, `weatherSource`).
    - A value that is not valid stops the install with a plain message, and nothing is recorded (the same pattern as `OCUDOCKET_AS_OF`).
    - A valid demo value is `0` or `1`. A valid minutes value is a whole number of 1 or more.
  - The readers `Demo()`, `FreshAfter()`, `FreshCap()`, `WeatherMinutes()` and `WeatherSource()` return the recorded value, else the configured value, else the default.
  - The default as-of date is the `snapshotDate` of the dataset's manifest, read through `OcuDocket.Product.Dataset.Manifest`. `Parameter DefaultAsOf` is used only when no manifest can be read.
  - On the IPM path no environment value is set, so the defaults apply.
- **Context (AD-3).**
  - `OcuDocket.Core.Context` holds `Dataset`, `AsOf`, `Horizon` (the manifest's `horizon`) and `Settings`, a `%DynamicObject` of uid → `settingValue`.
  - The settings are read by SQL from `SC_Data.OcuSetting`, with a form that the API account's privileges allow (embedded SQL or `%ExecDirectNoPriv`).
  - `Context.Load(.context) As %Status` loads all four. `Reload()` loads them again in place.
  - The router loads one context per request (a `New`ed `%`-variable). `Area.Context()` returns it, and loads one only when the router did not (direct calls in tests).
  - `Envelope.Wrap(data, context)` takes `asOf`, `asOfText` and `dataset` from the context.
  - The change item loads one context per command and passes it to `Run`.
  - Nothing computed from the dataset reads the clock.
- **Clock.**
  - `Clock.Now()` stays the one clock read. It adds the whole seconds in `^OcuDocket.Clock("testOffset")` when that node exists. Only tests set it, and they kill it afterwards.
  - `ci/clock.py check` runs in `ci/static-checks.sh`. It fails, naming `file:line`, on:
    - **ObjectScript clock reads** under `src/` and in `docker/*.cos`: `$ZTimeStamp`, `$ZTS`, `$Horolog`, `$H` as a whole token, `$ZHorolog`, `$ZH`, `$NOW`, `%Library.UTC` `Now*`, `%PosixTime` `CurrentTimeStamp`, `$SYSTEM.SYS.TimeStamp`, and SQL `CURRENT_TIMESTAMP`, `CURRENT_DATE`, `CURRENT_TIME`, `GETDATE`, `GETUTCDATE`, `NOW(` and `SYSDATE`.
    - **Python clock reads** in `python/**/*.py` and in `[ Language = python ]` method bodies: calls to `time`/`time_ns`/`monotonic`/`perf_counter`/`localtime`/`gmtime`/`ctime` of `time`, and `datetime.now`/`utcnow`/`today` and `date.today`.
    - **Calls of `OcuDocket.Core.Clock`** from `python/ocudocket/`, `src/OcuDocket/Rules/` or `src/OcuDocket/BI/`.
  - The scan exempts exactly two files: `src/OcuDocket/Core/Clock.cls`, and `src/OcuDocket/Test/Core/ClockTest.cls`, whose reference reads are the method's own positive control.
- **Commands (AD-10, AD-2).**
  - `OcuDocket.Flow.Command` is abstract and extends `Ens.Request`. It has:
    - `Parameter Step`;
    - `Parameter InstallOrder As INTEGER = 0`, the install-time convention: a command with a value of 1 or more is sent by the installer, in ascending order, then by class name;
    - `Parameter Action As BOOLEAN = 0`: an applied press of such a command records that an action was applied;
    - property `PressId`, empty for a command that is not a press (feeds, reconciles);
    - abstract `Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status`.
  - `Run` returns one of three things: OK (applied); a status from `CodedError` with a code from `contract/codes.json` (refused with that code); or any other error (failed).
  - The commands are found by the one subclass query and are step-filtered.
- **The change item and the gate.**
  - **Change item.** `OcuDocket.Flow.Changes` (`Ens.BusinessOperation`, no adapter) is declared as `OcuDocket Changes` with `PoolSize` 1 and `Enabled` 0. For each command, in queue order, it does the following:
    1. Loads a context.
    2. Refuses with `not-open`, without running it, a command that is not install-time while `SavedCopy.IsReady()` is false (AD-17: no command runs before the installer's first recompute). The decision is a pure class method, `Changes.Admits(command, ready) As %Boolean`, which the item calls with `SavedCopy.IsReady()`.
    3. Calls `Run`. An exception counts as failed.
    4. On applied with `changed`, calls `State.Moved()`.
    5. For a press: writes the outcome on the record. Applied and failed presses are counted (`State.Counted(pressedAt)`). An applied `Action` press records `State.RecordActionApplied()`.
    6. Answers `OcuDocket.Flow.Outcome` (`Ens.Response`: outcome, code, changed).
    7. Logs a failure's status to the event log only, so the product's or IRIS's text never reaches a caller.
  - **Gate.** `OcuDocket.Flow.Gate` (`Ens.BusinessService`, no adapter) is declared as `OcuDocket Gate` with `PoolSize` 0. `Gate.Send(command, .outcome, timeout)` and `Gate.Queue(command)` are the only ways that code outside the production sends a command (`Ens.Director.CreateBusinessService`, then a synchronous or asynchronous send to `OcuDocket Changes`).
  - Both declarations extend `ProductionItemDeclaration` (1.11). Every call to `Ens.Director` lives in `OcuDocket.Product.Production` (AD-8).
- **Press records (AD-10, AD-16).**
  - `OcuDocket.Store.Press` (`%Persistent`) holds:
    - `Who`: the account's full name, else its name;
    - `Channel`: `screen` or `mcp` from `X-OcuDocket-Channel`, and `API` for any other value or none;
    - `Command`: the class name;
    - `RestsOn`: JSON, `{uid, amountShown}` or `{oldValue}`;
    - `StatedEffect`;
    - `PressedAt`: `Clock.Now()`;
    - `Outcome`: empty, `applied`, `failed` or `refused`;
    - `Code`;
    - `LogEntry`: the id of the decision-log entry, empty until Step 2a's log exists;
    - `EndedAt`.
  - `OcuDocket.Flow.Press.Run(command, restsOn, statedEffect, .press) As %Status`, the one press helper, does three things:
    1. It writes and saves the record before anything else, reading who and the channel once.
    2. It sets `command.PressId` and sends the command with `Gate.Send`, waiting up to 120 s.
    3. It reopens the record and returns it. A refused outcome is returned as the `CodedError` status of its code, and no outcome within the wait as `internal`.
  - The API answers from the record. Only the change item writes `Outcome`, `Code`, `LogEntry` and `EndedAt`.
  - The test press area answers as follows: applied, in the envelope with the record's outcome; refused, with its code; failed, as `internal`. Step 2a defines the real answer for a failed press.
- **Instance state (AD-13, AD-14, AD-12).**
  - `OcuDocket.Store.State` is the only writer of `^OcuDocket.State`. Its methods:
    - `ChangeNumber()`, `Moved()`;
    - `Counted(at)`, `FirstPressAt()`, `LatestPressAt()`;
    - `StopChanges()`, `ChangesStopped()`;
    - `RecordActionApplied()`, `ActionApplied()`.
  - The state lives in the SC database, so a restore brings back the saved copy's state: no counting press, and changes not stopped.
  - `StateVersion.Current()` is `<resetNumber>-<State.ChangeNumber()>`.
  - In `Status.Get()`:
    - `changesStopped` is `State.ChangesStopped()`.
    - `startsFreshAt` is null when `Config.Demo()` is off or there is no counting press. Otherwise it is the earlier of `LatestPressAt + FreshAfter` and `FirstPressAt + FreshCap`, ISO 8601 UTC with `Z`, worked from the stored times with no clock read.
- **After the install (AD-12, AD-17, AD-7).** `OcuDocket.Ops.Installer.AfterInstall() As %Status` is the one post-transaction step.
  - **Refusals before anything starts:**
    - while `$TLevel > 0`;
    - when `Config.InstallEnded()` is empty;
    - when the product's production is not running.
  - **In order:**
    1. Enable the item. This is `EnableConfigItem` with an update, or `UpdateProduction` when the item is already enabled.
    2. Wait until the item's job runs.
    3. Send every loaded install-time command with `Gate.Send`, one after another. A command that does not end applied stops the step, naming it.
    4. Wait until no record of any object whose custom-object declaration sets the new `Parameter CarriesHead = 1` has state `open` or `confirmed` and an empty `listedAt`.
  - **The wait:** it polls every 5 s for up to 600 s. A record with state `failed`, or the time running out, stops the step with a plain message. The message names the object and the check, and says to start again on a new volume.
  - **Nothing to send or wait for:** it passes at once, and its report line says so.
  - **Parts:** it is made of `StartChanges()`, `SendInstallCommands(.report)` and `WaitListed(timeout, .report)`, each callable alone so that tests can run one part.
  - **Output and record:** it writes `STEP ...` report lines to the current device, and records the outcome and lines in `^OcuDocket.Config("afterInstall")`, keyed to the `installEnded` value it ran for. It runs once for each installer run.
  - **Docker path:** `docker/after-start.cos` calls it right after the package load, before the capture. A failure is `RESULT FAILED <message>`.
  - **IPM path:** `Install()` (before `RecordInstallEnded`) takes `Lock +^OcuDocket.AfterInstall`. Inside the transaction the unlock is deferred, so the lock stays held. It then starts a background `Job` that acquires the lock only after the transaction ends and then calls `AfterInstall()`. After a rollback the job finds no `installEnded` and does nothing. The Docker path, where the sibling folder exists, starts no job.
- **Roles (AD-16, U-9).**
  - `OcuDocket_App` becomes `%DB_SC:RW`, because the API writes press records and enqueues commands.
  - The anonymous `/ocudocket` application moves to a new role, `OcuDocket_Screen` (`%DB_SC:R`, declaration `OcuDocket.Ops.ScreenRole`, step `0`, rank 1). `module.xml`'s `MatchRoles` for `/ocudocket` changes to `:OcuDocket_Screen`.
  - `OcuDocket_User` keeps exactly `OcuDocket_Api:U,%Ens_Portal:U`.
- **Tests.**
  - Test-only commands, areas and head objects are made at run time (`ClassFixture`), or written into a tree copy by `--changes`. None is committed.
  - Instance tests run only on `ci/stack.sh` stacks. Tests that change `^OcuDocket.Config` or `^OcuDocket.State` save them first and put them back after.
- **DW-30:** both `tr -d '\r'` calls on IRIS session output in `ci/stack.sh`, `session` (:318) and the bare ready probe (:407), run under `LC_ALL=C`.

**Never:**
- an edit to the product's production class, `SaveToClass`, or a production item started inside IPM's transaction;
- giving `OcuDocket_User` any new resource;
- a committed test-only command, area, head object or declaration;
- a password or the credential in any output, log, press record or answer;
- an edit to `contract/` (no new operation: `generators.test.mjs` pins four client methods), to the root `README.md`, to `release/steps`, to `irislib/` or to `irissys/`;
- the cube build inside the change item, the recompute, the reconcile, the executor, the decision log, or a refusal while changes are stopped (that is Epic 10's; this story adds only the flag);
- the demo setting's effects (1.13).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Config defaults | No `OCUDOCKET_` value | As-of = the manifest's `snapshotDate` (`2026-12-11`), demo off, fresh 5/30, weather 10 min, source empty | none |
| Config invalid | `OCUDOCKET_FRESH_CAP=0` or `OCUDOCKET_DEMO=yes` | Install stops, plain message naming the variable; nothing recorded | `%Status` |
| Weather stand-in | Stack `up --env OCUDOCKET_WEATHER_SOURCE=http://127.0.0.1:9/zz` | `Config.WeatherSource()` answers that address; `WeatherMinutes()` 10 | none |
| One context | Test area route reads `Area.Context()` twice | Same object; envelope `asOf` = the context's | none |
| Setting reload | Test command writes `minimum-days` = 14 through `DataApi`, then `Reload()` | The context it holds says 14 (value restored after) | failed press if the write fails |
| Clock moved | `testOffset` = 86400 | `Clock.Now()` moves ≥ 86,399 s; envelope `asOf` and a test-only figure from the dataset at the context's as-of date are unchanged | none |
| Clock scan | `$ZTimeStamp` in `Api/`, `datetime.now()` in `python/ocudocket`, `Clock` called from `Rules/` | `ci/clock.py check` fails naming each `file:line`; the repository passes | exit 1 |
| Queue order | 5 test commands queued at once through `Gate.Queue`, each `Hang 0.2` | Ran 1..5 in queue order, never two at once | none |
| Press applied | HTTP as `sam`, header `screen`, test press command | 200 from the record; record: Who `Sam`, Channel `screen`, command, rests-on, effect, `applied`; state version change part +1 | none |
| Channel values | Header `mcp`; `bogus`; none | `mcp`; `API`; `API` | none |
| Who without full name | Account `ocdzzpress` with `OcuDocket_User` and no full name | Who `ocdzzpress` | none |
| Not open | Test press whose rests-on no longer holds | 409 `{code:"not-open"}`; record `refused`/`not-open`; change number unchanged; not counted | `CodedError` |
| Failed | Test press whose `Run` fails | Record `failed`; counted; the test area answers `internal`, with no failure text | `internal` |
| Not a press | Test feed command through `Gate.Send` | No press record; change number moves if it changed | none |
| Not ready | Non-install command while `IsReady()` is false | Refused `not-open`, not run | none |
| Starts fresh | Demo on, after 5, cap 30; presses applied, failed, refused | `startsFreshAt` = min(latest counting + 5 min, first counting + 30 min); refused is ignored. With cap 1, the cap branch wins | none |
| Nothing due | Demo on and no counting press; or demo off with presses | `startsFreshAt` null | none |
| Changes stopped | `State.StopChanges()`, then `ci/stack.sh restore` | Status `changesStopped` true, then false; press records and counted times gone | none |
| Action applied | Applied test press with `Action` 1 | `State.ActionApplied()` 1; a refused one leaves it | none |
| After install, marked | `--changes` probes: head object `OcuZzHead` (`CarriesHead` 1), `ZzWrite` (order 1: writes an open head record), `ZzList` (order 2: sets `listedAt`) | Install passes; report shows both sent in order and the wait passed; item job running | none |
| After install, none | Shipped tree | Report line says no install-time command and no head object, passes at once | none |
| Candidate failed | `AfterInstall`'s wait on `OcuZzHead` holding a `failed` record (unit test, short timeout argument) | Stop message naming `OcuZzHead`, the check, and "a new volume" | `%Status` |
| In a transaction | `AfterInstall()` called inside `TSTART` | Refused; nothing enabled or sent | `%Status` |
| IPM path | `--ipm clean` | After the README blocks: `afterInstall` recorded as passed, `OcuDocket Changes` job running | n/a |
| IPM refused | `--ipm manifest`, `--ipm other` | No `OcuDocket *` item in the production configuration, no OcuDocket job, nothing of the 1.11 lists | n/a |
| After restore | `ci/stack.sh restore` on the `--changes` stack | `OcuDocket Changes` job running; a press applies; state version `<new reset number>-<capture's change number>` | none |
| Integration | `OcuDocket.Api.Status` (consumer) reads `State` and `Config` | The HTTP status call shows `changesStopped` true after `StopChanges()` and a non-null `startsFreshAt` under demo after a counting press | none |
| DW-30 | `session` output with byte `\377` then `next`, `LC_ALL=en_US.UTF-8`, fake docker | Both survive | none |


**Scope (lead split ruling, 2026-12-02, decide under product default 4):** Story 1.12 was split. THIS story keeps: DW-30 (`ci/stack.sh` `tr` under `LC_ALL=C`), the clock (`Clock.Now()` with its test offset and the `ci/clock.py` scan), `Config` (every `OCUDOCKET_` value, defaults, recording at install), `Context` (loaded once per request in the router; once per command is Story 1.17's), `OcuDocket.Store.State` (reset number, change number moved here by a test hook, the changes-stopped flag cleared by a restore) and the status call's `changesStopped` and state version. Everything about commands moves to the new Story 1.17 (`1-17-one-command-at-a-time-the-change-item-the-command-base-press`): `OcuDocket.Flow.Command`, the change item `OcuDocket Changes` and any gate item, the press helper and press records, the demo's `startsFreshAt` from presses, the applied-since-copy flag, `Installer.AfterInstall()` and the IPM background job, the role and `module.xml` changes, the `--changes` mode, the `--ipm` additions and the addendum rows they need. Re-plan to this scope only; read the amended Story 1.12 and new Story 1.17 blocks in `epics.md`.
</intent-contract>

**Scope of this plan.** The intent's **Scope** paragraph governs: everything below plans only what it keeps. Of the intent's Always clauses, this story builds Configuration, Context (per request only), Clock, Instance state (change number and changes-stopped flag only), the status call's `changesStopped` and state version, and DW-30. Of the matrix, it verifies Config defaults, Config invalid, Weather stand-in, One context, Clock moved, Clock scan, Changes stopped (the flag and the restore only), Integration (the `changesStopped` and state version parts only) and DW-30. Everything else in the intent block is Story 1.17's (see Design Notes, "Moved to Story 1.17").

## Code Map

**Core and API (extend):**
- `src/OcuDocket/Core/Config.cls`: `Env` :22, `AsOf` :29 (falls back to `Parameter DefaultAsOf` :7), `Record` :115-131 (the validate-then-record pattern for the new values), `IsDate` :147. `RecordInstallEnded` :134 calls `Clock.Now()`.
- `src/OcuDocket/Core/Clock.cls:6-9`: `Now()` = `$ZDateTime($ZTimeStamp,3,1,0)` with `T` and `Z`. Add the offset as whole seconds before the format, so a day boundary is crossed correctly.
- `src/OcuDocket/Core/StateVersion.cls:8`: change number literal `0`; the reset number stays `SavedCopy.ResetNumber()` (sibling folder, AD-14).
- `src/OcuDocket/Api/Status.cls:22-37`: `changesStopped` hard-coded at :33; `startsFreshAt` at :32 stays null (1.17). Update the doc comment at :22-23.
- `src/OcuDocket/Api/Envelope.cls:6-16`: reads `Config.AsOf()`/`Config.Dataset()`. Becomes `Wrap(data, context)`. Only callers: `Area.Reply` :24 and `Test/Api/EnvelopeTest.cls:26,33`.
- `src/OcuDocket/Api/Area.cls`: `Reply` :24 passes `..Context()`. Add `Context()`.
- `src/OcuDocket/Api/Router.cls:23-41` `OnPreDispatch`: after `Resolve` succeeds (:26-27) and before `DispatchRequest` (:30), `New` the context variable and load it; a failed load answers `internal` through `ErrorWriter`.
- `src/OcuDocket/Product/Dataset.cls`: `Manifest(id, .manifest)` :43 (reuse, do not copy); manifest keys `snapshotDate`, `horizon` (`data/supplied/manifest.json:3-4`).
- `src/OcuDocket/Core/SavedCopy.cls`: `ResetNumber()` :53 (unchanged).
- `SC_Data.OcuSetting` (columns `uid`, `settingValue`; 1.11): read with `%SQL.Statement.%ExecDirectNoPriv` (exists in `irislib/%SQL/Statement.cls`), because the API process runs as `sam` with no SQL privilege on the table; `%DB_SC:R` from `OcuDocket_App` covers the data. Slot A has no such table (no package installed).
- Slot A facts (earlier plan, still valid): the SC globals live in database `SC`, so `^OcuDocket.State` is inside the saved copy and a restore brings back the capture's state.

**Tests (extend):**
- `src/OcuDocket/Test/Core/ConfigEnv.cls`: the env double; reuse it for every new value.
- `src/OcuDocket/Test/Core/ConfigTest.cls`: save/restore of `^OcuDocket.Config` at :7-21; the refusal pattern at :71 and :154.
- `src/OcuDocket/Test/Core/ClockTest.cls:14-33`: its `$ZTimeStamp` reads are the positive control (scan-exempt file).
- `src/OcuDocket/Test/Api/AreaTest.cls:11-68`: run-time areas with `ClassFixture` and save/restore of `^OcuDocket.Config`; :196 calls `Area.Reply` directly.
- `src/OcuDocket/Test/Api/Capture.cls:55` `Dispatch`: goes through the router (no change needed in this story).
- Pins that change: `StatusTest.cls:33-39` (`changesStopped`), `StateVersionTest.cls:5-8`, `EnvelopeTest.cls:24-38`.
- Clock reads to remove so the scan passes: `Test/Product/DataApiTest.cls:115,123` (`$ZHorolog` deadline of 240 s), `Test/Ops/InstallerTest.cls:83,157` (`$ZHorolog` in temporary folder names).
- `docker/ipm/zpm-0.10.10.xml` holds `$zhorolog` but is third-party and outside the scan (only `docker/*.cos`).

**CI:**
- `ci/layers.py`: `files()` :49, `text_of` :70, `line_of` :78, `python_methods` :82, `check()` :204; `ci/steps.py:21-22` shows how a sibling scan imports them.
- `ci/static-checks.sh:193-195` (section 7): add the clock line after :195 and a header bullet after :24.
- `ci/tests/layers.test.sh:26-54`: the copy-and-mutant pattern; `ci/tests/static-checks.test.sh:108-109`: add a clock mutant.
- `ci/stack.sh:318` (`session`) and `:407` (bare ready probe): DW-30. `ci/tests/stack-sh.test.sh`: fake docker echoes stdin (:105-111), `run_stack` :170, session case :465.
- `ci/install-tier.sh`: `--stack` mode header :39-44; its first `up` :569; its restore block :683-691 (`rn2` from :665); `session --dir "$sdir" SC` pattern :642; `check_envelope` :1825-1850 keeps `<rn>-0` and `changesStopped` false (nothing at install moves or stops anything in this story); unit runner :2005-2036 runs every `OcuDocket.Test.*Test` class.

## Tasks & Acceptance

**Execution** (in dependency order):

1. `ci/stack.sh` -- run both `tr -d '\r'` calls (:318, :407) as `LC_ALL=C tr -d '\r'`. `ci/tests/stack-sh.test.sh` -- add a session case: fake docker output holding byte `\377` and then a line `next`, run with `LC_ALL=en_US.UTF-8`; both survive (DW-30).
2. `ci/clock.py` (new) -- `check [root]`, one PASS/FAIL line per rule, exit 1 on any FAIL, each failure naming `file:line`; imports `files`, `text_of`, `line_of`, `python_methods` from `ci/layers.py`. Rules and scope exactly as the intent's Clock clause, with these handling rules: ObjectScript `$` clock functions match only outside strings and comments (`//`, `///`, `;`, `#;`, `/* */`; strings `"..."` with `""`); SQL clock words match in code and inside strings (dynamic SQL lives in strings) but not in comments; `$H` matches as a whole token (not `$HALT`); Python reads are found by AST (calls of `time.<name>`, `datetime.now/utcnow/today`, `date.today`, including after `from time import time`). `ci/static-checks.sh` -- run it in section 7 with a header bullet. `ci/tests/clock.test.sh` (new) -- copy the tree; the clean copy passes; each mutant fails naming its file: `$ZTimeStamp` in an `Api` class, `$H` in a `Core` class, `CURRENT_TIMESTAMP` in a dynamic SQL string in a `Product` class, `time.time()` and `datetime.now()` in `python/ocudocket`, a `[ Language = python ]` method calling `datetime.now`, and a `Clock.Now()` call in `Rules/` and in `BI/`; green cases: `Clock.Now()` from `Api/`, `$HALT`, and `$Horolog` inside a comment and inside a string. `ci/tests/static-checks.test.sh` -- one clock mutant.
3. `src/OcuDocket/Core/Clock.cls` -- add the whole seconds in `^OcuDocket.Clock("testOffset")` when the node exists; doc comment says only tests set it. `src/OcuDocket/Test/Core/ClockTest.cls` -- a method that sets the offset to 86400, checks `Now()` moved by at least 86,399 s against a reference read, and puts the global back. `src/OcuDocket/Test/Product/DataApiTest.cls` -- replace the `$ZHorolog` deadline with an iteration count of `Hang 0.2` (1200 tries). `src/OcuDocket/Test/Ops/InstallerTest.cls` -- build the temporary names from `$Job` and `$System.Util.CreateGUID()`.
4. `src/OcuDocket/Core/Config.cls` -- the five new values per the intent's Configuration clause: `Record()` validates every value before recording any (`OCUDOCKET_DEMO` `0` or `1`; the three minute values whole numbers of 1 or more; `OCUDOCKET_WEATHER_SOURCE` empty or starting `http://` or `https://`), each refusal a plain message naming the variable (wording under Design Notes), then records `demo`, `freshAfter`, `freshCap`, `weatherMinutes`, `weatherSource`. Readers `Demo()`, `FreshAfter()`, `FreshCap()`, `WeatherMinutes()`, `WeatherSource()`: recorded, else configured, else default. `AsOf()`'s default becomes the manifest's `snapshotDate` for `Dataset()`, read through `Dataset.Manifest`, else `Parameter DefaultAsOf`. `src/OcuDocket/Test/Core/ConfigTest.cls` -- defaults (through `ConfigEnv`), each invalid value refused with nothing recorded, the recorded value beating the configured one.
5. `src/OcuDocket/Core/Context.cls` (new, `%RegisteredObject`) -- properties `Dataset`, `AsOf`, `Horizon`, `Settings` (`%DynamicObject` uid → `settingValue`); `ClassMethod Load(Output context) As %Status` fills all four from `Config.Dataset()`, `Config.AsOf()`, the manifest's `horizon`, and `SC_Data.OcuSetting` by `%ExecDirectNoPriv`; a manifest or SQL failure is an error status. `src/OcuDocket/Api/Router.cls` -- load one per request into a `New`ed `%`-variable after the area resolves; a failed load answers `internal`. `src/OcuDocket/Api/Area.cls` -- `Context()` returns the router's context, else loads a fresh one each call (never cached outside a request); `Reply` passes it to `Wrap`. `src/OcuDocket/Api/Envelope.cls` -- `Wrap(data, context)` takes `asOf`, `asOfText` and `dataset` from the context. `src/OcuDocket/Test/Api/EnvelopeTest.cls` -- pass a context whose `AsOf`/`Dataset` differ from `^OcuDocket.Config`; the envelope carries the context's.
6. `src/OcuDocket/Store/State.cls` (new) -- the only writer of `^OcuDocket.State`: `ChangeNumber()` (0 when unset), `Moved()` (`$Increment`), `StopChanges()`, `ChangesStopped()` (0 when unset). `src/OcuDocket/Core/StateVersion.cls` -- `<SavedCopy.ResetNumber()>-<State.ChangeNumber()>`. `src/OcuDocket/Api/Status.cls` -- `changesStopped` from `State.ChangesStopped()` as a JSON boolean. `src/OcuDocket/Test/Store/StateTest.cls` (new; pure, saves and restores `^OcuDocket.State`) -- unset reads 0; `Moved` adds 1 and `StateVersion.Current()` and `Status.Get().stateVersion` follow; `StopChanges` makes `Status.Get().changesStopped` true. Update `StatusTest` (:33-39: `startsFreshAt` null, `changesStopped` follows the state) and `StateVersionTest` (the change part is `State.ChangeNumber()`).
7. `src/OcuDocket/Test/Core/ContextTest.cls` (new; stacks only; makes its test area with `ClassFixture` and removes it; saves and restores `^OcuDocket.Config` and `^OcuDocket.Clock`) -- (a) Load: `Dataset` `supplied`, `AsOf` the recorded date, `Horizon` `2027-01-31`, `Settings."minimum-days"` `21`; (b) the manifest default: with no recorded as-of date and the env double naming a temporary dataset folder under `Config.PackageFolder()` holding a copy of the supplied manifest with `snapshotDate` `2026-12-14` (so `Dataset.Manifest` accepts it), `Config.AsOf()` is `2026-12-14` (folder removed after); (c) One context: through `Capture.Dispatch`, a test area route reads `Area.Context()` twice and replies whether both are the same object and its `AsOf`; same object, envelope `asOf` equal; (d) Clock moved: dispatch `/v1/status` and a test area route that replies the count of `SC_Data.SupplyShipment` rows with `estimatedTimeOfArrival` on or before the context's as-of date; set `testOffset` to 86400; dispatch both again; `serverTime` moved by at least 86,399 s (positive control) while envelope `asOf` and the count are identical.
8. `ci/install-tier.sh` (`--stack` mode, header updated) -- (a) the first `up` (:569) passes `--env OCUDOCKET_WEATHER_SOURCE=http://127.0.0.1:9/zz --env OCUDOCKET_FRESH_AFTER=7`; after it, a session prints `Config.WeatherSource()`, `WeatherMinutes()` and `FreshAfter()`: the address, `10`, `7`. (b) In the restore block, before the restore: read the change part, run `State.Moved()` and `State.StopChanges()` in a session; the HTTP status call shows `changesStopped` true and the change part plus 1. After the restore: `changesStopped` false, the change part equal to the value read before the hooks, and the reset number plus 1 (existing check). No secret is printed.

**Acceptance Criteria:**
- Given the repository, when `ci/static-checks.sh`, `ci/tests/clock.test.sh` and `ci/tests/static-checks.test.sh` run, then they pass, and every clock-scan mutant fails naming its `file:line` while every green case stays green.
- Given a fake docker and `LC_ALL=en_US.UTF-8` on macOS, when `ci/tests/stack-sh.test.sh` runs, then the DW-30 case passes, and it goes red with `LC_ALL=C` removed from :318.
- Given slot A, when `ConfigTest`, `ClockTest`, `StateTest`, `StateVersionTest` and `EnvelopeTest` run, one call each, then all pass; `StatusTest` (it needs the `ocudocket` Python package, which slot A lacks) passes in the install tier's default run. [AMENDED 2026-12-02, lead, Rule 5 apply-and-report after code review]
- Given a stack installed by the install tier's default run, when the unit runner executes every `OcuDocket.Test.*Test` class, then all pass including `ContextTest` and `StateTest`, the method count equals the `Test` methods, and `check_envelope` still passes on the token and Basic status calls.
- Given `ci/install-tier.sh --stack`, when it runs, then the stack started with only `--env` values answers the weather address, `10` and `7`; and the HTTP status call (consumer `OcuDocket.Api.Status`, reading `OcuDocket.Store.State`) shows `changesStopped` true and the change number moved after the hooks, then `changesStopped` false and the earlier change number after `ci/stack.sh restore` (Integration AC).
- Given fresh trees, when `--ipm clean`, `--rules`, `--adapter` and `--screen` run, then each passes (the defaults apply on the IPM path and every API answer goes through the per-request context).

### Review Findings

Code review, 2026-12-02 (first review; tier full-opus; layers: Blind Hunter, Edge Case Hunter, Verification Gap, Acceptance Auditor; 47 raw findings, 10 entries kept, the rest rejected below). 0 `decision-needed`, 8 `patch` (all applied), 1 `defer`, plus one Rule 19 mutation line closed in this pass.

- [x] [Review][Patch] The clock scan passed clock reads outside its enumerated forms (medium; fix-risk low: tier-1 scan with hermetic mutants; in-story; AD-3 "any other clock read") [ci/clock.py:39] — added `$SYSTEM.SYS.Horolog` and `%SYSTEM.SYS` `Horolog`, `$ZU(188)`, `$$$timeUTC`/`$$$timeUTCH`/`$$$timeLocal` (`Ensemble.inc`, which every business host gets), `%SYS.Python` `Import("time"|"datetime")`, SQL `CURDATE(`, `CURTIME(`, zero-argument `UNIX_TIMESTAMP()`, Python `*_ns`/`process_time`/`clock_gettime` and `from time import *`, an IRIS clock class called from Python (`iris.cls("%Library.UTC").NowUTC()`), SQL clock words in Python strings that are not docstrings (`python/ocudocket_io/tables.py` already runs dynamic SQL), clock reads in XData bodies with strings kept (a cube's `sourceExpression="$H"`), and the short name `##class(Clock)` after an `Import` of `OcuDocket.Core` in Rules/BI (blind-hunter+edge-case-hunter+acceptance-auditor). 26 new cases in `ci/tests/clock.test.sh`.
- [x] [Review][Patch] A `/*` inside a Python method or an XData body switched the ObjectScript comment parser into block mode and hid every later line of the file, a silent PASS (medium; fix-risk low; in-story) [ci/clock.py:72] — `object_script_lines` now takes the Python-method and XData lines as raw: given whole, never changing the parser's state; mutants for both (blind-hunter+edge-case-hunter). The earlier triage's "false FAIL" reading of this case was wrong.
- [x] [Review][Patch] The DW-30 session case used stack `w` from the reload group, so its green depended on earlier cases (medium, Rule 19 hermeticity; fix-risk low; in-story) [ci/tests/stack-sh.test.sh:586] — moved to its own `new_case bytesession` with its own `up`; still red with `LC_ALL=C` removed from `ci/stack.sh:318` (verification-gap).
- [x] [Review][Patch] A FAIL line named at most five reads per rule, against "each failure naming file:line" (low; fix-risk low; in-story) [ci/clock.py:294] — every read is named (acceptance-auditor).
- [x] [Review][Patch] The figure in `TestAClockThatMovesADayMovesNeitherTheAsOfDateNorAFigure` could compare two zero counts (low; Rule 19 "two runs that both produce nothing"; fix-risk low; in-story) [src/OcuDocket/Test/Core/ContextTest.cls:188] — the figure must be above 0 (1,723 on a stack) (blind-hunter).
- [x] [Review][Patch] `ConfigTest.TestAsOfDefaultIsTheManifestsSnapshotDateElseTheParameter` asserted only the no-manifest fallback (low; fix-risk low; in-story) [src/OcuDocket/Test/Core/ConfigTest.cls:164] — renamed `TestManifestAsOfIsDefaultAsOfWhenNoManifestCanBeRead` (blind-hunter).
- [x] [Review][Patch] `Installer.Install`'s doc comment named only the as-of date, dataset and steps as recorded (low; comment only; in-epic) [src/OcuDocket/Ops/Installer.cls:36] — names `Config.Record` and all its values (blind-hunter).
- [x] [Review][Patch] `ci/tests/clock.test.sh` was committed without the executable bit (low; in-story) [ci/tests/clock.test.sh] — mode 755 like every other `ci/tests/*.test.sh` (blind-hunter).
- [x] [Review][Defer] Five test classes copy the save-and-restore hook of `^OcuDocket.State` (StatusTest, StateVersionTest, StateTest) and `^OcuDocket.Clock` (ClockTest, ContextTest) instead of sharing one (low, Rule 2 weak reason: the per-class convention of six older classes; fix-risk med: about 11 classes; in-epic) [src/OcuDocket/Test/Store/StateTest.cls:7] — deferred: DW-48 `wontfix-accepted`, reopen_if a test class leaves one of those globals changed after it runs (reviewer, Rule 2).
- [x] [Review][Rule 19] AC 6 had no `mutation:` line — closed in this pass (`## Verification`) (verification-gap).

**Rejected** (verdict, then why):
- `low` AC 3 says `StatusTest` passes on slot A; it cannot (8 of 9 methods fail there with `ModuleNotFoundError: No module named 'ocudocket'`, as 6 older methods already did), while `StateVersionTest` 2/2 and `EnvelopeTest` 3/3 pass on slot A and `StatusTest` 9/9 passes inside a stack (all observed by this review). The fix is an AC restatement, a spec edit, so it goes to the lead (acceptance-auditor+verification-gap).
- `low` AC 4's recorded run counted 193 methods; the tree has 194 after QA's method. Not a code defect: `ContextTest` 7/7 passed in a stack in this review, and the lead's Rule 19 fresh check runs the added and changed tests before push (acceptance-auditor).
- `low` The spine's State version Conventions row still says "from the change item": a Rule 20 item the spec gives the lead (acceptance-auditor).
- `low` The DW-30 cases cannot go red on Linux CI: GNU `tr` has no defect to guard there, and every stage runs tier 1 on macOS, where both cases are red; the fix adds harness code (verification-gap+edge-case-hunter).
- `low` `Context.ReadSettings`'s error branch has no test: observed on slot A (no `OcuSetting` table) returning "The settings could not be read." with empty settings; a test needs a seam, and the table exists after every install (verification-gap+blind-hunter).
- `false` A readable manifest with a malformed `snapshotDate` silently records 2026-12-11, and the fallback is untested: `ci/dataset.py` (:72, run by `ci/static-checks.sh`) refuses any shipped dataset whose `snapshotDate` is not a date, so the branch is unreachable (edge-case-hunter+verification-gap+blind-hunter).
- `low` No mutation leaves `State` intact while `Status.Get` hard-codes `changesStopped` 0: Rule 19 asks one demonstrated mutation per AC, and AC 3 and AC 5 have theirs (verification-gap).
- `low` The Review Triage Log says `ContextTest` exercises `%ExecDirectNoPriv` as the API account; it runs in the test process. A spec edit; the read does run as the API account in `check_envelope`'s token and Basic status calls and the `--stack` status calls, which now load the context (verification-gap).
- `false` `testOffset` with subnodes and no value raises `<UNDEFINED>`: no code writes subnodes; only tests set the node, always with a value (edge-case-hunter).
- `low` Keep the offset in a process-private global: the hook is a veto item that stands as specified (lead ruling, U-23) (edge-case-hunter).
- `false` The readers return 0, 2 or an ftp address for an invalid environment value: `Record()` refuses it at install before anything reads, and the record wins afterwards (edge-case-hunter).
- `low` No upper bound on minutes; a bare `http://` or a control character in the weather source: the spec states the valid forms, and new refusals are new public text (edge-case-hunter).
- `false` `Moved()` after `StopChanges()` moves the change number: refusing while changes are stopped is Epic 10's (spec Never), and only tests call `Moved()` in this story (edge-case-hunter).
- `low` A class-level `Language = python`, an `Xecute` string or a zero-argument `strftime`/`asctime` escape the scan; an `&sql` literal holding `//` or `;` hides the rest of its line: no such code exists, and each needs new parsing in a shared helper or for a rare form (edge-case-hunter).
- `low` `ci/clock.py check` on a root without `src/` passes: CI and `ci/static-checks.sh` always pass the repository root (edge-case-hunter).
- `low` `time.localtime(ts)` and a variable named `sysdate` give a false FAIL: the first is the spec's literal list, and a false FAIL is loud and names `file:line` (edge-case-hunter).
- `false` GNU `grep` under a UTF-8 locale prints "binary file matches" instead of the `RES` lines: GNU `grep` suppresses only lines that are improperly encoded, and the `RES` lines are ASCII (edge-case-hunter).
- `false` The tests wipe the live state of a serving stack: they run only on throwaway stacks, where the install tier runs them one class at a time with nothing else running (edge-case-hunter).
- `low` The restore check cannot tell "restored" from "lost on restart": the state is a global of the SC database (planned and measured on slot A), and pinning its database needs a `%SYS` query in the test (blind-hunter).

## Spec Change Log

- 2026-12-02, lead after code review (Rule 5 apply-and-report): AC 3 no longer requires `StatusTest` on slot A, which lacks the `ocudocket` Python package (a limitation older than this story); `StatusTest` passes in the install tier. The reviewer's widening of `ci/clock.py` beyond the listed forms is accepted (AD-3: "any other clock read").

- 2026-12-02, re-plan after the lead's split ruling (product default 4). Trigger: the intent's **Scope** paragraph and the amended Story 1.12 / new Story 1.17 blocks in `epics.md`. Amended: Code Map, Tasks, ACs, Design Notes and Verification re-derived to the reduced scope; title follows `epics.md`; the intent block is kept verbatim. Removed to 1.17: commands, the change item and gate, press helper and records, `startsFreshAt`, action-applied, `AfterInstall` and the IPM job, roles and `module.xml`, `--changes`, the `--ipm` additions, addendum E-115 to E-118, `Context.Reload()`, `Capture` request headers. Known-bad state avoided: one story carrying two independently shippable halves (the previous plan's own split recommendation). KEEP: the configuration names and recording at install, the clock-offset global with exactly two scan exemptions, test clock reads converted rather than exempted, `Dataset.Manifest` reused, `ci/clock.py` on `ci/layers.py`'s helpers.

## Review Triage Log

### 2026-12-02 — Review pass
- verdicts: 56 findings (Blind Hunter 12, Edge Case Hunter 26, Verification Gap 7 plus the Rule 19 list, Intent Alignment 3 readings, counted as the rows below) — high 0, medium 3, low 14, false 7, maybe-false 0 (rows below carry each verdict)
- findings:
  - `[medium]` `[patch]` DW-30: the ready probe's `tr` (`ci/stack.sh` bare `up`) has no test, and the session case is red only on macOS — fake docker now prints a byte that is not UTF-8 before its answer (`bad-byte`), and a new `up --bare` case under `LC_ALL=en_US.UTF-8` is red with `LC_ALL=C` removed from the probe (observed, `tr: Illegal byte sequence`); the Linux gap stays: GNU `tr` is byte-based (inference), so only macOS goes red, as the spec says.
  - `[medium]` `[patch]` `Config.Record()` taking the as-of date from the manifest is pinned by no test — `ContextTest` (b) now calls `Record()` with the temporary dataset and asserts the recorded `2026-12-14`.
  - `[medium]` `[patch]` A context that cannot be loaded answered `internal` has no test at the router or `Area.Context()` — `ContextTest.TestAContextThatCannotBeLoadedIsAnsweredInternal` dispatches `/v1/status` with an unknown dataset (500, exact internal body) and calls `Area.Context()` directly (throws `internal`).
  - `[low]` `[patch]` Clock-scan tokens with no mutant (`$ZH`, `CURRENT_DATE`, `CURRENT_TIME`, `GETDATE`, `GETUTCDATE`, `SYSDATE`, `time_ns`, `monotonic`, `perf_counter`, `localtime`, `gmtime`, `ctime`, `utcnow`) — table-driven mutants added to `ci/tests/clock.test.sh`.
  - `[low]` `[patch]` `ClockTest` wall-clock windows too tight for a stalled runner (3 s, 2 s) — widened to 10 s.
  - `[medium]` `[reject]` Router loads the context before `/v1/status`, so an unreadable manifest or `OcuSetting` answers `internal` there (Blind, Edge x2) — by design: the spec's Design Notes decided "a failed context load answers `internal`"; an install without `OcuSetting` is incomplete.
  - `[low]` `[reject]` Every request, including a refused one, reads the manifest and the settings (Blind, Edge) — by design (one context per request, loaded after the area resolves); a lazy load would drop the context's once-per-request guarantee.
  - `[low]` `[reject]` `testOffset` can survive a crashed test, is production-visible, a negative or non-numeric offset breaks `Now()`, and tests share the global (Blind, Edge x3) — the spec's veto item 1 fixes the hook as specified: only tests set it, each kills it afterwards; the shared global is the specified shape.
  - `[low]` `[reject]` `FRESH_CAP` below `FRESH_AFTER`, no upper bound on minutes, a bare `http://` source, credentials in a source (Blind, Edge) — the intent states the valid forms ("a whole number of 1 or more", empty or `http(s)://`); new refusals would be new public text for the owner's veto window.
  - `[low]` `[reject]` Readers `Demo()`, `FreshAfter()` and the others read an invalid environment value as 0 when nothing is recorded (Edge) — after an install the record always exists, and `Record()` refuses an invalid value first; no user-reachable path.
  - `[low]` `[reject]` `Config.AsOf()` reads the manifest on each call when nothing is recorded (Edge) — only before an install records it; not user-reachable after install.
  - `[low]` `[reject]` `Record()` stores `DefaultAsOf` when no manifest can be read (Blind) — the intent says `DefaultAsOf` "is used only when no manifest can be read"; `Context.Load` then refuses the same dataset.
  - `[low]` `[reject]` New environment variables absent from `.env.example` and the install readme (Blind) — the spec records "no README text" (1.13 and Epic 18 document the demo); public text outside the UX is a veto-window item.
  - `[low]` `[reject]` `ci/install-tier.sh` has other `tr -d '\r'` pipes on session output (Blind) — pre-existing and outside DW-30's two named calls; their input comes from `ci/stack.sh session`, already cleaned under `LC_ALL=C`, and carries no byte that is not UTF-8 in any check.
  - `[low]` `[reject]` `ci/clock.py` misses `CURDATE()`, `monotonic_ns`, `process_time`, `strftime`, `$ZUTIL`, star imports, a clock passed without a call (Blind, Edge x3) — the intent lists the scanned names exactly; widening the list changes a scope the owner approved.
  - `[low]` `[reject]` `ci/clock.py` false FAILs: a local named `time`, `/*` inside a Python method, a comment naming `Core.Clock`, a method named `GetDate` (Edge x4) — no such text exists in the tree, and `ci/clock.test.sh` pins the repository green.
  - `[low]` `[reject]` `ci/clock.py` prints PASS when no file is scanned, and its `{` search assumes a lone brace (Edge x2) — `files()` is the helper `ci/layers.py` and `ci/steps.py` already share, and `clock.test.sh` runs the repository green with the same listing.
  - `[low]` `[reject]` `clock.py` docstring names `#;` as a comment (Blind) — the code treats `#;` as code, which only over-reports a clock read in a `#;` line; none exists.
  - `[low]` `[reject]` `Envelope.Wrap` with a non-object context, an empty `uid` row, `Router` with the old signature (Edge x3) — internal API with two callers, both given a context; `uid` is the table's key.
  - `[low]` `[reject]` `DataApiTest` loop is bounded by 1200 tries rather than 240 s (Edge) — the intent's own replacement ("an iteration count of `Hang 0.2` (1200 tries)").
  - `[low]` `[reject]` Install-tier checks cover three of five `--env` values and drop the `RES hooks` line (Blind) — the spec's Task 8 names exactly these; the HTTP checks assert the hooks' effect.
  - `[low]` `[reject]` ContextTest hard-codes `2027-01-31` and `21` (Blind, Verification Gap) — the dataset is the shipped `supplied` set, fixed by its manifest.
  - `[low]` `[reject]` `%ocuContext` is an undeclared contract; `ClockTest` negative case crosses midnight only sometimes (Blind, Verification Gap) — the doc comments of `Area.Context()` and `Router` state the variable; the day boundary is pinned by the positive case.
  - `[low]` `[reject]` Rule 19: sub-ACs without their own `mutation:` line (Verification Gap) — Rule 19 asks one demonstrated mutation per AC; each of AC 1 to AC 5 has one.
  - `[false]` `[reject]` `State` lacks `Counted`, `FirstPressAt`, `ActionApplied`; `Context` lacks `Reload`; `startsFreshAt` is always null (Edge claims x3, Intent Alignment) — the Scope paragraph moves each to Story 1.17.
  - `[false]` `[reject]` Intent Alignment readings A, B, C — descriptive only; the diff implements B plus the manifest default, as the Scope paragraph and the Design Notes record.
  - `[false]` `[reject]` Verification Gap: no assertion that cannot fail, no unconstructed subject, no order dependence, no check before readiness — the layer's own negative result.
  - `[false]` `[reject]` `Clock.Now` can read a bad offset / `Context.Load` comment claims no SQL privilege with no test (Blind) — the `%ExecDirectNoPriv` read is exercised as the API account by `ContextTest` (c) and (d) through `Capture.Dispatch` and by the `--stack` status call.


## Design Notes

**Governing ADs:** AD-1 (the rules core and `OcuDocket.Rules`/`BI` never call the clock), AD-3 (one context per request; one clock method; the CI scan), AD-11 (the changes-stopped flag; Epic 10 sets it), AD-12 (intervals are configuration values; a restore brings back the saved copy's state), AD-13 (`OcuDocket.Store` owns instance state, one writer), AD-14 (state version `<reset>-<change>`, the reset number outside the saved copy; no new status field), AD-17 (configuration as `OCUDOCKET_` values, package defaults on IPM), AD-22/AD-23 (tiers; stacks only for instance tests). Conventions: Configuration, State version, Envelope and status, Errors on the wire, Stacks, Test classes. No AC contradicts an AD's Rule.

**Decided in-stage (reversible):**
- The reset number stays in `SavedCopy` (AD-14 keeps it outside the saved copy); `State` holds the change number and the flag. The Scope paragraph's "reset number" is read as the state version's part.
- The "test hooks" are `State.Moved()` and `State.StopChanges()` called by tests; 1.17's change item and Epic 10's executor are their production callers. No other hook.
- `startsFreshAt` stays null and `check_envelope` keeps `<rn>-0`: nothing at install moves the change number in this story.
- The restore-clears check and the weather stand-in go in `--stack` (it already starts a stack with `ci/stack.sh up` and restores it); no new tier mode, no CI workflow change.
- Settings read by `%ExecDirectNoPriv`; a failed context load answers `internal` (safe default: an install without `OcuSetting` is incomplete). Hence `AreaTest`, `RouterTest` and `ContextTest` run on stacks only.
- `Area.Context()` outside a request loads a fresh context per call (no process-wide cache).
- `Context.Reload()` moves to 1.17 with the AC that needs it.
- The weather source is validated as empty or an `http(s)://` address.
- Earlier decisions kept: variable names `OCUDOCKET_DEMO`, `OCUDOCKET_WEATHER_MINUTES`, `OCUDOCKET_WEATHER_SOURCE`; new values recorded at install like the as-of date; no README text (1.13 and Epic 18 document the demo); the offset is a global read by `Clock.Now()`; the scan exempts `Clock.cls` and `ClockTest.cls` only; test clock reads become iteration counts or GUIDs.

**For the lead: veto-window items remaining in this story.**
1. Security: a shipped clock-offset hook, `^OcuDocket.Clock("testOffset")`, read by `Clock.Now()`; only tests set it.
2. Stored data: the new global `^OcuDocket.State` (`changeNumber`, `changesStopped`), and new `^OcuDocket.Config` keys `demo`, `freshAfter`, `freshCap`, `weatherMinutes`, `weatherSource`.
3. New public text, the installer's refusals: "OCUDOCKET_DEMO must be 0 or 1."; "OCUDOCKET_FRESH_AFTER must be a whole number of minutes, 1 or more." (same form for `OCUDOCKET_FRESH_CAP` and `OCUDOCKET_WEATHER_MINUTES`); "OCUDOCKET_WEATHER_SOURCE must be empty or an address that starts with http:// or https://."
4. Rule 20 spine items (written by the lead): Conventions rows for Context (fields, once per request, `%ExecDirectNoPriv`), Clock (offset hook, scan scope and exemptions), Instance state (`OcuDocket.Store.State`, its methods); the Configuration row's new values; the State version row (the change number from `OcuDocket.Store.State`).
- No privilege change: `OcuDocket_App` stays `%DB_SC:R` (the API only reads here) and U-9 holds (`OcuDocket_User` keeps exactly its resources).

**Moved to Story 1.17** (earlier findings for its planner; the previous plan is in git at `dc553a1`):
- `Flow.Command` (`Step`, `InstallOrder`, `Action`, `PressId`, `Run(context, .changed)`), `Outcome`, `Changes` (pool 1, `Enabled` 0, `Admits(command, ready)`), `Gate` (`CreateBusinessService` needs a registered adapterless service item, pool 0), `Press.Run` (record first, 120 s wait), `Store.Press`.
- `Production.StartItem`/`IsItemRunning`; facts: `EnableConfigItem(name,1,1)` errors when already enabled; `UpdateProduction` does nothing with no production running and reads the stored configuration; `ProcessInput` commits the caller's open transactions; production jobs run as `_Ensemble` (`%All`).
- `Installer.AfterInstall()` (`$TLevel`, `installEnded`, production running; enable, wait, send `InstallOrder` commands, wait for `listedAt` on `CarriesHead` objects, 5 s/600 s), the IPM deferred-unlock lock and `Job`, `docker/after-start.cos`.
- Roles: `OcuDocket_App` `%DB_SC:RW`, `OcuDocket_Screen` for `/ocudocket`, `module.xml:36`; `Client.Credentials` read by `_Ensemble` (measure).
- `State.Counted`/`FirstPressAt`/`LatestPressAt`/`RecordActionApplied`/`ActionApplied`; `startsFreshAt` in `Status.Get`; `Context.Reload()`; `Capture` request headers (`HTTP_X_OCUDOCKET_CHANNEL`).
- `--changes`, the `--ipm` additions, `ci.yml` (timeout 50), addendum E-115 to E-118 (`addendum.test.sh` range at `range(89,115)`, fixture to move); `check_envelope` to accept `<rn>-<digits>` once install-time commands move the number.

**Rule 1/2.**
- Integration ACs: the `--stack` AC (the status call consumes `State` over HTTP, and a restore clears it) and the default-run AC (`Router`/`Envelope` consume `Context` on every API answer; `ContextTest` (c) and (d)).
- Consumed-by: 1.17 (`Context.Load` per command, `State.Moved()`, `Config.FreshAfter/FreshCap/Demo` for `startsFreshAt`); 1.13 (`Config.Demo()`); 1.15 (signature test pins `Clock.Now`, `Context`, `State`, the clock scan); Epic 2 (settings through the context); Epic 10 (`State.StopChanges()`); step 1 task 3 (`WeatherMinutes`, `WeatherSource`); Epic 18 (`changesStopped`).
- Consumes: 1.2 (`Area`, `Router`, `Envelope`, `ErrorWriter`); 1.3 (`SavedCopy.ResetNumber`, `ci/stack.sh`, the install tier); 1.8 (`Frame` reads `changesStopped`); 1.9 (`Dataset.Manifest`); 1.10 (`ci/layers.py` helpers); 1.11 (`OcuSetting`).
- Extend, don't copy: `Config.Record`'s validation; `ConfigEnv`; `Dataset.Manifest`; `AreaTest`'s run-time areas and `ClassFixture`; `Capture.Dispatch`; `ci/clock.py` on `ci/layers.py`'s helpers; `clock.test.sh` on `layers.test.sh`'s copy-and-mutant pattern; `--stack`'s existing stack and restore.

**Ledger inbox:** DW-30 is addressed by Task 1, the DW-30 matrix row and AC 2.

## Verification

Export `TMPDIR` as the stage's session scratchpad; make temporary folders with `mktemp -d "$TMPDIR/ocd.XXXXXX"` and never remove them (Rule 22). Restore a mutated file with `cp` or `git checkout --`, then check `git status --short`.

A fresh tree:
```
idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-112-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"
```

**Commands** (each in its own foreground call with `timeout: 600000`; one test-runner call at a time):
- (loop) `bash ci/static-checks.sh`, then one call each: `bash ci/tests/clock.test.sh`, `bash ci/tests/stack-sh.test.sh`, `bash ci/tests/static-checks.test.sh`, `bash ci/tests/layers.test.sh`. Expected: exit 0, every mutant red.
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`) reports 2026.1 on 1960; `iris_doc_load` and `iris_doc_compile` of `src/OcuDocket` (`namespace: "SC"`) show no errors; then one `iris_execute_tests` call each, waiting for each: `OcuDocket.Test.Core.ConfigTest`, `OcuDocket.Test.Core.ClockTest`, `OcuDocket.Test.Store.StateTest`, `OcuDocket.Test.Core.StateVersionTest`, `OcuDocket.Test.Api.StatusTest`, `OcuDocket.Test.Api.EnvelopeTest`. Never run `ContextTest`, `AreaTest`, `RouterTest`, `Test/Product`, `InstallerTest`'s installer steps or any install on the slot.
- (loop) A fresh tree, then `bash ci/install-tier.sh --tree "$D" --stack`. Expected: every check passes; `ci/stack.sh ls` lists none of its stacks.
- (loop) A fresh tree, then `bash ci/install-tier.sh --tree "$D" --down`. Expected: pass; `RES unit` shows no failure and the method count equals the `Test` methods.
- (once) One call each, each on a fresh tree: `--ipm clean`, `--rules`, `--adapter`, `--screen`. Expected: pass.
- (once) Every other `ci/tests/*.test.sh`, one command per file. Expected: pass.

Planned mutations (Rule 19; record each as `mutation:` once observed):
- `ci/clock.py` skips `python/` → `clock.test.sh` red (AC 1).
- `stack.sh:318` without `LC_ALL=C` → `stack-sh.test.sh` DW-30 case red on macOS; on Linux GNU `tr` is byte-based, so the case is green either way (inference) (AC 2).
- `Clock.Now` ignores the offset → `ClockTest` offset method red; `Config.FreshCap()` ignores the record → `ConfigTest` red; `Envelope.Wrap` reads `Config.AsOf()` → `EnvelopeTest` red; `State.ChangesStopped()` always 0 → `StateTest` red (AC 3).
- `Area.Context()` loads anew under the router → `ContextTest` (c) red; `Context.Load` takes `AsOf` from `Clock.Now()`'s date → `ContextTest` (d) red (AC 4).
- `State` keeps the flag in a file in the sibling folder (`SavedCopy.Folder()` plus `stopped`, outside the saved copy) → `--stack` red on "changesStopped false after the restore"; `StateVersion` ignores `State` → `--stack` red on the moved change number (AC 5).

Observed mutations (Rule 19; each applied, seen red, reverted; the tree is byte-identical after):
- mutation: AC 1: `ci/clock.py` skips `python/` files -> `ci/tests/clock.test.sh` red on its four Python mutants (observed).
- mutation: AC 2: `LC_ALL=C` removed from `ci/stack.sh:318` -> the DW-30 case of `ci/tests/stack-sh.test.sh` red, `tr: Illegal byte sequence` (observed on macOS).
- mutation: AC 3: `Clock.Now` ignores the offset -> `ClockTest.TestTestOffsetMovesNowByWholeSeconds` red; `Config.FreshCap()` ignores the record -> `ConfigTest` red on "fresh cap: the record wins"; `Envelope.Wrap` reads `Config.AsOf()` -> `EnvelopeTest` red on two tests; `State.ChangesStopped()` always 0 -> `StateTest.TestStopChangesSetsTheFlag` red (all observed on slot A).
- mutation: AC 4: `Area.Context()` ignores the router's context -> `ContextTest.TestOneContextForTheWholeRequest` red; `Context.Load` takes `AsOf` from the clock's date -> `ContextTest` (a), (c) and (d) red (observed on a stack).
- mutation: AC 2 (the ready probe): `LC_ALL=C` removed from the bare ready probe in `ci/stack.sh` -> the new `up --bare` DW-30 case of `ci/tests/stack-sh.test.sh` red, `tr: Illegal byte sequence` (observed on macOS; on Linux GNU `tr` is byte-based, so it is green there (inference)).
- mutation: AC 4 (review additions): the router's `If $$$ISERR(loaded) Quit ...` line deleted and `Config.Record()` taking `DefaultAsOf` instead of `ManifestAsOf` -> the default `--down` run red with `ContextTest` the only failed class (193 of 193 methods ran); the two mutations were applied together and the failing method was not itemized in the tier's output (observed on a stack). `ci/tests/clock.test.sh` now has one mutant for each scanned token.
- mutation: AC 5: `StateVersion.Current()` ignores `State` -> `install-tier.sh --stack` red on "state: after the hooks the status call shows ..."; `State` keeps the flag in a file in the sibling folder -> `--stack` red on "restore: changes are not stopped ..." (observed).
- mutation: AC 4 (QA, the router's load check on its own): the router's `If $$$ISERR(loaded) Quit ...` line deleted -> the new `ContextTest.TestTheRouterRefusesARouteThatNeverAsksForTheContextWhenTheLoadFails` red (`200 OK` instead of 500, and the route's own body) and every other `ContextTest` method green, including `TestAContextThatCannotBeLoadedIsAnsweredInternal`, which cannot see this mutation because `Area.Context()` throws `internal` itself for any route that replies (observed on a stack, one class run).
- mutation: AC 4 (QA, the manifest default on its own): `Config.Record()` taking `DefaultAsOf` instead of `ManifestAsOf` -> `ContextTest.TestTheDefaultAsOfDateIsTheManifestsSnapshotDate` red on "and records the manifest's snapshotDate" and every other `ContextTest` method green (observed on a stack, one class run). Both classes restored from the working tree after each mutation; `git status --short` shows only the QA test edit.
- (QA) Test file changed: `src/OcuDocket/Test/Core/ContextTest.cls` (probe route `/plain` in the test area; `TestTheRouterRefusesARouteThatNeverAsksForTheContextWhenTheLoadFails`).
- mutation: AC 6 (code review): `Parameter DefaultDemo = 2` in `Config.cls` -> `install-tier.sh --ipm clean` red on "clean: the install did not succeed", the IPM install stopping with "OCUDOCKET_DEMO must be 0 or 1." (observed on a fresh tree; `Config.cls` restored byte-identical).
- mutation: AC 1 (code review additions): `object_script_lines` ignoring its raw lines -> `ci/tests/clock.test.sh` red on the XData attribute, the `/*` in a Python method and the `/*` in an XData body; the SQL scan of Python strings removed -> red on the two SQL-in-Python mutants (observed; `ci/clock.py` restored byte-identical).
- mutation: AC 2 (code review, after the session case moved to its own stack): `LC_ALL=C` removed from `ci/stack.sh:318` -> the DW-30 session case of `ci/tests/stack-sh.test.sh` red, `tr: Illegal byte sequence` (observed on macOS; restored byte-identical).
- (code review) Tests changed: `ci/tests/clock.test.sh` (26 cases, mode 755), `ci/tests/stack-sh.test.sh` (DW-30 session case on its own stack), `ContextTest` (the figure above 0), `ConfigTest` (one method renamed). In this review: `ContextTest` 7/7 and `StatusTest` 9/9 inside a throwaway stack (torn down), `ConfigTest` 23/23, `StateVersionTest` 2/2 and `EnvelopeTest` 3/3 on slot A.

Shared surfaces: the static-checks list (`static-checks.test.sh`); `^OcuDocket.Config` keys (`ConfigTest`, `EnvelopeTest`, `AreaTest`); `^OcuDocket.State` (`StateTest`, `StatusTest`, `StateVersionTest`); `^OcuDocket.Clock` (`ClockTest`, `ContextTest`); the state version's form and `changesStopped` (`StatusTest`, `StateVersionTest`, `check_envelope`); `Envelope.Wrap`'s signature (`EnvelopeTest`); the `--stack` mode's checks and its stack's `.env`.

Every test added or changed passes on a fresh environment, in either order. Destructive checks (restores, writes under the package folder, the clock offset on a running API) run only on stacks that `ci/stack.sh` starts and the tier removes; on slot A only the pure classes above run, and each puts back the globals it changed.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Story 1.12 (reduced scope) is built: DW-30; the clock (`Clock.Now()` with its test offset, `ci/clock.py` in `ci/static-checks.sh`); `Config` with the five new values, validated and recorded at install, and the manifest's `snapshotDate` as the default as-of date; `OcuDocket.Core.Context` loaded once per request by the router; `OcuDocket.Store.State` (change number, `Moved`, changes-stopped flag); the state version and the status call's `changesStopped` read from it; the `--stack` checks for the weather values, the hooks and the restore.

**Files changed.**
- `ci/clock.py`, `ci/tests/clock.test.sh` (new), `ci/static-checks.sh`, `ci/tests/static-checks.test.sh`: the clock scan, its mutants and green cases.
- `ci/stack.sh`, `ci/tests/stack-sh.test.sh`: both `tr` calls under `LC_ALL=C`; a session case and a bare-stack ready-probe case.
- `ci/install-tier.sh`: `--stack` passes two `--env` values, checks `Config`, runs the `State` hooks and checks the status call before and after the restore.
- `src/OcuDocket/Core/Clock.cls`, `Config.cls`, `Context.cls` (new), `StateVersion.cls`; `src/OcuDocket/Store/State.cls` (new); `src/OcuDocket/Api/Area.cls`, `Router.cls`, `Envelope.cls`, `Status.cls`.
- Tests: `Test/Core/ClockTest`, `ConfigTest`, `ContextTest` (new), `StateVersionTest`; `Test/Store/StateTest` (new); `Test/Api/StatusTest`, `EnvelopeTest`; `Test/Ops/InstallerTest` and `Test/Product/DataApiTest` (clock reads removed).

**Review.** Four layers, 3 medium patches applied (ready-probe DW-30 pin, `Record()` manifest date pin, router `internal` on a failed context load) and 2 low patches (a mutant for every scanned clock token, wider `ClockTest` windows); nothing deferred; every other finding rejected with its reason in `## Review Triage Log`. `followup_review_recommended: false` (no high, 3 medium patched, all test-only).

**Decided in-stage.**
- `StateTest` holds only the pure methods; the two checks that call `Status.Get()` moved to `StatusTest` (`TestStateVersionFollowsTheChangeNumber`, `TestChangesStoppedFollowsTheState`), because slot A has no `ocudocket` Python package and `Status.Get()` fails there on `Bridge.Features` (already so before this story). On slot A the `StatusTest` methods that call `Status.Get()` therefore fail with `ModuleNotFoundError`; the Verification line that lists `StatusTest` among the slot A classes cannot pass there and passes on stacks (the default `--down` run).
- The weather source is validated as empty or `http(s)://` (Design Notes); `ClockTest` windows are 10 s.

**Verification performed.** `ci/static-checks.sh` no FAIL; `clock.test.sh` (42 PASS), `stack-sh.test.sh`, `static-checks.test.sh`, `layers.test.sh` and every other `ci/tests/*.test.sh` exit 0. Slot A (`ocudocket-slot-a`, 2026.1): all `src/OcuDocket` classes compile; `ConfigTest` 23/23, `ClockTest` 3/3, `StateTest` 5/5. Fresh trees: `install-tier.sh --stack` 27 PASS, `--down` 193 of 193 methods in 30 classes pass, `--ipm clean`, `--rules`, `--adapter`, `--screen` pass; `ci/stack.sh ls` lists none afterwards. `StatusTest`, `StateVersionTest` and `EnvelopeTest` pass inside the installed instance of the default run.

**Residual risks.** The DW-30 cases are red only on macOS (GNU `tr` is byte-based: inference). Slot A cannot run `StatusTest`'s `Status.Get()` methods (no Python package). The mutation of the two review-added `ContextTest` pins was observed at class level only.
