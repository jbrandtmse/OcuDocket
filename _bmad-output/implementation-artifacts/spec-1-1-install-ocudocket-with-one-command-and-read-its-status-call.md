---
title: 'Story 1.1: Install OcuDocket with one command and read its status call, run by CI from the release tree'
type: 'feature'
created: '2026-11-30'
status: 'done'
baseline_revision: 'e4d2509a08c9f09281d3d5e5ee1740052defb093'
baseline_commit: 'e4d2509a08c9f09281d3d5e5ee1740052defb093'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-context.md'
warnings: [multiple-goals, oversized]
deferred:
  - summary: >-
      A capture or restore that fails keeps its flag, and after-start then writes neither the ready marker nor a failed
      message, so install.sh and reset.sh wait out their full limit (600 s and 300 s) with no reason; an empty or unknown flag
      verb behaves the same way.
    evidence: |-
      docker/before-start.sh logs "capture FAILED" or "restore FAILED" and keeps the flag; docker/after-start.sh does nothing while
      a flag exists. ci/tests/container-scripts.test.sh pins that the flag is kept and nothing is written to standard error.
      Forced-failure copies are Story 1.3's by this spec's Never list.
    location: >-
      docker/before-start.sh, docker/after-start.sh
    severity: medium
---

<intent-contract>

## Intent

**Problem:** The repository holds only docs and logos. No later story of Epic 1 can land until there is a source tree, one IPM package, a Docker install that captures a saved copy and restores it, an instance that answers the status call behind the platform's token sign-in, and a CI pipeline that runs the README's install from the release tree.

**Approach:** Lay the spine's source tree. Write `module.xml` with the token API application and an installer, a compose file with a thin `Dockerfile` and before-start and after-start commands that capture once and restore on a flag, `install.sh` and `reset.sh`. Add a status call that reads one configuration class, one clock method and the sibling folder. Add the README install and reset files, CI scripts that assemble the release tree and run the README's marked commands word for word with timing, and a GitHub Actions workflow that runs them. Each seam gets its final name and one thin working example.

## Boundaries & Constraints

**Always:**
- Spine ADs govern (see Design Notes). The owner-fixed default as-of date is `2026-12-11`. The image is exactly `containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3`. IPM is the pinned `zpm-0.10.10.xml`, loaded offline.
- ObjectScript classes are `OcuDocket.<Layer>.<Name>` under `src/OcuDocket/`.
- `install.sh` and `reset.sh` run on macOS bash 3.2 and Linux bash. They need nothing beyond Docker and bash, and hold no install logic.
- The before-start and after-start commands write nothing to stderr and always exit 0. Copies are made under a temporary name and renamed. A flag is removed only after its copy. The before-start command removes the ready marker first.
- Every runtime test runs in a throwaway compose project that the test starts from a temporary copy of the release tree with a unique folder name, and tears down itself with `docker compose down -v --rmi local` in that tree. Dev slot A (`ocudocket-slot-a`, namespace `SC`) is used only to load and compile classes, and always gets an explicit `server` and `namespace`.
- Public text: US spelling. No absolute machine path, no other entry or entrant named, no InterSystems source pasted, no generated password in any file.

**Never:**
- Do not build later stories' work: no router-by-prefix, `Area` class, error writer or contract (1.2); no forced-failure copies, version refusal, Core ready method or `ci/stack.sh` (1.3); no `/ocudocket/` file-serving app or screen (1.4); no dataset, IPM three cases or Python (1.9, 1.10); no change number, press records or command flow (1.12); no demo setting (1.13).
- Never touch `irislib/`, `irissys/`, `HSCUSTOM`, any `c50-slot-*` container or volume, `iris-community-edition`, or any other existing container. Never stop, recreate or wipe a slot.
- No pip, no AI model and no API key anywhere, CI included. No host port hard-coded outside the compose file's default. No class overrides the platform's login step. The shipped accounts are left as shipped.
- Never edit `README.md` at the root, anything under `.claude/` or `_bmad/`, or `CLAUDE.md`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Install, default port free | Docker running, image present, no `.env` | `.env` gets `OCUDOCKET_WEB_PORT=52773`. The script prints `http://localhost:52773/ocudocket/` and `sam`. It returns once the container is healthy | none |
| Install, default port taken | A listener on 52773 | It pins and prints the next free port in the range from the default to default+99 | none |
| Install, `.env` already has a port | `OCUDOCKET_WEB_PORT=N` | Keeps `N` and does not pick again | none |
| Docker missing or not running | `docker` absent, or the daemon is down | A plain one-line message. Exit 1, and nothing changed (no `.env`, no stack) | exit 1 |
| Capture restart during install | The after-start command sends TERM to process 1 | `install.sh` treats the one planned restart as normal and keeps waiting | It fails only if the container is not running for 60 s, or there is no healthy state within 600 s. It prints a plain message pointing to `docker compose logs` |
| Installer step fails | Package load fails | The after-start command writes a plain message to the sibling folder's `failed` file and to stdout, writes no `capture` flag and no marker, and exits 0. `install.sh` sees `failed`, prints it and exits 1 | exit 1 |
| Status, token | `POST /ocudocket/api/login` `{"user","password"}`, then `GET /ocudocket/api/v1/status` with Bearer | 200 `{asOf:"2026-12-11", dataset:"supplied", stateVersion:"<resetNumber>-0", data:{stateVersion, capturedAt, resetNumber, restoredAt:null, serverTime}}`. Instants are ISO 8601 UTC with `Z`, and `resetNumber` equals the epoch seconds of `capturedAt` | none |
| Status, no token or wrong password | No `Authorization` header | 401 with an empty body | the platform's bare 401 |
| Status, HTTP Basic | `-u sam:ocudocket` | 200, the same envelope | none |
| Resource gate | An account `ocdother` holding only a test role without `OcuDocket_Api` | Sign-in or the status call is refused (401 or 403) | the platform's refusal |
| Integration: reset | `./reset.sh` after an account `ocdprobe` (role `OcuDocket_User`) was created after the capture | The status call answers within 60 s. `resetNumber` is the old value plus 1, `restoredAt` is set, `asOf` is unchanged. `ocdprobe` signs in before the reset (200) and is refused after it (401) | none |
| Start with no `.env`, no bash | `docker compose up -d` in a fresh tree | Ready on `127.0.0.1:52773`. The status call works with Basic | Skipped with a printed reason when 52773 is taken on the host |

</intent-contract>

## Code Map

