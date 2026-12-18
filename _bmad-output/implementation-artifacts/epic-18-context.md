# Epic 18 Context: The online demo host

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Put the same OcuDocket install, with the demo setting on, on a public server at `https://demo.ocudocket.com/` so jurors and voters can complete one decision, open the IRIS BI dashboards and try the Superset report without installing anything. A visitor reaches it only over TLS, behind a password gate until the release, and sees only Sam's screen, the REST API, the dashboard viewer and the Superset report. The demo keeps itself usable with no one acting: it starts fresh a few minutes after the last change, comes back after a crash or reboot, installs again from scratch once a day, and outside checks tell the owner when it is down, stale or showing wrong figures. Voting runs a week with no releases, so the demo must be right the first time. Stories 18.1 to 18.10 are done and the demo is live behind its gate. The last story, the burn-down, closes the gaps the earlier reviews left in the proxy, the update path and the outside checks.

## Stories

- Story 18.1: Put the proxy in front, with its allow-list and the password gate (done)
- Story 18.2: Get the owner's approval of the server's price, then bring the demo up behind its gate (done)
- Story 18.3: Serve the "starting fresh" pages and the dashboards-busy page (done)
- Story 18.4: Run the host check: restore when due, start when stopped (done)
- Story 18.5: Install the demo again once a day on a new volume (done)
- Story 18.6: Tell the owner from outside when the demo is down (done)
- Story 18.7: Prove from outside that no account the image ships can get in (done)
- Story 18.8: Measure 10 visitors and the dashboards' license on the demo (done)
- Story 18.9: Check the demo route from outside, and alert on wrong figures (done)
- Story 18.10: Serve the Superset report read-only on the demo (done)
- Story 18.11: Epic 18 burn-down (next)

## Requirements & Constraints

- **18.11 closing rule:** each chartered entry is closed by a test that fails before the fix, or declined with its reason in the spec. Nothing outside `demo/`, `ci/tests/demo-*` and Epic 18's addendum rows changes (so `superset/`, `install.sh` and `.github/workflows/ci.yml` stay untouched unless the plan raises it). The deploy to the gated demo and its outside check must pass again at the end.
- **18.11 chartered entries (orchestrator rulings of 2026-12-06 where given):**
  - DW-393: accept a passed Superset chart-data call only when its chart id and form data match one of the report's own saved chart queries. Refuse any other query on that dataset, a column-only one included: 404 at the proxy or through Superset's role, whichever change is smaller. Test a column-only query and expect the refusal, and add that line to the outside check. Today the refusal (in `superset/superset_config.py`) stops only non-table sources, non-column SQL and WHERE/HAVING text, so a names-only query answers 200.
  - DW-394: anchor each hash pattern of the proxy's Superset static pass to a fixed directory and a fixed file stem, with only the build hash variable. No pattern may match across directories or take an open extension. Test that an unlisted file in the same directory answers 404.
  - DW-395: give every passed POST path (the instance's API and Superset's chart data) a 10 s body-read limit and a body cap sized to the report's largest real request. Test that a slow body is cut off. Chart data already has a 64 KiB cap.
  - DW-332: `deploy.sh update` notices a changed dataset by its checksum and reloads it. A fetch before the switch must not overwrite the earlier package's host copy, or a fall-back's daily install fails its own check.
  - DW-333: an update survives a dropped ssh session. It runs detached on the host and logs to a file, and the next run resumes it or reports it unfinished, keyed on the state it observes (journal, `DEMO_VOLUME`, running image). Today only the hold's expiry turns cron back on.
  - DW-81: count an upstream 500 on a page path under `/ocudocket/` as restarting and serve the short page (about 0.6 to 1 s of each restart). An API path keeps its 500.
  - DW-95: keep the host check's Bearer token off every command line inside the proxy container. The busybox wget in `caddy:2.11.9` takes a header only as an argument. If that cannot be done, limit Story 18.4's AC 7 to the docker command and record why.
  - DW-74: settle whether the viewer's broker path runs a free MDX query for the shared account (`demo/tests/browser/broker-query.spec.mjs` measures it and printed `no-route`, which settles nothing). Any working probe's detail stays out of the public tree. If the query runs, refuse it at the proxy.
  - DW-82: the demo's Docker tests (`demo/tests/*.test.sh` with their Chromium specs, `route.test.sh` included) run in no CI workflow. Give them either a recorded local run that the release procedure names or a CI job, whichever fits the hosted-run budget.
- **Not this story's:** DW-120, DW-170, DW-264, DW-469, DW-539 and DW-542 (the executor's 172-row timing on the demo's 4 vCPU server: 8.1 to 13.0 s against a 5 s bound) are on the owner's decision sheet. DW-188 is held (BI stretch).
- **Live host, owner's conditions (U-37):** one server (8 GB; Docker Engine 29.10.1, Compose 5.8.1; the deploy user is in the docker group, umask 0002). Changes there only with the gate ON and the Coming soon page kept at `/` until launch. No `sudo`, no spending, no DNS change, never another server. Opening the gate is the owner's act alone. Never write the host's address, user, key path, provider ids or any internal instance or container address into a committed file (U-95: mask them).
- **Every live change is the lead's.** A story stage never `ssh`es, `rsync`s or connects to the server. It builds and tests with fakes and local stacks, and lists the exact live commands for the lead's smoke. Live results go in the architecture addendum; the next free row is E-258 (check again after an integrate). Anything not measured live stays pending, never faked.
- **Exposure:** only the screen, its API, the measured viewer subset of `/csp/sc` and the Superset report's exact paths pass. Everything else answers 404 from the proxy, signed in or not. `/csp/sys`, Management Portal and EnsPortal pages, the Analyzer, the Architect, and Superset's sign-in, admin, SQL Lab and editor pages are never reachable. The exposure check runs again before the gate is turned off.
- **Public text:** secrets live only in the host's mode-600 files and in CI secrets. Never print a secret, generated password, token, host, internal address or answer body. Committed text states only what is checked, never why a setting exists or how an account or query could be abused. It never calls a shipped account "blocked", names no other contest entry, and uses US spelling.
- **Host tools** run as the deploy user, never under `sudo`. Every file they write stays owned by that user with its mode set explicitly, and they log one timestamped line per action with no secret.

