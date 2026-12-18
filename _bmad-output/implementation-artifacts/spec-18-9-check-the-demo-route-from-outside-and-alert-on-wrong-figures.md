---
title: 'Story 18.9: Check the demo route from outside, and alert on wrong figures'
type: 'feature'
created: '2026-12-09'
status: 'done'
baseline_revision: '6bacd0c9fea8a348792ad18952be65aa043d0411'
baseline_commit: '6bacd0c9fea8a348792ad18952be65aa043d0411'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-18-context.md'
warnings: [oversized, multiple-goals]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Nobody has walked the juror's route on the demo: through the gate, one real decision, and a reset with the browser open. Two visitors can press at once, and more than two presses at the same moment are untested (spine "Confirm" table). The outside job of Story 18.6 cannot see wrong figures: it does not read the task checks, the decision list or the age of the live weather reading (DW-125). The demo still runs step 1 only and reads weather through the old prefix rule, not the National Weather Service feed that Epic 7 built (U-82). A deploy config that drops a weather or steps name leaves the host's earlier value (DW-320). The executor's 172-row timing has never been measured on the demo's host (4 shared vCPU, `s-4vcpu-8gb`; [CORRECTED 2026-12-13, U-234]) (DW-445, U-137). The owner's conditions on secrets, the outside job and the release test (U-46, U-49, U-58) are not all checked.

**Approach:**
- Two browser specs (the route with its reset, and two browsers on one decision) and a press tool for many presses at once. Each runs on local `ci/stack.sh` stacks first, then the lead runs the same commands against the gated demo.
- Extend `demo/outside-check.py` with three checks: the task checks, the open-decision count against `expected/`, and the live reading's age. One small reader of `expected/` serves both the check and the route spec.
- Add a secrets scan, a gate guard on the release test, and an executor-timing helper for the host.
- Make the deploy always send the weather and steps names, and switch the demo to `nws` and steps `1,2a` through `deploy.sh update`. Every live step is the lead's.

## Boundaries & Constraints

**Always:**
- **Footprint.** `demo/**`, new `ci/tests/demo-*.test.sh` files and their sourced helpers, edits to existing `ci/tests/demo-*.test.sh` files, the comment of `.github/workflows/demo-check.yml`, and the addendum (new rows from E-250, plus the section 3 lines named in the Code Map). Report every file outside `demo/` under `footprint_extensions:`.
- **Tools** follow 18.6/18.8's rules:
  - Python 3.9+, standard library only, run as `python3 -I`; a tool that uses the request client loads `demo/outside-check.py` by path, as `release-test.py` does.
  - Secrets come from the environment or stdin only, never from a command line or a URL, and are never printed.
  - Output is fixed words, check names, counts, statuses, instants and seconds. Every time a check compares comes from the answers, never the runner's clock.
  - Exit codes: 0 pass, 1 a check failed, 2 usage.
  - Shell is bash 3.2, with no sudo and no root. A host helper sources `demo/session.sh`, and its session text sets, kills and saves nothing, unless this spec says otherwise.
- **`demo/expected-count.py <dataset> <asOf> [feature ...]`** (new; module functions `open_decisions(root, dataset, as_of, features)` and `figure(...)`):
  - The expected number of open decisions is the number of listed features `k` whose file `expected/<dataset>/<asOf>/<k>.json` holds the figure `<k>.deadline`. Jobs have no such figure. This is AD-21's rule: a check reads only the loaded plug-ins' files.
  - `dataset` must match `[A-Za-z0-9][A-Za-z0-9_-]*` and `asOf` must match `YYYY-MM-DD`; anything else is exit 2.
  - When the folder is missing it prints `no expected files for <dataset> <asOf>` and exits 1.
  - On `supplied 2026-12-11` with `stop-buying` and `shipping-rule` listed, it prints `2`.
- **`demo/outside-check.py`**: three new checks, placed after `weather` and before `superset` (which stays last). They run with the same token before the one sign-out.
  - **`task-checks`**: reads each task check whose area `features` lists:
    - `kpis` → `GET /ocudocket/api/v1/kpis/task-checks` (a list);
    - `lots/next-expiring` → `/v1/lots/next-expiring/task-check`;
    - `humidity` → `/v1/humidity/task-check` (`data.check`).
    - ALERT on an answer that is not 200, on `compared: false` (the demo always runs the supplied dataset on the default date), or on any row with `mark: "differs"`. The text gives the task number and the count.
    - A `changed` mark is not an alert. PASS text: `<n> task checks, <m> rows`. SKIP when no such area is listed.
  - **`decisions`**: armed when the status answer has `startsFreshAt: null` (nothing due); otherwise SKIP `a change waits for the reset`.
    - Reads `GET /v1/decisions` and compares `data.count.value` with `open_decisions` for the envelope's `dataset` and `asOf` and the status `features`.
    - ALERT `<n> open, expected <m>` on a difference, or when there are no expected files.
  - **`reading`** (DW-125): armed by the `humidity` feature, and reuses the humidity task check's answer.
    - The reference is the latest of `data.live.dataTime`, the status `restoredAt` and `capturedAt`. A restore or an install brings back an older reading until the feed's first fetch, which comes at once.
    - ALERT when `serverTime - reference > 3600` s (the limit, `READING_AGE_LIMIT`), or when every reference is null.
- **`demo/presses.py [--insecure] [--count N] <base-url>`** (new; N ≥ 3, default 6):
  - Each press has its own `Client` and its own token sign-in with `sign-in.json`.
  - It requires nothing due and at least two open decisions, `stop-buying__all` among them; otherwise `FAIL fresh`.
  - It reads both decisions' options. Presses are spread round-robin over `stop-buying__all` (option `cancel`, with its amount shown) and the first other open decision (its recommended option and amount). At least 3 presses go to stop-buying. All are released together by a `threading.Barrier`.
  - Checks:
    - `outcomes`: every answer is 200 `applied`/`failed` or 409 `not-open`/`changes-stopped`, with at most one 200 per decision; a 503 `no-outcome` or a bare 5xx is a FAIL.
    - `log`: the new log entries equal the 200 answers, one per decision.
    - `list`: each applied decision has left the list.
    - `stopped`: `changesStopped` is false.
    - `rows`: when `DEMO_PRESSES_ROWS` is set (a command split with `shlex`, as `DEMO_CAPACITY_SAMPLE` is), it is run before and after. The change in the `Cancelled` count of purchase order lines is 0 when no stop-buying press applied. When one applied, it equals `stop-buying.stoppable.lines` from `expected/` (172), and the other statuses fall by the same total.
  - Prints `RESULT presses count=<N> applied=<a> failed=<f> refused=<r> spread_ms=<n>` (milliseconds between the first and the last request sent).
- **Host helpers** (new; run in the folder that holds `demo/`):
  - `demo/press-rows.sh`: one read in `SC`, printing `ROWS <status> <n>` for every purchase order line status (from `SC_Data.PurchaseOrderLine`; confirm the column in `irislib/SC/Data/PurchaseOrderLine.cls`).
  - `demo/executor-timing.sh` (DW-445): runs `OcuDocket.Test.Flow.ExecutorTest`'s method `Test172SetsAreAppliedAndPutBackEachWithinTheBudget` in `SC`, in the `ci/tier.sh` way (`^UnitTestRoot`, then `DebugRunTestCase` with the method as the 4th argument). It reads the method's two `LogMessage` times and its result.
    - It prints `TIMING applied=<s.sss> putback=<s.sss>` and `PASS executor-timing` or `FAIL executor-timing <run> <s>` (bound 5 s). It refuses, in the same session and before the run, when `OcuDocket.Store.State.ChangesStopped()` is set.
    - It is the one helper that writes in the instance: the test's own rows, which the class removes. Its header says that a `./reset.sh` follows every run.
- **`demo/secrets-scan.py [--env-file F]... [--env-stdin] [--tracked] [PATH...]`** (new, U-46):
  - The secrets are the values of the names in those env files or on stdin that contain `PASSWORD`, `COOKIE` or `SECRET` and are at least 8 characters long.
  - `--tracked` adds `git ls-files` of the repository.
  - It searches each file, recursively, for each value as is and percent-encoded.
  - Output: `PASS secrets <files> files <n> secrets`, or `FAIL secrets <path> <NAME>` (a name, never a value), then `failed=<n>`. Fewer than one secret is exit 2.
- **`demo/release-test.py`** (U-58):
  - Before the gate step, `GET /ocudocket/` without a cookie must answer the proxy's gate page (`X-OcuDocket-Proxy: gate`). Otherwise it prints `FAIL gate the gate is off`, every later check `FAIL ... no control` (as a failed gate does today), asks nothing else, and exits 1.
  - A FAIL line holds the check, the account names and a count only. Attempt ids and problems go only to the file named by `DEMO_RELEASE_DETAIL`, if it is set, written with mode 600.
  - The docstring says: on a FAIL, run `./reset.sh` on the host, and the detail goes to the owner through the Contest Planner.
- **The deploy (DW-320, U-82)**:
  - `deploy.sh` `up` and `update` always send `DEMO_WEATHER_SERVICE`, `OCUDOCKET_WEATHER_SOURCE` and `OCUDOCKET_STEPS`, empty when the config has no line. `deploy-host.sh configure` writes them even when empty (`NAME=`).
  - `OCUDOCKET_STEPS` is a comma-separated list of AD-23's step names (`0 1 2a health-view second-dataset 3 soft-goods back-test`).
  - With `DEMO_WEATHER_SERVICE=nws`, `OCUDOCKET_WEATHER_SOURCE` must be empty or exactly the gateway's address with no path.
  - The example files document `nws`, steps `1,2a` and the bare gateway address.
