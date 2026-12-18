---
title: 'Story 18.2: Get the owner''s approval of the server''s price, then bring the demo up behind its gate'
type: 'feature'
created: '2026-12-03'
status: 'done'
baseline_revision: 'a83daf6944142d6d0c29e333b6765e1a71e47c27'
baseline_commit: 'a83daf6944142d6d0c29e333b6765e1a71e47c27'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-18-context.md'
warnings: [oversized]
deferred:
  - summary: >-
      A first deploy with no old project (DEMO_DEPLOY_OLD empty) is not exercised by any test.
    evidence: |-
      Every tier-1 case and the stack test set DEMO_DEPLOY_OLD, so the branches that skip home, the certificate copy and the old project's stop are never run. The release deploy of Epic 30 has no old project.
    location: >-
      demo/deploy.sh, demo/deploy-host.sh (step_install)
    severity: low
---

<intent-contract>

## Intent

**Problem:** Everything in `demo/` (Stories 18.1, 18.3, 18.4, 18.5) has been built and tested only on local stacks. The real server, already resized at the owner's approved price, still runs only the separate Coming soon project. Nothing in the repository can bring the demo up there in a repeatable way, and nothing has been measured on the server.

**Approach:** Add the deploy tooling to `demo/`, built and tested locally with fakes and on a throwaway local "host". `demo/deploy.sh` runs on a workstation: it checks the host read-only, assembles the release tree with `ci/release-tree.sh`, gives it a distinct label, copies it over `rsync`/`ssh`, and drives `demo/deploy-host.sh` on the host. The host script generates the secrets on the host, moves the Coming soon page into `demo/home/`, hands the certificates over, seeds the first volume from the host copy of the dataset, replaces the old Compose project, runs the unchanged `./install.sh`, runs the host check's post-check and installs the cron line. The workstation then runs `demo/check-exposure.sh` from outside. The lead runs the live deploy and every live measurement at smoke, with the commands this spec lists.

## Boundaries & Constraints