- `.gitattributes` -- Has union-merge lines only. Add LF normalization. Note that `.claude/skills/bmad-brainstorming/assets/brain-methods.csv` is stored with CRLF and must stay byte-identical.
- `.gitignore` -- Already ignores `.env`, `.env.*` (except `.env.example`), `irislib`/`irissys` and `.worktrees/`. Add the generated-file patterns.
- `README.md` (root, `# OcuDocket`) -- Do not touch. The release tree's `README.md` is assembled (AD-2).
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- §2 facts end at E-73; new results start at E-74. §3 "Not tested" lists the items this story confirms.
- Pattern: `~/git/contests/contest-49/OcuTalon/install.sh` -- bash 3.2 rules (L17-26), checks before changes (L112-165), `read_service` with `docker compose ps --format '{{.State}} {{.Health}}'` (L98-106), wait loop (L379-407), address print (L412-429). New here: the free-port pick, pinning in `.env`, and tolerating the capture restart.
- Pattern: `~/git/contests/contest-49/OcuTalon/Dockerfile` (L9: `mkdir -p /durable && chown 51773:51773 /durable` as root; L52: the CMD with both `--before` and `--after`). Also `docker-compose.yml`: `unless-stopped`, `stop_grace_period: 60s`, `env_file: [{path: .env, required: false}]`.
- Pattern: `~/git/contests/contest-49/OcuTalon/docker/after-start.cos` (L4-5: load `zpm-0.10.10.xml` with `"ck-d"` in `%SYS` only if missing; `%IPM.Main` `Shell("enable -map -ns SC -q")`; then `Shell("load <dir>")` in `SC`; `STEP`/`RESULT` lines that the shell greps). Also `after-start.sh` (always exit 0; marker through a temp file and a rename).
- Source for `docker/ipm/zpm-0.10.10.xml` and `LICENSE`: `~/git/contests/contest-49/OcuTalon/docker/ipm/` (1,593,780 bytes; the sha256 pin is in OcuTalon `docker/tests/test-pinned-sources.sh` L23-28; upstream is the IPM v0.10.10 GitHub release).
- Pattern: `~/git/OcuPilot/module.xml` L22-57: the `<WebApplication>` attributes for a token app (`AutheEnabled="32" JWTAuthEnabled="1" JWTAccessTokenTimeout="60" JWTRefreshTokenTimeout="900"`), `SourcesRoot` `src`, and `Invoke` at Compile/After and Activate/After. IPM 0.10.10 `WebApplication` passes every attribute that is a `Security.Applications` property, so `MatchRoles` and `Resource` are accepted (read from the IPM source; untested in a manifest).
- Spike D: `~/git/contests/contest-50/sco-test/spike-architecture-2026-11-29/spike-d/hook/before.sh`. It wraps everything in `{ ... } >>log 2>&1; exit 0`, copies capture as `cp -a` to `.tmp`, then `rm`, then `mv`, and writes a counter through `.tmp` and `mv -f`. A stderr line or a non-zero exit is fatal (`logs/07-T5-hazard-before-hook.log`). TERM to process 1 restarts under `unless-stopped`; `iris stop` hangs the container (`logs/22-...`).
- Spike E: `.../spike-e/mount/scripts/setup.script:17` (the app properties) and `.../spike-e/mount/src/ArchSpike/Api.cls:6-12` (`UseSession = 0`, `CONTENTTYPE`, `CHARSET`). Login is a POST of `{"user","password"}` to `<app>/login` and returns `access_token` and `refresh_token`. Basic auth gives 200.
- IRIS API names (cite only): `%CSP.REST` parameter `UseSession`; `Security.Resources.Create`, `Security.Roles.Create`/`Modify`/`Exists`, `Security.Users.Create`/`Modify`/`Exists` (a `ChangePassword` argument of 0 is needed, or REST calls answer 401: handoff §6); `Security.Applications` properties `JWTAuthEnabled`, `JWTAccessTokenTimeout`, `JWTRefreshTokenTimeout`, `MatchRoles`, `Resource`. The `SC` database resource is `%DB_SC`.
- Image facts (probed 2026-11-30): the entrypoint is `/tini -- /iris-main` and the user is `irisowner` (51773). `curl` is present. There is no `python3` and no `rsync`. The internal web port is 52773. On this Mac, host port 52773 is held by another container, so local runs exercise the taken-port path.

## Tasks & Acceptance

**Execution:**
- `.gitattributes` -- Add `* text=auto eol=lf`, `binary` for `*.png *.jpg *.jpeg *.ico`, and `/.claude/** -text`. Keep the existing lines. Then confirm `git status` shows no file other than the ones this story touches.
- `.gitignore`, `.dockerignore` -- Ignore the generated outputs: `node_modules/`, `web/dist/`, `web/.angular/`, `__pycache__/`, `*.pyc`, `/release-tree/`. Keep the build context small: exclude `.git`, `irislib`, `irissys`, `_bmad*`, `.claude`, `.worktrees`, `logo`, `docs` and `node_modules`.
- Tree placeholders -- Add `.gitkeep` to every AC-1 folder that has no file yet: `src/OcuDocket/{Rules,Product,Store,Flow,Text,BI,Test}`, `python/ocudocket/{engine,kinds,jobs,warnings}`, `python/ocudocket_io`, `python/ocudocket_tools`, `python/tests`, `contract`, `data`, `expected`, `web`, `mcp` and `demo`. `release/steps` holds the single line `0`.
- `.env.example` -- Lists, commented out with their defaults: `OCUDOCKET_WEB_PORT=52773`, `OCUDOCKET_USER=sam`, `OCUDOCKET_PASSWORD=ocudocket`, `OCUDOCKET_AS_OF=2026-12-11`, `OCUDOCKET_DATASET=supplied`.
- `Dockerfile` -- `FROM` the required image. As root, `mkdir -p /durable` and `chown 51773:51773`. As `irisowner`, copy `module.xml` and `src/` to `/opt/ocudocket/pkg/` and `docker/` to `/opt/ocudocket/docker/`. Set `ENV ISC_DATA_DIRECTORY=/durable/iris`, and `CMD ["--before","/opt/ocudocket/docker/before-start.sh","--after","/opt/ocudocket/docker/after-start.sh"]`. Nothing else.
- `docker-compose.yml` -- One service `iris` with `build: .` and no `image:` or `container_name:`. `ports: ["127.0.0.1:${OCUDOCKET_WEB_PORT:-52773}:52773"]` (the only hard-coded host port). `env_file` `.env` with `required: false`, one named volume `durable:/durable`, `restart: unless-stopped`, `stop_grace_period: 60s`. The healthcheck runs `/opt/ocudocket/docker/healthcheck.sh` every 5 s, with `start_period: 600s`.
- `docker/before-start.sh` -- The sibling folder is `/durable/ocudocket/` (`flag`, `saved/`, `capture-time`, `reset-number`, `restore-time`, `log`, `ready`, `failed`). Remove `ready` first.
  - `capture`: `cp -a /durable/iris` to `saved.tmp`, then `rm -rf saved` and `mv`. Write `capture-time` (ISO UTC Z) and `reset-number` (that instant in epoch seconds) through `.tmp` and `mv`, then remove `flag`.
  - `restore`: `cp -a saved` to `/durable/iris.tmp`, `rm -rf /durable/iris`, `mv`, add 1 to `reset-number`, write `restore-time`, then remove `flag`.
  - No flag: copy nothing. Log everything and exit 0.
- `docker/after-start.sh` + `docker/after-start.cos` -- All output goes to the log and stdout, never stderr, and the script always exits 0.
  - If `flag` exists: do nothing.
  - Else if `saved/` exists: write `ready` (`.tmp` then `mv`) and stop.
  - Else, the first install: run `iris session IRIS -U %SYS < after-start.cos`. It loads the IPM file if IPM is missing, maps IPM into `SC`, loads `/opt/ocudocket/pkg` in `SC`, and prints `RESULT OK|FAILED`. On OK, write `flag` = `capture` and `kill -TERM 1`. On FAILED, write `failed` with the plain reason.
- `docker/healthcheck.sh` -- Exit 0 only if `/durable/ocudocket/ready` exists.
- `docker/ipm/zpm-0.10.10.xml`, `docker/ipm/LICENSE` -- Copy them byte for byte from OcuTalon and verify the size and sha256.
- `module.xml` -- Module `ocudocket`, version `0.1.0`, `SourcesRoot` `src`, `Resource Name="OcuDocket.PKG"`.
  - `Invoke OcuDocket.Ops.Installer:Roles` at Phase Compile, When After.
  - `WebApplication Name="/ocudocket/api"` with `DispatchClass="OcuDocket.Api.Router"`, `AutheEnabled="32"`, `JWTAuthEnabled="1"`, `JWTAccessTokenTimeout="60"`, `JWTRefreshTokenTimeout="900"`, `MatchRoles=":OcuDocket_App"`, `Resource="OcuDocket_Api"`, `ServeFiles="0"`, `Enabled="1"`.
  - `Invoke OcuDocket.Ops.Installer:Install` at Phase Activate, When After.
- `src/OcuDocket/Ops/Installer.cls` -- Security calls switch to `%SYS` with `new $namespace` and come back. Every step is safe to repeat (Exists, then Create or Modify).
  - `Roles`: the resource `OcuDocket_Api` with no public permission, the role `OcuDocket_User` with `OcuDocket_Api:U`, and the role `OcuDocket_App` with `%DB_SC:R`.
  - `Install`: Sam's account from `OcuDocket.Core.Config` (name, password, full name "Sam", the one role `OcuDocket_User`, `ChangePassword` 0, enabled), then `Config.Record()`.
- `src/OcuDocket/Core/Config.cls` -- The only reader of `OCUDOCKET_*` values, with the defaults above (`$SYSTEM.Util.GetEnviron`).
  - `Record()` stores the install-time as-of date and dataset in `^OcuDocket.Config`. `AsOf()` and `Dataset()` return the recorded values, and fall back to the environment or the default before an install.
  - `UserName()`, `Password()` (never stored). Story 1.12 extends this class.