- **The gateway under `nws`** stays as Story 18.8 built it. Its three paths, the empty query and `User-Agent: OcuDocket (weather feed)` already match the feed (`weather_feed.py` L162-185, L36).
- **New addendum rows** start at E-250 under a new section "The demo route and its figures (Story 18.9, <UTC date>)", local figures only. Every live figure is "pending the lead's smoke".

**Never:**
- Contact the live demo, `ssh`/`scp`/`rsync`, or start anything but `ci/stack.sh` stacks and `ocd-epic18-*` projects. Never use a `c50-slot-*`.
- Edit `src/`, `python/`, `web/`, `contract/`, `data/`, `expected/`, `mcp/`, `superset/`, `install.sh`, `reset.sh`, `docker/`, `Dockerfile`, the root compose file, `release/steps` or `ci/hermetic.py`. A need there is an `intent gap` HALT naming the file.
- Touch Epic 31's paths (`src/OcuDocket/BI/Tableau/**`, `src/OcuDocket/Ops/TableauReader*`, `bi/tableau/**`) or the Superset service (Story 18.10): change nothing of it, and call it no BI bonus. Build none of the ten declined entries or DW-188.
- Write `api.weather.gov` (or any host name, address, account id or key name) into a committed file. Write no literal `OCUDOCKET_WEATHER_SOURCE=<non-local address>` in a file `ci/hermetic.py` rule (b) scans: in `ci/tests` hold the gateway address in a variable.
- Print, log or commit a secret. Say nothing in committed text about how a shipped account could be taken over.
- Amend an AD, or raise the 5 s bound. A failed bound is a finding the lead reports.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Route | Local stack, steps 1,2a, the demo setting, the gate | The route spec passes: the header shows "List starts fresh" over "Not due"; stop-buying opens; Approve, the large-amount step and Agree; the row leaves; "Changed"; the header shows a time with its zone; the log's newest entry has the `log.by.screen` by-line for "Demo visitor" | Any step missing fails, naming the step |
| Reset with the browser open | The press, the host check run every 10 s (FRESH_AFTER 1) | The first `fresh` sample triggers a reload: the short page at the same address, then the same view, still signed in; banner 2 once; "Not due"; the rows equal `open_decisions` and include stop-buying | No `fresh` sample before the screen returns is a FAIL |
| Two browsers | Two contexts, the same decision, Agree pressed together | One notice applied, one warning with `common.error.not-open`; one log entry | Two applied is a FAIL |
| Guide names the item | `OCD_DEMO_GUIDE=named` | The marker is on stop-buying's row; the losing browser's guide names the next open item | Unset: the test is skipped with the reason "the guide names no item before Story 19.1" |
| Many presses | `presses.py --count 6` with `DEMO_PRESSES_ROWS` | PASS outcomes, log, list, stopped and rows; RESULT presses | A second 200 on one decision, a 5xx, or a partial rows change is a FAIL |
| Task-check mismatch | A row has `mark: differs` | `ALERT task-checks task <n> <count> differs` | `changed` is not an alert |
| Not compared | `compared: false` | ALERT task-checks | -- |
| Count differs (AD-21) | `startsFreshAt` null; 3 open; expected 2 | `ALERT decisions 3 open, expected 2` | `startsFreshAt` set: SKIP |
| Stale reading (DW-125) | `serverTime` 3,601 s after the latest reference | ALERT reading | 3,600 s: PASS; all references null: ALERT; no `humidity`: SKIP |
| NWS switch (U-82) | Local stack: `DEMO_WEATHER_SERVICE=nws`, source `http://gateway:8090`, a stand-in with service-shaped answers | The humidity task check's `live` has `source: weather-source` and a `dataTime` later than `capturedAt` (fetched after the install, so the pass is not the capture's); `PASS reading`; the gateway log holds only the three path kinds with 200 and the generic User-Agent | Another path: 403 refused (proxy.test.sh 16b) |
| DW-320 | Config without `DEMO_WEATHER_SERVICE`/`OCUDOCKET_STEPS`/`OCUDOCKET_WEATHER_SOURCE` after a value was deployed | The host's lines become empty | `OCUDOCKET_STEPS=1;2` or `2b`: one line, exit 1 |
| Gate off (U-58) | `/ocudocket/` answers without the gate page | `FAIL gate the gate is off`; nothing else asked; exit 1 | -- |
| Release FAIL text | A shipped account signs in | `FAIL shipped-sign-in <names> <count>`; the attempts only in the mode-600 detail file | -- |
| Secrets (U-46) | A file holding a secret, or a percent-encoded one | `FAIL secrets <path> <NAME>`, exit 1; the value printed nowhere | No secret supplied: exit 2 |
| Executor timing (DW-445) | A local stack | `TIMING applied=.. putback=..`, PASS when both are under 5 s | Changes stopped: refuse, exit 1 |

</intent-contract>

## Code Map

- `demo/outside-check.py` -- EXTEND.
  - `CHECKS` L73: add the three checks before `superset`.
  - `check_status` L331-352: also return `startsFreshAt`, `restoredAt` and the envelope's `dataset`/`asOf`.
  - `run` L478-536: the reads come before `client.once(... logout)` L521.
  - `check_weather` L404-427 is the model for `reading` (`instant`, `max` of references).
  - Keep it under 1000 lines.
- `demo/release-test.py` -- EXTEND.
  - `Report`/`Listed` L118-138 and L271-284 (the FAIL text);
  - `run` L427-456 (the gate guard goes first);
  - `main` L464-490;
  - the docstring.
- `demo/capacity-test.py` -- the sibling for `presses.py`: its threads, one `Client` per visitor, the loader (`release-test.py` L78-82) and the `shlex` command override.
- `demo/session.sh`, `demo/units.sh` -- the shape for `press-rows.sh`. `session` keeps only `RES ` lines, so `executor-timing.sh` prints its own `RES` lines from the session.
- `src/OcuDocket/Test/Flow/ExecutorTest.cls` -- READ-ONLY.
  - The method is at L613-633. Its log lines are `172 sets applied in <s> s` and `172 sets failing on the last row, 171 put back, in <s> s`.
  - `Clean()` L67-90 removes the `zz-exec-` rows.
  - It refuses to run when changes are stopped (`Flow/Executor.cls:46`).
  - `ci/tier.sh` L228-233 is the run form.
  - The test classes ship in the package (`module.xml:10`, `Dockerfile:10`).
- `demo/tests/browser/fresh.spec.mjs` -- the sibling for `route.spec.mjs` and `race.spec.mjs`:
  - `strings()` (catalogs through `ci/catalogs.py dump`), `tokens`, `enterTheDemo`, the gate POST;
  - the 250 ms proxy sampling for `x-ocudocket-proxy: fresh`;
  - `OCD_DEMO_TIMELINE`.
- Screen selectors (no test ids; select by element and class, and texts by catalog key):
  - header `ocu-app-header ocu-demo-reset-info` (`shell.header.starts-fresh`, `shell.header.not-due`; the time is `clock-time.ts`, en-US 12-hour with a short zone, so the value matches `^\d{1,2}:\d{2} (AM|PM) \S+$`: no date, no countdown);
  - count `ocu-decision-count h1` and `ocu-decision-count ocu-status-pill` (`kpis.tile.changed`);
  - rows `ocu-decision-row button` `.title .text` (`stop-buying.decision.title`), which open `#/decisions/stop-buying__all`;
  - options `ocu-option-block input[type=radio]` (the recommended one is first and checked), Approve `ocu-option-block ocu-button-primary button`;
  - the step `ocu-large-amount-step dialog`, and its Agree `... dialog ocu-button-primary button`;
  - the notice `ocu-approve-notice ocu-result-notice`, with `[tone=warning] .sentence` = `common.error.not-open`;
  - banner `ocu-banner` (`shell.banner.fresh`); guide `ocu-guide-strip`; marker `ocu-decision-row .title ocu-status-pill.pill` (`decision-list.pill.next-step`).
  - `web/browser/decision-list.spec.ts` L213-392 and `reset.spec.ts` are the reference specs. They are READ-ONLY; the demo specs run from a scratch copy of `demo/tests/browser/` only, so the logic is copied, and that is the reason for the copy.
- The log has no screen view in this branch (Epic 17). The entry is read from `GET /ocudocket/api/v1/log`, newest first, using `byLine` and `title`, with the tab's own token.
- API facts: the envelope is `{asOf, dataset, stateVersion, data}`.
  - status `data`: `startsFreshAt`, `restoredAt`, `capturedAt`, `changesStopped`, `serverTime`, `features` (area prefixes `kpis`, `lots/next-expiring`, `humidity`, `decisions`, `log`, plus plug-in ids);
  - `GET /v1/decisions` → `data.count.value` (open only);
  - `POST /v1/decisions/{uid}/approve` `{optionId, amountShown}`;
  - `TaskCheck {task, compared, rows[{mark}]}` with `mark` one of `matches`/`changed`/`differs`;
  - humidity task check `{check, live{dataTime}, rule}`.
