---
title: 'Story 1.3: Restores and stacks that are safe to repeat: the hardened capture and restore, the ready marker and `ci/stack.sh`'
type: 'feature'
created: '2026-11-30'
status: 'done'
baseline_revision: '39e9f9e2cf6626b69bdc740f6f7752852e83e2f4'
baseline_commit: '39e9f9e2cf6626b69bdc740f6f7752852e83e2f4'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-context.md'
warnings: [multiple-goals, oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** A capture or restore whose copy fails keeps its flag but nothing says so, so `install.sh` and `reset.sh` wait out 600 s or 300 s with no reason (DW-2). After-start never checks the package version on a captured volume, there is no ready method in `OcuDocket.Core`, and there is no `ci/stack.sh`: every later tier 2/3, browser and install test needs its own stack per lane, a free port, a cap on stacks per machine, and `reload` as the one way new code reaches a captured instance.

**Approach:** Harden `docker/before-start.sh` and `docker/after-start.sh`: a failed or impossible copy writes `failed`, the version is checked on every captured start, and a new flag verb `reload` restores, runs the whole installer and captures again. `reset.sh` reports `failed`. Add `OcuDocket.Core.SavedCopy.IsReady()`. Add `ci/stack.sh`, built on `install.sh`, `reset.sh` and `ci/release-tree.sh`. Prove it in the install tier with forced copy failures, a version refusal, a reload, a re-created container and a token kept across a restore. Record the results in the addendum and finish the README's reset part.

## Boundaries & Constraints

**Always:**
- Spine ADs govern (see Design Notes): AD-12 and AD-17 for the container commands, AD-22 and AD-23 for stacks.
- Before-start and after-start write nothing to standard error and always exit 0.
- Before-start removes `ready` and `failed` first. Every copy is made under a temporary name and renamed when complete. The earlier folder and the flag stay when a copy fails. `ready` is written last, and only by after-start, only on a start with no flag and with a saved copy whose package version equals the image's.
- `reset.sh` is the only writer of the flag `restore`, and `ci/stack.sh reload` the only writer of `reload`. Nothing inside the instance writes a flag.
- Each `failed` message is one plain line saying what happened and what to do. It holds no raw error text from IRIS, no password and no machine path.
- `ci/stack.sh` holds no install or restore logic: it runs `./install.sh` and `./reset.sh` inside the stack's own folder. It runs on macOS bash 3.2 and Linux bash.
- Runtime checks run only in throwaway projects that the install tier or `ci/stack.sh` starts under a temporary root, and remove themselves (`--down`, `ci/stack.sh down`). Slot A (`server: "ocudocket-slot-a"`, `namespace: "SC"`, identity checked first) is used only to load, compile and run the unit tests of `OcuDocket.Test.Core` and `OcuDocket.Test.Ops`.
- Public text: US spelling, no absolute machine path, no other entry or entrant named, no InterSystems source pasted, no password in any file or log.

**Never:**
- No later story's work: no dataset or IPM three cases (1.9), no Python or step switch (1.10), no change item, press record or `startsFreshAt` (1.12), no demo setting or host check (1.13, Epic 18), no reference-figure comparison (1.14).
- Never touch `irislib/`, `irissys/`, `HSCUSTOM`, any `c50-slot-*` container or volume, the container holding host port 52773, or any compose project this run did not start. No machine-wide lock file. No new third-party dependency, no pip.
- Never edit `README.md` at the root, `release/steps`, `.claude/`, `_bmad/` or `CLAUDE.md`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Capture copy fails (DW-2) | First install; a root-owned folder `saved.tmp` holding a file is planted in the sibling folder | The flag `capture` stays and there is no `saved/`. The log says `capture FAILED`. `failed` holds a plain line, and the container keeps running. `./install.sh` prints that line and exits 1 well before 600 s | Remove the obstacle and run `docker compose restart iris`: the capture completes and the container becomes healthy |
| Restore copy fails (DW-2) | Captured stack; a root-owned folder `/durable/iris.tmp` holding a file | The flag `restore` stays. The durable folder is kept: an account created after the capture still signs in, and `resetNumber` is unchanged. `failed` is written, and `./reset.sh` prints it and exits 1 well before 300 s | Remove the obstacle and restart: the restore completes and `resetNumber` is +1 |
| Restore with no saved copy, or an empty or unknown flag (DW-2) | Flag `restore` with no `saved/`; or a flag that is empty or holds `bogus` | Nothing is copied, the flag stays, and `failed` names the cause (an unknown verb is quoted) | `./reset.sh` (it overwrites the flag) recovers when a saved copy exists |
| Captured start, same version | No flag, `saved/` present, the image's `module.xml` version equals the installed `ocudocket` version | Nothing is loaded. After-start writes `ready` last | none |
| Captured start, other version | As above, but the versions differ | No `ready`. `failed` holds a plain line naming both versions and saying to install on a new volume, or to run `ci/stack.sh reload` on a test stack. The installed version is unchanged | The install or reset that waits on it prints the line, exit 1 |
| A flag left at after-start | The flag `capture` or `restore` (the copy failed) | Nothing is installed, and no marker is written. A `failed` written by before-start is left in place | none |
| Reload | `ci/stack.sh reload` on a captured stack with changed source (a new version) | The image is rebuilt. Flag `reload`, then the container is recreated. Before-start restores the saved copy and keeps the flag. After-start runs the whole install and replaces the flag with `capture`. The restart captures. The status call shows a new `capturedAt`, an account made after the old capture is gone, and the installed version is the new one. In the log, no `after-start: ready` line falls between `reload begins` and `capture done` | Installer fails: `failed` is written and the flag `reload` stays, so the next start restores again first. `ci/stack.sh` prints the line, exit 1 |
| Reset number | Many restores, then a new capture on the same volume | Each restore adds exactly 1. A capture writes max(capture epoch seconds, previous + 1), so the number never repeats | none |
| Re-created container | `docker compose up -d --force-recreate` with no flag | Same `capturedAt`, `resetNumber` and `restoredAt`. `saved/` is present, and an account created before the re-create still signs in | none |
| Token across a restore | An access token issued after the capture, used after `./reset.sh` | The observed status code is recorded in the addendum, and the tier asserts that code | none |
| Stack up | `ci/stack.sh up --name t` in worktree `epic-1` | Project and folder `ocd-epic-1-t` under the stack root. The port is free, in 24000-24999 (below every ephemeral range), and pinned in its `.env`. The install runs, and `key=value` lines are printed (`project`, `dir`, `port`, `url`). A second `up` on a healthy stack installs nothing and prints the same port | Port or install failure: see "Install stops" |
| Cap | `OCD_STACK_CAP` (4) or more `ocd-*` compose projects exist, in any state | Waits with jitter up to `OCD_STACK_WAIT` (300 s) for a free place. On timeout it prints a plain line naming the projects and exits 1, having started nothing | none |
| Lock-free race | Two `up` calls pass the count together and overshoot the cap | After `docker compose create`, each one ranks the `ocd-*` containers by creation time, then by name. One ranked above the cap removes its project and waits again | none |
| Install stops | `./install.sh` exits non-zero inside a stack | The project and its volume are removed, a new port is picked, and the stack is installed once more on a new volume | A second failure prints both messages, removes the project and exits 1 |
| Integration | `ci/install-tier.sh --stack` reads `ci/stack.sh info` | Status call on `url`: 200, an envelope, and `features` holds `status`. After `ci/stack.sh restore`, `resetNumber` +1. After `ci/stack.sh down`, no project, volume or folder is left | none |

</intent-contract>

## Code Map

- `docker/before-start.sh` -- Flag dispatch at L26-63 (`capture` L33-44, `restore` L45-59, unknown verb L60-62). `put()` writes through `.tmp` plus `mv`. Wrap: `{ { … } >>log 2>&1; } 2>/dev/null; exit 0`. Extend in place: one copy function shared by `restore` and `reload`, a `fail_with <line>` that writes `failed`, a check on the `rm -rf` of a temporary name, and the max rule for the capture's number.
- `docker/after-start.sh` -- L21-24 do nothing while a flag exists. L26-33 write `ready` when `saved/` exists. L35-64 are the install session (`after-start.cos`): `RESULT OK|FAILED`, then `put flag capture` and `kill -TERM 1`. Extend: the flag `reload` takes the install branch and keeps `failed` untouched on other flags. The version check runs before `ready`, through one short `iris session IRIS -U SC` that prints `VERSION <x>` (`%IPM.Storage.Module` `NameOpen("ocudocket").VersionString`, as in `after-start.cos` L4). The image's version is the `<Version>` element of `/opt/ocudocket/pkg/module.xml`.
- `docker/after-start.cos` -- install session. Reused unchanged for `reload`: IPM `load` of an installed module loads it again and runs both `Invoke` steps.
- `docker/healthcheck.sh` -- already reads only the marker. Keep it.
- `reset.sh` -- wait loop at L77-88. Add a `failed` read like `install.sh` L167-174. Count `failed` only when it is newer than the flag this script wrote (`test failed -nt flag`), or the flag is gone. Before-start removes a stale `failed` first, but `docker compose restart` returns before before-start runs.
- `install.sh` -- unchanged. It already prints `failed` and exits 1 (L169-174), and it tolerates the capture restart. `ci/stack.sh` runs it to install and to wait.
- `ci/release-tree.sh --ref <tree-ish> <out>` -- assembles a tree. Story 1.2's QA built the working tree with a temporary index: `GIT_INDEX_FILE=<unused path> git read-tree HEAD && git add -A && git write-tree`.
- `ci/install-tier.sh` -- `down_tree` L69-73, `iris_script` L160-162, `wait_status`, `token`, `check_envelope`, the reset at L429-454 and the custom stack at L456-488. Modes are `--down` and `--no-bash`. Extend; do not fork.
- `ci/tests/container-scripts.test.sh` -- hermetic cases on a temporary `OCUDOCKET_DURABLE`. A fake `iris` on `PATH` echoes its stdin (L63-68). The flag-kept cases are at L42-60. Extend with the new rows.
- `ci/tests/reset-sh.test.sh`, `ci/tests/install-sh.test.sh` -- the fake-`docker` pattern to copy for `ci/tests/stack-sh.test.sh`.
- `ci/static-checks.sh` -- README content checks L95-125. `ci/tests/static-checks.test.sh` -- `mutant "<label>" "<FAIL text>" "<edit>"`.
- `ci/tests/package-files.test.sh` -- pins `ci.yml` as data (the glob step, and no test file named in it). Update it when the install job gains a step.
- `src/OcuDocket/Core/SavedCopy.cls` -- `Folder()` (empty on the IPM path), `Read(name)`. Add `IsReady()` here. Test double: `src/OcuDocket/Test/Core/SavedCopyFolder.cls`, which overrides `Folder()`.
- `src/OcuDocket/Core/Config.cls` -- owns `^OcuDocket.Config`, and `Record()` stores `asOf` and `dataset`. Add the install-end record next to them. `src/OcuDocket/Ops/Installer.cls` `Install()` L32-42 calls it as its last step.
- `src/OcuDocket/Test/Core/{SavedCopyTest,ConfigTest}.cls`, `src/OcuDocket/Test/Ops/InstallerTest.cls` -- extend. Each test makes its own folder and keeps `^OcuDocket.Config` as it found it.
- `docs/readme/20-reset.md` -- the README's reset part.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- §2 ends at E-78, and new rows start at E-79. E-75 already records the ownership of a new volume. Update §3 "Not tested".
- Product tasks (cite only): `SC.Tasks.TaskScheduler` `createMasterTask` and `createDailyTask` create the `%SYS.Task` rows `SC_MasterTask` and `SC_SCDailyTask`. These are the product's two scheduled tasks (inference from their names; read them on a stack before relying on it).
- Image facts: the user is `irisowner` (51773), and `docker compose exec -u root` works on a throwaway stack. There is no `rsync` and no `python3` in the image.

## Tasks & Acceptance

**Execution:**
- `docker/before-start.sh` -- Each failure path writes `failed` (one plain line) besides the log, and keeps the flag:
  - a capture copy that fails;
  - a restore or reload copy that fails, or that finds no `saved/`;
  - an empty or unknown verb.

  Add `reload`: the same copy as `restore`, which leaves `reset-number` and `restore-time` as they are and keeps the flag. A capture's `reset-number` is max(its epoch seconds, the previous number + 1). A temporary name that cannot be removed counts as a failed copy. -- DW-2, AD-12.
- `docker/after-start.sh` -- With a flag `reload` and a saved copy, run the install session. On OK, put `capture` in place of `reload` and send TERM to process 1. On FAILED, write `failed` and keep the flag. With any other flag, do nothing, and never remove `failed`. On a captured start with no flag, check the version before `ready`: if it differs, or cannot be read, write `failed` and no marker. -- AD-17, DW-2.
- `reset.sh` -- While waiting, print a fresh `failed` (newer than the flag it wrote) and exit 1, with the `docker compose logs iris` hint. -- DW-2.
- `src/OcuDocket/Core/Config.cls` -- Add `RecordInstallEnded()`, which writes `^OcuDocket.Config("installEnded")` = `Clock.Now()`, and `InstallEnded()`, which reads it (empty when absent).
- `src/OcuDocket/Ops/Installer.cls` -- `Install()` calls `RecordInstallEnded()` as its last step, after `Record()`. A later installer step goes before it.
- `src/OcuDocket/Core/SavedCopy.cls` -- `IsReady() As %Boolean`. When `Folder()` is set, `ready` exists in it. When it is empty (the IPM path), `Config.InstallEnded()` is not empty. This is the one ready method.
- `ci/stack.sh` -- New. Usage (exit 2 on a bad call):
  ```
  ci/stack.sh up|reload [--name N] [--ref R | --from DIR]
  ci/stack.sh restore|info [--name N]
  ci/stack.sh down|session [--name N | --dir DIR]   (session: <namespace> argument, lines on stdin, prints the output)
  ci/stack.sh ls
  ```
  - Project and folder: `ocd-<lane>[-<name>]` under `$OCD_STACK_ROOT` (default `${TMPDIR:-/tmp}/ocd-stacks`). The lane is `OCD_STACK_LANE`, else the basename of `git rev-parse --show-toplevel`, else the basename of the tree that holds the script, made lowercase `[a-z0-9-]`.
  - Source: by default the working tree, uncommitted and untracked-not-ignored files included (a temporary index, then `ci/release-tree.sh --ref`). `--ref` takes a tree-ish, and `--from` copies an assembled tree.
  - `up`: the cap check, a port, `.env` with `OCUDOCKET_WEB_PORT` only, `docker compose create`, the race check, `./install.sh`, then the retry on a new volume.
  - `restore` runs `./reset.sh`.
  - `reload`: re-assemble the tree (keep `.env`), `docker compose build`, write the flag `reload` through `docker compose exec -T iris` (a temporary file, then `mv`), `docker compose up -d --force-recreate --no-build`, then `./install.sh` to wait.
  - `down`: `docker compose down -v --rmi local`. It removes the folder only for `--name`.
  - `info` prints `project=`, `dir=`, `port=` and `url=`. `ls` lists the `ocd-*` projects with their state.
  - It copies only the one-line `port_taken` probe from `install.sh` (see Design Notes).
- `ci/install-tier.sh` -- `down_tree` becomes `ci/stack.sh down --dir`, and `iris_script` becomes `ci/stack.sh session --dir`. In the default run, add:
  - `/durable` owned by uid 51773;
  - `IsReady()` = 1 and `installEnded` ISO Z in the instance;
  - a token taken before the README reset and used after it (prints `token_across_restore=<code>`; asserts the code that the addendum records);
  - the re-create row;
  - the forced restore failure, then its recovery (timed);
  - on the custom stack, the forced capture failure, then its recovery.

  New mode `--stack`, run on a separate call, under a scratch `OCD_STACK_ROOT`, always ending with `ci/stack.sh down`:
  - `up --from <tree>`, the integration row, and a second `up` that keeps the port;
  - a version change built and started without a flag, refused;
  - `reload --from` the changed tree: the reload row, `reload_seconds=` printed;
  - `restore`, then `down`, with nothing left.
- `ci/tests/container-scripts.test.sh` -- Add cases:
  - before-start: the failure rows (`failed` written, flag kept, no stderr, exit 0); the reload copy (flag kept, number unchanged); the capture max rule, and a sequence of five restores then a capture, strictly increasing;
  - after-start: a `reload` OK (the flag becomes `capture`). It runs only when the test is not root, where a `kill -TERM 1` fails harmlessly; as root it is skipped with a printed reason; a `reload` FAILED (`failed`, flag kept); a version that differs or cannot be read (no `ready`, `failed`); a flag left with a `failed` that stays.
- `ci/tests/reset-sh.test.sh` -- Add cases: a fresh `failed` is printed with exit 1 fast; a stale `failed` (older than the flag) is ignored.
- `ci/tests/stack-sh.test.sh` -- New, tier 1, a fake `docker` and a fake tree (its own `install.sh` and `reset.sh`). Pin:
  - the name from the lane;
  - the port in 24000-24999 and free (one held by a listener is skipped);
  - `.env` pinned;
  - a second `up` that is idempotent;
  - the cap wait and its timeout message, with nothing created;
  - the race back-off;
  - the retry on a new volume after a failing `install.sh`, and a double failure, exit 1;
  - `reload` writing `reload` before the recreate;
  - `down --dir` never removing the folder;
  - the usage errors.
- `src/OcuDocket/Test/Core/SavedCopyTest.cls`, `ConfigTest.cls`, `src/OcuDocket/Test/Ops/InstallerTest.cls` -- Cover the four cases of `IsReady()` (a folder with and without `ready`; no folder with and without the record). Cover `RecordInstallEnded`/`InstallEnded` (ISO Z), and keep `^OcuDocket.Config` as it was found.
- `.github/workflows/ci.yml` -- Add an install-job step after the README install: `bash ci/install-tier.sh --tree "$TREE" --stack`. Update `ci/tests/package-files.test.sh` to match.
- `ci/static-checks.sh` -- Pin the reset part's content (the AC below). Fail when a file other than `reset.sh` writes `restore` into a flag, or when a file under `src/OcuDocket/` names the sibling `flag`. Add a mutant for each to `ci/tests/static-checks.test.sh`.
- `docs/readme/20-reset.md` -- Keep the `reset` block. Say that a reset puts back the copy saved at the end of the install, keeps the as-of date, clears everything done since, makes the screen usable again within 60 seconds, and that for those seconds the screen shows the failure notice with "Try again".
- `addendum.md` -- Add E-79 onward. Label each row with the host it was measured on:
  - the re-create;
  - the token across a restore;
  - the forced capture and restore failures and their recovery times;
  - the version refusal and the reload (seconds);
  - the 36-hour row: how it is started and checked, "result pending".

  Update §3.
- `ci/saved-copy-age.sh start|check [--name age]` -- New, built only on `ci/stack.sh`.
  - `start` runs `up` and prints `capturedAt`.
  - `check` prints the copy's age in hours. For `SC_MasterTask` and `SC_SCDailyTask`, it prints last started, last finished, next scheduled and status, the `SC_Data.Issue` row count and the instance's error-log entry count. It does this once before `ci/stack.sh restore` and once 130 s after it, then exits 0.

**Acceptance Criteria:**
- Given any container start, when before-start runs, then the I/O rows for capture, restore, reload and an unknown flag hold. `ready` and `failed` are removed first, every copy uses a temporary name, the flag goes only after its copy, nothing reaches stderr, and the exit is 0 (container-scripts test and install tier).
- Given a forced capture failure and a forced restore failure in the install tier, when the container starts, then the earlier folder and the flag stay, the log and `failed` hold the failure, the container runs, and `install.sh` and `reset.sh` exit 1 printing it, each within 60 s of the failing start (DW-2).
- Given a captured volume, when after-start runs, then it loads nothing, refuses a differing package version with a plain message, never writes `ready` while a flag exists, and writes `ready` last otherwise.
- Given `OcuDocket.Core.SavedCopy.IsReady()`, when it is called, then on the Docker path it answers whether `ready` exists, and on the IPM path whether the installer has ended (unit tests, and 1 inside the installed instance). The health check reads the marker.
- Given restores and captures, then the reset number never repeats: it is held in the sibling folder outside `saved/`, each restore adds 1, and each capture writes at least the previous number + 1.
- Given `./reset.sh` on a running install, then the status call answers within 60 s, the as-of date is unchanged, an account created after the capture is gone, and only `reset.sh` writes `restore` (static check).
- Given `ci/stack.sh`, then the stack I/O rows hold (tier 1), and the integration row holds against a real stack (`--stack`).
- Given `ci/stack.sh reload` with changed source, then the reload row holds, and no `ready` is written between its restore and the start after the new capture.
- Given the story's end, then the addendum records the re-create, the token across a restore, the copy failures, the version refusal and the reload. E-75 covers the new volume's ownership. The 36-hour row says how the run is started and checked.
- Given `docs/readme/20-reset.md`, when `ci/static-checks.sh` reads it, then it holds the five statements above and the `reset` block.

### Review Findings

Code review, 2026-12-01: full tier, four layers (blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor), no model override. 65 rows became 30 entries: 20 patch, 10 defer, and 17 rows rejected. No high. Each line gives severity and fix-risk.

- [x] [Review][Patch] `IsReady()` takes "`ISC_DATA_DIRECTORY` is set" for the Docker path, so an IPM install on a durable-%SYS instance, where the sibling folder never exists, answers 0 forever (AD-17, AC4). med; fix-risk low: on the Docker path before-start makes the folder before IRIS starts [src/OcuDocket/Core/SavedCopy.cls:46]
- [x] [Review][Patch] `ci/stack.sh reload` rewrites `.env` with the port line only, so a line a lane added is lost before the whole install runs again; the task says keep `.env`. med; fix-risk low (two lines) [ci/stack.sh:297]
- [x] [Review][Patch] The default source (the working tree through a temporary index) and `--ref` run in no test, though the Stack up row and `ci/saved-copy-age.sh start` use the default. med; fix-risk low (test only) [ci/tests/stack-sh.test.sh]
- [x] [Review][Patch] Hermeticity (Rule 19): the port case needs host ports 24850 to 24852, inside the range real lane stacks take. med; fix-risk low (test only) [ci/tests/stack-sh.test.sh:206]
- [x] [Review][Patch] An empty `--name ""` or `--dir ""` turns `down` into a removal of the lane's base stack and its volume: an empty value widens a destructive call. med; fix-risk low (a usage error) [ci/stack.sh:79-80]
- [x] [Review][Patch] `up` on a stack that exists but is not healthy (installed again in place: no create, no cap wait, same port) runs in no test. low; fix-risk low [ci/stack.sh:333]
- [x] [Review][Patch] `reload`'s build failure is never forced. low; fix-risk low [ci/stack.sh:298]
- [x] [Review][Patch] `reload`'s removal of a stale `failed` is unpinned. low; fix-risk low [ci/stack.sh:302]
- [x] [Review][Patch] Two conjuncts cannot fail: the capture-failure case asserts no `ready` but never plants one; "down with no name: the project goes" never checks the project. low; fix-risk low [ci/tests/container-scripts.test.sh:149, ci/tests/stack-sh.test.sh:384]
- [x] [Review][Patch] Hermeticity: the stack test's lane name depends on `$TMPDIR` not being inside a git work tree, and the after-start cases read `FAKE_VERSION` from the caller's environment. low; fix-risk low [ci/tests/stack-sh.test.sh:148, ci/tests/container-scripts.test.sh:372]
- [x] [Review][Patch] `reset.sh`'s `[ ! -e flag ]` arm is needed under the container's `/bin/sh` (dash: `-nt` is false when the second file is missing), but the tier-1 fake runs bash's `sh` on macOS, so the arm is unpinned there and `## Verification` calls dropping it an equivalent mutant. low; fix-risk low [ci/tests/reset-sh.test.sh:55]
- [x] [Review][Patch] The README says a failed reset's reason "is also in the container's log: `docker compose logs iris`"; before-start writes a copy failure only to the volume's log. low; fix-risk low (delete the clause) [docs/readme/20-reset.md:6]
- [x] [Review][Patch] Addendum §3 dropped "a copy that fails halfway", but every forced failure stops at the temporary name before `cp` runs. low; fix-risk low [addendum.md §3]
- [x] [Review][Patch] Addendum E-82 and E-84 give ranges that exclude the final times the spec records (8 s, 13 s). low; fix-risk low (re-measured in this review) [addendum.md E-82, E-84]
- [x] [Review][Patch] The install tier's forced restore failure never checks the log for `restore FAILED` (AC2 names the log). low; fix-risk low [ci/install-tier.sh:709]
- [x] [Review][Patch] The install tier aborts mid-run on arithmetic over an unset or `?` reset number (`rn2`, `rn_now`, `num_before_fail`) and loses its summary; the earlier triage's "guarded" reason was wrong. low; fix-risk low [ci/install-tier.sh:534,569,732]
- [x] [Review][Patch] No check shows `./install.sh` exiting 0 on the custom stack any more (the old check became the capture failure). low; fix-risk low [ci/install-tier.sh:748]
- [x] [Review][Patch] The `--stack` down check counts by substring, so a same-lane stack whose name extends this one fails it falsely. low; fix-risk low [ci/install-tier.sh:596-598]
- [x] [Review][Patch] QA's two new test files are mode 644; every other `ci/tests/*.test.sh` is 755. low; fix-risk low [ci/tests/failure-chain.test.sh, ci/tests/saved-copy-age.test.sh]
- [x] [Review][Patch] `ci/saved-copy-age.sh start` prints a `check` command that works only from the same lane and stack root, and the lead reads it at later story boundaries. low; fix-risk low (print both) [ci/saved-copy-age.sh:65]
- [x] [Review][Defer] Rule 2: `ci/stack.sh` copies `die`, `secs_of` and `read_service` from `install.sh` and `reset.sh` (the Design Notes said only `port_taken`) [ci/stack.sh:45-57,181-189] — deferred: low; fix-risk med (one copy needs a helper file that the standalone `install.sh` and `reset.sh` would source in the release tree). The reason for the copy: those two scripts run word for word from the README and cannot be sourced. DW-8 occurrence (its reopen_if names `ci/stack.sh`).
- [x] [Review][Defer] The cap of four is under pressure: the 36-hour `age` stack holds a place for 36 h or more, and the install tier's README stacks count but never wait (AD-23's README exception). With four epics a lane's `up` can wait 300 s and fail [ci/stack.sh:61] — deferred: med; decision-pending (machine memory and scheduling: raise `OCD_STACK_CAP`, leave the age stack out of the count, or start it while fewer lanes run). DW-12.
- [x] [Review][Defer] An install or reload failure's `failed` line carries the installer's %Status text [docker/after-start.sh:83] — deferred: by-design (Story 1.1's AC prints the installer's message; the Code Map reuses `after-start.cos` unchanged). DW-13.
- [x] [Review][Defer] The install tier writes the flag `restore` through a variable (QA's no-saved-copy case), which the static check cannot see [ci/install-tier.sh:547] — deferred: by-design (a test makes, on its own throwaway stack, the state that `reset.sh` refuses to create; AD-12's single writer governs the product's restore path). DW-14.
- [x] [Review][Defer] `up` on an existing stack that is not healthy keeps the folder's source, and if `./install.sh` fails there the retry replaces the volume [ci/stack.sh:333] — deferred: by-design (AD-17: new code reaches a captured stack only through `reload`; the Install stops row). DW-15.
- [x] [Review][Defer] On the IPM path, `installEnded` from an earlier run stays while `Install()` runs again or after it fails, so `IsReady()` answers 1 [src/OcuDocket/Ops/Installer.cls:36] — deferred: low; wontfix-accepted (no consumer before 1.12; the repeat IPM install arrives with 1.9). DW-16.
- [x] [Review][Defer] `ci/saved-copy-age.sh`'s in-instance report has no executed test, and a failed task query reads as "not found" [ci/saved-copy-age.sh:44] — deferred: low; wontfix-accepted (it ran once by hand on a throwaway stack, and a person reads it at 36 h). DW-17.
- [x] [Review][Defer] `install.sh` reads any `failed`: on a re-run that recreates the container, its first poll can print the previous run's line before before-start removes it [install.sh:169] — deferred: low; wontfix-accepted, pre-existing (Story 1.1). DW-18.
- [x] [Review][Defer] `ci/stack.sh down` exits 0 and leaves the project when the stack's folder is gone, for example after a `$TMPDIR` clean-up [ci/stack.sh:144] — deferred: low; wontfix-accepted (the fix needs `docker compose -p` without a compose file confirmed on Docker). DW-19.
- [x] [Review][Defer] `ci/stack.sh reload` also removes `failed` from the sibling folder, which the Sibling folder convention and the Rule 20 list (veto item 5) do not name [ci/stack.sh:302] — deferred: for the lead's Rule 20 spine commit; no code change.

Rejected (17):
- `low` (verification-gap) `Install()`'s success guard is pinned only by source text: that test fails on its recorded mutation, and a read after the custom stack's failed install could not tell the guard from the package manager's own rollback (inference).
- `false` (verification-gap) the stack test depends on run order: the file is the unit, and it makes and removes all its state in its own temporary folder.
- `false` (verification-gap) AC parts without a `mutation:` line: Rule 19 asks one per AC, and every code AC has one; AC9 is the addendum, checked by reading E-79 to E-88. The tests this review adds carry their own lines.
- `low` (verification-gap) `--stack` sets no `OCD_STACK_CAP`: the cap is machine-wide by design; see the cap entry.
- `low` (acceptance, edge) the retry skips the cap: it needs another `up` inside the seconds of a retry, leaves one stack over the cap briefly, and the fix adds a second cap path.
- `low` (blind) the flag-name static check is broad: a later class that needs the string fails CI loudly, and the check is adjusted then.
- `low` (blind) the spec's record predates QA: the Auto Run Result records the implement pass (Rule 14), QA has its own section, and the frontmatter status is build-auto's machine state.
- `low` (blind) a second `start` prints a new `startedAt`: `capturedAt` is the baseline, and `check` computes the age from it.
- `low` (edge) `OCD_STACK_PORT_START` negative or `08`: a test-only value.
- `low` (edge) `OCD_STACK_CAP=0` or `OCD_STACK_POLL=0`: a misconfiguration; cap 0 ends with its own plain line.
- `low` (edge) a new stack on a volume that a manual `docker compose down` left: it needs a down outside `ci/stack.sh`.
- `low` (edge) `reload` during a first install: the version refusal is printed and `reload` exits 1.
- `low` (edge) the reload copy fails and the write of `failed` fails too: a full volume twice over (theoretical).
- `low` (edge) the version query hangs: none was seen, and the install session has the same exposure.
- `low` (edge) `InstallerTest`'s `%OpenId` comes back empty: the test errors, loudly.
- `low` (edge) the swap's rollback is unchecked: it needs two renames to fail on one volume (theoretical).
- `low` (edge) the capture-time write fails after the swap: the flag stays, and the next start captures again (theoretical).

## Spec Change Log

## Review Triage Log

### 2026-11-30 — Review pass
- verdicts: 34 findings — high 0, medium 4, low 27, false 3, maybe-false 0 (the intent-alignment layer is descriptive: its one row records that it asked for no change)
- findings:
  - `[medium]` `patch` blind: `ci/stack.sh up` after a `down` with no name reuses the old folder and ignores `--from` and `--ref` — verified: a folder with a compose file skipped `assemble`; now every new project is assembled again from the given source, pinned by a new tier-1 case with a mutation.
  - `[low]` `reject` blind and edge: `reload` leaves the folder changed when the build or the copy fails — a second `reload` assembles again; the disk-full copy failure is theoretical (`wontfix-theoretical`; reopen if a stack is found without a compose file).
  - `[false]` `reject` blind: `ci/stack.sh session` hides failures — callers (`iris_script`, version read) read `RES` lines, and every account made through it is followed by a positive sign-in check (ocdprobe2, ocdprobe3), so a failed creation fails a later check.
  - `[low]` `reject` blind: the port choice ignores stacks under another `OCD_STACK_ROOT` — the scratch root is the design, and `docker` port binding fails the install, which retries on a new port.
  - `[low]` `patch` blind, edge and verification-gap: `InstallerTest.TestInstallRecordsItsEndLast` is weak (only an `Ensure` call after the end) — now it also pins the success guard and any `##class(` or `..` call after the record; mutation recorded.
  - `[low]` `reject` blind, edge and verification-gap: the static check for a second writer of `restore` is narrow — a best-effort check with mutants for the real forms; widening adds complexity for no reachable case.
  - `[low]` `patch` blind and verification-gap: `ci/saved-copy-age.sh start` exits 0 with an empty `capturedAt` — it now exits 1 with a plain line; `check` was run once on a throwaway stack (both tasks, the counts, before and after the restore) and the stack was removed.
  - `[low]` `reject` blind and edge: the version bump in `--stack` fails on a suffix — the package version is `0.1.0`; a suffix would need a new step in `ci/install-tier.sh`, not now.
  - `[low]` `reject` blind: `failed -nt flag` could tie within one second — the restart between the two writes takes seconds, and the install tier detects the fresh line in 5 s on a real stack.
  - `[low]` `reject` blind: the README's 60 s promise could fail a slow runner — the AC states 60 s; measured 8 to 12 s (E-80); by-design.
  - `[low]` `reject` blind: the ready check exists twice — the AC says the health check reads the marker and `IsReady()` is the one ready method for code; by-design.
  - `[medium]` `patch` verification-gap: the token across a restore was never shown to answer 200 before the reset, so any 401 passed — the tier now asserts 200 before and 401 after; mutation (a restore that does not swap the copy in) is red.
  - `[low]` `patch` verification-gap: no test covers a `failed` written after the flag was removed (the version refusal on a reset) — `reset-sh.test.sh` has the case; the mutation that counts `failed` only while the flag exists is red. The mutation that drops only the `[ ! -e flag ]` arm stays green because `-nt` is true for a missing second file (equivalent).
  - `[low]` `patch` verification-gap, edge: the reload OK case signals process 1 whenever the user is not root — the case now runs only when `kill -0 1` fails (this user cannot signal process 1).
  - `[low]` `reject` verification-gap: the root-owned obstacle cases skip as root, so the restore-copy failure line is not covered there — the capture failure and the no-saved-copy cases run as root, CI is not root, and the skip is printed (`wontfix-accepted`, reopen_if=CI runs the script as root).
  - `[medium]` `patch` verification-gap: `ci/saved-copy-age.sh` ran in no test — see the `start` and `check` row above: both were run on a throwaway stack in this pass.
  - `[medium]` `patch` verification-gap: ACs with a pinning test and no `mutation:` line — 16 lines added to `## Verification` (capture failure, the reset number rule, the version refusal, the `failed` freshness, the stack rows, the installer's end record, the token); each was applied, seen red and reverted with the tree byte-identical.
  - `[low]` `reject` verification-gap: the stack test's port numbers 24850 to 24852 can collide with another process — the case would fail loudly, not pass.
  - `[low]` `reject` verification-gap: the `--stack` down check reads `grep -c` of failing listings as 0 — the folder check and `ci/stack.sh ls` are independent and the project listing is the cap's own source.
  - `[low]` `reject` verification-gap: the version refusal accepts `running starting` — the `failed` text and the missing marker carry the assertion.
  - `[low]` `reject` verification-gap: the `swap` rollback and the "could not note its restore" path are not forced — theoretical (a rename on one volume).
  - `[low]` `reject` verification-gap: `session` ends with exit 0 — same as the blind row above.
  - `[low]` `reject` edge: `down --name` removes the folder after a failed `compose down` — a failed `down` is a daemon error; the project still shows in `ci/stack.sh ls`.
  - `[low]` `reject` edge: `rn2` empty makes the restore step abort — it holds `?` and the arithmetic is guarded by the earlier check; the stack tier ends with `down` through its trap.
  - `[low]` `reject` edge: a full volume can stop the write of `failed` — `wontfix-accepted`, reopen_if=a start on a full volume leaves `install.sh` waiting without a line.
  - `[low]` `reject` edge: a failed write of `reset-number` after the swap says the instance was left as it was — theoretical (a write of a few bytes beside a finished copy).
  - `[low]` `reject` edge: `reset-number` with leading zeros breaks the arithmetic — only the scripts write it, as plain digits.
  - `[low]` `reject` edge: no INT or TERM handling in `up` — a half-installed project shows in `ci/stack.sh ls` and in the cap; `down` removes it.
  - `[low]` `reject` edge: an orphan folder after the race back-off dies — the next `up` now assembles the folder again.
  - `[low]` `reject` edge: `--name ""` acts on the lane's base stack — a plain usage call that does no harm.
  - `[false]` `reject` edge: `reload` overwrites `.env` with the port line — `up` writes only the port line and the spec says so (".env with OCUDOCKET_WEB_PORT only").
  - `[low]` `reject` edge: the claim "the signal fails harmlessly when not root" — covered by the patch above.
  - `[false]` `reject` intent-alignment: no findings to patch; the layer lists readings A, B and C and says the diff implements reading C. Matrix rows proved only at tier 1 (unknown flag, no saved copy, the version read failing, the cap and race ranking) are pinned by the matrix's own tier-1 wording.
  - `[low]` `patch` own: the install tier printed a bearer token in a failure line — the line now says whether the sign-in worked.

## Design Notes

**Governing ADs:**
- AD-12: the sibling folder, before-start, temporary names, the flag kept on failure, the reset number, and `reset.sh` as the only writer of `restore`.
- AD-17: after-start's version refusal, `ready` last, one ready method, `reload` as the only path for new code, and no `ready` during a reload.
- AD-7: a stopped install starts again on a new volume, and `ci/stack.sh` does that.
- AD-22: the install tier covers a restore and failing copies; a test starts clean from a restore.
- AD-23: one stack per lane, the project named after the worktree, a free port, a cap with no machine-wide lock, and test ports below the ephemeral range.
- AD-16: the token across a restore.
- AD-26: results go to the addendum.
- AD-3: `installEnded` comes from `Clock.Now()`.

Conventions that apply: Sibling folder, Configuration, Test classes, README parts, Public text.

**Split (the lead decides; no AC is trimmed here).** Everything but the 36-hour result builds and verifies in one pass: the same four scripts, one tier 1 test each, and two install-tier calls under 10 minutes each. The 36-hour copy cannot end inside the story. The "oldest copy before the release" cannot be measured until about December 20. Recommended: keep 1.3 whole, and hand both results to the lead.

If the lead wants it smaller: 1.3a takes the container commands, DW-2, the version check, `IsReady`, `reset.sh`, README and the install-tier additions to the default run. 1.3b takes `ci/stack.sh`, `reload`, `--stack` and `ci/saved-copy-age.sh`. `reload` needs 1.3a's flag handling.

**For the lead: veto-window items.**
1. Public text not in UX or PRD: the `failed` lines (a copy failure, a missing saved copy, an unknown flag, a version that differs or is unreadable, a failed reload) and the reset failure line of `reset.sh`. The version line tells a local user to install on a new volume, which removes their data. That is AD-17's "a release is a new volume".
2. Claims ahead of the product: the README reset part must say that the screen shows the failure notice with "Try again", and that text is fixed by the epics' AC. The screen arrives with Stories 1.4 to 1.8, and the epic merges whole, so no release carries the line early. Decided: write it now, as the AC says.
3. A long-lived resource: the AC says this story starts the 36-hour run. Default plan: the implement stage runs `ci/saved-copy-age.sh start` as its last step. That is the one stack it leaves running (about 2 GB, one cap place). It records the UTC start in the addendum. Then the lead runs `check` at 36 h or later, and tells the Contest Planner if the check fails. The lead should ledger a `decision-pending` `human=` entry for that check and for the release-time "oldest copy" check. The alternative is that the lead starts the run itself after smoke.
4. Privilege in tests only: the install tier uses `docker compose exec -u root` on its own throwaway stacks to plant root-owned obstacles.
5. Rule 20 (architectural weight, for the lead's spine commit): the Sibling folder convention gains the flag `reload`, written only by `ci/stack.sh reload`. Before-start now writes `failed` too. The capture's number is max(epoch, previous + 1). `installEnded` is in `^OcuDocket.Config`. This extends AD-12 and AD-17 and contradicts neither.

**Decided in-stage (reversible):**
- The ready method is `OcuDocket.Core.SavedCopy.IsReady()`. It extends the sibling-folder reader, whose `Folder()` already tells the Docker path from the IPM path. "Installer has ended" is the `installEnded` record, written by `Install()`'s last step. Other processes can see it before the package manager's transaction commits (inference).
- `reload` keeps its flag through the install: a restart in the middle restores again from clean. After a failed reload, the flag stays, so the next start restores first.
- The installed version is read from the instance on every captured start, at a cost of a few seconds per start. The 60 s reset limit still holds; measure it in the tier.
- The cap counts every `ocd-*` compose project on the machine, in any state, the install tier's README stacks included. Default `OCD_STACK_CAP=4`, matching four lanes, about 2 GB each (E-5). A stack frees its place on `down`. The race rule ranks by container creation time, then project name. Port range 24000-24999, with a random start.
- On the copied helper (DW-8's `reopen_if` names `ci/stack.sh`): `ci/stack.sh` does not copy `secs_of`, `read_service` or `die`. It delegates to `install.sh` and `reset.sh`. It copies only the one-line `port_taken` probe, which `install.sh` must keep standalone for the README. `ci/install-tier.sh` gives up `down_tree` and `iris_script` to `ci/stack.sh`.
- Forced failures use a root-owned obstacle, not a new test-only environment value (DW-9). One new test-only value is allowed, `OCUDOCKET_PKG_DIR` for after-start's `module.xml`, following DW-9's accepted pattern.
- The install tier gets a separate `--stack` mode and CI step, so each local call stays under 10 minutes.
- Not in this story: where copied files and Python packages land (AR-22). Nothing is copied before Stories 1.4 and 1.10.
- `ci/stack.sh reload` writes the flag and clears a stale `failed` in one command, so `install.sh`'s wait cannot read a leftover line before before-start runs.
- `ci/stack.sh` prints `url=` as the API's base address (`http://127.0.0.1:<port>/ocudocket/api`), the base the tests append `/v1/status` to. A `down` with neither `--name` nor `--dir` keeps the lane's folder, as the spec says; `down --dir` never removes a folder.
- Two more test-only values, beside `OCUDOCKET_PKG_DIR`: `OCD_STACK_POLL` (seconds between two looks at the cap) and `OCD_STACK_PORT_START` (where the port search begins), so the cap, race and port cases run in seconds.
- After-start's version query is one short script on standard input of `iris session IRIS -U SC`; the tests supply a fake `iris` that answers it, so no further override was needed.
- The flag `reload` with a `failed` present (before-start's copy failed) is treated by after-start like any other flag left behind: nothing is installed, and the line stays.
- A swapped copy keeps the earlier folder as `<name>.old` until the rename succeeds and puts it back when the rename fails, so a failed copy never loses the earlier folder.
- In the hermetic test an obstacle is a folder that cannot be written (skipped as root, with a printed reason); the install tier uses real root-owned folders.
- The install tier asserts `token_across_restore=401`, the code observed and recorded in the addendum (E-80).
- `ci/saved-copy-age.sh` reads the two tasks with one single-line `For` in the terminal session: a multi-line block in the session's input lost the second task.

**Rule 1/2.** Integration AC: `ci/install-tier.sh --stack` consumes `ci/stack.sh` (the matrix's Integration row). `IsReady()` has no consumer in this story; the first will be Story 1.12 (the change item starts after ready).
- Consumed-by:
  - 1.4 to 1.8 (browser tests on stacks);
  - 1.9 (IPM cases on stacks; `IsReady` on the IPM path);
  - 1.12 (`IsReady`; tier 2 on stacks);
  - 1.14 (install compare before capture; `reload`);
  - 1.15 (CI tiers; the signature test pins `IsReady` and `ci/stack.sh`);
  - every later lane's tests;
  - Epic 18 (`reset.sh`'s failure output).
- Consumes: Story 1.1's `install.sh`, `reset.sh`, `ci/release-tree.sh`, `ci/install-tier.sh`, the container commands, `SavedCopy`, `Config`, `Installer` and `Clock`.
- Extend, don't copy: before-start shares one copy function between `restore` and `reload`. After-start's `reload` reuses the first-install branch. `IsReady` extends `SavedCopy`. `ci/stack.sh` wraps `install.sh`, `reset.sh` and `release-tree.sh`. `ci/tests/stack-sh.test.sh` follows the fake-docker pattern of `install-sh.test.sh`, which DW-8 accepted.

**Ledger inbox:** DW-2 is addressed by the matrix's three DW-2 rows, the before-start, after-start and `reset.sh` tasks, and the second AC.

**Lead rulings at spec validation (2026-11-30, unattended run 20261130T2257Z-1-29):**
- Split: decided — keep Story 1.3 whole.
- Veto item 1 (new public text, including the version-refusal line): kept — inbox U-5.
- Veto item 2 (README reset part names the screen's failure notice before Stories 1.4–1.8 land): decided — keep; Epic 1 merges whole, so no release carries the line before the screen exists.
- Veto item 3 (the 36-hour stack): decided — the implement, QA and review stages tear down every stack they start and do NOT leave the 36-hour stack running. The lead starts `ci/saved-copy-age.sh start` after the story commit and reads it at later story boundaries. The 36-hour result and the oldest-copy-before-release check are ledgered as DW-11 (decision-pending, `human=`).
- Veto item 4 (`docker compose exec -u root` on the stage's own throwaway stacks, to plant obstacles): decided — test-only, on throwaway stacks.
- Amended by the lead after code review: the lead does NOT start the 36-hour stack during the parallel build (it would hold one of four stack places for 36 h; DW-12 dropped); DW-11 carries it as a human check.
- Rule 20: the `reload` flag and its one writer, before-start writing `failed`, the capture-number rule and the `installEnded` record are written into the spine (extending AD-12/AD-17) by the lead when the story is committed.

## Verification

**Commands:**
- (loop) `bash ci/static-checks.sh` -- expected: exit 0.
- (loop) `bash ci/tests/container-scripts.test.sh` -- expected: all pass. Planned mutations: drop the `failed` write on a restore failure (red on the restore-failure case); write `ready` under the flag `reload` (red).
- (loop) `bash ci/tests/reset-sh.test.sh` -- expected: all pass. Planned mutation: ignore `failed` (red on "fresh failed").
- (loop) `bash ci/tests/stack-sh.test.sh` -- expected: all pass. Planned mutations: make the cap check `if false` (red on the cap case); drop the retry (red on the new-volume case).
- (loop) `bash ci/tests/static-checks.test.sh` and `bash ci/tests/package-files.test.sh` -- expected: all pass.
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`) reports 2026.1 on port 1960. Then `iris_doc_load` and `iris_doc_compile` of `src/OcuDocket` (`namespace: "SC"`) -- expected: no errors. Never run an `Installer` step on the slot.
- (loop) Slot A, one `iris_execute_tests` call per class, waiting for each: `OcuDocket.Test.Core.SavedCopyTest`, `OcuDocket.Test.Core.ConfigTest`, `OcuDocket.Test.Ops.InstallerTest` -- expected: pass, with `^OcuDocket.Config` left as found. Planned mutation: `IsReady()` ignores `Folder()` (red).
- (loop) `idx=$(mktemp -u); t=$(GIT_INDEX_FILE=$idx sh -c 'git read-tree HEAD && git add -A && git write-tree'); rm -f "$idx"; D=$(mktemp -d)/ocd-it-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D" && bash ci/install-tier.sh --tree "$D" --down` (timeout 600000) -- expected: every check passes, `reset_seconds` is at most 60, the forced failures are reported within 60 s, and no `ocd-it-*` project is left. Planned mutations: before-start keeps no flag on a failed restore (red); the after-start version check disabled (red in `--stack`).
- (loop) The same tree assembly, then `bash ci/install-tier.sh --tree "$D" --stack` (timeout 600000) -- expected: every check passes, `reload_seconds` is printed, and `ci/stack.sh ls` shows no stack of this run. Planned mutation: `ci/stack.sh reload` without the flag write (red: `capturedAt` unchanged).
- (once) Every `ci/tests/*.test.sh` file, one command per file -- expected: all pass.
- (once) `bash ci/install-tier.sh --tree "$D2" --no-bash` on a fresh tree -- expected: pass, or a printed skip (port 52773 is taken on this Mac).
- (once) Both install-tier calls again, on fresh trees -- expected: green twice.
- (once, last) `bash ci/saved-copy-age.sh start` -- expected: prints `capturedAt`. Overridden by the lead's ruling (veto item 3): run it once with `check` on a throwaway stack under a scratch root and tear it down; the lead starts the 36-hour stack after the story commit.

Shared surfaces:
- the sibling folder's files and flag verbs (asserted by `container-scripts.test.sh`, `reset-sh.test.sh`, `install-sh.test.sh` and `ci/install-tier.sh`);
- `^OcuDocket.Config` keys (`ConfigTest`, and the tier's `cfg` check);
- the README reset part (`static-checks.sh` and `static-checks.test.sh`);
- the CI install job's steps (`package-files.test.sh`);
- the install tier's check list;
- the machine's `ocd-*` stack count, which the cap reads.

**Mutations (Rule 19), each applied to a copy or reverted so the tree is byte-identical:**
- mutation: before-start drops the `fail_with` on a failed restore copy -> `container-scripts.test.sh` red ("before-start, restore copy fails").
- mutation: after-start enters the ready branch for any flag with a saved copy (so `reload` writes `ready`) -> `container-scripts.test.sh` red ("after-start, reload FAILED" and "reload OK").
- mutation: `reset.sh` ignores `failed` (`if false`) -> `reset-sh.test.sh` red ("a fresh failed").
- mutation: the cap check in `ci/stack.sh` always passes -> `stack-sh.test.sh` red ("cap" and "cap count").
- mutation: `ci/stack.sh` makes no second attempt (`attempt -ge 1`) -> `stack-sh.test.sh` red ("retry" and "twice").
- mutation: `.github/workflows/ci.yml` install job without the `--stack` step -> `package-files.test.sh` red (workflow check, "stack nil").
- mutation: `SavedCopy.IsReady()` ignores `Folder()` -> `OcuDocket.Test.Core.SavedCopyTest` red on slot A (reverted and reloaded; green again).
- mutation: before-start removes the flag on a failed restore copy (tree copy) -> `ci/install-tier.sh --down` red ("restore failure: the flag, failed or the marker are not as expected").
- mutation: after-start's version comparison disabled, `elif false` (tree copy) -> `ci/install-tier.sh --stack` red ("version refusal: the container is healthy").
- mutation: `ci/stack.sh reload` without the flag write (copy of `ci/`) -> `ci/install-tier.sh --stack` red ("reload: capturedAt ... then" the same value).
- mutation: static-checks mutants added for the reset part's statements, another file writing the flag `restore`, and a class naming the sibling's flag -> `static-checks.test.sh` red on each (31 cases pass with the mutants).
- mutation: `ci/stack.sh up` assembles only when the folder has no compose file (a folder left by `down` is reused) -> `stack-sh.test.sh` red ("up after a down with no name").
- mutation: before-start drops the max rule of a capture's number -> `container-scripts.test.sh` red ("before-start, capture max rule").
- mutation: before-start adds 2 instead of 1 on a restore -> `container-scripts.test.sh` red ("before-start, restore").
- mutation: before-start's capture-failure `fail_with` removed -> `container-scripts.test.sh` red ("before-start, capture copy fails").
- mutation: before-start's capture failure line holds the data path -> `container-scripts.test.sh` red (the plain-line check in "capture copy fails").
- mutation: after-start's version comparison disabled (`elif false`) -> `container-scripts.test.sh` red ("after-start, saved copy of another version").
- mutation: `reset.sh` takes any `failed` (`true` for the freshness test) -> `reset-sh.test.sh` red ("a stale failed").
- mutation: `reset.sh` counts a `failed` only while the flag exists -> `reset-sh.test.sh` red ("a failed with no flag left").
- mutation (code review): `reset.sh` drops the `[ ! -e flag ]` arm -> `reset-sh.test.sh` red ("a failed with no flag left", the 20 s limit reached). It is not an equivalent mutant: the container's `/bin/sh` is dash, whose `-nt` is false when the second file is missing; the fake now runs the command under `/bin/dash` where the machine has it.
- mutation: `ci/stack.sh` does not skip a port with a listener -> `stack-sh.test.sh` red ("port").
- mutation: `ci/stack.sh reload` writes the flag `restore` -> `stack-sh.test.sh` red ("reload").
- mutation: `ci/stack.sh down --dir` removes the folder -> `stack-sh.test.sh` red ("down --dir").
- mutation: `ci/stack.sh` second `up` treats a healthy stack as unhealthy -> `stack-sh.test.sh` red ("a second up").
- mutation: `ci/stack.sh` race check off -> `stack-sh.test.sh` red ("race").
- mutation: `ci/stack.sh` lane not lowercased -> `stack-sh.test.sh` red ("up: project and folder").
- mutation: `Installer.Install()` records the end with no success guard (slot A) -> `OcuDocket.Test.Ops.InstallerTest` red (reverted and reloaded; green again).
- mutation: before-start's restore does not swap the copy in (tree copy) -> `ci/install-tier.sh --down` red ("reset: ocdprobe's sign-in answers 200" and "a token that answered 200 before the reset answers 200 after it").

Added by code review (each applied to a scratch copy or loaded into slot A and reverted; the worktree was never mutated):
- mutation: AD-23 gate, `ci/stack.sh` port base 24000 -> 52000 -> `stack-sh.test.sh` red ("up: the port is in 24000-24999" and "port").
- mutation: `ci/stack.sh reload` rewrites `.env` with the port line only -> `stack-sh.test.sh` red ("reload: the new source is in the folder, and .env is kept").
- mutation: `ci/stack.sh` accepts an empty `--name` -> `stack-sh.test.sh` red ("usage: an empty --name value", "no docker call").
- mutation: the default source without its temporary index (`GIT_INDEX_FILE` dropped) -> `stack-sh.test.sh` red ("up with no source: ... the user's index untouched").
- mutation: `up` never installs in place on an existing stack that is not healthy -> `stack-sh.test.sh` red ("up on a stack that is not healthy": the cap wait ends in "no place").
- mutation: `reload` ignores a failed build -> `stack-sh.test.sh` red ("reload build fails").
- mutation: `reload` no longer removes a stale `failed` -> `stack-sh.test.sh` red ("reload: build, then a stale failed is removed ...").
- mutation: `port_taken` never sees a listener -> `stack-sh.test.sh` red ("port", on the three free ports the case now finds).
- mutation: `down` with no name leaves the project -> `stack-sh.test.sh` red ("down, no name").
- mutation: before-start no longer removes `ready` first -> `container-scripts.test.sh` red ("before-start, capture copy fails", which now plants `ready`).
- mutation: `ci/saved-copy-age.sh start` prints the `check` command without the lane and root -> `saved-copy-age.test.sh` red ("start").
- mutation: `SavedCopy.IsReady()` takes any set `Folder()` for the Docker path (slot A) -> `OcuDocket.Test.Core.SavedCopyTest` red (`TestIsReadyWithNoSiblingFolderFollowsTheInstallerRecord`); the real source reloaded, green again.
- AC9 (the addendum) is documentation: checked by reading E-79 to E-88; it has no pinning test.

Every test added or changed passes on a fresh environment, in either order. Destructive checks run only in the install tier's own projects and in `ci/stack.sh` stacks under a scratch root, which remove themselves.

### QA stage (Story 1.3)

Gap analysis: a sample of the implement stage's mutations was re-probed (before-start's first removal of `ready` and `failed`, the capture's `restore-time` removal, reset.sh's `failed` file name and hint and exit, after-start's version and refusal paths, the reload number); all stayed red except two equivalent mutants (reset.sh without `-s`, after-start with the ready branch reordered) and one real gap (after-start's standard error). The chain from before-start's `failed` to the line the user's command prints was faked on one side in every tier-1 test, and the DW-2 rows for an unknown flag, an empty flag and a restore with no saved copy ran only at tier 1.

Tests added or extended (QA):
- `ci/tests/failure-chain.test.sh` (QA, new, tier 1): the real `docker/before-start.sh` with the real `reset.sh` and `install.sh` through a fake docker. A restore whose copy fails, a saved copy gone at the start, an unknown flag and an empty flag (then recovery by `./reset.sh`), and a capture whose copy fails.
- `ci/tests/saved-copy-age.test.sh` (QA, new, tier 1): `ci/saved-copy-age.sh` against a fake `ci/stack.sh`, curl and sleep: the usage errors, `start` (and its exit 1 with no capture time or a failing `up`), `check` (the order info, tasks, restore, 130 s, tasks; exit 0 on a failed restore; exit 1 with no stack).
- `ci/tests/container-scripts.test.sh` (QA, extended): after-start and before-start with a flag that cannot be read write nothing to standard error and exit 0 (skipped as root, with the reason printed).
- `ci/install-tier.sh --stack` (QA, extended): on the real stack, an unknown flag, an empty flag and a restore flag with the saved copy moved aside each end in one plain `failed`, the flag kept, no marker, the container running; `ci/stack.sh restore` recovers the first two (reset number plus 1), and refuses with reset.sh's own line (exit 1, nothing changed) while the copy is aside.
- `addendum.md` row E-88 records the measured times of those three cases.

mutations_demonstrated=12 (each applied, seen red and reverted; `git status --short` showed only the QA files afterwards):
- mutation: before-start's `fail_with` does not write `failed` -> `failure-chain.test.sh` red (all five failure cases).
- mutation: before-start removes the flag after an unknown verb -> `failure-chain.test.sh` red ("unknown flag").
- mutation: before-start removes the flag after an empty flag -> `failure-chain.test.sh` red ("empty flag").
- mutation: reset.sh never reads `failed` (`if false`) -> `failure-chain.test.sh` red ("restore copy fails", "no saved copy").
- mutation: install.sh never reads `failed` (`if false`) -> `failure-chain.test.sh` red ("capture copy fails").
- mutation: before-start no longer removes a stale `failed` at the start -> `failure-chain.test.sh` red (the three recovery cases).
- mutation: `ci/saved-copy-age.sh start` exits 0 with no capture time -> `saved-copy-age.test.sh` red ("no capture time").
- mutation: `check` restores before its first reading -> `saved-copy-age.test.sh` red ("check: info, the tasks, restore ...").
- mutation: `check` waits 1 s instead of 130 s -> `saved-copy-age.test.sh` red (same case).
- mutation: `check` exits 1 on a failed restore -> `saved-copy-age.test.sh` red ("a restore that did not finish").
- mutation: after-start's `exec 2>/dev/null` removed -> `container-scripts.test.sh` red ("after-start, a flag that cannot be read").
- mutation: before-start removes the flag after an unknown verb (tree copy) -> `ci/install-tier.sh --stack` red ("unknown flag: failed holds ...").
- Equivalent mutants noted, not tests: reset.sh without `[ -s failed ]` (an empty `failure` is guarded by `-n`), and reset.sh reading `failed` whatever the container state (a stopped container answers nothing).

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Story 1.3 hardens the container commands and adds `ci/stack.sh`.
- `docker/before-start.sh`: a failed or impossible copy writes one plain `failed` line and keeps the flag and the earlier folder; `restore` and `reload` share one copy; a capture's reset number is the larger of its epoch seconds and the previous number plus 1.
- `docker/after-start.sh`: a flag left behind does nothing and keeps `failed`; `reload` runs the whole install and turns the flag into `capture`; a captured start compares the image's package version with the installed one before it writes `ready`, last.
- `reset.sh`: prints a fresh `failed` and exits 1.
- `OcuDocket.Core.SavedCopy.IsReady()`, `Config.RecordInstallEnded()` and `InstallEnded()`, and `Installer.Install()` records the end as its last step.
- `ci/stack.sh` (up, reload, restore, info, down, session, ls) and `ci/saved-copy-age.sh` (start, check); `ci/install-tier.sh` uses them and has a new `--stack` mode and new default-run checks; the CI install job runs `--stack`.
- The README's reset part, the static checks, the addendum rows E-79 to E-87 and section 3.

**Files changed.** `docker/before-start.sh`, `docker/after-start.sh`, `reset.sh`, `src/OcuDocket/Core/{Config,SavedCopy}.cls`, `src/OcuDocket/Ops/Installer.cls`, their three test classes, `ci/stack.sh` (new), `ci/saved-copy-age.sh` (new), `ci/install-tier.sh`, `ci/static-checks.sh`, `ci/tests/{container-scripts,reset-sh,static-checks,package-files}.test.sh`, `ci/tests/stack-sh.test.sh` (new), `.github/workflows/ci.yml`, `docs/readme/20-reset.md`, and the addendum.

**Review.** Four layers (blind, edge case, verification gap, intent alignment). Patches applied: 4 medium (the stale folder reused by `up`; the token across a restore never seen answering 200 first; `saved-copy-age.sh` run in no test, now run once on a throwaway stack; 16 missing `mutation:` lines), 5 low (`InstallerTest` text check, reload-OK signal guard, `start` with no `capturedAt`, `reset.sh` flag-gone test) and the printed-token line. Deferred: none. Rejected: 25 rows (3 false; the lows are theoretical, by-design or equivalent), each with its reason in the Review Triage Log.

**Follow-up review recommended: true.** Two mediums were patched after the layers read the diff: `ci/stack.sh up` now always assembles a new project from the given source, and the token check now asserts 200 before and 401 after. Both are verified (tier-1 case with a mutation; `--down` and `--stack` green after the patches); the unverified risk is that a fresh reader has not re-read the `up` change.

**Verification performed.**
- `ci/static-checks.sh` and every `ci/tests/*.test.sh`: pass (container-scripts 33, reset-sh 11, stack-sh 39, static-checks 31, package-files 5).
- Slot A: `iris_server_info` 2026.1; `src` loaded and compiled with no errors; `SavedCopyTest`, `ConfigTest` and `InstallerTest` pass through `DebugRunTestCase` with a temporary folder, with `^UnitTestRoot` and `^OcuDocket.Config` as found. Measured on this Apple silicon Mac.
- Install tier `--down`: 72 checks pass (install 27 s, reset 12 s, restore recovery 8 s, capture recovery 7 s, `token_across_restore=401`). `--stack`: 17 pass (up 27 s, refusal 5 s, reload 13 s). `--no-bash`: printed skip (port 52773 is taken). No `ocd-*` project, container or volume is left, and no stack is running.
- 27 mutations are recorded in `## Verification`; each was seen red and reverted.

**Residual risks.** The 36-hour copy result (E-87) is pending: the lead starts `ci/saved-copy-age.sh start` after the story commit. The README reset part names the failure notice before Stories 1.4 to 1.8 deliver the screen (the lead ruled to keep it). Two tests skip as root (obstacle cases), and the root-owned obstacles are covered only in the install tier. `ci/stack.sh session` always exits 0. New test-only environment values: `OCUDOCKET_PKG_DIR`, `OCD_STACK_POLL`, `OCD_STACK_PORT_START`.