**Always:**
- Footprint: `demo/`, new `ci/tests/demo-*.test.sh` files, and the addendum. Read `src/`, `install.sh`, `reset.sh`, `docker-compose.yml` and `Dockerfile`; never edit them. The host runs the same `./install.sh` as a local install, unchanged (AD-12, AD-17).
- The gate stays on. The deploy writes `DEMO_GATE=on` only when `demo/.env` has no `DEMO_GATE=` line, and never changes an existing value (opening the gate is the owner's act). The Coming soon page stays at `/` through `demo/home/` (18.1 ruling R4).
- No `sudo`, ever. Both scripts refuse to run as root, on the workstation and on the host (`id -u` = 0: one line, exit 1, nothing done). Every file the host script writes is owned by the deploy user, and its mode is set explicitly: `demo/.env`, the root `.env` and the deploy log are 600.
- Secrets are generated on the host only, are letters and digits only (`DEMO_GATE_PASSWORD` 24 characters, `DEMO_GATE_COOKIE` 40 characters, `OCUDOCKET_PASSWORD` 24 characters), are generated once, are kept on every re-run, and are never printed, logged or passed on a command line. A value the workstation needs (the gate password for the exposure check, the gate cookie for `watch`) is read over `ssh` into a variable and handed to the child process through the environment or stdin, as `demo/check-exposure.sh` already does.
- Configuration comes from a local file named with `--config <file>`. It holds `NAME=value` lines and is parsed line by line, never sourced. The file stays outside the repository. Nothing committed holds a host address, a user name on the host, a key path, a provider id or a secret. `demo/deploy.conf.example` lists the names only.
- Old project: stopped with `docker compose --project-directory <old> stop` before the new stack is started, and never removed. Its containers, its volumes and its folder are kept as the rollback. The new stack's ports are never bound while the old project's containers run.
- Every remote call uses `ssh -o BatchMode=yes` (it never waits for a prompt). A wait on the host is a wait on a PID or a file, never `pgrep -f` (lesson 6). Both scripts run in bash 3.2 and log one timestamped line per action to `demo/log/deploy.log` on the host, with no secret in it.
- Rule 22 also binds the committed scripts: a removal names an exact path that the script created and has checked is not empty.

**Never:**
- Never `ssh`, `rsync` or connect to any remote server from this stage or its subagents. Every test runs with fakes, or with a fake `ssh` that runs the command on this machine. No DNS or provider API, and no certificate from a public CA (local tests use Caddy's internal CA on `localhost`).
- Never edit the files listed under Always as read-only. Never change `demo/caddy/Caddyfile`, `demo/gateway/Caddyfile` or `demo/compose.yml` behavior. Never a new image (only `caddy:2.11.9` and the stack's own build).
- No code update onto an existing instance. When the host already runs the demo and the package's source digest differs from the deployed one, the deploy refuses and changes nothing (see Design Notes).
- The deploy never reboots the server, never runs `docker stop` or `docker kill` on the demo's instance, and never removes a volume it did not create in the same run.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| First deploy | No container of the project. The old project runs. The names resolve to the host. | Steps run in order: preflight, sync, configure, home, dataset, validate, build, seed, certs, stop old, `./install.sh`, post-check, cron, label. Then the exposure check from outside. Exit 0. | — |
| Name not resolving | `DEMO_SITE` or an alias does not resolve to an address of `DEMO_DEPLOY_HOST` | One line naming the name. Exit 1. No `ssh` call is made. | Nothing changed |
| Old Engine or Compose | Engine below 26, or Compose below 5 | One line with the version. Exit 1, after the read-only preflight only. | Nothing changed (DW-77) |
| Install fails | `./install.sh` exits non-zero after the old project was stopped | The iris log is saved (600). The new project is taken down, and the durable volume this run created is removed. The old project is started again and serves `/`. Exit 1. | Rollback, logged |
| Re-run, same package | The demo runs, and the package digest equals the label's | Sync, configure (secrets and `DEMO_GATE` kept), validate, `docker compose up -d caddy gateway`, then a restart of both, the label, the exposure check. No install, and iris is not touched. | — |
| Re-run, package changed | The demo runs, and the digests differ | One line saying that a code update needs a new volume, which this deploy does not do. Exit 1. | Nothing changed |
| Unclear host state | No iris container, but a `<project>_durable*` volume exists that this run did not create | One line. Exit 1. | Nothing changed |
| `minutes` | Latest `installed … seconds=N` line in `demo/log/host-check.log` | `DEMO_INSTALL_MINUTES` = ceil(N/60), at least 2 and at most 99. Written into `demo/.env`, then `docker compose up -d caddy`. | No such line: exit 1, nothing changed |

</intent-contract>

## Code Map

- `ci/release-tree.sh` -- assembles the tree (`<out> [--ref R]`). The deploy calls it, or takes `--from DIR`, the way `ci/stack.sh` does (L95, L265-272: the working tree through a temporary `GIT_INDEX_FILE`, then `write-tree`). It runs `npm` on the workstation, so the host needs no Node.
- `install.sh` (read-only) -- refuses a tree with no `web/dist/index.html`. Starts every service with `docker compose up -d`, which builds `iris` only when the image is missing. Pins `OCUDOCKET_WEB_PORT`. Unsets `COMPOSE_FILE` and `COMPOSE_PROJECT_NAME`, so the root `.env` and the folder name decide them. The project name is the deploy folder's basename, lowercased.
- `docker-compose.yml` / `Dockerfile` (read-only) -- `iris` is built from the tree (`build: .`) with `restart: unless-stopped`. The package is in the image, so a running instance's code changes only through a new volume (AD-17: "On the demo, a release is a new volume"; lesson 5).
- `demo/compose.yml` -- the overlay. Volumes `caddy-data`, `caddy-config` and `durable` (`${DEMO_VOLUME:-${COMPOSE_PROJECT_NAME}_durable}`). `caddy` and `gateway` load `demo/.env` (`required: true`).
- `demo/.env.example` -- the names of `demo/.env`, and the root `.env` lines the demo needs (L45-53). Add `OCUDOCKET_PASSWORD` to that list, described as generated on the host.
- `demo/host-check.sh` -- reuse, don't copy:
  - L700-760: the one-off seed run, `DEMO_VOLUME=<v> docker compose run --rm --no-deps -T --name <v>_seed -e DEMO_DATASET_ID=<id> -v …/upstream:ro -v …/seed-volume.sh:ro iris --after /opt/demo/seed-volume.sh`. The first deploy runs the same command once, on `<project>_durable`.
  - `post-check.pending` plus one run of `bash demo/host-check.sh` gives the post-check that the brief requires after every deploy (point 4).
  - `root_env` / `write_env_volume` (L546-581) are the patterns for reading and replacing one line of a `.env` file.
- `demo/host-check.cron` -- the line, with `$HOME/OcuDocket`. The deploy installs it with that path replaced by the deploy folder, and only when no line already runs `demo/host-check.sh` in that folder.
- `demo/dataset.py` -- `python3 -I demo/dataset.py fetch|check [<id>]`, run on the host before the seed.
- `demo/check-exposure.sh` -- `DEMO_GATE_PASSWORD=… demo/check-exposure.sh [--insecure] <base-url>`. Its curl-config-on-stdin pattern (L40) is the pattern for `watch`.
- `demo/tests/overlay.sh`, `demo/tests/stack.test.sh` (L43, L167-178: the Playwright `gate.spec.mjs` run with `OCD_DEMO_PROXY_URL` and `DEMO_GATE_PASSWORD`), `demo/tests/host-check.test.sh` (its `daily` part: the dataset test cache, part layout and `HOSTCHECK` line) -- the patterns for the new stack test.
- `ci/tests/demo-files.test.sh` -- static pins. It now forbids any file outside `demo/tests/` except `demo/host-check.sh` from starting a one-off container or opening a session: allow `demo/deploy-host.sh` for the seed and certificate containers only. Section 3's lines (L405, L437) stay as they are until the lead's live row.
- `ci/tests/demo-host-check.test.sh` -- the fake-`docker` harness (PATH fakes, a call log, `TMPDIR`). Extend that pattern for the new tier-1 test.
- Live-host reference (read-only, outside the repository; never copy values from it): `contest-50/demo-host/RUNBOOK.md` and `deploy/`. The old project is `compose.yml` (project name set in the file, `caddy:2.11.9`, ports 80/443/443udp, the volumes `caddy-data` and `caddy-config`) and `site/` (the page and its images).

## Tasks & Acceptance

**Execution:**
- `demo/deploy.conf.example` -- new. Names only, one comment line each:
  - `DEMO_DEPLOY_HOST`: user@address.
  - `DEMO_DEPLOY_SSH_KEY`: optional.
  - `DEMO_DEPLOY_DIR`: the folder under the remote home. Default `OcuDocket`.
  - `DEMO_DEPLOY_OLD`: the absolute folder of the Compose project being replaced. Optional.
  - `DEMO_DEPLOY_BASE`: default `https://<DEMO_SITE>/`.
  - `DEMO_DEPLOY_INSECURE`: `1` only for a local CA.
  - The non-secret `demo/.env` values that the config owns: `DEMO_SITE`, `DEMO_ALIASES`, `DEMO_WEATHER_UPSTREAM`, `DEMO_WEATHER_PATH`, `DEMO_INSTALL_HOUR`, `DEMO_MIN_FREE_MB`.
  - The root `.env` values: `DEMO_BIND`, `DEMO_HTTP_PORT`, `DEMO_HTTPS_PORT` (defaults 0.0.0.0, 80, 443), `OCUDOCKET_DATASET` (default `supplied`), and an optional `OCUDOCKET_WEATHER_SOURCE`.
  - An unknown name, or a `DEMO_GATE*` or `OCUDOCKET_PASSWORD` line, is refused, so the config can never open the gate or carry a secret.
- `demo/deploy.sh` -- new. `bash demo/deploy.sh --config <file> [--ref R | --from DIR] check|up|minutes|watch [seconds]`.
  - `check` is read-only over `ssh`. It prints Engine and Compose versions, `id -nG`, `umask`, `df -Pk` of the remote home, whether a crontab line for the host check exists, `systemctl is-enabled docker`, the restart policy of every running container, and the old project's state. Use it for DW-77 and DW-100.
  - `up` does what the matrix and the ACs say: the resolution check first, then the preflight, the remote steps and the outside checks. Non-secret config lines reach the host on stdin.
  - `minutes` runs the host's `minutes` step.
  - `watch` polls `/ocudocket/` and `/ocudocket/api/v1/status` through the proxy once a second, with the gate cookie, for at most the given seconds (default 300). It prints `<s> <page code>/<proxy header|-> <status code>/<proxy header|->` and then `working after <s> s`. Working means the page answers 200 with no `X-OcuDocket-Proxy` header, and the status call answers 200 or 401 with no such header. Without that it ends `not working after <s> s`, exit 1.
  - The tree is copied with `rsync -a --delete` over `ssh`, excluding the host-owned paths `/.env`, `/.env.*`, `/demo/.env`, `/demo/home/`, `/demo/state/`, `/demo/log/` and `/demo/dataset/` (an excluded path is never deleted).
  - The script holds no host logic. Test-only overrides: the exposure-check command, and a resolver. Document both in the header, like `OCUDOCKET_INSTALL_POLL`.
- `demo/deploy-host.sh` -- new. Run on the host from the deploy folder, as `bash demo/deploy-host.sh <step>`. The steps:
  - `state` prints `first|running|unclear` and the deployed label.
  - `configure` writes the config-owned lines into `demo/.env` and the root `.env`, replacing the last line of the same name or appending it, and keeps every other line (`DEMO_VOLUME`, `OCUDOCKET_WEB_PORT`, the owner's `DEMO_GATE`). It generates any missing secret, sets `DEMO_GATE=on` when absent, adds `COMPOSE_FILE=docker-compose.yml:demo/compose.yml` and `OCUDOCKET_DEMO=1`, and sets modes to 600.
  - `home <old>` copies the top-level regular files of `<old>/site/` into `demo/home/`, only when `demo/home/index.html` is absent.
  - `dataset` runs `fetch`, then `check`.
  - `validate` runs `caddy validate` for both Caddyfiles in `caddy:2.11.9` with `demo/.env`.
  - `install <old>` builds iris, seeds a fresh `<project>_durable`, runs `docker compose create`, copies the old project's `/data` volume (found from its caddy container's mount) into the new `caddy-data` when the new one is empty, stops the old project, runs `./install.sh`, and rolls back on failure.
  - `update` runs `docker compose up -d caddy gateway`, then `docker compose restart caddy gateway`.
  - `postcheck` writes `demo/state/post-check.pending`, runs `bash demo/host-check.sh` once, and exits 1 when `alerts.active` holds `task`, `items`, `heartbeat`, `start` or `instance`.
  - `cron` and `minutes` work as described above.
  - `label <label> <digest>` writes `demo/state/deploy.label`.
  - Extend, don't copy: the `.env` line writer is `write_env_volume` generalized to any name. It is copied because `host-check.sh` stays one self-contained file run by cron (the pattern of DW-98).
- `demo/.env.example` -- add the `OCUDOCKET_PASSWORD` root line (generated on the host by the deploy, never printed). Add one line pointing at `demo/deploy.conf.example`.
- `ci/tests/demo-deploy.test.sh` -- new, tier 1. Fake `ssh`, `rsync`, `docker`, `crontab`, `curl` and `id` on PATH, each writing a call log. A fake host folder under `TMPDIR`. It covers every matrix row and AC 2-7 and 9-13 below, including the order of steps from the call log, and a scan of all output and logs for each generated secret.
- `demo/tests/deploy.test.sh` -- new, stack test, parts `up` and `rollback`.
  - A fake `ssh` runs the command locally with `HOME=<scratch home>`. Real `rsync` runs over it.
  - The deploy folder is `ocd-epic18-deploy-<random>`. An "old" project `ocd-epic18-old-<random>` is a `caddy:2.11.9` container that serves `site/index.html` and one image on the same free test ports, with a marker file put into its `/data` volume.
  - The config uses `DEMO_SITE=localhost`, `DEMO_BIND=127.0.0.1`, `DEMO_DEPLOY_INSECURE=1`, the stub weather source, and the dataset test cache that `host-check.test.sh daily` uses.
  - `up`: AC 4-11 on a real install. It ends with a second `up` (the update path).
  - `rollback`: a root `.env` pre-seeded with an invalid `OCUDOCKET_AS_OF` (the deploy keeps unknown lines), so `./install.sh` fails.
  - Each part tears down only its own two projects, their volumes, networks and built image, and prints one `DEPLOY` summary line with the seconds of each step. Each part must finish inside one 10-minute call: assemble the tree once per part with `--from`.
- `ci/tests/demo-files.test.sh` -- pin the following:
  - `deploy.conf.example` has names only.
  - Neither deploy script holds `sudo`, `pgrep`, an IPv4 literal other than `127.0.0.1` and `0.0.0.0`, `docker stop`, `docker kill` or `reboot`. `ssh` is always given `BatchMode=yes`.
  - `demo/deploy-host.sh` is the second file allowed to start one-off containers.
  - The addendum rows E-221 and E-222, and the new section 3 line.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- E-221: the local deploy's facts as measured by the stack test (step seconds, the rollback, the certificate handover, the re-run). E-222: the approval and the server's read-only facts that the lead already measured, as listed under Design Notes. Add a section 3 line: "The demo's deploy on the server (the live run, its timings, Sam's screen through the gate, the crash return, the reboot, the weather gateway): measured locally (E-221); host facts read-only (E-222); the live run pending the lead's smoke." The lead renumbers at merge if Epic 2 took these ids.

**Acceptance Criteria:**
- AC 1: Given the owner's written approval (U-28, corrected by U-29: s-4vcpu-8gb, nyc3, 48 USD a month, by resizing the existing server) and the resize done on 2026-12-03 05:19Z (U-40), when the story starts, then no new proposal is made, nothing is bought, and the approval and the resize are recorded in this spec's Design Notes and in addendum E-222, and `demo-files.test.sh` pins the row.
- AC 2: Given DNS for `demo`, `@` and `www` already points at the server, when `deploy.sh up` starts, then it prompts no one, and it makes no `ssh` call unless `DEMO_SITE` and every name in `DEMO_ALIASES` resolve to an address of `DEMO_DEPLOY_HOST`. So Caddy is started for a name only once that name resolves (lesson 4).
- AC 3 (DW-77): Given the host, when `check` or `up` runs, then the Engine and Compose versions are printed, and `up` refuses an Engine below 26.0 or a Compose below 5 before any change. Addendum E-222 records Engine 29.10.1 and states that no name-resolution check is added.
- AC 4: Given a first deploy, when `up` runs, then the old project's containers are stopped before the new `caddy` starts. When it ends, only the new project's `caddy` binds the ports, the old containers are `exited` and their volumes and folder still exist, and `iris` publishes no port and sits only on the internal network.
- AC 5: Given the host, when `configure` runs twice, then `demo/.env` and the root `.env` are mode 600 and owned by the running user, the three secrets have the stated shapes and are unchanged by the second run, an existing `DEMO_GATE=off` is left as it is, and no generated secret appears in any output, the deploy log, the host-check log or the call log.
- AC 6: Given the old project's `site/`, when the first deploy ends, then `GET /` through the new proxy serves that page, with `Cache-Control: no-cache` and no gate. Its images are served beside it, and `<old>/site/` is unchanged.
- AC 7: Given the old project's `/data` volume holds certificates, when the first deploy runs, then the new `caddy-data` volume holds a byte-identical copy before the new `caddy` starts. A non-empty new volume is never overwritten.
- AC 8: Given a fresh project, when the deploy installs, then the volume is seeded from the host's checked copy of the dataset, and `./install.sh` runs unchanged and exits 0. The instance is healthy with the demo setting on, and its fetched folder holds the 17 files with no route to GitHub. `/ocudocket/` is gated, and "Enter the demo" opens Sam's screen through the proxy (`gate.spec.mjs` against the deployed base).
- AC 9: Given `./install.sh` fails after the old project was stopped, when the deploy handles it, then it saves the iris log (600), takes the new project down, removes only the durable volume this run created, starts the old project, which serves `/` again, logs `rollback`, and exits 1.
- AC 10 (integration): Given the deployed tree, when the deploy finishes, then the host check (consumer, Story 18.4) has run once and logged `post-check` with no alert raised. The crontab holds exactly one host-check line for the deploy folder, other crontab lines are kept, and a second deploy adds none. `demo/check-exposure.sh` (consumer, Story 18.1) passes from outside against `DEMO_DEPLOY_BASE`.
- AC 11: Given the demo runs, when `up` runs again with the same package digest, then no install runs, `iris`'s container ID and volume are unchanged, `caddy` and `gateway` are restarted, and secrets and host-owned files (`demo/home/*`, `demo/state/*`, `demo/log/*`, `demo/dataset/`, `DEMO_VOLUME`) are unchanged. With a different digest, it exits 1 and changes nothing.
- AC 12 (lesson 5): Given a ref, when `up` deploys, then the label is `v<module.xml Version>` only when the ref is exactly the tag `v<Version>`, and `<Version>-pre.<12-char commit>` otherwise (`.local` for `--from`). The label is printed, written to `demo/state/deploy.label` with the UTC time and the package digest (SHA-256 over the tree's `Dockerfile`, `module.xml`, `docker/`, `src/`, `data/`, `expected/`, `release/`, `python/` and `web/` without `web/dist`), and logged.
- AC 13 (DW-100): Given `host-check.log` lines, when `minutes` runs, then 58 s gives 2, 121 s gives 3, and 6000 s gives 99. Only the latest `installed` line with `seconds=` counts, and with none the step exits 1 and changes nothing. `watch` prints the per-second states and `working after N s` against fake `curl` answers.
- AC 14 (lead-verified at smoke, live): Given the live host and the lead's config outside the repository, when the lead runs the smoke commands listed under Design Notes, then the live `up` exits 0 with the gate on, Coming soon at `/`, a valid certificate (no `--insecure`) and the exposure check passing. Sam's screen opens through the gate as "Demo visitor" with the guide on. The crash return time is measured with `watch`. The reboot evidence is read, and the reboot itself is filed as a human action. The DW-100 live values are recorded. All of this goes in addendum E-223 and the mirror in the Contest Planner's folder.

### Review Findings

Code review 2026-12-03 (first review; full tier, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 60 raw findings, 24 entries after grouping (0 high, 7 medium, 17 low), all patched; 0 deferred, 0 decision-needed; 21 rejected (appendix). Every patch is in-story, spec-clear, and in the story's footprint (`demo/`, `ci/tests/demo-*.test.sh`).

- [x] [Review][Patch] A dropped ssh session ends `./install.sh` and its rollback by SIGPIPE [demo/deploy-host.sh:462] — blind+edge+vgap; medium; fix-risk low (one trap line; the stack test ran `./install.sh` under it). A session without a terminal gets no HUP, INT or TERM. Its next write fails. Reproduced in a scratch copy: the installer died with 141, the rollback logged one line and died, the old project stayed stopped, and nothing was removed. Now `trap '' PIPE` in `step_install`. New pins: two closed-output cases (failing and passing install).
- [x] [Review][Patch] A running host with no recorded label is refused as "this package differs", with no way forward [demo/deploy.sh:415] — blind+edge; medium; fix-risk low (message only). This happens when an install ends after the workstation's session is gone. It now gets its own one-line refusal that gives the `bash demo/deploy-host.sh label <label> <digest>` command, and a pin.
- [x] [Review][Patch] AC 11's `demo/home` check compared the folder with itself, and `before_home`, `before_dataset` and `before_hc` were never read [ci/tests/demo-deploy.test.sh:508] — vgap; medium (an unfalsifiable assertion); fix-risk low. It now compares with the values taken before the re-run.
- [x] [Review][Patch] The package digest was pinned only for `src/` and `web/` [ci/tests/demo-deploy.test.sh:842] — vgap; medium (this is G3's guard against silently keeping old code); fix-risk low. Added one case per path (Dockerfile, module.xml, docker/, data/, expected/, release/, python/).
- [x] [Review][Patch] No test ran the system resolver, AC 2's production path [ci/tests/demo-deploy.test.sh:553] — vgap; medium (Rule 19: no executed test host); fix-risk low. Two cases now run with the override empty, using localhost and 127.0.0.x, so no network is needed; `deploy()` takes an empty `test_resolver` instead of keeping a copied helper.
- [x] [Review][Patch] The re-run section depended on section 1's host [ci/tests/demo-deploy.test.sh:479] — vgap; medium (Rule 19 hermeticity); fix-risk low. It now starts from its own first deploy.
- [x] [Review][Patch] `rsync --delete` on a first deploy would remove files in a deploy folder that already existed: a clone, as `demo/host-check.cron`'s own comment suggests, or an old project kept inside it [demo/deploy-host.sh:273] — edge+blind; medium; fix-risk low. The preflight now refuses a first deploy when the folder holds anything other than the host-owned paths and no deploy wrote it (no `demo/deploy-host.sh`, no `demo/log/deploy.log`). Pins: refused with `.git`; goes on with only a root `.env`, `demo/dataset` and `demo/home`; a first deploy after a rollback goes on.
- [x] [Review][Patch] Two of `watch`'s working rules (page 200; no proxy header on the status call) were untested [ci/tests/demo-deploy.test.sh:908] — vgap; low; fix-risk low. One case added.
- [x] [Review][Patch] The rollback after a failed volume removal was untested [ci/tests/demo-deploy.test.sh:652] — vgap; low; fix-risk low. A case using `volume-rm-fails` added.
- [x] [Review][Patch] The label's equality and tag-exists guards were never tested apart [ci/tests/demo-deploy.test.sh:807] — vgap; low; fix-risk low. Added a `v9.9.9` tag on a 1.2.3 commit, and a branch named `v1.2.3`.
- [x] [Review][Patch] The stack test's `left_c2` ANDed two project labels, so it could never fail [demo/tests/deploy.test.sh:381] — blind; low; fix-risk low. It now sums two counts.
- [x] [Review][Patch] `--ref` was documented as a tree-ish, but the label needs a commit [demo/deploy.sh:5] — blind; low; fix-risk low (docs).
- [x] [Review][Patch] `rm` of `crontab.err` had no non-empty check, and the file was left behind on the unreadable-crontab path [demo/deploy-host.sh:576] — blind+aa; low; fix-risk low. The crontab's error line is now logged and the file removed on both paths; pinned.
- [x] [Review][Patch] A deploy host whose own address does not resolve was reported as a DNS fault of the site name [demo/deploy.sh:317] — blind; low; fix-risk low. It now gets its own line (no address printed); pinned.
- [x] [Review][Patch] A preflight refusal printed two lines; the matrix says one [demo/deploy.sh:335] — aa; low; fix-risk low. Pinned by counting lines.
- [x] [Review][Patch] `demo/deploy.conf.example` grouped several names under one comment; the spec says one comment line each [demo/deploy.conf.example] — aa; low; fix-risk low.
- [x] [Review][Patch] `post-check.pending` was mode 600 only through the umask [demo/deploy-host.sh:536] — aa; low; fix-risk low. Now an explicit `chmod 600`.
- [x] [Review][Patch] `docker compose create` was not logged [demo/deploy-host.sh:484] — aa; low; fix-risk low. Added the action `create`; the header and the pins in `demo-files.test.sh` and the tier-1 action list are updated.
- [x] [Review][Patch] The rollback ignored a failed `docker compose down` [demo/deploy-host.sh:438] — edge+vgap; low; fix-risk low. Now logged.
- [x] [Review][Patch] The rollback started an old project that this run never stopped [demo/deploy-host.sh step_install] — edge; low; fix-risk low. `old_dir` is now set at the stop; pinned with an old project that was already stopped and a seed that fails.
- [x] [Review][Patch] A deploy folder name with a leading `_` or `-` gave a project name that Compose trims [demo/deploy-host.sh:93] — edge; low; fix-risk low. A single `compose_name()` now serves both the project and the same-name check; pinned.
- [x] [Review][Patch] A symbolic link in the old `site/` would be copied and served at `/` [demo/deploy-host.sh step_home] — edge; low; fix-risk low. Links are skipped; pinned.
- [x] [Review][Patch] `validate` logged and printed the last line of caddy's output, which can quote a `demo/.env` value (the gate expressions) [demo/deploy-host.sh:399] — edge; low; fix-risk low. The output now goes only to `demo/log/validate.log` (600); pinned.
- [x] [Review][Patch] `DEMO_DEPLOY_DIR` accepted a part starting with `.` (such as `.ssh`), and `DEMO_DEPLOY_OLD` accepted a trailing `/` or `/.`, which empties the same-name check [demo/deploy.sh:172,176] — edge; low; fix-risk low. Both are refused before any call; pinned.

DW-118 (a first deploy with no old project) is closed by QA's eight cases. They pass, and re-applying QA's home-guard mutation in this review turned all seven DW-118 checks red. This is evidence for the lead's adjudication; the frontmatter `deferred:` entry is build-auto state and was left as it is.

**Rejected:**
- blind+edge+aa: the same-name guard reads the folder name, not a `name:` in the old compose file. Low and theoretical: read-only checks of the Contest Planner's copy show the live old project's Compose name differs from the deploy folder's, and the Epic 30 release deploy has no old project. It becomes real if an old project's file sets `name:` to the deploy folder's lowercased name.
- blind: `--from` accepts a checkout (`.git`, `node_modules`, the gitignored reference folders). Low and unlikely: the live run assembles the tree with no `--from`, and the fix would add a guard. It becomes real if an operator runs `--from` on a checkout.
- blind+edge+aa+vgap: the spec's `deferred:` entry, "Deferred: 1" and "117 PASS" are stale after QA. The fix would edit the spec under review; DW-118 is noted above.
- blind+aa: E-222 publishes the size and region slugs and the host's read-only facts. Spec-bound: AC 1 and the Tasks require these facts in E-222. None is an account, server or key identifier. Flagged to the lead.
- aa: the static pins allow two validation containers, though the Code Map names only the seed and the certificates. Spec-internal: the spec's own `validate` step needs them.
- aa: the tier-1 test's `trap 'rm -rf "$tmp"' EXIT` has no non-empty check. Rule 22 lets committed ci scripts clean their own folders; the path is the checked result of `mktemp`, as in the sibling ci tests.
- aa: the stack test passes its throwaway gate password on command lines. Theoretical: the secret is generated for a local throwaway stack. It becomes real if the stack test runs against a shared or live host.
- aa: AC 11's text vs the matrix (label rewrite, `deploy.log` appends, `watch`'s third ending, no post-check on a re-run). Spec-bound: the I/O matrix governs.
- edge: an old project with restart policy `always` comes back at boot. Theoretical: the live old project is `unless-stopped` (read-only), and `check` prints every policy.
- edge: a re-run syncs and configures before it validates. Spec-bound: the matrix orders sync, configure, validate, and a failed validate leaves the running containers as they were.
- edge: a failed exposure check leaves the proxy serving. Spec-bound: AC 10 makes the deploy exit 1, stopping caddy would take `/` down, and the lead reads the result live.
- edge: a failing `docker ps` or `docker volume ls` reads as `first`. Low and unlikely right after `docker version` answered; the fix would add branches.
- edge: a name with several addresses passes when one of them is the host's. Spec-bound ("an address of the host"); requiring all of them would refuse a correct dual-stack host named by its IPv4 address.
- edge: concurrency with the cron host check during configure, install or update. Theoretical: it needs a second deploy during the daily install's switch, and the fix would add locking.
- edge: a partial copy of the old site. Low and unlikely (a full disk), and the fix is a restructure.
- edge: an empty `demo/host-check.cron` gives a blank crontab line. False: the committed file holds the line and `demo-files.test.sh` pins it.
- vgap: AC 5's "owned by the running user" cannot fail in tier 1. Theoretical: no path changes ownership, and sudo and root are pinned out.
- vgap: AC 4's check that the old volume exists reads the fake's folder. False as a gap: the call-log check (no `volume-removed`) pins it.
- vgap: `watch` cases assert exact seconds. Low and unlikely: the fake `sleep` returns at once. Reopen if a `watch` case fails on CI with the script unchanged.
- vgap: the stack test relies on the dataset test cache and the real `DOCKER_CONFIG`. By design: it follows the same pattern as `host-check.test.sh daily`.
- vgap: some clauses have no mutation line (the Compose floor, the leak scan, stack-only clauses). Rule 19 asks for one per AC; AC 1 to 13 each have one, and every test this review added has its own line.

## Spec Change Log

- 2026-12-03, lead spec gate: rulings G1-G4 added at the end of Design Notes.

## Review Triage Log

### 2026-12-03 — Review pass
- verdicts: 42 findings — high 0, medium 17, low 22, false 3, maybe-false 0 (the intent-alignment layer is descriptive and filed no finding)
- findings:
  - `[medium]` `[patch]` Blind: no handling of a dropped ssh session during the install (the old project stays stopped, later runs refuse as unclear) — step_install had no signal handler; a HUP, INT or TERM after the old project was stopped skipped the rollback. Fixed: a trap runs the rollback and is cleared after ./install.sh exits 0; the interrupt case in demo-deploy.test.sh pins it.
  - `[medium]` `[patch]` Blind: the fake docker failure switches (validate, old stop, create, volume rm, up, restart, exposure) have no case — Verified by grep: no case created them. Added cases for exposure, validate, old stop, create and the re-run restart; volume rm is covered by the rollback case that removes it.
  - `[medium]` `[patch]` Blind: the ssh_base pin in demo-files.test.sh passes through its `|| rscript` branch alone — A && B && C || D precedence: D is true in the committed file. Fixed by requiring both rssh and rscript lines; mutated -e "$ssh_base" now fails the pin.
  - `[medium]` `[patch]` Blind: no guard against the old and new Compose project names being the same — The new name is the lowercased folder name, the old one the basename of DEMO_DEPLOY_OLD; equal names make the old project's volume the new one. Fixed in step_preflight with a refusal before any change; a case pins it.
  - `[low]` `[patch]` Blind: the error text after a failed install step says the host rolled back for every non-zero exit — Several exits (build, state, missing files) do not roll back. The message now points at demo/log/deploy.log, which says whether it did.
  - `[false]` `[reject]` Blind: config handling is uneven (a removed name keeps the old host value; empty DEMO_MIN_FREE_MB is written) — The config owns only the names it sets, by design. host-check.sh reads DEMO_MIN_FREE_MB with a digits-only pattern and falls back to 4096 on an empty value, so the example file's sentence is true.
  - `[low]` `[patch]` Blind: the header says the proxy wait is at most 30 s and watch at most <seconds>, which the loops do not keep — The proxy wait is up to 30 tries; the header now says so. watch now counts real elapsed seconds (see the edge finding on watch).
  - `[low]` `[reject]` Blind: step_home drops sub-folders of the old site without a trace — The spec says top-level regular files only and the test pins that a sub-folder is not copied; the Coming soon page has none. Logging them is outside the stated behavior.
  - `[low]` `[patch]` Blind: some tests prove less than their names say (configure refusal checks only the status; the AC 8 title names a wrong volume) — The configure case now also asserts that DEMO_SITE was not written, and the title names ocudocket_durable. The host-side value filter has no direct test: accepted, the workstation filter and the host filter share one pattern and the workstation one is tested.
  - `[false]` `[reject]` Blind: the spec status says in-review while Auto Run Result says ready-for-dev; E-222 records provider facts in a public file — The Auto Run Result is rewritten at finalize. E-222 is required by AC 1 and names no provider (the files check pins that); the facts are the owner-approved size and price.
  - `[medium]` `[patch]` Edge: watch counts loop iterations, so slow probes undercount the outage and exceed the limit — Verified: two probes of up to 5 s each per iteration. Fixed: the printed number and the limit use the larger of the iteration count and the elapsed seconds; a slow-curl case pins it.
  - `[medium]` `[patch]` Edge: a failure of the cron step before the label leaves a running host with no digest, so every re-run is refused — Verified: rhost cron || die ran before rhost label. Fixed: a cron failure now marks the deploy failed and the label is still written.
  - `[medium]` `[patch]` Edge: a session drop between the old project stop and the end of the install runs no rollback — Same cause and fix as the first Blind finding.
  - `[medium]` `[patch]` Edge: crontab -l failing for a reason other than no crontab makes the deploy replace the whole crontab — Verified: the error was swallowed and current became empty. Fixed: only the no crontab message means empty; any other failure stops with nothing changed; a case pins it.
  - `[medium]` `[patch]` Edge: the cron duplicate test matches a substring, so a line for OcuDocket-old counts as this folder's — Verified. Fixed: the test now matches cd "<folder>" && exactly; a case with an OcuDocket-old line pins it.
  - `[medium]` `[patch]` Edge: old and new Compose project names equal (basename of the old folder equals the deploy folder) — Same cause and fix as the fourth Blind finding.
  - `[low]` `[patch]` Edge: a --from or --ref tree without the demo deploy files lets rsync --delete strip the host before the first remote step fails — Fixed: the deploy refuses a tree without demo/deploy-host.sh, demo/compose.yml or demo/host-check.sh before the sync; a case pins it.
  - `[low]` `[reject]` Edge: with no --ref and a dirty working tree the label shows the clean HEAD commit — The spec defines the label from the ref, and the package digest (not the label) decides whether a re-run is refused, so changed code is never taken for the deployed one.
  - `[low]` `[reject]` Edge: an old /data that is a bind mount, or a first container that is not caddy, hands over no certificates — The old project's facts were measured read-only (named volumes). The case would need more than a direct correction, and a missed copy only costs one more issuance, which the spec accepts.
  - `[low]` `[patch]` Edge: the install failure message says the host rolled back when nothing changed — Same cause and fix as the fifth Blind finding.
  - `[medium]` `[patch]` Edge: the weak ssh_base pin in demo-files.test.sh (precedence) — Same cause and fix as the third Blind finding.
  - `[low]` `[reject]` Edge (claim): postcheck runs the host check up to 3 times with waits, spec says once — It retries only when no post-check line was logged, so a normal run is one run; the extra is stated in the report and pinned by a test.
  - `[low]` `[reject]` Edge (claim): a re-run runs no post-check, the Code Map says after every deploy — The I/O matrix (intent contract, read-only) lists the re-run steps without a post-check and says iris is not touched; the host check's own cron runs every minute.
  - `[low]` `[reject]` Edge (claim): cleanup removes the scratch tree with rm -rf after a prefix check only, not a non-empty check — The path is the mktemp -d result of this run and is matched against the scratch prefix before removal, the same pattern as the ci scripts; the variable cannot be empty at the match.
  - `[medium]` `[patch]` Edge (claim): watch prints loop counts, so the DW-100 crash return time is reported too low — Same cause and fix as the first Edge watch finding.
  - `[low]` `[reject]` Edge (claim): resolve, preflight, tree and proxy steps are not logged in the host's deploy.log — They run before the host has the folder or are timings printed on the workstation; the host log records every host action, which is what the spec states.
  - `[medium]` `[patch]` Gap: the exposure check's failure never reaches the deploy's exit code in any test — Verified: exposure-rc was used by no case. A case now makes it fail and asserts exit 1 and the log line; mutated failed=1 goes red.
  - `[medium]` `[patch]` Gap: the validate, old stop, create and update failure branches have fakes and no case — Same cause and fix as the second Blind finding.
  - `[medium]` `[patch]` Gap: the cron line's folder substitution and a non-default DEMO_DEPLOY_DIR are never exercised at tier 1 — Verified: no case set DEMO_DEPLOY_DIR. A case now deploys into Other and checks the Compose project name and the cron path.
  - `[low]` `[defer]` Gap: a first deploy with DEMO_DEPLOY_OLD empty is not tested — No 18.2 AC names it and the spec's first deploy has an old project; the release deploy of Epic 30 is its first user. Recorded in deferred.
  - `[low]` `[reject]` Gap: watch with DEMO_DEPLOY_INSECURE (-k) and the proxy wait's flag are unpinned — The live host uses a public CA; the flag only serves a local CA in the stack test, which exercises it end to end (watch and exposure against a local certificate).
  - `[false]` `[reject]` Gap: AC 14 has no mutation line — AC 14 is read from the live host by the lead; no test of this story pins it, and the spec says so.
  - `[low]` `[patch]` Gap: AC 5 (owner and mode) has no mutation line; AC 4 (no published port) and AC 8 clauses have none — The AC 5 mode mutation is now recorded (it needed umask and the chmod calls removed together). The AC 4 and AC 8 clauses are pinned in the stack test against unchanged product files (compose, install.sh) that this story may not edit, so no mutation of this story's code can turn them red.
  - `[low]` `[reject]` Gap: the demo-files root check accepts any exit 1 after the id -u line — The behavior is pinned by the tier-1 root cases, which run both scripts as uid 0 and assert one line, exit 1, nothing done.
  - `[low]` `[reject]` Gap: the AC 2 no-sudo check only looks for the string in the call log — The static pins forbid sudo in both scripts; the call-log check is the second layer. A password prompt is prevented by BatchMode, which is pinned.
  - `[low]` `[reject]` Gap: the old containers stay check reads the fake's state file and restates the stop-before-install check — The removal itself is pinned by the no down/rm/volume-removal check beside it and, on a real stack, by the old project running again after the rollback.
  - `[low]` `[patch]` Gap: the host configure refusal case asserts only a non-zero status — Fixed with the second Blind finding on tests: it also asserts that the allowed name was not written.
  - `[low]` `[reject]` Gap: the tier-1 file exits 0 when rsync, python3 or git is missing — The file follows the skip convention of the other ci tier-1 tests; the CI image has all three, and the stack tests fail loudly without them.
  - `[low]` `[reject]` Gap: the AC 11 re-run assertions depend on the first deploy case of the same file — The cases form one sequence by design (a re-run needs a first deploy); the file creates its own host and removes nothing shared, and runs in any fresh environment.
  - `[low]` `[patch]` Gap: the rollback stack test checks the old project's / straight after the deploy returns, which can flake — Fixed: the check retries for up to 20 seconds until the old project answers 200.
  - `[medium]` `[patch]` Gap: stat -f before stat -c in the new tests reads file-system status on GNU stat, so a mode check fails on the ubuntu CI runner — Verified: GNU stat -f means file-system status and the fallback appends to its output. Fixed: stat -c first, as demo-dataset.test.sh does, in both new test files.
  - `[medium]` `[patch]` Gap: a cron failure after install leaves no label, a dead end for the next run — Same cause and fix as the second Edge finding.

## Design Notes

**Governing ADs:**
- AD-24: Caddy in front, the internal network, no port, the gate until the release, `demo/` only, nothing set on a running instance.
- AD-12: `unless-stopped`, and `reset.sh` as the only restore.
- AD-17: the same install, and the rule that a release on the demo is a new volume.
- AD-22 and AD-23: the tiers, stacks only through `ci/stack.sh`, and extra projects named `ocd-epic18-*`.

No AC contradicts an AD. The spine's `## Deferred` row "The demo server's size, provider and price" is settled by U-28, U-29 and U-40. The lead moves it out of Deferred (Rule 20); this stage does not edit the spine.

**The approval (AC 1), recorded:** the owner approved in writing, U-28 corrected by U-29: s-4vcpu-8gb in nyc3 at 48 USD a month, by resizing the existing server. The Contest Planner did the resize on 2026-12-03 at 05:19Z (U-40). No agent spent money or held the provider token. DNS for `demo`, `@` and `www` already points at the server, so no one is prompted. TLS for the demo name, the apex and `www` is already issued for the Coming soon page (the apex and `www` redirect with 302 to the demo address).

**Server facts measured read-only by the lead (record in E-222):** Ubuntu 24.04, 4 vCPU, 7.9 GB memory, 154 GB disk with 3% used, Docker Engine 29.10.1, Compose 5.8.1. The deploy user is in the docker group, uses no sudo, and has umask 0002. python3, git, curl and rsync are present, and there is no crontab yet. A separate Compose project, one `caddy:2.11.9` serving the Coming soon page with named volumes for its certificates, runs from a folder that the deploy user owns. Never write the address, user, key path or provider ids into any committed file.

**Decided in-stage:**
- **First install with no open internet.** The instance cannot reach GitHub on the internal network. So the first deploy seeds `<project>_durable` from the host copy with the same one-off run that the daily install uses (18.5, E-215), and only then runs `./install.sh` on it. The install still checks each file. This keeps owner design point 1 and AD-17's same install.
- **Old project: stop, don't remove.** It is the rollback. A manually stopped `unless-stopped` container stays down at boot. Removing it later is the Contest Planner's call.
- **Certificates handed over, not reissued.** Copy the old `/data` into the new `caddy-data` before the first start, so no ACME call is needed. When the old volume is missing, Caddy issues new ones: the names resolve (AC 2), and one more issuance is within Let's Encrypt's limits.
- **Down-time of `/` is seconds only.** The build, seed, validate and certificate steps run while the old project still serves. The old project stops immediately before `./install.sh`, whose `up -d` starts `caddy` at once. Pages under `/ocudocket/` show the starting-fresh short form until the instance is ready (18.3).
- **`OCUDOCKET_PASSWORD` is generated on the host.** The demo setting leaves the local account's password as configured (`OcuDocket.Ops.DemoSetting`, its class doc). Without this, the README's default would sign in through the proxy. This follows the lead's ruling "generate the host's secrets on the server" (veto-window item 1 below).
- **No code update onto a running demo in this story.** A package change needs a rebuilt image and a new volume (lesson 5, AD-17). Doing it means sending the host check's daily install on request. That is real extra work, and no 18.2 AC needs it: the first deploy is a fresh install, and a re-run with the same package covers fixes to `demo/` files during smoke. The deploy refuses a changed package instead of silently keeping old code. It is first needed when Epic 8 or Epic 12 code must reach the demo (Stories 18.8 and 18.9) and at the release (Epic 30). Recommendation for the lead: route it as a `DW-n` to Story 18.8's plan.
- **Mirroring into the Contest Planner's folder is left to the lead.** A committed public script does not write to a private path. At smoke, the lead copies into `contest-50/demo-host/deploy/`, with no secrets:
  - the deploy config (it has no secrets by construction);
  - the crontab line as installed;
  - `demo/state/deploy.label`;
  - a RUNBOOK update: the new stack, the stopped old project, and how to roll back.
- **`watch` is a committed instrument.** The restart re-check and the crash timing are AC measurements, so one script measures them the same way each time (E-208's definition of "working").
- No split. One deploy flow, one harness. Marked `oversized`.

**Veto-window items for the lead (the spec proceeds on the working default):**
1. Security posture: `OCUDOCKET_PASSWORD` is generated randomly on the host (see above). The three secrets live only in mode-600 files on the host.
2. The certificate volume is copied by a one-off `caddy:2.11.9` container (`cp -a`) on the host.

**Ledger inbox:**
- DW-77: addressed by AC 3 (the version is printed and refused below 26.0; E-222 records 29.10.1; no name-resolution check added).
- DW-100: addressed by AC 13 (the `minutes` step and `watch`), AC 10 (the cron line and the post-check), and AC 14 with the lead's live commands below (the daily-install time, `{n}`, the restart re-check, free space, cron, docker group, the Compose interpolation and the two-volume footprint).

**Lead-verified at smoke (live; the lead alone; record each value in E-223; anything not measured stays pending):** `$C` is the lead's config file and `$H` is `DEMO_DEPLOY_HOST`, both outside the repository.
1. Before the deploy: `bash demo/deploy.sh --config "$C" check`. Record the Engine, Compose, docker group, umask, free space and crontab (none), and `systemctl is-enabled docker`.
2. `bash demo/deploy.sh --config "$C" up` exits 0, and its own checks pass:
   - the exposure check without `--insecure`, which proves a valid certificate;
   - `curl -sI https://demo.ocudocket.com/` answers 200 with `no-cache` and the Coming soon page;
   - `curl -sI https://ocudocket.com/` and `https://www.ocudocket.com/` answer 302 to the demo address.
   Record the step seconds and the label.
3. Browser (chrome-devtools, lead): open the gate, press "Enter the demo". Sam's screen shows with the guide on, and the header names "Demo visitor". Take a screenshot.
4. The restart re-check (18.3, E-208): in one terminal `bash demo/deploy.sh --config "$C" watch 300`; in another `ssh "$H" 'cd ~/OcuDocket && ./reset.sh'`. Record the first short-form second and `working after N s`.
5. The crash return: `watch 600`, then `ssh "$H" 'cd ~/OcuDocket && docker compose exec -T iris kill -KILL -1'`. This kills every process of the instance's user except process 1, so `iris-main` loses IRIS and exits (inference: confirm the container's `RestartCount` went up with `docker inspect`). Record `working after N s`. If the container did not exit, record that and stop. Never `docker stop`.
6. Server restart, read-only: `systemctl is-enabled docker`, plus `docker inspect -f '{{.Name}} {{.HostConfig.RestartPolicy.Name}}'` for each container of the project. File the human action: `decision-pending note=human=reboot the server once; the host check log gives the return time`.
7. DW-100:
   - Set `DEMO_INSTALL_HOUR` in `$C` to the current UTC hour or earlier, and re-run `up` (same package, so the update path).
   - Wait for an `installed` or `fell-back` line in `demo/log/host-check.log` by reading the file, never `pgrep`.
   - Run `bash demo/deploy.sh --config "$C" minutes` and record `{n}`.
   - Record the following:
     - The two-volume `du -sk /durable` during and after the install.
     - `docker compose config` showing the `durable` volume's name: does `${COMPOSE_PROJECT_NAME}` interpolate on Compose 5.8.1?
     - The free space (`df -Pk` inside `iris`).
     - The installed crontab line, and `id -nG`.
   - Set `DEMO_INSTALL_HOUR` back to the Contest Planner's value, or leave it empty, which turns the daily install off.
8. Weather gateway, read-only:
   - 14 calls `ssh "$H" 'cd ~/OcuDocket && docker compose exec -T caddy wget -q -S -O /dev/null "http://gateway:8090<DEMO_WEATHER_PATH>…"'` with the forecast query the Contest Planner gives. Record the status counts.
   - One call on another path must answer 403.
   - From `iris`, a request to an outside name must fail (as E-205).
9. Mirror into `contest-50/demo-host/deploy/` as listed above. Write E-223. Rewrite section 3's 18.2/18.3/18.4/18.5 lines to point at it, and update their pins in `demo-files.test.sh` in the same commit.

**Integration ACs, Consumed-by / Consumes:**
- Consumes:
  - 18.1: the overlay, the Caddyfiles, `demo/home/`, `check-exposure.sh` and `gate.spec.mjs`.
  - 18.3: the pages.
  - 18.4: `host-check.sh`, its cron line and its post-check.
  - 18.5: `dataset.py`, `seed-volume.sh` and the daily install.
  - Epic 1: `ci/release-tree.sh`, `install.sh`, `reset.sh` and the demo setting.
  AC 8 and AC 10 exercise them on a real local stack.
- Consumed-by:
  - the lead's live deploy and smoke (AC 14);
  - Story 18.6: re-deploys `demo/` changes with `up`, and routes `alerts.log`;
  - Stories 18.7 and 18.9: run against the live demo;
  - Story 18.8: needs the code-update path noted above;
  - Epic 30: the release deploy, which deploys a `v<Version>` label onto a new volume.

**Lead rulings at the spec gate (2026-12-03, unattended, policy 7fb552c):**
- G1 (veto, U-46): `OCUDOCKET_PASSWORD` and the gate secrets are generated on the server into mode-600 files and never printed.
- G2 (veto, U-46): the certificate volume is copied by a one-off `caddy:2.11.9` container; the old Compose project stays stopped as the rollback.
- G3 (veto, U-46): a deploy refuses different code on a running demo; the update path is DW-114, routed to Story 18.8.
- G4 (decide): the server reboot is recorded from read-only evidence; the lead files the actual reboot timing as `decision-pending note=human=` at the smoke step. Mirroring into the Contest Planner's folder is the lead's. The spine's Deferred row on the server's size, provider and price is resolved by U-28/U-29/U-40 and removed by the lead now (Rule 20).

## Verification

**Commands:**
- `(loop) bash ci/tests/demo-deploy.test.sh` (timeout 600000) -- expected: all PASS, exit 0.
- `(loop) bash ci/tests/demo-files.test.sh` (timeout 600000) -- expected: all PASS, exit 0.
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/deploy.test.sh up` (timeout 600000) -- expected: all PASS, one `DEPLOY` line, no `ocd-epic18-deploy-*` or `ocd-epic18-old-*` container, volume or network left.
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/deploy.test.sh rollback` (timeout 600000) -- expected: the same.
- `(once) bash ci/tests/demo-host-check.test.sh` (timeout 600000) -- expected: all PASS.
- `(once) bash ci/tests/demo-dataset.test.sh` (timeout 600000) -- expected: all PASS.
- `(once) bash ci/tests/addendum.test.sh` (timeout 600000) -- expected: all PASS.
- `(once) bash ci/static-checks.sh` (timeout 600000) -- expected: exit 0.
- `(once) TMPDIR="$SCRATCH" bash demo/tests/proxy.test.sh` (timeout 600000) -- expected: all PASS (unchanged proxy).

**Other rules for this story:**
- `$SCRATCH` is the session scratchpad.
- Shared surfaces: the addendum's row list and section 3 (pinned by `demo-files.test.sh`); `demo-files.test.sh`'s list of files allowed to start one-off containers; `demo/.env.example`'s root-line list; the machine's Docker projects named `ocd-epic18-*`.
- Every test added or changed passes on a fresh environment, in either order.
- Destructive checks run only on the throwaway projects that the stack test creates and removes. Never `c50-slot-*`, another lane's `ocd-*`, the workstation's real crontab (the stack test fakes `crontab`), or any remote host.
- Rule 19: every AC's pinning test records its `mutation:` line here when it is written.

**Mutations (Rule 19):** each applied to the committed script, the test run, red observed, the file restored byte-identical.
- AC 1: mutation: the sentence "(U-40)" removed from the E-222 row of the addendum -> `ci/tests/demo-files.test.sh` "the E-222 row lacks: U-40"
- AC 2: mutation: the resolution check's `die` in `demo/deploy.sh` replaced by a no-op -> `ci/tests/demo-deploy.test.sh` "a name that does not resolve: one line naming the name, exit 1" and "AC 2: and no ssh, rsync or docker call was made"; mutation: `BatchMode=yes` removed from `ssh_base` -> "AC 2: every ssh call is given BatchMode=yes, and rsync's ssh is too"
- AC 3: mutation: the Engine floor `-lt 26` changed to `-lt 6` in `demo/deploy-host.sh` -> `ci/tests/demo-deploy.test.sh` "AC 3: an Engine below 26 gives one line with the version, exit 1"
- AC 4: mutation: the `docker compose --project-directory "$old" stop` line replaced by `true` -> `ci/tests/demo-deploy.test.sh` "AC 4: the old project is stopped before ./install.sh starts the new caddy"
- AC 5: mutation: the secret test `[ -z "$pw" ]` replaced by `true`, so every configure generates a new gate password -> `ci/tests/demo-deploy.test.sh` "AC 11 and AC 5: the secrets are unchanged by the second configure"
- AC 6: mutation: `home` copies only `index.html` -> `ci/tests/demo-deploy.test.sh` "AC 6: the old site's top-level files are in demo/home/, as 644, and the old folder is unchanged"
- AC 7: mutation: the certificate copy's emptiness test replaced by `false` (always copy) -> `ci/tests/demo-deploy.test.sh` "AC 7: a non-empty new caddy-data volume is never overwritten"; mutation: the test `find /to -type f` replaced by `ls -A /to` (the image's empty `/data/caddy` folder then counts as content) -> "AC 7: a new caddy-data volume that holds only the image's empty folders still gets the copy"
- AC 8: mutation: the host copy's `upstream` mount removed from the seed run -> `ci/tests/demo-deploy.test.sh` "AC 8: the seed runs on ocudocketx_durable from the host copy, read-only mounts, the seed script as --after"; mutation: `bash ./install.sh` replaced by `true` -> `demo/tests/deploy.test.sh up` "AC 8: the first deploy exits 0" (and the proxy exposure probes answer 000)
- AC 9: mutation: the removal `docker volume rm "$vol"` of the rollback replaced by `true` -> `ci/tests/demo-deploy.test.sh` "AC 9: only the durable volume this run created is removed (the old project's volume and caddy-data stay)"; mutation: the old project's `start` in the rollback replaced by `true` -> `demo/tests/deploy.test.sh rollback` "the old project runs again" and "the old project serves / on the test's port again"
- AC 10: mutation: the crontab duplicate test replaced by `false` -> `ci/tests/demo-deploy.test.sh` "AC 10: a second deploy adds no crontab line"; mutation: the post-check's alert test replaced by `false` -> "AC 10: an active heartbeat alert fails the post-check; the deploy exits 1 but still installs cron and label"
- AC 11: mutation: the digest comparison in `demo/deploy.sh` replaced by `false` -> `ci/tests/demo-deploy.test.sh` "AC 11: another package digest on a running demo exits 1 with one line about a code update", "AC 11: the refusal changes nothing: no rsync, no configure, no docker call but reads, the host folder identical" and "AC 11: the host's files are byte-identical after the refusal"; mutation: a running host treated as first -> "AC 11: caddy and gateway are brought up, then both are restarted, in that order" and "the re-run with the same package exits 0"
- AC 12: mutation: `! -path 'web/dist/*'` removed from the digest's `find` -> `ci/tests/demo-deploy.test.sh` "AC 12: the digest ignores web/dist"
- AC 13: mutation: `+ 59` changed to `+ 0` in the minutes rule -> `ci/tests/demo-deploy.test.sh` "AC 13: 121 s gives 3"; mutation: `watch` ends at the first working answer (the `[ "$broke" = 1 ]` test removed) -> "AC 13: an outage after a working start: it waits through the outage and ends at the first working answer after it" and "AC 13: a demo that never stopped working ends with no outage seen, exit 1"
- AC 5 (modes): mutation: `umask 077` changed to `umask 022` and the three explicit `chmod 600` calls of `demo/deploy-host.sh` removed -> `ci/tests/demo-deploy.test.sh` "AC 5: demo/.env, the root .env and the deploy log are mode 600 and owned by the running user" and "the deploy log has one timestamped line per action and is mode 600"
- AC 9 (interrupt): mutation: the `trap ... HUP INT TERM` line of `step_install` replaced by `true` -> `ci/tests/demo-deploy.test.sh` "AC 9: an install that is interrupted after the old project was stopped rolls back like a failed one"
- AC 9 (stop, create): mutation: `|| rollback "the old project could not be stopped"` replaced by `|| true` -> "AC 9: an old project that cannot be stopped rolls back before ./install.sh"
- AC 10 (exposure): mutation: `failed=1` after a failed exposure check replaced by `true` -> "AC 10: a failed exposure check makes the deploy exit 1 and is logged on the host"
- AC 10 (cron): mutation: the crontab read error `die` replaced by `current=""` -> "a crontab that cannot be read is never replaced"; mutation: the exact-folder match of the cron duplicate test replaced by the old substring match -> "a host-check line of another folder whose name starts with this one does not count"; mutation: the cron failure made fatal before the label -> "a crontab that cannot be read is never replaced"
- AC 11 (update): mutation: `exit 1` removed after a failed restart in `step_update` -> "AC 11: a re-run whose restart fails exits 1 and installs nothing"
- AC 13 (watch seconds): mutation: the line that raises `s` to the elapsed seconds removed from `watch` -> "AC 13: the seconds printed and the limit are real seconds when a probe is slow"
- Guards: mutation: the same-project-name refusal of `step_preflight` disabled -> "an old project that has the new project's Compose name is refused before any change"; mutation: the demo-files check of the tree removed from `demo/deploy.sh` -> "a tree without the demo files is refused before rsync can strip the host"; mutation: `-e "$ssh_base"` of the rsync call replaced by `-e ssh` -> `ci/tests/demo-files.test.sh` "an ssh call does not use ssh_base"
- AC 14: not pinned by a test of this story: it is read from the live host by the lead's smoke commands under Design Notes (no mutation is possible before that run).

**QA additions (QA).**
- `ci/tests/demo-deploy.test.sh` (QA, extended; no new file): section "a first deploy with no old project (DW-118)": eight cases for a first deploy with `DEMO_DEPLOY_OLD` empty (exit 0; no `--project-directory` call; no home step and no `demo/home/index.html`; no certificate copy and an empty `caddy-data`; no stop of the old project; the install, post-check, cron, label and exposure check still run in order) and for a failing install with no old project (rollback, no old project started).
- mutation (DW-118, stop): the stop guard in `demo/deploy-host.sh` (`if [ -n "$old" ]` before the old project's `stop`) replaced by `if true` -> `ci/tests/demo-deploy.test.sh` "DW-118: the old project's stop is skipped: ..." and "DW-118: the old project is never named: ..."
- mutation (DW-118, home): the guard before `rhost home` in `demo/deploy.sh` replaced by `if true` -> "DW-118: the home step is skipped: ..." and "DW-118: a first deploy with no old project exits 0"
- mutation (DW-118, certificates): the guard before `oldvol=` in `demo/deploy-host.sh` replaced by `if true` -> "DW-118: the certificate copy is skipped: ..."
- Each mutation was applied, the test run, red observed, and the file restored with `git checkout`; `git status --short` then listed only the test file. mutations_demonstrated=3. AC 1 to 13 and every matrix row were confirmed to have a pinning test already (see the mutations above); no other gap found.

**Review additions (code review).** Each mutation below was applied to the patched script in a batch with mutations that touch other tests. The tier-1 test then gave exactly the red lines named here, and the script was restored by copy, checked by `shasum` to be byte-identical.
- AC 9 (dropped session): mutation: `trap '' PIPE` of `step_install` replaced by `true` -> `ci/tests/demo-deploy.test.sh` "AC 9: an install whose ssh session drops still rolls back to the end: ..." and "an install whose ssh session drops still runs ./install.sh to its end, and nothing is rolled back"
- AC 9 (volume removal fails): mutation: `exit 1` after the failed `docker volume rm` of the rollback -> "AC 9: a rollback whose volume removal fails logs it, still starts the old project again and exits 1"
- AC 9 (old project already stopped): mutation: `old_dir=$old` set before the build again -> "AC 9: a rollback before the old project's stop does not start an old project that was already stopped"
- AC 11 (no label): mutation: the empty-digest refusal of `demo/deploy.sh` replaced by `if false` -> "a running host with no recorded label is refused with the command that writes the label, and nothing is changed"
- AC 11 (host-owned files): mutation: `--exclude=/demo/home/` removed from the rsync -> "AC 11: DEMO_VOLUME of the root .env, demo/home/*, demo/dataset/, demo/state/* and demo/log/host-check.log are unchanged" (and "the rsync excludes the host-owned paths")
- AC 12 (digest paths): mutation: `docker` removed from `package_digest`'s path list -> "AC 12: the digest follows docker/h.sh"
- AC 12 (label): mutation: `[ "$ref" = "v$version" ] &&` removed -> "AC 12: a tag that is not v<module.xml Version> gives <Version>-pre.<commit>"; mutation: the `refs/tags/$ref` test removed -> "AC 12: a branch named v<Version>, not a tag, gives <Version>-pre.<commit>"
- AC 2 (system resolver): mutation: the resolver's `print(a)` replaced by `pass` -> "AC 2: with the system resolver, a name that resolves to the deploy host's address passes, and the deploy goes on" and "... a name that resolves elsewhere is refused with no call"; mutation: the `[ -n "$host_addrs" ] || die` line disabled -> "AC 2: a deploy host whose address does not resolve gets its own line, exit 1, with no call"
- AC 3 (one line): mutation: the `refused:` line printed beside the generic `die` again -> "AC 3: an Engine below 26 gives one line with the version, exit 1" and "an unclear host state (a durable volume and no instance) gives one line, exit 1"
- AC 13 (working rule): mutation: `[ "$c1" = 200 ] &&` removed from `watch` -> "AC 13: a page that is not 200, and a status call with a proxy header, are not working"
- AC 6 (links): mutation: `&& [ ! -L "$f" ]` removed from `step_home` -> "AC 6: a symbolic link in the old site is not copied into demo/home/; the regular files are"
- AC 5 (no secret logged): mutation: the validate log line given caddy's last output line again -> "caddy's own output of a failed validation goes only to demo/log/validate.log (mode 600), never to the deploy log or the output"
- AC 10 (crontab error): mutation: the removal of `crontab.err` before the `die` dropped -> "the crontab's own error is logged, and its scratch file is not left behind"
- Log: mutation: `log create` removed -> "the deploy log has one timestamped line per action and is mode 600"
- Guards: mutation: the first-deploy folder refusal disabled (`false &&`) -> "a first deploy into a folder that holds files no deploy wrote is refused before rsync, and the files stay"; mutation: `first_foreign`'s host-owned prune removed (`find . -mindepth 1 -print`) -> "a first deploy into a folder that holds only host-owned paths (the root .env, demo/dataset, demo/home) goes on and keeps them"; mutation: `sed 's/^[_-]*//'` removed from `compose_name` -> "a deploy folder whose name starts with _ gives the Compose project name without it, as Compose does"; mutation: `.* | */.* |` removed from the `DEMO_DEPLOY_DIR` check and `*/ | */. |` from the `DEMO_DEPLOY_OLD` check -> "the config line 'DEMO_DEPLOY_DIR...' is refused before any call" (twice) and "the config line 'DEMO_DEPLOY_OLD...' is refused before any call" (twice)
- DW-118 re-check: QA's mutation (the guard before `rhost home` replaced by `if true`) re-applied -> the seven DW-118 checks red.
- Hermeticity: section 2 of the tier-1 test now makes its own first deploy (`new_case rerun`), so no case depends on another's host.
- Real runtime after the patches: `demo/tests/deploy.test.sh up` 31 PASS (first deploy 65 s, second 9 s) and `rollback` 15 PASS, with no `ocd-epic18-*` container, volume or network left; `ci/tests/demo-deploy.test.sh` 155 PASS; `ci/tests/demo-files.test.sh` 431 PASS; `ci/static-checks.sh` exit 0.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The deploy tooling for the demo host, built and tested locally only (no remote host was contacted). `demo/deploy.sh` (workstation: `check`, `up`, `minutes`, `watch`) drives `demo/deploy-host.sh` (host steps: state, preflight, configure, home, dataset, validate, install with rollback, update, postcheck, cron, minutes, label). Config comes from a local `--config` file whose names are listed in `demo/deploy.conf.example`; secrets are generated on the host only. AC 14 (the live deploy and measurements) is left to the lead's smoke commands.

**Files changed.**
- `demo/deploy.sh` -- new: the workstation driver.
- `demo/deploy-host.sh` -- new: the host steps.
- `demo/deploy.conf.example` -- new: config names only.
- `demo/.env.example` -- the `OCUDOCKET_PASSWORD` root line and a pointer to the config example.
- `demo/tests/deploy.test.sh` -- new: stack test, parts `up` and `rollback`.
- `ci/tests/demo-deploy.test.sh` -- new: tier-1 test with fake ssh, docker, crontab, curl and id (the one new file outside `demo/`).
- `ci/tests/demo-files.test.sh` -- static pins for the new files, the addendum rows and section 3.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- E-221, E-222 and the section 3 line.

**Review.** 42 findings from three layers (the intent-alignment layer was descriptive and filed none): patches applied 25 rows (about 19 root causes; 17 medium, 22 low and 3 false in all 42 rows). Patched in-pass: a rollback trap for an interrupted install, the cron step (an unreadable crontab is never replaced, exact folder match, a cron failure still writes the label), real elapsed seconds in `watch`, a refusal when the old and new Compose names are equal, a refusal of a tree without the demo files, the exposure, validate, stop, create, update, other-folder and interrupt test cases, the `stat -c` order for the Linux CI runner, the weak ssh_base pin, a retry in the rollback stack test, and the error text after a failed install. Deferred: 1 (a first deploy with no old project is untested). Rejected: 16, each with its reason in the Review Triage Log.

**Follow-up review recommended:** true. Two or more medium findings were patched. The unverified risk: the interrupt trap and the unreadable-crontab path are pinned with fakes (a TERM sent by the stand-in installer, a failing fake `crontab`), not by a real dropped ssh session or a real crontab error on the host.

**Verification (all after the last patch).** `ci/tests/demo-deploy.test.sh` 117 PASS; `ci/tests/demo-files.test.sh` 431 PASS; `demo/tests/deploy.test.sh up` 31 PASS and `rollback` 15 PASS, with no `ocd-epic18-*` container, volume or network left; `ci/tests/demo-host-check.test.sh` 310 PASS; `ci/tests/demo-dataset.test.sh` 39 PASS; `ci/tests/addendum.test.sh` 117 PASS; `ci/static-checks.sh` exit 0; `demo/tests/proxy.test.sh` 611 PASS. Mutations recorded under `## Verification`.

**Residual risks.** The seed step took 245 s once under load (6 to 10 s otherwise); the live seed time is unmeasured. The host's `docker compose build iris` needs the base image pull, and registry access from the host is unchecked. `watch` can end with a third line, `no outage seen in <s> s`, beyond the two the spec lists. Everything in AC 14 and the Design Notes smoke list stays pending the lead's run.
