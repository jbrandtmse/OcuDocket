---
title: 'Story 18.6: Tell the owner from outside when the demo is down'
type: 'feature'
created: '2026-12-03'
status: 'done'
baseline_revision: '63cafede970af83f3563b8acc6e9839f909ce6c3'
baseline_commit: '63cafede970af83f3563b8acc6e9839f909ce6c3'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-18-context.md'
warnings: [oversized]
deferred:
  - summary: 'The reading-age half of the stale-weather alert: the outside job reads the newest good live reading from the humidity call and alerts when it is older than the limit, compared with serverTime'
    evidence: 'contract/ has no humidity call yet and the status payload is closed (additionalProperties false; AD-14: no later step adds a field). The humidity call (step 1 contract story) and its latest live reading (Story 7.4) do not exist yet. This story plans the gateway-log half only.'
    location: 'demo/outside-check.py'
    severity: med
    route: '18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures (it extends this job and waits for Epics 5 to 8)'
  - summary: 'The outside job signs in as the shared account through the proxy every 15 minutes; count its token call in the license-unit measurement beside the host check (DW-97)'
    evidence: 'E-122: a token call of an account from an address takes that account page unit there; every outside request reaches the instance from the proxy address'
    location: 'demo/outside-check.py'
    severity: low
    route: '18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo (an occurrence on DW-97)'
---

<intent-contract>

## Intent

**Problem:** Nothing outside the server notices when the online demo stops answering, its saved copy grows stale, or the weather source fails, and the host check's alerts (`demo/log/alerts.log`) stay on the host where the owner never sees them (DW-88). A broken demo would be found by a juror first.

**Approach:** A scheduled GitHub Actions workflow runs `demo/outside-check.py` every 15 minutes against `https://demo.ocudocket.com`. It passes the gate, opens the page, signs in through `sign-in.json`, reads the status call, and reads a small host signal (`demo/state/outside.json`) that the host check writes each minute and that the proxy serves only to a request carrying the gate cookie. Any failed check makes the run fail, and GitHub's notice of a failed workflow run is the owner's alert channel.

## Boundaries & Constraints

**Always:**
- `demo/outside-check.py [--insecure] <base-url>`: Python 3.9 or later, standard library only, run as `python3 -I`. The gate password comes from the environment `DEMO_GATE_PASSWORD` only. It prints one line per check, in this order: `PASS <check>`, `SKIP <check> <reason>` or `ALERT <check> <text>`, then a last line `alerts=<n>`. The checks are `gate`, `page`, `sign-in`, `status`, `saved-copy`, `host-signal`, `host-check`, `host-alerts` and `weather`. It exits 0 when no check alerted, 1 when one did, and 2 on a usage error. When `GITHUB_STEP_SUMMARY` is set, it appends the same lines there. `--insecure` accepts a certificate from a local authority (tests only).
- The calls:
  1. `POST /_demo/gate` with header `X-OcuDocket-Gate`. A 204 with the `ocudocket_gate` cookie passes `gate`. A missing password, a 403 or no cookie alerts `gate`. When no try gets an HTTP answer at all, the demo does not answer: `gate` prints `SKIP`, `page` alerts, and every later check prints `SKIP`.
  2. `GET /ocudocket/`, with the cookie on every later request. A 200 with no `X-OcuDocket-Proxy` header passes `page`. `install` means the daily install is under way: `sign-in`, `status` and `saved-copy` print `SKIP` and nothing alerts. `gate` alerts `gate`. When `page` alerts, `sign-in`, `status` and `saved-copy` print `SKIP`, and the host-signal call still runs.
  3. `GET /ocudocket/sign-in.json`: `demo` is true, and `name` and `password` are non-empty strings. Then `POST /ocudocket/api/login` with the JSON body `{"user","password"}`, which must answer an `access_token`. A failure alerts `sign-in`.
  4. `GET /ocudocket/api/v1/status` with `Authorization: Bearer`. The answer must have `data.serverTime` and `data.capturedAt` (an Instant or null) and `data.features` (an array). A failure alerts `status`. `POST /ocudocket/api/logout` follows any sign-in that returned a token; it is best effort and never alerts.
  5. `GET /_demo/outside.json`.
- Retries keep one slow call from raising an alert:
  - Each request has a timeout (`DEMO_OUTSIDE_TIMEOUT`, default 20 s). A connection error, a timeout or a 5xx is tried 3 times in all, `DEMO_OUTSIDE_PAUSE` seconds apart (default 15). Both overrides are for tests only and must be whole seconds; any other value means the default.
  - A `fresh` page is tried up to 9 times (about 2 minutes) before `page` alerts.
  - A 4xx is not retried.
- Every time comes from the answers and never from the runner's clock. The script calls no clock function (`time.time`, `datetime.now` and the like); `time.sleep` is allowed. Instants follow the contract's `Instant` pattern (`YYYY-MM-DDTHH:MM:SSZ`) and are parsed to numbers. The rules:
  - `saved-copy` alerts when `capturedAt` is null, or when `serverTime − capturedAt` is more than 36 h (129,600 s). Exactly 36 h passes.
  - `host-signal` alerts when `outside.json` does not answer 200 or does not have the shape below.
  - `host-check` alerts when `serverTime − written` is more than 600 s.
  - `host-alerts` alerts when `alerts` > 0. Its text gives the count only.
  - `weather` checks only when `features` contains `humidity`; otherwise it prints `SKIP`. With a reference that is the later of `weatherLastOk` and `gatewayStartedAt`, it alerts when both are null, when `serverTime − reference` is more than 3,600 s, or when `weatherFailedRun` ≥ 3 and `serverTime − weatherFailedSince` ≥ 1,800 s.
  - When the status call gave no `serverTime`, the checks that need it print `SKIP`, except `host-check`: it compares the signal's time with the `Date` header of the same answer (the host's clock that wrote the signal), so a stopped host check is reported during the daily-install page too (AC 4). [AMENDED 2026-12-03, rework 1, lead Rule 5]
