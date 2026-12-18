---
title: 'Story 18.5: Install the demo again once a day on a new volume'
type: 'feature'
created: '2026-12-03'
status: 'done'
baseline_revision: '378fa03e6922022b7f37186b89724adaf7725340'
baseline_commit: '378fa03e6922022b7f37186b89724adaf7725340'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-18-context.md'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-18-4-run-the-host-check-restore-when-due-start-when-stopped.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** The demo's saved copy is taken once per install, so without a new install it ages for the whole voting week (FR-37, AD-24). The instance has no route to GitHub, so an install on the demo cannot fetch the dataset itself (U-30). Four gaps routed from Stories 18.3 and 18.4 are still open: a daily-install marker that outlives its install (DW-80), a hung run that holds the lock in silence (DW-90), a failing restore that restarts the instance every minute (DW-91), and a post-check that is lost when the status call is late (DW-92).

**Approach:** Extend `demo/host-check.sh` at its seam after `decide`. Once a day, at or after `DEMO_INSTALL_HOUR` (a UTC hour taken from the status answer's `serverTime`), in place of a due restore or when nothing is due, the check installs again on a new Docker volume. It sets the marker, stops the instance, and prepares the new volume in a one-off container of the `iris` service that initializes IRIS's data folder and copies the host's verified dataset copy into the install's fetch folder. Then it starts the instance on the new volume, waits for the install, and switches (`DEMO_VOLUME` in the root `.env`) only when the new install is ready. Otherwise it goes back to the earlier volume and alerts. A new `demo/dataset.py` fetches the host copy once and checks it against the manifest. The overlay names the volume through `DEMO_VOLUME`.

## Boundaries & Constraints

**Always:**
- Due rule for the daily install: `DEMO_INSTALL_HOUR` (the last line `^DEMO_INSTALL_HOUR=[0-9]{1,2}$` of `demo/.env`, 0 to 23, read like `DEMO_MIN_FREE_MB` and never sourced; missing or out of range means the daily install is off) is not later than the hour of `serverTime`, and `demo/state/daily-install.day` does not hold the date of `serverTime`. Both come from the status answer the run just read. The host's clock decides nothing (AD-14). The daily install runs only in a run whose status call answered. It runs in place of a due restore (no `./reset.sh` that run, even during a restore back-off) or when nothing is due.
- An attempt writes the date of `serverTime` to `daily-install.day` first, so a day has one attempt whatever its outcome ("only once that day").
- Order of one daily install, all inside the run and under its lock:
  1. **Host checks, nothing changed yet.** The host copy matches the manifest (`python3 -I demo/dataset.py check <id>`). The free space read by `check_space`'s means is at least `DEMO_MIN_FREE_MB`. A failure raises `install`, and the demo is left as it was.
  2. Write the journal `demo/state/daily-install.run` (`old=<volume> new=<volume> step=<prepare|install|switched>`), then the marker `demo/state/daily-install`, then `demo/state/post-check.pending`.
  3. `docker compose stop iris`. The earlier volume is kept.
  4. **Prepare.** A one-off container of the `iris` service on the new volume, with the host copy's `upstream/` and `demo/seed-volume.sh` mounted read-only and the command `--after <the seed script>`. IRIS initializes its data folder. The script copies the upstream files to `/durable/iris/mgr/ocudocket/fetched/<id>/upstream/` and sends TERM to process 1. The container is removed afterwards.
  5. **Install.** `docker compose up -d --no-deps iris` with `DEMO_VOLUME=<new>` in that command's environment (every Compose call from step 4 until the switch carries it; the fall-back's calls do not). The image's own first install runs: its fetch reuses each seeded file only when the file's SHA-256 matches the manifest (`dataset_fetch.fetch`, unchanged).
  6. **Ready**, within `DEMO_INSTALL_WAIT` seconds of the stop (a test-only override; default 900): the container is healthy, `/durable/ocudocket/failed` is absent, the status call answers, and its `resetNumber` is greater than the one read before step 1 (AR-25).
  7. **Switch.** Replace or append the line `DEMO_VOLUME=<new>` in the root `.env`, keeping every other line byte for byte (temporary file, then a rename). Then the journal's `step=switched`, then `docker volume rm <old>`, then remove the marker and the journal. Log `installed` with the seconds from marker set to marker removed, then run the post-check.
  8. **Fall back** on any failure from step 3 on: remove the one-off container if it is left, `docker compose up -d --no-deps iris` with the root `.env` unchanged (the earlier volume), wait for health (`DEMO_CHECK_WAIT`), read the status call, `docker volume rm <new>`, then remove the marker and the journal. Log `fell-back`, raise `install` naming the step and the reason (the first line of `failed`, or "not ready in N s"), then run the post-check.
- Volume names: the old one is the volume mounted at `/durable` in the running `iris` container (`docker inspect`). The new one is `<compose project>_durable_<serverTime as YYYYMMDDHHMMSS>`. Every name must match `^[A-Za-z0-9][A-Za-z0-9_.-]*$`. The check removes only a volume named in its journal, and never the one the `iris` container mounts.
- `demo/compose.yml` names the volume `${DEMO_VOLUME:-${COMPOSE_PROJECT_NAME}_durable}`, so with no `DEMO_VOLUME` line the name is the one the base file gives today. Every existing overlay stack is unchanged.
- A run that finds a journal (an earlier run was killed or the host rebooted) finishes it before anything else. With `step=switched`, or a root `.env` that already names `new`, it removes `old` when that volume is not mounted. Otherwise it falls back as in step 8. It removes the marker either way.
- The EXIT trap, the one cleanup point, removes the marker and the lock on every exit path (DW-80). It runs no docker command.
- DW-90: a run that finds the lock held writes `skip` and adds one to `demo/state/host-check.skips`. On the 30th consecutive skip it raises `lock`. A run that takes the lock resets the count and passes `lock`. A lock whose PID is alive but whose process is not a host check (`ps -p <pid> -o args=` does not contain `host-check.sh`) is taken over like a dead one.
- DW-91: after a failed restore, the next 10 runs whose decision is `restore` log `restore-wait <remaining>` and do not run `./reset.sh`. The count is in `demo/state/restore.wait`, and a successful restore or a run with nothing due removes it.
- DW-92: before every start, restore, switch and fall-back, the check writes `demo/state/post-check.pending`. A run runs `post_check`, then removes that file, when the file exists, the status call answered, and no restore or install failed in that run. This replaces 18.4's in-run condition.
- New alert keys: `install` (host copy, space, a fall-back, or an earlier volume that could not be removed) and `lock`. New action words: `install`, `installed`, `fell-back`, `restore-wait`. Every 18.4 rule still holds: no secret anywhere, every file it writes mode 600 and owned by the deploy user, no root, no `sudo`, no `pgrep`, bash 3.2, cron's environment, `unset DEMO_VOLUME` beside the other compose variables, no clock read in a session text.
- `demo/dataset.py` (Python standard library, run with `python3 -I`): `fetch [<id>]` runs the instance's own `ocudocket_io.dataset_fetch.fetch(data/<id>, demo/dataset/<id>)` from the tree's `python/`, and `check [<id>]` makes no request: each manifest entry's file under `demo/dataset/<id>/upstream/` exists and has its `sha256`. Each prints one PASS or FAIL line and exits 0 or 1. `<id>` defaults to `supplied` and must be a plain name. The copy is public data: folders mode 755 and files 644, so the one-off container's user can read it. The dataset id the check uses is the last `OCUDOCKET_DATASET=` line of the root `.env`, else `supplied`.