- `src/OcuDocket/Core/Clock.cls` -- `Now()` is the one clock read: ISO 8601 UTC with `Z`, from `$ZTIMESTAMP`.
- `src/OcuDocket/Core/SavedCopy.cls` -- Finds the sibling folder from `ISC_DATA_DIRECTORY`'s parent plus `ocudocket/` (empty when that is unset: the IPM path). `CapturedAt()`, `ResetNumber()` (0 when absent) and `RestoredAt()` (empty when absent).
- `src/OcuDocket/Core/StateVersion.cls` -- `Current()` returns `ResetNumber()_"-"_0`. Story 1.12 adds the change number.
- `src/OcuDocket/Api/Envelope.cls` -- `Wrap(data)` returns `{asOf, dataset, stateVersion, data}`. Story 1.2 extends it.
- `src/OcuDocket/Api/Status.cls` -- `Get()` returns the payload `{stateVersion, capturedAt, resetNumber, restoredAt, serverTime}`, with `null` for absent values.
- `src/OcuDocket/Api/Router.cls` -- Extends `%CSP.REST` with `UseSession = 0`, JSON, UTF-8. UrlMap `GET /v1/status` writes `Envelope.Wrap(Status.Get())`. Any exception answers 500 with an empty body.
- `install.sh` -- bash 3.2. `cd` to its own folder, check bash, check Docker, check `docker compose`. Read the default port from `docker-compose.yml`'s `${OCUDOCKET_WEB_PORT:-N}`. Pin the port in `.env` once, run `docker compose up -d`, and wait for healthy. Print the address with its trailing slash and the account name (`OCUDOCKET_USER` from `.env`, else `sam`).
- `reset.sh` -- Check that the stack is running. Write `flag` = `restore` with `docker compose exec -T iris` (temp file, then `mv`), run `docker compose restart iris`, wait for healthy, and print one line.
- `docs/readme/10-install.md` -- `## Install`. Run in the repository's folder: `<!-- ci-run: install -->` followed by a fenced `sh` block with `./install.sh`. Then the printed address, the account `sam` with password `ocudocket`, and how to set them in `.env` before installing. Say that Windows through WSL 2 is not tested. A no-bash subsection: `<!-- ci-run: no-bash -->`, a fenced `sh` block with `docker compose up -d`, and `http://localhost:52773/ocudocket/` once the container shows healthy. No tested-on, image size or download time.
- `docs/readme/20-reset.md` -- `## Reset`, then `<!-- ci-run: reset -->` and a fenced `sh` block with `./reset.sh`.
- `ci/release-tree.sh <out>` -- `git archive HEAD` extracted into `<out>`. Then `<out>/README.md` is the files of `docs/readme/*.md` joined in name order, separated by a blank line.
- `ci/install-tier.sh --tree <dir> [--down] [--no-bash]` -- Runs every marked block of `<dir>/README.md` with bash, verbatim, in the tree. It needs bash, Docker, `curl` and python3 (stdlib) for JSON.
  - Times the install (fails if over 300 s) and then runs the matrix's status, 401, Basic and reset checks.
  - Creates `ocdprobe` and `ocdother` (see the matrix) with `docker compose exec -T iris iris session IRIS -U %SYS`. Times the reset until the status call answers (fails if over 60 s).
  - Prints `install_seconds=` and `reset_seconds=`, and appends them to `$GITHUB_STEP_SUMMARY` when that is set.
  - `--down` tears down only that tree's project. `--no-bash` runs the `no-bash` block on a fresh copy and skips with a reason when the default port is taken.
