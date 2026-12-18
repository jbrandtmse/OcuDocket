---
title: 'Story 18.11: Epic 18 burn-down'
type: 'bugfix'
created: '2026-12-09'
status: 'done'
baseline_revision: '4ae30ae6031663b3ff7a95c1950b4a69b68d927a'
baseline_commit: '5bfa37aa3fcdf8baf1ff0551391ec5215fff776c'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-18-context.md'
warnings: [oversized, multiple-goals]
deferred:
  - summary: >-
      The broker allow-list matches the session's event token by its shape (128 letters, digits, underscores and dollar signs in the dashboards' states, 107 in the portal's), not by value, because the proxy cannot pin a session token; every other part of the state must equal a recorded state of the dashboards or of the portal.
    evidence: |-
      Measured: the token differs in every session and has the same shape for the two events the dashboards use (128 characters) and for the two events of the portal (107); 497 recorded bodies of the dashboards and 1,330 of the portal pass. Not probed: whether the token's shape can be narrowed further (detail with the lead).
    location: >-
      demo/broker-states.json (the event slot); demo/caddy/broker-states.caddy
    severity: medium
  - summary: >-
      The committed states file, its generated snippet and the broker tests hold the dashboards' own request shapes, including the platform's page-call and class names as the browser sends them (a public repository shows how the viewer's calls are shaped, though not a free query).
    evidence: |-
      An allow-list of the request state must contain the allowed shapes; the same shapes are visible in any browser's network tab on the demo. No probe body, query text or variant is committed.
    location: >-
      demo/broker-states.json; demo/caddy/broker-states.caddy; ci/tests/demo-broker-states-lib.py
    severity: low
  - summary: >-
      `demo/capacity-test.py` (the busy recording) and `demo/release-test.py` (its broker checks) post bodies that are not a recorded state to the viewer's broker; the proxy now answers them 404 `refused` before the instance does, so the busy recording's broker answer changed and the release checks no longer exercise the instance layer for those posts.
    evidence: |-
      Read in code review of rework 2: `capacity-test.py busy` posts an empty body to the broker and records the status and proxy kind; `release-test.py` has a broker form check and a loop of changed requests. No row pins the busy recording's broker answer.
    location: >-
      demo/capacity-test.py measure_busy; demo/release-test.py
    severity: low
  - summary: >-
      On the demo, Refresh dashboard in the Superset report sends 9 requests (5 chart data, 3 chart reads by number, 1 event log) that the proxy refuses, so the three charts show a data error until the page is reloaded.
    evidence: |-
      Measured by superset.spec.mjs through the proxy (DW-555): 9 requests, 9 refused, 0 files not already loaded; the dashboard and chart menus make 0 requests. Passing the three kinds is a change of the proxy's exposure (a chart read by number, the event log, chart data for the refresh's own bodies), which is the lead's and the owner's to decide; the spec pins the gap as measured.
    location: >-
      demo/caddy/Caddyfile @recorded and the chart-data rule; demo/tests/browser/superset.spec.mjs
    severity: medium
  - summary: >-
      The text in the IRIS BI user portal's search box is part of the page state that the portal's later requests carry, and the broker allow-list pins it to empty; after a visitor searches, the portal's category and refresh controls answer 404 `refused` until the box is empty.
    evidence: |-
      Measured on a throwaway stack: typing in the box filters the list in the page with no request; the next category request answered 404 `refused` and the portal showed an alert; 254 of 979 recorded portal bodies carry typed text. Passing any text is a change of what the allow-list pins (a free value from a visitor), which is the lead's and the owner's to decide; no rule here widens it.
    location: >-
      demo/broker-states.json (the portal kinds); demo/caddy/broker-states.caddy
    severity: medium
---

<intent-contract>

## Intent

**Problem:** The Epic 18 reviews left nine gaps (the burn-down charter). The proxy passes any names-only Superset query, admits every bundle file of seven hash shapes, and puts no time limit (and on two paths no size cap) on a request body. A page under `/ocudocket/` shows the instance's own 500 for part of each restart. The host check puts its Bearer token on a command line in the proxy container. `deploy.sh update` never reloads a changed dataset and dies with a dropped ssh session. Whether the viewer's broker runs a free query is unsettled. The demo's Docker tests have no recorded run.

**Approach:** Close each entry inside `demo/`, `ci/tests/demo-*` and new addendum rows. Every behavior change gets a test that fails before the fix and passes after it. DW-74 is settled by a measurement whose working probe never enters the repository. DW-82 gets one command that runs every Docker test part against pinned totals.

## Boundaries & Constraints

**Always:**
- Work only in `demo/**`, new or existing `ci/tests/demo-*` files and their helpers, and the addendum's new rows from E-258, in number order. Before writing a row, check that E-258 is still the next free row. Keep `ci/tests/addendum.test.sh` agreeing with any row it pins, and keep `ci/tests/demo-files.test.sh`'s pins true. That file is at 992 lines, so new pins go in new files.
- Follow every Epic 18 lesson (common.md):
  - the Origin rewrite;
  - the cache headers;
  - `redir *` inside a `handle`;
  - `docker compose restart caddy` after a Caddyfile change;
  - no secret printed;
  - host tools never run under `sudo`, and every file they write is owned by the deploy user with its mode set explicitly;
  - never `pgrep -f` (wait on a PID or a marker file);
  - in tests, keep demo addresses in variables.
- Committed text is public. It states only what is checked, never why or how a query or account could be abused. It has US spelling and none of the words `ci/tests/tier-checks.test.sh` and `demo-files.test.sh` keep out of public text. It holds no host address, account id, key name, internal container address or other project's or entry's name.
- Every refusal the proxy adds answers 404 with `X-OcuDocket-Proxy: refused` and `Cache-Control: no-store`, and drains the request body before answering (Caddy's `respond` after the matcher has read it).
- Stacks are `ci/stack.sh` stacks or compose projects named `ocd-epic18-*`, started and torn down by the test itself. Run `ci/` scripts with `TMPDIR` set to the session scratchpad.

**Never:**
- Touch `src/`, `python/`, `web/`, `contract/`, `data/`, `expected/`, `mcp/`, `superset/`, `install.sh`, `reset.sh`, `docker/`, `Dockerfile`, the root `docker-compose.yml`, `.github/workflows/ci.yml`, `ci/hermetic.py` or `ci/install-tier/**`. Reading them is fine. Also never touch Epic 31's `src/OcuDocket/BI/Tableau/**`, `src/OcuDocket/Ops/TableauReader*` or `bi/tableau/**`. Needing any of these is an `intent gap` HALT that names the file.
- No new Superset work and no text that calls Superset a BI bonus. DW-393 and DW-394 change only what the proxy passes to Superset.
- No `ssh`, `rsync` or other connection to the live host, and no DNS or provider call. Live steps are the lead's, under `## Verification` `(lead, live)`.
- No new third-party dependency or image. Busybox `nc` and Caddy's `{http.request.body}` are in the pinned `caddy:2.11.9` (both measured at planning).
- The working DW-74 probe, its query text and its method names never go into a committed file, log, commit message or addendum row. Only names, check names, PASS or FAIL, and counts are recorded (U-58).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| DW-393 report's own query | Gate cookie. A `POST /api/v1/chart/data` whose query string and body are one of the report's recorded requests (`demo/superset-queries.json`), with or without a supplier picked | Passed to Superset: 200 with rows; a picked supplier gives only that supplier's rows | -- |
| DW-393 any other query | The same call with a column-only body on the report's dataset, another chart id, an extra column, metric, row limit, WHERE or HAVING text, csv or xlsx, a form-encoded body, or the right body with whitespace added | 404 `refused`, never reaching Superset | Body drained |
| DW-394 static | `GET` of each measured static path; `GET` of a file in the same directory that is not listed but that Superset serves (another entry or chunk of the bundle) | Listed paths are passed (200). The unlisted file gets 404 `refused` | -- |
| DW-395 slow body | A passed POST path (`/ocudocket/api/*`, the broker, chart data) sent its headers and part of its body, then nothing | The proxy stops reading at 10 s (+/-2 s) and answers or closes. The upstream never gets a complete request | -- |
| DW-395 size cap | A body of exactly the cap, then a body one byte over it, on each passed POST path | At the cap: passed. Over it: 413 from the proxy, no result | -- |
| DW-395 slow answer | An upstream that answers after 65 s (the existing stand-in) | Still reaches the client with its own status: the body limit does not cut a slow answer | -- |
| DW-81 page 500 | A page path under `/ocudocket/` that the instance answers with 500 | 503 short "starting fresh" page (`fresh`, `no-store`) | -- |
| DW-81 API 500 | `/ocudocket/api/...` answered 500; a viewer path answered 500 | The 500 passes unchanged, with no proxy page | -- |
| DW-95 host check | `host-check.sh` reads the status call and signs out through the proxy container | The token reaches that container only on standard input. No command line in the container or on the host holds it | The status call still reads, and a failure logs as today |
| DW-332 same dataset | `update` with an unchanged `data/<id>/manifest.json` | Logs `dataset same <sha12>`. The existing per-digest copy is used and nothing is fetched | -- |
| DW-332 changed dataset | `update` where the manifest's bytes (sha256) changed, or `OCUDOCKET_DATASET` names another id | Logs `dataset changed <old12> <new12>`. The update fetches and checks a new copy `demo/dataset/<id>.<sha12>/` (seeded from the earlier copy, so only changed files download), and the install loads it. The earlier copy is untouched | If the fetch or check fails, the update falls back and the earlier package's daily install still passes its own check |
| DW-333 dropped session | The ssh session that is following an `update` drops while the host runs it | The host runner goes on, detached, logging to `demo/log/update-run.log`. `deploy.sh` says the session dropped and the update continues on the host | -- |
| DW-333 next run | `deploy.sh update` runs while a runner is alive, after it finished, or after it died unfinished | Alive: it follows that runner to its end. Finished: it reports the result, and after `done` runs the proxy wait and the exposure check. Died: it prints `unfinished <step>`, closes the update by the observed state (switched: the new package keeps serving, label written, hold off, cron on; not switched: `update_restore`), and exits 1 | -- |

</intent-contract>

## Code Map

- `demo/caddy/Caddyfile` (425 lines):
  - global options L20-22 (add `servers { timeouts { read_body 10s } }`);
  - `(pageupstream)` `@down` L90 (DW-81: add 500);
  - `handle_errors` `@screenerr` L169-174 (dial failures only; unchanged);
  - `@api` L308-318 and `@broker` L340-348 (DW-395 caps);
  - `@supersetstatic` L382-390 (DW-394);
  - `@supersetdata` L402-415 (DW-393: `request_body` first, then a nested matcher on `{http.request.body}` and `{http.request.uri.query}`, then refuse);
  - header comment L10-16 (update it to state what is checked).

  Measured at planning on `caddy:2.11.9`:
  - an `expression` matcher can read `{http.request.body}` (it is buffered and still proxied afterwards);
  - with `request_body max_size` placed before the nested matcher, an oversize body answers 413;
  - with `read_body 3s`, a slow body was cut at 3.0 s (the matcher saw no match, so 404; on a plain proxied path the answer was 499);
  - a slow 6 s answer to a GET or a POST was not cut.
- `demo/superset-queries.json` (new) -- the report's recorded chart-data requests (query string and JSON body, one entry per kind: the filter's values, each of the three charts, and each chart that a supplier pick asks again, with the supplier's values marked as the one variable). It is the single source for the outside check, `capacity-test.py`, `superset.test.sh` and the tier-1 consistency pin. Record it from `superset.spec.mjs` on a fresh `--bi` stack. The ids in it (dataset, chart, dashboard) are a fresh `superset_home` volume's (inference: the live volume was also made fresh at Story 18.10's deploy; the lead's live run confirms).
- `demo/tests/browser/superset.spec.mjs` L13-49, L117 -- already records chart-data body sizes. Extend it to write each chart-data request (path with query, body) and each static path to the files named by environment variables, for the drift checks.
- `demo/outside-check.py`:
  - `SUPERSET_DOORS` L106-123;
  - `superset_query` L625-634 (names-only, which DW-393 now refuses; replace it with a read of `demo/superset-queries.json` beside the script);
  - `check_superset` L636-670;
  - `CHECKS` L95 and the doc block L29 and L61-66.
  - Add one door line, `chart-other`: a column-only query on the report's dataset, which must answer 404 `refused` with no result.
  - Keep `Client`, `Answer`, `open_gate` and `check_sign_in` signatures (`capacity-test.py` loads them).
- `demo/capacity-test.py` L123-126, L502-536 -- the `--superset` visitor posts names-only bodies; switch it to the recorded ones.
- `demo/tests/superset.test.sh` (454 lines; parts `report` L36, `refusals` L37; bodies L321-422) -- the `refusals` part's report queries come from `bi.sh` names-only shapes. They become the recorded bodies. Its nine 403 cases now expect 404 `refused` through the proxy (Superset's own 403 stays pinned by `ci/install-tier/bi.sh`, which runs without the proxy). Its `AREAS` block must equal `SUPERSET_DOORS`; it is pinned.
- `ci/tests/demo-superset-pass-list.test.sh` (193 lines; `must` L80-99, near misses L104-140) -- runs the matchers as patterns in Python. Update the static list and add DW-394's same-directory files. `ci/tests/demo-superset-files.test.sh` L71, L88, L210 -- structural pins on the static matcher.
- `demo/tests/proxy.test.sh` (1064 lines; stand-in iris `demo/tests/stub/Caddyfile`, `stub-iris.yml`; no Superset service, so a Superset pass gets a bare 502, L1012-1017):
  - L825-826 pins today's page 500 pass-through, which flips;
  - add `/ocudocket/api/zz-500` to the stub.
- `demo/host-check.sh` L326-388 -- `py_token` L339; the status and logout calls at L386-387 put the token into wget's `--header` inside the caddy container (busybox 1.37.0 `nc` is there). Write those two requests as raw HTTP/1.0 with `Connection: close`, built by the shell's builtin `printf` and piped into `dc exec -T caddy sh -c 'exec nc -w 20 iris 52773'`. Parse the reply in `python3 -I` from stdin: status line, headers, body, and chunked decoding if present. The sign-in and `sign-in.json` calls carry no token and stay as they are.
- `ci/tests/demo-host-check-lib.sh` L23 (fixture token), L170-180 (fake docker matching the in-container script), L332 (secret scan) and `ci/tests/demo-host-check.test.sh` L29-32, L165.
- `demo/deploy.sh` (628 lines):
  - `rssh` L260; `rstage` L269-272; `rupdate` L273;
  - the update block L481-536 (`fail_update` L488-496);
  - the proxy wait L597-608 and the exposure check L611-624 after it.
- `demo/deploy-host.sh` (1086 lines):
  - `step_dataset` L454-461, `dataset_id` L447;
  - dataset mounts L524, L542;
  - `sync_excludes` L613, `holder_alive` L624, `lock_taken_by_other` L633;
  - `step_update_hold` L664-697 (the `nohup` holder pattern to reuse);
  - `step_update_begin` L699-740 (L724-725 delete the evidence of an earlier dead update: an unfinished runner must now be reported first);
  - `update_restore` L759-800 (returns 3 when switched);
  - `step_update_tag` L802, `_build` L825, `_install` L835, `_end` L845, `_abort` L862.
  - Any detached process keeps `deploy-host.sh` in its arguments, because `holder_alive`, `lock_taken_by_other` and host-check's `is_host_check` look for it.