## Technical Decisions

- **Ownership:** this epic owns `demo/` and `.github/workflows/demo-check.yml`, and sets nothing on a running instance. What the demo needs inside IRIS (shared account `demo`, `sign-in.json`, shipped-account passwords, `OcuDocket.Ops.DemoSetting`) is the installer's work under `OCUDOCKET_DEMO=1`.
- **Proxy pages (AD-24):** the daily-install marker wins. Otherwise a dial failure or an upstream 502/503/504 on a page path gives the short form (DW-81 adds 500); API paths keep their bare status. A 403 or 503 from a viewer path becomes the busy page (503, `X-OcuDocket-Proxy: busy`, `Cache-Control: no-store`); a dial failure there stays a bare 502. Every `reverse_proxy` to the instance or Superset uses 90 s response-header and read timeouts, and must not time out before the web gateway's 60 s.
- **Superset on the demo:** `apache/superset:6.1.0` under the compose profile `bi`, on the internal network with no published port. Anonymous visitors get only the `Public` role, limited to the one report `late-shipments`, with SQL Lab off. Superset reads through the read-only SQL account `ocudocket_bi`, which the demo setting leaves alone. The proxy's Superset matchers in `demo/caddy/Caddyfile` are the page, the static pass, the report's three reads and the chart-data call.
- **Outside-check rules:** Python 3.9+, standard library only, run as `python3 -I`. Secrets stay in one process (environment and memory, never a command line). Every time comes from the answers, never the runner's clock. Output is fixed words, check names, counts, statuses and instants. `outside.json` holds counts and times only. The alert channel is a failed workflow run.
- **Live facts (E-257, the latest deploy):** demo steps 1 and 2a, weather from the NWS through the gateway. `deploy.sh update` installs on a new volume in 306 s. Exposure: 951 probes, 0 failed. Outside check: 13 PASS, 0 alerts. Release test: 6 PASS. The secrets scan passed. Restore about 10 s, crash return about 5 s.
- **Tools to extend, not copy:** `demo/compose.yml`, `demo/caddy/Caddyfile` (its snippets), `demo/check-exposure.sh` with `demo/release-paths.txt`, `demo/host-check.sh` with `demo/host-signal.py`, `bash demo/deploy.sh --config <file> check|up|update|minutes|watch` with `demo/deploy-host.sh`, `demo/outside-check.py` (load it by path), `demo/release-test.py`, `demo/secrets-scan.py`. Tests: `demo/tests/*.test.sh`, `demo/tests/browser/*.spec.mjs`, tier-1 `ci/tests/demo-*.test.sh` with their `*-lib.sh` helpers. Keep each script under `ci/` under 1000 lines (`ci/tests/demo-files.test.sh` is at 992, so split before adding to it). New addendum rows are pinned in `ci/tests/demo-files.test.sh`. Epic 7's hermetic rule flags instance-configuring literals in tests, so hold a demo address in a variable.
- **Host lessons:** inside a Caddy `handle`, write `redir * /target 302`. Mount folders, not single files. With `admin off`, apply changes by restarting the container. A first `update` runs the host's earlier `deploy-host.sh`, so stage the package's own script first. On macOS bash 3.2 a `set -m` launch can print a job-control line, so silence stderr around it. Never `rm -rf` a wildcard (for example `demo/__pycache__` bytecode).

## UX & Interaction Patterns

- Proxy pages are plain static pages in the gate page's layout, light and dark by device, with nothing external. Tests name a state (the `X-OcuDocket-Proxy` value, a log action word or a check name), never a sentence.
- Vocabulary: "starts fresh" or "reset", never "restore", in visitor text. No "please", "oops", "OK" or "successfully".

## Cross-Story Dependencies

- 18.11 reworks what 18.10 built (the Superset matchers and caps, DW-393 to DW-395), 18.3 (the page route, DW-81), 18.4 (the host check's token, DW-95), 18.8 (the `deploy.sh update` path, DW-332 and DW-333) and 18.1/18.7 (the viewer probe, DW-74). Its final live deploy goes through 18.8's update path and reruns 18.9's outside check and 18.7's release test.
- The guide's marker checks in `route.spec.mjs` and `race.spec.mjs` stay skipped until Epic 19's Story 19.1 merges (U-167). Epic 30 names the daily-install hour (`DEMO_INSTALL_HOUR` is empty until then, so the `saved-copy` check may alert after 36 h), deploys a `v<Version>` label onto a new volume, runs the release test and the exposure check against it, and prepares the gate's opening, which the owner performs with `DEMO_GATE=off`.