- `expected/supplied/2026-12-11/` -- READ-ONLY: `stop-buying.json` (`stop-buying.deadline`, `stop-buying.stoppable.lines` 172), `shipping-rule.json` (`shipping-rule.deadline`); the jobs' files have no deadline. Sibling: `python/ocudocket_io/expected.py` reads the same files through the plug-in scan, which needs the package and the instance's tables. The demo reader takes the path rule only, in the standard library, for the CI runner; that is the reason for the copy.
- `demo/deploy.sh` -- `sent_names` L138; the checks L206-224 (the steps check L211); the sends L485-486 (update) and L522-523 (up).
- `demo/deploy-host.sh` `step_configure` L328-401: L394-395 skip empty values. `env_set` replaces a line and removes none.
- `demo/.env.example` L20-27 and L45-46, `demo/deploy.conf.example` L27-51 -- the weather and steps comments (the L45/L47 text "with the forecast path and its query" is out of date for `nws`).
- `demo/gateway/Caddyfile` -- READ-ONLY. `@nws` L28-34 matches the feed. Feed facts: the base is `rstrip('/')`, followed by `/gridpoints/CTP/109,38`, `/stations` and `/stations/<id>/observations/latest`; at most 3 stations; it follows redirects; a value present but empty means no fetch, and an absent value means the service's default; the recorded value wins until a reinstall, which `update` does.
- `demo/tests/stub/weather.Caddyfile`, `demo/tests/stub-weather.yml` -- EXTEND: a second site, `:8081`, answers the three `nws` paths with service-shaped `application/geo+json` bodies from a fixture folder. The test generates it in the stack's copy from `data/weather-sample-forecast.json`, `data/weather-sample-current.json` and a one-station list (`features[].properties.stationIdentifier`). `:8080` stays as it is for `proxy.test.sh`.
- `demo/tests/overlay.sh` -- EXTEND `overlay_configure` with an opt-in `overlay_weather=nws` (upstream `http://weather-stub:8081`, service `nws`, no path).
- `demo/tests/host-check.test.sh` L240 and L474 -- the cron-like run of `host-check.sh` (`env -i PATH HOME`), reused by the route part.
- `ci/tests/demo-outside-check.test.sh` (798 lines) -- move its stand-in door (`harness.py`) and helpers into `ci/tests/demo-outside-lib.sh`, which it and the new tests source.
  - Keep every case.
  - Update the all-well and order pins for the 13 checks, and record the old and new sorted PASS lines under Verification.
- `ci/tests/demo-files.test.sh` (992 lines) is full: new pins go in `ci/tests/demo-route-files.test.sh` (the shape of `demo-superset-files.test.sh`).
- `ci/tests/demo-deploy-update.test.sh` L322: the steps message case changes with the new check.
- `ci/tests/demo-release-test.test.sh` (595 lines) -- add the gate-off, FAIL-text and detail-file cases.
- Addendum `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md`:
  - the new section after "Superset on the demo (Story 18.10, …)" (the last row is E-249);
  - amend section 3 L399 (the weather call from the demo host) and L400 ("more than two presses at the same moment"): add a new line rather than editing a line that `ci/tests/addendum.test.sh` pins.

## Tasks & Acceptance

**Execution:**
- `demo/expected-count.py` (new, executable) -- the reader and CLI as specified. -- AC 2, AC 5.
- `demo/outside-check.py`, `.github/workflows/demo-check.yml` (header comment only) -- `task-checks`, `decisions` and `reading` (DW-125), and the docstring. -- AC 5.
- `ci/tests/demo-outside-lib.sh` (new), `ci/tests/demo-outside-check.test.sh`, `ci/tests/demo-outside-figures.test.sh` (new) -- the split, then tier-1 cases for every outside matrix row:
  - mismatch, `changed`, not compared, a non-200;
  - count equal, count different, due → SKIP, no expected files;
  - reading at 3,600 s and 3,601 s, via `restoredAt`, all null, no humidity;
  - the same decisions at three dates;
  - no secret in any output.
  - -- AC 5, AC 7.
- `demo/tests/browser/route.spec.mjs` (new) -- AC 1 and AC 2. It needs `OCD_DEMO_PROXY_URL`, `DEMO_GATE_PASSWORD`, `OCD_DEMO_ROOT` and `OCD_DEMO_TIMELINE`, with `OCD_DEMO_GUIDE` optional and a 600 s timeout.
  - It fails at once when something is due at the start.
  - It writes one line of seconds: press to `fresh`, `fresh` to return.
  - The guide assertions run in their own test, which is skipped unless `OCD_DEMO_GUIDE=named`.
  - -- AC 1, AC 2.
- `demo/tests/browser/race.spec.mjs` (new) -- AC 3, with the guide part gated the same way.
- `demo/presses.py` (new, executable), `demo/press-rows.sh` (new) -- AC 4.
- `ci/tests/demo-presses.test.sh` (new) -- tier 1, through the lib's door:
  - every outcome mix;
  - two 200s on one decision → FAIL;
  - 503 → FAIL;
  - rows: 0 and 172 pass, 171 fails;
  - not fresh;
  - usage;
  - no secret.
  - `press-rows.sh` and `executor-timing.sh` run against a fake `docker` on `PATH` with canned session output: their lines, the 5 s bound on each side, the changes-stopped refusal, and their session texts (only the timing text runs a test; neither holds `Set ^`, `Kill` or `%Save` beyond `^UnitTestRoot`).
  - -- AC 4, AC 9.
- `demo/executor-timing.sh` (new) -- DW-445, as specified. -- AC 9.
- `demo/secrets-scan.py` (new, executable), `ci/tests/demo-secrets-scan.test.sh` (new) -- U-46:
  - a hit as is and percent-encoded;
  - a short value ignored;
  - only the name printed;
  - `--env-stdin`;
  - `--tracked` on a scratch git repository;
  - usage.
  - -- AC 6.
- `demo/release-test.py`, `ci/tests/demo-release-test.test.sh` -- U-58: the gate guard, the FAIL text and the detail file. `demo/tests/release.test.sh` part `demo` step 3 still sees FAIL shipped-sign-in for Admin. -- AC 8.
- `demo/deploy.sh`, `demo/deploy-host.sh`, `demo/.env.example`, `demo/deploy.conf.example`, `ci/tests/demo-deploy-update.test.sh` -- DW-320 and the step names; tier-1 cases for the matrix row "DW-320" and the `nws` source rule. -- AC 10.
- `demo/tests/stub/weather.Caddyfile`, `demo/tests/stub-weather.yml`, `demo/tests/overlay.sh` -- the shaped `nws` stand-in and `overlay_weather`. `proxy.test.sh` section 16b stays green. -- AC 10.
- `demo/tests/route.test.sh` (new; sources `overlay.sh`; each part is its own stack, one call under 10 minutes, and ends with `overlay_teardown`):
  - `route` (stack `demo189r`):
    - `--env OCUDOCKET_DEMO=1 --env OCUDOCKET_STEPS=1,2a --env OCUDOCKET_FRESH_AFTER=1 --env OCUDOCKET_FRESH_CAP=2`, the default stand-in weather;
    - a background loop that the test waits on runs `host-check.sh` every 10 s;
    - `route.spec.mjs`;
    - then `outside-check.py --insecure --no-superset` exits 0 with PASS `task-checks` (4 task checks) and `decisions` (2).
    - -- AC 1, AC 2, AC 5 (Integration AC).
  - `presses` (stack `demo189p`): `race.spec.mjs`, `./reset.sh`, `presses.py --insecure` with `DEMO_PRESSES_ROWS="bash demo/press-rows.sh"`, `./reset.sh`, and the outside check exits 0. -- AC 3, AC 4.
  - `nws` (stack `demo189w`):
    - `overlay_weather=nws`, `--env OCUDOCKET_STEPS=1`, the source held in a variable;
    - wait at most 240 s until `/v1/humidity/task-check` through the proxy shows `live.source` `weather-source` with `live.dataTime` later than the status `capturedAt`, then the outside check exits 0 with `PASS reading`;
    - the gateway's log shows only the three path kinds, 200, and the User-Agent.
    - -- AC 10 (Integration AC).
  - `timing` (stack `demo189t`): `bash demo/executor-timing.sh` in `$dir`, then `./reset.sh`. It prints the TIMING line. -- AC 9.
- `ci/tests/demo-route-files.test.sh` (new) -- static pins:
  - modes, shebangs, parse and `node --check` of the new files;
  - `superset` is still the last check;
  - no `api.weather.gov` and no other host name in `demo/` or `ci/tests/demo-*`;
  - none of the new files holds "blocked", "weak", "vulnerab", "exploit" or "attack";
  - the examples name no value;
  - the addendum rows E-250 to E-256 once each, in order, with their facts.
  - -- AC 11.