**Never:**
- Do not edit `src/`, `python/`, `web/`, `contract/`, `data/`, `expected/`, `mcp/`, `install.sh`, `reset.sh`, `docker/`, `Dockerfile`, the root `docker-compose.yml`, `ci/stack.sh` or `ci/install-tier.sh`. Do not rebuild or change the image. A need there is `## Clarification Needed`.
- Never write under `/durable/iris` of a volume IRIS has not initialized (a pre-existing `/durable/iris` stops IRIS from starting, measured at planning). Nothing is written into a volume after its install has begun. Nothing is set on the serving instance. The seed script opens no IRIS session.
- No network call from the host check (only `demo/dataset.py fetch`, run by hand or by the deploy, reaches GitHub). No live host, no `ssh`, no cron installed, no outward alert service. Do not plan or perform Story 18.2's deploy, and do not set `DEMO_INSTALL_MINUTES` on any server.
- Two IRIS instances never run at once: the old container is stopped before the one-off starts.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Off | No valid `DEMO_INSTALL_HOUR` | 18.4 behavior only | -- |
| Before the hour | `serverTime` hour < H | No install; normal decision | -- |
| Due, nothing due | Hour reached, no attempt today, `startsFreshAt` null | `install`, marker, prepare, install, switch, `installed`, post-check; new volume mounted; resetNumber > before; old volume gone; marker gone | -- |
| Due, restore due | As above, `startsFreshAt` <= `serverTime` | The install in place of the restore; `reset.sh` not run | -- |
| Second run that day | `daily-install.day` = today | No install | -- |
| Host copy bad | A file missing or with another hash | `install` alert; nothing stopped; no marker left | -- |
| Low space | Free < `DEMO_MIN_FREE_MB` | `install` alert; nothing stopped | -- |
| Install fails | `failed` written on the new volume | `fell-back`; earlier volume serves; resetNumber as before; new volume removed; marker gone | `install` alert with `failed`'s line |
| Install late | Not ready in `DEMO_INSTALL_WAIT` | As "Install fails" | `install` alert "not ready in N s" |
| Prepare fails | One-off container fails or does not end in budget | As "Install fails" | `install` alert names prepare |
| Not later | New resetNumber <= old | As "Install fails" | `install` alert |
| Killed mid-install | TERM: trap; SIGKILL or reboot: journal left | TERM: marker and lock removed. Next run finishes the journal: falls back, or completes a switched one | `install` alert on fall-back |
| Volume not removed | `docker volume rm old` fails after the switch | Switch stands | `install` alert names the volume |
| Hung run (DW-90) | Live lock holder | `skip` x29 silent, 30th raises `lock`; cleared when a run takes the lock | Live non-host-check PID: taken over |
| Failing restore (DW-91) | `reset.sh` fails | Next 10 due runs `restore-wait`; the 11th retries | -- |
| Late status (DW-92) | Start or restore, status unconfirmed in that run | Pending file stays; the first later run with an answer runs the post-check | -- |

</intent-contract>

## Code Map