- `ci/static-checks.sh` -- Fails on:
  - a missing AC-1 path, or `release/steps` that is not exactly `0`;
  - a CRLF in the index outside `.claude/`, or a missing `* text=auto eol=lf`;
  - `.env`, `irislib`, `irissys` or `web/dist/x` not ignored, or a tracked path under `irislib/` or `irissys/`;
  - a `.cls` whose `Class` name does not match its path, or that is in a `%`, `SC`, `Ens` or `EnsLib` package;
  - an absolute machine path (`/Users/`, `/home/`, `C:\`) in `docs/readme/`;
  - a fenced `sh` block in `docs/readme/` with no `ci-run:` marker.
- `ci/tests/install-sh.test.sh` -- Tier 1 and hermetic. It runs a temporary copy of the tree with a fake `docker` first on `PATH`, and covers the Docker-missing, port-taken (holds a python3 listener on the default), port-pinned-once and printed-address rows, the capture restart being tolerated (a fake state of running, then exited, then running and healthy), and an installer `failed` file printed with exit 1.
- `ci/tests/release-tree.test.sh` -- Assembles into a temporary folder and checks that the order is by name and that the marked blocks are present.
- `.github/workflows/ci.yml` -- New, and the repository's first workflow. Triggers: `push` to `main`, `pull_request` to `main`, `workflow_dispatch`. `permissions: contents: read`. Actions pinned by full SHA, `persist-credentials: false`, no secrets.
  - Job `static` (ubuntu-24.04): the static checks and the two tests.
  - Job `release-tree`: uploads the tree as an artifact.
  - Job `install` (needs `release-tree`; ubuntu-24.04, which is x64): pulls the image outside the timed part, downloads the tree, runs `ci/install-tier.sh --tree … --down`, then `--no-bash`. `timeout-minutes: 25`.
- `addendum.md` -- Add E-74 onward:
  - the capture started by the after-start command with no host script, and the first start with no saved copy;
  - the token application declared in `module.xml` (sign-in, bare 401, Basic 200);
  - the local install and reset times, labelled with the host (macOS arm64, Docker Desktop).
  
  Update §3 to match. The x64 install time and the CI-runner restore time are added after the first workflow run (see Design Notes).

**Acceptance Criteria:**
- Given a clone, when `ci/static-checks.sh` lists its tree, then it holds every path that the epics' first AC of Story 1.1 lists, `release/steps` lists `0`, line endings are LF, `.env`, generated files, `irislib/` and `irissys/` are ignored, and no class of ours is in a `%`, `SC`, `Ens` or `EnsLib` package.
- Given the compose file and the `Dockerfile`, when they are read and `docker compose config` runs with no `.env`, then there is one service on the required image and one volume holding `/durable/iris` (`ISC_DATA_DIRECTORY`) and the sibling `/durable/ocudocket`, the restart policy is `unless-stopped`, and the `Dockerfile` only copies the package and the IPM file and makes the volume's root. The published port is `127.0.0.1:52773`.
- Given the first start on a new volume, when the installer has finished, then the after-start command writes `capture` and sends TERM to process 1. On the restart the before-start command copies the whole durable folder and writes `capture-time` and the reset number (those epoch seconds). The after-start command then writes the marker, and the container is healthy only once the marker exists.
- Given a first install, when IPM loads the package, then the Compile/After installer call creates the roles `OcuDocket_User` and `OcuDocket_App` before IPM creates `/ocudocket/api`. The app has password authentication, tokens on, no session, and the resource `OcuDocket_Api`, which only `OcuDocket_User` holds. Sam's account holds only `OcuDocket_User`. These are pinned by the matrix's token, Basic and resource-gate rows.
- Given an installed instance, when the status call is made with a token, with no token, and with Basic, then the results match the Status rows of the matrix, and `serverTime` comes from `OcuDocket.Core.Clock.Now()`.
- Given a push to `main` (a merge), when CI runs, then the `release-tree` job assembles `README.md` from `docs/readme/`, and the `install` job on x64 Linux runs the README's install commands unchanged from that tree. It fails if the install takes over 5 minutes or the reset over 60 seconds, ends with the install check (sign in, status, as-of compared with the configured value), and configures no AI model and no API key.
- Given the files under `docs/readme/`, when `ci/static-checks.sh` and the release-tree test read them, then the install file gives the command, the address, the account, the WSL 2 note and the no-bash path, the reset file gives `./reset.sh`, and neither holds a machine path, a tested-on line, the image size or the download time.
- Given the story's end, when the addendum is read, then it records the Confirm items above. The CI job run times go to the Contest Planner through the lead.

### Review Findings

Code review 2026-12-01 (full, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, plus the reviewer's own pass). 61 raw findings, 29 entries after grouping (high 1, medium 8, low 20), 26 rejected. Every patch is applied and verified; nothing high or medium is left open.

- [x] [Review][Patch] [high] The CI `static` job named each test file in its own step and `package-files.test.sh` required that, so every story adding a test had to edit `ci.yml` (AD-2: no shared list; tests are found by folder) — one step now runs every `ci/tests/*.test.sh` file through a glob, and the pin fails when the glob is missing or a test file is named [.github/workflows/ci.yml:23, ci/tests/package-files.test.sh:203]
- [x] [Review][Patch] [medium] The install tier's unit-test gate passed when a test class failed before its methods ran (only method rows were counted) — every class must now have a test case, no test case may fail, the methods run must equal the `Test` methods defined, and each failed case is printed [ci/install-tier.sh:294]
- [x] [Review][Patch] [medium] The 500-with-an-empty-body answer of `Router.GetStatus` had no test; the spec said no injection point existed without editing source — `RouterTest` now injects the failure with an as-of record as long as the longest string, and calls `GetStatus` with a `%response` of its own [src/OcuDocket/Test/Api/RouterTest.cls:73]
- [x] [Review][Patch] [medium] `ClockTest` could not catch a local time written with a Z: ObjectScript reads `seconds <= span + 1` as `(seconds <= span) + 1`, which is always true, and the hosts run at UTC — the bound is parenthesized and the reads are made with the process's local time zone 14 hours east of UTC [src/OcuDocket/Test/Core/ClockTest.cls:14]
- [x] [Review][Patch] [medium] `install.sh` started its 600 s wait before `docker compose up -d`, so a first install whose base image download took over 10 minutes failed on its first poll — the wait now starts when `up -d` returns; "ready after" still reports the whole time [install.sh:153]
- [x] [Review][Patch] [medium] After an install failure that `.env` does not fix, running `./install.sh` again re-created nothing and printed the old failure at once — the message now says to run `docker compose restart iris` first when `.env` did not change [install.sh:172]
- [x] [Review][Patch] [medium] `install-sh.test.sh` could not tell the 60 s down limit from the 600 s wait, and nothing pinned the default — the down case asserts the down message under a 30 s wait, and a new case waits out a 3 s outage under the default limit [ci/tests/install-sh.test.sh]
- [x] [Review][Patch] [medium] `container-scripts.test.sh`: the restore case reused the capture case's folder, and the pending and saved-copy cases fed `RESULT OK`, so a guard regression would have sent TERM to the test host's process 1 — the restore builds its own fixture, and those cases feed a session with no result and assert that no `failed` file appears [ci/tests/container-scripts.test.sh]
- [x] [Review][Patch] [medium] `package-files.test.sh` ran `docker compose config` with the caller's `OCUDOCKET_WEB_PORT` and `COMPOSE_*` values — it now unsets them [ci/tests/package-files.test.sh:101]
- [x] [Review][Patch] [low] `after-start.sh` closed standard error command by command only — it now starts with `exec 2>/dev/null` [docker/after-start.sh:10]
- [x] [Review][Patch] [low] `.env.example` said the port is pinned only when the default is taken — corrected [.env.example:2]
- [x] [Review][Patch] [low] The README's `.env` sample pinned 52773 when copied whole, which turns the free-port pick off — the port line is commented out [docs/readme/10-install.md:20]
- [x] [Review][Patch] [low] A `--no-bash` skip was green and invisible in CI — it is written to the step summary and as a warning [ci/install-tier.sh:167]
- [x] [Review][Patch] [low] QA's three test scripts were not executable — mode 755 [ci/tests/package-files.test.sh, reset-sh.test.sh, static-checks.test.sh]
- [x] [Review][Patch] [low] The static-check mutants did not pin the `SC` and `%` package rules on their own (the `SC` mutant tripped the name rule, and the "%" mutant used `Ens`) — separate `SC`, `Ens` and `%` mutants [ci/tests/static-checks.test.sh]
- [x] [Review][Patch] [low] Only `web/dist` was probed among the ignored generated outputs — `web/.angular`, `node_modules`, Python caches and `release-tree` are probed, with a mutant [ci/static-checks.sh:48]
- [x] [Review][Patch] [low] `OCUDOCKET_WEB_PORT`, `COMPOSE_PROJECT_NAME` or `COMPOSE_FILE` exported in the shell overrode `.env` and the folder — `install.sh` and `reset.sh` unset them, with a test [install.sh:23, reset.sh:16]
- [x] [Review][Patch] [low] A `-custom` or `-nobash` project left by an interrupted tier run was reused — it is taken down before its folder is removed [ci/install-tier.sh]
- [x] [Review][Patch] [low] The port-pair picker crashed with OverflowError when the OS handed out 65535 [ci/tests/install-sh.test.sh:46]
- [x] [Review][Patch] [low] `SavedCopyTest` left an empty temp file per test and named its folder from the clock — the folder takes a deleted temp file's unique name [src/OcuDocket/Test/Core/SavedCopyTest.cls:11]
- [x] [Review][Patch] [low] `SavedCopyTest`'s folder check recomputed the class's own formula — it asserts `/durable/ocudocket/` for `/durable/iris`; `RouterTest` no longer leaves `%response` behind [src/OcuDocket/Test/Core/SavedCopyTest.cls:94]
- [x] [Review][Patch] [low] The roles-before-`/ocudocket/api` pin had no mutation line, and the AC-6 and QA workflow lines were stale — written below under Verification
- [x] [Review][Defer] [low] Test classes and test doubles ship in the package and every saved copy [module.xml:10, Dockerfile:10] — deferred: DW-3 wontfix-accepted (reopen_if a published package must not carry them)
- [x] [Review][Defer] [low] `ClockTest` reads the platform clock, against AD-3's future clock scan [src/OcuDocket/Test/Core/ClockTest.cls] — deferred: DW-4 by-design (Story 1.12's scan must exempt the clock's own test)
- [x] [Review][Defer] [low] `install.sh` prints the `.env` account after a post-install `.env` change [install.sh:147] — deferred: DW-5 wontfix-accepted
- [x] [Review][Defer] [low] `ci-run` marker names are not tied to the blocks the tier runs [ci/install-tier.sh:88] — deferred: DW-6 wontfix-accepted
- [x] [Review][Defer] [low] `ci.yml` has no concurrency group (Actions minutes are the owner's call) [.github/workflows/ci.yml] — deferred: DW-7 wontfix-accepted
- [x] [Review][Defer] [low] Rule 2: `install.sh`, `reset.sh` and `install-tier.sh` repeat helper functions, and the shell tests repeat the fake docker [install.sh:26, reset.sh:18, ci/install-tier.sh:114] — deferred: DW-8 wontfix-accepted (reopen_if `ci/stack.sh` copies them)
- [x] [Review][Defer] [low] The container hooks `OCUDOCKET_DURABLE` and `OCUDOCKET_SESSION_SCRIPT` are reachable from `.env` [docker/*.sh] — deferred: DW-9 wontfix-accepted

Rejected:
- low: Story closed while AC-6 and AC-8's GitHub-run results are pending — the lead's ruling, ledgered as DW-1.
- false: Unit tests run on slot A — the stage prompt allows unit tests on slot A; the tests restore `^OcuDocket.Config` (checked after every run).
- low: The install tier changes the instance after its capture (AD-12) — the matrix's Integration row requires it, on a throwaway stack that the reset restores.
- low: The installer re-asserts roles, the account and the as-of record on a repeat — the Task says "Exists, then Create or Modify"; a repeat with the same configuration changes nothing.
- low: The empty 500 is not AD-14's error shape — the error writer is Story 1.2's by the Never list.
- false: The install job does not end with the install check — the epics' own AC runs the reset after it, and the custom stack ends with sign-in and as-of checks.
- low: `after-start.cos` also loads IPM over an older or unreadable one — that leaves the pinned 0.10.10, which AD-17 wants.
- low: The resource gate does not hold for accounts with every privilege — platform behavior; the shipped accounts stay as shipped (Never list), and the demo's accounts are Story 1.13's.
- low: "license" and the out-of-date Auto Run Result in this spec — the fix edits the spec under review outside Verification; for the lead's bookkeeping.
- low: Without `--down` the tier leaves the main stack up — the Tasks define `--down`; CI and the Verification command pass it.
- low: Other in-instance tier steps hide session errors — the failed unit cases are now printed, and every failure prints the container log's tail.
- low: The README does not name Compose 2.24, and the no-bash note ignores a `.env` port — Compose answers with its own error; the no-bash path has no `.env` in the README's flow.
- low: The spec's bookkeeping is out of step — the spec under review.
- low: Nothing pins that `serverTime` calls `Clock.Now()` rather than an equal inline read — the outputs are identical; Story 1.12's clock scan pins it.
- low: `static-checks.test.sh` builds its baseline from untracked files too — intended: `static-checks.sh` scans them as well (Design Notes).
- low: The pinned-port case reuses the earlier listener — its verdict does not depend on it, and the test ends in seconds.
- low: Pull-request CI runs no ObjectScript test, and some methods have no mutation line — the triggers are the owner's (U-2, DW-1); Rule 19 asks for one mutation per AC, and each AC has one.
- low: The tier's `token()` takes any failed sign-in as a refusal — the HTTP Basic check after it accepts only 401 or 403.
- low: A re-created container could be polled before before-start removes the old `failed` — not seen in repeated runs of the tier's retry; before-start removes it first.
- low: Two checkouts with the same folder name share a compose project — the Design Notes decision (project = folder name).
- low: `reset.sh` with the daemon down says OcuDocket is not running — `./install.sh` then names Docker; adding a guard is more than a direct fix.
- low: `reset.sh` has no down-time rule after the restart — restore failure reporting is Story 1.3's (DW-2).
- false: A `ci-run` marker before a `bash` fence passes static checks — the tier then fails loudly, not silently.
- low: `iso_of` could print nothing — the image has GNU `date` and the tests run BSD `date`; both work.
- low: A restore with a missing reset number restarts the count at 1 — needs a partly failed capture followed by a reset; Story 1.3's hardening.
- low: `OCUDOCKET_DATASET` accepts any id — datasets and their manifests are Story 1.9's.

## Spec Change Log

## Review Triage Log

### 2026-11-30 -- Review pass
- verdicts: 59 findings -- high 0, medium 16, low 38, false 5, maybe-false 0
- findings (layers in order: intent-alignment, blind-hunter, edge-case-hunter, verification-gap):
  - `[medium]` `[patch]` (intent) The container's start and stop scripts had no test outside the Docker tier (overrides unused) -- new `ci/tests/container-scripts.test.sh` runs healthcheck, before-start and after-start against a temporary folder.
  - `[medium]` `[patch]` (intent) The after-start half of the installer-failure row (failed file, no flag, no marker, exit 0) was untested -- covered by the same new test, and at the real surface by the install tier's custom stack.
  - `[low]` `[reject]` (intent) No ObjectScript test host (`src/OcuDocket/Test/` is empty) -- the classes are pinned through the status call in the install tier, and a host arrives with the first story that adds logic worth unit testing; adding one now is more than a direct fix.
  - `[low]` `[reject]` (intent) `healthy` is the ready marker, not an answered status call -- by design (spec: the healthcheck exits 0 only if `ready` exists); the tier checks the call separately.
  - `[low]` `[reject]` (intent) The printed `/ocudocket/` address serves nothing until Story 1.4 -- the matrix fixes that address and the Never list assigns the file-serving app to 1.4.
  - `[low]` `[patch]` (intent) The Docker-missing messages were three lines, the matrix says one plain line -- install.sh now prints one line per case (test counts the lines).
  - `[medium]` `[defer]` (intent) A failed capture or restore keeps its flag and install.sh/reset.sh wait out their full limit with no reason -- forced-failure copies are Story 1.3's (Never list); deferred.
  - `[false]` `[reject]` (intent) Router and Envelope are 1.2 scope -- the Code Map lists both for this story, and neither does prefix routing or error writing.
  - `[false]` `[reject]` (intent) The spec and addendum edits are not deliverables -- the Tasks list the addendum rows, and the spec's mutation and Design Notes updates are the stage's duty.
  - `[false]` `[reject]` (intent) python3 in CI conflicts with `no pip` -- the install-tier task states python3 (standard library) for JSON; no package is installed.
  - `[medium]` `[patch]` (blind) A stale `failed` file made a retry report the old failure -- before-start now removes `failed` with `ready` (container-scripts test, mutation recorded).
  - `[low]` `[patch]` (blind) No retry guidance after a failed install -- install.sh adds `Fix the cause (for example in .env), then run ./install.sh again`; the install tier's custom stack runs exactly that retry.
  - `[medium]` `[defer]` (blind) Capture or restore failure only surfaces as a timeout -- same root cause as the Story 1.3 deferral above.
  - `[medium]` `[patch]` (blind) `EnsureUser` overwrote any existing account (SuperUser, _SYSTEM) -- it now changes an existing account only when it holds exactly `OcuDocket_User`, else returns an error (the install tier's custom stack uses `SuperUser`; mutation recorded).
  - `[low]` `[reject]` (blind) `Config.Record()` overwrites on every call -- a repeated install is an install and records the configured date; a restore puts the saved record back, so the date stays fixed between resets.
  - `[low]` `[reject]` (blind) `env_file` with `required: false` needs a recent Compose, no version check -- Compose answers with its own error naming the key; a version guard is more than a direct fix for a rare host.
  - `[low]` `[reject]` (blind) `GetStatus` logs nothing on an exception -- the empty 500 is the specified behavior and the error writer is Story 1.2's.
  - `[low]` `[patch]` (blind) The package rule was narrower than CLAUDE.md and fences other than `sh` skipped the marker rule -- static-checks now requires every class in `OcuDocket` and matches sh, bash, shell, console and zsh fences.
  - `[medium]` `[patch]` (blind) Test hooks unused and branches of the container scripts and install.sh not covered -- container-scripts test uses the hooks; the remaining install.sh branches (no trailing newline in .env, no free port in 100) are low and not added.
  - `[low]` `[reject]` (blind) bash 3.2 is not enforced in CI -- a macOS runner needs owner quota; the reviewer ran install-sh.test.sh under macOS /bin/bash 3.2.57 and it passed.
  - `[low]` `[reject]` (blind) The healthcheck only tests the ready marker -- specified; AD-17's after-start rules write the marker last.
  - `[medium]` `[patch]` (edge) EnsureUser overwrote an existing account -- same root cause as the Blind finding above.
  - `[low]` `[reject]` (edge) before-start cannot open its log on a non-writable volume root -- the Dockerfile makes the root owned by the instance's user, and a failure there is Story 1.3's hardening.
  - `[medium]` `[defer]` (edge) A failed copy keeps the flag and nothing says why -- same root cause as the Story 1.3 deferral.
  - `[low]` `[defer]` (edge) An empty or unknown flag verb keeps the flag forever with no reason -- covered by the Story 1.3 deferral (the keep-the-flag behavior is now pinned by the container-scripts test).
  - `[low]` `[reject]` (edge) The reset number advances twice if `restore-time` fails to write -- needs a write failure on a disk that just took a full copy.
  - `[low]` `[reject]` (edge) `kill -TERM 1` failing leaves a pending flag -- process 1 is the instance's own init under its own user; the capture restart worked in every run.
  - `[low]` `[reject]` (edge) `iris session` hanging has no watchdog -- not shown reachable; install.sh's 600 s limit already ends the wait with a pointer to the logs.
  - `[medium]` `[patch]` (edge) install.sh read a stale `failed` file -- same root cause as the Blind finding above.
  - `[low]` `[reject]` (edge) `docker compose up -d` does not rebuild on a rerun -- a rerun on an installed volume never re-runs the installer anyway; the README's flow is one install.
  - `[low]` `[reject]` (edge) Compose version guard -- same as the Blind finding above.
  - `[low]` `[reject]` (edge) A no-bash start holding 52773 makes a later install.sh pick 52774 -- mixing the two paths on one tree is outside the README's flow.
  - `[low]` `[reject]` (edge) `.env` port line with a comment or an out-of-range number -- more guards for a hand-edited file; compose reports a bad port itself.
  - `[low]` `[reject]` (edge) reset.sh leaves a pending flag if the restart fails -- the flag is the user's request; the next start performs it.
  - `[low]` `[patch]` (edge) release-tree.sh hid a `git archive` failure inside a pipe -- `set -o pipefail` added.
  - `[low]` `[patch]` (edge) `text=auto` could rewrite the vendored IPM file unseen -- the file has no CR, and static-checks now pins its size and sha256.
  - `[low]` `[patch]` (edge) Fences other than `sh` skipped the marker rule -- same as the Blind finding above.
  - `[low]` `[patch]` (edge) install-tier --no-bash ran on with an empty default port -- it now stops with a message.
  - `[low]` `[reject]` (edge) Config.Record overwrites -- same as the Blind finding above.
  - `[false]` `[reject]` (edge) The capture copies only /durable/iris, not the whole durable folder -- the Tasks name `cp -a /durable/iris`; copying /durable would copy the saved copy into itself.
  - `[low]` `[reject]` (edge) The tier compares asOf with the literal default -- the default stack has no `.env` value, and the custom stack now compares the configured 2026-12-14.
  - `[false]` `[reject]` (edge) .env.example's comment about pinning is misleading -- it says install.sh pins the port in `.env`, and it does.
  - `[medium]` `[patch]` (gap) The install-time as-of record and a custom `.env` were never exercised -- the tier now checks `^OcuDocket.Config` after install and runs a second stack with a custom account, password and as-of date (mutations recorded).
  - `[medium]` `[patch]` (gap) Healthcheck gating on the marker pinned by no test -- container-scripts test, mutation recorded.
  - `[medium]` `[patch]` (gap) before-start and after-start branches only in the Docker tier -- same root cause as the first Intent finding.
  - `[medium]` `[patch]` (gap) The compose and Dockerfile AC had no pinning test -- static-checks pins the image, the 127.0.0.1 bind, `unless-stopped`, the one volume, the data directory and no `image:` or `container_name:` (mutation recorded).
  - `[low]` `[patch]` (gap) Several ACs had missing or mislabeled mutation lines -- lines added for every pinning test changed or added in this pass; the unpinned residue (the capture's TERM, JWT timeouts, `UseSession`) is closed as low.
  - `[medium]` `[patch]` (gap) serverTime was never compared with a clock -- the tier checks it is within 600 s of the host and moves forward across the reset (mutation recorded).
  - `[low]` `[reject]` (gap) The 500-with-empty-body path has no test -- not an AC; the error writer and forced failures are Stories 1.2 and 1.3.
  - `[low]` `[reject]` (gap) The sign-in refusal of ocdother does not name its cause -- ocdprobe is the positive control and the `Resource` mutation turns the check red.
  - `[low]` `[patch]` (gap) The port-taken test acted before its listener was ready -- it now waits until the port accepts a connection.
  - `[low]` `[patch]` (gap) `grep -q ready` in the restart case was weak -- it now matches `OcuDocket is ready after`.
  - `[low]` `[reject]` (gap) bash 3.2 verified by hand only -- same as the Blind finding above.
  - `[low]` `[reject]` (gap) No test host for ObjectScript -- same as the third Intent finding.
  - `[medium]` `[patch]` (gap) install.sh printed a stale `failed` file -- same root cause as the Blind finding above.
  - `[low]` `[patch]` (gap) The IPM file's sha256 was not pinned by any check -- static-checks pins size and sha256.
  - `[low]` `[patch]` (gap) --no-bash with an empty default port -- same as the Edge finding above.
  - `[low]` `[reject]` (gap) No check for a model or key in CI -- nothing in `ci/` or the workflow names one, and a scanner is more than a direct fix.
  - `[low]` `[patch]` (gap) The workflow file was parsed only by hand -- the static job now parses it and the compose file with ruby.

## Design Notes

**Governing ADs:** AD-1 (Api, Ops and Core only; no product class is called), AD-2 (installer order with roles first; README by path pattern; tests beside the layer), AD-3 (one clock method; the as-of date set at install), AD-12 (volume, sibling folder, capture, restore, `reset.sh` as the only writer of `restore`), AD-14 (envelope, state version, status fields), AD-16 (the two roles, the token app, Basic, the local account), AD-17 (one package, `install.sh` as a wrapper, the offline IPM, after-start rules, `OCUDOCKET_` config), AD-22 (install tier), AD-23 (`release/steps`, skeleton seams), AD-26 (results go to the addendum, never the spine). Conventions: naming, configuration, generated files, public text, dates and times.

**Recommended split (the lead decides; no AC is trimmed here):** The story builds and verifies as one, except for the results that only a GitHub run produces: the x64 Linux install time, the restore time on the CI runner, the live no-`.env` start on the default port (52773 is taken on this Mac), and the CI job run times. Running the workflow takes a push and Actions minutes on a private repository (owner-only: quota and remote). Recommended: keep 1.1 as planned, and record those results at the lead's gate after the first workflow run, or move AC-6's live run and those Confirm rows into a sibling story, "1.1b: the first CI run and its timings", planned next in Epic 1.

**For the lead: escalation items (veto window):**
1. New CI dependencies: `actions/checkout`, `actions/upload-artifact` and `actions/download-artifact` (MIT), pinned by SHA.
2. The vendored IPM file with its MIT `LICENSE` in `docker/ipm/` (an attribution notice; IPM itself is already in the spine's Stack).
3. Security posture: the default credentials `sam`/`ocudocket` stated in the README (the AC requires defaults the README states), the port bound to 127.0.0.1, `OcuDocket_App` = `%DB_SC:R`, and `OcuDocket_User` = `OcuDocket_Api:U`.
4. The CI triggers (main push, PR to main, manual). A push to `feature/**` is a one-line change if the owner wants CI on epic merges.

**Decided in-stage (reversible):**
- Names: `OcuDocket.Core.{Config,Clock,SavedCopy,StateVersion}`, `OcuDocket.Api.{Router,Envelope,Status}`, `OcuDocket.Ops.Installer`, the resource `OcuDocket_Api`, the `OCUDOCKET_` keys above, and the dataset id `supplied` (Story 1.9 owns `data/supplied/`).
- The state version is the string `<resetNumber>-<changeNumber>`.
- The status field names are provisional until Story 1.2 writes them into `contract/`.
- `install.sh` reads the default port from the compose file, so the port is not hard-coded twice.
- The README's install section starts in the repository's folder, with no clone step, so CI can run it from the release tree.
- The compose file has no top-level `name:`, so the project name is the folder name and a test's unique folder name gives a unique project.
- `ci/release-tree.sh` also takes `--ref <tree-ish>` (default `HEAD`), so a test can assemble a tree from an index tree without a commit.
- `install.sh` prints the account name, not the password: the README states the password. It reads `OCUDOCKET_INSTALL_POLL`, `_DOWN` and `_WAIT` (and `reset.sh` `OCUDOCKET_RESET_POLL` and `_WAIT`) as test-only overrides.
- Both `Invoke` elements in `module.xml` carry `CheckStatus="true"`, so a failed installer step fails the load.
- `OcuDocket.Ops.Installer.EnsureUser` takes the name and password as arguments: no OcuDocket class exists in `%SYS`, where the security calls run. `Config.Record()` returns an error for an as-of date that is not a calendar date.
- `ci/install-tier.sh --no-bash` runs only the no-bash block, always removes its own copy's project, and skips with a reason when the default port is taken. The default run adds checks beyond the matrix: the installer's steps run a second time (status 1), and a wrong password is refused with an empty 401.
- The release tree is uploaded as one tar file, because the artifact upload drops the executable bit that `./install.sh` needs. The `release-tree` and `install` jobs do not run on pull requests (the epic's context puts the install tier on merge).
- `ci/static-checks.sh` checks path existence on the file system and scans line endings of tracked and untracked files that are not ignored, so it also runs before a commit. Actions are pinned to `actions/checkout` v7.0.1, `actions/upload-artifact` v7.0.2 and `actions/download-artifact` v8.0.2 by commit SHA.
- A restore requested with no saved copy keeps its flag and logs the failure (hardening is Story 1.3). `reset.sh` refuses when `saved/` is absent.
- Added in the review pass: before-start removes `failed` with `ready`; `OcuDocket.Ops.Installer.EnsureUser` changes an existing account only when it holds exactly `OcuDocket_User` (anything else is an error naming the account); install.sh's Docker messages are one line each and its installer-failure message says to fix the cause and run it again; `ci/static-checks.sh` pins the compose and Dockerfile values, the vendored IPM file's size and sha256 and the README parts' content, and requires every class in the `OcuDocket` package; the install tier runs a second stack (a failed install, then a retry with a custom account, password and as-of date) that is always removed; `ci/tests/container-scripts.test.sh` runs the three container scripts against a temporary folder (the install-OK branch of after-start stops process 1 and runs only in the tier).

**Architectural weight (the lead records under Rule 20):**
- `docs/readme/NN-name.md` files joined in name order, and `<!-- ci-run: <name> -->` markers on every runnable block.
- The sibling folder's file names.
- The state version format.

**Trap:** without `/.claude/** -text`, the LF rule would show a CRLF skill asset as modified (agent files are owner-only).

**Rule 1/2:** The status call (`OcuDocket.Api.Status`) is the first consumer of Config, Clock, SavedCopy and StateVersion. `ci/install-tier.sh` consumes it (see the matrix's Integration row).
- Consumed-by: 1.2 (router, envelope, contract), 1.3 (hardens before/after, the marker, and `ci/stack.sh` built on `install-tier.sh`), 1.4 (`/ocudocket/` and the printed address), 1.7 (the token app), 1.9 (installer, dataset id), 1.11 (roles become declarations), 1.12 (Config, Clock, StateVersion), 1.13 and 1.14 (installer before capture), 1.15 (status complete, CI tiers), and Epic 18 (`reset.sh`, the status call).
- Consumes: none.
- Extend, don't copy: no sibling exists in this repository. The patterns are adapted from OcuTalon, OcuPilot and the spikes, which are outside the repository.

**Ledger inbox:** none.

**Lead rulings at spec validation (2026-11-30, unattended run 20261130T2257Z-1-29):**
- Split: decided — keep Story 1.1 whole. The results only a GitHub run produces (x64 install time, CI-runner restore time, CI job times, the no-`.env` start on the default port) need a push to `main` or a manual run that spends the owner's Actions minutes, both owner-only; a sibling story could never close inside this run. They are ledgered as DW-1 (decision-pending, `human=`), and the addendum rows for them read "pending the first workflow run". The local install tier in a throwaway compose project is this story's evidence for the install and reset limits.
- Veto items 1 and 2 (CI actions, vendored IPM file): kept — inbox U-1. Veto item 3 (security posture) and the CI triggers: kept as planned — inbox U-2. No `feature/**` push trigger.
- Rule 20: the README-part convention, the sibling-folder file names and the state-version string are written into the spine's Conventions by the lead when the story is committed.

## Verification

**Commands:**
- (loop) `bash ci/static-checks.sh` -- expected: exit 0. The planned mutation: set `release/steps` to `1`, and the check goes red.
- (loop) `bash ci/tests/install-sh.test.sh` -- expected: all cases pass. Planned mutation: make the port pick always return the default, and the port-taken case goes red.
- (loop) `bash ci/tests/release-tree.test.sh` -- expected: pass.
- (loop) `bash ci/tests/container-scripts.test.sh` -- expected: all cases pass. Planned mutation: `healthcheck.sh` always exits 0, and the not-healthy case goes red.
- (loop) `ruby -ryaml -e 'YAML.load_file(".github/workflows/ci.yml"); YAML.load_file("docker-compose.yml")'`, and `docker compose config` in a temporary tree with no `.env` -- expected: both parse, and the published port is `127.0.0.1:52773`.
- (loop) Load and compile `src/OcuDocket` on slot A: `iris_doc_load` and `iris_doc_compile` with `server: "ocudocket-slot-a"` and `namespace: "SC"`, after `iris_server_info` reports 2026.1 on port 1960. Expected: no compile errors. Never run `Installer` methods on the slot.
- (loop) `D=$(mktemp -d)/ocd-it-$(date +%s); bash ci/release-tree.sh "$D" && bash ci/install-tier.sh --tree "$D" --down` (timeout 600000) -- expected: every matrix row passes, `install_seconds` is at most 300 and `reset_seconds` at most 60, and no `ocd-it-*` project is left in `docker compose ls -a`. Planned mutations: in the before-start command, skip adding 1 to the reset number, and the reset check goes red; drop `Resource` from `/ocudocket/api`, and the resource-gate check (`ocdother` refused) goes red.
- (once) The same install-tier command run again on a fresh tree -- expected: green twice in a row (hermetic).

Mutations (Rule 19), each applied, observed red, and reverted with the file byte-identical:
- AC-1 (tree, steps, classes, readme markers): `release/steps` set to `1` -> `ci/static-checks.sh` red on "release/steps is not exactly the line 0". A class renamed `SC.Api.Status` -> red on the class check. An unmarked `sh` block appended to `docs/readme/20-reset.md` -> red on the marker check.
- AC-2 (port pick, install.sh): the free-port test replaced by `if true` -> `ci/tests/install-sh.test.sh` red on "default port taken".
- AC-3 (capture and reset number): in `docker/before-start.sh`, the restore's `n=$((n + 1))` changed to `n + 0` -> `ci/install-tier.sh` red on "reset: resetNumber was N and is N". The capture's `put reset-number "$epoch"` changed to `epoch + 1` -> red on "status: capturedAt ..., resetNumber ..." (the epoch-seconds check).
- AC-4 (resource gate): the `Resource="OcuDocket_Api"` line removed from `module.xml` -> `ci/install-tier.sh` red on "gate: ocdother's token answers 200" and "gate: ocdother with HTTP Basic answers 200".
- AC-5 (status call, clock): `OcuDocket.Core.Clock.Now()` without the trailing `Z` -> `ci/install-tier.sh` red on the instants check (same line as the epoch mutation above, so that run showed both at once).
- Review pass, each applied, observed red, and reverted with the files byte-identical:
  - `docker/healthcheck.sh` changed to `exit 0` -> `ci/tests/container-scripts.test.sh` red on "healthy with no ready marker" (AC-3: healthy only once the marker exists).
  - `rm -f "$S/ready" "$S/failed"` changed to remove only `ready` in `docker/before-start.sh` -> container-scripts red on the no-flag case (a stale failure message).
  - The restore's `n + 1` changed to `n + 0` -> container-scripts red on the restore case. A ready marker written while a flag is pending in `docker/after-start.sh` -> red on "flag pending".
  - The compose bind changed to `0.0.0.0` -> `ci/static-checks.sh` red on the compose check (AC-2). "Windows through WSL 2 is not tested." changed in `docs/readme/10-install.md` -> static-checks red on the README content check (AC-7).
  - Installer, one install-tier run with three mutations at once, each seen on its own line: the account guard in `EnsureUser` made `If 0` -> red on "OCUDOCKET_USER naming a product account fails the install" (AC-4, only OcuDocket_User on the local account); the `Config.Record()` call removed -> red on "the install-time record" for both stacks (AC-5, the as-of date set at install); `Clock.Now()` returning a fixed instant -> red on "serverTime is within 600 s" and "serverTime moved forward" (AC-5, serverTime from the clock).
- AC-6 (README assembly): the readme files joined in reverse name order -> `ci/tests/release-tree.test.sh` red on "README.md differs" and on the section order. The workflow file is pinned as data by `ci/tests/package-files.test.sh` (mutations below); its first run is DW-1.

Shared surfaces: the roles `OcuDocket_User` and `OcuDocket_App`, the resource `OcuDocket_Api`, the application `/ocudocket/api`, Sam's account, the sibling folder's file layout, the status payload's fields, the `docs/readme/` assembly order, and `release/steps`. No existing test asserts on them. Every test added or changed passes on a fresh environment, in either order. Destructive checks (installer, capture, restore, account creation) run only in the throwaway compose project that `ci/install-tier.sh` starts and tears down, never on a slot.

QA stage (Rule 19), tests added (QA):
- Tier 1, shell, run by the `static` job: `ci/tests/reset-sh.test.sh` (reset.sh against a fake docker), `ci/tests/package-files.test.sh` (module.xml, `docker compose config`, the Dockerfile and the workflow read as data), `ci/tests/static-checks.test.sh` (`ci/static-checks.sh` against 18 changed copies of the tree). The `static` job runs every `ci/tests/*.test.sh` file through one glob (code review, AD-2), and `package-files.test.sh` fails if it does not, or if the job names a test file of its own.
- Unit tests on an instance, `OcuDocket.Test.<Layer>` (AD-22, run by `ci/install-tier.sh` inside the installed container and by `iris_execute_tests` on slot A): `src/OcuDocket/Test/Core/{ClockTest,ConfigTest,SavedCopyTest,StateVersionTest}.cls`, `src/OcuDocket/Test/Api/{EnvelopeTest,StatusTest,RouterTest}.cls`, `src/OcuDocket/Test/Ops/InstallerTest.cls`, and the two test doubles `src/OcuDocket/Test/Core/{ConfigEnv,SavedCopyFolder}.cls` (not test classes). 30 methods after code review.
- `ci/install-tier.sh` gained the step "unit tests" (after the installer repeat, before the accounts): one `DebugRunTestCase` for each `OcuDocket.Test.*Test` class. Since code review the results must hold a test case for every class, no failed test case, and as many methods as the classes define `Test` methods, with none failed; each failed case is printed.

QA mutations, each applied, observed red and reverted with the files byte-identical (`mutations_demonstrated=15`):
- mutation: `Clock.Now()` without the trailing Z -> `OcuDocket.Test.Core.ClockTest` red (AC-5, serverTime from the clock).
- mutation: `Config.Record()` stores the default instead of the configured date -> `ConfigTest:TestRecordStoresTheInstallValues...` red (AC-5, the as-of date set at install).
- mutation: `SavedCopy.ResetNumber()` returns the value plus 1 -> `SavedCopyTest:TestValuesAreReadFromTheirOwnFiles` red (AC-3, the reset number).
- mutation: `StateVersion.Current()` ends in `-1` -> `StateVersionTest` and `StatusTest:TestStateVersionAndResetNumberAgree` red (AC-5).
- mutation: `Envelope.Wrap` writes the dataset into `asOf` -> `EnvelopeTest:TestWrapHasTheFourKeysInOrder` red (AC-5).
- mutation: `Status.SetOrNull` sets an empty string instead of null -> `StatusTest:TestSetOrNull` red (AC-5, `restoredAt: null`).
- mutation: `Router` `UseSession = 1` -> `RouterTest:TestParameters` red (AC-4, no session). The seven above were applied together on slot A (`SC`), and the originals were loaded again from disk.
- mutation: `Config.IsDate` accepts any text shaped YYYY-MM-DD -> `ConfigTest:TestIsDate` and `TestRecordRefusesAnInvalidDate...` red, also inside the install tier ("unit tests: ... 29 methods with 2 failed", exit 1).
- mutation: `reset.sh` writes `capture` instead of `restore` -> `reset-sh.test.sh` red on "the flag restore is written, then one restart" (AC-3, the restore flag).
- mutation: `reset.sh` without the saved-copy guard -> `reset-sh.test.sh` red on "no saved copy".
- mutation: `Resource="OcuDocket_Api"` removed from module.xml -> `package-files.test.sh` red on the module.xml case (AC-4).
- mutation: compose `restart: always` -> `package-files.test.sh` red on both compose cases (AC-2).
- mutation: Dockerfile `COPY . ...` -> `package-files.test.sh` red on the Dockerfile case (AC-2, "only copies the package and the IPM file").
- mutation (code review, replacing the per-file line): the `static` job given a step that names `ci/tests/reset-sh.test.sh` -> `package-files.test.sh` red on "the static job names a test file of its own"; the glob narrowed to `ci/tests/install-sh.test.sh` -> red on "does not run every ci/tests/*.test.sh file by the glob" (AC-6, AD-2).
- mutation: the `release/steps` check in `ci/static-checks.sh` made `if true` -> `static-checks.test.sh` red on the two release/steps cases (AC-1). The 16 other changed copies in that test are each a mutation of the tree that the matching check must refuse.

Not pinned: the first x64 and CI-runner results (DW-1). The 500 answer of `Router.GetStatus` is pinned since code review (below).

Code review (2026-12-01), mutations, each applied, observed red and reverted with the files byte-identical (slot A mutants were loaded from scratch copies outside the repository, and the originals were loaded again from disk):
- mutation: `Router.GetStatus` without `Set %response.Status = ..#HTTP500INTERNALSERVERERROR` -> `RouterTest:TestGetStatusAnswers500WithAnEmptyBodyOnFailure` red on "the status is 500: 200 OK" (the failure is injected with an as-of record as long as the longest string).
- mutation: `Clock.Now()` reading `$Horolog` instead of `$ZTimeStamp` -> `ClockTest:TestNowIsUtcAndCurrent` red on "Now() is not after the clock read that followed it: 50399 ..." (AC-5, UTC). Before the fix this assertion could not fail: ObjectScript evaluates `seconds <= span + 1` as `(seconds <= span) + 1`.
- mutation: a scratch test class whose `OnBeforeAllTests` fails, loaded on slot A with the tier's unit-step queries -> `RES unit 9 9 1 31 30 0`, which the new gate fails and the old one (more than 0 methods, 0 failed methods) passed; the class was deleted.
- mutation: in `install.sh`, the wait counted from before `docker compose up -d` -> `install-sh.test.sh` red on "slow compose up"; the default down limit 60 -> 2 -> red on "a 3 s outage"; the down branch disabled -> red on "container down" (its own message); the `unset` of the shell's compose variables removed -> red on "exported compose variables".
- mutation: `after-start.sh`'s flag guard, or its saved-copy guard, disabled -> `container-scripts.test.sh` red on "flag pending" or "saved copy present" (a `failed` file, no signal to process 1); the restore's `n + 1` -> `n + 0` -> red on the restore case, which now builds its own fixture.
- mutation: `module.xml` with `Roles` at `Phase="Activate"` -> `package-files.test.sh` red on the order of Invoke and WebApplication (AC-4, roles before `/ocudocket/api`).
- `static-checks.test.sh` gained mutants for an `SC` class whose name matches its path, an `Ens` class, a `%` class and `node_modules` not ignored; each is red on its own check.
- The install tier ran once on a fresh throwaway tree assembled from the patched working tree: all 45 checks green, install 27 s, reset 11 s (macOS arm64, Docker Desktop), 30 unit methods in 8 classes, and no project, volume or image left.

**Manual checks:**
- `git status --short` after the `.gitattributes` change lists only this story's files.
- The addendum's new E-rows state the host each time was measured on.

## Auto Run Result

Status: done
Blocking condition: none

Summary: the skeleton install is in place. One IPM package (`module.xml`, eight `OcuDocket.*` classes) with the token application, a thin image whose before-start and after-start commands capture once and restore on a flag, `install.sh` and `reset.sh`, the README install and reset parts, the CI scripts (release tree, install tier, static checks, two hermetic tests plus the container-scripts test) and the first GitHub workflow. Addendum rows E-74 to E-78 record the results; the x64, CI-runner and default-port results are pending the first workflow run (DW-1).

Files changed: `Dockerfile`, `docker-compose.yml`, `.dockerignore`, `.env.example`, `.gitattributes`, `.gitignore`; `docker/` (before-start, after-start, healthcheck, IPM file and license); `module.xml` and `src/OcuDocket/{Api,Core,Ops}` (Router, Envelope, Status, Config, Clock, SavedCopy, StateVersion, Installer) with `.gitkeep` placeholders for the rest of the tree; `install.sh`, `reset.sh`; `docs/readme/10-install.md`, `20-reset.md`; `ci/` (release-tree.sh, install-tier.sh, static-checks.sh, tests/install-sh.test.sh, tests/release-tree.test.sh, tests/container-scripts.test.sh); `.github/workflows/ci.yml`; `release/steps`; the architecture addendum; this spec.

Review findings (59 across four layers, none high): 16 medium, 38 low, 5 false. Patched in the review pass: the stale `failed` file, the account guard in `EnsureUser`, one-line Docker messages and retry guidance in install.sh, the compose, IPM sha256 and README-content checks, `OcuDocket` as the only allowed class package, serverTime and as-of record checks, the second install-tier stack (failed install, retry, custom account and date), the new container-scripts test, pipefail in release-tree.sh, the listener wait and tighter greps in install-sh.test.sh, and the workflow parse step. Deferred: one medium (capture or restore failure with no message, Story 1.3). Rejected with reasons: see the triage log (for example the Compose version guard, `.env` port parsing, the bash 3.2 CI job, `Config.Record()` overwriting on a repeated install).

Follow-up review recommended: true. Two or more medium entries were patched, and the unverified risk is that the install tier's second stack and the `EnsureUser` guard have run only on this Mac (macOS arm64, Docker Desktop); their first x64 run is the first workflow run.

Verification: `ci/static-checks.sh` (13 checks), `ci/tests/install-sh.test.sh` (9, also under bash 3.2), `ci/tests/release-tree.test.sh` and `ci/tests/container-scripts.test.sh` (11) pass; the workflow and compose file parse; `docker compose config` with no `.env` publishes `127.0.0.1:52773`; `src/OcuDocket` loads and compiles on slot A (`SC`, 2026.1) with no errors and no installer method run there; `ci/install-tier.sh --down` was green on fresh trees (install 27 s, reset 11 s, macOS arm64, Docker Desktop) three times after the patches, and left no `ocd-it-*` project. `--no-bash` was skipped because port 52773 is held on this Mac. Mutations are recorded under Verification.

Residual risks: the first workflow run is not yet made (DW-1); the saved copy's failure paths are Story 1.3's.
