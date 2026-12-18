---
title: 'Story 18.4: Run the host check: restore when due, start when stopped'
type: 'feature'
created: '2026-12-02'
status: 'done'
baseline_revision: '9bbc528ec4f76beb424be47204f9a0888dd10424'
baseline_commit: '9bbc528ec4f76beb424be47204f9a0888dd10424'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-18-context.md'
warnings: [oversized]
deferred:
  - summary: >-
      A run that hangs on a docker call keeps the lock and every later run only logs skip, with no alert.
    evidence: |-
      demo/host-check.sh take_lock returns skip while the holder lives; no docker call has a timeout and nothing raises an alert for a lock that stays held.
    location: >-
      demo/host-check.sh take_lock, main
    severity: medium
  - summary: >-
      A restore that keeps failing runs ./reset.sh, and so restarts the instance, every minute.
    evidence: |-
      demo/host-check.sh main runs restore_instance on every run while startsFreshAt is due; the restore alert is raised once, the restart is not limited. A back-off is a product decision.
    location: >-
      demo/host-check.sh restore_instance
    severity: medium
  - summary: >-
      When the status call does not answer within 60 s after a start, the start alert is already cleared and the post-check of that start never runs.
    evidence: |-
      main clears the start key when the instance is healthy and runs the post-check only in the run that started it or restored; a marker in demo/state is needed to run it on a later run.
    location: >-
      demo/host-check.sh main
    severity: medium
---

<intent-contract>

## Intent

**Problem:** The online demo has no process that restores it once a change makes a restore due, or that starts its instance after the container stops. Without one the decision list never starts fresh by itself (FR-37), a stopped demo stays down (FR-38), and nobody learns when the product's scheduled task, OcuDocket's production items or the volume's free space go wrong after a restore or a start.

**Approach:** Add the host check `demo/host-check.sh`, run each minute by the deploy user's cron (`demo/host-check.cron`, installed live by Story 18.2). Each run takes a lock, starts the `iris` container when it has stopped, reads `sign-in.json`, signs in as the shared account and reads the status call from inside the proxy's container on the `inside` network, and runs `./reset.sh` when `startsFreshAt` is not later than `serverTime` in that same answer. After a restore or a start, it checks the product's scheduled task, OcuDocket's production items and the heartbeat through read-only sessions. On every run it compares the volume's free space with a threshold. It logs one timestamped line per action and writes each alert to a host alert log. The tests run it with stand-ins (tier 1) and against local `ci/stack.sh` stacks with the demo setting on and 1-minute and 2-minute intervals.

## Boundaries & Constraints

**Always:**
- The due decision is `startsFreshAt` not null and `startsFreshAt <= serverTime`, both taken from one status answer and parsed as instants. The check holds no interval and keeps no schedule of its own (cron runs it). The host's clock is read only to stamp log and alert lines, and no decision uses it (AD-14).
- The calls go from inside the `caddy` container to `http://iris:52773` on `inside`: `GET /ocudocket/sign-in.json`, `POST /ocudocket/api/login`, `GET /ocudocket/api/v1/status` with the Bearer token, then `POST /ocudocket/api/logout`. The check uses busybox `wget`, which the image has (measured at planning), and only the documented fields: `demo`, `name` and `password` of `sign-in.json`; `access_token` of the token pair; `resetNumber`, `startsFreshAt` and `serverTime` of the status payload (`contract/status.json`, `contract/common.json`).
- No secret on any command line, in any log, in the alert log or on stdout or stderr. The password and the token reach `wget` on stdin, never in argv or the environment of the `docker` command.
- `./reset.sh` is the only writer of the restore flag. The check calls it from the repository root and never writes the flag itself.
- "Stopped" means a container that exists and is not running (`exited`, `created` or `dead`). The check runs `docker compose start iris`, waits until it is running and healthy, then reads the status and decides by the same rule (FR-38: "as it was, and starts fresh by FR-37's rule"; AD-14). A container that is running but not yet healthy, or `restarting`, makes the run log `starting` and exit with no other action. When there is no container at all, the run raises the alert `instance`.
- The post-check runs after every restore and every start, once the status call answers again. It reads only, through `docker compose exec -T iris iris session IRIS`:
  - in `%SYS`: `Suspended` and `LastStarted` of the `%SYS.Task` rows `SC_MasterTask` and `SC_SCDailyTask` (as `ci/saved-copy-age.sh` reads them);
  - in `SC`: the product's production is running (`OcuDocket.Product.Production.IsRunning()`, and `Ens.Director.GetProductionStatus` state 1, not suspended or troubled), and each enabled item of that production whose name starts with `OcuDocket ` and whose pool size is 1 or more has a job (`OcuDocket.Product.Production.IsItemRunning`).
  - The heartbeat moves when a later read of `SC_MasterTask`'s `LastStarted` differs from the first and is not `0`, within `DEMO_CHECK_BEAT` seconds (default 150; the task starts each minute, E-86). Two values of the instance are compared, never the host's clock. When a task is already suspended, the run raises the alert and skips the heartbeat wait.
- On every run in which `iris` is running, the check reads free space with `docker compose exec -T iris df -Pk /durable`, and raises the alert `space` when it is below `DEMO_MIN_FREE_MB` (default 4096). The check reads that key, and only that key, from `demo/.env` (`^DEMO_MIN_FREE_MB=[0-9]+$`), and never sources the file.
- Alerts are lines in `demo/log/alerts.log`: `<UTC> ALERT <key> <plain message>` when a key is raised and is not already active, and `<UTC> CLEARED <key>` when the check behind an active key passes again. Active keys are kept in `demo/state/alerts.active`. The keys are `instance`, `start`, `status`, `restore`, `task`, `items`, `heartbeat` and `space`. Every alert also goes to the run's log. No outward service is set up.
- The run log is `demo/log/host-check.log`, with one line per action, each beginning with a UTC timestamp and one action word: `not-due`, `restore`, `restored`, `start`, `started`, `starting`, `skip`, `post-check`, `alert` or `cleared`. A `not-due` or `restore` line also gives `resetNumber`, `startsFreshAt` and `serverTime`. The same lines go to stdout.
- One run at a time: a lock file `demo/state/host-check.lock`, created with `noclobber` and holding the PID. A live PID makes the run log `skip` and exit 0. A dead PID is taken over. The EXIT trap removes the lock on every exit path, and it is the one cleanup point that Story 18.5 extends with the daily-install marker (DW-80).
- The check runs as the deploy user. Run as root (`id -u` is 0), it prints one plain line and exits 1 before it writes anything. It never uses `sudo`. Every file it writes is created by that user with `umask 077`. It never uses `pgrep`: every wait is on a PID, a file, or a container's state.
- It works in cron's minimal environment (PATH `/usr/bin:/bin`, no TTY, no variables from a login shell) and in the bash that macOS ships (3.2). It unsets `COMPOSE_FILE`, `COMPOSE_PROJECT_NAME` and `OCUDOCKET_WEB_PORT`, as `reset.sh` does. It needs `docker` with Compose and `python3` (JSON only, no clock module).
- Tests name states, not sentences (AD-22). Stacks come only from `ci/stack.sh` (AD-23). Committed text states what is checked, never how an account could be attacked. ASCII only, US spelling.