- Addendum -- the new section and its rows, each naming Story 18.9 and its local stacks:
  - E-250: the route on a local stack, with its seconds and the reset seen from the open tab;
  - E-251: two browsers on one decision;
  - E-252: more than two presses at the same moment (the spine's "Confirm" row), with the outcomes and the rows check;
  - E-253: the outside job's figure checks, the count rule (2 on `supplied 2026-12-11`), and the reading-age limit of 3,600 s with its reasons (DW-125);
  - E-254: the `nws` switch on a local stand-in (the paths, the User-Agent, a `good` attempt, the reading's age; DW-320);
  - E-255: the executor's 172-row timing on a local stack (DW-445), with the live figure pending;
  - E-256: the secrets scan and the release test's gate guard (U-46, U-58).

  Add the new section 3 lines. -- AC 11.

**Acceptance Criteria:**
- AC 1. Given the demo with steps 1 and 2a, when the route spec passes the gate and presses "Enter the demo", then the header shows "List starts fresh" over "Not due" with the guide on. The spec opens stop-buying, approves the recommended option and agrees in the large-amount step. The row then leaves the list with the count marked "Changed", the header shows a time with its zone (no date, no countdown), and the newest log entry reads "By Demo visitor. Channel: Sam's screen." The marker line is checked under `OCD_DEMO_GUIDE=named`.
- AC 2. Given the same open tab, when the host check restores at the due time, then a reload during the restart shows the short page and returns to the same view, still signed in. The banner then shows once, the header shows "Not due", and the rows equal `open_decisions`.
- AC 3. Given two browsers with stop-buying open, when both agree together, then one is applied and the other shows the one refusal message. The guide part is checked under `OCD_DEMO_GUIDE=named`.
- AC 4. Given at least 3 presses at the same moment, when they are made, then each is applied, failed or refused, at most one per decision applies, and the rows are all before or all after (E-252).
- AC 5. Given the outside job, when it runs, then it alerts on a `differs` row, on `compared: false`, on a count that differs from `open_decisions` while nothing is due (AD-21), and on a live reading older than 3,600 s (DW-125), and passes otherwise.
- AC 6. Given the host's env files, when the scan runs over the deploy output, the host-check log, the readable CI logs and every tracked file, then it finds no secret and prints no value (U-46).
- AC 7. Given the outside job, when it runs in any case of its tests, then no output holds the gate password, the cookie, the shared password or a token; `outside.json` holds its six keys of counts and instants; and without the gate cookie it answers 404 with the gate on and off. The cases of `proxy.test.sh` 17b and 18 stay green (U-49).
- AC 8. Given an open gate, when the release test runs, then it fails at `gate` and asks nothing else. A FAIL line holds names, check names and counts only (U-58).
- AC 9. Given a stack, when `executor-timing.sh` runs, then it prints both times and passes only when each is under 5 s. The live figures go in this spec and the addendum (DW-445).
- AC 10. Given `DEMO_WEATHER_SERVICE=nws` and the bare gateway address, when the instance's feed runs through the gateway, then a `good` reading arrives and the outside check's `reading` passes. A config without the three names writes them empty (DW-320).
- AC 11. Given the results, when the story is done, then E-250 to E-256 are in the addendum, and the live steps are under `## Verification` `(lead, live)`.

### Review Findings

Code review 2026-12-09 (full-opus; layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 54 rows, 26 entries after grouping: high 1, medium 6, low 19; 23 rows rejected). Every patch was applied in the review pass, and each new or changed pin was observed red under a mutation (see `## Verification`).

- [x] [Review][Patch] [high] AD-22: `route.spec.mjs` checked the by-line sentence word for word after the catalog-key check of the same line; only "Demo visitor" is marked fixed (EXPERIENCE) -- the literal assertion is removed, and the header says the by-line of `log.by.screen` [demo/tests/browser/route.spec.mjs:150]
- [x] [Review][Patch] [medium] `route.test.sh`'s `no_secret` searched for `zz-no-password`: `shared_pw` was set only inside the `api_get` subshells -- `start_stack` now reads the shared password in the main shell and fails when sign-in.json gives none [demo/tests/route.test.sh:start_stack]
- [x] [Review][Patch] [medium] the line-shape pin let any text follow PASS for every check -- only `PASS task-checks <n> task checks, <m> rows` may carry text [ci/tests/demo-outside-check.test.sh:356, ci/tests/demo-outside-figures.test.sh:292]
- [x] [Review][Patch] [medium] the step-name loop imported `ci/steps.py` by a relative path (zero cases from another folder) and tied the lists one way -- `"$root/ci"`, and one exact comparison of `deploy.sh`'s `step_names` with `STEPS` [ci/tests/demo-deploy-update.test.sh:336]
- [x] [Review][Patch] [low] `outside-check.py` docstring: the figure reads are in step 4 before the one sign-out (no step 5a), the Output line shows the `task-checks` PASS text, the `decisions` sentence reads whole; the test header's "ten lines" is now thirteen [demo/outside-check.py:13-56, ci/tests/demo-outside-check.test.sh:7]
- [x] [Review][Patch] [low] the `press-rows.sh` header pin could not fail -- each helper's header sentence is now grepped [ci/tests/demo-presses.test.sh:329]
- [x] [Review][Patch] [low] `executor-timing.sh` printed "the instance could not be read" for a method that failed before it logged both times -- `method 0` gives `FAIL executor-timing test did not pass`; a case added [demo/executor-timing.sh:52]
- [x] [Review][Patch] [low] a QA case label named the saved-copy check, which it does not assert [ci/tests/demo-outside-figures.test.sh:283]
- [x] [Review][Patch] [low] `presses.py` signed the reader's token out twice when the options could not be read -- the sign-out follows the options check; the case counts one sign-out [demo/presses.py:run]
- [x] [Review][Patch] [low] a press whose barrier broke kept its token -- it signs out [demo/presses.py:Press.run]
- [x] [Review][Patch] [low] `spread_ms` was described as the time between requests sent; it is taken when each press leaves the barrier, before its connection opens -- the docstring says so [demo/presses.py:35]
- [x] [Review][Patch] [low] `presses.py`'s `Report` repeated `outside-check.py`'s (Rule 2) -- it extends `oc.Report` [demo/presses.py:Report]
- [x] [Review][Patch] [low] the `dw320keep` case and a label said "keeps" and "written them": the first deploy sent the names empty -- the labels say "writes" [ci/tests/demo-deploy-update.test.sh:376-395]
- [x] [Review][Patch] [low] the bad-config cases were named "one line" and counted none -- they count the lines [ci/tests/demo-deploy-update.test.sh:334]
- [x] [Review][Patch] [low] `secrets-scan.py` skipped a folder it could not list and a named link to a folder with no FAIL line, and printed one FAIL line per value of a name -- both are `unreadable` FAIL lines, a file holding a name is one line, and a tracked file missing from the checkout is not listed; three cases added [demo/secrets-scan.py:listed_files, main]
- [x] [Review][Patch] [low] E-252 said the statuses are written in capitals (the read groups them in capitals; the stored value is `Cancelled`), and `presses.py`'s comment said the same [addendum E-252, demo/presses.py:rows_verdict]
- [x] [Review][Patch] [low] E-256 said the owner runs `./reset.sh` after a FAIL -- the lead does, at once (live step 8) [addendum E-256]
- [x] [Review][Patch] [low] US spelling: "canceled" in E-252 and in `presses.py`'s output and its tests [addendum E-252, demo/presses.py, ci/tests/demo-presses.test.sh]
- [x] [Review][Patch] [low] section 3's older line still listed more than two presses as untested above the new line -- it points to E-252 [addendum section 3]
- [x] [Review][Patch] [low] `route.spec.mjs`'s header said the sampling starts at the press; it starts after the press's checks [demo/tests/browser/route.spec.mjs:14]
- [x] [Review][Patch] [low] `route.test.sh`'s PASS text "the live reading is fresh": the reading passes on the restore or the capture time on a stack -- the text names the three references [demo/tests/route.test.sh:route]
- [x] [Review][Defer] [medium] `reading` takes the latest of `dataTime`, `restoredAt` and `capturedAt`, so on a demo restored at least hourly a stale weather reading never alerts (the residual-risk text understates it) [demo/outside-check.py:check_reading] -- deferred: DW-539 decision-pending owner=burndown (spec-bound; a residual of DW-125)
- [x] [Review][Defer] [medium] `race.spec.mjs`'s guide test reads the page the race test left (serial mode), so it is not self-contained (Rule 19) [demo/tests/browser/race.spec.mjs:114] -- deferred: DW-540 by-design (the spec makes the guide part its own skipped test of the race's losing tab; it fails red, never green)
- [x] [Review][Defer] [medium] `demo/tests/route.test.sh`, the only real-runtime run of AC 1 to 4 and 10, runs in no CI workflow [demo/tests/route.test.sh] -- deferred: occurrence on DW-82 (routed burndown)
- [x] [Review][Defer] [low] `presses.py` fails `outcomes` on a second 200 for one decision, though a press queued behind a failed (put-back) apply may then apply [demo/presses.py:run] -- deferred: DW-541 by-design (the intent contract's "at most one 200 per decision")

Rejected:
- `low` (blind, edge) `deploy.sh` always sends the three names, so an `up` or `update` of a ref older than Story 18.8 stops at that ref's configure -- a rollback past 18.8 is not a planned act (E-249 is live on 18.10); a guard would be new complexity. reopen_if: a deploy of a pre-18.8 ref is needed.
- `low` (blind, auditor) the Auto Run Result's totals and footprint list predate QA -- the QA block holds the new totals, and the fix would edit the spec under review; the runner's contract lists the footprint extensions.
- `low` (edge) Basic-auth base64 forms of a secret are not searched -- nothing the scan covers logs an Authorization header.
- `low` (edge) `ChangesStopped()` raising in the session lets the run go on -- the class is part of the product; the Executor refuses a stopped instance itself.
- `low` (edge) an unreadable expected file counts as no deadline -- the count then differs and still alerts.
- `low` (edge) a kind with more than one open decision -- the spec's count rule (AD-21), measured 2 on a stack (E-253); the fix would edit the spec.
- `low` (edge) the workflow's default-branch `expected/` against an older deployed label -- the supplied files do not change after release.
- `low` (edge) the added reads may push the workflow past its 10 minutes when the demo hangs -- a killed run is a failed run, which is the alert.
- `false` (edge) an empty kpis list or a null humidity check alerts "not shaped" -- a listed area with no task check is wrong on the demo; the alert is the intent.
- `low` (edge) a reference later than `serverTime` -- every time comes from the instance's one clock (AD-3).
- `low` (edge) a press thread outliving its join, the other decision changing order lines, a cancel amount without cents, a timeline write that throws -- none is reachable on the demo's steps 1 and 2a (AD-15 money always has cents); each fix adds branches.
- `low` (edge) a source of the bare gateway address under the forecast-path rule passes the config check -- the spec defines only the `nws` rule; `weather` and `reading` alert on the result.
- `low` (edge) without `DEMO_RELEASE_DETAIL` the detail is not kept -- the spec says "if it is set"; live step 8 sets it.
- `low` (verification-gap) the executor-timing refusal is checked with canned output only -- the Executor refuses a stopped instance too; the fix adds a branch.
- `low` (verification-gap) cases inside one tier-1 file share its scratch folder -- the file is the test unit, creates and removes all its state, and a moved case fails red.
- `low` (auditor) `decisions` prints SKIP without the `decisions` feature, where the spec arms it on `startsFreshAt` alone -- recorded under Implement-stage choices; it matches AD-21 (no loaded kind, nothing to compare) and the spec's own `nws` part (step 1, exit 0); the fix would edit the spec.
- `low` (auditor) the other-host-name pin covers the story's files only -- older files in `demo/` hold legitimate public names (the repository host, the font license, the vendor); no named harm.
- `low` (auditor, partial) "afterwards" in the new section's intro -- the same phrase as the six earlier Epic 18 sections, and a US form too.

## Spec Change Log

## Review Triage Log

### 2026-12-09 -- Review pass
- verdicts: 31 findings -- high 0, medium 8, low 18, false 3, maybe-false 2 (the intent layer's report is descriptive and has no findings)
- findings:
  - `[medium]` `patch` (blind, edge x2) `OCUDOCKET_STEPS` of `1 2a` or `1, 2a` passes the name check in `deploy.sh` (the loop splits on spaces) -- fixed: a character outside `[a-z0-9,-]` is refused; two refused cases added to `demo-deploy-update`.
  - `[medium]` `patch` (blind, verification-gap) `deploy.sh`'s `step_names` is a second copy of `ci/steps.py` `STEPS` and nothing ties them -- fixed: one case per name in `ci/steps.py` must pass the config checks.
  - `[medium]` `patch` (blind, edge) `check_decisions` raises on a missing or broken `expected-count.py` and ends the run before the sign-out and the later checks -- fixed: any failure to load or read is `ALERT decisions the expected files could not be read`; `NoExpected` keeps its own text.
  - `[medium]` `patch` (edge) a raise in a figure read would skip the one sign-out -- fixed: the reads and the sign-out are in `try`/`finally`.
  - `[medium]` `patch` (blind, edge, verification-gap) `secrets-scan.py` drops a secret when two env files give one name two values -- fixed: secrets are `(name, value)` pairs; a case added.
  - `[medium]` `patch` (blind, edge, verification-gap) a file that cannot be read, or is over 256 MiB, is skipped and still counted in `PASS secrets <n> files` -- fixed: it is a `FAIL secrets <path> unreadable|too-large` line; an unreadable-file case added (skipped as root).
  - `[medium]` `patch` (verification-gap, Rule 19) the route-files pin "figure reads come before the one sign-out" compared the two `def` lines and the first call, so it could not fail on the order -- fixed: the grep matches the call lines only and needs exactly three; the sign-out moved above the reads goes red.
  - `[low]` `patch` (blind) the `decisions` paragraph of the `outside-check.py` docstring is broken and omits two SKIP texts -- fixed.
  - `[low]` `patch` (blind) `demo/tests/release.test.sh` reads the mode with BSD `stat` first -- fixed: GNU form first, as the other tests do.
  - `[low]` `patch` (blind) a `printf` in `demo-secrets-scan` writes a file nothing reads -- removed.
  - `[medium]` `reject` (blind, edge x2, edge claim) the reading's age takes the latest of `dataTime`, `restoredAt` and `capturedAt`, so restores can hide a dead feed -- by-design: the spec's Design Notes decide it (a restore brings back an older reading until the first fetch); the `weather` check's gateway-log half covers the feed's calls.
  - `[low]` `reject` (blind) `decisions` prints SKIP when the status answer has no `startsFreshAt` -- the spec says "otherwise SKIP"; the status check owns the shape of that answer.
  - `[low]` `reject` (edge) a visitor's press between the status read and the decisions read gives a false `N open, expected M` -- a window of milliseconds; the fix adds a second status read.
  - `[low]` `reject` (blind, edge, edge claim, verification-gap) the release test's gate guard reads a 5xx or the short page as "the gate is off" -- spec-bound ("any other answer"); the lead runs it by hand outside a restore; `reopen_if=` the guard is run during a restore and misleads.
  - `[low]` `reject` (edge) `presses.py` raises `TypeError` when the status envelope has no `dataset` or `asOf` -- the envelope always holds both (AD-14); a status without them already fails the `fresh` check.
  - `[low]` `reject` (edge) `parse_rows` drops a status name outside its pattern -- the statuses are the table's fixed words.
  - `[low]` `reject` (edge) the log window may drop old ids between the two reads -- the log is read newest first and a run adds under ten entries.
  - `[low]` `reject` (edge) JSON-escaped forms of a secret are not searched -- the secrets are hexadecimal or generated words; the fix adds forms.
  - `[low]` `reject` (edge) `executor-timing.sh` may leave test rows if the session aborts -- the class cleans its own rows and the header says `./reset.sh` follows every run.
  - `[low]` `reject` (edge) `route.test.sh` reports a null `capturedAt` as "no live reading" -- the same text, a rare cause.
  - `[low]` `reject` (blind) `release-test.py`'s detail file is not truncated before the run, so a raise leaves the last run's file -- a raise is not a path the test takes; the lead reads the file with the run.
  - `[low]` `reject` (blind) `route.test.sh` `spec_green` wants `1 passed, 1 skipped` and Story 19.1 will make it 2 and 0 -- the stack test never sets `OCD_DEMO_GUIDE`; the guide part runs only in the lead's live pass.
  - `[false]` `reject` (blind) the result section of this spec still reads `ready-for-dev` -- it is written at finalize.
  - `[low]` `reject` (verification-gap) AC 2's recorded mutation stops at the first assertion of step 4 and is not the planned "reload skipped" -- the recorded one is the failure the matrix names ("no `fresh` sample before the screen returns"), and the line exists.
  - `[low]` `reject` (verification-gap) partial mutation evidence for AC 4's `log`, `list` and `stopped`, AC 6's `--tracked` and `--env-stdin`, AC 8's text and detail file, AC 10's `deploy-host.sh` -- Rule 19 asks one demonstrated mutation per AC, and each has one.
  - `[low]` `reject` (verification-gap) "decides the same near 1970, 2026 and 2099" asserts only that three verdicts are equal -- the verdicts themselves are pinned in the cases before it.
  - `[low]` `reject` (verification-gap) the 1-second spread bound in `demo-presses` may flake on a loaded runner -- the bound is the door's own clock, on loopback.
  - `[false]` `reject` (blind) the secrets scan keeps a trailing `# comment` as part of an env value -- the host's env files hold bare values (written by `deploy-host.sh`).
  - `[false]` `reject` (verification-gap) the route and race specs have no test host in tier 1 -- they run under `route.test.sh`, as `fresh.spec.mjs` runs under `stack.test.sh`.
  - `[maybe-false]` `reject` (edge) `deploy.sh`'s unquoted `${steps_list//,/ }` may glob -- the character check now runs first and refuses `*` and `?`.
  - `[maybe-false]` `reject` (edge) a hang in a task-check read leaves the token live -- the client has a request timeout; the `finally` covers a raise.
  - intent-alignment layer: descriptive; it reports reading A (tooling and local proof, with the live steps written for the lead) as the one the diff implements and every live surface as pending, as the spec says. No finding.

## Design Notes

**Governing ADs:**
- AD-24: the proxy, the gate, the host check's restore, the scheduled job's reads and alerts, and `demo/` only.
- AD-21: the expected count comes only from the loaded kinds' `expected/` files.
- AD-16: token sign-in, `sign-in.json`, the by-line "Demo visitor", and one tab's tokens.
- AD-10 and AD-11: one command at a time, one refusal code and message, the put-back, and the stop.
- AD-12: the restore.
- AD-14: the status call is closed; no field is added.
- AD-15 and AD-22: tests name a state through catalog keys.
- AD-22 and AD-23: tiers, `ci/stack.sh`, and steps switched on by configuration.
- AD-3: the reading's time is the fetch time; checks read no clock.

No AC contradicts an AD's Rule. The DW-445 run writes test rows in the live instance, a lead act under ruling U-137 that `./reset.sh` undoes. AD-24's "sets nothing on a running instance" still binds every demo tool and the host check.

**Decided in-stage:**
- **The count rule.** Features whose own file names `<kind>.deadline` give one open decision each on the supplied dataset. This is checked on a stack (E-253); the "one each" part is an inference until then.
- **The reading limit is 3,600 s**, the same as the gateway-log half: 6 fetches at 10 minutes, and a third of the tile's 3-hour stale mark. `restoredAt` and `capturedAt` count as references, so a restore does not alert in the minute before the first fetch.
- **The log entry is read through `GET /v1/log`** with the tab's token. The screen has no log view until Epic 17. This is the served text of the log (AD-15).
- **`compared: false` alerts.** The demo always runs the supplied dataset on the default date, so an unchecked task check is wrong on the demo.
- **DW-320 covers three names.** `OCUDOCKET_WEATHER_SOURCE` fails the same way, and when it is empty no fetch is made, the safe state.
- **The many-presses check works from outside, plus one host read** of line statuses for the all-or-nothing rows. Stop-buying's `cancel` is the option pressed, because it changes statuses.
- **New tier-1 files**, because `demo-files.test.sh` and `demo-outside-check.test.sh` are near the 1000-line limit.

**Veto-window items (the spec proceeds on the working default):**
1. **The guide's marker and its naming of the next item** (AC 1, AC 3) do not exist until Epic 19's Story 19.1. The specs carry these checks in their own test, skipped with its reason unless `OCD_DEMO_GUIDE=named`. The live pass now is "passed, 1 skipped". Whoever deploys Story 19.1 (or Epic 30's release run) runs the specs with `named`. This adds no AC to Story 19.1.
2. **Live writes for the measurements**: presses, a race and the executor test run on the gated demo, each followed by a restore.
3. **Public text**: the new checks' output words, the addendum rows, and the release test's narrower FAIL text.
4. **Secrets handling**: the scan reads the host's env files, and on the workstation it gets them through stdin over the lead's ssh, never a command line.

**Ledger inbox:**
- DW-125: the `reading` check, matrix row "Stale reading", AC 5, E-253.
- DW-320: the deploy change, matrix row "DW-320", AC 10, E-254.
- DW-445: `executor-timing.sh`, AC 9, E-255, and live step 7.
- Declined DW-74: built by the Epic 18 burn-down story (story size; lead ruling 2026-12-09)
- Declined DW-81: built by the Epic 18 burn-down story (story size; lead ruling 2026-12-09)
- Declined DW-82: built by the Epic 18 burn-down story (story size; lead ruling 2026-12-09)
- Declined DW-95: built by the Epic 18 burn-down story (story size; lead ruling 2026-12-09)
- Declined DW-120: built by the Epic 18 burn-down story (story size; lead ruling 2026-12-09)
- Declined DW-332: built by the Epic 18 burn-down story (story size; lead ruling 2026-12-09)
- Declined DW-333: built by the Epic 18 burn-down story (story size; lead ruling 2026-12-09)
- Declined DW-393: built by the Epic 18 burn-down story (story size; lead ruling 2026-12-09)
- Declined DW-394: built by the Epic 18 burn-down story (story size; lead ruling 2026-12-09)
- Declined DW-395: built by the Epic 18 burn-down story (story size; lead ruling 2026-12-09)
- DW-188 is held (BI stretch) and not built.

**Rule 2 (siblings extended):**
- `outside-check.py` gains checks.
- `presses.py` loads it by path, as `capacity-test.py` and `release-test.py` do.
- `route.spec.mjs` and `race.spec.mjs` follow `fresh.spec.mjs` and copy the selectors of `decision-list.spec.ts`, with the reason in the Code Map.
- `press-rows.sh` and `executor-timing.sh` source `session.sh`.
- `route.test.sh` sources `overlay.sh` and reuses `host-check.test.sh`'s cron run.
- The tier-1 door moves to `demo-outside-lib.sh` and is shared.
- `expected-count.py` copies only the path rule of `ocudocket_io/expected.py`, with the reason in the Code Map.
- The stand-in gains a site.

**Integration ACs, Consumed-by / Consumes:**
- Consumes:
  - the instance's status, decisions, log, approve and task-check calls (Epics 1, 5-8 and 12);
  - the feed (Epic 7);
  - `outside-check.py` (18.6), `overlay.sh`, the host check (18.4), `deploy.sh update` (18.8) and `release-test.py` (18.7).
- Integration ACs:
  - the outside check reads a real stack's task checks and list and passes with 4 and 2 (`route.test.sh route`);
  - the instance's feed reads through the real gateway's `nws` rule and the outside check sees a fresh reading (`route.test.sh nws`).
- Consumed-by:
  - Epic 30: the release run uses the route specs, the outside job, the secrets scan and the gated release test;
  - Story 19.1's deploy: `OCD_DEMO_GUIDE=named`;
  - the Epic 18 burn-down story.

## Verification

**Commands:**
- `(loop) bash ci/tests/demo-outside-check.test.sh` -- expected: all PASS
- `(loop) bash ci/tests/demo-outside-figures.test.sh` -- expected: all PASS
- `(loop) bash ci/tests/demo-presses.test.sh` -- expected: all PASS
- `(loop) bash ci/tests/demo-secrets-scan.test.sh` -- expected: all PASS
- `(loop) bash ci/tests/demo-release-test.test.sh` -- expected: all PASS
- `(loop) bash ci/tests/demo-deploy-update.test.sh` -- expected: all PASS
- `(loop) bash ci/tests/demo-deploy.test.sh` -- expected: all PASS
- `(loop) bash ci/tests/demo-deploy-checks.test.sh` -- expected: all PASS
- `(loop) bash ci/tests/demo-route-files.test.sh` -- expected: all PASS
- `(loop) bash ci/tests/demo-files.test.sh` -- expected: all PASS
- `(loop) bash ci/tests/demo-superset-files.test.sh` -- expected: all PASS
- `(loop) bash ci/static-checks.sh` -- expected: exit 0 (hermetic rules b and c, and section 8)
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/proxy.test.sh` (timeout 600000) -- expected: all PASS, nothing left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/route.test.sh route` (timeout 600000) -- expected: all PASS, a ROUTE line, no `demo189r` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/route.test.sh presses` (timeout 600000) -- expected: all PASS, RESULT presses, no `demo189p` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/route.test.sh nws` (timeout 600000) -- expected: all PASS, no `demo189w` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/route.test.sh timing` (timeout 600000) -- expected: all PASS, a TIMING line, no `demo189t` left
- `(once) TMPDIR="$SCRATCH" bash demo/tests/host-check.test.sh outside` (timeout 600000) -- expected: all PASS
- `(once) TMPDIR="$SCRATCH" bash demo/tests/release.test.sh demo` (timeout 600000) -- expected: all PASS
- `(once) TMPDIR="$SCRATCH" bash demo/tests/stack.test.sh` (timeout 600000) -- expected: all PASS
- `(once) TMPDIR="$SCRATCH" bash demo/tests/deploy.test.sh update` (timeout 600000) -- expected: all PASS
- `(once) bash ci/tests/addendum.test.sh` -- expected: all PASS
- `(once) bash ci/tests/static-checks.test.sh` -- expected: all PASS
- `(once) for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null || echo "FAIL $t"; done` (timeout 600000) -- expected: no FAIL line
- `(once) for t in ci/tests/[n-z]*.test.sh; do bash "$t" >/dev/null || echo "FAIL $t"; done` (timeout 600000) -- expected: no FAIL line

`$SCRATCH` is the session scratchpad. Run one stack test per call, and never two in one message. Nothing contacts the live demo. No slot is used.

**Lead, live** (stages never contact the server). U-37 applies: ssh as the deploy user only, the gate ON, Coming soon at `/`, no sudo, no spending, no DNS change, no other server. Wait for "nothing due" (`startsFreshAt` null) before each step that presses.
1. `(lead, live)` In the deploy config (outside the repository), set:
   - `OCUDOCKET_STEPS=1,2a`
   - `DEMO_WEATHER_SERVICE=nws`
   - `DEMO_WEATHER_UPSTREAM=<the weather service's https address>`
   - `OCUDOCKET_WEATHER_SOURCE=http://gateway:8090`

   Then run `bash demo/deploy.sh --config <file> --ref <commit> update 2>&1 | tee <scratch>/deploy.out`.
   - Pass: exit 0, `installed`, a new label, exposure 0 failed.
2. `(lead, live)` From a scratch copy of `demo/tests/browser/` (as `stack.test.sh` runs it): `OCD_DEMO_SPEC=route.spec.mjs OCD_DEMO_PROXY_URL=https://demo.ocudocket.com DEMO_GATE_PASSWORD=<from the host> OCD_DEMO_ROOT=<repo> OCD_DEMO_TIMELINE=<scratch>/route.txt ./node_modules/.bin/playwright test -c playwright.config.mjs`.
   - Pass: 1 passed, 1 skipped (the guide part), until Story 19.1 is deployed.
3. `(lead, live)` The same with `OCD_DEMO_SPEC=race.spec.mjs`. Pass: as in step 2.
4. `(lead, live)` `DEMO_GATE_PASSWORD=... DEMO_PRESSES_ROWS="ssh <host> 'cd ~/<dir> && bash demo/press-rows.sh'" python3 -I demo/presses.py https://demo.ocudocket.com`.
   - Pass: exit 0.
   - Record: the RESULT line.
5. `(lead, live)` After the restore, run `python3 -I demo/outside-check.py https://demo.ocudocket.com`. Without the cookie, `curl -s -o /dev/null -w '%{http_code}' https://demo.ocudocket.com/_demo/outside.json` must give 404.
   - Pass: `alerts=0`, with PASS `task-checks` (4 task checks), `decisions` (2), `reading` and `weather`.
6. `(lead, live)` On the host, read the gateway's log. It must show only the three NWS path kinds, with 200.
   - Record: the number of stations tried.
7. `(lead, live)` DW-445: on the host, in the deploy root, run `bash demo/executor-timing.sh`, then `./reset.sh`.
   - Record: both times, here and in a new addendum row. Each must be under 5 s; a failed bound is a finding to report, never tuned.
8. `(lead, live)` U-58: `DEMO_GATE_PASSWORD=... DEMO_SHIPPED_PASSWORD=... DEMO_RELEASE_DETAIL=<scratch>/release.detail python3 -I demo/release-test.py https://demo.ocudocket.com`.
   - Pass: six PASS.
   - On a FAIL: run `./reset.sh` on the host at once, send the detail file to the owner through the Contest Planner, and put nothing in a public log.
9. `(lead, live)` U-46:
   - on the host: `python3 -I demo/secrets-scan.py --env-file .env --env-file demo/.env demo/log`;
   - on the workstation: `ssh <host> 'cat ~/<dir>/.env ~/<dir>/demo/.env' | python3 -I demo/secrets-scan.py --env-stdin --tracked <scratch>/deploy.out <scratch>/ci-logs`, where the folder holds `gh run view --log` of the latest `ci` and `demo-check` runs.
   - Pass: PASS secrets, twice.
10. `(lead, live)` Record the live figures in new rows after E-256. Mirror the config lines (`nws`, the steps, the source) into the Contest Planner's `demo-host/deploy` notes (U-82). Raise any FAIL or alert to the owner through the Contest Planner.

**Shared surfaces:**
- `outside-check.py`'s `CHECKS` (13 lines now): `demo-outside-check.test.sh`, `host-check.test.sh outside`, `proxy.test.sh` 19d, and `demo-superset-files.test.sh`'s last-check pin;
- `release-test.py`'s FAIL text and its gate step: `demo-release-test.test.sh` and `release.test.sh demo` step 3;
- `deploy.sh`'s names and messages: the `demo-deploy*` tier-1 cases;
- `overlay.sh`;
- the weather stand-in;
- `demo/tests/browser/` (`stack.test.sh` copies every spec);
- the `ci/tests/*.test.sh` glob;
- the addendum's section 3 and the new rows.

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Throwaway environments:** the stacks `demo189r`, `demo189p`, `demo189w` and `demo189t`, plus those the once-commands start (`demo181`, `demo186o`, `demo187`, `ocd-epic18-proxy-*`, `ocd-epic18-deploy-*`). Each test starts and removes its own. Presses, resets and the executor test run only there.

**Planned mutations (Rule 19; the implement stage observes and records each):**
- AC 1: the header assertion accepts "Not due" after the press → `route.test.sh route` red.
- AC 2: the reload skipped → no `fresh` sample is seen, and the route part goes red.
- AC 3: the refusal check accepts two applied → the race part red, with a door in tier 1.
- AC 4: `outcomes` allows two 200s on one uid → `demo-presses` red. The rows check accepts any change → the 171 case red.
- AC 5: `mark == "differs"` dropped → `demo-outside-figures` red. The count compared with `>=` → the "count differs" case red. `READING_AGE_LIMIT` compared with `>=` → the 3,600 s case red.
- AC 6: only the literal form searched → the percent-encoded case red.
- AC 7: the token added to a SKIP text → the no-secret case red.
- AC 8: the gate guard removed → the gate-off case red.
- AC 9: the bound compared with `<=` → the 5.000 case red.
- AC 10: `is_set` kept for the three names → the DW-320 case red. The stand-in's `:8081` site removed → the `nws` part red (no `weather-source` reading after the capture).
- AC 11: one row id removed → `demo-route-files` red.
- The guide test under `named` has no mutation: the marker does not exist before Story 19.1. Recorded as such.

**Mutations observed (Rule 19; the implement stage, 2026-12-09; each applied to one file, observed red, restored with a copy, tree byte-identical):**
- mutation: AC 1 -- `demo/tests/browser/route.spec.mjs` step 3 accepts "Not due" after the press (`.not.toHaveText(` made `.toHaveText(`) -> `route.test.sh route` red: the route spec failed at "step 3: the header time is a clock time and a short zone", with no timeline and no restore line.
- mutation: AC 2 -- the sampler's sighting of the short page never counts, and the wait is cut to 100 s (`Promise.race([firstFresh, timer])` replaced) -> `route.test.sh route` red: "step 4: no sample was the short page before the 540 s were up: the host check did not restore".
- mutation: AC 3 -- `demo/tests/browser/race.spec.mjs` accepts two applied (`.toBe(1)` made `.toBe(2)` on the count of Done. notices) -> `route.test.sh presses` red: the race spec failed at "one notice is Done.: exactly one press is applied" (expected 2, received 1). The tier 1 door: `demo-presses` has the case "two 200s on one decision is a FAIL".
- mutation: AC 4 -- `presses.py` `outcomes` allows two 200s on one uid (`elif doubles:` made `elif False:`) -> `demo-presses` 2 FAIL (the two-200s case and the log case). `rows` accepts any change (an early `return "PASS"` before the figure check) -> `demo-presses` 8 FAIL, among them 171 and 173 cancelled lines, a status that rises, and the 172 case, whose text is no longer `172 changed`.
- mutation: AC 5 -- `mark == "differs"` dropped -> `demo-outside-figures` 6 FAIL; the count compared with `>=` (`elif got >= want`) -> 9 FAIL; `age >= READING_AGE_LIMIT` -> 3 FAIL (the 3,600 s cases); `compared: false` no longer alerts -> 2 FAIL.
- mutation: AC 6 -- only the literal form searched (`forms()` returns the value alone) -> `demo-secrets-scan` 4 FAIL (the percent-encoded, small-hex, slash-kept and + cases).
- mutation: AC 7 -- the token added to a SKIP text (`decisions` printing `a change waits for the reset <token>`) -> `demo-outside-figures` 2 FAIL, one of them the no-secret case ("2 leaks in 93 outputs").
- mutation: AC 8 -- the gate guard removed (`if gate_is_on(door) is False:` made `if False:`) -> `demo-release-test` 4 FAIL (among them the guard's first request, the gate-off case and its one request).
- mutation: AC 9 -- the bound compared with `<=` (`t + 0 <= b + 0`) -> `demo-presses` 2 FAIL (the 5.000 cases for the applied and the put-back run).
- mutation: AC 10 -- `is_set` kept for the three names (`if is_sent "$n"` made `if is_set "$n"` in both sends) -> `demo-deploy-update` 2 FAIL (the empty lines after an `up` and after an update that dropped the names). The stand-in's `:8081` site moved (`:8081 {` made `:8082 {`) -> `route.test.sh nws` red: "no live reading of the weather source in 240 s" and the gateway's log case (`grid=2 stations=0 observation=0 not200=2`).
- mutation: AC 11 -- one row id removed (`| E-253 |` made `| E-299 |`) -> `demo-route-files` 3 FAIL.
- The guide's tests under `OCD_DEMO_GUIDE=named` have no mutation: the marker and the naming of the next item do not exist before Story 19.1. Recorded as such.
- mutation: review patch, secrets of one name with two values -- `main` keeps one value per name again (an env file's names replace the earlier ones) -> `demo-secrets-scan` red ("same name"); an unreadable file skipped without a FAIL line -> red ("unreadable").
- mutation: review patch, route-files order pin -- the sign-out moved above the figure reads in `run` -> `demo-route-files` red ("the order of the reads and the sign-out").
- mutation: review patch, `deploy.sh` step names -- the cases `OCUDOCKET_STEPS=1 2a` and `1, 2a`, and one case for each of the eight names in `ci/steps.py`, are in `demo-deploy-update`; the character check dropped makes the `1 2a` and `1, 2a` cases red (the loop splits on spaces and every item is known).

**QA stage (2026-12-09; each mutation applied to one file, observed red, restored with a copy, tree byte-identical):** every AC 1 to 11 has a pinning test and a recorded mutation above. The two review patches that had no test of their own now have one, and the `too-large` branch of the scan had none.
- (QA) `ci/tests/demo-outside-figures.test.sh` -- 9 new cases: a scratch copy of `outside-check.py` whose `expected-count.py` is missing, does not parse, raises on import or has no `open_decisions` gives `ALERT decisions the expected files could not be read`, loses no other check, asks no list and signs out once (4 x 2); a reader that raises `SystemExit` still lets the one sign-out go out (the `try`/`finally`). Now 101 PASS (was 92).
- (QA) `ci/tests/demo-secrets-scan.test.sh` -- 1 new case: a sparse file over 256 MiB is `FAIL secrets <path> too-large`, failed=1. Now 37 PASS (was 36).
- mutation: AC 5 (review patch, the reader that cannot be read) -- `except Exception` in `check_decisions` narrowed to `except OSError` -> `demo-outside-figures` 8 FAIL (the four readers, both cases each).
- mutation: AC 5 (review patch, the one sign-out) -- the `try`/`finally` around the figure reads and the sign-out made plain sequence -> `demo-outside-figures` 1 FAIL ("a reader that raises what is not an Exception still lets the one sign-out go out").
- mutation: AC 6 (the size bound) -- `MAX_FILE` doubled to 512 MiB -> `demo-secrets-scan` 1 FAIL ("too-large").
- mutation (re-demonstrated, still current): AC 5 `age > READING_AGE_LIMIT` made `>=` -> `demo-outside-figures` 3 FAIL (the 3,600 s cases); AC 8 the gate guard removed (`if False:`) -> `demo-release-test` 4 FAIL; AC 9 the bound compared with `<=` -> `demo-presses` 2 FAIL (the 5.000 cases).
- The stack parts (`route.test.sh` route, presses, nws, timing) and the Chromium specs were not re-run: the implement stage ran each after its last patch, and QA changed no file they use.

**Code review (2026-12-09; each mutation applied to one file, observed red, restored with a copy, tree byte-identical):** after the review patches, `demo-outside-check` 255 PASS, `demo-outside-figures` 101, `demo-presses` 89 (was 88), `demo-secrets-scan` 40 (was 37), `demo-deploy-update` 114 (was 113), `demo-route-files` 79, `addendum` 139, `tier-checks` 85, and `demo/tests/route.test.sh route` 20 PASS with its ROUTE line (press to fresh 67.2 s, fresh to return 7.8 s), the shared password now searched and `PASS secrets 1616 files 2 secrets`, no `demo189r` left.
- mutation: AC 7 (review patch, the line shape) -- `status` given a PASS text (`report.put("status", "PASS", "extra")`) -> `demo-outside-check` red ("every output line is PASS <check> (text only for task-checks: its two counts) ...").
- mutation: AC 4 (review patch) -- the reader's sign-out moved back above the options check -> `demo-presses` red ("... and the reader signs out once": 2); the `press-rows.sh` header sentence changed -> red ("the header does not say what it writes"); the `method 0` branch of `executor-timing.sh` removed -> red ("method 0 with no logs").
- mutation: AC 6 (review patch) -- `os.walk` without `onerror`, the named-path check removed, the per-file name set removed -> `demo-secrets-scan` 3 FAIL ("unlistable folder", "link to a folder", "both values in one file").
- mutation: AC 10 (review patch, the step names) -- `step_names` in `deploy.sh` given a ninth name -> `demo-deploy-update` red ("deploy.sh's step names are those of ci/steps.py").
- The `route.test.sh` shared-password fix has no tier-1 mutation (it is a stack test); the `route` part ran green with it, and it fails at once when sign-in.json gives no password.

**The outside check's tier 1 test, split into `ci/tests/demo-outside-lib.sh` (Story 18.9):** `ci/tests/demo-outside-check.test.sh` ran 255 PASS lines before the split (against the earlier script) and 255 after it. Sorted, the lines are the same but three pins that name the checks and paths: before, `every output line is PASS <check>, SKIP <check> <reason>, ALERT <check> <text> or alerts=<n>`, `no request carries a token but the status call's and the sign-out's` and `no request names a path outside the five calls and the sign-out`; after, `every output line is PASS <check> [<text>], SKIP <check> <reason>, ALERT <check> <text> or alerts=<n>`, `no request carries a token but the status call's, the figure reads' and the sign-out's` and `no request names a path outside the five calls, the sign-out and the figure reads`. The all-well case's order pin now lists the 13 checks (the three new ones after `weather`). Every case is kept; the new checks have their own 92 cases in `ci/tests/demo-outside-figures.test.sh`.

**Implement-stage choices (decided in-stage):**
- ci/stack.sh refuses a weather source whose host is not local since Story 7.10, which stopped the earlier demo stack tests that passed `--env OCUDOCKET_WEATHER_SOURCE=http://gateway:8090/...`. `demo/tests/overlay.sh` `overlay_up` passes the gateway's address with the host `gateway.invalid`, an alias that `demo/tests/stub-weather.yml` gives the gateway on the network inside; the instance records it at install and reaches the gateway by it. No file outside `demo/` changed for this.
- `decisions` is armed by the `decisions` feature as well as by `startsFreshAt: null`: a stack with step 1 only has no decisions area, and its list answers 404.
- The stack reads the purchase order lines' status in capitals (`ACTIVE`, `CANCELLED`); `presses.py` compares the statuses by letters, whatever their case.
- `route.test.sh route` also runs `demo/secrets-scan.py` over the stack's two env files (U-46, local figure in E-256).


**Live results (lead, 2026-12-10 UTC; label `0.1.0-pre.b6fbb2d9f763`; U-37 limits kept: gate on, Coming soon at `/`, no sudo, no spending, no DNS change):**
1. Deploy `update` of `b6fbb2d9` with steps `1,2a`, `DEMO_WEATHER_SERVICE=nws` and the gateway source: exit 0, installed on a new volume in 306 s, tasks not suspended, heartbeat moved, exposure 951 probes, 0 failed. PASS.
2. `route.spec.mjs` through the gate: 1 passed, 1 skipped (guide, U-167); press to fresh 323.9 s, fresh to return 13.1 s. PASS.
3. `race.spec.mjs`: 1 passed, 1 skipped. PASS.
4. `presses.py`: `RESULT presses count=6 applied=2 failed=0 refused=4 spread_ms=0`, `PASS rows 172 changed`. PASS (a first attempt right after the race refused with `FAIL fresh something is due`, the tool's guard, before the restore).
5. Outside check after the restore: 13 PASS (`task-checks` 4 task checks, 15 rows; `decisions`; `reading`; `weather`), `alerts=0`; `/_demo/outside.json` without the cookie: 404. PASS.
6. The gateway's log: the feed's three path kinds only, each 200, no query, one station tried. PASS.
7. DW-445: `TIMING applied=8.693 putback=12.999`, then after `./reset.sh` `TIMING applied=8.130 putback=12.447` (4 vCPU). FAIL of the 5 s bound, reported as DW-542 (escalated, for the owner); `./reset.sh` followed each run.
8. `release-test.py` under the gate: six PASS, `failed=0`. PASS.
9. Secrets scan: on the server `PASS secrets 6 files 6 secrets`; on the workstation `PASS secrets 1618 files 6 secrets`. PASS.
10. Row E-257 records these figures; the config lines are mirrored in the Contest Planner's deploy notes.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Story 18.9 adds the tools and checks for walking the demo route and reading wrong figures, proven on local stacks. Every `(lead, live)` step is still the lead's, and the live figures in E-250 to E-256 read "pending the lead's smoke".
- `demo/outside-check.py` gains `task-checks`, `decisions` and `reading` (between `weather` and `superset`), with the figure reads and the one sign-out in `try`/`finally`.
- `demo/expected-count.py` is the small reader of `expected/` that the check and the route spec share.
- Two browser specs (`route.spec.mjs`, `race.spec.mjs`), `presses.py` with `press-rows.sh`, `executor-timing.sh`, `secrets-scan.py`, and the release test's gate guard with a FAIL text of names and counts only (the detail in a mode-600 file).
- `deploy.sh` and `deploy-host.sh` always send the weather and steps names (empty when the config has none), check the step names against AD-23's eight and the `nws` source rule, and the example files document `nws`, steps `1,2a` and the bare gateway address.
- `demo/tests/route.test.sh` (parts `route`, `presses`, `nws`, `timing`), the `nws` stand-in site on `:8081` and `overlay_weather`; `ci/tests/demo-outside-lib.sh` holds the shared stand-in door.
- Addendum rows E-250 to E-256 and two new section 3 lines.

**Files changed.** `demo/outside-check.py`, `demo/release-test.py`, `demo/deploy.sh`, `demo/deploy-host.sh`, `demo/.env.example`, `demo/deploy.conf.example`, `demo/tests/overlay.sh`, `demo/tests/proxy.test.sh`, `demo/tests/release.test.sh`, `demo/tests/stub-weather.yml`, `demo/tests/stub/weather.Caddyfile`; new `demo/expected-count.py`, `demo/presses.py`, `demo/press-rows.sh`, `demo/executor-timing.sh`, `demo/secrets-scan.py`, `demo/tests/route.test.sh`, `demo/tests/browser/route.spec.mjs`, `demo/tests/browser/race.spec.mjs`; tier-1 files `ci/tests/demo-outside-lib.sh`, `demo-outside-figures`, `demo-presses`, `demo-secrets-scan`, `demo-route-files` (new) and edits to `demo-outside-check`, `demo-release-test`, `demo-deploy-update`, `demo-files`, `demo-superset-files`; the header comment of `.github/workflows/demo-check.yml`; the addendum. Footprint extensions outside `demo/`: the `ci/tests/demo-*` files, the workflow comment and the addendum.

**Review.** Patches applied: 10 (7 medium, 3 low); items deferred: 0; every rejected finding and its reason is in the Review Triage Log. Follow-up review recommended: false (seven mediums were patched on a first pass, but each is a small guard or a test with its own mutation, and the whole verification was re-run after them).

**Verification.** Every `(loop)` and `(once)` command ran after the last patch and passed, each in its own call: the eleven tier-1 files (outside-check 255 PASS, outside-figures 92, presses 88, secrets-scan 36, release-test 94, deploy-update 113, deploy 105, deploy-checks 50, route-files 79, files 625, superset-files 125), `ci/static-checks.sh`, `demo/tests/route.test.sh` parts route (18 PASS, ROUTE line), presses (21, RESULT presses), nws (11) and timing (5, TIMING line), `proxy.test.sh` (690 PASS), `host-check.test.sh outside` (19), `release.test.sh demo` (20), `stack.test.sh` (30), `deploy.test.sh update` (14), `addendum.test.sh`, `static-checks.test.sh`, and the `[a-m]` and `[n-z]` ci/tests loops (no FAIL line), with `demo-capacity-test.test.sh` run alone in one 643 s call (127 PASS). No `demo189*` container is left.

**Residual risks.** The live steps 1-10 are open. `executor-timing.sh` and `press-rows.sh` have run only on a local stack and against a fake `docker`. The reading check counts `restoredAt` and `capturedAt` as references (the spec's decision), so a feed that stops right after a restore alerts only an hour later. The guide's two tests run only under `OCD_DEMO_GUIDE=named` (Story 19.1). The implement stage ran one `rm -rf` on a wildcard of generated bytecode under `demo/__pycache__` (a Rule 22 slip; nothing tracked was removed). `_bmad-output/implementation-artifacts/cycle-log-epic-18.md` holds a line written by the lead, not by this story, and is left out of the commit.