- `demo/host-check.sh` -- the daily install's dataset check L789, the seed mounts L843-845, `recover_install` L913-934, `install_now_run` L937-954. `demo/dataset.py` -- `fetch` L64 and `check` L87 write and read `demo/dataset/<id>/` (L65-66, 89, 98, 103, 108). It gains a target-directory argument, and its default keeps today's path. `demo/seed-volume.sh` reads the mounted copy.
- Tests that hard-code the dataset path or the update step order:
  - `ci/tests/demo-deploy-lib.sh` -- fake ssh L35-48, fake docker L121-250, fake `dataset.py` L316-323, `make_tree` L264-325, `host_step` L379;
  - `ci/tests/demo-deploy-update.test.sh` (484 lines) -- step order L97-107; `syncfail` and `abortfail` swap in a fake ssh at L226-245 and L280-290, the model for a dropping ssh;
  - `ci/tests/demo-host-check-lib.sh` L215-224;
  - `ci/tests/demo-host-check-install.test.sh` L112, L174;
  - `demo/tests/deploy.test.sh` L172-177 (cache priming) and L296-351 (the real `update` and `update-fallback`).
  - Use `/bin/sleep` in host code (the lib fakes `sleep`).
- `demo/tests/browser/broker-query.spec.mjs` and `demo/tests/release.test.sh` L240-244 -- the committed DW-74 measurement (`no-route`). Leave both unchanged.
- `demo/tests/browser/dashboard.spec.mjs` (through `capacity.test.sh render`) and `route.spec.mjs` (through `route.test.sh route`) -- the browser runs that measure the largest broker and API bodies for DW-395, as `superset.spec.mjs` already does for chart data.
- Addendum `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- the last row is E-257 (L392). Add a new section "Epic 18 burn-down (Story 18.11, YYYY-MM-DD)" with the date of the run, as the Story 18.8 section heading does. The row-order pin is `ci/tests/demo-files.test.sh` L969-970.

## Tasks & Acceptance

**Execution:**
- `demo/caddy/Caddyfile`, `demo/superset-queries.json` (new), `demo/tests/browser/superset.spec.mjs` -- the global `read_body 10s`, plus three changes:
  - DW-393: chart data passes only when its query string and its body match a recorded request exactly. The only variable is the supplier values, a JSON array of JSON strings. The chart and dataset ids are literals. A no-match answers 404 `refused`.
  - DW-394: the static matcher becomes one anchored alternative per measured file. Each has a fixed directory and a fixed file stem, where a numbered entry's number is fixed, and the only variable is `[0-9a-f]{20}`. A file whose whole name is its build hash (`<hash>.chunk.js`, `<hash>.woff2`) is listed by its exact measured name. No alternative crosses a directory or has an open extension.
  - DW-395: caps on `@api`, `@broker` and `@supersetdata`. Each cap is the smallest power-of-two KiB that is at least four times the largest body measured in the browser runs: `route.spec.mjs` and `race.spec.mjs` for the API, `dashboard.spec.mjs` for the broker, `superset.spec.mjs` for chart data. The API cap is also at least four times the largest request body of `contract/`'s operations (login, refresh, approve, confirm, minimum-days). Each spec fails if its largest body is above a quarter of its cap.
  - DW-81: `@down` gains 500 on the page route only.
- `demo/slow-body.py` (new; standard library only; `python3 -I`) -- opens the gate (load `open_gate` from `outside-check.py` by path, as `capacity-test.py` does), sends the headers and part of a body on a path, then waits. It prints `PASS slow-body <path> <seconds>` when the proxy answers or closes between 8 and 12 s, else `FAIL`. Exit status 0 or 1. It prints no secret. Used by the Docker tests and by the lead live. -- DW-395.
- `demo/outside-check.py`, `demo/capacity-test.py` -- they read `demo/superset-queries.json` and post the report's own recorded requests. `check_superset` gains the `chart-other` door: a column-only query, expecting 404 `refused` and no result. Update the doc block. -- DW-393.
- `demo/host-check.sh` -- the status and logout requests go over `nc` with the request on stdin, as the Code Map says. -- DW-95.
- `demo/dataset.py`, `demo/deploy-host.sh`, `demo/host-check.sh` -- the per-digest host copy `demo/dataset/<id>.<sha12>/`, where sha12 is the first 12 hex characters of the sha256 of the active tree's `data/<id>/manifest.json`. `step_dataset`, the deploy and daily-install mounts and the daily install's check all resolve it from the active tree. The update's new `dataset` step runs after the new files are in place:
  - unchanged digest: log `dataset same <sha12>` and do nothing;
  - else: seed the new directory from the current copy (or from the legacy `demo/dataset/<id>/`), then run `fetch` and `check` into it, and log `dataset changed <old12> <new12>`;
  - a failure fails the update, which falls back.

  `update-end` removes `demo/dataset/<id>.*` directories other than the current one, and the legacy directory. Removal is guarded on a non-empty id and digest. -- DW-332.
- `demo/deploy.sh`, `demo/deploy-host.sh` -- the update runs detached on the host:
  - `deploy.sh` stages `deploy-host.sh` (as today), rsyncs the release tree into `<dir>.update/<sha12>/tree/` (never the live tree), and writes the configure lines to a mode-600 file there. It then makes one ssh call, `update-start`, which launches `nohup bash <staged>/deploy-host.sh update-run <sha12>` with stdin from `/dev/null` and its output appended to `demo/log/update-run.log`, and returns its PID.
  - `update-run` does today's sequence in order: begin and hold; apply the staged tree with the sync excludes; configure (then delete the config file); validate, tag, build, `dataset`, install, label, end. On failure it runs `update_restore` itself. It writes `demo/state/update.run` (`pid=`, `sha=`, `step=`, `result=running|done|fell-back|failed`) at each step. All files are the deploy user's, with their modes set.
  - `deploy.sh` then follows with short `update-follow <offset>` calls (new log lines plus the status), using `/bin/sleep` between them, until a final result.
  - When ssh exits 255, it prints that the session dropped and the update continues on the host, and exits 2.
  - `update-begin`'s refusal path reads `update.run` first, which gives the next-run cases of the matrix. The evidence (the copy, the tags, `update.switched`) is never deleted before the report.
  - The step names and the `deploy.log` lines keep today's words, so the existing order pins move rather than vanish. -- DW-333.
- `demo/tests/all.sh` (new), `demo/tests/expected-totals.txt` (new):
  - `bash demo/tests/all.sh` runs every part of every `demo/tests/*.test.sh` in turn (`proxy` and `stack` count as one part each) and checks each part's PASS count against `expected-totals.txt` (`<file> <part> <pass count>`), with FAIL 0. It prints one line per part and `TOTAL parts=<n> passed=<n> failed=<n>`, and exits 0 only when all agree.
  - `bash demo/tests/all.sh --list` prints the parts; `bash demo/tests/all.sh <file> <part>` runs and checks one.
  - The header says it is the recorded local run the release procedure names. -- DW-82.
- DW-74, in this order:
  1. In the session scratchpad only, never in the repository, write a probe that signs in through the gate as the shared account on a throwaway demo-overlay stack. It replaces an open dashboard widget's own query with a free query over a cube, and has the viewer run it through the passed paths. The outcome is `runs` when the widget shows the free query's known answer, else `refused`.
  2. If `refused`: record the verdict and close the entry with no proxy change.
  3. If `runs`: refuse it at the proxy with a rule on `@broker` (body read after its cap, as for chart data) that passes every broker body recorded in `dashboard.spec.mjs`'s run and refuses the probe's. Add a committed test of that rule, worded as what is checked, and confirm `dashboard.spec.mjs` still passes.
  4. If no such rule exists (the dashboards' own bodies carry what the probe sends), HALT with `## Clarification Needed` naming DW-74.
- Tests (tier 1, no daemon):
  - New `ci/tests/demo-superset-queries.test.sh` (DW-393): every recorded request matches the Caddyfile's chart-data rule, read as the pattern it is (Python `re` on the RE2-compatible pattern); each near miss of the matrix does not.
  - `ci/tests/demo-superset-pass-list.test.sh` and `demo-superset-files.test.sh`: the new static list, the anchoring of each alternative, and same-directory files that are not listed (DW-394).
  - New `ci/tests/demo-burndown-files.test.sh`: `read_body 10s` and each POST path's cap (DW-395); `@down` with 500 only on the page route (DW-81); `all.sh` and `expected-totals.txt` name exactly the parts that each test's usage line lists (DW-82); the new addendum rows.
  - `ci/tests/demo-host-check.test.sh` and its lib (DW-95): the fake docker runs the in-container script under a PATH of fake `wget` and `nc` that log their argv; no logged argv, host or container, holds the fixture token.
  - New `ci/tests/demo-deploy-dataset.test.sh` (DW-332) and `ci/tests/demo-deploy-detached.test.sh` (DW-333): the matrix rows with the fake ssh, docker and `dataset.py`. The drop is a fake ssh that leaves the command running and exits 255. Death is a runner killed by its PID, with a wait on its PID or a marker, never `pgrep -f`. Update the existing deploy and host-check tests whose pins move.
  - `ci/tests/demo-outside-check.test.sh` and its lib: the recorded body and `chart-other`.
  - `ci/tests/demo-capacity-test.test.sh` (956 lines): only what breaks. Put new cases in a new file if it would pass 1000 lines.
- Tests (Docker, real runtimes):
  - `demo/tests/proxy.test.sh`: DW-81 rows; slow body and caps on the API and the broker against the stand-in, whose log shows no complete request; the 65 s answers still pass.
  - `demo/tests/superset.test.sh`:
    - `report`: the browser run's chart-data requests equal `demo/superset-queries.json`, its static paths equal the list, and an unlisted same-directory file that Superset serves inside the network answers 404 through the proxy;
    - `refusals`: the recorded requests answer 200 (filtered: that supplier only); column-only and the other near misses answer 404 `refused`; chart data at the cap passes and the cap plus 1 answers 413; `slow-body.py` passes.
  - `demo/tests/deploy.test.sh`, new parts:
    - `update-drop`: a fake ssh drops the follow during the install. The host finishes the update, the next `update` run reports it done and runs the exposure check, and four services run;
    - `update-dataset`: the release tree's manifest is re-serialized (same files, new sha256). `dataset changed` is logged, the new copy is mounted and loaded, the old copy is untouched until `update-end`, and the install passes with no network fetch.
  - `capacity.test.sh render` and `route.test.sh route` assert and record the largest broker and API bodies (DW-395).
  - `host-check.test.sh running` proves the status call over `nc` against the real instance (DW-95).
- Addendum: new rows from E-258, in number order:
  - the proxy (DW-393, 394, 395, 81): the counts of recorded requests and static paths, the caps with their measured bodies, and the slow-body seconds;
  - the host check (DW-95);
  - the update (DW-332, 333, local);
  - DW-74 (counts and verdict only);
  - DW-82's recorded run (per-part totals);
  - a row "pending the lead's smoke" for the live steps.

**Acceptance Criteria:**
- Given the proxy on a real `--bi` stack, when the report runs in Chromium and the refusals part posts its cases, then only the recorded requests reach Superset, every other chart-data query (column-only included) answers 404 `refused`, and `outside-check.py` prints `PASS superset` with the `chart-other` door shut. (DW-393)
- Given a file Superset serves in a passed static directory but not on the measured list, when it is asked through the proxy, then it answers 404 `refused`, while every listed path answers 200. (DW-394)
- Given each passed POST path, when a body arrives slowly or exceeds its cap, then the proxy cuts it at about 10 s or answers 413, the report, the route and the dashboards still pass in Chromium, and a 65 s answer still reaches the client. (DW-395)
- Given a restart, when a page under `/ocudocket/` gets the instance's 500, then the short page is served, and an API or viewer 500 passes unchanged. (DW-81)
- Given a host check run, when it reads the status and signs out, then no command line on the host or in the proxy container holds the token, and the status is read as before. (DW-95)
- Given a package whose dataset manifest changed, when `deploy.sh update` runs, then it logs the change, installs from a new per-digest copy, and a fall-back keeps the earlier copy usable. (DW-332)
- Given an update whose ssh session drops or whose runner dies, when `deploy.sh update` runs again, then it follows, reports, or closes the update as the matrix says, and leaves the host on one package with cron on. (DW-333)
- Given the DW-74 measurement, when it ends, then the spec and addendum record the verdict (counts only), and a `runs` verdict has its proxy refusal and committed test. (DW-74)
- Given `demo/tests/all.sh`, when it runs part by part, then every part matches `expected-totals.txt`, and the addendum records the run. (DW-82)

### Review Findings

Code review 1, 2026-12-10 (full tier; layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). Each item: severity / fix-risk / footprint, then its disposition (Rule 15).

Rework: in-story MEDs this review could not patch. They take the story's one MED iteration, with the Fix Pack below.
- [x] [Review][Patch] DW-74: the broker rule does not yet check every source of arguments the instance reads from a broker request, nor every statement form the instance's query parser accepts, and no run of the probe through the rule is recorded [demo/caddy/Caddyfile @broker] -- med / med (a proxy rule that must keep passing the dashboards' own requests; Docker re-runs) / in-story. Pass a broker POST only when the rule reads everything the instance takes its arguments from, and cover every statement and comment form the parser accepts (or refuse anything that reads as a query and is not one of the six). Re-run the scratchpad probe and its variants through the rule on a throwaway stack (counts only, U-58). Add the cases to `ci/tests/demo-broker-query.test.sh` and `demo/tests/proxy.test.sh`, confirm `capacity.test.sh render`, and record the verdict and the counts in this spec and in E-261. The detail is with the lead, not in committed text.
  - Done: the rule now passes a broker POST only with no query string, the content type exactly `application/x-www-form-urlencoded`, and a body in which, once the six texts are removed, no element (after `=`, `%01` or a control character, and after blanks) starts with a statement keyword, a directive or a comment. The probe and its 5 variants were re-run through it on a throwaway stack: 0 of 5 ran (4 answered 404 `refused`, the unchanged request 200; before the rule 1 of 5 ran), and 15 of 15 listed bypass forms answered 404 `refused`. `ci/tests/demo-broker-query.test.sh` is 236 PASS and `proxy.test.sh` has 54 broker rows (764 PASS) after code review 2; `capacity.test.sh render` 9 PASS. Verdict `refused`, counts in E-261.
- [x] [Review][Patch] DW-74 public text (U-58): the viewer's server method name and argument slot are in committed test bodies; E-261 describes the probe's technique and its query's answer; the broker comment in the Caddyfile gives a reason [ci/tests/demo-broker-query.test.sh viewer(); demo/tests/proxy.test.sh broker_body(); addendum E-261; demo/caddy/Caddyfile @broker comment] -- med / low / in-story. Rework it with the rule above, since the same lines change: use a neutral body shape in both tests, give only counts and the verdict in E-261, and make the comment say only what is checked.
  - Done: both tests use a neutral form body (`k1=1&k2=e&k3=a%01b%01<element>%01c%01d&k4=x`), E-261 gives counts and the verdict, and the Caddyfile comment says only what is checked. The stand-in logs a request's marker from the header `X-Zz-Echo` (and `X-Zz-Busy`), since a query string no longer passes on the broker path.

Open ledger entries this story owns (rework iteration 1 scope):
- [x] [Review][Patch] DW-555: Settle whether report interactions outside the recorded route (Refresh dashboard, the dashboard's menus) send chart-data requests or ask for static files the proxy does not pass. In `demo/tests/browser/superset.spec.mjs` through the proxy, click Refresh and open the menus. Either show every request they make passes (extend the recorded requests or the static list only with what was measured), or state the measured gap. Record the outcome as a counts-only line under `## Design Notes` "Decided in-stage".
  - Done: `superset.spec.mjs` clicks Refresh dashboard and opens the dashboard menu and each chart's menu, counted apart from the recorded route. Refresh makes 9 requests and the proxy refuses all 9 (a measured gap, stated under Design Notes); the menus make none. The spec fails if a menu makes a request, if Refresh asks for a file the page did not load before, or if the proxy refuses a kind other than the three measured.
- [x] [Review][Patch] DW-556: Settle the viewer broker bodies of shapes the dashboard run did not show (a widget's query as the last element of a value, the same query twice, a click on a chart) together with the DW-74 rule. Click each chart in `demo/tests/browser/dashboard.spec.mjs` and read where the six texts sit; the rule must pass every body the dashboards really send. Record the outcome (counts only) under `## Design Notes` "Decided in-stage".
  - Done: `dashboard.spec.mjs` clicks in every widget and fails unless every broker POST has no query string and the form content type and every query text in a body is a whole element set apart by `%01`. 58 broker POSTs (12 at load, 46 after the clicks), all answered 200 through the new rule; the outcome is under Design Notes.

Patched in this review:
- [x] [Review][Patch] `deploy.sh update` took another package's unreported or running update for its own when both packages have the same `deploy-host.sh`, because it compared only the staged name. It then printed this package's label and exited 0 without installing it [demo/deploy.sh report_update; demo/deploy-host.sh step_update_follow] -- med / low / in-story. Fix: the follow line now carries the label and digest of the package the update installs, and `report_update` requires this package's digest. `demo-deploy-detached.test.sh` now has this case: another package's done result gives exit 1, no label, no exposure check and nothing started, and the next run installs this package.
- [x] [Review][Patch] The detached tests' alive and dropped cases depended on a fixed install time, not on a signal (Rule 19) [ci/tests/demo-deploy-detached.test.sh drop_case; ci/tests/demo-deploy-lib.sh fake install] -- med / low / in-story. Fix: the fake install now waits on a file the test removes. In the alive case, the test removes it after the next run's first follow call.
- [x] [Review][Patch] A session that dropped at `update-start` printed that nothing was changed and exited 1, though the runner may have started. A follow failure other than 255 did not say the update goes on [demo/deploy.sh] -- low / low / in-story. Fix: exit 2 with one line that says so; the `early` case now expects it.
- [x] [Review][Patch] A failed read of the host's update state was taken as "no update on the host", so the staging and the start went ahead [demo/deploy.sh] -- low / low / in-story. Fix: it now stops with one line and changes nothing.
- [x] [Review][Patch] The staged configuration file stayed on the host when the runner failed before or at its configure step [demo/deploy-host.sh run_fail, update_configure] -- low / low / in-story. Fix: it is removed on every failure, and `syncfail` checks it.
- [x] [Review][Patch] `DEMO_UPDATE_POLL` accepted 0 and text that is not a number [demo/deploy.sh] -- low / low / in-story. Fix: it takes whole seconds, 1 or more, else 5.
- [x] [Review][Patch] Two DW-394 near misses were built with the wrong operator precedence and never tried [ci/tests/demo-superset-pass-list.test.sh] -- low / low / in-story.
- [x] [Review][Patch] The public-word check of the new addendum rows skipped E-258 and E-259 [ci/tests/demo-burndown-run.test.sh] -- low / low / in-story.
- [x] [Review][Patch] Two dataset and update tests claimed more than they checked [ci/tests/demo-deploy-update.test.sh uploadfail; ci/tests/demo-deploy-dataset.test.sh changedkeep and header] -- low / low / in-story. `uploadfail` asserted a file the case never writes, `changedkeep` said the new copy is kept without checking it, and the dataset test's header said another id's copies go at update-end.
- [x] [Review][Patch] The header of the capacity tool's test still described the names-only queries [ci/tests/demo-capacity-test.test.sh] -- low / low / in-story.
- [x] [Review][Patch] The addendum rows claimed more than was measured [addendum E-258, E-260, E-262, E-263] -- low / low / in-story.
  - E-258 gave the static list as 29 and 20 alternatives; it is 26 and 23.
  - E-260 listed `stage` as a runner step and gave stale tier-1 counts.
  - E-262 read as a run of every part on this tree, and said the release procedure names `all.sh`.
  - Fix: E-262 now states what the lead re-ran on the committed tree, and E-263 has a pending line for the run of every part on the final tree.
- [x] [Review][Patch] `all.sh` left one temporary file per part, and did not state the units of its TOTAL line [demo/tests/all.sh] -- low / low / in-story.
- [x] [Review][Patch] Two mutation lines in `## Verification` had broken code spans and a doubled marker -- low / low / in-story.

Fix Pack: LOW two-way doors for the same rework iteration.
- [x] [Review][Patch] The slow-body rows "the stand-in never answered a complete request" cannot fail. Replace them with an observation that can differ, or drop them and lower `proxy.test.sh all` in `expected-totals.txt`, E-258 and E-262 [demo/tests/proxy.test.sh]
  - Done: the three rows are dropped (the stand-in's answer cannot differ from the 10 s cut, which the three `slow-body` rows already pin); `proxy.test.sh all` 730 -> 753 in `expected-totals.txt`, E-258 and E-262 (764 after the broker rows of the review pass and code review 2).
- [x] [Review][Patch] In `superset.test.sh refusals`, "rows of that supplier only" cannot fail for the weekly chart, whose rows have no supplier. Check its total against the ranked chart's bar for that supplier, or claim only "200 with rows" for it [demo/tests/superset.test.sh]
  - Done: the weekly chart's weeks, added up, must equal the ranked chart's bar for the picked supplier; the table keeps its rows-of-that-supplier check.
- [x] [Review][Patch] A runner that dies while `deploy.sh` follows it is untested. Add a tier-1 case for `unfinished <step>` reached from `follow_update` [ci/tests/demo-deploy-detached.test.sh]
  - Done: case `diedfollow` kills the runner after deploy.sh's first follow call; the follow itself prints `unfinished install`, closes the update and exits 1.
- [x] [Review][Patch] `slow-body.py`'s window of 8 to 12 s is pinned only as text. Add a tier-1 case with a local socket that closes at 5 s and at 15 s [ci/tests/demo-burndown-files.test.sh]
  - Done: three local listeners close the connection after 5, 10 and 15 s; the tool answers FAIL, PASS and FAIL.
- [x] [Review][Patch] The guard in `dataset_cleanup` is not exercised. Add a case where `update-end` runs with the current copy absent and keeps the earlier one [ci/tests/demo-deploy-dataset.test.sh]
  - Done: case `guard` runs `update-end` with the current copy absent, then with no manifest (empty digest): every earlier copy stays; with the copy there they go.
- [x] [Review][Patch] A same-digest copy is not checked again when its `upstream/` exists, so a partial copy is never repaired. Check it every time, and fetch into it after a failed check [demo/deploy-host.sh step_update_dataset]
  - Done: the copy is checked every time; a failed check fetches into it and checks again (case `samepartial`; `samebad` now needs a failing fetch to fall back).
- [x] [Review][Patch] `dataset.py` takes any folder as `<dir>` and sets modes under it. Refuse a folder outside `demo/dataset/` [demo/dataset.py target_of]
  - Done: `main` refuses a folder that is not inside `demo/dataset/` (links resolved) with one FAIL line; 18 cases in `demo-dataset.test.sh`.
- [x] [Review][Patch] Rule 2: `dataset_copy` is in both `demo/host-check.sh` and `demo/deploy-host.sh`, with `dataset_sha12` beside it, and no reason is stated. State the reason under Design Notes (two standalone host scripts with no shared file), or have both ask `dataset.py` for the folder [demo/host-check.sh dataset_copy; demo/deploy-host.sh dataset_copy]
  - Done: the reason is stated under Design Notes, Rule 2.

Deferred (ledger):
- [x] [Review][Defer] The release procedure does not name `bash demo/tests/all.sh` yet, which closing DW-82 needs [Story 30.5] -- deferred: med / low / out-of-footprint; routed to `30-5-release-freeze-publish-the-ipm-package-write-the-release-not` (DW-554).
- [x] [Review][Defer] Report interactions outside the recorded browser route (Refresh dashboard, the dashboard's menus) may send chart-data requests or ask for static files that the proxy does not pass [demo/caddy/Caddyfile @recorded, @supersetstatic] -- deferred: unverified, medium if real. Settle it by clicking Refresh and opening the menus in `superset.spec.mjs` through the proxy (open, this story, DW-555).
- [x] [Review][Defer] Broker bodies of shapes the dashboard run did not show (a widget's query as the last element of a value, the same query twice, a click on a chart) would be refused by the removal of the six texts [demo/caddy/Caddyfile @broker] -- deferred: unverified, medium if real. Settle it in the DW-74 rework: click each chart in `dashboard.spec.mjs` and read where the six texts sit (open, this story, DW-556).
- [x] [Review][Defer] `update-close` checks only the runner's own process. A step process that outlives a runner killed alone, or the hold's process in `begin`, acts after the close, and the close does not report its own failure to write the label or run the end [demo/deploy-host.sh step_update_close] -- wontfix-theoretical: real if the runner dies while its step's process lives (a kill of the runner alone). A dropped session cannot cause it (nohup), and a reboot ends both (DW-557).
- [x] [Review][Defer] update-end removes `demo/dataset/<id>/` and the current id's other copies, as the DW-332 task says. So a later deploy of a package from before this story finds no folder for its daily install to check, and a changed id leaves the earlier id's copies [demo/deploy-host.sh dataset_cleanup] -- by-design (DW-558).
- [x] [Review][Defer] The staging folder `<dir>.update/<sha12>/` keeps a release tree after every update, and packages with the same `deploy-host.sh` share it -- wontfix-accepted (DW-559).
- [x] [Review][Defer] The host check's sign-out over `nc` is not checked against the instance (its answer is discarded) -- wontfix-accepted (DW-560).
- [x] [Review][Defer] Only a source pattern pins that update-follow, update-status and update-close check the runner is alive before they read its state -- wontfix-accepted (DW-561).

Rejected:
- `deploy.sh up` on a running host that holds only the earlier dataset folder: false. On a running host, `up` refuses another package digest, so its tree is one whose copy the host already has.
- The supplier-value pattern's apostrophe exclusion is not complete: low. Superset binds filter values, and no harm was shown.
- A supplier name that holds an apostrophe would be refused: low. The dataset's six supplier names hold none.
- The body time limit over HTTP/3: unverified, and low if real.
- A session that drops just after a final result is marked reported: low. The window is narrow, and the fix needs an acknowledgement call.
- Two deploys at once: low. There is one operator, and the failed state read is patched above.
- `capacity-test.py` given a recorded-requests file that lacks a name: low. `demo-superset-queries.test.sh` pins the six names.
- AC 8's verdict is missing from the spec: folded into the DW-74 rework item, which records it.

Code review 2 (rework re-review 1), 2026-12-10 (full tier; layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; the diff is the rework, `dc720ea3..HEAD`). Each item: severity / fix-risk / footprint, then its disposition (Rule 15).

Open (HIGH; it re-opens the story):
- [x] [Review][Patch] DW-74: the broker rule checks the query texts of a viewer request, but not the rest of the viewer's request state, which also shapes the query that the instance runs; so a request that passes the rule can still make the instance run a query that is not a dashboard's (read in the instance's viewer and query classes, not yet probed) [demo/caddy/Caddyfile @broker] -- high / high (an allow-list of the viewer's request state measured from the dashboards' own requests, or a refusal placed elsewhere; either needs a probe on a throwaway stack) / in-story. The detail is with the lead, not in committed text (U-58). E-261's verdict now covers the probe's 5 variants only.
  - Done: the broker rule is now an allow-list over the whole request state: a broker POST passes only with no query string, the content type exactly `application/x-www-form-urlencoded` and a body equal to one of the 10 request states that the dashboards send (`demo/broker-states.json`, which `demo/broker-states.py` writes into `demo/caddy/broker-states.caddy`: 4 calls and 6 refreshes, one for each widget). Every part of a state is one of the recorded values, except the session tokens, counters, numbers and a widget's progress message, which are allowed by shape and length. On a throwaway stack the earlier rule let 2 of 8 variants of a dashboard's state run something that no dashboard sends; with this rule 0 of 5 variants ran (5 answered 404 `refused`, the unchanged request 200). The 497 recorded bodies of 10 sessions all pass, each session passes a rule built from the other 9, and a session outside them (58 posts) was answered 200 each time. `ci/tests/demo-broker-query.test.sh` 98 PASS; `proxy.test.sh` 731 PASS (a sample of each kind and 1,195 changed samples); `capacity.test.sh render` 9 PASS. Verdict `refused`, counts in E-261.

Patched in this review:
- [x] [Review][Patch] DW-74: statement forms that the instance's query parser reads passed the rule (found by edge-case-hunter and this review, confirmed on the dev slot; the detail is with the lead) [demo/caddy/Caddyfile @ownquery] -- high / med / in-story. Fix: once the six texts are removed, a comment opener anywhere in the body refuses it, not only at an element start; and the body may hold no percent-encoded byte from %80 to %FF and no byte outside ASCII. `ci/tests/demo-broker-query.test.sh` 236 PASS (201 near misses), `proxy.test.sh` 7 more rows (764 PASS in all), `capacity.test.sh render` 9 PASS with the dashboards' own broker bodies; `expected-totals.txt`, E-258, E-261 and E-262 updated.
- [x] [Review][Patch] The tier-1 comment-opener cases could not tell the comment rule from the element-start rule: a newline follows each opener, and it is an element start itself [ci/tests/demo-broker-query.test.sh] -- med / low / in-story. Fix: openers inside a keyword, after blanks with nothing after them and after a word; block comments end without a newline.
- [x] [Review][Patch] `dashboard.spec.mjs` read the answers of the click posts after fixed waits (its networkidle wait returns at once), so a late answer was never checked (Rule 19) [demo/tests/browser/dashboard.spec.mjs] -- med / low / in-story. Fix: it waits until every broker POST of the tab has its answer.
- [x] [Review][Patch] `demo-dataset.test.sh`: the row "a refused folder is left as it was" could not fail (the modes it compared are the ones `fetch` sets), and the refusal rows ran `fetch` with `/` as the folder [ci/tests/demo-dataset.test.sh] -- low / low / in-story. Fix: the outside folder and its upstream start at mode 700 and must stay so; a scratch folder replaces `/`.
- [x] [Review][Patch] The two hangup rows of `ci/tests/demo-deploy-superset.test.sh` failed under `nohup`, since a shell cannot trap a signal that was ignored when it started [ci/tests/demo-deploy-lib.sh deploy] -- low / low / in-story. Fix: `deploy()` starts `deploy.sh` through a `python3 -I` launcher that sets SIGHUP, SIGPIPE and SIGXFSZ to their defaults. 31 PASS under nohup (2 FAIL before) and 31 in the foreground; the other users of the lib pass unchanged.
- [x] [Review][Patch] The header of `broker-query.spec.mjs` described the earlier measurement's method (U-58) [demo/tests/browser/broker-query.spec.mjs] -- low / low / in-story. Fix: it states only what the spec measures and its outcome line.
- [x] [Review][Patch] The dataset step's doc comment said the earlier copy is never changed, though a copy of an unchanged manifest is fetched into when its check fails [demo/deploy-host.sh step_update_dataset] -- low / low / in-story.
- [x] [Review][Patch] A cap row's PASS text named the dropped slow-body rows [demo/tests/proxy.test.sh] -- low / low / in-story.
- [x] [Review][Patch] Stale counts: the DW-74 and Fix Pack Done lines above, two DW-74 mutation lines in `## Verification`, and E-261's verdict, which now names the probe's 5 variants and the earlier form of the rule they ran on -- low / low / in-story.

Fix Pack: LOW two-way doors for the rework iteration.
- [x] [Review][Patch] DW-555 in `superset.spec.mjs`: assert that Refresh dashboard made at least one request, wait on its answers (not on networkidle) before the menu counters start, and assert that opening the menus is refused nothing [demo/tests/browser/superset.spec.mjs]
  - Done: the spec fails unless Refresh dashboard made at least one request, waits until each of its requests has an answer (a response or a failure, with no new request for a second) instead of the network going idle, and asserts that opening the menus makes no request and is refused nothing. Measured again with the new wait: `refresh: 9 requests, 9 refused by the proxy, 0 files not loaded before; menus: 0 requests, 0 refused`; `superset.test.sh report` 40 PASS. Mutation line below.
- [x] [Review][Patch] Run `deploy.test.sh update` and `update-drop` on the final tree (the same-manifest branch of the dataset step changed after their last run) and keep E-260's figures in agreement [addendum E-260]
  - Done: run on this tree with the broker allow-list: `deploy.test.sh update` 14 PASS (install 79 s, update 116 s) and `update-drop` 18 PASS (install 131 s, update 168 s), both equal to `expected-totals.txt`; E-260 carries these figures (its `update-dataset` figures are from the earlier run: the dataset step did not change in this pass).

Deferred (ledger):
- [x] [Review][Defer] The broker rule refuses a content type that carries a charset; Chromium and WebKit (measured locally) send the form type exactly, Firefox was not measured [demo/caddy/Caddyfile @ownquery] -- deferred: unverified, medium if real; settle with one run of `dashboard.spec.mjs` in Firefox, or pass exactly `; charset=UTF-8` too (DW-574, escalated owner=burndown).
- [x] [Review][Defer] Committed text and branch history outside this review's edits still describe the DW-74 measurement's technique: this spec's DW-74 task wording and Review Triage Log lines, the code of `broker-query.spec.mjs`, E-230, Story 18.7's spec, commits 94ef5e5e and 750fe530 -- deferred: public text before the repository goes public (DW-575, escalated owner=burndown).
- [x] [Review][Defer] DW-555's record: the menus were opened but their items (Force refresh among them) never clicked, and the breakdown of the 9 requests and the charts' data error were observed by hand -- appended to DW-555 for the decision sheet.

Rejected:
- (edge) A malformed percent escape before a keyword: false. The instance's URL decoding keeps a stray `%`, so the element's first token is that `%`, which the parser refuses as an unknown term (measured on the dev slot).
- (edge) `dataset.py`'s folder check and its use can disagree through a link inside `demo/dataset` followed by `..`: low; it needs a link planted in the deploy user's own tree (as round 1's rejection).
- (edge) `dashboard.spec.mjs` counts only texts that begin with `select%20`: low; the six texts all do, and a caption that begins so fails loudly.
- (auditor) The I/O matrix row and the Tasks line about the dropped slow-body observation: the fix edits the spec's intent.
- (auditor) The clicks may miss a widget: low; 46 posts follow the clicks, and the per-widget counts are printed only, as the spec says.
- (blind) The Auto Run Result says both that a re-review is advisable and that none is recommended: build-auto's section; noted for the lead.
- (auditor) DW-556 is still `open` in the ledger: the lead's adjudication gate.

Review pass of rework 2 (implement stage, 2026-12-10; layers: blind-hunter, edge-case-hunter, verification-gap, intent-alignment). Each item: severity / fix-risk / footprint, then its disposition (Rule 15).

Open (HIGH; found by running `bash demo/tests/all.sh stack.test.sh all` on the tree):
- [x] [Review][Patch] The IRIS BI user portal's own broker POSTs are refused by the allow-list, which knows only the dashboards' states: `stack.test.sh all` gives 28 PASS of 30, and the `gate.spec.mjs` test "the IRIS BI user portal opens through the proxy ..." fails with `POST /csp/sc/%25CSP.Broker.cls 404 refused` (two runs; the portal page's own requests are refused, so the portal loads with errors) [demo/caddy/broker-states.caddy; demo/broker-states.json; demo/tests/stack.test.sh] -- high / med (further recorded kinds, the same method as the dashboards') / in-story. Fix: on a throwaway stack, record the portal's broker bodies the way the dashboards' were (the portal's load, in 10 or more fresh sessions, cold and warm, plus the clicks that the portal's own list of dashboards offers; the portal paths that the proxy passes are only those it already passes), add them as kinds of the states file with the same checks (digest pins, changed samples, the element changes where the state has a list), regenerate the snippet, and make `stack.test.sh all` 30 PASS again with the portal test passing. If a portal request holds a part that a visitor's input fills and that no rule can pin, stop and report it with counts and kinds (do not widen the allow-list). Update the counts in `expected-totals.txt`, E-258, E-261 and E-262, and this item's Done line, and write the `mutation:` lines.
  - Done: the portal's own broker requests are 9 further kinds of `demo/broker-states.json` (5 refreshes of its panels, 1 of its folder list, 3 calls: an item's details, adding and removing a favorite), so the file has 19 kinds; `demo/broker-states.py` has two more slots (the portal's 107-character event token and a 43-character token), the snippet is regenerated, and the tier-1 test pins each portal kind by digest. Recorded on a throwaway stack with the dashboards' method (cold and warm loads, then clicks): 20 sessions, 979 bodies of the 9 kinds (a cold load and a warm one, then 40 clicks each). The parts that differ per session are tokens and counters; the folder category (5), the view (2), the item selected (8 and none), the panels' modes and the item named by a call (8) are lists of recorded values. 254 of the 979 bodies carry text typed into the portal's search box, a part that a visitor's input fills: the rule pins it to its empty value, so such a body is refused (404 `refused`; measured: the search filters the list in the page with no request, and the next request that carries the page's state is refused until the box is empty). The other 725 pass, and 12 further sessions (605 posts, no search text) answered 200 each through the rule; each of the 32 sessions passes a rule built from the other 31 (1,330 bodies). Opening the portal's 8 items made 0 refused broker posts. `ci/tests/demo-broker-query.test.sh` 141 PASS (2,076 to 2,080 changed samples for each of 5 seeds and 57,897 element changes, every value of each of 45 lists, the search box, every slot with a bad character inside); `proxy.test.sh` 740 PASS (19 samples and 2,077 changed samples); `capacity.test.sh render` 9; `superset.test.sh report` 40; `stack.test.sh all` 30 PASS with the portal test passing (two runs failed its restart spec, a timing flake while other lanes' stacks ran; a direct run and a later run through `all.sh` passed 30 of 30). `expected-totals.txt`, E-258, E-261 and E-262 carry the counts. The search box's pin and the 107-character token are in the frontmatter ledger.

Code review 3 (rework re-review 2), 2026-12-12 (full tier; layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, plus a fifth read of the instance's viewer, broker and query classes in `irislib`; diff is the rework, `858f9024..HEAD`). No HIGH; the story closes.

Security question settled (DW-74 / DW-592). A source read of `%CSP.Broker`, `%ZEN.Controller`/`%ZEN.Generator` (the page serializer), `%DeepSee.Component.pivotTable` and `%DeepSee.UserPortal.Home`/`DashboardViewer` shows a body matching the allow-list cannot make the instance run a query other than the dashboards' own: WEVENT is per-session-encrypted and encodes only `page.dispatcher` (InvokeClassMethod/InvokeInstanceMethod), so the real target is the pinned `WARG_1`/`WARG_2`; the only query-shaping properties that land in a slot (`mdx`, `currentQueryText`, `resolvedQueryText`) are ZENENCRYPT under the session key and `%DrawHTML` overwrites `mdx` from the pinned `userMDX`; there is no encryption oracle; the four class methods re-open the dashboards' own cached query by the pinned `(cube, queryKey)` and only read; the one reachable write is `AddFavorite`/`RemoveFavorite` on 8 pinned items. DW-592 closed `wontfix-theoretical`.

Patched in this review (tier-1 only; no Caddyfile/snippet/JSON change; count unchanged at 141 PASS, 0 FAIL; F-14 re-run below):
- [x] [Review][Patch] `ci/tests/demo-broker-query.test.sh` re-ties the rule to the source: each of the six url-encoded `userMDX` values of `src/OcuDocket/BI/Dashboards.cls` is now asserted to be a literal of exactly one refresh kind (the rework had dropped the tie, leaving only the five cube names and the widget count; a changed `userMDX` kept tier-1 green while the live widget would answer 404) -- med / low / in-story (Rule 19 falsifiability). Found by blind-hunter, edge-case-hunter and verification-gap.
- [x] [Review][Patch] `ci/tests/demo-broker-query.test.sh` slot char-set check now also inserts a percent sign and a plus inside each slot at an accepted length (the inside-char set omitted `%`, so widening a slot to allow `%` passed every tier-1 and Docker test) -- med / low / in-story (Rule 19). Found by verification-gap.

Filed with an owner (non-blocking):
- DW-640 (escalated owner=burndown, MED): the allow-list is pinned to the English page-state literals; a non-English browser breaks every dashboard/portal broker POST (fails closed). Found by blind-hunter and edge-case-hunter.
- DW-641 (escalated owner=burndown, MED): the allow-list passes `AddFavorite`/`RemoveFavorite` -- a persistent write through the proxy (bounded to 8 pinned items, shared account, reset often). Found by blind-hunter, confirmed by the source read.
- DW-642 (escalated owner=burndown, MED): no outside-check door for the broker allow-list (DW-393 added `chart-other` for Superset; the broker rule has no counterpart). Found by blind-hunter.
- DW-595 (escalated owner=burndown, MED): the search-box-pinned-empty facts confirmed (254/979 bodies carry text; after a search the portal's category/refresh answer 404 until empty). Owner's decision sheet.
- DW-556 (open, lead adjudicates): settled for the dashboards' clicks (dashboard.spec.mjs clicks every widget, capacity.test.sh render asserts no refused post); NOT settled for pivot sort/page/cancel states or the portal's clicks (no committed browser test; only the uncommitted recording; not in E-263's live smoke). Found by edge-case-hunter and blind-hunter.
- DW-592 `wontfix-theoretical`; DW-593, DW-594 `wontfix-accepted`; DW-643 (superset.spec Refresh-wait false-red nit), DW-644 (broker-states.py dead code / no committed recorder or provenance) LOW `wontfix-accepted`.

Checklist confirmations:
- The generated snippet is in sync with `demo/broker-states.py` and the Caddyfile imports it once; a stale snippet fails `demo-broker-query.test.sh` (lines 54-57).
- Fix Pack CR2-FP1 (DW-555 Refresh check): the assertion falsifies (`mutation:` Refresh click -> hover). The new wait carries a false-red robustness nit only (DW-643), never a false green.
- Fix Pack CR2-FP2: E-260's `update` (14) and `update-drop` (18) figures agree with `expected-totals.txt` and the test files.
- Tier-1 re-run (0 FAIL each): demo-broker-query 141, demo-burndown-files 30, demo-burndown-run 20, demo-superset-queries 33, demo-superset-pass-list 31, demo-superset-files 125, demo-files 625, addendum 139, tier-checks 85. F-14: `python-unit` 1109 PASS; `static-checks` 45 PASS, 0 FAIL.
- [x] [CI] DW-666: on the hosted Linux runner (run 49051474980, job static) six tier-1 files fail: `demo-deploy`, `-update`, `-checks`, `-dataset`, `-detached` and `-superset` (210 FAIL lines). The fake `ssh` in `ci/tests/demo-deploy-lib.sh` (L35-46) drops one word per option, but rsync 3.2.x on Linux calls the remote shell as `ssh -l <user> <host> rsync --server ...`, so `<user>` is taken as the host and the real host name runs as the command (`/bin/sh: 1: host.test: not found`, rsync code 127); macOS's openrsync passes `user@host` and hides it. The fix: the fake `ssh` skips `-l` and `-p` together with their values, as it does `-o` and `-i`; the CALLS log keeps the call as given. Prove the six files pass on Linux (an `ubuntu:24.04` container with rsync 3.2.x, started and taken down by this pass) and on macOS. (DW-667's ci.yml split is the next item.)
- [x] [CI] DW-667 (Planner ruling 2026-12-13, approved): the hosted static job passed its 45-minute limit because Epic 18's demo tier-1 files ran in it (1,553 s of 2,667 s; run 49051474980). Split them into a job of their own in `.github/workflows/ci.yml`, `demo-tier1`, placed after `static`: `runs-on: ubuntu-24.04`, a checkout with `persist-credentials: false` pinned as the others are, only the setup the demo files need, and `timeout-minutes: 49` with its basis as a comment: Story 3.5's rule on the hosted 1,553 s (25.9 min): slow = 25.9 + 8.25 = 34.1; the greater of 34.1 x 35/24.5 = 48.8 and 34.1 + 10.5 = 44.6, rounded up = 49. `static` keeps `timeout-minutes: 45` and its comment, and no longer runs `ci/tests/demo-*.test.sh`. One list decides which job runs which file (for example a small `ci/tier1-files.sh static|demo` that both jobs' loops call), and a check in `ci/tests/package-files.test.sh` proves every `ci/tests/*.test.sh` is run by exactly one of the two jobs (none dropped, none twice), with a mutation for each direction. Update the workflow pins in `package-files.test.sh` (the job list and the new job's timeout from the rule). Nothing else in ci.yml changes.
  - Done (DW-666): the fake `ssh` of `ci/tests/demo-deploy-lib.sh` and of `demo/tests/deploy.test.sh` (the only two in the demo tier-1 libs and tests; `demo-host-check-lib.sh` and `demo-outside-lib.sh` have none) now skip `-l` and `-p` with their values, as `-o` and `-i`; the CALLS log keeps the call as given. `ci/tests/demo-deploy-checks.test.sh` has three new cases (a `-l <user> <host>` call, its log line, a `user@host` call), so the macOS run can go red on the Linux form. Linux proof in an `ubuntu:24.04` container with rsync 3.2.8, Python 3.12.3, git 2.43.0 (started with `--init`, removed afterwards): before the fix the six files failed (`host.test: not found`, rsync code 127: demo-deploy 58 FAIL, demo-deploy-update 67, demo-deploy-superset 6, demo-deploy-dataset 26, demo-deploy-checks 27, demo-deploy-detached 19 FAIL and a timeout at 180 s); after it 0 FAIL each (105, 117, 31, 27, 53, 28 PASS). macOS: the same six, 0 FAIL each; `bash demo/tests/deploy.test.sh update` 14 PASS.
  - Done (DW-667): new job `demo-tier1` after `static` in `.github/workflows/ci.yml` (`timeout-minutes: 49` with the rule's basis as a comment; checkout pinned as the others with `persist-credentials: false`; `actions/setup-node` at 26.13.1 without a cache, because the demo files use Node only for `node --check` and no `web/node_modules`; no package install). `ci/tier1-files.sh static|demo` is the one list (49 and 25 files); both jobs read it into `files` (`files=$(bash ci/tier1-files.sh <list>) && [ -n "$files" ] || exit 1`, so a failed or empty list stops the step instead of running nothing) and loop over `$files`; `static` keeps 45 minutes. `ci/tests/package-files.test.sh` pins the job list, the timeout from the rule (computed from 1,553 s), the two loops, the Node setup and the one-job-per-file check, with 16 mutants of the lists and of the two jobs' steps (68 PASS in all after the review pass). `ci/linux-static.sh` follows (its two loop lines and its default list); `ci/tests/linux-static.test.sh` copies the list tool into its full-run folder, with a failing `demo-*` test beside the passing one (44 PASS).

  Pass details for the two `[CI]` items above (rework 3, the iteration's whole scope; written by the lead's prompt, binding as part of this spec):
  - **DW-666 scope:** check every fake `ssh` of the demo tier-1 libs and tests for the same parser: `ci/tests/demo-deploy-lib.sh` (L35-46) and the fake `ssh` of `demo/tests/deploy.test.sh` (L139-148, a Docker-tier file that parses the same way); `demo-host-check-lib.sh` and `demo-outside-lib.sh` have none (grep to confirm). Fix each the same way: `-o | -i | -l | -p) shift 2`, every other option alone; the CALLS log line stays the call as given.
  - **Linux proof (DW-666):** an `ubuntu:24.04` container (the image is present), `docker run --rm --name ocd-epic18-linux-<random>`, with rsync 3.2.x, bash, python3, git and whatever else the six files need installed by apt inside it. Mount the worktree read-only and copy it to a folder inside the container (or read-write only if no test writes into the tree). Run the six files before the fix (they must fail as the hosted log shows: `host.test: not found`, rsync code 127: this is the mutation) and after it (0 FAIL each); record the rsync version. `docker ps -a | grep ocd-epic18-linux` prints nothing at the end. Also the six files on macOS, 0 FAIL each. Write a `mutation:` line in `## Verification`.
  - **DW-667 design (U-221 family; Planner ruling 2026-12-13):** new job `demo-tier1` right after `static`: `runs-on: ubuntu-24.04`; `actions/checkout` pinned by the same full SHA as the other jobs, `persist-credentials: false`; only the setup the demo tier-1 files need (find out: if none needs node or `web/node_modules`, add no node setup); `timeout-minutes: 49` with this comment beside it: Story 3.5's rule on the hosted 1,553 s (25.9 min) the demo tier-1 files took inside `static` on run 49051474980: slow = 25.9 + 8.25 = 34.1; the greater of 34.1 x 35/24.5 = 48.8 and 34.1 + 10.5 = 44.6, rounded up = 49. `static` keeps `timeout-minutes: 45` and its comment and no longer runs `ci/tests/demo-*.test.sh`.
  - **One list:** a new `ci/tier1-files.sh static|demo` prints the `ci/tests/*.test.sh` files of that job, one per line, sorted (`demo` is `ci/tests/demo-*.test.sh`; `static` is every other `ci/tests/*.test.sh`); any other argument is a usage error (exit 2). Both jobs' loops read it (`for test in $(bash ci/tier1-files.sh static)`, and the same with `demo`), keeping the `== $test` echo and the `status` pattern.
  - **Pins in `ci/tests/package-files.test.sh`:** the job-list pin includes `demo-tier1` after `static`; `demo-tier1`'s timeout is pinned to the rule's value computed in the test the way the file computes tier 3's (from 1,553 s, + 8.25, the greater of x 35/24.5 and + 10.5, rounded up); one check that every `ci/tests/*.test.sh` is run by exactly one of the two jobs: the two lists of `ci/tier1-files.sh` together equal `ls ci/tests/*.test.sh`, share no file, `ci.yml`'s `static` and `demo-tier1` tier-1 steps call it with `static` and `demo`, and no other step loops over `ci/tests`. Demonstrate a mutation in each direction (a file dropped from both lists; a file in both) and one where a job's step stops calling the list; write the `mutation:` lines. The existing pins that name the old loop (`package-files.test.sh` L506-511) change with it.
  - **Decided in-stage (a consequence, not new scope):** `ci/linux-static.sh` holds the static job's `run:` lines and `ci/tests/linux-static.test.sh` compares them to `ci.yml`; changing the static loop makes that test red unless `ci/linux-static.sh` follows (its loop line, and its default tier-1 list, which is the static list from `ci/tier1-files.sh static`; `--tests <glob>` keeps narrowing). Footprint extension, reported: `ci/linux-static.sh` and, if its pins need it, `ci/tests/linux-static.test.sh`. Nothing else in `ci.yml` changes; run `ruby -ryaml -e 'YAML.load_file(".github/workflows/ci.yml")'`.
  - **Files outside `demo/` approved for this item only:** `.github/workflows/ci.yml`, `ci/tier1-files.sh` (new), `ci/tests/package-files.test.sh`, plus the decided consequence above.
  - **Checks:** `bash ci/static-checks.sh`; `bash ci/tests/package-files.test.sh`; `bash ci/tests/python-unit.test.sh`; `bash ci/tests/linux-static.test.sh`; the six demo-deploy files and every other `ci/tests/demo-*.test.sh` the change touches, on macOS, 0 FAIL each; `bash demo/tests/deploy.test.sh update` if the fake there changes. Temporary files only under `<tmp>/claude-501/s/251290080426/scratchpad/` with names beginning `e18-`.

Code review 4 (rework re-review 3, the last), 2026-12-13 (full tier; layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; the diff is the rework, `5bfa37aa..HEAD`). No HIGH; the story closes.

Checklist confirmations:
- DW-666 fixed. Both fakes (`ci/tests/demo-deploy-lib.sh`, `demo/tests/deploy.test.sh`) skip `-l` and `-p` with their values. The CALLS line is written before the parse, so it keeps the call as given. The `sshshape` case goes red on macOS with the old parser (demonstrated: 1 FAIL, tree restored). No other fake parses ssh options: the swap-in fakes of `demo-deploy-update` and `demo-deploy-detached` hand off to `$fake/ssh`, and `demo-host-check-lib.sh` and `demo-outside-lib.sh` have no ssh or rsync. Linux spot check in an `ubuntu:24.04` container (rsync 3.2.8, removed afterwards): `demo-deploy-checks` 53 PASS and `demo-deploy` 105 PASS, 0 FAIL each.
- DW-667 holds, with the gaps below patched:
  - (a) A file dropped from both lists or in both goes red. A second loop step in `demo-tier1`, or another job that calls the list, went green; now red.
  - (b) A failed or empty list stops each step. `exit "$status"` of `demo-tier1` was unpinned; now pinned.
  - (c) Both actions of `demo-tier1` are pinned by the full SHA the other jobs use, with `persist-credentials: false`.
  - (d) Node is kept: `demo-files`, `demo-superset-files` and `demo-route-files` run `node --check` when node is present.
  - (e) `ci/linux-static.sh` still matches `static` line for line (its run-lines pin). No release check expects a local mirror of `demo-tier1`. Its usage text now says the deploy files skip in the image.
  - (f) Nothing else broke: `package-files` 71 PASS, `linux-static` 44, `tier-checks` 85. The only other reader of `ci.yml`'s pins, `demo-outside-check`, reads the checkout SHA, which is unchanged.

Patched in this review:
- [x] [Review][Patch] The one-job-per-file check let a file run twice. It did not look at the other steps of `demo-tier1` (a second step looping over `ci/tests/*.test.sh` passed), and it looked for `ci/tests` but not `ci/tier1-files.sh` in other jobs [ci/tests/package-files.test.sh workflow_check] -- med / low / in-story. Found by all four layers.
  - Fix: the run lines of `demo-tier1` must be exactly its loop, and a step of another job that calls `ci/tier1-files.sh` is flagged. A second step in `static` was already red through `ci/tests/linux-static.test.sh` (`run-lines`, demonstrated).
  - Mutants: a second loop step in `demo-tier1`; another job calling the demo list.
- [x] [Review][Patch] Nothing pinned `exit "$status"` in the `demo-tier1` step. Without it the job passes with failing demo tests [ci/tests/package-files.test.sh] -- med / low / in-story (Rule 19). Found by verification-gap and blind-hunter. Fix: the exact run-lines pin above. Mutant: the loop without its exit status.
- [x] [Review][Patch] The usage text of `ci/linux-static.sh` says the demo files run there. The image has no rsync, so the six demo-deploy files print SKIP and pass unchecked [ci/linux-static.sh usage] -- low / low / in-story. Found by blind-hunter. Fix: the usage text says so.
- [x] [Review][Patch] Rule 19: four existing pins had no `mutation:` line. They cover the CALLS log as given, the checkout of `demo-tier1`, demo files routed into the static list and the argument-count guard of `ci/tier1-files.sh` -- low / low. Each was demonstrated, and its line is under `## Verification`.

Rejected (Rule 15 at emission; no ledger entry):
- The fake ssh loops when `-l` or `-p` is its last word (edge-case-hunter). `wontfix-theoretical`: every caller (deploy.sh, rsync) puts the host after the options. It would be real only for a caller that ends on an option word, which `-o` and `-i` already allowed.
- `lists_mutant` writes to an empty path if `mktemp` fails (edge-case-hunter). False: the copies and the edit then fail, and the mutant reports FAIL. It never passes falsely.
- The unquoted `$files` splits a name with a blank or glob characters (edge-case-hunter). Low and unlikely: the repository controls the names, and a split name fails loudly.
- The local mirror's demo run has `web/node_modules` and Chromium that `demo-tier1` lacks (edge-case-hunter). False: no demo tier-1 file reads `web/node_modules` or runs Chromium. The only hit is a text check of `playwright.config.mjs`.
- `--tests <glob>` replaces the static list, and `[a-m]` takes in demo files (blind-hunter). False as a defect: the usage text says the step runs "only the tier 1 shell tests that the glob matches", so the caller picks the files.
- The 13 static files the cancelled hosted run never reached, and the time of `static` after the split, are unproven on Linux (blind-hunter). Not a defect of this diff: the next hosted run measures them, as the Auto Run Result says for `demo-tier1`.
- The after-fix Linux times of the six deploy files are not recorded (blind-hunter). The fix would be a spec edit, and the Planner fixed the basis. This pass's spot check timed two of them: `demo-deploy-checks` 14 s, `demo-deploy` 12 s.
- An empty list exits 1 with no message (blind-hunter). Low: it needs `ci/tests` to hold no matching file, and a message would change three pinned copies of the line.
- The pass details' loop form and "no node setup" differ from the code (blind-hunter, acceptance-auditor). The fix would be a spec edit. Both are recorded as decided in-stage: the loop form is stricter (a failed list stops the step), and item (d) keeps Node because three demo files run `node --check`.
- The name of the static tier-1 step changed although nothing else in `ci.yml` was to change (acceptance-auditor). False as a defect: the name follows the approved loop change, and the old name would misstate the step.
- The `user@host` case passes before and after the fix (verification-gap). False: it guards the other form, and a parser that took the first word after the options as the user would turn it red.
- No test reaches the `-l` branch of the fake in `demo/tests/deploy.test.sh` (verification-gap). Low: that Docker-tier file runs on macOS only, and the same parse is pinned on the tier-1 fake. Rework 3's own triage rejected it the same way.
- No test runs the shell of the two tier-1 steps (verification-gap). Low: the text is pinned exactly (`static` by `linux-static.test.sh`, `demo-tier1` now by `package-files.test.sh`). Its behavior under `bash -e` follows from that text and was run by hand in rework 3.
- `lists_mutant` names fixed files (verification-gap). It can only go red falsely, never green, as rework 3's triage found.

## Spec Change Log

- 2026-12-13 (lead): rework iteration 3 of 3 after the hosted run of the integrated head (trigger ci, orchestrator ruling): the `[CI]` DW-666 item and the `[CI]` DW-667 job split (Planner ruling 2026-12-13) are the iteration's whole scope.
- 2026-12-10 (lead): rework iteration 2 of 3 after re-review 1 (trigger high): the open DW-74 item (the rest of the viewer's request state) and the two Fix Pack items are the iteration's whole scope.
- 2026-12-10 (lead): rework iteration 1 of 3 after code review 1 (trigger med_first_review + fix_pack): the two unchecked DW-74 items, the eight Fix Pack items, and DW-555 and DW-556 (open, owned by this story) are the iteration's whole scope.
- 2026-12-10 (lead, hold 3 resume): the implement stage 18-11-implement-1 was stopped mid-stage by the owner's hold cap; its tree was saved as a hold patch and restored on resume. The lead verified the restored tree (static checks pass; every `ci/tests/demo-*` file, `addendum` and `tier-checks` 0 FAIL, with one pre-existing timing flake in `demo-deploy-superset` that passed three unchanged reruns; the `(loop)` Docker parts `proxy all`, `superset report`, `superset refusals`, `deploy update-drop`, `update-dataset`, `update` and `host-check running` agree with `expected-totals.txt`) and committed it as the implement result. The `(once)` run of every `all.sh` part is repeated by the lead on the final tree at the smoke.

## Review Triage Log

### 2026-12-13 - Review pass (rework 3; diff against HEAD 5bfa37aa, untracked files included)
- verdicts: 20 findings - high 0, medium 2, low 11, false 4, maybe-false 3
- findings:
  - `[medium]` `[patch]` blind-hunter, edge-case-hunter, verification-gap (one root cause): a failed or empty `ci/tier1-files.sh` made both loops run nothing and the step exit 0 - evidence: a failing `$(...)` in a `for` list is not an error; patched: each step reads the list into `files` and stops on a failure or an empty list (`ci.yml`, `STATIC_RUN_LINES`, the pins), two mutants (the static and the demo step with no stop) -> red
  - `[medium]` `[patch]` verification-gap: the default list of `ci/linux-static.sh` was not pinned - patched: the full-run test holds a failing `demo-*` test beside the passing one; mutation: the default put back to the whole glob -> red (1 FAIL, then the dependent mutant row)
  - `[low]` `[patch]` blind-hunter, edge-case-hunter: no mutants for the Node setup of `demo-tier1`, and an empty demo list went unreported by the lists check - patched: two Node mutants (no setup-node; another version), an empty-list report and a mutant for it
  - `[low]` `[patch]` blind-hunter, edge-case-hunter: `ci/linux-static.sh` does not say how to run the demo files - patched: its usage text names `--step tier1 --tests 'ci/tests/demo-*.test.sh'`
  - `[low]` `[patch]` edge-case-hunter (claim): the Done line said 10 mutants - patched: 16, and the guard recorded
  - `[low]` `[reject]` blind-hunter, edge-case-hunter: the lists mutants name `demo-presses.test.sh` and `addendum.test.sh` - a rename fails loudly with the edit or text mismatch, never green; a derivation costs more than it saves
  - `[low]` `[reject]` blind-hunter: the argument is checked twice in `ci/tier1-files.sh` - cosmetic, no harm
  - `[low]` `[reject]` verification-gap: the fake `ssh` of `demo/tests/deploy.test.sh` (a Docker-tier file called from no `ci/tests` file) has no test of its own - the same parse is pinned on the tier-1 fake; `deploy.test.sh update` 14 PASS is the Docker tier's own run; the log case pins the call-as-given, which moving the log line after the parse would break
  - `[low]` `[reject]` verification-gap: the setup-node pin and the `cp` of the list tool in `full_run` had no `mutation:` line - covered by the mutants above (Node) and by the full-run test failing without the copy
  - `[low]` `[reject]` blind-hunter: the 49-minute timeout rests on a run in which six files failed early and on the 8.25 minutes of a download this job does not make - the Planner's ruling fixed the basis (U-221 family), and a hosted run is the measure; a smaller figure would not be the ruling's
  - `[low]` `[reject]` edge-case-hunter (claim): `demo-tier1` adds Node although the demo files guard `node --check` with `command -v node` - kept on purpose: it keeps the checks the files ran under the static job's pinned Node (decided in-stage; the spec's "no node setup if none needs it" is read as "no setup that no file uses", and the checks use it)
  - `[low]` `[reject]` verification-gap: the demo deploy files exit 0 with SKIP when rsync, python3 or git is missing - the hosted run of 49051474980 ran all six (rsync present, rsync code 127); not a change of this pass
  - `[low]` `[reject]` intent-alignment: a hosted run number is cited in comments - not an internal name; the lead's ruling gives it
  - `[false]` `[reject]` intent-alignment: `.github/workflows/ci.yml` and other `ci/` files are barred by the intent's Never list - the Planner's ruling of 2026-12-13 and the lead's rework 3 prompt approve exactly `.github/workflows/ci.yml`, `ci/tier1-files.sh` and `ci/tests/package-files.test.sh` for this item (a Spec Change Log entry); `ci/linux-static.sh` and `ci/tests/linux-static.test.sh` follow as a decided consequence (footprint extension, reported)
  - `[false]` `[reject]` intent-alignment: no test of a matrix row in this diff - this pass's scope is the two `[CI]` items only
  - `[false]` `[reject]` intent-alignment: the diff implements a CI change that no reading covers - the Spec Change Log entry of rework 3 names it as the iteration's whole scope
  - `[false]` `[reject]` verification-gap: the "logs the call as given" case cannot see the defect - it pins the other half of the item (the log keeps the call as given) and the `-l`/`-p` case is the one that goes red
  - `[maybe-false]` `[reject]` verification-gap: the `demo-tier1` job drops the package install - measured: no demo file needs `web/node_modules`; the hosted run is the check, as the Auto Run Result says
  - `[maybe-false]` `[reject]` edge-case-hunter: two mutants depend on fixed names (above) - same row
  - `[maybe-false]` `[reject]` intent-alignment: public text with a run id - same row

### 2026-12-10 - Review pass (rework 1; diff since dc720ea3)
- verdicts: 25 findings - high 0, medium 4, low 20, false 1, maybe-false 0 (11 patched, 14 rejected)
- findings:
  - `[medium]` `[patch]` (edge) A comment opened by a raw slash and an encoded star (or any raw/encoded mix) before a query passed the rule -- patched: each character of a slash, star or dash opener is read raw or percent-encoded in the Caddyfile; tier-1 now loops every raw/encoded choice (4 FAIL on the old rule); proxy.test.sh has a mixed-form row.
  - `[medium]` `[patch]` (edge, claim) A raw control byte other than the one separator, or an encoded NUL, separated elements without being read as a start -- patched: any raw control byte refuses the body, %00 starts an element; rows in both tests.
  - `[medium]` `[patch]` (blind) An element after `&` was not read as an element start -- patched with the rule above and two tier-1 cases and one Docker row.
  - `[low]` `[patch]` (edge) Mixed raw and encoded openers never tried in the tests -- same patch as the first row.
  - `[low]` `[patch]` (blind) E-261, the Design Notes line and the proxy test's header gave the probe's technique and the bypass forms -- patched: counts and the verdict only.
  - `[low]` `[patch]` (blind) E-261's count of near misses was off -- recounted from the test (128 near misses, 9 request shapes, 163 PASS) and E-261, E-258 and E-262 carry the new counts (proxy.test.sh 757).
  - `[low]` `[patch]` (blind) E-260 said the dataset step does nothing for an unchanged manifest -- reworded: it checks the copy first.
  - `[low]` `[reject]` (blind) The log word after a repair of a same-digest copy is still `dataset same` -- adding a log word is more than a correction and no one reads it for the repair.
  - `[medium]` `[patch]` (blind, verification-gap) DW-555's equality on the refused kinds turned red when the gap is closed -- patched to a subset check and the spec's mutation line updated; the measured gap is in the frontmatter `deferred:` list for the lead and the owner.
  - `[low]` `[reject]` (blind) OCD_DEMO_REFRESH is never set by a runner -- the file is written whenever it is set and the counts are printed; no claim is false.
  - `[low]` `[patch]` (blind, edge, verification-gap) DW-556's evidence rested on a count that could be 0, and one assertion could not fail -- patched: the spec asserts at least one query text is seen and the set-apart scan has no always-true clause; the per-widget counts are recorded (8, 8, 8, 6, 0, 16), and a per-widget assertion is not added because one widget makes no post on the clicks.
  - `[low]` `[reject]` (blind) The veto-window list does not name the new refusals -- the fix is an edit of this build's spec.
  - `[low]` `[patch]` (blind, edge) The window test could leave processes after a hang -- patched with a timeout handler that kills the tool; the 15 s runtime is stated in the header and accepted.
  - `[low]` `[patch]` (blind, verification-gap) Mutation lines missing or partial for the content-type clause, the DW-555 file assertion, the U-58 text -- patched: lines added above; the file assertion states why no mutation turns it red.
  - `[low]` `[reject]` (blind) broker-query.spec.mjs still describes the earlier measurement -- unchanged by the spec ("leave unchanged"); not this pass's diff.
  - `[low]` `[reject]` (edge) dataset.py's folder check does not resolve a link inside the accepted folder -- wontfix-theoretical: it needs a link planted in the deploy user's own tree.
  - `[low]` `[reject]` (edge) A failed fetch into a same-digest copy may leave it more broken -- that copy had already failed its check, so it was unusable before.
  - `[low]` `[reject]` (edge) The Refresh measurement waits a fixed 2 s after networkidle -- a longer wait only counts more refused requests of the same three kinds; low.
  - `[low]` `[reject]` (edge) The time-out handler of the window test -- duplicate of the patched row above.
  - `[false]` `[reject]` (verification-gap) The slow-body row on the broker sends a type the rule refuses, so it no longer shows a cut -- the body clause comes first and the row is cut at 10 s (PASS), which is pinned by the clause-order case.
  - `[low]` `[reject]` (verification-gap) Go regexps are exercised only by the Docker rows -- the new Docker rows cover the mixed, control-byte, NUL and parameter-separator forms (4 FAIL on the old rule).
  - `[low]` `[reject]` (verification-gap) Several tier-1 near-miss bodies are built by slicing `other` -- the slice is of a text that the test pins to start with SELECT%20.
  - `[low]` `[reject]` (verification-gap) The stand-in negatives are anchored by positive rows in the same run -- stated, no change.
  - `[low]` `[reject]` (verification-gap) The 5/10/15 s window test is timing-bound -- a false red only under load; accepted (2 s slack).
  - `[low]` `[reject]` (verification-gap) `diedfollow` sleeps a fixed 0.5 s before the kill -- a timeout leaves it red, never falsely green.
  - (intent-alignment) descriptive only: the diff implements a deny-list reading of the broker rule with the dashboards' bodies measured in a browser; the instance-side verdict rests on the scratchpad probe, by design (U-58).

## Design Notes

**Governing ADs:** AD-24 (proxy, pass-list, pages, host check, daily install, `demo/` only); AD-16 (the shared account and the token, DW-95 and DW-74); AD-12 (restore and the daily install's new volume, DW-332 and DW-333); AD-22 and AD-23 (tiers and `ci/stack.sh` stacks). AD-24 already says that a query other than the report's own answers 404 at the proxy. DW-393 makes that true. Its sentence about Superset's 403 now describes only the second layer behind the proxy, which `bi.sh` keeps pinned. No AD changes.

**Ledger inbox (all addressed; none declined):**
- DW-393: matrix rows 1-2, AC 1, the `chart-other` door.
- DW-394: row 3, AC 2.
- DW-395: rows 4-6, AC 3.
- DW-81: rows 7-8, AC 4.
- DW-95: row 9, AC 5 (fixed rather than scoped: about 20 lines, measured feasible).
- DW-332: rows 10-11, AC 6.
- DW-333: rows 12-13, AC 7. The dropped-session proof is local only, as the charter allows.
- DW-74: the DW-74 task, AC 8.
- DW-82: the `all.sh` task, AC 9. `.github/workflows/ci.yml` is not this epic's and the hosted-run budget is nearly spent, so DW-82 gets a recorded local run, not a CI job. `bash demo/tests/all.sh` is the single command the release procedure (Epic 30) names, with its totals in `demo/tests/expected-totals.txt`. Agents run it part by part (`all.sh <file> <part>`) to stay inside one call.

**Decided in-stage:**
- DW-393 is enforced at the proxy, not through Superset's role. A role cannot tell one query on a dataset from another, and `superset/` is out of the footprint. The requests are matched as recorded text: a client that re-serializes the same JSON is refused, which is the safe side. Ids are literals; if the lead's live run shows other ids, that is a rework of the JSON file and the rule, not a looser pattern.
- DW-394: names that are only a hash are listed exactly. Only stemmed names keep the hash variable, so a rebuilt entry of the same name still passes.
- DW-395: the time limit is Caddy's server `read_body` (one setting covers every passed POST path; measured not to cut slow answers). The caps use one sizing rule, at least four times the largest measured body, which is the rule Story 18.10 used.
- DW-95: `nc` with the request on stdin, rather than scoping AC 7. Busybox `nc` is in the image, and the change is small.
- DW-332: the digest is of the manifest file's bytes. The legacy copy seeds the first per-digest copy, so the first update after this story downloads nothing.
- DW-333: one detached runner per update. The local sync goes to a staging folder, so a drop before the runner starts leaves the live tree untouched. Exit 2 means the session dropped and the update goes on.
- DW-74: the committed `broker-query.spec.mjs` stays as it is (a measurement, not a check). The settling probe lives only in the scratchpad.
- DW-74 (rework 2): the broker rule is an allow-list over the whole request state, not over the query texts. It passes only with no query string, the content type exactly `application/x-www-form-urlencoded` (a charset, a list of types or another case is refused) and a body that equals one of the 10 states in `demo/broker-states.json` (4 calls and 6 refreshes, one for each widget; the dashboards define no filter, restriction or KPI, so no state holds one). The body clause is evaluated first, so every refusal has read the body. Each part of a state is a recorded value, except the parts that are session tokens, counters, numbers or a widget's progress message (a list of the five messages the viewer's script shows): those are allowed by their shape and length. The file is built from recordings of the dashboards in a browser (10 sessions, 497 bodies, cold and warm caches, clicks in every widget) and `ci/tests/demo-broker-query.test.sh` pins each kind's recorded values by digest, so a widened value fails there. Probe on a throwaway stack: with the earlier rule 2 of 8 variants ran something no dashboard sends; with this one 0 of 5 ran, the unchanged request answered 200. Verdict `refused`. Residual: the one slot that names the page method to run cannot be pinned by the proxy (it is a session token); the rest of the body must still be a recorded state.
- DW-74 (review pass of rework 2): the IRIS BI user portal's own requests are 9 more kinds of the same file (19 kinds in all), recorded and checked as the dashboards' were (20 sessions, 979 bodies, 12 further sessions of 605 posts all answered 200, each of the 32 sessions passing a rule built from the other 31). The portal's page state also holds the text of its search box, which a visitor's input fills; the rule pins it to empty, so the next request that carries the page's state after a search is refused until the box is empty (254 of the 979 recorded bodies; the 725 others pass). Decided in-stage: pinning to the recorded empty value, not a free slot, keeps the allow-list from widening; the loss is that the portal's category and refresh controls stop working while the search box holds text. The session token is 128 characters in the dashboards' states and 107 in the portal's.
- DW-556: 58 broker POSTs of `dashboard.spec.mjs` (12 at load, 46 after clicks in the six widgets) all answered 200 through the rule, none with a query string, all with the form content type; 6 bodies hold one of the six texts, each once and set apart by `%01` on both sides (0 at the end of a value, 0 twice in one body); the clicks made 8, 8, 8, 6, 0 and 16 broker posts in the six widgets, so a click in one widget makes none and the spec asserts the total, not each widget. 53 recorded bodies from a separate probe run, read offline, all pass (12 hold a text, each once, set apart). The allow-list of rework 2 passes all 58 (and 58 of 58 of a fresh session) and every body of the 10 recorded sessions.
- DW-555: Refresh dashboard makes 9 requests (5 chart data, 3 chart reads by number, 1 event log) and the proxy refuses all 9; it asks for 0 files the page had not loaded; the dashboard menu and the 3 chart menus make 0 requests. Measured gap: after Refresh dashboard the three charts show a data error until the page is reloaded. The recorded requests and the pass-list are not extended: a chart read by number is outside the report's three reads, and passing it is a change of the proxy's exposure for the lead and the owner to decide. With the wait on each answer (rework 2) the counts are the same (9 requests, 9 refused, 0 new files; the menus 0 requests, 0 refused).
- Fix Pack: the three "stand-in never answered a complete request" rows could not fail (a body that stops arriving cannot make the stand-in answer in full) and are dropped; the three `slow-body` rows pin the 10 s cut. A copy of an unchanged manifest is checked on every update, and fetched into when its check fails.

**Veto-window items (working default applied):**
1. The new proxy refusals (chart-data body rule, static list, caps, body time limit) are security posture. The orchestrator ruled them on 2026-12-06.
2. A DW-74 broker refusal, if the probe runs, follows the epic's own wording ("refuse it at the proxy").
3. New public text: the check name `chart-other`, the log words `dataset same|changed` and `unfinished`, and the addendum rows.

**Rule 2 (extend, don't copy):**
- `dataset_copy` and `dataset_sha12` exist in both `demo/host-check.sh` and `demo/deploy-host.sh` because the two are standalone host scripts that share no file: each runs alone on the host (the host check from cron, the deploy script from `deploy.sh`). Both name the same folder (`demo/dataset/<id>.<sha12>`) and `ci/tests/demo-host-check-install.test.sh` and `demo-deploy-dataset.test.sh` pin each on its own.
- `slow-body.py` loads `open_gate` from `outside-check.py`.
- `update-run` reuses the step functions, `update_restore` and the `nohup` holder pattern.
- The dataset step reuses `step_dataset` and `dataset.py`.
- The chart-data rule reuses `request_body` and `(refuse)`.
- `all.sh` reuses each test's own parts.
- The tier-1 tests reuse `demo-deploy-lib.sh`, `demo-host-check-lib.sh` and `demo-outside-lib.sh`.

**Integration ACs, Consumed-by / Consumes:**
- Consumes: 18.10's Superset passes and `superset.spec.mjs`; 18.8's `update` path; 18.4's host check; 18.6 and 18.9's outside check; `ci/stack.sh up --bi`.
- Integration ACs:
  - `outside-check.py` (consumer) reads `demo/superset-queries.json` and produces `PASS superset` against the real proxy and Superset (`superset.test.sh report`);
  - `deploy.sh` (consumer) follows the detached runner and produces a finished update on the local stand-in host (`deploy.test.sh update-drop`).
- Consumed-by:
  - Epic 30: the release deploy through `update`, and `all.sh` named by the release procedure;
  - `.github/workflows/demo-check.yml`, the outside check every 15 minutes.

### 2026-12-10 - Review pass (rework 2; diff against HEAD 858f9024, untracked files included)
- verdicts: 22 findings - high 1, medium 2, low 16, false 2, maybe-false 1 (8 patched, 14 not patched)
- findings:
  - `[low]` `patch` (blind) the DW-74 item's U-58 claim and the frontmatter ledger entry on the event token named how a visitor could use another page method -- reworded to what is matched (shape, not value), the detail stays with the lead.
  - `[low]` `patch` (blind) the tier-1 header said six cubes, the assertion five -- header now says five cubes used by six widgets.
  - `[low]` `reject` (blind) E-261 compares a probe of 8 variants on the earlier rule with 5 on the new one -- the probe is not committed and cannot be re-run in this pass; the allow-list is pinned by over 2,000 changed samples per seed, so the comparison is a record, not the evidence.
  - `[low]` `patch` (blind) E-258's cap sentence said "smallest power of two" but the broker's 64 KiB is not the smallest for 8,190 bytes -- reworded to "at least 4 times the largest body" (the wording pre-dates this pass).
  - `[low]` `defer` (blind, edge, verification-gap: one root cause) `capacity-test.py busy` and `release-test.py` post non-state bodies to the broker and now get the proxy's refusal -- ledger entry in the frontmatter (low, not a verdict).
  - `[low]` `reject` (blind, edge: one root cause) `superset.spec.mjs` counts an answer to a request made before the counter reset -- the page is idle at the reset (networkidle just before), and a miscount fails loudly by timeout, never passes wrongly.
  - `[low]` `reject` (blind) `dashboard.spec.mjs` still asserts the six query texts sit as whole elements -- the assertion stays true and costs nothing; it no longer pins the proxy.
  - `[false]` `reject` (blind) the `demo-deploy-lib.sh` change has no matching test runs -- `demo-deploy-update` 117, `demo-deploy-detached` 28, `demo-deploy-dataset` 27 and the other deploy files were run on the final tree.
  - `[low]` `reject` (blind, edge: one root cause) the recorded values (widget numbers, cube hashes, page-state constant) are not tied to `Dashboards.cls` -- reopen_if: a dashboard or cube definition changes; the lead's live `dashboard.spec.mjs` run (E-263) is the check.
  - `[low]` `patch` (blind) a failed helper step at the top of `proxy.test.sh` is not caught -- it now stops with one FAIL line.
  - `[false]` `reject` (blind) the spec says `done` with a follow-up review recommended -- that is the skill's own contract.
  - `[high]` `patch` (edge) the IRIS BI user portal's broker POSTs are not among the dashboards' states and answer 404 `refused` (`gate.spec.mjs`, `stack.test.sh all` 28 PASS of 30, two runs) -- confirmed by running the Docker part; fixed by a fresh implementation subagent: 9 more kinds recorded on a throwaway stack, `stack.test.sh all` 30 PASS (see the item under Review Findings).
  - `[low]` `reject` (edge) a change that passes under 1 to 4 of 5 seeds is tolerated -- it is a digit of a slot standing in for a removed character, counted and named in the row.
  - `[maybe-false]` `defer` (edge) Firefox visitors may send different literals or a charset -- already DW-574 (escalated, owner burndown).
  - `[low]` `reject` (edge) the spec says the generator writes the snippet but its command prints it -- the E-261 text says "written into" by running it; no test or reader is misled.
  - `[medium]` `patch` (verification-gap) the tier-1 query-string and content-type rows ran a hand-written conjunction and could not fail -- `passes()` now reads the two clauses from the snippet and runs them; mutation under Verification.
  - `[low]` `patch` (verification-gap) the menus "refused nothing" assertion has no mutation of its own -- a line says no mutation of the code under test turns it red apart from the `asked` check, and it stays as the Fix Pack's item.
  - `[medium]` `patch` (verification-gap) a list of cubes was pinned only by a digest -- changed samples now put a cube the dashboards do not use and one cube's name with another's number into each list (8 changes per seed); mutation under Verification.

## Verification

**Commands** (from the worktree, `TMPDIR` set to the session scratchpad, each `timeout: 600000`, one per call):
- `bash ci/tests/demo-superset-queries.test.sh` -- 0 FAIL (loop)
- `bash ci/tests/demo-superset-pass-list.test.sh` and `bash ci/tests/demo-superset-files.test.sh` -- 0 FAIL (loop)
- `bash ci/tests/demo-burndown-files.test.sh` -- 0 FAIL (loop)
- `bash ci/tests/demo-host-check.test.sh` -- 0 FAIL (loop)
- `bash ci/tests/demo-deploy-dataset.test.sh` and `bash ci/tests/demo-deploy-detached.test.sh` -- 0 FAIL (loop)
- `bash ci/tests/demo-deploy-update.test.sh`, `bash ci/tests/demo-deploy.test.sh`, `bash ci/tests/demo-host-check-install.test.sh` and `bash ci/tests/demo-dataset.test.sh` -- 0 FAIL (loop)
- `bash ci/tests/demo-outside-check.test.sh` and `bash ci/tests/demo-capacity-test.test.sh` -- 0 FAIL (loop)
- `bash demo/tests/proxy.test.sh` -- 0 FAIL (loop)
- `bash demo/tests/superset.test.sh report`, then `refusals` -- 0 FAIL each (loop)
- `bash demo/tests/deploy.test.sh update-drop`, then `update-dataset`, then `update` -- 0 FAIL each (loop)
- `bash demo/tests/host-check.test.sh running` -- 0 FAIL (loop)
- Every remaining `ci/tests/demo-*.test.sh` file and `bash ci/tests/addendum.test.sh`, `bash ci/tests/tier-checks.test.sh`, `bash ci/tests/demo-files.test.sh` -- 0 FAIL each, one file per call (once)
- `bash demo/tests/all.sh --list`, then `bash demo/tests/all.sh <file> <part>` for every listed part, one part per call -- each agrees with `expected-totals.txt`. The per-part results are DW-82's recorded run (once).

**Mutations** (Rule 19; each applied, observed red, reverted so the tree is byte-identical):
- DW-393: `mutation: the first @recorded alternative of the chart-data rule widened to ^.*$ -> ci/tests/demo-superset-queries.test.sh red (7 FAIL); demo/tests/superset.test.sh refusals red (12 FAIL: column-only, no-query-string and chart-other answer 200, the nine old cases answer Superset's 403)`
- DW-393: `mutation: the recorded body posted with a space added (outside-check.py) -> ci/tests/demo-outside-check.test.sh red (18 FAIL); chart-other removed from SUPERSET_DOORS -> red (16 FAIL); the picked-supplier body posted with a space added (capacity-test.py) -> ci/tests/demo-capacity-test.test.sh red (3 FAIL)`
- DW-394: `mutation: the 31de3dd70d56adf8a1ad chunk alternative widened to [0-9a-f]{20} -> ci/tests/demo-superset-pass-list.test.sh red (3 FAIL); demo/tests/superset.test.sh report red (1 FAIL: the unlisted chunk answers 200)`
- DW-395: `mutation: servers { timeouts { read_body 10s } } removed -> ci/tests/demo-burndown-files.test.sh red (2 FAIL); demo/tests/proxy.test.sh red (3 FAIL, slow-body says no answer in 30 s on all three paths)`
- DW-395: `mutation: the API cap max_size 2KiB -> 64KiB -> ci/tests/demo-burndown-files.test.sh red (1 FAIL); HIGH = 120.0 in slow-body.py -> red (2 FAIL: the text pin and the window by behavior, local listeners closing at 5, 10 and 15 s); Math.max(0, ...sent) * 4 -> * 0 in superset.spec.mjs -> red (1 FAIL)`
- DW-81: `mutation: @down status 500 502 503 504 -> 502 503 504 -> ci/tests/demo-burndown-files.test.sh red (2 FAIL); demo/tests/proxy.test.sh red (4 FAIL on the page-500 rows)`
- DW-95: `mutation: the status call put back on wget with the token on --header -> ci/tests/demo-host-check.test.sh red (96 FAIL)`
- DW-332: `mutation: run_step dataset removed from step_update_run -> ci/tests/demo-deploy-dataset.test.sh red (15 FAIL); dataset_cleanup removed from update-end -> red (2 FAIL); target_of ignoring its folder argument -> ci/tests/demo-dataset.test.sh red (4 FAIL); the daily install using demo/dataset/<id> instead of dataset_copy -> ci/tests/demo-host-check-install.test.sh red (3 FAIL)`
- DW-333: `mutation: the runner started in the foreground (no nohup, then wait) -> ci/tests/demo-deploy-detached.test.sh red (13 FAIL); update_restore skipped in update-close -> red (1 FAIL); the update.run refusal removed from update-begin -> red (1 FAIL)`
- DW-333 (liveness read first): `mutation: update-follow reading demo/state/update.run before its liveness check -> ci/tests/demo-deploy-detached.test.sh red (1 FAIL)`
- DW-74 (rework 2): `mutation: the end anchor removed from the generated pattern -> ci/tests/demo-broker-query.test.sh red (1 FAIL, then a stop at its anchor check); the 128-character session token slot widened to any byte but & -> red (1 FAIL); the 107-character one -> red (1 FAIL); the 43-character token slot -> red (1 FAIL); the 100-to-400-character slot -> red (3 FAIL); the content-type clause removed -> red (6 FAIL); the query-string clause removed -> red (6 FAIL); one recorded field of one kind turned into a slot -> red (1 FAIL, the digest of that kind); a list of cube names of one call turned into a slot -> red (1 FAIL)`
- DW-74 (rework 2, Docker): `mutation: the generated pattern replaced by ^.*$ in demo/caddy/broker-states.caddy -> demo/tests/proxy.test.sh red (3 FAIL: only 19 of the 2,077 changed samples were refused, a changed sample reached the stand-in, a body of exactly the cap answered 200)`
- DW-74 (portal, review pass of rework 2): `mutation: one item added to the portal's list of items of the add-favorite call -> ci/tests/demo-broker-query.test.sh red (1 FAIL, the digest of that kind); the search box text unpinned in the portal's folder list state (an alternative of five texts put at its element) -> red (6 FAIL: the digest, the position of the element, and the four typed texts that are no longer refused); the last alternative of each list dropped in the generator -> red (12 FAIL: the samples of the kinds that hold a list, every value of each list, and the search rows); the 107-character event slot widened in the generator -> red (1 FAIL)`
- DW-74 (portal, browser): `mutation: the portal's load kind removed from demo/broker-states.json and the snippet regenerated -> demo/tests/browser/gate.spec.mjs red (1 FAIL: the portal test, with POST /csp/sc/%25CSP.Broker.cls 404 refused), run on a throwaway stack with the mutated snippet; `stack.test.sh all` runs that spec; the run that found the gap read 28 PASS of 30 (the portal test and, once, the restart spec)`
- DW-74 (rework 1, browser): `mutation: the clicks in the widgets removed (down < 4 -> down < 1) -> demo/tests/browser/dashboard.spec.mjs red (1 FAIL); the expected content type changed to text/plain -> red (1 FAIL)`
- DW-555 (rework 1): `mutation: the menu counters not reset after Refresh dashboard -> demo/tests/browser/superset.spec.mjs red (1 FAIL: the menus made requests); 'POST /superset/log/' removed from the measured kinds -> red (1 FAIL)`. The assertion that Refresh asks for no unloaded file has no mutation of the code under test that turns it red (Refresh asks for 0 files), so it is a guard on the page's behavior, not a pinned check.
- DW-556 (review pass): `mutation: the scan of the broker bodies for query texts made to match nothing -> demo/tests/browser/dashboard.spec.mjs red (1 FAIL: the dashboard's broker bodies hold query texts), through capacity.test.sh render`
- DW-555 (rework 2): `mutation: the Refresh click replaced by a hover -> demo/tests/superset.test.sh report red (1 FAIL: the spec, which waits for Refresh's requests and finds none)`
- DW-555 (review pass of rework 2): the assertion that opening the menus is refused nothing has no mutation of the code under test that turns it red apart from the one before it (the menus make no request), so it stays as the Fix Pack's own check, not a pinned one.
- DW-74 (review pass of rework 2): `mutation: the content-type clause of broker-states.caddy changed to text/plain -> ci/tests/demo-broker-query.test.sh red (5 FAIL, among them the rows that run the clause on a request's type); the alternative of the cubes' list widened to any letters in demo/broker-states.py -> red (5 FAIL, among them the changed samples that name another cube or another cube's number)`
- DW-555 (review pass): `mutation: 'POST /superset/log/' removed from the measured kinds -> demo/tests/superset.test.sh report red (1 FAIL)`
- DW-74 public text (U-58): no test pins prose; the committed text was read for the probe's technique, its query and its variants, and gives only what is checked and counts. The states file and its snippet hold the dashboards' own request shapes (the platform's page-call and class names as the browser sends them); that is the lead's call under U-58 (frontmatter `deferred:`).
- DW-290 (rework 1): `mutation: the weekly chart's added-up weeks compared with the ranked bar plus 1 -> demo/tests/superset.test.sh refusals red (1 FAIL)`
- DW-333 (rework 1, a runner that dies while followed): `mutation: the follow after update-start taking a dead runner as a failure (close_unfinished replaced by die) -> ci/tests/demo-deploy-detached.test.sh red (2 FAIL)`
- DW-332 (rework 1): `mutation: the guard of dataset_cleanup reduced to a non-empty id -> ci/tests/demo-deploy-dataset.test.sh red (3 FAIL); the check of an unchanged manifest's copy removed (if false) -> red (4 FAIL); dataset.py accepting any folder (inside_copies returns True) -> ci/tests/demo-dataset.test.sh red (18 FAIL)`
- DW-82: `mutation: an expected-totals.txt line dropped (the nws line of route.test.sh) -> ci/tests/demo-burndown-run.test.sh red (1 FAIL), and bash demo/tests/all.sh route.test.sh nws prints FAIL route.test.sh nws no line in expected-totals.txt`
- (QA) `ci/tests/demo-deploy-superset.test.sh` case `firstuphup` (flake hardening, no AC): `mutation: the fake docker's kill -HUP "$PPID" removed -> ci/tests/demo-deploy-superset.test.sh red (2 FAIL: the rollback case and the interrupted-install log line)`. The fake in `ci/tests/demo-deploy-lib.sh` now writes `up-hup-sent`, sends the hangup and waits 0.3 s; the case asserts the marker, the rollback and the host log's `rollback the install was interrupted` line.
- (CR) DW-333 (another package's result): `mutation: report_update comparing only the staged name (the digest test removed) -> ci/tests/demo-deploy-detached.test.sh red (1 FAIL: the other package's done result taken as this package's)`
- (CR) DW-333 (a drop at update-start): `mutation: the update-start exit 255 not taken as a drop -> ci/tests/demo-deploy-detached.test.sh red (1 FAIL)`
- (CR) DW-333 (the staged configuration): `mutation: run_fail without its removal of the staged configure.env -> ci/tests/demo-deploy-update.test.sh red (1 FAIL)`
- (CR2, rework 2) DW-556 (the rule passes the dashboards' own bodies): `mutation: the widget number of one refresh kind changed (74 -> 75) in demo/broker-states.json and demo/caddy/broker-states.caddy -> demo/tests/capacity.test.sh render red (1 FAIL: the dashboard spec, whose broker bodies for that widget are refused)`
- (CR2) the dataset folder guard: `mutation: inside_copies returning True -> ci/tests/demo-dataset.test.sh red (19 FAIL: the 18 refusal rows and the refused folder's 700 modes)`
- (CR2) the hangup case under nohup (no AC): `before: ci/tests/demo-deploy-superset.test.sh under nohup red (2 FAIL: the rollback and its log line); after the launcher in demo-deploy-lib.sh sets SIGHUP, SIGPIPE and SIGXFSZ to their defaults: 31 PASS under nohup and 31 PASS in the foreground`
- (CR3) the userMDX tie (DW-74 falsifiability): `mutation: one widget's userMDX changed in src/OcuDocket/BI/Dashboards.cls -> ci/tests/demo-broker-query.test.sh red (the widget/userMDX tie row: a userMDX is no longer a literal of any refresh kind)` (demonstrated in memory, tree byte-identical)
- (CR3) the slot char-set (DW-74/DW-592 falsifiability): `mutation: a slot pattern widened to allow % (e.g. the 128-char event slot -> [A-Za-z0-9_$%]) -> ci/tests/demo-broker-query.test.sh red (the slot inside-char row now matches a %-inside value of an accepted length)` (demonstrated in memory, tree byte-identical)

- (CI, rework 3) DW-666 (the fake ssh): `mutation: the fake ssh of ci/tests/demo-deploy-lib.sh put back to -o | -i) shift 2 -> on Linux (ubuntu:24.04, rsync 3.2.8) the six files red (demo-deploy 58 FAIL, demo-deploy-update 67, demo-deploy-superset 6, demo-deploy-dataset 26, demo-deploy-checks 27, demo-deploy-detached 19 FAIL then a timeout; host.test: not found, rsync code 127), the unmutated tree 0 FAIL in all six; on macOS ci/tests/demo-deploy-checks.test.sh red (1 FAIL, the -l and -p case)` (tree byte-identical after the macOS mutation; the Linux "before" is the tree as committed).
- (CI, rework 3) DW-667 (one list): `mutation: a file dropped from both lists (demo-presses skipped in ci/tier1-files.sh) -> ci/tests/package-files.test.sh red (the dropped file is named); a file in both lists (the static case let through) -> red (the file is named); a list not sorted -> red; a bad argument that exits 0 -> red; the demo-tier1 step calling no list -> red; the static step calling no list -> red; the static step also calling the demo list -> red; a step of another job running a ci/tests file -> red; no demo-tier1 job -> red (the job list); demo-tier1 at 45 minutes -> red (the rule gives 49); demo-tier1 installing packages -> red` (each is a mutant inside the test, 63 PASS in all, 0 FAIL on the real tree).

- (CI, rework 3, review pass) DW-667 (a failed or empty list stops the step): `mutation: the static step's files= line with the stop removed -> ci/tests/package-files.test.sh red (the static job does not run the files of ci/tier1-files.sh static); the same for the demo-tier1 step -> red; the demo list emptied in ci/tier1-files.sh -> red (the demo list is empty)`
- (CI, rework 3, review pass) DW-667 (Node of demo-tier1): `mutation: the setup-node step removed from demo-tier1 -> ci/tests/package-files.test.sh red (0 actions/setup-node steps); its node-version changed -> red`
- (CI, rework 3, review pass) DW-667 (the local mirror's default list): `mutation: the default tier-1 list of ci/linux-static.sh put back to ci/tests/*.test.sh -> ci/tests/linux-static.test.sh red (the full run runs the failing demo-bad test: exit 1, and a dependent mutant row)` (tree restored by cp; git status unchanged)

- (CR4) DW-666 (the CALLS log keeps the call as given): `mutation: the CALLS line of the fake ssh in ci/tests/demo-deploy-lib.sh moved after the option parse -> ci/tests/demo-deploy-checks.test.sh red (1 FAIL: the fake ssh logs the call as given)` (tree restored by cp; git status unchanged)
- (CR4) DW-667 (demo-tier1's run lines): `mutation: a second step in demo-tier1 that loops over ci/tests/*.test.sh -> ci/tests/package-files.test.sh red (demo-tier1: its run lines are not exactly the tier 1 loop); the demo-tier1 loop without exit "$status" -> red (the same row); a release-tree step that calls ci/tier1-files.sh demo -> red (release-tree: a step calls ci/tier1-files.sh); a second loop step in static -> ci/tests/linux-static.test.sh red (run-lines)` (the first three are mutants inside the test, 71 PASS in all; the fourth demonstrated on the tree and restored by cp)
- (CR4) DW-667 (demo-tier1's checkout): `mutation: persist-credentials: true on the checkout of demo-tier1 -> the workflow check of ci/tests/package-files.test.sh red (demo-tier1: checkout persists credentials)` (on a scratch copy of ci.yml)
- (CR4) DW-667 (demo files routed into the static list): `mutation: demo-*) [ "$kind" = static ] in ci/tier1-files.sh -> the lists check of ci/tests/package-files.test.sh red (the demo list is empty; the static list holds a demo file)` (on a scratch copy)
- (CR4) DW-667 (the argument count of ci/tier1-files.sh): `mutation: the [ $# -eq 1 ] guard removed -> the lists check red (ci/tier1-files.sh 'static extra' does not exit 2)` (on a scratch copy)

**Shared surfaces:**
- `demo/check-exposure.sh` `LIST` and its `rows*3+1` pin (`demo-files.test.sh` L788-790);
- `demo/release-paths.txt`;
- `SUPERSET_DOORS` and its copies (`demo-outside-check.test.sh` L75, `superset.test.sh` `AREAS`);
- the outside check's `CHECKS`;
- the static pass-list pins;
- the update step order (`demo-deploy-update.test.sh` L97-107);
- the host dataset path (deploy and host-check libs and tests);
- the stub Caddyfile's paths;
- the host check's call-shape pin (`demo-host-check-lib.sh` L176);
- the addendum row-order pins.

Every test added or changed passes on a fresh environment, in either order. Destructive checks run only on `ci/stack.sh` stacks and `ocd-epic18-*` compose projects that the test starts and tears down. Slot D is not used.

**Live steps (lead, live)**, under U-37 (gate ON, Coming soon at `/`, no sudo, no spending, no DNS change, no other server):
- `bash demo/deploy.sh --config <file> --ref <commit> update` -- the runner's steps logged, `dataset same <sha12>` (the first per-digest copy seeded from the legacy one), four services running, exposure 0 failed.
- `python3 -I demo/outside-check.py <demo address>` -- every check PASS, including `PASS superset` with `chart-other` shut, and 0 alerts.
- `check-exposure.sh` with `--more demo/release-paths.txt` -- 0 failed.
- From a workstation through the gate: `superset.spec.mjs` and `dashboard.spec.mjs` -- 1 passed each (confirms the recorded ids, the static list and the broker cap live).
- `python3 -I demo/slow-body.py <demo address> /ocudocket/api/v1/status` and `/api/v1/chart/data` -- `PASS slow-body` each.
- After the deploy, the host check's log shows post-check with no alert (the token over `nc`).
- No live drop for DW-333.
- Record the results as the addendum's pending row.

## Auto Run Result

Status: done
Blocking condition: none

Rework pass 3 (CI; this pass only): DW-666 and DW-667 are done (see their Done lines under Review Findings). The fake `ssh` of the deploy tests skips `-l` and `-p`; the six files pass on Linux (rsync 3.2.8) and on macOS. The demo tier 1 files run in a job of their own, `demo-tier1` (49 minutes), from the one list `ci/tier1-files.sh`; `static` keeps 45. Files outside `demo/` changed: `.github/workflows/ci.yml`, `ci/tier1-files.sh` (new), `ci/tests/package-files.test.sh`, `ci/linux-static.sh`, `ci/tests/linux-static.test.sh`, `ci/tests/demo-deploy-lib.sh`, `ci/tests/demo-deploy-checks.test.sh`. Checks: `static-checks` 45 PASS, `python-unit` 1704 tests, `package-files` 68 PASS, `linux-static` 44 PASS, `demo-files` 625, `addendum` 139, `tier-checks` 85, the six deploy files and `deploy.test.sh update` 14. Unproven until the hosted run: the `demo-tier1` job's own time and that the hosted runner's Node and tools suffice for the demo files.

Review of this pass (blind-hunter, edge-case-hunter, verification-gap, intent-alignment; 20 findings: high 0, medium 2, low 11, false 4, maybe-false 3; 5 patched, 15 rejected with their reasons in the Review Triage Log). Patched: a failed or empty list now stops each tier-1 step (it ran nothing and passed before); the local mirror's default list is pinned by a failing `demo-*` test in its full-run case; Node and empty-list mutants; the usage text of `ci/linux-static.sh`; the Done line's mutant count. Deferred: none. Follow-up review recommended: false (this pass patched no high). Post-patch checks: `package-files` 68 PASS, `linux-static` 44 PASS, `static-checks` 0 FAIL, `ruby -ryaml` parse of `ci.yml` OK, the guard's shell run by hand (25 demo files listed; a bad list argument stops with exit 1). Decided in-stage: `demo-tier1` keeps a pinned Node 26.13.1 setup (no cache, no packages) because the demo files' `node --check` rows ran under it in the `static` job; the loop reads the list into `files` first, a small change from the `for test in $(...)` form of the prompt, because a failing `$(...)` in a `for` list is not an error. Footprint extension (reported): `ci/linux-static.sh`, `ci/tests/linux-static.test.sh`.

Rework pass 2 (earlier pass). Scope: the open HIGH (DW-74, the viewer's request state) and the two Fix Pack items.

Patched: the broker rule is now an allow-list over the whole request state. A broker POST passes only with no query string, the content type exactly `application/x-www-form-urlencoded` and a body equal to one of the 10 request states that the dashboards send (`demo/broker-states.json`; `demo/broker-states.py` writes `demo/caddy/broker-states.caddy`, which the Caddyfile imports). Each part of a state is a recorded value, except session tokens, counters, numbers and a widget's progress message, which pass by shape and length. The earlier body-word rule is gone. `superset.spec.mjs` now fails unless Refresh dashboard makes a request and waits on each answer. `deploy.test.sh update` and `update-drop` were run on this tree and E-260's figures follow. E-258, E-261 and E-262 and `expected-totals.txt` (`proxy.test.sh all` 764 to 731) carry the new counts.

Verification: tier 1 `demo-broker-query` 141, `demo-burndown-files` 30, `demo-burndown-run` 20, `demo-superset-queries` 33, `demo-superset-pass-list` 31, `demo-files` 625, `addendum` 139, `tier-checks` 85; Docker `proxy.test.sh all` 740 (one earlier run failed one row of its pages spec while other lanes' stacks ran; the rerun alone passed), `stack.test.sh all` 30 (two runs failed its restart spec while other lanes' stacks ran), `capacity.test.sh render` 9, `superset.test.sh report` 40, `deploy.test.sh update` 14 and `update-drop` 18, each 0 FAIL and equal to `expected-totals.txt`. Mutations are under `## Verification`.

Review pass of rework 2 (the portal, this pass only): the IRIS BI user portal's own broker requests are 9 more kinds of the allow-list (19 in all), so `stack.test.sh all` is 30 PASS again with the portal test passing. Recorded on a throwaway stack: 20 sessions and 979 bodies; 12 further sessions (605 posts) all answered 200; each of 32 sessions passes a rule built from the other 31. The text in the portal's search box is a visitor's input and is pinned to empty, so after a search the next request that carries the page's state answers 404 `refused` until the box is empty (254 of the 979 recorded bodies); that is a lost function of the portal, for the lead to accept or to route (frontmatter ledger). Counts: `demo-broker-query` 141, `demo-burndown-files` 30, `demo-files` 625, `proxy.test.sh all` 740, `capacity.test.sh render` 9, `superset.test.sh report` 40, `stack.test.sh all` 30; the other tier-1 files are listed in the report of this pass.

Residual risks: (1) the session's event token is passed by its shape because the proxy cannot pin it; the rest of the body must still be a recorded state (frontmatter ledger). (2) The states file and snippet hold the dashboards' own request shapes (the platform's call and class names), which is public text under U-58 (frontmatter ledger). (3) A state the dashboards send that the 10 recordings did not show answers 404; the lead's live `dashboard.spec.mjs` run is the check (E-263). (4) `capacity-test.py busy` posts an empty body to the broker, which now answers 404 `refused` instead of the platform's busy answer; its RESULT line changes, and no row pins it. This pass patched a high finding, so a follow-up review is recommended.

Review of this implement stage (blind-hunter, edge-case-hunter, verification-gap, intent-alignment; 22 findings: high 1, medium 2, low 16, false 2, maybe-false 1; 8 patched, 14 not patched; the row for each is in the Review Triage Log of this pass). Patched: the portal's broker requests (the high; see above), the tier-1 clause rows now run the snippet's own clauses, the lists of cubes have changed samples of their own, a failed helper step in `proxy.test.sh` stops the run, and three wording fixes (the cap sentence of E-258, a header, the event-token entry). Deferred: the busy and release checks' broker posts (low, frontmatter ledger) and Firefox (DW-574). Risks that remain: the portal's search box is pinned to empty (frontmatter ledger); the portal's states and the dashboards' were recorded in Chromium and WebKit only; the portal kinds and the new tier-1 rows were written after the four layers read the diff and were not reviewed by them (`stack.test.sh all` 30 PASS, `proxy.test.sh all` 740, `demo-broker-query` 141 PASS are the checks); `ci/tests/demo-broker-query.test.sh`'s counts changed during the pass (E-261 carries the final ones).