**Never:**
- Do not edit `src/`, `python/`, `web/`, `contract/`, `data/`, `expected/`, `mcp/`, `install.sh`, `reset.sh`, `docker/`, `Dockerfile`, the root `docker-compose.yml`, `ci/stack.sh` or `ci/install-tier.sh`. A need there is a `## Clarification Needed`.
- Nothing in `demo/` sets anything on a running instance (AD-24). The check's sessions only read. Only tests, on throwaway stacks, press, send a command or suspend a task.
- No live host: no `ssh`, no `scp`, no cron installed anywhere, no outward alert service. Do not plan or perform Story 18.5's daily install: the marker, a new volume or the install hour.
- No new image, no new runtime and no new dependency on the host beyond `docker`, `python3` and cron.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Nothing due | Running and healthy; `startsFreshAt` null | One `not-due` line; no reset; reset number unchanged | -- |
| Not yet due | `startsFreshAt` later than `serverTime` (even by 1 s) | `not-due`; no reset | -- |
| Due | `startsFreshAt` equal to or earlier than `serverTime` | `restore` line, `./reset.sh` runs, the status shows a new reset number and nothing due (`restored`), then the post-check | reset.sh fails, or the status after it does not show a new number and nothing due: alert `restore` |
| Host clock off | A host `date` that answers 1970 or 2099 | The same decisions as with the true clock | -- |
| Stopped | The container exists and is not running | `start`, `docker compose start iris`, a wait until healthy (`started`), then the status and the decision, then the post-check | Not healthy within `DEMO_CHECK_WAIT` s (default 300): alert `start` |
| Starting | `running` and not healthy, or `restarting` | `starting`; nothing else | -- |
| No container | `docker compose ps --all` lists no `iris` | Alert `instance` | -- |
| Status unreadable | Healthy, but `sign-in.json` is not the demo form, or the login or the status call fails | Alert `status`; no reset | -- |
| Post-check | After a restore or a start | No alert when both tasks are not suspended, the production runs, each counted item has a job and the heartbeat moves | Alert `task`, `items` or `heartbeat`, naming what failed |
| Free space | Below `DEMO_MIN_FREE_MB` | Alert `space` once; no new line while it stays low; `CLEARED space` once it is above | -- |
| Overlap | The lock is held by a live PID | `skip`; exit 0 | A dead PID: the lock is taken over |
| Root | `id -u` is 0 | One plain line; exit 1; nothing written | -- |
| Secrets | Any run | No password or token in argv, in either log, or in output | -- |

</intent-contract>

## Code Map