- The host signal, `demo/state/outside.json`, holds one JSON object: `written` (`stamp`'s instant), `alerts` (the number of lines of `demo/state/alerts.active`, 0 when the file is missing), `gatewayStartedAt`, `weatherLastOk`, `weatherFailedRun` (an integer) and `weatherFailedSince`. Each instant is an Instant or null.
- `demo/host-check.sh` writes it at the end of every run that got past the root and tool checks, the `skip` path included. It writes `outside.json.<PID>` first and then renames it, mode 600. It reads the gateway as follows:
  - the log: `dc logs --no-color --no-log-prefix --since 24h gateway`;
  - the start time: `docker inspect -f '{{.State.StartedAt}}'` on `dc ps -q gateway`.
- Then `python3 -I demo/host-signal.py <written> <alerts> <started or ->` reads the log on stdin and prints the object.
  - A forecast answer is a gateway access-log entry (it has `status` and `request`) whose `resp_headers` do not carry `X-Ocudocket-Proxy: refused`, which is the gateway's own refusal. `ts` is epoch seconds, truncated to seconds.
  - Lines that are not JSON, and lines that are not access-log entries, are ignored.
  - When Docker does not answer, the gateway fields are null and the run is 0. The file is still written.
  - Writing the signal logs no line and raises no alert.
- The proxy serves `GET`/`HEAD /_demo/outside.json` only to a request whose `ocudocket_gate` cookie equals `DEMO_GATE_COOKIE` (at least 32 characters). That holds whether `DEMO_GATE` is on or off. The rule:
  - serves exactly `/srv/state/outside.json`, using a rewrite to that one file;
  - sends `Cache-Control: no-store`.
  - Any other request answers 404 from the proxy, which is what an unknown `/_demo/` file gets. No other file of `demo/state/` is ever served.
- The workflow `.github/workflows/demo-check.yml`:
  - triggers: `schedule` (cron `4,19,34,49 * * * *`) and `workflow_dispatch` only;
  - `permissions: contents: read`; `concurrency` group `demo-check` with no cancel; one job on `ubuntu-24.04` with `timeout-minutes: 10`;
  - checkout at ci.yml's pinned SHA with `persist-credentials: false`;
  - one step running `python3 -I demo/outside-check.py https://demo.ocudocket.com` with `DEMO_GATE_PASSWORD: ${{ secrets.DEMO_GATE_PASSWORD }}` in that step's `env` only.
- No secret is printed, logged or written to the step summary. That covers the gate password, the gate cookie, the shared password and the token, as well as the bodies of `sign-in.json` and the login answer. Alert texts are fixed words with counts, check names, HTTP statuses and instants only. They never contain a URL with a query, a header value or an answer body. Everything in the log is public in a public repository.

**Never:**
- Do not create or set a repository secret or variable, change repository or notification settings, push, open a pull request, or land anything on `main`. Those are the owner's steps and are listed as action items. No issue is opened, and the workflow asks for no write permission.
- No `ssh`, `rsync` or connection to the live server or any remote host. The live run is the lead's, at smoke. Do not edit `src/`, `python/`, `web/`, `contract/`, `data/`, `expected/`, `mcp/`, `install.sh`, `reset.sh`, `docker/`, `Dockerfile`, the root `docker-compose.yml`, `.github/workflows/ci.yml` or `ci/` outside `ci/tests/demo-*.test.sh`.
- Add no field to the status call. Read no humidity call: it does not exist yet, and the reading-age half is Story 18.9's. Use no third-party package and no new service (mail, chat, paging).
- Do not put the details of `alerts.log` (keys or messages) in `outside.json`, and never put a secret there.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| All well | Gate 204, page 200, sign-in and status good, `capturedAt` 1 h before `serverTime`, signal 1 min old, 0 alerts, no `humidity` | PASS ×8, `SKIP weather`, `alerts=0`, exit 0, logout called | -- |
| Demo down | Connection refused or every try times out at the gate (proxy down) or at the page (paused container, DW-96) | `ALERT page`; the checks after it `SKIP` as specified under Always; exit 1 | 3 tries |
| One slow call | First try times out, second answers | PASS; no alert | -- |
| Restarting | `fresh` page on every try (restart loop, DW-96) | `ALERT page` after 9 tries | -- |
| Restore in progress | `fresh` twice, then 200 | `PASS page` | -- |
| Daily install | Page `install` | `SKIP` sign-in, status, saved-copy; host checks still run; exit 0 if those pass | -- |
| Gate | Password unset, or a 403 | `ALERT gate`; exit 1 | -- |
| Sign-in fails | `demo` false, or the login answers 401 | `ALERT sign-in` | -- |
| Status fails | 500 ×3, or a malformed instant | `ALERT status` | -- |
| Saved copy | `serverTime − capturedAt` = 36 h / 36 h + 1 s / null | PASS / ALERT / ALERT `saved-copy` | -- |
| Signal missing | `outside.json` 404 or bad JSON | `ALERT host-signal` | -- |
| Host check stopped | `written` 600 s / 601 s before `serverTime` | PASS / `ALERT host-check` | -- |
| Host alerts (DW-88) | `alerts` 2 (for example `install` and `lock`) | `ALERT host-alerts 2 active`; no key named | -- |
| Weather armed | `humidity` in features; last ok 3,600 s / 3,601 s ago | PASS / `ALERT weather` | -- |
| Weather run | Run 3 since 1,800 s / run 3 since 1,799 s / run 2 since 2 h (last ok recent) | ALERT / PASS / PASS | -- |
| Weather never ok | Both `weatherLastOk` and `gatewayStartedAt` null; or only start 10 min ago | ALERT / PASS | -- |
| Clock-free | The same answers with instants in 1970 and in 2099 | Identical decisions | -- |
| Signal write | Host check run, skip run, Docker logs failing | File mode 600, `alerts` = active lines; weather nulls on a Docker failure | -- |
| Proxy path | No cookie / wrong cookie / `DEMO_GATE=off` with no cookie / the right cookie / another state file with the cookie | 404 / 404 / 404 / 200 `no-store` / 404 | -- |

</intent-contract>

## Code Map

- `demo/host-check.sh` -- EXTEND.
  - The final `main; exit 0` (L918-921) and the skip path (L912-916) each call a new `write_signal` before they exit.
  - Use `stamp` (L121): the clock pin in `ci/tests/demo-files.test.sh` L267 allows `date` only there. Use `dc` (L219-222) and `active_file` (L109).
  - Add the file to the header's "Files it writes" list (L40-52) and say that it needs `python3 -I demo/host-signal.py`.
  - Keep the three `py_` parts unchanged; the pin at `demo-files.test.sh` L278-280 counts exactly 3. The gateway parsing goes in its own file for that reason.
- `demo/host-signal.py` -- NEW, executable, with a docstring giving usage and the object's fields.
- `demo/outside-check.py` -- NEW, executable. Rule 2 siblings:
  - `demo/check-exposure.sh` L55-100 does the gate cookie and the sign-in.
  - `py_signin`, `py_token` and `py_status` of `demo/host-check.sh` L266-310 do the parsing.
  - Neither is extended. The new job needs retries, instant arithmetic, a JSON signal and step-summary output, all in one process, with secrets never on a command line (curl config) or in a container. Calling those bash and `python3 -c` fragments would need a second python layer anyway. Record this reason in the commit.
- `demo/caddy/Caddyfile` -- inside `handle_path /_demo/*` (L184-220), add the `@outside` matcher and its handle before `@file`. Use the cookie expression of `(pass)` L22 without its `DEMO_GATE == 'off'` clause, plus `root * /srv/state`, `rewrite * /outside.json`, `header Cache-Control no-store` and `file_server`. Extend the file's header comment with one line. The `/srv/state` mount already exists (`demo/compose.yml`).
- `demo/gateway/Caddyfile` -- READ-ONLY. It writes a JSON access log on stdout, and its refusal sets `X-OcuDocket-Proxy refused`.
- `.github/workflows/demo-check.yml` -- NEW (footprint extension outside `demo/`). Copy the pinned checkout line from `ci.yml` L18.
- `contract/status.json`, `contract/common.json` -- READ-ONLY. `capturedAt`, `serverTime` and `features` come from the status call, `/login` takes `{user, password}`, and `Instant` has the pattern.
- `demo/tests/stub/Caddyfile` -- add `handle /ocudocket/api/v1/status`, serving `/etc/stub/status.json` when that file exists (a `file` matcher). Otherwise the request falls through to the echo, so existing cases are unchanged.
- `demo/tests/proxy.test.sh` -- EXTEND.
  - Section 16 (L506-542): run `demo/host-signal.py` on the real gateway's `dc logs --no-log-prefix gateway`.
  - The gate-off part (around L560-575): add the `/_demo/outside.json` rows.
  - A new section: run `outside-check.py --insecure` against the stand-ins.
  - Update the header list.
- `demo/tests/host-check.test.sh` -- EXTEND with a part `outside` on stack `demo186o`. Reuse `overlay.sh`, `hc_run`, `set_min`/`set_env`, `no_secret`, `open_gate` and `$base`. Add it to the header and the `case` (L53).
- `ci/tests/demo-host-check.test.sh` -- EXTEND the fake `docker` (L77-140):
  - `compose logs` answers from `$FAKE_DIR/gateway-log` (it fails when `$FAKE_DIR/logs-fails` exists);
  - `inspect` called with `State.StartedAt` answers `$FAKE_DIR/gateway-started`;
  - a hygiene pin that lists the files under `demo/state/` gains `outside.json`, if there is one.
- `ci/tests/demo-outside-check.test.sh` -- NEW, tier 1. Base its local stand-in on the `door.py` of `ci/tests/demo-files.test.sh` L548-597: a ThreadingHTTPServer on 127.0.0.1 whose answers come from files the test writes.
- `ci/tests/demo-files.test.sh` -- shared pins:
  - `bash -n` list L297;
  - the python-file checks (like L323);
  - the header words (L347-352);
  - the addendum rows and section 3 (L413-449, L526-539).
- `addendum.md` -- a new section after "The demo's deploy (Story 18.2, ...)" (L295-303), with rows from E-224 and one section 3 line (section 3 is L305).

## Tasks & Acceptance

**Execution:**
- `demo/host-signal.py` -- Create it as specified under Always. -- AC 4.
- `demo/host-check.sh` -- Add `write_signal` and its two calls, and update the header. -- AC 4, DW-88.
- `demo/caddy/Caddyfile` -- Add the cookie-only `/_demo/outside.json` rule. -- AC 4.
- `demo/outside-check.py` -- Create it as specified under Always, with a docstring giving usage, the checks, the limits, the overrides and the exit codes. -- AC 1-6.
- `.github/workflows/demo-check.yml` -- Create it as specified under Always, with a header comment naming the secret, the schedule, the alert channel and the fact that it runs only from the default branch. -- AC 1, 5, 6.
- `ci/tests/demo-outside-check.test.sh` -- Create it (tier 1, no Docker). Pause and timeout are set to 0/1 s through the overrides.
  - One case per matrix row from "All well" to "Clock-free", with the boundaries as listed.
  - No secret in stdout, stderr or the summary file (`GITHUB_STEP_SUMMARY` set to a scratch file).
  - Logout is called after the sign-in, and only after the sign-in.
  - Usage errors exit 2.
  - `outside.json` is asked with the cookie.
  - Every request from the script carries no query.
  - `host-signal.py` against fixture logs: refused entries are excluded, the run counts after the last 200, the run with no 200, non-JSON lines are ignored, and `-` gives a null start.
  - Workflow pins: only the `schedule` and `workflow_dispatch` triggers, with no `push` and no `pull_request`; `contents: read` and no `write`; the secret appears only in the step `env`; the SHA pin equals ci.yml's; `persist-credentials: false`; the command line; `timeout-minutes`.
  - -- AC 1-6.
- `ci/tests/demo-host-check.test.sh` -- Add cases:
  - a normal run writes `outside.json` (mode 600) with `alerts` equal to the active keys, and the gateway fields come from the fake log and start time;
  - a skip run writes it too, and on the 30th skip `alerts` includes `lock`;
  - a failing `compose logs` gives null weather fields and the file is still written;
  - the file is rewritten by a rename;
  - no new log action word.
  - -- AC 4.
- `demo/tests/proxy.test.sh` -- Add:
  - the matrix row "Proxy path", including `DEMO_GATE=off`;
  - `host-signal.py` on the real gateway log (`weatherLastOk` set, `weatherFailedRun` 1 after section 16's 503, refusals not counted);
  - `outside-check.py --insecure` against the stand-ins (`DEMO_OUTSIDE_PAUSE=0`) with a written `status.json` and `outside.json`: exit 0; with `/etc/stub/down`, `ALERT page` after the real proxy's `fresh` page; with the marker `demo/state/daily-install`, `SKIP` on the instance checks.
  - -- AC 1, 2, 4 (Integration AC).
- `demo/tests/host-check.test.sh` -- Add the part `outside` (stack `demo186o`, about 6 min):
  - one host-check run;
  - `outside-check.py --insecure $base` exits 0 with PASS for gate, page, sign-in, status, saved-copy, host-signal, host-check and host-alerts;
  - `outside.json` without the cookie answers 404;
  - `set_min` above the free space plus a run raises `space`, and the outside check then exits 1 with `ALERT host-alerts 1 active`;
  - `set_min 1` plus a run clears it and the outside check exits 0;
  - `no_secret` on every output;
  - one `OUTSIDE` line with the check's seconds;
  - teardown leaves no `demo186o`.
  - -- AC 1, 3, 4 on a real instance (Integration AC).
- `ci/tests/demo-files.test.sh` -- Pins:
  - `bash -n`/`ast.parse` and modes of the new files;
  - the `@outside` rule has no `DEMO_GATE` clause and has `no-store`;
  - the host-check header names `outside.json`;
  - the addendum rows and the section 3 line.
  - -- Static pins.
- `addendum.md` -- Add the section "The outside check (Story 18.6, YYYY-MM-DD)", where the date is the day of the measurement, with these rows, each naming Story 18.6:
  - E-224, the alert channel and the owner's steps: GitHub's notice of a failed scheduled run, its recipient, and that it is unconfirmed until the owner's first run (inference until then);
  - E-225, the limits and retries above, with the reason for each figure;
  - E-226, the host signal and its proxy rule, the real gateway log's parse, and the local seconds of a run.
- In section 3, add: "The outside check against the demo's server and its scheduled runs: measured locally (E-224 to E-226); the live run pending the lead's smoke; the scheduled runs and the owner's notice pending the owner's secret and the workflow's landing on the trunk." -- AC 6, AC 3 (the limit recorded).

**Acceptance Criteria:**
- AC 1. Given the workflow on the default branch with the secret set, when it runs on its schedule or by hand, then it passes the gate, opens the page, reads `sign-in.json`, signs in as the shared account, reads the status call and the host signal, and signs out.
- AC 2. Given the demo does not answer (including a paused or restarting container), or the gate, the sign-in or the status call fails, when the job runs, then it alerts by failing the run (exit 1) with an `ALERT` line naming the check. One slow or failed call that a retry answers, a restart's `fresh` page that clears within 2 minutes, and the daily install's page raise no alert.
- AC 3. Given the status call answers, when `serverTime − capturedAt` in that one answer is more than 36 h, or `capturedAt` is null, then the job alerts `saved-copy`. The runner's clock never decides.
- AC 4 (DW-88). Given the host check has active alerts (any key, `install` and `lock` included), has stopped writing its signal for more than 10 minutes, or the signal cannot be read, when the job runs, then it alerts `host-alerts`, `host-check` or `host-signal`. The proxy serves the signal only with the gate cookie, whether the gate is on or off.
- AC 5. Given `humidity` is among the status call's features, when the gateway's newest 200 from the weather source (or the gateway's start, whichever is later) is more than 60 minutes before `serverTime`, or a run of at least 3 non-200 answers has lasted 30 minutes, then the job alerts `weather`. Without that feature it prints `SKIP weather`.
- AC 6. Given the committed workflow and script, when their files and every output of every test case are inspected, then the gate password is a CI secret referenced only in the step's `env`, nothing in the repository holds a secret, and no output, log line or step summary holds the gate password, the gate cookie, the shared password or a token.

- [x] [Review] Unbounded Docker reads on the skip path — `demo/host-check.sh` (the run that finds another run in progress, and the signal step's gateway-log reads) — put a time limit on each of the three Docker reads; a read that runs out counts as "Docker does not answer" (empty gateway fields); add a tier-1 case with a fake Docker that hangs.
- [x] [Review] Stopped host check unreported during the daily-install page — `demo/outside-check.py` — when no `serverTime` is available, compare the signal's time with the `Date` header of the same answer and alert `host-check` after 10 minutes without a write (AC 4; amended Always line); add a tier-1 case.
- [x] [Review] Fix Pack: `demo/check-exposure.sh` — after the probe loop, one probe of `/_demo/outside.json` without the cookie expecting the proxy's 404, plus its header line; raise the open-door count in `ci/tests/demo-files.test.sh` (near line 676) to `rows * 3 + 1`.
- [x] [Review] Fix Pack: `demo/tests/host-check.test.sh` part `outside` — after the first run check that `gatewayStartedAt` is a time; before each outside check wait until `/_demo/outside.json` serves the new file.

- [x] [Smoke] DW-126 is not intermittent in the lead's fresh check: `ci/tests/demo-host-check.test.sh` case `signalfail` fails its hygiene row "the run's stdout is not the lines it logged" in 3 of 3 full runs (forward, reverse, alone) on the lead's Mac — `demo/host-check.sh` signal step with a failing gateway-log read (`$state/logs-fails`) — find what the run prints to stdout that it does not log (or logs and does not print) on that path, fix it at the source (not by weakening the hygiene row), and show the full file passing 3 times in a row.
  - Diagnosis (rework 2, measured): `bounded_read` in `demo/host-check.sh` starts each Docker read with `set -m` so the read leads its own process group. On macOS's bash 3.2 a read that ends at once (the fake `docker compose logs` with `logs-fails` exits 1 immediately) races the shell's own `setpgid`, and the child prints `<script>: child setpgid (<pid> to <pid>): Operation not permitted` to the shell's stderr, before its own `2>/dev/null` applies. The line reaches the run's stdout (the test reads `2>&1`) and is not in the run log, hence the hygiene row. Reproduced on the real path: the `signalfail` setup run 300 times in a row under 16 busy loops against the script before the fix gave 2 runs whose stdout held that line (once as `...host-check.sh: child setpgid (72453 to 72453): Operation not permitted`) and was not the run log; the same 300 runs against the fixed script gave 0. An earlier full-file run by the lead (`dhc.out` in the session scratchpad) shows the one failing row `signalfail: hygiene: the run's stdout is not the lines it logged`, with every other row passing. The race is rare: about 1 launch in 150 under load, far less without it. The launch is now wrapped in `{ set -m; ...; set +m; } 2>/dev/null` (the child inherits the silenced stderr). Fix at the source: silence stderr around the launch (`set -m`, the background start, `pid=$!`, `set +m`) in `bounded_read`, keeping the group kill. Add a tier-1 case in `ci/tests/demo-host-check.test.sh` that runs the failing-log path many times (at least 40 runs, the hygiene row's condition each time: stdout equals the logged lines, and each run made the failing read) so the race is exercised; then give it a `mutation:` line (remove the stderr guard, observe red on this machine in repeated runs or state honestly that the race is probabilistic) in `## Verification`.

### Review Findings

Code review, 2026-12-03, first review. Four layers ran (blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; tier full-opus). 47 raw findings were grouped into 16 entries and 20 rejections. Each entry gives severity | fix-risk | footprint | spec-status.

- [x] [Review][Patch] The host signal counts the gateway's error-log lines as forecast answers. Caddy writes a failed forecast call twice: once in the access log on stdout, and once as `http.log.error.log0` on stderr, with `request` and `status`. `docker compose logs` merges the two streams, so one failed call gives `weatherFailedRun` 2. This was measured on a throwaway gateway with an upstream that cannot be reached. Fix: count only the entries whose `logger` starts with `http.log.access`, and add a fixture case [demo/host-signal.py:59] — med | low: one filter and one case | in-story | clear
- [x] [Review][Patch] The case "the next run rewrites the file by a rename" relied on the `signal` case's tree, where `space` had been raised. It now starts its own case: it raises `space`, clears it, then checks the rename [ci/tests/demo-host-check.test.sh:1442] — med (Rule 19, hermeticity) | low | in-story | clear
- [x] [Review][Patch] The skip path's Docker reads have no time limit. Before this story, a run that found the lock held made no call to the Docker daemon. Now `write_signal` runs `dc logs`, `dc ps -q gateway` and `docker inspect` on that path. If the daemon stops answering, each minute's run waits on it with no end, and the runs pile up. `host-check` still alerts, because the signal stops moving. Recommended fix: bound each of the three reads, and treat a read that does not end in time as "Docker does not answer" (null gateway fields, run 0). Add a case with a fake `docker` that hangs [demo/host-check.sh:923-947] — med | med: process handling that must work in bash 3.2 and 5, and the spec names `dc logs` literally | in-story | clear. Fixed in rework 1 (eaf9cb4), confirmed by the re-review.
- [x] [Review][Patch] While the install page shows, a host check that has stopped writing its signal is not reported. The `install` page skips the status call, so `serverTime` is unknown and `host-check` prints SKIP. If the host check stops while `demo/state/daily-install` exists, the runs keep exiting 0, but AC 4 asks for `host-check` to alert after 10 minutes without a write. Decided: AC 4 governs. When the status call gave no `serverTime`, `host-check` compares `written` with the `Date` header of the same `/_demo/outside.json` answer. That header is the proxy's time, from the host clock that also stamps `written`, so the check uses one answer and no runner clock (AD-14). Add tier-1 cases for a fresh signal and a stale one under the install page. The Always sentence "the checks that need it print SKIP" needs the lead's Rule 5 apply-and-report amendment for `host-check` [demo/outside-check.py:337-352, 396-398] — med | med | in-story | spec-bound (Always) against AC 4. Fixed in rework 1 (eaf9cb4), confirmed by the re-review.
- [x] [Review][Patch][Fix Pack] The deploy's exposure sweep never asks for `/_demo/outside.json` without the cookie. Fix: after the matrix loop, add one no-cookie probe that expects a 404 from the proxy, add a header line, and change the open-door count in the tier-1 test to `rows * 3 + 1` [demo/check-exposure.sh:238, ci/tests/demo-files.test.sh:676] — low | low | in-epic (Story 18.1's file) | clear
- [x] [Review][Patch][Fix Pack] The stack part `outside` checks no gateway field produced by the real `docker compose logs`, `ps -q` and `inspect` calls. It also runs the outside check straight after the host check, without waiting for the proxy to serve the new file. Fix: assert that `gatewayStartedAt` is an Instant after the first run, and before each outside check wait until `/_demo/outside.json` (with the cookie) serves the new `written` [demo/tests/host-check.test.sh:575-615] — low | low | in-story | clear
- [x] [Review][Patch] A test verdict spelled "color" the British way; it now uses the US spelling [ci/tests/demo-host-check.test.sh:1438] — low | low | in-story | clear
- [x] [Review][Patch] The test text claimed checks this file does not make. The header placed the clock check here, but it is in `demo-outside-check.test.sh`. A pass message said "the only rule that names outside.json", but the code counts the rewrite [ci/tests/demo-files.test.sh:36, 564] — low | low | in-story | clear
- [x] [Review][Patch] The `--insecure` docstring said it accepts "a certificate from a local authority"; it accepts any certificate [demo/outside-check.py:6] — low | low | in-story | clear
- [x] [Review][Patch] The docstring said "each request has a timeout of 20 s"; the timeout applies to the connection and to each read [demo/outside-check.py:43] — low | low | in-story | clear
- [x] [Review][Patch] The host check's header said every run writes `outside.json`; a run that stops at the root and tool checks does not [demo/host-check.sh:58] — low | low | in-story | clear
- [x] [Review][Patch] The workflow was checked only as text. Added a YAML parse with ruby, as ci.yml's parse step does, when ruby is present [ci/tests/demo-outside-check.test.sh:638] — low | low | in-story | clear
- [x] [Review][Patch] The scripts' literal-credential scan was case-sensitive, and the password pin allowed a default value. The scan now ignores case, and the read is pinned as `os.environ.get("DEMO_GATE_PASSWORD", "")` [ci/tests/demo-outside-check.test.sh:508, 656] — low | low | in-story | clear
- [x] [Review][Patch] No case made the signal step fail. Added a case with a failing `host-signal.py`: exit 0, no log line, no alert, no `outside.json.<PID>` left, and the earlier file kept [ci/tests/demo-host-check.test.sh] — low | low | in-story | clear
- [x] [Review][Patch] Section 19d waited only for the status file. It now also waits until `/_demo/outside.json` is served [demo/tests/proxy.test.sh:826] — low | low | in-story | clear
- [x] [Review][Patch] E-225 gave no reason for the 3 tries, the 15 s pause or the 20 s timeout [addendum.md, E-225] — low | low | in-epic (this story's row) | clear

Rejected:
- Blind + Edge: a certificate failure reads as "the demo does not answer". Low. The run still alerts `page`, and the fix adds a branch for a rare case.
- Blind: the sign-out's success is not checked. Low and spec-bound: the sign-out is best effort and never alerts.
- Blind: a failed-run notice does not tell a standing alert from a new one. Spec-bound: one line per check, and the summary holds the same lines. That `saved-copy` alerts while the install hour is empty is listed in DW-120.
- Blind: the step summary renders as one paragraph. Spec-bound: "the same lines".
- Edge: the timeout applies per socket operation, so slow answers could run past the job's 10 minutes. Low. GitHub then fails the run, which still notifies.
- Edge: a login retried after a timeout leaves the earlier token. Low. It needs a login slower than 20 s, or a 5xx after a sign-in that succeeded.
- Edge + Auditor: an install or restart that starts between the page check and the sign-in alerts `sign-in` or `status`. Low. The window is about a second per run, and sign-in.json is retried over 30 s, longer than a restore (about 10 s) or a crash (about 5 s), E-223.
- Edge: a log read that fails once gives null gateway fields, and an armed `weather` alerts. Spec-bound: null fields when Docker does not answer, and the "both null" alert.
- Edge: a `weatherFailedRun` of 3 or more with a null `weatherFailedSince` passes the shape check. False: `host-signal.py`, the file's only writer, sets that instant whenever the run is above 0.
- Edge: an instant later than `serverTime` gives a negative age. Low. It needs two clocks on one host to disagree.
- Edge: a `grep` error on `alerts.active` reads as 0. Low. The deploy user writes the file at mode 600 and reads it back.
- Edge: a signal arriving during `write_signal` leaves `outside.json.<PID>`. Low. The window is milliseconds, and the proxy's rewrite names one file only.
- Auditor: a container that stays unhealthy while it answers is not covered. Spec-bound: DW-96 is closed by-design, and this spec covers "Demo down" and "Restarting".
- Auditor: wording in this spec's Review Triage Log. Rejected because the fix edits the spec under review; passed to the lead.
- Auditor: E-224 names the alternatives that were turned down. False: it describes no attack path.
- Auditor: `host-check` and `weather` compare instants from two answers. Spec-defined, and both instants come from the same host clock.
- Auditor: `saved-copy` alerts until the install hour is set. Spec-bound and listed in DW-120.
- Verification Gap: the `@outside` rule runs only in the Docker stack tests. Not filed by the layer itself: the spec's stack runs cover it, and the static pins are in tier 1.
- Verification Gap: some rows have no mutation line of their own. Every AC has one (Rule 19 asks for one per AC).
- Blind: the stack part leaves the sign-out unchecked. Same as the sign-out row above.

Code review, 2026-12-04, re-review of rework 1 (the diff `b6c77f3..dca936a`). Four layers ran (blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; tier full-opus). The four items of the previous round are fixed: the bounded Docker reads, the `Date` fallback for `host-check`, the no-cookie probe in `check-exposure.sh`, and the stack part's `gatewayStartedAt` check and wait. 32 raw findings were grouped into 13 entries; 11 rows were rejected. Each entry gives severity | fix-risk | footprint | spec-status.

- [x] [Review][Patch] `bounded_read` timed a read with `SECONDS`, which counts whole wall-clock seconds, so with `DEMO_CHECK_READ=1` a read could be stopped a few milliseconds after it began. In the hang cases a healthy read before the hung one could then be cut off, the hung fake never ran, `hang-pids` stayed empty and `hung_gone` failed the case at random. Fix: count the 0.1 s polls, so a read is never stopped before the limit [demo/host-check.sh:937] — med (Rule 19: a test whose result depends on timing) | low: one counter | in-story | clear
- [x] [Review][Patch] `proxy.test.sh` section 19d writes the signal with a fixed `written` of 2026-12-11T11:59:00Z. Under the install marker, `host-check` now compares it with the real proxy's `Date` header, so from 2026-12-11 12:09 UTC the marker row alerts `host-check` and fails; until then it passes only because the signal is dated ahead. Fix: write `written` from the test's clock before the marker row, assert `PASS host-check`, and add a row with a signal an hour old that must alert `host-check` through the real proxy [demo/tests/proxy.test.sh:852] — med (Rule 19: a shared surface whose old-shape assertion was left unchanged) | low | in-story | clear
- [x] [Review][Patch] The stack part's new helper `json_key` repeats the same file's `json` helper (Rule 2). Fix: use `json` [demo/tests/host-check.test.sh:577, sibling :184] — med (Rule 2) | low | in-story | clear
- [x] [Review][Patch] `write_signal` emptied `signal_tmp` before `host-signal.py` created `outside.json.<PID>`, so the cleanup never removed that file, and a signal during the write still left it. Fix: empty `signal_tmp` after the rename or the removal [demo/host-check.sh:988] — low | low | in-story | clear
- [x] [Review][Patch] No case stops a run while a signal read hangs, so the cleanup's new lines ran in no test. Added a case: TERM during a hung log read gives exit 143, the hung fake and its sleep are gone, and no `outside.json` file is left. The case found a defect: the cleanup killed the hung read without waiting on it, so bash reported the killed job on standard error (`Killed: 9 ...`) and the run printed a line that is not a log line. The cleanup now waits on the read with that report discarded, as the time limit already did (checked under bash 3.2 and 5.2) [ci/tests/demo-host-check.test.sh, demo/host-check.sh:161] — low | low | in-story | clear
- [x] [Review][Patch] The 10 s default of `DEMO_CHECK_READ` and the rule that 0 means 10 were untested (the tier-1 cases set 1, the stack test set 60). Add a case with `DEMO_CHECK_READ=0` and a read that hangs 20 s: it is cut off after 10 s and before 18 s [ci/tests/demo-host-check.test.sh] — low | low | in-story | clear
- [x] [Review][Patch] The stack test set `DEMO_CHECK_READ=60` on every host-check run, so no run read the real Docker under the limit the host uses. Removed: the part `outside` checks `gatewayStartedAt` under the 10 s default [demo/tests/host-check.test.sh:237] — low | low | in-story | clear
- [x] [Review][Patch] `wait_signal` said "at most 30 s", but each of its 30 tries could wait 20 s on a stalled proxy. Each try now waits at most 2 s [demo/tests/host-check.test.sh:590] — low | low | in-story | clear
- [x] [Review][Patch] The `Date` fallback was described for the install page only, but it applies whenever the status call gives no `serverTime` (a failed page or status call too). E-225, the script's docstring and the tier-1 test's header now say so [addendum.md E-225, demo/outside-check.py:31, ci/tests/demo-outside-check.test.sh:15] — low | low | in-story | clear
- [x] [Review][Patch] With neither `serverTime` nor a usable `Date` header, `host-check` printed `SKIP host-check no server time`. It now says `no server time and no usable Date header` [demo/outside-check.py:360] — low | low | in-story | clear
- [x] [Review][Patch] The headers and E-226 did not record the bounded reads: the host check's "Files it writes" and its cleanup comment (the limit, the process-group kill, the three read files), the stack part `outside`'s header (the `gatewayStartedAt` check, the wait, the `Date` form), and E-226 (the limit, and that a real daemon that stops answering is not tested) [demo/host-check.sh:58, 144; demo/tests/host-check.test.sh:43; addendum.md E-226] — low | low | in-story | clear
- [x] [Review][Patch] The process-group kill had no `mutation:` line. Closed in this pass (Rule 19): see `## Verification`, "Code review, rework 1" [demo/host-check.sh:153] — low | low | in-story | clear
- [x] [Review][Defer] The host check's tier-1 hygiene row "the run's stdout is not the lines it logged" failed twice at random during this review: once in `lock-after-failure` (the full suite, while the four layers ran) and once in `signal-inspect-hang`. The extra line was not captured, and 10 instrumented runs of the host-signal section and 75 looped hang cases did not repeat it [ci/tests/demo-host-check.test.sh:371] — deferred: maybe-false, medium if real (a random red in tier 1); settled by printing the run's output and the log tail when the row fails. DW-126, routed to burndown — med | med: cause unknown | in-story | clear

Rejected (re-review of rework 1):
- Edge: a signal between the read's launch and `read_pid` leaves the read unbounded. Theoretical: a window of microseconds, during a Docker that also hangs.
- Edge: a host check killed with SIGKILL during a hung read leaves the read running. Theoretical: it needs the kernel to kill the run during a Docker hang, and before this story no such read was bounded at all.
- Edge + Blind: a healthy log read slower than 10 s gives null gateway fields, and an armed `weather` alerts. Spec-bound: a read that runs out counts as "Docker does not answer", which gives null fields; `weather` is not armed in this story (round 1 rejected the same case).
- Blind: the 10 s default has no reason in the Design Notes. Rejected because the fix edits the spec under review; the stack part now runs the default (patched above).
- Blind: the hang cases ran under bash 3.2 only. False: the review ran `bounded_read` under bash 5.2.21 (ubuntu 24.04, no network, the container removed after) with and without `setsid` (no terminal and a session of its own, as under cron): a hung read ended with 124 in 1 s, its grandchild was gone, and nothing was printed.
- Blind + Acceptance: the PASS counts 18 and 19 disagree; the Auto Run Result dropped the story-wide record; rows still say "Left for the rework iteration"; a Design Note says "with its whole process group"; `followup_review_recommended` and `baseline_revision` were set as for a first pass. Rejected because each fix edits the spec under review; passed to the lead.
- Blind: the rework's `dev_complete` cycle-log line lacks `story_base`. The lead's cycle log, not code; passed to the lead.
- Edge: the Auto Run Result dropped round 1's residual risk on the local certificate. Rule 14 asks a rework's Auto Run Result to cover that pass only, and round 1's row "the default certificate path is never run" was patched.

Code review, 2026-12-04, re-review of rework 2 (the diff `63cafed..ee6277e`). Four layers ran (blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; tier full-opus). The `[Smoke]` item: the launch in `bounded_read` is silenced at the source, and the hygiene row's condition is untouched. The full file passed 3 runs in a row before this pass's patches (343 PASS each) and 3 in a row after them (344 PASS each, see `## Verification`). The lead's 3-of-3 `signalfail` failure was not reproduced on the code before the fix, so its link to the measured race is inferred (the Defer row). 25 raw findings were grouped into 11 entries; 7 rows were rejected. Each entry gives severity | fix-risk | footprint | spec-status.

- [x] [Review][Patch] No test failed every time the silenced launch was lost. The 4000-launch row catches the race only in some runs, and only on a Mac. The 48-run row passed 3 of 3 mutated runs, and ci.yml's Ubuntu runners cannot show the race. Added a row that runs `bounded_read`, taken from `demo/host-check.sh`, under `env -i PATH=/usr/bin:/bin bash`, with an output file in a missing folder. The forked read reports the failed redirection before its own `2>/dev/null` applies, which is the route the setpgid message takes. So the row is red in every run when the guard is lost: on bash 3.2 here, and on bash 5.2 in the layer's probe [ci/tests/demo-host-check.test.sh] — med (Rule 19: a pinning test whose red depends on chance and platform) | low | in-story | clear
- [x] [Review][Patch] The load row took its script from `$case_dir`, which is whatever case the 48-run row left last. It ran its workers with the first `bash` on the caller's PATH, so on a Mac with a newer bash first it could never show the race. It now reads `$root/demo/host-check.sh` and runs the workers under `env -i PATH=/usr/bin:/bin bash`, the shell that cron and `run_check` use [ci/tests/demo-host-check.test.sh] — med (Rule 19: hermeticity) | low | in-story | clear
- [x] [Review][Patch] The load row also ran on ci.yml's Ubuntu runners, where it cannot fail. It starts 16 busy loops and makes 4000 launches, and took 28 to 31 s here. On bash 5.2 the layer's probe found 0 stray lines in 4000 launches with the guard removed, and the row costs about 30 s of the static job's 15 minutes. It now runs on macOS only and prints a SKIP line elsewhere; the new row above pins the guard on every shell [ci/tests/demo-host-check.test.sh] — med (AD-22: tier-1 time that buys nothing on CI) | low | in-story | clear
- [x] [Review][Patch] A red hygiene row or 48-run row still printed no evidence: that is DW-126's own settle step. Without it, the next failure, in CI or in the lead's fresh check, would again be impossible to diagnose. Both rows now print the first stdout lines that the run log does not hold (`not_logged`), and the load row prints its first stderr lines. The hygiene condition is unchanged [ci/tests/demo-host-check.test.sh: `not_logged`, `hygiene`, the 48-run row] — med | low | in-story | clear
- [x] [Review][Patch] The 48-run row repeated `run_check`'s command line instead of calling it. It now calls `run_check` in each background subshell [ci/tests/demo-host-check.test.sh, the 48-run row; sibling `run_check`] — med (Rule 2) | low | in-story | clear
- [x] [Review][Patch] The 48-run row ignored each run's exit status. Its "made the failing read" check also matched a read that succeeded, because the fake docker records the call before it fails. The row now requires exit 0, and no `compose ps -q gateway` call after the failed read — low | low | in-story | clear
- [x] [Review][Patch] The test file's header did not name the new rows, nor say that one of them keeps every core busy — low | low | in-story | clear
- [x] [Review][Patch] If the test's shell was killed with SIGKILL, so that its EXIT trap did not run, the busy loops never ended. They now end when that shell does (`while kill -0 $$`) — low | low | in-story | clear
- [x] [Review][Patch] The new comment in `bounded_read` claimed that the run's output holds only the lines it logs, and tied the message to a read that ends at once. It now states what the guard covers: what the shell or the read reports while the read starts [demo/host-check.sh:947] — low | low | in-story | clear
- [x] [Review][Patch] The rework 2 `mutation:` line was recorded before rework 2's review patches, and quotes a row text that no longer exists. Closed in this pass (Rule 19): see `## Verification`, "Code review, rework 2" — low | low | in-story | clear
- [x] [Review][Defer] The lead's fresh check failed `signalfail`'s hygiene row in 3 of 3 full runs, and no other row. The measured race fires at random (2 in 300 `signalfail` runs under load before the fix), so it does not account for one case failing 3 times in a row. Nobody reproduced that failure on the code before the fix:
  - the rework's first full run (`hc1.out`) passed every row;
  - this review's clean `env -i` run of 63cafed passed every row (341 PASS);
  - the mutated full run failed three other cases;
  - the 48-run row passed 3 of 3 mutated runs.

  The fix silences everything the shell or the read prints while the read starts, so it covers the race and any other message of the launch. A stray line printed later on that path, during the poll loop, would remain. The lead's next fresh check settles it, and its rows now print the stray line when they fail. Appended to DW-126 as an occurrence — deferred: maybe-false, medium if real | med: the cause of the 3-of-3 is unknown | in-story | clear

Rejected (re-review of rework 2):
- Edge, and the lead's checklist question: the silenced launch hides a failed fork. This is real and was measured: with `ulimit -u 1`, bash ends the run at the fork with status 128 and logs nothing. Before the fix, the message reached stderr, which cron appends to the run log. Rework 2's triage reason for its rejection ("the loop already ends at once on an empty pid") was wrong: bash ends the script at a failed fork. Still rejected as low:
  - it needs the deploy user's process limit to be reached at that one fork;
  - the run's other forks still report to the run log;
  - a host check that keeps dying is reported from outside by `host-check` after 10 minutes.

  The read's own errors were already discarded by its own `2>/dev/null`. A failed redirection of its output file shows again at the unguarded write of `outside.json` to the same folder.
- Edge: a read killed from outside, for example by the kernel when memory runs out, makes bash print `Killed: 9` during the poll loop. This is not a defect and not part of this rework: on the host that line goes to the run log through cron's stderr redirect, where it is useful. The overclaiming comment is patched above.
- Edge: a signal between the launch and `read_pid` leaves the read unbounded. The re-review of rework 1 rejected this as theoretical, and this rework does not change it.
- Acceptance: while the read runs, its subshell also holds bash's saved copy of the caller's stderr. Theoretical: it matters only if the run dies by SIGKILL while a read is alive, and on every other path the time limit or the cleanup kills the read's group.
- Blind: the race rates in the Diagnosis and the `mutation:` line disagree. The Diagnosis is part of the spec under review, so this is passed to the lead. The `mutation:` line under `## Verification` is rewritten with each set-up and its counts.
- Blind: rework 2's triage tally says 11 patched and 10 rejected, but the list has 14 `patch` rows (11 distinct fixes), 5 rejected and 2 false. The fix is in the spec under review; passed to the lead.
- Acceptance: `baseline_revision` moved off the story base; the triage heading's date is off; the Spec Change Log has no line for rework 2's pass; the case's requirement appears only in the Diagnosis bullet. These are in the spec under review or the lead's bookkeeping; passed to the lead.

## Spec Change Log

- 2026-12-04, rework 2 (failed fresh check): one `[Smoke]` task added (DW-126 reproduces 3 of 3).

- 2026-12-04, lead after the re-review: two `[x]` rows reworded (fixed in rework 1), the bounded-read note names the process group, `followup_review_recommended` false; the rework's baseline was b6c77f3 (reviewed range b6c77f3..HEAD).

- 2026-12-03, rework 1 (code review): two unresolved mediums and a two-item Fix Pack added as `[Review]` tasks; the Always line on a missing `serverTime` amended for `host-check` (AC 4 governs).

- 2026-12-03, lead spec gate: rulings O1-O5 added at the end of Design Notes.

## Review Triage Log

### 2026-12-03 -- Review pass
- verdicts: 37 findings -- high 0, medium 4, low 30, false 3, maybe-false 0 (12 patched; the other 22 rejected as spec-bound, theoretical or negligible, each with its reason)
- findings:
  - Blind: the host check and weather SKIP when `serverTime` is missing -- `reject` (by design: the contract says the checks that need `serverTime` print SKIP, and the no-clock rule forbids another clock)
  - Blind: no test runs the check with the gate off -- `low` `patch` -- the gate POST is outside the gate rule; added a `DEMO_GATE=off` row (204 and the cookie) to `proxy.test.sh`
  - Blind: a non-ASCII or newline-ended password reads as "no password is set" -- `low` `patch` -- own alert text, with a tier-1 case; also Edge Case row 4
  - Blind: every scheduled run fails until the secret exists -- `reject` (by design: the spec calls a failure at `gate` the safe first test and lists the secret as the owner's first step)
  - Blind: the workflow is checked only as text -- `reject` (low; no YAML parser in the pinned tools, and the text pins cover every key the contract names)
  - Blind: the step summary is plain lines -- `reject` (spec-bound: "the same lines")
  - Blind: Auto Run Result not updated -- `false` (written at finalize)
  - Blind: gateway restarts can mask a weather outage -- `reject` (theoretical; the run-of-3 rule is the second guard and the spec fixes the reference)
  - Blind: worst-case retry time against the 10-minute limit -- `reject` (a killed run still fails and notifies; the case needs every call to hang while answering)
  - Blind: the shared account signs in every 15 minutes -- `reject` (already in `deferred:` for Story 18.8, DW-97)
  - Edge: worst-case total time (two rows) -- `reject` (same as above)
  - Edge: a deeply nested JSON body raises `RecursionError` -- `low` `patch` -- the answer's JSON read catches it; tier-1 case with a 1,000,000-deep body
  - Edge: a non-printable password -- `low` `patch` -- same as the Blind row
  - Edge: weather alerts when the log read failed (null fields) -- `reject` (by design: the contract's "both null" alert and "Docker does not answer" null fields)
  - Edge: a future `ts` hides a weather outage -- `reject` (theoretical; needs a bad gateway clock)
  - Edge: a killed host check leaves `outside.json.<PID>` -- `reject` (low; a window of milliseconds, the file holds no secret)
  - Edge: the file is created before `chmod 600` -- `reject` (low; the file holds counts and instants only, and its folder is the deploy user's)
  - Edge: a mode 600 file read by the proxy container -- `false` (the caddy service has no `user:`, so it runs as root; the stack test `outside` reads it through the proxy with mode 600)
  - Edge: the skip path nulls the gateway fields when the log read fails -- `reject` (by design: the contract says null and run 0)
  - Edge: non-forecast gateway entries extend the failed run -- `false` (the gateway passes only the forecast call; every other path is a refusal, which the parse skips)
  - Edge: the install page alert text -- `reject` (spec-bound: `host-alerts` states the count only)
  - Edge: the narrowed `compose ps` pattern on the skip path -- `medium` `patch` -- own helper `other_compose_calls` counts every compose `ps`, `start` and `exec` except `ps -q gateway`; also the Verification Gap row
  - Gap: `--insecure` has no negative test -- `medium` `patch` -- `proxy.test.sh` runs the script without the flag against the proxy's local certificate and expects exit 1 and `ALERT page`
  - Gap: the best-effort logout is unpinned -- `medium` `patch` -- tier-1 cases with a 500 and a timeout at logout
  - Gap: the override rules are pinned by source text -- `low` `patch` -- 12 behavioral cases call `whole_seconds`
  - Gap: the repository secret scan finds only the test fixture -- `low` `patch` -- one `DEMO_GATE_PASSWORD` in the workflow code, and no literal assigned to a password, secret, token or cookie name in the scripts
  - Gap: the narrowed assertions (see Edge) -- `medium` `patch` -- as above
  - Gap: the inode case relies on the previous case's file -- `low` `patch` -- the case now runs once before it reads the inode
  - Gap: the proxy test's section 17b and 19d share state -- `reject` (one script run in order; its own leftovers, removed by the section)
  - Gap: the readiness wait is satisfied by the stand-in's echo -- `reject` (an all-well case would fail, not pass, without the file)
  - Gap: the skip-path `written` check also passes on null -- `low` `patch` -- an Instant pattern
  - Gap: no mutation line for the gate, sign-in, status and 600 s rows -- `reject` (Rule 19 asks one mutation per AC, and each AC has its line)
  - Intent: the diff implements the contract-level reading; the live run, the secret and the notice are the lead's and the owner's -- `reject` (descriptive; matches the spec's own split)
  - Intent: existing assertions were narrowed -- `reject` (same as the narrowed-assertions row, patched)
  - Intent: the default certificate path is never run -- `reject` (same as the `--insecure` row, patched)
  - Intent: no real log masking in the step summary -- `reject` (the secret never reaches the output; the tests scan every output)
  - Intent: a non-ASCII password counts as no password -- `reject` (same as the Blind row, patched)

### 2026-12-03 -- Review pass (rework 1, follow-up pass)
- verdicts: 23 findings -- high 0, medium 3, low 20, false 0, maybe-false 0
- findings:
  - `[medium]` `[patch]` blind: the timed-out read killed only the first level below the shell, and nothing escalated -- each read now leads its own process group and the whole group is killed with SIGKILL; the case checks that the fake docker and its sleep are gone
  - `[low]` `[reject]` blind: a hung `ps -q` or `inspect` discards a good log -- the review item and the Always line say a read that runs out counts as "Docker does not answer" (null gateway fields, run 0)
  - `[low]` `[patch]` blind: the cleanup did not cover the new reads or their temporary files -- `cleanup` kills the read's group and removes `outside.json.<PID>` and its three read files
  - `[low]` `[patch]` blind: `wait_signal` passed when the file or the answer was not JSON, and the cookie goes on curl's command line -- `wait_signal` fails at once when the written time is unknown; the cookie stays on the command line (a throwaway stack's value, as in the sibling cases) [reject for that half]
  - `[low]` `[reject]` blind: the exposure sweep asks only the no-cookie case -- the wrong-cookie and method rows of the proxy rule are pinned in `proxy.test.sh`; the sweep's item names the no-cookie probe
  - `[low]` `[patch]` blind: the addendum's E-225 still read as if `serverTime` always decides -- E-225 now names the `Date` header of the same answer for the install page (the spec's Always line was amended by the lead)
  - `[low]` `[patch]` blind: `http_date` is strict and `fake_date` could be unset -- Caddy and Go write the IMF form (a stack check now reads the real header); `fake_date` has a class default. The other shapes: rejected, an unreadable Date prints SKIP
  - `[medium]` `[patch]` edge: grandchildren survive `pkill -P` -- same entry as the first blind row
  - `[low]` `[patch]` edge: temporary files left after a signal during a read -- same entry as the cleanup row
  - `[low]` `[patch]` edge: `DEMO_CHECK_READ=0` kills every read at once -- 0 now means the default 10
  - `[low]` `[reject]` edge: the read's output file cannot be created -- `demo/state` exists once the lock is taken, and the run's earlier writes there would already have failed
  - `[low]` `[patch]` edge: `wait_signal` passes on `-` -- same entry as the blind `wait_signal` row
  - `[low]` `[reject]` edge: stale content with the same `written` second -- runs are a minute apart and `written` is a second; the wait compares the file the run wrote
  - `[low]` `[patch]` edge: the stack check of `gatewayStartedAt` could fail when a read is slow -- the stack test's host-check runs set `DEMO_CHECK_READ=60`
  - `[low]` `[patch]` edge: `date_time_string` before `reply` -- same entry as the `fake_date` row
  - `[low]` `[reject]` edge: HEAD and wrong-cookie probes in the exposure sweep -- same reason as the blind exposure row
  - `[medium]` `[patch]` verification-gap: no test shows the hung process is gone -- the fake writes the pids of itself and its sleep, `hung_gone` checks both (with a short wait for the parent to collect them) in all four hang cases; mutation recorded
  - `[low]` `[patch]` verification-gap: `wait_signal` can pass with nothing compared -- same entry as above
  - `[low]` `[patch]` verification-gap: the `Date` fallback is read only from a stand-in that formats the date the way the parser expects -- the stack part `outside` now checks the real proxy's `Date` header form
  - `[low]` `[patch]` verification-gap: `fake_date` unset -- same entry as above
  - `[low]` `[reject]` verification-gap: whole-second timing of a 1 s limit -- only the hang cases use it, and they end in under 2 s against a 6 s hang
  - `[low]` `[reject]` intent audit: the fallback applies whenever `serverTime` is missing, not only on the install page -- that is what the amended Always line says
  - `[low]` `[reject]` intent audit: `DEMO_CHECK_READ` and the extra exposure probe are not named in the intent -- an implementation detail and an item of this rework

### 2026-12-03 -- Review pass (rework 2, follow-up pass)
- verdicts: 21 findings -- high 0, medium 0, low 19, false 2, maybe-false 0 (11 patched; the other 10 rejected, each with its reason)
- findings:
  - Blind: the root cause is not tied to the reported 3-of-3 failure -- `false` -- the real `signalfail` setup, 300 runs under 16 busy loops against the script before the fix, gave 2 runs whose stdout held the `child setpgid ... Operation not permitted` line and differed from the run log, and 0 of 300 after the fix; the lead's own earlier full-file output shows the one failing row; the spec's Diagnosis now records both
  - Blind: the race rates in the diagnosis and in the mutation line disagree -- `low` `patch` -- the two texts measured different set-ups; both now state their set-up (stand-alone loops against the real path) and the measured counts
  - Blind: the new rows cannot pin the regression reliably -- `low` `patch` -- the 48-run row now also requires that each run made the failing read, and the mutation line says plainly that the 4000-launch row catches the race only in some runs, on a Mac
  - Blind: the stress block can leak 16 busy loops -- `low` `patch` -- the file's EXIT trap now kills the busy loops and the workers; the block waits on its own process ids
  - Blind: the row treats an empty run log as a failure, and extracts the two functions with sed -- `low` `reject` -- the case logs a `not-due` line by design, so an empty log is a failure of the run; a broken extraction gives status 127, which the row counts as red
  - Edge Case: the busy loops and workers outlive an interrupted run -- `low` `patch` -- same fix as the leak above
  - Edge Case: a worker that dies before writing its status file leaves the row green -- `low` `patch` -- the row requires all 16 status files
  - Edge Case: the workers' own loop prints noise under load -- `low` `reject` -- the worker loop only runs the function and a counter; a fork failure in it would fail the row visibly and is not a regression of the guard
  - Edge Case: on Linux the stress row passes without the guard -- `low` `patch` -- stated in the mutation line (the guard is pinned only by runs on a Mac)
  - Edge Case: the 48-run row caught nothing in 3 mutated runs -- `low` `patch` -- the row's comment and the mutation line say it pins the contract; the reached-the-read check was added
  - Edge Case: an empty run log fails the row, opposite of the hygiene rule -- `low` `reject` -- the row needs the logged `not-due` line to show the run completed; the hygiene row itself is untouched
  - Edge Case: a failed setpgid hides that the group never formed -- `low` `reject` -- the parent also sets the group, so the group exists (the hang rows kill their group and pass); no case shows a read that outlives its kill
  - Edge Case: a failed fork is now silent -- `low` `reject` -- the loop already ends at once on an empty pid and the read counts as ended; a guard would add a branch for a case no one showed
  - Edge Case: the claim that the 48-run row guards DW-126 -- `low` `patch` -- the same wording fix as above
  - Edge Case: one red observation of the stress row -- `low` `patch` -- the mutation line gives the observed count and the rates, and calls the outcome likely, not certain
  - Verification gap: the 48-run row can pass without making the read -- `low` `patch` -- each run's calls file must hold the `compose logs` call
  - Verification gap: the only catching row depends on a Mac's bash 3.2 -- `low` `patch` -- recorded in the mutation line (the spec's own record, not a deferral: nothing else can pin a shell race that Linux does not have)
  - Verification gap: the busy loops are killed only on the normal path -- `low` `patch` -- the EXIT trap, as above
  - Verification gap: a bare `wait` waits for every background job -- `low` `patch` -- the new blocks wait on their own process ids
  - Verification gap: the extraction by sed ranges could truncate -- `false` -- a truncated function gives status 127 and a red row
  - Intent audit: the diff shows no evidence that the silenced line is the lead's failing line -- `low` `patch` -- the reproduction on the real path and the lead's output are now in the Diagnosis; no code change

## Design Notes

**Governing ADs:**
- AD-24: the scheduled job from outside, `sign-in.json` and the status call, the 36-hour alert, `demo/` only, the proxy's allow-list, and the gate that is not HTTP Basic.
- AD-14: the status call's fields, closed, with no field added; decisions use instants of one answer and no clock of the reader's.
- AD-12: the saved copy's time.
- AD-22 and AD-23: tiers, and stacks through `ci/stack.sh`.

No AC contradicts an AD's Rule. The four task checks and the decision-count alert in AD-24's job are Story 18.9's.

**Decided in-stage:**
- **Alert channel.** The failed workflow run. GitHub notifies the owner of a failed scheduled run by default, with no new service, no write permission and nothing public beyond the run's own log. This is an inference from GitHub's documented behavior, labeled so until the owner's first run. The notice goes to the user who last changed the workflow's cron line, which is the owner who lands it. An issue was rejected: it needs `issues: write`, and it puts "the demo is down" in public view on the repository. Cost: one notice per failed run, at most 4 an hour while the demo stays down.
- **DW-88.** The host check publishes a count, not details, in `demo/state/outside.json`. The proxy serves it only with the gate cookie, and that check stays when the gate opens, so the file never becomes public. Putting a GitHub token on the host was rejected because it would put a secret on the public-facing server. Reading the host over ssh from CI was rejected because it would put a server key in CI. The owner reads the detail in `alerts.log` through the Contest Planner. The job also alerts when the signal stops moving, which catches a host check that has stopped altogether.
- **Weather.** This story implements the gateway-log half of the AC.
  - The newest 200 from the weather source in the gateway's log stands in for "the newest good reading". It also catches an instance that has stopped calling.
  - The "run of non-200 answers" counts answers after the last 200.
  - The check is armed by the `humidity` feature, so a demo without the weather feed (the skeleton today) raises nothing.
  - The instance's own newest good reading needs the humidity call, which does not exist yet, so that half is routed to Story 18.9 (frontmatter `deferred`).
  - Limits: 60 minutes, which is 6 fetches at Story 7.3's 10-minute interval and half the tile's 3-hour stale mark; and 3 non-200 answers over 30 minutes, which keeps one failed fetch with retries from alerting.
- **Other figures** (implementation details): a schedule of every 15 minutes at off-peak minutes; 3 tries, a 20 s timeout and a 15 s pause; a `fresh` window of about 2 minutes (a restore took about 10 s live and a crash about 5 s, E-223); a signal older than 10 minutes counts as stale (the check runs every minute, and skip runs keep writing during a 15-minute install); a gateway log window of 24 h.
- **Docker reads of the signal (rework 1).** Each of the three reads ends within `DEMO_CHECK_READ` seconds (default 10, whole seconds, tests only; the override is documented in the host check's header). A read that runs out of time is killed with its child and counts as "Docker does not answer": null gateway fields, a run of 0. A read that merely fails keeps the earlier behavior.
- **Language.** The script is Python, not bash with curl: it needs instant arithmetic, keeps secrets in one process, and works the same on the runner and on a workstation.

**Ledger inbox:**
- DW-88 is addressed: AC 4, the matrix row "Host alerts", the tier-1 and stack cases, and the alert channel above.
- DW-96 (terminal, by design in 18.4) is covered by the matrix rows "Demo down" and "Restarting".

**Rule 2:** `demo/host-check.sh` is extended at its exit points. `demo/outside-check.py` is a deliberate new file; the Code Map names its two siblings and gives the reason. The tests extend `proxy.test.sh`, `host-check.test.sh`, `demo-host-check.test.sh` and `demo-files.test.sh`, and the new tier-1 test reuses the shape of the `door.py` stand-in.

**Veto-window candidates (the spec proceeds on the working default):**
1. Security posture: the new proxy path `/_demo/outside.json` returns host state (a count and instants) to the holder of the gate cookie, including after the gate opens. Without the cookie it answers 404, like any unknown path. Related AD-24 reading: "every other path answers 404" covers the public view, and the proxy's own `/_demo/` files already exist (Story 18.1).
2. Secrets: the gate password becomes a GitHub Actions secret (`DEMO_GATE_PASSWORD`), and it must stay set in the host's `demo/.env` and in CI after the gate opens. Turning the gate off is done with `DEMO_GATE=off`, never by removing the password.
3. Public text: the job's log lines and step summary are public on a public repository. They hold check names, counts and instants only.
4. Moving an AC: the reading-age half of the weather AC is routed to Story 18.9 (not yet planned), as the lead directed.

**Human action items (owner-only, after the code lands):**
- Create the repository secret `DEMO_GATE_PASSWORD` with the demo's gate password.
- Land the workflow on `main` with the release. A scheduled workflow runs only from the default branch.
- Run "demo-check" once from the Actions tab, and confirm that a failed run's notice reaches you. A run before the secret exists fails at `gate`, which is a safe test.
- Note that GitHub disables a public repository's scheduled workflows after 60 days with no activity (inference); turn the workflow back on from the Actions tab if that happens.
- Expect `saved-copy` to alert while the daily install is off (`DEMO_INSTALL_HOUR` empty until Epic 30 names the hour), because the demo's saved copy is then older than 36 h.

**Lead's smoke (live):** run `bash demo/deploy.sh --config <file> up`, which carries the Caddyfile and host-check changes. After two minutes, run `DEMO_GATE_PASSWORD=<from the host> python3 -I demo/outside-check.py https://demo.ocudocket.com`. Expected: PASS for gate, page, sign-in, status, host-signal, host-check and host-alerts; `SKIP weather`; `saved-copy` as measured. Record the result in E-227.

**Lead follow-up (Rule 20 candidate):** AD-24 could state the job's alert channel (a failed run), the cookie-only host signal, and the limits above.

**Integration ACs, Consumed-by / Consumes:**
- Consumes: Story 18.1's gate and `/_demo/` block, Story 18.3's `fresh`/`install` pages, Story 18.4/18.5's host check and alert keys, Story 18.2's deploy, Epic 1's `sign-in.json`, login and status call.
- Integration ACs:
  - The outside check (consumer) reads the host check's `outside.json` through the real proxy on a real instance and alerts `host-alerts` when `space` is active (`host-check.test.sh outside`).
  - `host-signal.py` reads the real gateway's access log (`proxy.test.sh`).
- Consumed-by: Story 18.9, which extends this job with the task checks, the decision count and the reading age. Epic 30, which keeps `DEMO_GATE_PASSWORD` when it turns the gate off and runs this check after a release deploy.

**Lead rulings at the spec gate (2026-12-03, unattended, policy 7fb552c):**
- O1 (veto, U-49): the cookie-only proxy file `/_demo/outside.json` is kept (a proxy-owned file under `/_demo/`, like the gate page's own files; nothing of the instance is passed).
- O2 (veto, U-49): the gate password is the CI secret `DEMO_GATE_PASSWORD`; the release keeps it set on the host and turns the gate off with `DEMO_GATE=off`.
- O3 (veto, U-49): the job's public log holds only check names, counts and times; the alert channel is a failed workflow run (an inference until the owner's first run).
- O4 (veto, U-49): the reading-age half of the stale-weather AC moves to Story 18.9 (harvested from `deferred:` at dev_complete); the gateway-log half is built here.
- O5 (decide): the one-time owner steps are DW-120 (decision-pending, `note=human=`), for the epic-close decision sheet; no step here sets a secret or changes repository settings.

## Verification

**Commands:**
- `(loop) bash ci/tests/demo-outside-check.test.sh` -- expected: all PASS, exit 0
- `(loop) bash ci/tests/demo-host-check.test.sh` -- expected: all PASS, exit 0
- `(loop) bash ci/tests/demo-files.test.sh` -- expected: all PASS, exit 0
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/proxy.test.sh` (timeout 600000) -- expected: all PASS, no `ocd-epic18-proxy-*` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/host-check.test.sh outside` (timeout 600000) -- expected: all PASS, one `OUTSIDE` line, no `demo186o` left
- `(once) TMPDIR="$SCRATCH" bash demo/tests/host-check.test.sh running` (timeout 600000) -- expected: all PASS, no `demo184r` left
- `(once) TMPDIR="$SCRATCH" bash demo/tests/stack.test.sh` (timeout 600000) -- expected: the same PASS rows as before, no `demo181` left
- `(once) bash ci/static-checks.sh` -- expected: exit 0
- `(once) for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null || echo "FAIL $t"; done` (timeout 600000) -- expected: no FAIL line
- `(once) for t in ci/tests/[n-z]*.test.sh; do bash "$t" >/dev/null || echo "FAIL $t"; done` (timeout 600000) -- expected: no FAIL line

`$SCRATCH` is the session scratchpad. Run one stack test per call. Nothing contacts the live demo. The workflow is not run (it has no push trigger, and the epic branch has no CI).

**Shared surfaces:**
- `ci/tests/demo-files.test.sh`: the parse list, the header words, the addendum rows and section 3.
- The `/_demo/` block of `demo/caddy/Caddyfile` (`proxy.test.sh`, the no-cookie sweep of `check-exposure.sh`).
- `demo/tests/stub/Caddyfile`'s status path.
- The files under `demo/state/`, which the tier-1 hygiene and the stack tests' owner check list.
- The `ci/tests/*.test.sh` glob (one more file).
- `.github/workflows/` (one more file; `package-files.test.sh` reads `ci.yml` only).
- The addendum's section 3 list.

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Throwaway environments:** the `ci/stack.sh` stacks `demo186o`, `demo184r` and `demo181`, and the projects `ocd-epic18-proxy-*`, each started and removed by its own test. Nothing runs on slot B or any `c50-slot-*`.

**Planned mutations (Rule 19, one per AC; the implement stage observes each one and records it):**
- AC 1: the logout call dropped -> tier-1 "logout after sign-in" red.
- AC 2: the retry count set to 1 -> tier-1 "One slow call" red. `fresh` treated as a pass -> tier-1 "Restarting" red.
- AC 3: `>` changed to `>=` at 36 h -> tier-1 boundary red. `serverTime` replaced by a runner clock read -> tier-1 "Clock-free" red.
- AC 4: the cookie clause dropped from `@outside` -> `proxy.test.sh` "no cookie 404" red. `alerts` written as 0 -> tier-1 host-check case and stack `outside` red.
- AC 5: the run's 30-minute test dropped -> tier-1 "run 3 since 1,799 s" red.
- AC 6: the gate password printed in the `gate` alert text -> tier-1 no-secret case red.

**Observed mutations (Rule 19, implement stage; each applied, observed red, reverted by a copy of the file):**
- mutation: the logout call dropped -> `ci/tests/demo-outside-check.test.sh` "logout after sign-in: one sign-out, after the login and the status call" red (AC 1)
- mutation: `TRIES = 3` changed to `TRIES = 1` -> `ci/tests/demo-outside-check.test.sh` "one slow call: the first status try times out, the second answers" red (AC 2)
- mutation: a `fresh` page returned as a pass -> `ci/tests/demo-outside-check.test.sh` "restarting: the page is asked 9 times" and "restore in progress: the page is asked 3 times" red (AC 2)
- mutation: `>` changed to `>=` at the 36 h limit -> `ci/tests/demo-outside-check.test.sh` "limit: saved copy exactly 36 h old" red (AC 3)
- mutation: `serverTime` replaced by a runner clock read -> `ci/tests/demo-outside-check.test.sh` "limit: saved copy 36 h and 1 s old", the host-check and weather limits and the "clock-free" cases red (AC 3)
- mutation: the cookie clause dropped from `@outside` -> `demo/tests/proxy.test.sh` "gate on, no cookie: /_demo/outside.json is 404 from the proxy" red, and the gate-off and empty-secret rows (AC 4)
- mutation: `alerts` written as 0 -> `ci/tests/demo-host-check.test.sh` "a run writes outside.json" and "the 30th skip writes outside.json with alerts 1" red, and `demo/tests/host-check.test.sh outside` "space raised" red (AC 4)
- mutation: the run's 1,800 s test changed to `>= 0` -> `ci/tests/demo-outside-check.test.sh` "limit: weather: a run of 3 since 1,799 s" red (AC 5)
- mutation: the gate password added to the `gate` alert text -> `ci/tests/demo-outside-check.test.sh` "no output of any case ... holds the gate password" red (AC 6)
- mutation: the `RecursionError` clause dropped from the answer's JSON read -> `ci/tests/demo-outside-check.test.sh` "status: a deeply nested body" red (AC 2)
- mutation: the logout call made through the retrying call -> `ci/tests/demo-outside-check.test.sh` "logout answers 500: it is asked once, never retried" red (AC 1, AC 2)
- mutation: the not-printable password branch removed -> `ci/tests/demo-outside-check.test.sh` "gate: a password with a trailing newline" cases red (AC 2)
- mutation: the `if insecure` guard replaced by `if True` -> `demo/tests/proxy.test.sh` "outside-check.py without --insecure refuses the proxy's local certificate" red (AC 1)

**QA stage (Rule 19; applied, observed red, reverted by a copy of the file):**
- (QA) `ci/tests/demo-outside-check.test.sh` -- extended with five "defaults:" cases that read the 20 s timeout, the 15 s pause, 3 tries for a call and 9 fresh-page tries from the script's real retry loops (the request and the sleep replaced by recorders, no override set).
- mutation: `FRESH_TRIES` 9 -> 8, the pause default 15 -> 10 and the timeout default 20 -> 30 -> `ci/tests/demo-outside-check.test.sh` all five "defaults:" cases red (AC 2)

**Rework 1 (Rule 19; applied, observed red, reverted by a copy of the file, tree byte-identical):**
- mutation: the time test of the Docker read in `demo/host-check.sh` (`bounded_read`) changed to a limit that is never reached -> `ci/tests/demo-host-check.test.sh` "logs-hang", "psq-hang", "inspect-hang" and "the skip path with a Docker that does not answer" red (the review item on unbounded Docker reads)
- mutation: `now = server if server is not None else answered_at` in `demo/outside-check.py` changed to `now = server` -> `ci/tests/demo-outside-check.test.sh` the install-page cases ("host-check read against the signal's own Date header", "the host check stopped", "exactly 600 s", "a Date far ahead", and the two "limit: daily install page" rows) red (AC 4)
- mutation: the no-cookie probe of `/_demo/outside.json` removed from `demo/check-exposure.sh` -> `ci/tests/demo-files.test.sh` "open door: ... FAIL lines for ... paths" (the count `rows * 3 + 1`) and "check-exposure.sh does not fail an open /_demo/outside.json" red (Fix Pack)
- mutation: `gatewayStartedAt` forced to `-` in `write_signal`, and `want` of `wait_signal` forced to a value the file never holds -> `demo/tests/host-check.test.sh outside` "gatewayStartedAt in the signal is ..., not an Instant" and three "the proxy did not serve the new /_demo/outside.json" red (Fix Pack)
- After the patches: `demo-host-check.test.sh` 337 PASS, `demo-outside-check.test.sh` 183 PASS, `demo-files.test.sh` 479 PASS, `host-check.test.sh outside` 18 PASS (no `demo186o` left).

**Code review (Rule 19; applied, observed red, reverted by a copy of the file, tree byte-identical):**
- mutation: the access-log filter of `demo/host-signal.py` replaced by `if False:` -> `ci/tests/demo-outside-check.test.sh` "host-signal: the error log's line for a failed call is not a second answer" red (AC 5)
- mutation: a step name in `.github/workflows/demo-check.yml` given a colon (`Check the demo: from outside`) -> `ci/tests/demo-outside-check.test.sh` "... parses as YAML" red (AC 1)
- mutation: `rm -f -- "$tmp_file"` dropped from `write_signal` -> `ci/tests/demo-host-check.test.sh` "a signal step that fails: ... no outside.json.<PID> left" red (AC 4)
- After the patches: `demo-outside-check.test.sh` 173 PASS, `demo-host-check.test.sh` 327 PASS, `demo-files.test.sh` 478 PASS, `proxy.test.sh` 642 PASS (no `ocd-epic18-proxy-*` left), `host-check.test.sh outside` 17 PASS with one `OUTSIDE` line (no `demo186o` left), `ci/static-checks.sh` exit 0.

**Code review, re-review of rework 1 (Rule 19; applied, observed red, reverted by a copy of the file, tree byte-identical; run through a copy of the suite's setup and its host-signal section):**
- mutation: `kill -9 -- "-$1"` dropped from `kill_group` in `demo/host-check.sh` -> `ci/tests/demo-host-check.test.sh` "logs-hang", "psq-hang", "inspect-hang", "the skip path with a Docker that does not answer", "DEMO_CHECK_READ=0 means the default 10 s" and "a run stopped by TERM while a signal read hangs" red (the process-group kill)
- mutation: the read limit `$((read_wait * 10))` polls changed to `$((read_wait * 1000))` -> the same file's four hang rows (took 6 to 7 s) and "DEMO_CHECK_READ=0 means the default 10 s" (took 21 s) red (the bounded reads; replaces rework 1's line on the `SECONDS` test)
- mutation: the cleanup's kill and wait of a running read dropped -> "a run stopped by TERM while a signal read hangs" red (the cleanup)
- mutation: `if [ "$read_wait" -lt 1 ]; then read_wait=10; fi` dropped -> "DEMO_CHECK_READ=0 means the default 10 s" red (took 1 s) (the default and 0)
- After the patches: `demo-host-check.test.sh` 341 PASS, `demo-outside-check.test.sh` 183 PASS, `demo-files.test.sh` 479 PASS, `addendum.test.sh` 117 PASS, `demo-deploy.test.sh` 155 PASS, `tier-checks.test.sh` 38 PASS, `proxy.test.sh` 643 PASS (no `ocd-epic18-proxy-*` left), `host-check.test.sh outside` 19 PASS with one `OUTSIDE` line (host-check run 1 s, under the 10 s default read limit; no `demo186o` left), `ci/static-checks.sh` exit 0.

**Rework 2 ([Smoke] DW-126; Rule 19; applied, observed red, reverted by a copy of the file, tree byte-identical):**
- mutation: the stderr guard `{ ...; } 2>/dev/null` around the launch in `bounded_read` of `demo/host-check.sh` removed (the file before the fix copied back) -> `ci/tests/demo-host-check.test.sh` "bounded_read under load: 8 noise lines, 0 statuses other than 1 in 4000 launches" red, and in the same run the hygiene row "the run's stdout is not the lines it logged" red for post-clears, daily-late and daily-volrm-fails (observed once). The race is probabilistic and macOS-only (bash 3.2's job control; the Ubuntu runners of `ci.yml` run bash 5 and cannot show it, so the guard is pinned only by runs on a Mac): stand-alone it fired about 5 times in 7200 launches under load and about once in 7200 without load, and the new "bounded_read" row (4000 launches, 16 workers, 16 busy loops) caught it in one of one mutated full runs, so a regression is likely but not certain to turn it red in a given run. The row "a failing log read, 48 runs 8 at a time" (the real signal path, `logs-fails`) passed 3 of 3 mutated runs on this machine, so it pins the stdout equals log contract (and, since rework 2's review, that every run made the failing read) but does not catch the race by itself. The two stand-alone loops that found and confirmed the cause (300 `signalfail` runs under 16 busy loops: 2 stray lines before the fix, 0 after) ran in the session scratchpad and are not part of the suite.
- After the fix: `demo-host-check.test.sh` 343 PASS, exit 0, three full runs in a row; `demo-files.test.sh` 479 PASS, `ci/static-checks.sh` exit 0.

**Code review, rework 2 (Rule 19; applied, observed red, reverted by a copy of the file, sha256 identical; this replaces the rework 2 line above, whose row texts changed):**
- mutation: the launch's stderr guard in `bounded_read` removed (the group's closing `} 2>/dev/null` made `}`) -> `ci/tests/demo-host-check.test.sh` "bounded_read: a launch whose output file cannot be opened prints nothing on stderr, status 1" red (stderr: `readloop.sh: line 14: <tmp>/no-such-folder/read.out: No such file or directory`). This row does not depend on the race: it was red on every run here (bash 3.2), and the verification-gap layer's probe gave the same red and green under bash 5.2.21 (ubuntu:24.04). In the same full run (exit 1, 341 PASS, 3 FAIL) the two race rows were also red. The 48-run row failed once, on `sigrace-5-3`, printing the stray line `<case>/demo/host-check.sh: child setpgid (84133 to 84133): Operation not permitted`, the race on the failing-read path itself. The macOS load row printed 23 such lines in 4000 launches. Those two rows show the race only by chance. Rework 2 measured: stand-alone loops gave about 5 stray lines in 7200 launches under 16 busy loops, and about 1 in 7200 without; 300 `signalfail` runs under 16 busy loops gave 2 before the fix and 0 after.
- After the patches: `demo-host-check.test.sh` 344 PASS, exit 0, in four full runs in a row (247 to 253 s each). The first two ran before a one-line comment change in the test file; the last two ran on the final bytes. The 48-run row takes about 4 s, the deterministic row 1 s and the macOS load row 28 to 31 s. `demo-files.test.sh` 479 PASS; `ci/static-checks.sh` exit 0. The code before the fix (63cafed), run in a clean `env -i` environment, passed every row (341 PASS): the lead's 3-of-3 was not reproduced.

## Auto Run Result

Status: done
Blocking condition: none

**Rework 2 ([Smoke] DW-126, this pass only).** The stray line was the shell's own `child setpgid (<pid> to <pid>): Operation not permitted`, printed by macOS's bash 3.2 when a Docker read that ends at once races `set -m`. It reached the run's stdout (not the run log), so the hygiene row "the run's stdout is not the lines it logged" failed on `signalfail`, whose fake log read exits 1 immediately. The launch in `bounded_read` (`demo/host-check.sh`) now runs with stderr silenced, so the shell's message reaches no one; the group kill is unchanged. Measured on the real `signalfail` setup, 300 runs under 16 busy loops: 2 runs with the stray line before the fix, 0 after. The hygiene row is untouched. The race is rare, so the failing rate on a given machine depends on its load.

**Rework 2 files changed.** `demo/host-check.sh` (the launch of `bounded_read`), `ci/tests/demo-host-check.test.sh` (two rows after `hygiene signalfail`: 48 runs of the failing read 8 at a time, each of which must make the read and print only what it logs; and 4000 launches of a read that ends at once under load; the EXIT trap kills the busy loops and workers) and this spec.

**Rework 2 review.** Four layers, 21 findings: low 19, false 2, no high or medium. Patched: 11 rows (all low); rejected: 10, each with its reason in the triage log; deferred: none. No `high` was patched, so no follow-up pass is recommended (`followup_review_recommended: false`).

**Rework 2 verification.** `ci/tests/demo-host-check.test.sh` 343 PASS, exit 0, three full runs in a row (after the last patch). After the patch: `demo-files.test.sh`, `demo-outside-check.test.sh` and `ci/static-checks.sh` exit 0; `demo/tests/host-check.test.sh outside` 19 PASS with one `OUTSIDE` line (no `demo186o` left). The proxy test, the `running` and `stack` parts and the two `ci/tests` sweeps were not re-run: this pass changed one launch line of `bounded_read` and one test file. Mutation (Rule 19) is under `## Verification`, "Rework 2". The mutation was observed red before the review patches; the patches only add conditions to the rows and were not re-mutated.

**Rework 2 residual risks.** The stress row catches a removed guard only in some runs, and only on a Mac (the Ubuntu runners cannot show the race). A single run of the file passes or fails by chance on a loaded Mac if the guard is lost.

**Summary (rework 1 only).** The four open review items are done. The host signal's three Docker reads (`demo/host-check.sh`) each end within `DEMO_CHECK_READ` seconds (default 10): a read that runs out is killed with its process group and counts as "Docker does not answer", on the skip path too. During the daily-install page `host-check` in `demo/outside-check.py` compares the signal with the `Date` header of the same answer, so a stopped host check is reported (AC 4, the amended Always line). `demo/check-exposure.sh` asks `/_demo/outside.json` once without the cookie and expects the proxy's 404. The stack part `outside` checks `gatewayStartedAt` and waits for the proxy to serve the new file before each outside check.

**Files changed.** `demo/host-check.sh`, `demo/outside-check.py`, `demo/check-exposure.sh`, `demo/tests/host-check.test.sh`, `ci/tests/demo-host-check.test.sh`, `ci/tests/demo-outside-check.test.sh`, `ci/tests/demo-files.test.sh`, the addendum row E-225, and this spec. No new file.

**Review.** Four layers, 23 findings: medium 3, low 20. Patched: 15 rows (3 medium, 12 low); rejected: 8 (each with its reason in the triage log); deferred: none. No `high`, so no follow-up pass is recommended (`followup_review_recommended: false`).

**Verification.** `demo-host-check.test.sh` 337 PASS, `demo-outside-check.test.sh` 183 PASS, `demo-files.test.sh` 479 PASS, `proxy.test.sh` 642 PASS (no `ocd-epic18-proxy-*` left), `host-check.test.sh outside` 19 PASS (no `demo186o` left), `host-check.test.sh running` 25 PASS (no `demo184r` left), `stack.test.sh` 30 PASS (no `demo181` left), `ci/static-checks.sh` exit 0, and both `ci/tests` sweeps without a FAIL line. Mutations (Rule 19) are under `## Verification`, "Rework 1".

**Process note.** This pass's implementation was done by the stage agent itself, not by a separate handoff subagent; the four review layers ran as subagents.

**Residual risks.** The process-group kill is tested under the macOS shell (bash 3.2) with fakes; a real hung `docker compose` is not exercised. The `Date` fallback is read from the real proxy only for its header form. The live run (E-227) and the owner's steps stay as before (DW-120).