- `demo/host-check.sh` -- EXTEND (do not copy). The seam is in `main` (L423-475) after `decide` (L259-262). Reuse `read_status`/`read_status_wait` (L227-257), `read_service` (L144-152), `start_instance`'s wait shape (L154-175), `raise`/`pass` (L125-139), `post_check` (L310-388), `check_space` (L403-419; split its `df` read so the install's precondition reuses it) and `min_free_mb` (L393-401; generalize to read any one `demo/.env` key by pattern, for `DEMO_INSTALL_HOUR`). The lock is `take_lock` (L98-118: add the skip count and the PID identity), and the trap `cleanup` (L89-95) gains the marker. `restore_instance` (L265-285) gains the back-off. 18.4's post-check condition (L467-469) becomes the pending file. The header (L1-31) lists the new files, keys, words and overrides. Keep the 3 `py_` parts as they are: the hour and the date are substrings of `serverTime` (`YYYY-MM-DDTHH:MM:SSZ`), with no new python part.
- `demo/seed-volume.sh` -- NEW, container-side POSIX `sh`, run by iris-main as `--after` in the one-off container as the instance's user. It reads `DEMO_DATASET_ID` (a plain name, else it exits with no copy). It copies `/opt/demo/upstream/.` into `/durable/iris/mgr/ocudocket/fetched/<id>/upstream/`, then sends `kill -TERM 1` (the after-start capture's own way to stop, E-74) and exits 0.
- `demo/dataset.py` -- NEW. The sibling is `ci/dataset.py` (L43-60 import pattern, L223-251 `fetch`). It is not reused because it fetches every dataset folder of a data dir, refuses `--to` when there is more than one (the second-dataset step adds one), and its cache is "for CI and tests only". Reuse `ocudocket_io.manifest.load`, `dataset_fetch.validate` and `dataset_fetch.fetch` from `python/`, read-only.
- `python/ocudocket_io/dataset_fetch.py:177-215` -- READ-ONLY. `fetch` reuses `<target>/upstream/<path>` without a request when its sha256 matches, and else deletes it and requests it. `src/OcuDocket/Product/Dataset.cls:48-53, 286-331` -- READ-ONLY: `FetchFolder` = manager dir + `ocudocket/fetched/<id>/`, `/durable/iris/mgr/` on Docker (E-91). `Installer.RemoveStale` prunes only the package's copy targets, not `fetched/` (`src/OcuDocket/Ops/Installer.cls:233-250`).
- `docker/after-start.sh`, `docker/before-start.sh`, `docker/healthcheck.sh`, `Dockerfile` -- READ-ONLY. On a volume with no saved copy and no flag, the after-start runs the first install, writes `failed` on a refusal, and captures with TERM to process 1. The health check is the ready marker. `/durable` is owned by uid 51773 in the image, so a new volume takes that ownership (E-75).
- `install.sh:66-80, 157-162` -- READ-ONLY. `.env` is appended to and never rewritten. Its `env_value` (last line wins, quotes stripped) is the reading rule the check uses for the root `.env`.
- `demo/compose.yml` -- add the top-level `volumes: durable: name: ${DEMO_VOLUME:-${COMPOSE_PROJECT_NAME}_durable}` and one header line naming `DEMO_VOLUME`. Planning measured, with `docker compose config` and Compose 5.7.1, that `${COMPOSE_PROJECT_NAME}` interpolates to the project name, from `-p`, from `.env` and from the folder name alike.
- `demo/.env.example` -- add `DEMO_INSTALL_HOUR=` (UTC hour 0-23; empty means off; Epic 30 names it). Reword `DEMO_INSTALL_MINUTES`'s comment: the deploy sets it to the seconds of the latest `installed` line, rounded up to whole minutes. In the list of root `.env` lines, add `DEMO_VOLUME=<written by the host check's daily install; do not edit>` and `OCUDOCKET_DATASET` (read by the check).
- `.gitignore:45-55` -- add `demo/dataset/` with a comment (the host copy).
- `demo/tests/host-check.test.sh` -- EXTEND with parts `daily` and `fallback` (stacks `demo185d` and `demo185f`), reusing its tree copy, `overlay.sh`, its status reader and its `HOSTCHECK` line. A part over about 9 minutes is split.
- `ci/tests/demo-host-check.test.sh` -- EXTEND its fake `docker` (it logs argv and answers from `$FAKE_DIR` files) for `stop`, `run`, `up -d --no-deps`, `inspect`, `volume rm` and `rm -f`. Give it a fake `python3 -I demo/dataset.py check` answer by file. Its live-lock case needs a holder whose command line contains `host-check.sh`.
- `ci/tests/demo-files.test.sh` -- shared surfaces: the `.env.example` names (L198, ten with `DEMO_INSTALL_HOUR`), the session pin (L238-242), the parse list (L278), the addendum pins (L248-350), the ignore rules (L205). Its python-part pin (L266) stays at three parts.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- new section after "The host check (Story 18.4, ...)" (L270-280), rows from E-215. Section 3 is L282-304.

## Tasks & Acceptance

**Execution:**
- `demo/compose.yml`, `demo/.env.example`, `.gitignore` -- As in the Code Map. -- The overlay names the volume.
- `demo/dataset.py` -- Create it as under Always. Its docstring says how to run it, where the copy goes, that `check` makes no request, and the file modes. -- AC 5.
- `demo/seed-volume.sh` -- Create it as in the Code Map. -- AC 5.
- `demo/host-check.sh` -- Extend it as under Always and in the matrix (the daily install, journal recovery, trap, DW-90, DW-91, DW-92), with its header updated. -- AC 1-4, 7-11; AD-12, AD-14, AD-24.
- `ci/tests/demo-dataset.test.sh` -- Create it (tier 1, no Docker, no network: `https_proxy` and `HTTPS_PROXY` set to a closed local port). Use a fixture dataset folder whose manifest has the github source shape and entries whose bytes are in the fixture. Cover: `check` PASS when all match; FAIL for a missing file and for a changed byte, with no request made; `fetch` reusing every present file with 0 requests; an unsafe id refused; file modes 644 and folder modes 755. -- AC 5.
- `ci/tests/demo-host-check.test.sh` -- Extend it with one case for each matrix row from "Off" on, plus: the hour boundary (H equal to the hour of `serverTime`, and one hour before it); a host clock at 1970 and at 2099 changing no install decision; the marker absent after every exit path, each its own case (success, install fails, install late, prepare fails, not later, host copy bad, low space, TERM during the install wait, journal recovery to fall back, journal recovery to switched); no `docker volume rm` of the old volume before the `.env` write, and never of the mounted one; the root `.env`'s other lines unchanged byte for byte; DW-90 (29 skips silent, the 30th `lock`, cleared after; a live non-host-check PID taken over); DW-91 (10 `restore-wait` runs, then a retry); DW-92 (a pending file from a late status runs the post-check on the next run; a failed restore after a start leaves it pending). The existing hygiene runs in every case. -- The decision logic pinned.
- `demo/tests/host-check.test.sh` -- Add the parts:
  - `daily`: the tree copy runs `python3 -I demo/dataset.py fetch` before `ci/stack.sh up --name demo185d` (the usual demo env). The stack's `demo/.env` gets `DEMO_INSTALL_HOUR=0` and `DEMO_MIN_FREE_MB=1`. Record the reset number and the mounted volume. Run the check in the background of the test script:
    - while it runs, a page path through the proxy answers with `X-OcuDocket-Proxy: install`, and the earlier volume still exists;
    - after it, the log has `install` and `installed`, the marker and the journal are gone, `iris` mounts a new volume named in the stack's `.env`, the earlier volume is gone, the status call shows a reset number greater than before and nothing due, `fetched/supplied/load/` holds 17 files (installed with no route to GitHub), and the post-check raises no alert;
    - a second run logs no `install`.
    - `HOSTCHECK` gives `prepare_s`, `install_s` (marker to `installed`), `durable_kb_old`, `durable_kb_new` (both read while both exist) and `free_mb`.
  - `fallback` (stack `demo185f`):
    - (a) one upstream file of the copy changed: the run raises `install`, no stop, no marker, and the reset number is unchanged;
    - (b) the file restored, `DEMO_INSTALL_WAIT=30`, and `DEMO_INSTALL_HOUR=0` with the day file removed: the run logs `fell-back`, the earlier volume is mounted, the status call answers with the same reset number as before, the new volume is gone, the marker is gone, and one `ALERT install` appears;
    - `HOSTCHECK` gives `fallback_s`.
  - Both: no secret printed; teardown through `overlay.sh`, with no `demo185*` container, volume or network left. -- AC 1-5 on a real instance (AD-22, AD-23); the Integration AC.
- `ci/tests/demo-files.test.sh` -- Extend the pins:
  - ten `.env.example` names, and the `DEMO_VOLUME` line in the root-`.env` list;
  - `demo/dataset/` ignored;
  - the session pin, so that only `demo/host-check.sh` and `demo/seed-volume.sh` reach into a container. The seed script opens no `iris session`, writes only under `fetched/` and signals process 1. The check removes volumes only with `docker volume rm` of a journaled name;
  - the overlay's volume line;
  - `bash -n` on the new scripts;
  - the new keys and action words in the header;
  - the addendum rows and section 3 lines. -- Static pins.
- `addendum.md` -- Add the section "The daily install (Story 18.5, <date>)", rows from E-215, each naming Story 18.5:
  - a pre-existing `/durable/iris` stops IRIS's first start with an upgrade error (measured at planning), so the copy is seeded after IRIS has initialized the folder: a one-off run with `--after` took 6 s on the bare image (measured at planning) and the measured `prepare_s`;
  - `${COMPOSE_PROJECT_NAME}` interpolation (Compose 5.7.1);
  - the install's seconds on the local stack and the rule for `{n}` (seconds rounded up to whole minutes, 2 to 99);
  - the two-volume footprint and the free-space threshold it sets: the default stays 4096 unless twice the measured two-volume footprint exceeds it, in which case it is raised to that figure rounded up to 512 MB;
  - the fall-back's seconds;
  - the new keys and the journal.
  In section 3 add: "The daily install on the demo's server (its time, which sets `DEMO_INSTALL_MINUTES`, its two-volume footprint, and the host's Compose version for `${COMPOSE_PROJECT_NAME}`): measured on local stacks (<row ids>); pending Story 18.2's deploy." -- AC 6.

**Acceptance Criteria:**
- AC 1. Given `DEMO_INSTALL_HOUR` names an hour, when a run at or after that hour of `serverTime` finds nothing due or a restore due, then it installs again on a new volume in place of that restore, and no other run that day of `serverTime` installs.
- AC 2. Given the daily install is running, when a visitor opens a page path, then the proxy serves the long form (the marker exists), the earlier volume still exists, and the marker is gone when the run ends.
- AC 3. Given the new install becomes ready, when the check switches, then `iris` serves from the new volume named in the root `.env`, the status call shows a reset number greater than any before, and the earlier volume is removed only after the `.env` names the new one.
- AC 4. Given the new install writes `failed`, is not ready within `DEMO_INSTALL_WAIT`, or its preparation fails, when the check sees it, then the earlier volume serves again with the same reset number, the new volume is removed, and `ALERT install` names the reason.
- AC 5. Given the instance has no route to GitHub, when the daily install loads the dataset, then the files come from the host copy that `demo/dataset.py` fetched at the pinned commit and checked against the manifest's SHA-256, the install's own fetch still checks each file's hash before it uses it, and after the switch the post-check (tasks, timers, heartbeat) runs.
- AC 6. Given the daily install on a local stack, when the test times it, then the seconds are recorded in the addendum with the rule that turns them into `{n}`, and the live time on the demo's server is recorded as pending Story 18.2.
- AC 7 (DW-80). Given any exit path of a run that set the marker (success, failure, timeout, fall-back, TERM, or recovery of a killed run), when the run ends, then `demo/state/daily-install` does not exist, and a test pins each path.
- AC 8 (DW-90). Given a run holds the lock and does not end, when later runs skip, then the 30th consecutive skip raises `lock`, and a lock held by a live process that is not a host check is taken over.
- AC 9 (DW-91). Given a restore failed, when the next runs find a restore due, then 10 of them log `restore-wait` without running `./reset.sh`, and the 11th retries.
- AC 10 (DW-92). Given a start, restore, switch or fall-back whose status read did not answer, or whose restore failed, in that run, when a later run reads the status call, then that run runs the post-check once.
- AC 11. Given any run, when its files, output and docker calls are inspected, then no secret appears, every file the check writes is mode 600 and owned by the running user (the host copy is 644/755, written by `demo/dataset.py`), only journaled volumes that no container mounts are removed, and a run as root writes nothing.

### Review Findings

Code review 2026-12-03 (first review; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, plus the reviewer's own pass). Each entry: severity, fix-risk, footprint.

- [x] [Review][Patch] The fall-back never confirms that it is back on the earlier volume: when its own start fails (Docker down after a reboot, a failed `up`), it still deletes the journal and logs `fell-back`, so the instance can stay on the unfinished new volume with the root `.env` naming the earlier one; and nothing checks before the stop that the root `.env` resolves to the mounted volume, which is what the fall-back's `up` starts [demo/host-check.sh:613-645, 686-695, 815-817] -- med; fix-risk med (the fall-back path, covered by tier 1 and the stack `fallback` part); in-story
- [x] [Review][Patch] `remove_volume` counts "Docker did not answer" as "the volume is gone" (a failed `docker volume inspect` for any reason), so a recovery run before `dockerd` is ready reports the earlier volume removed, clears `install` and drops the journal [demo/host-check.sh:593-598] -- med; fix-risk low; in-story
- [x] [Review][Patch] The `.env`-write guard that keeps the earlier volume until the `.env` names the new one (AC 3) has no test: dropping it, and the temporary file's removal, left all 290 tier-1 cases green [demo/host-check.sh:773-776; ci/tests/demo-host-check.test.sh] -- med; fix-risk low; in-story
- [x] [Review][Patch] The lock-holder cases `livelock` and `skips` run the check before the holder's command line names `host-check.sh` (fork before exec), so the first run can take the lock over on a loaded host [ci/tests/demo-host-check.test.sh:683, 1123] -- med (Rule 19 hermeticity); fix-risk low; in-story
- [x] [Review][Patch] The tier-1 case "the one-off container runs the seed script as --after ..." fails when `TMPDIR` ends in `/` (the macOS default): the case folder keeps `//`, the check's root does not [ci/tests/demo-host-check.test.sh:43] -- med (Rule 19 fresh environment); fix-risk low; in-story
- [x] [Review][Patch] `fall_back`'s health wait is a near-copy of `start_instance`'s loop (Rule 2; the Code Map said to reuse it): the two callers can drift on what "healthy" means [demo/host-check.sh:232-253, 619-629] -- med; fix-risk low (tier 1 covers both callers); in-story
- [x] [Review][Patch] An empty `DEMO_INSTALL_HOUR=` appended after a valid one does not switch the daily install off (the last *valid* line is read), against `.env.example` ("the last one if there are two") [demo/host-check.sh:485-491] -- low; fix-risk low; in-story
- [x] [Review][Patch] `.env.example`'s rule for `DEMO_INSTALL_MINUTES` has no floor of 2 (E-217 has it), and the `installed` line a recovery writes has no `seconds=` [demo/.env.example:24-27] -- low; fix-risk low; in-story
- [x] [Review][Patch] `demo/seed-volume.sh` exits 0 when the stop could not be sent, against its own header [demo/seed-volume.sh:32] -- low; fix-risk low; in-story
- [x] [Review][Patch] Two static pins claim more than they check: the seed script's PASS text names an allow-list it does not test, and the one-off-container pin misses `docker run`/`docker create` [ci/tests/demo-files.test.sh:301, 326] -- low; fix-risk low; in-story
- [x] [Review][Patch] The lock-holder cases kill the holder's `bash` and leave its `sleep` running [ci/tests/demo-host-check.test.sh:683, 1123] -- low; fix-risk low; in-story
- [x] [Review][Patch] `is_host_check` fails open: when `ps` itself fails, a live host check's lock is taken over and two runs can act at once [demo/host-check.sh:146-153] -- low; fix-risk low; in-story
- [x] [Review][Patch] After the prepare timeout, `wait` on the Compose client can block for good if the client does not end on TERM; the one-off container is removed only afterwards [demo/host-check.sh:727-731] -- low; fix-risk low; in-story
- [x] [Review][Patch] `demo/dataset.py` prints a traceback, not its one FAIL line, when the fetcher cannot be imported [demo/dataset.py:65, 88] -- low; fix-risk low; in-story
- [x] [Review][Patch] A run that recovers a killed install does not own that run's marker, so a TERM during the recovery leaves it for one more minute [demo/host-check.sh:791-801] -- low; fix-risk low; in-story
- [x] [Review][Patch] `restore.wait` stays after a daily install that fails in a run with nothing due (DW-91: a run with nothing due removes it) [demo/host-check.sh:854-855] -- low; fix-risk low; in-story
- [x] [Review][Patch] `unset DEMO_VOLUME` is pinned only by a text match: no case runs the check with `DEMO_VOLUME` in its environment [ci/tests/demo-host-check.test.sh] -- low; fix-risk low; in-story
- [x] [Review][Patch] The `..` manifest-path case passes with the path validation removed (the resolved file is simply missing) [ci/tests/demo-dataset.test.sh:140-144] -- low; fix-risk low; in-story
- [x] [Review][Patch] Stack `fallback` compares the mounted volume and the start times without checking that they were read (two empty values compare equal) [demo/tests/host-check.test.sh:527-539] -- low; fix-risk low; in-story
- [x] [Review][Patch] The tier-1 name "the stop and the sign-in calls carry no DEMO_VOLUME" checks only the stop [ci/tests/demo-host-check.test.sh:827] -- low; fix-risk low; in-story
- [x] [Review][Patch] AC 5's seeding and AC 8's takeover clause have no recorded mutation; the new pinning tests need theirs [spec `## Verification`] -- low; fix-risk low; in-story
- [x] [Review][Patch] Stack `daily`'s look "the earlier volume existed at every look while the install ran" races step 7 (the earlier volume is removed, then the marker): a look that sees the marker and then, about 100 ms later, the volume gone fails a correct run; seen red once in this review's re-run [demo/tests/host-check.test.sh:497] -- med (Rule 19 hermeticity: a real-runtime assertion that fails at random); fix-risk low; in-story (found by the reviewer while verifying)
- [x] [Review][Defer] `pass install` runs once the step-1 checks pass, so an install that keeps failing logs CLEARED then ALERT `install` each day, and an "earlier volume could not be removed" alert is cleared while the volume stays [demo/host-check.sh:705] -- deferred: low, wontfix-accepted DW-112 (one key can re-alert a new day's reason only by clearing first; the stack `fallback` part pins it; Story 18.6 owns delivery)
- [x] [Review][Defer] `root_env` is a line-for-line copy of `install.sh`'s `env_value` (Rule 2): the spec names that reader as the rule, and `install.sh` is outside Epic 18's footprint and cannot be sourced [demo/host-check.sh:536-551; install.sh:65-79] -- deferred: low, wontfix-accepted DW-113 (a spec-forced copy with no Epic 18 story to unify it)

Rejected (one line each):
- `low` The `lock` alert at 30 skips can fire in a worst-case run of over 30 minutes (blind, auditor): AC 8 fixes 30; the next run that takes the lock clears it. The fix edits the spec.
- `low` A skipping run's `raise lock` can race the holder's `pass` on `alerts.active` (blind, edge): both writes would have to land in the same instant after 30 minutes of holding; the fix is a second alert file.
- `low` An unreadable root `.env` would make the switch write a one-line `.env` (edge): unreachable in a run, since Compose reads the same file for the overlay and the status call fails first.
- `low` A symlinked root `.env` becomes a regular file (edge): the deploy writes a regular file; mode 600 is the spec's rule.
- `low` A failed removal of the earlier volume is never retried (edge): it fails only when a container mounts the volume or Docker errors, and the alert names the volume; a retry list is more than a correction.
- `false` A `demo/state` that refuses writes retries the install every run (edge): the lock file is written in that folder first, so such a run only skips.
- `low` A new container that stays exited is seen only at `DEMO_INSTALL_WAIT` (edge): the capture restart makes "exited" a normal state; the spec's readiness rule is the budget.
- `low` A recovery's fall-back shows the short page, not the long one (edge): cosmetic; the spec removes the marker either way.
- `low` `OCUDOCKET_DATASET` with an inline comment or `export` is read unlike Compose (edge): the Code Map makes `install.sh`'s `env_value` the reading rule (spec-bound).
- `low` `dataset.py` chmod follows a symlink placed in the copy (edge): the copy is written by `fetch` itself; the fix adds guards.
- `low` Under a deploy umask of 077 the container's user cannot read `demo/seed-volume.sh` (edge): Ubuntu's default umask gives others read and execute; a note for Story 18.2's deploy.
- `low` No test sends TERM during the prepare step (verification-gap): the marker part is the trap pinned by `daily-term`; an orphaned Compose client is removed by the next run's recovery.
- `low` Stack `fallback` (b) relies on prepare < 30 s < install (verification-gap): true on the measured host by a wide margin (10 s and 58 s); a deterministic failing install needs more than a correction.
- `low` D1 says "only the volumes it created", while step 7 removes the first install's `<project>_durable` (auditor): the code follows step 7, AC 3 and AD-24; the wording is the lead's to fix in the spec.
- `low` A pre-existing volume named like `d_new` would be seeded and removed (auditor): the name carries `serverTime` to the second, one attempt a date.
- `low` The stack reads the two volume sizes before and after, not while both exist (auditor): the earlier volume is stopped during the install, so its size does not change.
- `low` Two IRIS could run at once if `docker rm -f` of the one-off container failed (auditor): that removal fails only when Docker fails, and then the start fails too.
- `false` `seed-volume.sh`'s test overrides are not in the spec (auditor): their defaults are the spec's values; they are how tier 1 runs the script without a container.

## Spec Change Log

- 2026-12-03, lead: D1 reworded to match step 7 / AC 3 (the earlier volume, including the first install's, is removed after a verified switch); U-45 corrects the U-44 item.

- 2026-12-03, lead: the implement stage's finalize commit 967b562 dropped `## Design Notes`, `## Verification` and `## Auto Run Result`; the lead restored Design Notes and the planned Verification commands from the planned spec (378fa03) and the Auto Run Result from the stage's report.

- 2026-12-03, lead spec gate: rulings D1-D4 added at the end of Design Notes.

## Review Triage Log

### 2026-12-03 — Review pass
- verdicts: 37 findings — high 0, medium 5, low 29, false 3, maybe-false 0
- findings:
  - `medium` `patch` blind: `mode_of` in `ci/tests/demo-dataset.test.sh` fails on GNU `stat` — `stat -f` is a filesystem report there, so the 755/644 checks would fail on the Linux tier-1 job; fixed by trying `stat -c %a` first
  - `low` `reject` blind: `pass install` clears the alert while an unremovable earlier volume stays — a removal fails only when a container mounts the volume or Docker errors, and the alert and log line name the volume when it happens; a retry loop is more than a correction
  - `low` `patch` blind: a never-created new volume is reported as a removal failure — `remove_volume` now treats a failed `docker volume rm` of a volume that `docker volume inspect` cannot find as removed; the test case `daily-stopfails-absent` pins it
  - `low` `reject` blind: an older Compose could leave `${COMPOSE_PROJECT_NAME}` empty — the interpolation was measured on Compose 5.7.1 and the host's version is recorded as pending Story 18.2 in the addendum's section 3
  - `low` `reject` blind: TERM during the one-off container removes the marker while the instance is down — the spec's trap removes the marker on every exit path and runs no docker command; the journal is finished by the next run (by design)
  - `low` `patch` blind: `.env.host-check.tmp` is left when the `.env` write fails; the rename gives the `.env` mode 600 — the leftover is removed on failure; `.env.*` is already ignored; mode 600 is the spec's rule for every file the check writes, so the mode part is rejected
  - `low` `reject` blind: `seed-volume.sh` exits 0 for an empty source folder — step 1 has already checked that all manifest files exist in the copy, so the source cannot be empty on a run that reaches the seed
  - `false` `reject` blind: spec frontmatter status and `## Auto Run Result

Status: done
Blocking condition: none

**Summary:** the daily install is in `demo/host-check.sh` at its seam after `decide`: due rule from the status answer's `serverTime`, host-copy and space checks, journal, marker and pending file, stop, a one-off seeding container on a new volume, the instance's own first install, readiness, the `.env` switch, removal of the earlier volume, and the fall-back. Journal recovery, the trap (DW-80), the skip count and `lock` alert (DW-90), the restore back-off (DW-91) and the pending post-check (DW-92) are in. `demo/dataset.py` fetches and checks the host copy, `demo/seed-volume.sh` seeds the new volume, and the overlay names the volume through `DEMO_VOLUME`.

**Files changed:** `demo/host-check.sh` (daily install, recovery, DW-80/90/91/92); `demo/dataset.py` (new, fetch and check of the host copy); `demo/seed-volume.sh` (new, container-side seed); `demo/compose.yml` (volume name); `demo/.env.example` (`DEMO_INSTALL_HOUR`, `DEMO_VOLUME`, `OCUDOCKET_DATASET`); `.gitignore` (`demo/dataset/`); `demo/tests/host-check.test.sh` (parts `daily` and `fallback`); `ci/tests/demo-host-check.test.sh` (tier-1 cases); `ci/tests/demo-dataset.test.sh` (new, outside `demo/`); `ci/tests/demo-files.test.sh` (static pins); the architecture addendum (new section, rows E-215 to E-220, section 3 line).

**Review:** 37 findings from the four layers (see the triage log): 0 high, 5 medium, 29 low, 3 false. Patches applied (8 findings, 6 root causes): `mode_of` portable to GNU `stat`; a never-created volume no longer reported as a removal failure; the `.env` temporary file removed on a failed write; a tier-1 test of `seed-volume.sh`; leading-zero hour cases; a stack assertion that Compose resolves the volume from the root `.env` after the switch. Deferred: none. Every rejected finding carries its reason in the log.

**Follow-up review recommended:** true (four medium entries were patched on a first pass). The unverified risk is that the new `docker volume inspect` fallback in `remove_volume` and the `seed-volume.sh` tier-1 cases ran only on macOS userland and a fake `docker`; the real-Docker `daily` and `fallback` parts passed, but neither reaches a removal of a missing volume.

**Verification:** tier 1 `demo-host-check.test.sh` 282 PASS, `demo-dataset.test.sh` 36 PASS, `demo-files.test.sh` 340 PASS; stack `daily` 27 PASS, `fallback` 18 PASS, `running` 25 PASS, `stopped` 16 PASS, `stack.test.sh` 30 PASS, `proxy.test.sh` 611 PASS; `ci/static-checks.sh` exit 0; the `ci/tests` sweeps a-m and n-z with no FAIL; no `demo181`, `demo184*` or `demo185*` container, volume or network left.

**Residual risks:** the live host (its time, two-volume footprint and Compose version) is not measured and is pending Story 18.2's deploy; the root `.env` is mode 600 after the first switch; the EXIT trap's kill of the one-off client has no test of its own.

## Design Notes

**Governing ADs:**
- AD-24: the daily install, the marker, the earlier volume kept, the fall-back, `demo/` only.
- AD-12: one install per volume, the saved copy at capture, `reset.sh` the only writer of the restore flag, a dataset from its manifest.
- AD-14: decisions from one status answer, no host clock; the reset number from the capture's time.
- AD-17: a release is a new volume; the volume's root belongs to the instance's user (E-75).
- AD-22 and AD-23: tiers, and stacks through `ci/stack.sh`.

No AC contradicts an AD's Rule. The seeding is read as within AD-24 and U-30 (see the veto candidates).

**Decided in-stage:**
- The volume switch is an interpolated name in the overlay plus one root `.env` line. That `.env` is the only file every Compose call (`install.sh`, `reset.sh`, the owner's) reads, and `install.sh` only appends to it. A copy between volumes or a second Compose project was rejected: a second IRIS at once, and a proxy that would have to move.
- The host copy is put into the new volume by a one-off run of the image (`--after`), after IRIS has initialized `/durable/iris` and before the install. Three alternatives were rejected. Seeding before the first start breaks IRIS's start (measured). A bind mount nested under `/durable/iris` creates that folder first. Copying into a running install races the fetch.
- Hour and day come from `serverTime` (UTC), so the host clock still decides nothing. Unset means off, which is the safe default until Epic 30 names the hour. A day gets one attempt, failed or not, so a broken install is not retried every minute.
- `DEMO_INSTALL_WAIT` default 900 s (test-only override). The `lock` alert at 30 skips is above the longest legitimate run (900 s, plus 300 s of fall-back wait, plus 150 s of heartbeat). Restore back-off is a fixed 10 runs. These are implementation details.
- The check never fetches. `demo/dataset.py fetch` is run once by the deploy (Story 18.2) and by the stack test, so a daily cron job does not depend on GitHub.
- One alert key `install` covers the host copy, the space, a fall-back and a volume left behind. The message names which.
- The local measurement does not change the proxy's default of 3 minutes. The live `installed` seconds set `DEMO_INSTALL_MINUTES` in the server's `demo/.env` (Story 18.2, parked).

**Dependencies:**
- DW-27 / U-34: not relied on. A refused daily install's leftovers (custom objects, the service account) stay on the new volume, which the fall-back removes, and the earlier volume is never installed on.
- Retro A-10: not relied on. The daily install is always a first install on an empty volume, and the fall-back is a captured start. Nothing repeats or reruns an install on a volume.

**Ledger inbox:** addressed. DW-80 is AC 7, matrix "Killed mid-install", and tier-1 cases per path. DW-90 is AC 8 and matrix "Hung run". DW-91 is AC 9. DW-92 is AC 10.

**Rule 2:**
- `demo/host-check.sh` is extended at its seam, not copied.
- `demo/dataset.py` reuses the instance's fetcher; `ci/dataset.py` is not reused (reason in the Code Map).
- The two stack parts extend `demo/tests/host-check.test.sh` and `overlay.sh`.
- `secs_of` already exists in the check (DW-98), and `DEMO_INSTALL_WAIT` uses it.

**Veto-window candidates (the spec proceeds on the working default):**
1. Security posture: a host tool now stops and recreates the instance's container, removes Docker volumes (journaled names only, never the mounted one), rewrites one line of the root `.env`, and runs a one-off container of the instance's image with a read-only host mount. The 18.1/18.4 session pin widens to `demo/seed-volume.sh`.
2. AD-24 reading: the demo writes the verified dataset files into a new volume's fetch folder before its install starts. No IRIS state is set, nothing is written after the capture, and the installer still loads and checks everything (U-30).

**Lead follow-up (Rule 20 candidate):** AD-24 could state that the daily install's hour is a UTC hour of the status answer's `serverTime`. The spine's Deferred row "The hour of the demo's daily install" stays deferred: Epic 30 names the value.

**Integration ACs, Consumed-by / Consumes:**
- Consumes: Epic 1's image, after-start first install, fetch reuse, status call, `reset.sh`, `ci/stack.sh`; Story 18.3's marker and long form; Story 18.4's host check, `overlay.sh` and stack test.
- Integration AC: the instance's own installer (the consumer) reads the seeded host copy on a stack with no route to GitHub. The observable effect is a completed install with a reset number greater than before, seen through the proxy (`demo/tests/host-check.test.sh daily`).
- Consumed-by: Story 18.2, which runs `demo/dataset.py fetch` at deploy and sets `DEMO_INSTALL_MINUTES` from the live `installed` line; Story 18.6 (the `install` and `lock` keys); Epic 30 (names `DEMO_INSTALL_HOUR`, and runs Story 18.7 against the new volume).

**Lead rulings at the spec gate (2026-12-03, unattended, policy 7fb552c):**
- D1 (veto, U-44): the host tool's container stop and recreate, its removal of only journaled volumes: a new volume it created that failed, or the earlier volume after a verified switch, which on the first daily install is the original install's volume (never the mounted one), the `DEMO_VOLUME` line rewrite and the one-off container with a read-only host mount are kept; the widened session pin stands.
- D2 (veto, U-44): writing the host's verified dataset copy into the new volume's fetch folder before its install starts is read as within AD-24 (nothing is set on a running instance; the install still checks each file; owner-approved demo point 2).
- D3 (veto, U-44): the AC "the measured time sets {n} ... recorded with the story" is measured locally here; the live timing on the demo server moved to Story 18.2's deploy as DW-100. This story records the local seconds and the rule that turns seconds into {n}.
- D4 (decide): DW-27 / U-34 and retro action A-10 are not dependencies (the daily install always runs a first install on an empty new volume, and a failed one is discarded with that volume).

## Verification

**Test files (QA, 2026-12-03; uncommitted):** no new test file. `ci/tests/demo-host-check.test.sh` (QA) extended: the fake `docker` records whether the pending file exists when the fall-back starts the earlier volume (`pending-at-fallback-up`), and four cases (eight checks) are added: `daily-recover-fallback-nopending`, `daily-recover-switched-nopending`, `daily-status-fails`, `daily-alert-clears`. Tier 1 `demo-host-check.test.sh` now 290 PASS (282 before); `demo-dataset.test.sh` 36 PASS and `demo-files.test.sh` 340 PASS unchanged. The live timing is Story 18.2's (ruling D3); the real-stack parts `daily` and `fallback` were not re-run (no gap needed them).

**Gaps found and closed (QA):**
- AC 10 (DW-92): the switch and the fall-back write `post-check.pending` themselves, but every case that reached them already had the file from step 2, so removing either write passed. The two `-nopending` recovery cases start from a journal with no pending file.
- AC 1: nothing pinned "the daily install runs only in a run whose status call answered" (`daily-status-fails`).
- AC 4 and the alert lifecycle: nothing pinned `install` being cleared by a later successful install (`daily-alert-clears`).

**Mutations (Rule 19, one per AC; each applied to the named file, observed red in the named test, restored with `cp` to a byte-identical file, `git status --short` unchanged):**
- mutation: AC 1: `-ge` becomes `-gt` in `install_due`'s hour comparison -> tier-1 "the hour equals serverTime's hour, nothing due: install, installed ..." and the `DEMO_INSTALL_HOUR=09` and `=08` cases red (53 FAIL).
- mutation: AC 1 (QA): after the status read fails, `s_reset` and `s_server` are set and `daily_install` runs -> tier-1 "the hour is reached and the status call does not answer ..." red.
- mutation: AC 2: the marker file no longer written -> tier-1 "the journal, the marker and the pending post-check exist when the instance is stopped ..." and "TERM during the install wait" red. (The proxy's long form on a real stack is read in `demo/tests/host-check.test.sh` `daily`; its red was not observed here.)
- mutation: AC 3: `remove_volume "$d_old"` placed before `write_env_volume` -> tier-1 "the earlier volume is removed once, after the .env names the new one ..." and "a second run that date" red.
- mutation: AC 4: the new volume's removal in `fall_back` replaced by `if false` -> tier-1 `fallback_checks` ("the earlier volume serves again ... the new volume is removed") red in six cases.
- mutation: AC 4 (QA): all three `pass install` calls replaced by `:` -> tier-1 "an install alert raised on an earlier date is cleared, once ..." red.
- mutation: AC 5: the post-check after the switch dropped (pending file still removed) -> tier-1 "the hour equals serverTime's hour ... install, installed ..." red (it asserts `post-check`). `demo/dataset.py check` ignoring the hash (`if digest != entry["sha256"]` becomes `if False`) -> `demo-dataset.test.sh` "check: a changed byte is one FAIL line ..." red.
- mutation: AC 6: "; pending Story 18.2's deploy" cut from the addendum's section 3 line -> `demo-files.test.sh` "section 3's daily-install line, or the row ids" red.
- mutation: AC 7: the marker removal in the EXIT trap replaced by `:` -> tier-1 "TERM during the install wait ..." and hygiene "the daily-install marker is still there" (`daily-term`) red.
- mutation: AC 8: the `lock` threshold 30 becomes 31 -> tier-1 "the 30th run in a row that finds the lock held raises lock, once" red.
- mutation: AC 9: the back-off count 10 becomes 9 -> tier-1 "a restore that fails ... the back-off count is 10", "the next 10 runs ..." and "the 11th run ..." red.
- mutation: AC 10 (QA): the `write_pending` in `finish_switch` removed -> tier-1 "a recovered switch with no pending file ..." red. The `write_pending` in `fall_back` removed -> tier-1 "a recovered fall-back with no pending file ..." red.
- mutation: AC 11: the "mounted volume is never removed" test in `remove_volume` removed -> tier-1 "the earlier volume is still mounted: it is not removed ..." red.

**Mutations of the code review (2026-12-03; each applied to a scratch copy of the named file, never to the worktree, and the suite run against that copy; tier 1 under GNU userland for `demo-host-check.test.sh`, macOS for `demo-dataset.test.sh`):**
- mutation: AC 4 (review): `fall_back`'s test that the instance mounts the earlier volume after its start made `if false` -> tier-1 "the fall-back's start fails and the instance still mounts the new volume ..." and "the next run falls back again before anything else ..." red.
- mutation: AC 4 (review): `daily_install`'s test that the root `.env` names the mounted volume made `if false` -> tier-1 "the root .env names another volume than the mounted one ..." red.
- mutation: AC 11 (review): `remove_volume`'s closing `docker volume ls` made `true` -> tier-1 "the earlier volume's removal and inspection fail and Docker does not answer a listing ..." red.
- mutation: AC 3 (review): the `.env`-write guard bypassed (`if ! { write_env_volume "$d_new"; true; }`) -> tier-1 "the root .env cannot be written: fell back at install, the earlier volume is never removed ..." red.
- mutation: AC 1 (review): `demo_env` back to the last line whose value matches (`grep -E "^$1=$2\$"`) -> tier-1 "DEMO_INSTALL_HOUR=10, then an empty DEMO_INSTALL_HOUR= line: the daily install is off" red.
- mutation: AC 5 (review): `module.validate(manifest)` removed from `demo/dataset.py check` -> `demo-dataset.test.sh` "check: a manifest path with a .. segment is refused by the path rule ..." red.
- mutation: AC 5 (review): `|| exit 1` dropped after `kill -TERM "$stop_pid"` in `demo/seed-volume.sh` -> `demo-dataset.test.sh` "seed-volume.sh when the stop cannot be sent ..." red.
- mutation: AC 5 (review): `modules()` moved back outside the `try` of `demo/dataset.py check` -> `demo-dataset.test.sh` "check with no python/ to import the fetcher from: one FAIL line ..." red.
- mutation: AC 5 (review; the seeding): the host copy's `-v .../upstream:/opt/demo/upstream:ro` dropped from the one-off run -> tier-1 "the one-off container runs the seed script as --after, with the host copy and the script mounted read-only ..." red.
- mutation: AC 7 (review): `have_marker=1` in `recover_install` made `:` -> tier-1 "TERM while a later run recovers a killed install: ... the killed run's marker is gone ..." and its hygiene red.
- mutation: AC 8 (review; the takeover clause): `&& is_host_check "$pid"` dropped from `take_lock` -> tier-1 "a lock held by a live process that is not a host check is taken over ..." red.
- mutation: AC 8 (review): `is_host_check`'s `|| return 0` made `|| return 1` -> tier-1 "a live lock whose process ps cannot read is kept, not taken over ..." red.
- mutation: AC 9 (review): the back-off removal after a daily install with nothing due made `:` -> tier-1 "an install that fails in a run with nothing due: the restore back-off count is removed" red.
- mutation: AC 11 (review; Always "unset DEMO_VOLUME"): `DEMO_VOLUME` dropped from the `unset` line -> tier-1 "DEMO_VOLUME in the check's environment: no call carries it ..." red.

**Code review verification (2026-12-03, after its patches):** tier 1 `demo-host-check.test.sh` 310 PASS (macOS bash 3.2 with a `TMPDIR` that ends in `/`, and under GNU userland as an unprivileged user in a throwaway network-less Debian container), `demo-dataset.test.sh` 39 PASS (both), `demo-files.test.sh` 340 PASS; `ci/static-checks.sh` exit 0. Stacks: `fallback` 19 PASS (`fallback_s=22`), `daily` 27 PASS on its re-run (`prepare_s=10`, `install_s=57`; its first run failed only the sampler race patched above), `stopped` 16 PASS. Real Docker 29.9.3 answers `docker volume rm` and `docker volume inspect` of a missing volume with exit 1 (the case `remove_volume` treats as removed once `docker volume ls` answers). No `demo18*` or `ocd-epic18-*` container, volume or network left.

### Planned verification commands (restored by the lead from the planned spec)


**Commands:**
- `(loop) bash ci/tests/demo-host-check.test.sh` -- expected: all PASS, exit 0
- `(loop) bash ci/tests/demo-dataset.test.sh` -- expected: all PASS, exit 0
- `(loop) bash ci/tests/demo-files.test.sh` -- expected: all PASS, exit 0
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/host-check.test.sh daily` (timeout 600000) -- expected: all PASS, one `HOSTCHECK` line, no `demo185d` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/host-check.test.sh fallback` (timeout 600000) -- expected: all PASS, one `HOSTCHECK` line, no `demo185f` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/host-check.test.sh running` (timeout 600000) -- expected: all PASS (the pending-file change), no `demo184r` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/host-check.test.sh stopped` (timeout 600000) -- expected: all PASS, no `demo184s` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/stack.test.sh` (timeout 600000) -- expected: the same PASS rows as before (the overlay's volume line), no `demo181` left
- `(once) TMPDIR="$SCRATCH" bash demo/tests/proxy.test.sh` (timeout 600000) -- expected: all PASS
- `(once) bash ci/static-checks.sh` -- expected: exit 0
- `(once) for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null || echo "FAIL $t"; done` (timeout 600000) -- expected: no FAIL line
- `(once) for t in ci/tests/[n-z]*.test.sh; do bash "$t" >/dev/null || echo "FAIL $t"; done` (timeout 600000) -- expected: no FAIL line

`$SCRATCH` is the session's scratchpad. Run the stack tests one per call. The `daily` and `fallback` parts need internet on the host for `demo/dataset.py fetch` and for `ci/stack.sh`'s own install.

**Shared surfaces:**
- `ci/tests/demo-files.test.sh`: the `.env.example` names (ten), the session pin, the parse list, the keys and words, the addendum rows.
- `.gitignore`.
- `demo/compose.yml`'s volume name, which every overlay stack uses (`stack.test.sh`, `host-check.test.sh`).
- 18.4's post-check condition, now the pending file.
- The addendum's section 2 rows and section 3 list (`ci/tests/addendum.test.sh`).
- The `ci/tests/*.test.sh` glob (one more file).
- The cap of `ci/stack.sh` (stacks run one at a time).

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Throwaway environments:**
- The `ci/stack.sh` stacks `demo185d`, `demo185f`, `demo184r`, `demo184s` and `demo181`, and the projects `ocd-epic18-proxy-*`, each started and removed by its own test. The volumes the check creates carry the stack's project label and are removed with it.
- Nothing runs on slot B or any `c50-slot-*`, and nothing remote is contacted, apart from GitHub for the dataset fetch.

**Planned mutations (Rule 19, one per AC; the implement stage observes each and records it):**
- AC 1: the day test dropped -> tier-1 "second run that day" red.
- AC 2: the marker written after the stop instead of before it -> stack `daily` "long form while it runs" red, or tier-1 order case red.
- AC 3: `docker volume rm <old>` moved before the `.env` write -> tier-1 order case red.
- AC 4: the fall-back's `up -d` dropped -> tier-1 "install fails" red.
- AC 5: the seed mount dropped from the one-off run -> stack `daily` red (the install cannot fetch). `check` returning 0 on a changed byte -> `demo-dataset.test.sh` red.
- AC 6: the `installed` line's seconds dropped -> tier-1 log-shape case red.
- AC 7: the marker removal dropped from the trap -> tier-1 TERM case red.
- AC 8: the skip count not written -> tier-1 "30th skip" red.
- AC 9: the back-off file not read -> tier-1 back-off red.
- AC 10: the pending file not read -> tier-1 late-status case red.
- AC 11: the root `.env` written with a dropped line -> tier-1 ".env other lines unchanged" red.

## Auto Run Result

Status: done
Blocking condition: none