- `demo/host-check.sh` -- NEW, the host check. It is the sibling of `reset.sh`, whose patterns it reuses: `cd` to the script's folder and up one level, the unset of the compose variables, `read_service` with `docker compose ps --all --format '{{.State}} {{.Health}}' iris`, the wait on a container's state, and `secs_of` for the test-only overrides. Suggested functions: `log`, `alert`, `clear`, `lock`, `service_state`, `start_instance`, `read_status`, `decide` (prints `restore` or `none`; Story 18.5 adds its branch after this), `restore`, `post_check`, `check_space`, plus the EXIT trap.
- `reset.sh` -- READ-ONLY. It exits 1 with "is not running here" when `iris` is not running, so the check starts the container before any reset. It takes about 11 s (E-208) and waits for health itself.
- `ci/saved-copy-age.sh:40-55` -- READ-ONLY sibling for the `%SYS.Task` read (`SC_MasterTask`, `SC_SCDailyTask`, `Suspended`, `LastStarted`) and for the session's `RES` line convention. Its heredoc goes to `ci/stack.sh session`, which is `docker compose exec -T iris iris session IRIS -U <ns>` (`ci/stack.sh:315-318`). The check calls that compose command directly. Use no `$ZTimestamp`, `$Horolog` or other clock read in the session text (`ci/clock.py` scans for them).
- `src/OcuDocket/Product/Production.cls` -- READ-ONLY. `IsRunning()`, `IsItemRunning(name)` and the parameter `Name` (`SC.Core.BP.SCDefaultProduction`). The items today are `OcuDocket Changes` (pool size 1) and `OcuDocket Gate` (pool size 0, so it is not counted, `src/OcuDocket/Ops/GateItem.cls:12`). `OcuDocket Reconciler` and `OcuDocket Weather` (spine, production items table) are counted once later epics add them. `Ens.Director.GetProductionStatus`: state 1 is running and 3 is suspended (`irislib/EnsConstants.inc`). In a terminal session use the numbers, not the macros.
- `contract/status.json`, `contract/common.json` -- READ-ONLY. The fields named under Always. Instants are `%Y-%m-%dT%H:%M:%SZ` UTC (`ci/tier2/status.test.sh:122-140`).
- `src/OcuDocket/Store/State.cls:32-79`, `src/OcuDocket/Core/Config.cls:72-82` -- READ-ONLY. `startsFreshAt` is the earlier of the latest counted press plus `FreshAfter` and the first plus `FreshCap`, in whole minutes, null with the demo setting off or nothing counted. Only an applied or failed press counts. A command with no press record (a feed or a reconcile) never counts (`src/OcuDocket/Flow/Command.cls:20`, `src/OcuDocket/Flow/Changes.cls:66-68`). `State.LatestPressAt()` and `FirstPressAt()` let a test read the press times.
- `ci/install-tier.sh:643-760, 2052-2080` -- READ-ONLY. The probes `write_press_probes` (`ZzApplied` and the area `zz-press`), `ZzRefused` and `ZzFailed`, written into a tree copy at run time. The new stack test writes its own copy of `ZzApplied`, `ZzRefused`, the area (routes `/applied` and `/refused` only) and a `ZzFeed` command with no press (`Run` sets `changed = 1` and returns OK). It sends `ZzFeed` through `OcuDocket.Flow.Gate.Send` in an SC session. These are written into a scratch copy and never committed (copy reason under Design Notes). `ci/stack.sh up --from <copy> --env ...` installs the copy (`ci/install-tier.sh:2731`).
- `demo/tests/stack.test.sh:61-125, 255-270` -- the overlay setup (the stack's `.env` lines, `demo/.env`, `docker compose up -d`, `wait_healthy`, the gate cookie) and the teardown, with the base file's network removed by label. Extract them into the sourced helper `demo/tests/overlay.sh`, and have both `stack.test.sh` and the new `demo/tests/host-check.test.sh` use it. `stack.test.sh` keeps every PASS line it prints today.
- `ci/tests/reset-sh.test.sh:20-90` -- the pattern for the tier-1 test: a fake `docker` on PATH that logs its argv and answers from files in `$FAKE_DIR`, and a fresh case folder for each case.
- `demo/check-exposure.sh` -- run it against the proxy in the stack test as the "every page and call the proxy passes" sweep (Story 18.1). It is unchanged.
- `demo/compose.yml` -- unchanged. `caddy` is on `inside` and `outside`, and `iris` only on `inside`. Add one header comment line saying that the host check reaches the instance from inside `caddy`.
- `demo/.env.example` -- add `DEMO_MIN_FREE_MB=` with a comment: whole megabytes; default 4096; the check alerts below it; `demo/.env` holds it.
- `.gitignore:45-51` -- add `demo/log/*` and `!demo/log/.gitkeep` beside the `demo/state` lines, with a comment.
- `ci/tests/demo-files.test.sh` -- shared surfaces. The `.env.example` names (L193), the pin "no file outside demo/tests/ runs anything in the instance" (L238-240; it must now allow exactly `demo/host-check.sh`), the bash parse list (L243) and the addendum section (L248-283).
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- add a section after the 18.3 section (L260-268), with rows from E-210 (`ci/tests/addendum.test.sh` is read-only and must stay green). Section 3 is L270-290.

## Tasks & Acceptance

**Execution:**
- `demo/host-check.sh` -- Create it as specified under Always and in the matrix. Its header says what it does, how to run it, the files it writes, the environment it reads (`DEMO_MIN_FREE_MB` from `demo/.env`, plus the test-only overrides `DEMO_CHECK_WAIT` and `DEMO_CHECK_BEAT`, whole seconds, anything else meaning the default), that it needs `docker` and `python3`, and that it must not run as root. -- AD-12, AD-14, AD-24.
- `demo/host-check.cron` -- Create the deploy user's crontab line and its comments: `* * * * * cd "$HOME/OcuDocket" && bash demo/host-check.sh >/dev/null 2>>demo/log/host-check.log`. The comments say: install it with `crontab -e` as the deploy user, who is in the `docker` group, never root; the folder is the demo's clone; remove the line to stop the check. Story 18.2 installs it on the server. -- The schedule ships with the story. It is not installed here.
- `demo/log/.gitkeep`, `.gitignore` -- The log folder, ignored apart from its placeholder.
- `demo/.env.example`, `demo/compose.yml` -- As in the Code Map.
- `demo/tests/overlay.sh` -- Create it, sourced by the two stack tests. It defines the overlay setup (ports, gate secrets, the stack's `.env` lines, `demo/.env`, `docker compose up -d`, a wait until healthy, a wait for the proxy, the gate cookie) and the teardown (`docker compose down -v`, `ci/stack.sh down`, the project's networks, and the PASS or FAIL checks for leftovers). `demo/tests/stack.test.sh` uses it, with no change to its rows. -- Rule 2: one copy of the setup.
- `ci/tests/demo-host-check.test.sh` -- Create it (tier 1, no Docker). It copies `demo/host-check.sh` into a scratch tree with a fake `reset.sh`, and puts a fake `docker`, a fake `id` and a fake `date` on PATH. Each case runs under `env -i PATH=<fakes>:/usr/bin:/bin HOME=<scratch>`. Cover every matrix row: the equal boundary and 1 s later; null; the host clock at 1970 and at 2099; stopped, then `start iris` called once and the decision made after it; starting; no container; each status failure (`sign-in.json` not in the demo form, the login refused, the status call failing); each post-check failure, and the suspended task with no heartbeat wait; a heartbeat that moves only on the second read; a `restore` alert when `reset.sh` exits 1 and when the number did not move; space alerts that are raised, held and cleared; a live lock and a dead lock; root; the EXIT trap removing the lock after a failed run. Every case also checks that no argv line logged by the fakes, no log file and no output holds the fixture password or token, that every file written is owned by the running user, and that no `ALERT` appears where none is expected. -- The fast loop, with the decision logic pinned.
- `demo/tests/host-check.test.sh` -- Create it (real stacks; the argument `running` or `stopped`; anything else is a usage error, exit 2). Each part makes a scratch copy of the tree with the probes, starts `ci/stack.sh up --name demo184r` (or `demo184s`) `--from <copy> --env OCUDOCKET_DEMO=1 --env OCUDOCKET_FRESH_AFTER=1 --env OCUDOCKET_FRESH_CAP=2 --env OCUDOCKET_WEATHER_SOURCE=http://gateway:8090/zz-forecast`, sets up the overlay through `overlay.sh`, and acts as cron by running `bash "$dir/demo/host-check.sh"` at the moments the steps below name. It reads the status itself through the proxy, with the gate cookie and the shared account.
  - `running`:
    1. The first run logs `not-due` and the reset number does not move.
    2. Non-press traffic leaves the reset number and `startsFreshAt` (null) unchanged: `check-exposure.sh`, sign-in, refresh and sign-out, the status call, a viewer path, a refused press (409), and `ZzFeed` sent twice. A run after them logs `not-due`.
    3. An applied press through the proxy, a second about 30 s later, then `startsFreshAt` must equal the earlier of `LatestPressAt` + 1 min and `FirstPressAt` + 2 min (read in a session). Runs follow every 10 s: each run whose `serverTime` is before `startsFreshAt` logs `not-due`, and the first run at or after it logs `restore` and `restored`. The status call then shows the reset number plus 1 and nothing due, and the post-check logs no alert.
    4. With `DEMO_MIN_FREE_MB` above the free space, one `ALERT space` over two runs. With 1, one `CLEARED space`.
    5. The log lines are timestamped. No line of either log or of the test's output holds the shared password. Every file under `$dir/demo/log` and `$dir/demo/state` is owned by `id -u`.
  - `stopped`:
    1. Suspend `SC_MasterTask` in a `%SYS` session, `docker compose stop iris`, run the check: it logs `start` and `started`, the instance is healthy, nothing is due, and one `ALERT task` appears with no heartbeat wait.
    2. An applied press, `docker compose stop iris`, a wait until the press is past due (about 70 s), run the check: in that one run it starts the instance, logs `restore` and `restored`, and the status shows the reset number plus 1 and nothing due. The restore brings back the captured task state, so the post-check passes and `CLEARED task` appears.
  - Both parts: teardown through `overlay.sh`, with no `demo184*` stack, container, volume or network left. One `HOSTCHECK` line per part gives the measured seconds: a run with nothing due, a restore run, a start run, and the heartbeat's seconds to move. No secret is printed. -- The AC's local test (AD-22, AD-23).
- `ci/tests/demo-files.test.sh` -- Extend it:
  - the `.env.example` names with `DEMO_MIN_FREE_MB` (nine);
  - `demo/log/*` ignored and its placeholder not;
  - the session pin, so that the only file outside `demo/tests/` reaching into a container is `demo/host-check.sh`; its session text holds no write (`Set ^`, `Kill`, `%Save`, `%Delete`, SQL `INSERT`, `UPDATE` or `DELETE`, `Start`, `Stop`, `Suspend`, `Resume`, `Enable`) and no clock read;
  - `host-check.sh` runs `./reset.sh`, never writes `flag`, uses no `sudo` and no `pgrep`, calls `date` only inside its log stamp, and opens no port (no listener, and no service for it in `demo/compose.yml`), so no path the proxy passes reaches it;
  - the cron line's shape;
  - `bash -n` on the new scripts;
  - the addendum's 18.4 rows and facts. -- Static pins.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- Add the section "The host check (Story 18.4, <date>)" with rows from E-210, each naming Story 18.4:
  - how the check reads (from inside `caddy`, `wget`, the token, the fields) and how it decides;
  - the post-check's reads, its definition of the heartbeat and its measured seconds, and that a session as the container's user works with the demo setting on;
  - the seconds measured on the local stacks (nothing due, a restore run, a start run);
  - the volume: `du -sk /durable` after the install and after a restore, the free space read, and the threshold 4096 MB with its reason (about twice the volume's measured size during Story 18.5's install, plus margin, as an inference);
  - the alert means.
  In section 3, add: "The host check on the demo's server (its cron line, its times and the server's free space): measured on local stacks (<row ids>); pending Story 18.2's deploy." -- The AC says "a threshold the story sets and records".

**Acceptance Criteria:**
- Given the host check runs from the host through the proxy's network, when it reads `sign-in.json`, signs in with the shared account and reads the status call, then it runs `reset.sh` exactly when `startsFreshAt` is not later than `serverTime` in that answer, and a host clock set to 1970 or 2099 changes no decision.
- Given a local stack with the demo setting on and intervals of 1 and 2 minutes, when nothing has been pressed, or only a refused press, `ZzFeed` commands and non-press calls through the proxy have happened, then each run logs `not-due` and the reset number and `startsFreshAt` stay unchanged.
- Given applied presses on that stack, when the runs go on, then no run restores before `serverTime` reaches `startsFreshAt` (the earlier of the latest press plus 1 minute and the first plus 2), the first run at or after it restores, and the status call then shows a new reset number and nothing due.
- Given the instance's container has stopped, when the check runs, then it starts it and restores in the same run if the status is due, and otherwise only starts it.
- Given a restore or a start has just run, when the status call answers again, then the check alerts when a product task is suspended, an OcuDocket item with a pool has no job, the production is not running, or the heartbeat does not move, and it alerts on nothing when all hold.
- Given the volume's free space is below `DEMO_MIN_FREE_MB`, when the check runs, then one alert line is written, none repeats while it stays low, and one cleared line follows once it is above.
- Given any run, when its files and output are inspected, then every action has a timestamped log line, no password or token appears in a log, an alert, the output or a command line, every file is owned by the running user, and a run as root stops before it writes anything.

### Review Findings

Code review, 2026-12-03 (the story's first review; full tier: Blind Hunter, Edge Case Hunter, Verification Gap and Acceptance Auditor, no model override, plus the reviewer's own Rule 2 check). 56 rows, 22 entries after grouping (high 0, medium 11, low 11); 16 rows rejected (appendix). Every patch is applied: tier 1 137 PASS, `ci/tests/demo-files.test.sh` 249 PASS, `ci/tests/addendum.test.sh` 117 PASS, `ci/static-checks.sh` exit 0, and on fresh stacks `demo/tests/host-check.test.sh running` 25 PASS and `stopped` 16 PASS, with no `demo184r` or `demo184s` left.

- [x] [Review][Patch] (medium) The sign-in body with the shared password was an argument of `wget` inside the proxy container (AC 7; Always: "reach `wget` on stdin"). It now goes by `--post-file /dev/stdin`, which the image's busybox 1.37.0 reads from a pipe (measured at review); the fake refuses `--post-data` [demo/host-check.sh:235] -- fix-risk low: one call shape, proven on both stack parts.
- [x] [Review][Patch] (medium) The free space was not read while `iris` runs and is not healthy, so a full volume that makes the instance unhealthy never raised `space` (Always: "On every run in which `iris` is running"; the matrix row "Starting" says nothing else happens, and the review takes the Always line). It is read before the `starting` exit; a `restarting` container is not read [demo/host-check.sh:444] -- fix-risk low.
- [x] [Review][Patch] (medium) The heartbeat's guards (`!= 0`, `-n`) were unpinned, and `heartbeat-zero` could not fail on its own guard: it now reads 0 after a real first value, and `heartbeat-empty` is added [ci/tests/demo-host-check.test.sh] -- fix-risk low.
- [x] [Review][Patch] (medium) Either half of "the production is running" could be removed with the suite green: cases `production-troubled` (running=1, state=4) and `production-not-ours` (running=0, state=1) [ci/tests/demo-host-check.test.sh] -- fix-risk low.
- [x] [Review][Patch] (medium) The cron entry point (a relative `$0`, the clone as the working folder) was never run: case `cronhome` runs the line of `demo/host-check.cron` as written, under `/bin/sh` [ci/tests/demo-host-check.test.sh] -- fix-risk low.
- [x] [Review][Patch] (medium) The stack test's exact alert counts depended on this machine's Docker disk having more than 4096 MB free: the stack's `demo/.env` holds `DEMO_MIN_FREE_MB=1` until step 4 [demo/tests/host-check.test.sh] -- fix-risk low.
- [x] [Review][Patch] (low) The `restore` alert quoted Docker Compose's progress line instead of `reset.sh`'s reason [demo/host-check.sh:271].
- [x] [Review][Patch] (low) E-210 and the section's intro stated things the code does not do (`startsFreshAt` null after a restore; "the python parts print only the three status values"; "a minimal environment"); E-213 and E-214 now say when the free space is read, which line wins and the file modes [addendum.md].
- [x] [Review][Patch] (low) The run log, which the cron line's redirect may create first under cron's umask, was not mode 600, and no test asserted a mode: the check sets it to 600, `hygiene` checks mode 600 on every file under `demo/log` and `demo/state`, and case `runlog-mode` is added [demo/host-check.sh:74].
- [x] [Review][Patch] (low) The stack test's step-2 sign-out used the token from before the refresh and was not asserted: it uses the refreshed token and must answer 200 [demo/tests/host-check.test.sh].
- [x] [Review][Patch] (low) Cases `space-not-running`, `killed` and `env` skipped `hygiene`, and `deadcontainer`, `deadlock` and `env` did not check that no ALERT appears [ci/tests/demo-host-check.test.sh].
- [x] [Review][Patch] (low) `wait_proxy` dropped the last HTTP code from the failure line of both stack tests: it is in `proxy_code` [demo/tests/overlay.sh].
- [x] [Review][Patch] (low) The no-clock pins missed the python parts and `$SYSTEM.SYS.TimeStamp()` or `Horolog()`: the python parts may import json, re and sys only [ci/tests/demo-files.test.sh].
- [x] [Review][Patch] (low) The no-write pin let a verb-prefixed call through (`StopProduction(`, `%DeleteId(`) [ci/tests/demo-files.test.sh].
- [x] [Review][Patch] (low) With two `DEMO_MIN_FREE_MB` lines the first won, unlike an env file: the last wins [demo/host-check.sh:396].
- [x] [Review][Patch] (low) AC 7's ownership clause had no `mutation:` line; the `find ! -user` checks cannot fail for a non-root runner, and the pin is the static no-sudo check [## Verification].
- [x] [Review][Defer] (medium) The token is the `Authorization` header argument of `wget` inside the proxy container for the length of one local call [demo/host-check.sh:239-240] -- deferred: DW-95 escalated (busybox `wget` takes a header only as an argument; fix-risk high).
- [x] [Review][Defer] (medium) A container that stays running and unhealthy, restarting or paused raises no host alert [demo/host-check.sh:431-447] -- deferred: DW-96 by-design (matrix row "Starting"; Story 18.6's outside check alerts when the demo does not answer).
- [x] [Review][Defer] (medium) The post-check owed after a start is lost when that run's restore fails, and the post-check of a restore whose answer was not confirmed never runs [demo/host-check.sh:466-469] -- deferred: occurrence on DW-92 (routed to Story 18.5's pending marker; scope widened in its trailer).
- [x] [Review][Defer] (medium) A stale lock whose PID a live deploy-user process takes (a reboot or a SIGKILL mid-run) makes every run log `skip` [demo/host-check.sh:98-118] -- deferred: occurrence on DW-90 (routed to Story 18.5; scope widened in its trailer).
- [x] [Review][Defer] (medium) The post-check's `iris session` calls (up to about 30 in the heartbeat wait) and the per-minute Bearer call from the proxy's address are not in the license-unit measurement (E-105, E-122) [demo/host-check.sh:239, 300] -- deferred: DW-97 routed to Story 18.8; occurrence on DW-55.
- [x] [Review][Defer] (low) Two spec-forced copies of Epic 1 code: `secs_of`, `read_service` and the folder logic of `reset.sh`, and the press probes of `ci/install-tier.sh` [demo/host-check.sh:44-62, 144-152; demo/tests/host-check.test.sh:68-155] -- deferred: DW-98 wontfix-accepted (reopen_if either function changes in `reset.sh`).

Rejected (16 rows):
- Blind: the compose header misstates who loads `demo/.env` -- false: it names the services that load the file as an env file; the check reads one line and loads nothing.
- Blind: the check never starts a stopped `caddy` -- low: with `unless-stopped` only a manual stop leaves it stopped, and the run raises `status`; starting the proxy is new behavior.
- Blind and Acceptance (the second half of two patched rows): unstamped stderr lines reach the run log through the cron redirect -- low, spec-bound: the cron line is given verbatim under Tasks; what reaches the log that way is the missing-tool line or a shell error.
- Acceptance: review patches changed behavior with no Spec Change Log line -- its fix edits the spec; both readings stay within intent (a change right after a restore leaves a later `startsFreshAt` that is not due; a production with no counted item has lost its timers).
- Acceptance: tests match the check's log words (AD-22) -- low: they read the sub-state words of the check's own run log, whose format the spec fixes as an action word followed by text, not UX wording; a structured rewrite is more than a direct correction.
- Acceptance (information): the `epics.md` lines are the lead's harvest of DW-90 to DW-92.
- Acceptance (information): the Rule 20 move of the spine's E-73 Deferred row is the lead's at the story's close.
- Edge: a restart by Docker's restart policy is not post-checked -- low: the spec's post-check follows the check's own restore or start; tracking the start time adds state.
- Edge: task, items and heartbeat alerts stay active until the next restore or start -- low, spec-bound.
- Edge: an unwritable `demo/state` or a full disk makes every run log `skip` -- low: the 4096 MB alert comes long before a full disk; guards add branches.
- Edge: two runs take over one dead lock in the same second -- low: cron starts one run a minute.
- Edge: a full disk loses the space alert and can empty `alerts.active` -- low: the disk would have to go from 4096 MB free to full inside one minute.
- Edge: `docker` outside cron's `PATH` -- low: Docker Engine from its apt repository is `/usr/bin/docker` on the target host, and the cron line is given by the spec.
- Edge: a root crontab creates a root-owned run log -- false: in root's crontab `cd "$HOME/OcuDocket"` fails, so the redirect, which belongs to the command after `&&`, never runs.
- Edge: the check acts during the daily install -- false: the daily install is the host check's own step under its lock (AD-24, Story 18.5).
- Verification: the `livelock` hygiene lock check and the two verdicts that follow their case -- low: the case's own verdict pins the kept lock, and each extra verdict sits in the block of the case that made its state.

## Spec Change Log

- 2026-12-03, lead spec gate: rulings H1-H3 added at the end of Design Notes.

## Review Triage Log

### 2026-12-03 -- Review pass
- verdicts: 46 findings reported, 40 rows (six repeats of an earlier row share it, noted "also") -- high 0, medium 9, low 31, false 0, maybe-false 0
- findings:
    - `[medium]` `[defer]` Blind: a run that hangs holds the lock, later runs only log skip and nothing alerts (also Edge: a hung docker call) -- real; the fix (a lock-age alert or a timeout on the docker calls) is new behavior outside the spec; recorded in deferred
    - `[low]` `[reject]` Blind: a restarting or unhealthy container produces only starting lines (also Edge) -- the matrix row "Starting" says nothing else happens, so the behavior is the spec; no fix
    - `[medium]` `[defer]` Blind: a failing restore repeats ./reset.sh every minute with no back-off (also Edge) -- real while the fault lasts; a back-off is a product call; recorded in deferred
    - `[low]` `[reject]` Blind: the run log and alerts.log have no rotation (also Edge) -- about 43,000 short lines a month; not met in the contest window; fix adds a mechanism
    - `[low]` `[reject]` Blind: a stopped proxy container is reported as a status alert -- the alert text says the status call could not be read, which is true; not worth a second check
    - `[low]` `[reject]` Blind: DEMO_MIN_FREE_MB with CRLF, quotes or spaces falls back to 4096 without a note (also Edge) -- documented in .env.example (any other value means 4096)
    - `[low]` `[reject]` Blind: the session text write-verb pin is a short list (also Verification gap) -- it screens the two fixed session texts, which the diff and the review read; a longer list adds no assurance
    - `[medium]` `[patch]` Blind: alert-row assertions in demo-files.test.sh match single common words and cannot fail -- the alert row is now matched on the key list as written, and `wget` with its backticks
    - `[low]` `[reject]` Blind: mutation evidence is tier-1 only for ACs 2, 4, 5 and 6 -- the spec says so line by line; the pinning test per AC is the tier-1 case
    - `[low]` `[reject]` Blind: the password is an argument of wget inside the caddy container -- the addendum and the spec state that nothing secret is on the host docker command; no change
    - `[low]` `[reject]` Blind: cron PATH and umask -- the cron line is pinned by the spec as written and the script sets its own umask for every file it creates; the redirect target holds only error text
    - `[low]` `[patch]` Blind: a stray sentence in the header of demo/tests/host-check.test.sh -- wrapped
    - `[low]` `[reject]` Edge: two runs take a dead lock over at once -- cron starts one run a minute; fix adds an atomic rename
    - `[medium]` `[patch]` Edge: after a restore, a change made right after ./reset.sh gives a non-null startsFreshAt that is not due and raised a false restore alert and no post-check -- the success test is now: a higher number and nothing due; case reset-then-press added
    - `[medium]` `[patch]` Edge: an items check passes with no item counted -- a running production with no enabled OcuDocket item with a pool now raises items; case items-none added
    - `[low]` `[reject]` Edge: the production is still starting when the post-check runs -- the real stacks showed no alert after a restore or a start (two runs each); not shown to occur
    - `[low]` `[patch]` Edge: the line "item unreadable" is also read as an item named unreadable -- skipped before the item branch; case item-unreadable added
    - `[low]` `[reject]` Edge: space is not read when the container is down or unhealthy (also Intent) -- the spec reads space on a run in which the instance is up; an unreadable disk is raised as space when it is up
    - `[low]` `[reject]` Edge: a space alert after a failed restore -- the alert is true when raised; no harm named
    - `[low]` `[reject]` Edge: a missing docker or python3 is silent -- the script writes a line to stderr, which the cron line sends to the run log
    - `[low]` `[patch]` Edge: py_status accepted an instant with a trailing newline -- fullmatch
    - `[low]` `[reject]` Edge: skip the run while Story 18.5's daily install runs -- 18.5 hooks in at decide(); not this story
    - `[medium]` `[defer]` Edge: after a start whose status read never answers within 60 s, the start key is already cleared, so the post-check of that start never runs -- the fix needs a marker in demo/state; recorded in deferred
    - `[low]` `[reject]` Edge: a status failure on the second and later runs writes no log line -- one line per action; the repeated failure is not an action and the alert is active
    - `[low]` `[reject]` Edge: the claim that no secret is in a command line (also Blind) -- see the wget row
    - `[low]` `[reject]` Edge: the claim that space is read on every run -- see the space row
    - `[low]` `[reject]` Edge: the claim that every action has a log line -- the sign-in, the reads and the sign-out are parts of the one status action; the run log names each decision and each change
    - `[low]` `[reject]` Edge: task, items and heartbeat clear only at the next post-check -- they are checked only after a restore or a start, by the spec
    - `[low]` `[reject]` Edge: pin every exec in the script to three shapes -- the test already pins the session texts and the shapes of the calls; a further pin adds no finding
    - `[medium]` `[patch]` Gap: the clear of restore, items, heartbeat and instance has no test -- cases restore-clears (clear, then a new alert), items-clears, heartbeat-clears, instance-clears added; each pass line removed in turn goes red
    - `[medium]` `[patch]` Gap: the in-run retry of the status call after a start and after a restore is unpinned -- cases start-retry and restore-retry added with a fake status call that fails by call number; read_status_wait replaced by read_status goes red
    - `[medium]` `[patch]` Gap: the fake never checks the login body, the headers or the token on stdin -- the fake now writes badshape and fails the call when one is missing, and every case ends by checking it; removing the Bearer header goes red
    - `[low]` `[patch]` Gap: no test for the lock on a run ended by a signal -- case killed added (TERM during a hanging call: exit 143, lock gone); removing the cleanup goes red
    - `[low]` `[reject]` Gap: the file-owner check cannot fail in tier 1 -- it is the second half of a stack-test row that runs the files on a real mount; kept as a screen
    - `[low]` `[patch]` Gap: the viewer path code is printed and not asserted -- the stack test asserts 200
    - `[low]` `[reject]` Gap: two verdicts read the case just before them -- they are written after their own case in one block by intent; a new case would repeat the setup
    - `[low]` `[reject]` Gap: the AC 5 mutation line names the Suspended test only -- items and heartbeat each have a case and, now, a clear case with a mutation
    - `[low]` `[reject]` Gap: secs_of fallback and the strict DEMO_MIN_FREE_MB match are not run on a bad value -- the defaults are the documented values; no harm named
    - `[low]` `[reject]` Gap: the state paused is not run -- it takes the same branch as restarting, which is run
    - `[low]` `[reject]` Intent alignment: a descriptive report with no defect; the readings differ on where space is read and when the post-check runs, and the diff takes the readings the matrix gives

## Design Notes

**Governing ADs:** AD-24 (the host check each minute from the host through the proxy's own network, starting a stopped container, `demo/` only, nothing set on a running instance), AD-12 (a restore is the flag and a restart; `reset.sh` is its only writer; the due rule; the intervals as configuration), AD-14 (the status fields; the decision from two values of one answer; no interval or clock of its own; `sign-in.json` read by the host check), AD-16 (the shared account, a token sign-in that takes no license unit), AD-17 (nothing is set on an instance after its capture; the check only reads), AD-22 (tiers; tests name states), AD-23 (stacks only through `ci/stack.sh`). No AC contradicts an AD.

**Decided in-stage:**
- After a start, the check decides by the same rule (AD-14 names the condition, and FR-38 says "as it was, and starts fresh by FR-37's rule"). A press made before the stop restores once its instant has passed. The check does not restore merely because `startsFreshAt` is not null.
- The alert means is the host file `demo/log/alerts.log`, read by the owner on the server. Every alert goes through one function, so a later outward sender adds one call there. No outward service is set up (owner-only).
- The heartbeat is `SC_MasterTask`'s `LastStarted`, which moves each minute (E-86), read twice. The scheduled tasks counted are the product's two (`SC_MasterTask`, `SC_SCDailyTask`; E-86). "OcuDocket's timers" are the production's enabled `OcuDocket *` items with a pool. Today that is `OcuDocket Changes`, and the reconciler and the weather service join by the same rule when they are added.
- A start is `docker compose start iris` on an existing container. A missing container is an alert, because a new install is Story 18.5's or the owner's.
- A bounded wait (for health after a start, for the heartbeat) is a timeout and not a restore interval. The host's clock stamps log lines only.
- A run with nothing due writes one `not-due` line (about 1,440 short lines a day), which shows that the check itself runs.
- The schedule is a crontab line: cron is on Ubuntu 24.04 by default, and a user timer under systemd would need lingering set by an administrator.
- `DEMO_MIN_FREE_MB` default 4096 is a working default (inference from E-52 and E-60: about 0.4 GB for the durable folder and about 1 GB with the saved copy; Story 18.5 keeps two volumes side by side), recorded in the addendum with the measured size.
- Free space is read inside the container, because the deploy user cannot read Docker's volume folder on the host.
- The probes are copied rather than shared (Rule 2): `write_press_probes` sits inside `ci/install-tier.sh`, which Epic 1 owns and which cannot be sourced. The copy is about 60 lines in a test, written at run time and never committed under `src/`.
- `demo/tests/overlay.sh` holds the overlay setup once for both stack tests (Rule 2). The stack test is split into two parts so that each finishes inside one 10-minute call.

- Decided in-stage (implement): `DEMO_CHECK_POLL` (whole seconds, default 5) is a third test-only override beside `DEMO_CHECK_WAIT` and `DEMO_CHECK_BEAT`: it is the seconds between two looks while a wait runs (reset.sh has the same kind of override). The check's own `secs_of` is a copy of `reset.sh`'s (that file is read-only here and a sourced helper would be a new shared file; the contract of the function is identical).
- Decided in-stage (implement): the token and the sign-in body go to the container's shell on stdin and `exec wget` receives the Bearer header as its own argument inside the container; nothing secret is an argument or environment value of the `docker` command on the host (the spec's wording). A start that failed (`start` active) and whose container is later healthy gets the post-check in that later run, then `pass start`. A state other than running, exited, created, dead (for example `paused`) logs `starting` and does nothing. After a start the first status read is retried for up to 60 s. The restore check waits up to 120 s for the status call after `./reset.sh`. A suspended task of either product task skips the heartbeat wait.
- Decided in-stage (implement): the stack test builds its tree copy as `ci/stack.sh` does (the working tree through a temporary index, then `ci/release-tree.sh`), because `--from` needs an assembled tree; the probes are written into that copy. The `running` part also prints `durable_kb_after_install` and `durable_kb_after_restore` for the addendum row E-213.

**Veto-window candidates (the spec proceeds on the working default):**
1. Security posture: a host tool in `demo/` now runs `docker compose exec` (read-only sessions in the instance, `df`, and `wget` in the proxy). Story 18.1's pin "no file outside demo/tests/ runs anything in the instance" is narrowed to that one file, with a pin that its sessions hold no write.
2. The free-space threshold 4096 MB, and the alert log as the one alert means until an outward sender is chosen.

**Lead follow-up (Rule 20):** at the story's close, move the spine's `## Deferred` row "The audit records that refused requests write on the demo (E-73)" out of Deferred, citing the new rows.

**Seam for Story 18.5:** the daily install hooks in after `decide`: in place of a due restore, or when nothing is due. It adds the removal of the daily-install marker to the EXIT trap (DW-80), and reuses `post_check` after its switch.

**Integration ACs, Consumed-by / Consumes:**
- Consumes: Epic 1's `sign-in.json`, the platform's token calls, the status call, `reset.sh`, `ci/stack.sh` and `OcuDocket.Product.Production`; Story 18.1's overlay, proxy and `check-exposure.sh`.
- Integration AC: `demo/tests/host-check.test.sh` runs the check as a consumer of the real status call and `reset.sh` on an instance with the demo setting on, through the proxy's container. The effect is a new reset number seen through the proxy.
- Consumed-by: Story 18.5 extends the check (daily install, marker, `post_check`); Story 18.2 installs `demo/host-check.cron` on the server.
- Ledger inbox: none.

**Lead rulings at the spec gate (2026-12-03, unattended, policy 7fb552c):**
- H1 (veto, U-42): the host check's `docker compose exec` use (read-only sessions and `df` in the instance, the token sign-in from the proxy container) is kept; the narrowed 18.1 pin and the new no-write/no-clock pin stand.
- H2 (veto, U-42): `demo/log/alerts.log` is the one host-side alert means in this story; the free-space threshold 4096 MB is a working default, recorded in the addendum as such. How a host alert reaches the owner is DW-88, routed to Story 18.6 (not this story's work).
- H3 (decide): after a start, the check restores only when the status call says due (AD-14; FR-37's press rule is the status call's own). "Timers" = OcuDocket's production items with a pool; "heartbeat" = `SC_MasterTask`'s last start moving; schedule = a crontab line shipped in `demo/`, installed live by Story 18.2's deploy.

## Verification

**Commands:**
- `(loop) bash ci/tests/demo-host-check.test.sh` -- expected: all PASS, exit 0
- `(loop) bash ci/tests/demo-files.test.sh` -- expected: all PASS, exit 0
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/host-check.test.sh running` (timeout 600000) -- expected: all PASS, one `HOSTCHECK` line, no `demo184r` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/host-check.test.sh stopped` (timeout 600000) -- expected: all PASS, one `HOSTCHECK` line, no `demo184s` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/stack.test.sh` (timeout 600000) -- expected: the same PASS rows as before the change, all PASS, no `demo181` left
- `(once) TMPDIR="$SCRATCH" bash demo/tests/proxy.test.sh` (timeout 600000) -- expected: all PASS
- `(once) bash ci/static-checks.sh` -- expected: exit 0 (only `reset.sh` writes the flag; the clock check)
- `(once) for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null || echo "FAIL $t"; done` (timeout 600000) -- expected: no FAIL line
- `(once) for t in ci/tests/[n-z]*.test.sh; do bash "$t" >/dev/null || echo "FAIL $t"; done` (timeout 600000) -- expected: no FAIL line

`$SCRATCH` is the session's scratchpad. Run the stack tests one per call. Install `web/node_modules` (`npm ci --ignore-scripts` in `web/`) if it is missing.

**Shared surfaces:** `ci/tests/demo-files.test.sh` (the `.env.example` names, the session pin, the parse list, the addendum rows); `.gitignore`; `demo/tests/stack.test.sh`'s setup, moved into `overlay.sh`; the addendum's section 2 rows and section 3 list (`ci/tests/addendum.test.sh`); the cap of `ci/stack.sh` (stacks run one at a time); the `ci/tests/*.test.sh` glob of the CI workflow (one more file).

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Throwaway environments:** the `ci/stack.sh` stacks `demo184r`, `demo184s` and `demo181`, and the projects `ocd-epic18-proxy-*`, each started and removed by its own test. Suspending a task, pressing and stopping a container happen only on those stacks. Nothing runs on slot B or on any `c50-slot-*`, and nothing remote is contacted.

**Mutations (Rule 19, one per AC; observed 2026-12-03, each applied to `demo/host-check.sh`, observed red, restored with `cp` to a byte-identical file):**
- mutation: AC 1: `<=` becomes `<` in the due comparison -> tier-1 "due at the equal instant" (and the 1970 and 2099 equal-instant cases, "stopped and due") red. The decision made against the host's `date` -> tier-1 "the host clock at 1970: the equal instant still restores" and "the host clock at 2099: 1 s before due still does not restore" red.
- mutation: AC 2: `decide` also restores when `startsFreshAt` is null -> tier-1 "nothing due: one not-due line ..." red (the stack test's `running` step 1 reads the same log line; only the tier-1 red was observed).
- mutation: AC 3: `bash ./reset.sh` replaced by `true` in the restore step -> `demo/tests/host-check.test.sh running` red: "the restore", "the status call shows reset number ...", "the post-check ... raises no alert" and "no heartbeat line" FAIL (no new reset number, `ALERT restore`).
- mutation: AC 4: `docker compose start iris` replaced by `true` -> tier-1 "stopped, nothing due", "stopped and due" and "a dead container is started" red (the stack test's `stopped` was not run with this mutation).
- mutation: AC 5: the `Suspended` test dropped from the post-check (`if false`) -> tier-1 "suspended-task", "suspended-daily" and "a start whose post-check passes clears the task alert once" red (the stack test's `stopped` step 1 was not run with this mutation).
- mutation: AC 6: the active-key test dropped from `raise` -> tier-1 "free space low on two runs: one ALERT space line" and "space above the threshold again" red (the stack test's `running` step 4 was not run with this mutation).
- mutation: AC 3 (review pass): the success test of `restore_instance` returned to `startsFreshAt` null -> tier-1 "a new number and a change made right after it" red; `read_status_wait 120` replaced by `read_status` -> "a status call that answers only on the third try after the restore" red.
- mutation: AC 5 and AC 6 (review pass): each of `pass restore`, `pass items`, `pass heartbeat` and `pass instance` removed in turn -> tier-1 "restore: one alert, one cleared line ...", "items: one alert, then one cleared line ...", "heartbeat: one alert, then one cleared line ..." and "instance: one alert for the missing container ..." red; the zero-item test (`seen -lt 0`) -> "a running production with no item that has a pool" red; the `item unreadable` skip removed -> "an unreadable item list" red.
- mutation: AC 7 (review pass): the Bearer header removed from the status call -> every case's hygiene "a login or status call was not shaped as the check must send it" red; the lock removal in `cleanup` -> "a run ended by TERM while it holds the lock" red (and every hygiene "the lock is still there").
- mutation: AC 7: the login body passed as a `--post-data` argument of the docker command instead of stdin -> every tier-1 case's hygiene check red ("a secret appears"). The root refusal removed (`if false`) -> tier-1 "run as root" red.

**QA additions (QA stage, 2026-12-03; uncommitted):** no new test file; two existing files extended.
- (QA) `ci/tests/demo-host-check.test.sh`: the hygiene run at the end of every case also checks that the run's stdout is the tail of the run log, and that no call of the check names the restore flag or `/durable/ocudocket` and no file named `flag*` appears (reset.sh is the only writer). 120 PASS before and after.
- (QA) `demo/tests/host-check.test.sh` (`running`): after the traffic that never counts (a refused press, ZzFeed twice, the exposure sweep, sign-in, refresh, sign-out, status, a viewer path) the restore flag in `/durable/ocudocket` is absent. Green on a fresh `demo184r` stack (all PASS, HOSTCHECK line printed, no `demo184r` left).
- mutation: AC 7 (QA): the log line no longer printed to stdout -> tier-1 hygiene "the run's stdout is not the lines it logged" red in 54 cases; file restored byte-identical.
- mutation: AC 3 and 7 (QA): the restore step also writes the flag through `docker compose exec` -> tier-1 hygiene "the check touched the restore flag" red in 11 cases; file restored byte-identical.
- mutation: AC 2 (QA): the flag planted in the instance before the new stack check -> `demo/tests/host-check.test.sh running` "the restore flag is present after traffic that never counts" red; file restored byte-identical.

**Code review additions (2026-12-03; each mutation applied to a scratch copy of the patched tree, or to `demo/host-check.sh` itself for the static pins and restored with `cp`, hash unchanged):**
- mutation: AC 7 (cr): the sign-in body passed again as `IFS= read -r b; exec wget ... --post-data "$b"` -> tier-1 hygiene "a login or status call was not shaped as the check must send it" red in every case that signs in (37 FAIL before the run was stopped).
- mutation: AC 6 (cr): `check_space` dropped from the not-healthy branch -> "state 'running starting' ...", "state 'running unhealthy' ...", "state 'running ' ..." (each "1 free-space read") and "a running instance that is not healthy: the free space is read, and low space raises one ALERT space" red.
- mutation: AC 6 (cr): `tail -n 1` back to `head -n 1` in `min_free_mb` -> "DEMO_MIN_FREE_MB=100, the last of its two lines in demo/.env ..." red.
- mutation: AC 5 (cr): `&& [ "$now" != 0 ]` dropped -> "heartbeat-zero: exactly one alert, heartbeat" red; `[ -n "$now" ] &&` dropped -> "heartbeat-empty: exactly one alert, heartbeat" red.
- mutation: AC 5 (cr): the `state` half of the production test dropped -> "production-troubled: exactly one alert, items" red; the `running` half dropped -> "production-not-ours: exactly one alert, items" red.
- mutation: AC 3 (cr): the Compose-progress filter removed from the `restore` alert -> "reset.sh exits 1: alert restore with reset.sh's reason, no restored line, no post-check" red.
- mutation: AC 1 and AC 7 (cr): `*/*)` changed to `/*)` in the folder logic -> "the cron line as written: exit 0, nothing on stdout, one not-due line in the clone's run log (mode 600), nothing written beside the clone" and its hygiene red.
- mutation: AC 7 (cr): the run log's `chmod 600` line removed -> "a run log that another shell created with mode 644 is set to 600 ..." and "the cron line as written ..." red; `umask 077` changed to `umask 022` -> hygiene "a file the check wrote is not mode 600" red in 38 cases.
- mutation: AC 7, ownership (cr): `sudo` put before the `mkdir` of the log folders -> `ci/tests/demo-files.test.sh` "the host check uses sudo, pgrep, ssh, scp or rsync" and "a demo script runs ssh, scp, rsync or sudo" red. The `find ! -user` checks of both tests are screens that a non-root runner cannot fail.
- mutation: AC 1 and AD-24 pins (cr): `Set x = ##class(Ens.Director).StopProduction()` added to the session text -> "the host check's session text calls a method named for a change" red; `import time` added to the status parser -> "the host check's python parts" red; `$SYSTEM.SYS.TimeStamp()` added to the session text -> "the host check's session text reads the clock" red.
- not observed (cr): the stack test's `DEMO_MIN_FREE_MB=1` fixture matters only on a machine with less than 4096 MB free on its Docker disk; this one had 335,858 MB.
- (cr) Real stacks after the patches: `running` 25 PASS (HOSTCHECK not_due_run=1s restore_run=28s heartbeat=16s free_mb=335858), `stopped` 16 PASS (start_run=6s start_and_restore_run=69s heartbeat=51s); no `demo184r` or `demo184s` container, volume or network left.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `demo/host-check.sh` runs each minute from cron (`demo/host-check.cron`). It starts a stopped `iris` container, reads `sign-in.json`, signs in as the shared account and reads the status call from inside `caddy`, and runs `./reset.sh` when `startsFreshAt` is not later than `serverTime` of that answer. After a restore or a start it reads the product's two scheduled tasks, the production items and the heartbeat; on every healthy run it compares the volume's free space with `DEMO_MIN_FREE_MB`. Each action is a timestamped line; each alert is a line of `demo/log/alerts.log`, raised once and cleared once.

**Files changed.**
- `demo/host-check.sh`, `demo/host-check.cron`, `demo/log/.gitkeep`: the check, its crontab line and the log folder.
- `demo/.env.example`, `demo/compose.yml`, `.gitignore`: the threshold name, one header comment, the ignored log files.
- `demo/tests/overlay.sh`, `demo/tests/stack.test.sh`, `demo/tests/host-check.test.sh`: the shared overlay setup and the real-stack test (`running`, `stopped`).
- `ci/tests/demo-host-check.test.sh` (new, outside `demo/`): the tier-1 test with a fake `docker`, `id`, `date` and `reset.sh`.
- `ci/tests/demo-files.test.sh`, the architecture addendum (rows E-210 to E-214): the static pins and the measurements.

**Review.** 46 findings reported by four layers (40 rows in the triage log). Patched: 5 medium (the `restore` success test after a change made right after `./reset.sh`; an items check that passed with no item counted; the clear of `restore`, `items`, `heartbeat` and `instance` untested; the in-run status retry unpinned; the fake not checking the shape of the sign-in and status calls) and 5 low (the `item unreadable` line, an instant with a trailing newline, the signal-exit lock test, the viewer-path code, a header comment) plus the vacuous alert-row pins. Deferred: 3 (a hung docker call holds the lock with no alert; a failing restore repeats every minute; the post-check of a start whose status read never answers). The rest are rejected with reasons in the log.

**Follow-up review recommended: true.** Patched medium entries: 5 (more than two). The unverified risk: the changed success test of `restore_instance` and the zero-item rule were each run on the real stacks once after the change (running and stopped parts, no alert), not repeated.

**Verification.** `ci/tests/demo-host-check.test.sh` 120 PASS, `ci/tests/demo-files.test.sh`, `ci/tests/addendum.test.sh` no FAIL. `demo/tests/host-check.test.sh running` and `stopped` pass (HOSTCHECK lines printed, no `demo184r` or `demo184s` left). `demo/tests/stack.test.sh` 30 PASS, `demo/tests/proxy.test.sh` 611 PASS, `ci/static-checks.sh` exit 0, both `ci/tests` sweeps print no FAIL. Mutations observed red for each patched test, and the file restored byte-identical.

**Residual risks.** The three deferred items; the host's cron, `docker` group and server free space are measured only on local stacks (Story 18.2 installs the line live).
