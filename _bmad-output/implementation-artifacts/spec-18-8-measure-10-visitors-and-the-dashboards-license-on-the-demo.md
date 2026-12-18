---
title: "Story 18.8: Measure 10 visitors and the dashboards' license on the demo"
type: 'feature'
created: '2026-12-05'
status: 'done'
review_loop_iteration: 0
baseline_revision: 'd80d91b76ae0b870bad7be30694acfedd46fe4bf'
baseline_commit: 'fde35b4e483d89effbdd9e2fff65061b1919a404'
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-18-context.md'
warnings: [oversized]
deferred:
  - summary: >-
      AD-24's sentence "the application answers 403" when no license unit is free is incomplete: for a page session opened with the
      sign-in group's cookies the platform answers 503 (the portal's Home page, the viewer and the viewer's SVG page).
    evidence: |-
      E-236 (`capacity.test.sh busy`, stack demo188b): with all 8 units held by `units.sh hold --fill`, the three paths answered 503 with
      no proxy header; the viewer's script, an image and the broker POST answered 200. The proxy now maps a viewer path's upstream 503
      as well as 403 to the busy page (veto item 2's working default), so a 503 from a viewer path while the instance restarts also
      shows that page. The lead amends AD-24's text.
  - summary: >-
      DW-251 (about six sign-ins from one address exhausting the license) is not reproduced: AD-16's "one unit for each account and
      address" held for 10 and 30 dashboard sessions.
    evidence: |-
      E-233 (stack demo188s): 30 sessions from the proxy's one address took one unit (`shared=yes`, no refusal), and a sign-out gave it
      back within one reading. An abandoned session still held its unit after 480 s (E-234). The cause on Story 8.3's QA stack is
      unknown (inference: sessions of another kind, such as portal form sign-ins).
  - summary: >-
      ./install.sh pins COMPOSE_PROFILES=bi on a first run and then starts only iris and superset, so a first deploy (`deploy.sh up`)
      no longer started the proxy; `deploy-host.sh configure` now writes an empty COMPOSE_PROFILES line when the root .env has none.
    evidence: |-
      `demo/tests/deploy.test.sh update` first failed with caddy and gateway left in the state Created and a Superset service running.
      Story 18.10 adds Superset to the overlay and must replace that empty line (and the first deploy's start of the proxy).
  - summary: >-
      Whether the 125 s the three 65 s answers took in `proxy.test.sh` (not 65 s) comes from the stand-in's listeners or from the proxy
      is not known.
    evidence: |-
      The three requests are started together; each reached the client with its own status and body, and with response_header_timeout
      30s they ended after 30 s with 504, so the test is not vacuous. (unverified)
  - summary: >-
      A deploy config that drops DEMO_WEATHER_SERVICE (or empties OCUDOCKET_STEPS) after a value was deployed sends nothing for that name,
      so the host keeps the earlier value; an empty value is not carried to the host.
    evidence: |-
      deploy.sh sends only the names the config sets (`is_set`); the weather service is not switched in this story, so nothing is wrong
      yet. Story 18.9 switches the weather to `nws` and should send the name even when empty. (unverified on a live host)
    location: >-
      demo/deploy.sh, demo/deploy-host.sh step_configure
    severity: low
---

<intent-contract>

## Intent

**Problem:** Nobody has measured the demo with visitors. It is not known whether a dashboard renders through the proxy's allow-list, how many license units dashboard sessions from the proxy's one address take, how long a unit stays held, or whether 10 visitors fit in 8 units and 4 GB. DW-251 is still unexplained: about six sign-ins from one address used up the license. The demo also still runs Epic 18's code from before Epics 2 to 8 merged, and `deploy.sh` cannot put new code on a running demo (DW-114). Six small ledger items wait on this story.

**Approach:**
- Add an update path that installs new code on a new volume. It reuses the daily install's switch and fall-back.
- Add two tools: a measurement tool run from a workstation (`demo/capacity-test.py`) and a host-side reader of license units and memory (`demo/units.sh`).
- Add a browser spec that renders the dashboard through the proxy.
- Prove all of this on local `ci/stack.sh` stacks and record the local figures in the addendum.
- The lead runs the same commands against the live demo at smoke.
- Also close the inbox: split the two oversized tests, fix the sampler flake, pin the proxy timeouts, prepare the gateway for the weather service, and count the host check's and outside job's units.

## Boundaries & Constraints

**Always:**
- **Footprint.** Work in `demo/` and in new `ci/tests/demo-*.test.sh` files and their helpers. Out-of-footprint edits that are allowed and must be reported:
  - `ci/install-tier/lib.sh` (DW-170);
  - `ci/tests/tier-checks.test.sh`;
  - `ci/tests/demo-files.test.sh` (pins);
  - the addendum.
- **`demo/capacity-test.py [--insecure] <base-url> visitors|sessions|basic|busy [options]`.** Python 3.9+, standard library only, run as `python3 -I`.
  - It loads `demo/outside-check.py` by path, as `release-test.py` does, and uses its `Client`, `Answer`, `open_gate` and `check_sign_in`.
  - It runs several visitors at once with threads. Each visitor has its own `Client`: its own gate cookie, its own token and its own cookies.
  - Inputs come from the environment only:
    - `DEMO_GATE_PASSWORD`.
    - `DEMO_CAPACITY_SAMPLE`: a command, split with `shlex`, that prints `demo/units.sh` sample lines. Locally it is `bash demo/units.sh` run in the stack's folder. Live, the lead supplies an ssh command; the tool never runs ssh itself.
    - `DEMO_CAPACITY_HOLD`: the same kind of command for `units.sh hold`. It is needed by `busy` only.
  - A missing sample command (or a missing hold command for `busy`), a bad URL, an unknown subcommand or option, or a second address exits 2. The usage line holds no value.
  - It prints `RESULT <measurement> key=value ...` lines and one `PASS <check> <count>` or `FAIL <check> <text>` line per check, then `failed=<n>`. It exits 0 when no check failed and 1 otherwise. A failed `gate` makes every later check `FAIL ... no control`.
  - It prints no secret: not the gate password or cookie, the shared password, a token, a session cookie, or a body of `sign-in.json` or of a login answer. Holders (`<account>@<address>`) and statuses are printed.
- **A visitor** opens the gate and does the screen's work:
  - `GET /ocudocket/` and the files its `index.html` names;
  - `GET /ocudocket/sign-in.json`;
  - the token sign-in `POST /ocudocket/api/login` (with `Origin: <base>`, lesson 1);
  - `GET /ocudocket/api/v1/status` every 2 s while it runs (the frame's poll, E-128);
  - `GET /ocudocket/api/v1/kpis` once;
  - `POST /ocudocket/api/logout` at the end.

  A **dashboard visitor** also does `GET` of the viewer at `warehouse.dashboards.viewer`'s address (`/csp/sc/_DeepSee.UserPortal.DashboardViewer.zen?DASHBOARD=OcuDocket/OcuDocket%20KPIs.dashboard`) and of the viewer's SVG page, with the cookies its sign-in set (the sign-in group, E-120). It counts as open when the viewer answers 200 with no `IRISPassword` field.
- **Measurements.** Each one samples at fixed points: before (settled, as `lu_settle` does: three equal unit readings 2 s apart, at most 60 s), at each step, and after.
  - `visitors [--count 10] [--dashboards 4] [--seconds 60]`:
    - N visitors run at once for the given seconds, and the first `--dashboards` of them open the dashboard. The sampler runs every 5 s meanwhile.
    - Then an eleventh visitor signs in and must get `/ocudocket/` 200, its login 200 with a token, and the status 200.
    - Checks: `visitors` (every screen call answered 2xx, no 5xx or 4xx; the units never above the enforced units; the dashboard visitors' viewers open), `memory` (the instance container's peak below 4096 MiB) and `eleventh`.
    - One `RESULT visitors` line gives `count`, `dashboards`, `units_before`, `units_peak`, `holders_peak`, `mem_peak_mib`, `refused` and `seconds`.
  - `sessions [--counts 10,30] [--hold-max 600]`:
    - For each count, from the tool, which is one address seen by the instance through the proxy: open that many dashboard sessions (each its own sign-in), all held open together.
    - Read units and holders after the 1st, 2nd, 5th, 10th and every 5th after that.
    - Record the first session whose viewer did not open, with its status and whether the proxy served `busy`.
    - Then end them all with the sign-out, and read every 5 s until the units are back to the settled baseline or `--hold-max` passes (the time a unit stays held after a sign-out).
    - Then open one session, drop it with no sign-out, and read the same way (the time a unit stays held after an abandoned session).
    - `RESULT sessions count=<n> units=<n> holders=<...> shared=<yes|no> first_refused=<k|none> status=<code>` and `RESULT hold end=signout|abandoned seconds=<n|>max>`. These are recordings: they fail only when the tool could not measure.
  - `basic [--calls 20]`: HTTP Basic status calls as the shared account through the proxy, sampled after each. `RESULT basic units_before units_peak units_after holder held_seconds verdict=moment|held`, where `moment` means no unit held by the shared account in any sample after the calls end. It is a recording for the Contest Planner (AR-66, UX-DR98), never a FAIL.
  - `busy`:
    - Start `DEMO_CAPACITY_HOLD` (`units.sh hold --fill <s>`) and wait for its `HELD <n>` line. Then read units (they must equal the enforced units).
    - A new dashboard visitor asks the user portal and the viewer pages: each must answer the proxy's busy page (503, `X-OcuDocket-Proxy: busy`, `Cache-Control: no-store`).
    - Record the status of each other viewer path kind (SVG page, a script, an image, the broker POST).
    - A new visitor must still get Sam's screen (page, login, status, each 200).
    - Wait for the hold to end, and read the units back at baseline.
    - Checks: `busy` and `screen-when-full`.
- **`demo/units.sh [sample | hold --fill <seconds> | hold <n> <seconds>]`**, run from the repository root on the host or in a stack's folder. Bash 3.2, no root, no sudo, writes no file. It unsets the Compose variables of the caller's environment, as `accounts-check.sh` does.
  - `sample` (the default) prints, from one `iris session` in `%SYS` through `docker compose exec -T iris`:
    - `UNITS consumed=<LUConsumed> available=<LUAvailable> enforced=<KeyEnforcedUnits>`;
    - `LICENSE maxcon=<MaxConnections>`;
    - one `HOLDER <UserId> lu=<LU> type=<Type> connects=<Connects> cspcon=<CSPCon> grace=<Grace>` per `%SYSTEM.License:UserList` row;
    - `MEMORY iris_mib=<n>` from `docker stats --no-stream` of the instance's container;
    - `SAMPLE seconds=<n>`.
  - The session text sets, kills and saves nothing. The `00` holder is the reading session itself (E-122) and is printed like any other.
  - `hold` starts `n` (or `enforced - consumed`) background `iris session` processes. Each takes one unit with `$SYSTEM.License.Login("ocd-hold-<i>")`, prints a ready line, `Hang`s for the given seconds and `Halt`s. The script prints `HELD <n>` once all are ready, waits on their PIDs (never `pgrep`, lesson 6) and prints `RELEASED`. The units return when the processes end. Nothing is written in the instance.
  - Output is fixed words, names, numbers and the instance's own holder ids. Exit codes: 0 ok, 1 when the instance could not be read (`FAIL units the instance could not be read`), 2 usage.
- **The dashboard through the proxy.** A browser spec signs in with "Enter the demo" and opens the screen's "Dashboards" entry (a new tab). It requires:
  - no sign-in form;
  - the six widget titles;
  - every request of the tab answered 2xx or 304 with no `X-OcuDocket-Proxy` header (nothing refused by the allow-list);
  - the six charts' values equal to the tiles of `GET /v1/kpis` read with the tab's token, as `web/browser/dashboards.spec.ts` compares them.

  A resource the proxy refuses is added to the viewer allow-list in `demo/caddy/Caddyfile`, as a pattern no wider than the measured requests (E-201's style). After any allow-list change, `check-exposure.sh --more demo/release-paths.txt` must still pass on a real stack.
- **The update path (DW-114):** `bash demo/deploy.sh --config <f> [--ref R | --from DIR] update`.
  - **Preconditions.** The host is `running` and the package digest differs from the recorded one. Otherwise it prints one line and exits 1, changing nothing. The same digest points to `up`.
  - **`up`.** It keeps refusing a changed package; its message now names `update`.
  - **Order of steps:**
    1. Turn the host check's cron line off.
    2. Wait on the host check's lock PID until it ends, at most `DEMO_UPDATE_WAIT` seconds (default 1200). Then hold the lock for the whole update, in a way `host-check.sh`'s `take_lock` respects. On a timeout it turns cron back on, prints one line and exits 1, having changed nothing.
    3. Keep a copy of the host folder's synced files.
    4. Sync, configure and validate as `up` does.
    5. Tag the current instance image so that it can be started again.
    6. `docker compose build iris`.
    7. Run the daily install's steps now, with no hour or day test: `bash demo/host-check.sh --install-now`, under the same lock and journal. It seeds a new volume, starts it, waits until ready, writes `DEMO_VOLUME`, removes the earlier volume and runs the post-check.
    8. On `installed`: write the label, restart `caddy` and `gateway`, turn cron on, run the exposure check, exit 0.
  - **On a fall-back (or any failure after the sync):**
    - the earlier image is tagged back before the instance starts on the earlier volume;
    - the host folder's synced files are put back from the copy;
    - the label is unchanged, cron is turned on, and the exit is 1 with one line naming the step.
    - The host then runs one package (the 18.2 ruling: no mixed code).
    - `recover_install` finishes a killed update the same way: the journal records the earlier image id.
  - Every action logs one timestamped line with no secret. Every file keeps the deploy user and its mode.
- **`OCUDOCKET_STEPS`** joins the deploy config's root-`.env` names. The demo then installs with step 1 on (`OCUDOCKET_STEPS=1`), so Epic 8's dashboards exist there. `release/steps` is not edited.
- **Proxy timeouts (DW-228):** every `reverse_proxy iris:52773` in `demo/caddy/Caddyfile` (screen, API, viewer) states `transport http { response_header_timeout 90s read_timeout 90s }`. Nothing on a passed path can end a request before the web gateway's 60 s.
- **Weather gateway (DW-270):** the new `demo/.env` key `DEMO_WEATHER_SERVICE` selects the gateway's rule.
  - Empty or absent keeps today's rule exactly: the `DEMO_WEATHER_PATH` prefix.
  - `nws` passes only:
    - `GET /gridpoints/CTP/109,38`
    - `GET /gridpoints/CTP/109,38/stations`
    - `GET /stations/<3 to 5 letters or digits>/observations/latest`
  - Under `nws`, a request with a query is refused, and so is every other method or path. The gateway sets `header_up User-Agent "OcuDocket (weather feed)"`, keeps `Accept`, and sets `Host` to the upstream's.
  - Any other value refuses everything. Refusals stay 403 with `X-OcuDocket-Proxy: refused`.
  - The deploy config takes the key, and `DEMO_WEATHER_PATH` is required only when the key is empty. The examples document it.
  - The demo's configuration is not switched.
- **Test split (DW-269):** these keep the same cases and the same PASS lines, each file 1000 lines or fewer:
  - `ci/tests/demo-host-check.test.sh` becomes that file plus `demo-host-check-install.test.sh`, `demo-host-check-signal.test.sh` and the sourced helper `demo-host-check-lib.sh`;
  - `ci/tests/demo-deploy.test.sh` becomes that file plus `demo-deploy-checks.test.sh` and the sourced helper `demo-deploy-lib.sh`.

  Before adding any new case, the sorted PASS lines of the old file must equal the sorted union of the new files' lines.
- **Sampler control (DW-170):** `lu_control` in `ci/install-tier/lib.sh` passes when the sample taken after the page holds a holder `<account>@...` that the settled baseline sample did not hold, and the units rose by at least 1. Other new holders are printed on the line (for example `_SYSTEM 1`) and never fail it. The pass and fail lines carry `lu_details`.
- **New addendum rows** start at E-232, in number order, under a new section "The demo's capacity and license (Story 18.8, <date>)", where `<date>` is the UTC date of the local measurements written as `2026-12-DD`. The rows hold local figures only; every live figure is "pending the lead's smoke".

**Never:**
- Contact the live demo. Never `ssh`, `scp` or `rsync` from a stage, and never start anything but `ci/stack.sh` stacks and `ocd-epic18-*` projects. Never use a `c50-slot-*` for tests.
- Change anything inside the instance, or edit `src/`, `python/`, `web/`, `install.sh`, `reset.sh`, `docker/`, `Dockerfile`, the root compose file or `release/steps`. A need there is a `## Clarification Needed`.
- Amend an AD. A measurement that contradicts one (AD-16's "one license unit for each account and address", AD-24's "the application answers 403") is recorded in the addendum, added to `deferred:` and named in `## Auto Run Result`. The lead takes the amendment.
- Switch the demo's weather source, edit `~/git/contests/contest-50/demo-host/`, or write a host address, user, key or provider id into any file.
- Print, log or commit a secret. Never put a password in a URL or on a command line.
- Add a third-party package, or assume a license figure from another project (lesson 7).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Render | Real demo stack, step 1 on, Chromium through the proxy | The dashboard tab shows six titles and six charts whose values equal the tiles. Every request is 2xx or 304, none from the proxy. | A refused resource is a FAIL naming the path; the allow-list is fixed |
| Ten visitors | `visitors --count 10 --dashboards 4` | `PASS visitors`, `PASS memory`, `PASS eleventh`, `RESULT visitors ...` | -- |
| Over memory | Sampler reports 4096 MiB or more | `FAIL memory <peak>`, exit 1 | -- |
| A visitor refused | A screen call answers 5xx or 4xx | `FAIL visitors <path> <status>` | never a vacuous pass: 0 visitors run is a FAIL |
| Eleventh refused | The 11th visitor's login, status or page is not 200 | `FAIL eleventh <step> <status>` | -- |
| 10 / 30 sessions (DW-251) | `sessions --counts 10,30` | `RESULT sessions` per count, with units, holders, `shared` and `first_refused` | A tool fault is a FAIL; a refusal is recorded |
| Unit hold | Sign-out, then an abandoned session | `RESULT hold end=signout seconds=..` and `end=abandoned ...` (`>max` when still held) | -- |
| Basic (Confirm row) | `basic` | `RESULT basic ... verdict=moment\|held` | recorded, never a FAIL |
| Busy | `units.sh hold --fill` running; a new dashboard visitor | Home and the viewer answer 503 `busy` `no-store`; a new visitor gets the screen, login and status 200 | If the platform answers something else on a page path: `FAIL busy <path> <status>`, recorded (see veto item 2) |
| Host check and outside job (DW-97) | 10 sessions open; one host-check run with nothing due; one `outside-check.py`; a stopped container started by the host check (post-check with heartbeat) | Units and holders before and after each, whether the 10 viewers still open after each, and the post-check's peak units and holders (sampled every 2 s) | recorded |
| Sampler | `units.sh` with Docker failing; a bad argument | `FAIL units the instance could not be read` exit 1; usage exit 2 | no secret in any output |
| Usage | No base, two bases, an unknown subcommand, or no `DEMO_CAPACITY_SAMPLE` | exit 2, no value printed | -- |
| Gate | Gate password unset or wrong | `FAIL gate`; the rest `no control`; exit 1 | -- |
| Update (DW-114) | Running demo, changed package, `update` | New volume, new image, `installed`, label written, cron on, exposure passes, exit 0 | -- |
| Update refused | Same digest, or state not `running` | One line, exit 1, nothing changed | -- |
| `up` on a changed package | As 18.2 | One line naming `update`, exit 1, nothing changed | -- |
| Update falls back | The new package's install fails | Earlier image and volume serve; folder files restored; label unchanged; cron on; exit 1 naming the step | `ALERT install` raised by the host check |
| Host check busy | Lock held by a live host check | Update waits on its PID, then proceeds; past `DEMO_UPDATE_WAIT` it refuses, cron back on, nothing changed | -- |
| Slow answer (DW-228) | Stand-in answers after 65 s on a screen, an API and a viewer path | Each answer reaches the client through the proxy with its own status and body | -- |
| Gateway nws (DW-270) | `DEMO_WEATHER_SERVICE=nws` | The three GETs pass, `User-Agent: OcuDocket (weather feed)` arrives upstream; a query, another grid, `/points/...`, a POST, `..` or the Open-Meteo prefix get 403 refused | -- |
| Gateway default | Key empty | Today's cases of `proxy.test.sh` section 16 unchanged | -- |
| Sampler control (DW-170) | Baseline `00 1`; after the page `00 1`, `ocdcontrol@x 1`, `_SYSTEM 1` (read 3) | PASS, with `_SYSTEM 1` named as another new holder | No `ocdcontrol@` holder: FAIL with details |
| Split (DW-269) | The old and new test files | The same sorted PASS lines, each file 1000 lines or fewer; `static-checks.sh` section 8 passes | -- |

</intent-contract>

## Code Map

- `demo/outside-check.py` -- READ-ONLY, loaded by path. Reused pieces:
  - `whole_seconds` L78; `Answer` L85-99 (`.proxy()`, `.json()`);
  - `Client` L102-193. Use `once` (L118), not `call`, so that a 503 busy page is seen and not retried. The `Cookie` header given in `headers` wins.
  - `Report` L224-242, `open_gate` L251-273, `check_sign_in` L276-297 (returns the access token).
  - It has no threads. Give each visitor its own `Client`.
- `demo/release-test.py` -- READ-ONLY sibling to follow:
  - the loader at L78-82 (`sys.dont_write_bytecode`, `spec_from_file_location`);
  - the `Door(oc.Client)` subclass at L110-115 that adds `Origin`;
  - the command override from the environment, split with `shlex`, at L407 (the model for `DEMO_CAPACITY_SAMPLE` and `_HOLD`);
  - the viewer constants at L93-102.
- `ci/install-tier/lib.sh` -- EXTEND (DW-170).
  - `lu_sample` L132-138 has the session text for units and holders. `units.sh` copies its RES-line idea, adding `KeyEnforcedUnits`, `LUAvailable`, `MaxConnections` and the `CSPCon` column. Reason for the copy: `lib.sh` is workstation test tooling run through `ci/stack.sh`, and the host runs the release tree's `demo/` only (confirm `ci/` is absent from `ci/release-tree.sh`'s output).
  - `lu_settle` L157-173; `lu_rise` L201-203 (new holders against a baseline sample).
  - `lu_control` L238-267: the pass condition at L248 requires `v == before+1` exactly. This is the flake: a `_SYSTEM` holder of unknown origin came and went.
  - Fix: take a baseline sample after the settle, judge by `lu_rise` for `<account>@` with `v >= before+1`, and print the other new holders and `lu_details`. Factor the decision into a small function, for example `lu_control_seen <base-sample> <sample> <account> <before> <v>`, which `ci/tests/tier-checks.test.sh` cuts out and tests as it does `lu_settle` and `lu_rise` (L158-219).
  - Callers: `default.sh:245`, `demo.sh:302`, `screen.sh:148`, `dashboards.sh:53`.
- `demo/accounts-check.sh` -- its `dc` (Compose with the `unset`) and `session` helpers (L44-46) are the ones to reuse. Prefer moving them into a small sourced `demo/session.sh` that both scripts source (Rule 2). `host-check.sh` is the cron script and is never sourced.
- `demo/host-check.sh` (1019 lines) -- EXTEND (DW-114).
  - `take_lock` L186-206 (`is_host_check` decides a live holder: it must also accept the deploy's holder); `install_due` L641-648; `fall_back` L654-683; `finish_switch` L687-695.
  - `daily_install` L699-832: the dataset check, `read_mount`, `d_new`, free space, the journal, the marker, the stop, the seed run, `dc up -d --no-deps iris`, the readiness loop L795-815, `write_env_volume` L590-607.
  - `recover_install` L836-855; `main` L861-902.
  - Add `--install-now`: the same `daily_install`, skipping `install_due` and the day file, and taking the earlier image id for the fall-back.
  - Today the script takes no arguments. Keep a bare run exactly as it is, and update the header.
- `demo/deploy.sh` -- EXTEND.
  - Subcommands L5-28 and L82-116; `local_names`/`sent_names` L121-122 (add `OCUDOCKET_STEPS` and `DEMO_WEATHER_SERVICE`, and `DEMO_UPDATE_WAIT` if it is configurable);
  - the phases of `up` L314-510; the digest L395-411; the refusal L413-420 (its message names `update`); rsync L422-429.
- `demo/deploy-host.sh` -- EXTEND.
  - Steps L646-667; `step_configure` L279-350 (which file each name goes to); the first install L452-518 (`docker compose build iris` at L467); `step_update` L520-525; `cron` and `label`.
  - Add the update's host steps: cron off and on, wait for the lock, the folder copy, the image tag, build, `host-check.sh --install-now`, restore on failure.
- `docker/after-start.sh` L5-7 -- READ-ONLY. A captured volume whose installed Version differs from the image's writes `failed`. So a fall-back must start the earlier image, not the new one.
- `demo/compose.yml` -- READ-ONLY unless a test needs it. The volume is named by `DEMO_VOLUME` (L59-60). The instance image is built (`build: .` in the root file), with no `image:` name, so its tag is Compose's `<project>-iris`.
- `demo/caddy/Caddyfile` -- EXTEND.
  - `(pageupstream)` L67-84, `(viewerupstream)` L87-94 (`@busy status 403`), and the API `reverse_proxy` at about L284: each gets the transport timeouts.
  - The viewer allow-list is L288-340 (`@viewerpage`, `@viewersvg`, `@broker`, `@viewerscript`, `@viewerimage`). `@twice` L162-168 allows `%` only for the broker and svgPage.
- `demo/gateway/Caddyfile` (26 lines) -- EXTEND: the `nws` matcher beside `@forecast`.
- `demo/.env.example`, `demo/deploy.conf.example` -- document `DEMO_WEATHER_SERVICE` and `OCUDOCKET_STEPS` (names only).
- `~/git/contests/contest-50/OcuDocket/.worktrees/epic-7/python/ocudocket_io/weather_feed.py` -- READ-ONLY reference.
  - The paths are at L163, L166 and L169, with at most 3 stations (L37).
  - The User-Agent is at L31; `Accept: application/geo+json` is at L7 and L78.
  - `base` comes from the caller, so on the demo it would be `http://gateway:8090`.
- `demo/tests/stub/weather.Caddyfile` -- EXTEND: answer the three NWS paths and echo `User-Agent`.
- `demo/tests/stub/Caddyfile` and `demo/tests/stub-iris.yml` -- EXTEND with a slow answer (65 s) on one screen, one API and one viewer path. Caddy has no delay directive; for example, the stand-in's command also runs a busybox `nc` listener that answers after `sleep 65`, and the stub reverse-proxies `zz-slow` paths to it.
- `demo/tests/proxy.test.sh` (951 lines) -- section 16 (gateway) L512-564: add the `nws` cases and the slow-answer cases. Run them in parallel inside the test, so they add about 65 s.
- `demo/tests/overlay.sh` -- reuse `overlay_prepare`, `overlay_up`, `overlay_configure`, `overlay_start`, `wait_proxy`, `open_gate` and `overlay_teardown`, with `$dir`, `$base` and `$gate_password`.
- `demo/tests/stack.test.sh` L160-180 -- the browser run is local node with `web/node_modules`, Playwright 1.65.1, `OCD_DEMO_SPEC`. It copies every `demo/tests/browser/*.spec.mjs`.
- `demo/tests/browser/gate.spec.mjs` -- the sign-in steps (`#gate-password`, "Enter the demo", `ocu-root ocu-home`, the token in sessionStorage `ocudocket.session`) and the viewer request checks (L106-136). Sibling for the new `dashboard.spec.mjs`.
- `web/browser/dashboards.spec.ts` -- READ-ONLY. The chart-value read (`zenPage` chart components) and the comparison with `/v1/kpis` tiles. Copy that logic into the `.mjs` spec with the reason: demo specs run from a scratch copy of `demo/tests/browser/` only.
- `src/OcuDocket/Text/Warehouse.cls:53`, `web/src/app/warehouse/area.ts:10` -- READ-ONLY. The viewer's address.
- `demo/tests/deploy.test.sh` (parts `up` L235-367, `rollback`) -- add the parts `update` and `update-fallback`. Change one comment line of a class under the tree's `src/` so the digest differs, and see the new content inside the image. For the fall-back, use a class that does not compile.
- `demo/tests/host-check.test.sh` (parts `running`, `stopped`, `daily` L457-639, `fallback`, `outside`) -- add `--install-now` to the `daily` part.
- `ci/tests/demo-host-check.test.sh` -- the split:
  - lines 53-401 plus `holder_start` (L751) and `put_state` (L821) go to `demo-host-check-lib.sh`;
  - L403-807 and L1275-1436 stay;
  - L808-1274 go to `-install`;
  - L1437-1679 go to `-signal`.
  - The cases are independent (`new_case`); `put_state` and `holder_start` are shared. The mode is 644; the final `[ "$fails" -eq 0 ]` goes in each file.
- `ci/tests/demo-deploy.test.sh` -- the split:
  - L32-383 (fakes, `make_tree`, `new_case`, `deploy`, `host_step`, `not_in`, the SKIP exit) go to `demo-deploy-lib.sh`;
  - sections 1-4 (L384-762) stay;
  - sections 5-6 (L763-1002) go to `-checks`. Section 5's `$tmp/repo` is used only there.
  - The mode is 755. New update cases go in `ci/tests/demo-deploy-update.test.sh`.
  - The refusal pin "AC 11" (L527) changes its expected line to one that names `update`.
- `ci/tests/demo-files.test.sh` -- pins:
  - the `bash -n` list (L301): the new and split files;
  - the python-file checks (L547-549);
  - the gateway pins (L93-122): `{$DEMO_WEATHER_PATH}` stays;
  - the compose pins (L71-90);
  - the exposure open-door count (L675-676), if the allow-list adds `check-exposure.sh` rows;
  - the addendum rows by exact id list and per-row facts (L570 and L681 style), the section heading and the amended section 3 lines.
- `ci/tests/addendum.test.sh` -- READ-ONLY. Read its pins before amending section 3 or 6. A pinned line is never changed: add a new line instead.
- `ci/static-checks.sh` L216-230 (section 8: every `*.sh`/`*.py` under `ci/`, 1000 lines or fewer) and `ci/tests/static-checks.test.sh` L45 ("unchanged copy") -- must pass after the split.
- Addendum `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md`:
  - the new section goes after "The release test (Story 18.7, ...)", which ends with E-231;
  - section 3 lines to amend: the dashboard units through a proxy, the page session after a token or Basic call, DW-251's 503, the busy page on each viewer path, and the Chromium line's "left to Story 18.8";
  - section 6's HTTP Basic and dashboard rows get the new E-ids.
- Platform facts to measure, never assume:
  - `irislib/%SYSTEM/License.cls`: `LUConsumed`, `LUAvailable`, `KeyEnforcedUnits`, `MaxConnections`, `Login`, and the `UserList` columns `UserId, Type, Connects, MaxCon, CSPCon, LU, Active, Grace`.
  - The type `Grace` is a signed-out web session still holding its unit.
  - Past an identity's connection limit, each connection takes its own unit (a likely cause of DW-251, inference).
  - The text "License limit exceeded" and the web 503 and 403 are not in the reference source (`%SYS.cspServer` is not exported).
  - `%CSP.Session.Login` trades the session's unit to `<user>@<client address>`.

## Tasks & Acceptance

**Execution:**
- `ci/tests/demo-host-check*.test.sh`, `ci/tests/demo-deploy*.test.sh` -- DW-269 split as mapped, with no case added or changed. Record the sorted PASS-line comparison (old against new) under `## Verification`. Then add new cases only in the new files. -- AC 10.
- `ci/install-tier/lib.sh`, `ci/tests/tier-checks.test.sh` -- DW-170: the attribution fix and a tier-1 case per matrix row (the `_SYSTEM` reading passes; no account holder fails). -- AC 11.
- `demo/caddy/Caddyfile`, `demo/tests/stub/*`, `demo/tests/stub-iris.yml`, `demo/tests/proxy.test.sh` -- DW-228: the timeouts, and the 65 s cases on three path kinds. -- AC 9.
- `demo/gateway/Caddyfile`, `demo/tests/stub/weather.Caddyfile`, `demo/tests/proxy.test.sh`, `demo/.env.example`, `demo/deploy.conf.example`, `demo/deploy.sh` (names) -- DW-270: the `nws` rule, its cases, the unchanged default, and a `caddy validate` with the key set and empty. -- AC 9.
- `demo/host-check.sh`, `demo/deploy.sh`, `demo/deploy-host.sh`, `demo/deploy.conf.example` -- DW-114 update path and `OCUDOCKET_STEPS`, as specified. Headers describe the new subcommand, flag and steps. -- AC 7.
- `ci/tests/demo-deploy-update.test.sh` (new) and `ci/tests/demo-host-check-install.test.sh` -- tier-1 cases with the existing fakes:
  - the update's step order;
  - same digest refused; the `up` message names `update`;
  - the lock wait and the time-out refusal;
  - the fall-back restores the image tag, the folder and cron, and leaves the label;
  - `--install-now` ignores the hour and the day file; a bare run is unchanged;
  - `recover_install` with an update journal;
  - no secret in any output.
  - -- AC 7.
- `demo/tests/deploy.test.sh` -- parts `update` (a real first deploy, then `update` with a changed class: new volume, new image content, label, exposure, cron line) and `update-fallback` (a class that fails to compile: exit 1, the earlier volume and image serve, the folder is as before, the label is unchanged). Each part fits in one 10-minute call. -- AC 7 on real Compose (Integration AC).
- `demo/session.sh` (new, if chosen), `demo/accounts-check.sh` -- shared `dc`/`session` helpers. `ci/tests/demo-release-test.test.sh` stays green. -- Rule 2.
- `demo/units.sh` (new, executable) -- as specified. -- AC 2-6.
- `demo/capacity-test.py` (new, executable) -- as specified. The docstring gives usage, the inputs (the two commands: local and the lead's live form, written as `<host>` and `<dir>` placeholders), the measurements, the checks, the exit codes, and "run against the gated demo only". -- AC 2-6.
- `ci/tests/demo-capacity-test.test.sh` (new) -- tier 1, covering every matrix row from "Ten visitors" to "Gate":
  - a stand-in front door that answers the screen, login, status, kpis, viewer and busy pages, and logs requests (a new harness of `demo-release-test.test.sh`'s shape, with the reason in the commit);
  - a fake sample command that prints canned `units.sh` lines from a sequence file;
  - a fake hold command;
  - `units.sh` against a fake `docker` on `PATH`. Its session texts hold no `Set ^`, `Kill`, `%Save` or `Modify` (case-insensitive, short forms too, as 18.7's pin does), and only `hold` calls `License.Login`;
  - usage exits 2; no secret in any output.
  - -- AC 2-6.
- `demo/tests/browser/dashboard.spec.mjs` (new) -- the render check through the proxy, as specified. It writes the requests it saw (method, path pattern, status) to `OCD_DEMO_OUTCOME` for E-232. -- AC 1.
- `demo/tests/capacity.test.sh` (new) -- sources `overlay.sh`. Each part is its own stack, started with `--env OCUDOCKET_DEMO=1 --env OCUDOCKET_STEPS=1` and the stand-in weather source, and torn down at the end. Each part is one call under 10 minutes. It prints the RESULT lines for the addendum.
  - `render` (stack `demo188r`): the dashboard spec; any allow-list fix; `check-exposure.sh --more demo/release-paths.txt` passes. -- AC 1, Integration AC.
  - `visitors` (stack `demo188v`): `capacity-test.py --insecure $base visitors` with `DEMO_CAPACITY_SAMPLE="bash demo/units.sh"` run in `$dir`; it must exit 0. Then `basic`. -- AC 2, AC 5.
  - `sessions` (stack `demo188s`): `sessions --counts 10,30 --hold-max 300`. -- AC 3, DW-251.
  - `hostcheck` (stack `demo188h`): DW-97's sequence. With 10 dashboard sessions open (`capacity-test.py sessions --counts 10 --hold-max 0` or a helper mode that leaves them open, the implementer's choice):
    - one `bash demo/host-check.sh` run with nothing due;
    - then one `python3 -I demo/outside-check.py --insecure $base`, sampling around each and checking that the viewers still open;
    - then `docker compose stop iris` and one host-check run, sampling every 2 s in the test's own background loop, which it waits on.
    - -- DW-97.
  - `abandon` (stack `demo188a`): the abandoned-session hold, at most 480 s. -- AC 3.
  - `busy` (stack `demo188b`): `busy` with `DEMO_CAPACITY_HOLD="bash demo/units.sh hold --fill 90"`. -- AC 4, Integration AC.
- `ci/tests/demo-files.test.sh` -- pins:
  - `bash -n`, parse and modes of the new files;
  - the Caddyfile's four timeout lines, one per `reverse_proxy iris:52773`;
  - the gateway's `nws` paths and User-Agent, and `{$DEMO_WEATHER_PATH}` kept;
  - `OCUDOCKET_STEPS` and `DEMO_WEATHER_SERVICE` in the deploy names and examples;
  - none of the new files holds "blocked", "weak", "vulnerab", "exploit" or "attack";
  - the new addendum rows and section 3 lines.
  - -- static pins.
- Addendum -- the new section with these rows, each naming Story 18.8 and its local stacks:
  - E-232: the render through the proxy and the allow-list, with any change;
  - E-233: units per dashboard session from the proxy's address, 10 and 30, `shared`, `MaxConnections`, the first refusal and its status (DW-251);
  - E-234: unit hold after a sign-out and after an abandoned session;
  - E-235: 10 visitors (units, holders, memory peak, the eleventh);
  - E-236: the busy page from the platform's real answer on each viewer path, and the screen when full;
  - E-237: HTTP Basic through the proxy, with the verdict for the Contest Planner;
  - E-238: DW-97's host check, outside job and post-check units, and DW-170's fix;
  - E-239: the update path's local timings (DW-114), the timeouts (DW-228) and the `nws` gateway rule (DW-270).

  Amend the section 3 lines named in the Code Map to "measured on local stacks (E-...); the live run pending the lead's smoke". Add the E-ids to the section 6 rows. -- AC 6.

**Acceptance Criteria:**
- AC 1. Given step 1 on a real demo stack, when a visitor opens the "Dashboards" entry through the proxy in Chromium, then the dashboard renders its six charts with the tiles' values, and the allow-list passes every resource it requests and nothing wider.
- AC 2. Given 10 visitors at once, 4 of them on the dashboard, when they use the screen and the dashboards, then no call is refused, the units stay within the enforced units, the instance container stays below 4096 MiB, and an eleventh visitor still gets Sam's screen. Each figure is printed and recorded.
- AC 3. Given 10 and then 30 dashboard sessions through the proxy, when the units are read, then whether they share a unit, up to how many, the first refusal, and how long a unit stays after a sign-out and after an abandoned session are recorded (E-233, E-234). Any contradiction of AD-16's sentence is in `deferred:` and `## Auto Run Result`.
- AC 4. Given every license unit held, when a new visitor opens the dashboard, then the user portal and the viewer answer the busy page, and a new visitor still gets Sam's screen.
- AC 5. Given an HTTP Basic call on the API through the proxy, when its units are sampled, then the units and seconds are recorded with `verdict=moment|held` for the Contest Planner.
- AC 6. Given the results, when the story is done, then every result is in the addendum (E-232 to E-239), and the live steps and pass criteria are under `## Verification` `(lead, live)`.
- AC 7. Given a running demo and a changed package, when `deploy.sh update` runs, then the new code serves from a new volume with its label, or the demo stays on its earlier image, volume and files with exit 1.

### Review Findings

Code review 2026-12-06 (full tier, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 70 raw findings: 27 entries after grouping (14 medium, 13 low, no high) and 19 rejected, two of them decided in review. Patched in this pass (each with tier-1 evidence; fix-risk low or med, in-story):

- [x] [Review][Patch] MED: the eleventh visitor ran only after the ten had signed out, so `PASS eleventh` did not show AC 2's "still gets Sam's screen" [demo/capacity-test.py `eleventh_visit`, `measure_visitors`] — it now runs halfway through, while the ten are signed in; tier-1 pins that its login comes before any visitor's logout.
- [x] [Review][Patch] MED: a failed update left configure's `.env` changes, and an abort after the install had switched would have put the earlier image and files back under the new volume [demo/deploy-host.sh `update_restore`, `step_update_begin`] — both `.env` files are copied with the synced files and put back; when the root `.env` names another volume than at `update-begin` (or `update.switched` exists) nothing is put back and the abort exits 3.
- [x] [Review][Patch] MED: `fail_update` always said the earlier package runs, whatever the abort did [demo/deploy.sh `fail_update`] — three lines now: restored (abort 0), the new package already serves with the label command (3), the abort did not finish with the command to run (other).
- [x] [Review][Patch] MED: a dropped ssh session could end an update step at its next line of output, and the hold's time counted from before the lock and could run out during an install [demo/deploy-host.sh update steps, `step_update_hold`] — every update step ignores SIGPIPE (as `step_install` does); the hold counts from the lock and never runs out while `daily-install.run` exists. The rest of this root cause is DW-333.
- [x] [Review][Patch] MED: a `<project>-before-update` tag left by an earlier update could be tagged back over a newer image [demo/deploy-host.sh `update_restore`] — only an update that tagged (`update.tagged`) tags back, and the tag is dropped on every end.
- [x] [Review][Patch] MED: `lu_control_seen` compared whole `id units` lines, passed a control row with 0 units, and took an empty baseline as "everything new" [ci/install-tier/lib.sh] — ids are compared, the account's new row must hold a unit, an empty baseline fails; three tier-checks cases.
- [x] [Review][Patch] MED: passwords on command lines in the new stack test (the spec's Never rule) [demo/tests/capacity.test.sh `ready`, `render`, `hostcheck`; demo/tests/overlay.sh `open_gate`] — the login body and the gate header go through standard input or a file descriptor, the outside check gets the password from the environment, the filter reads it with `grep -F -f`.
- [x] [Review][Patch] MED: `basic` took any status answer as a measured call, and read a unit the shared account held before the calls as the calls' own (and `capacity.test.sh visitors` runs it after `visitors`) [demo/capacity-test.py `measure_basic`, `wait_clear`] — a non-200 call is `FAIL basic`; it waits for such a unit to go, through the clear-wait `busy` already had (now shared).
- [x] [Review][Patch] MED: `visitors` could pass the units and memory checks on the readings before and after alone [demo/capacity-test.py] — at least one reading taken while the visitors ran is required.
- [x] [Review][Patch] MED: the hold's session text was never checked for writes, and the sample check's `License.Login` part could not fail (the fake routed such text away) [ci/tests/demo-capacity-test.test.sh] — every text is recorded; the hold text is checked.
- [x] [Review][Patch] MED: the deploy config's new names had no executed test, and any plain word was taken as `DEMO_WEATHER_SERVICE` [demo/deploy.sh; ci/tests/demo-deploy-update.test.sh] — the deploy takes only `nws` or empty; cases for each name reaching its own file and for the three refusals.
- [x] [Review][Patch] MED: no test of a label that fails after the install, of the hold's time limit, of a reading that fails part way through `sessions`, of the page step of the eleventh visitor and of `screen-when-full`; `live_check` wrote the lock before its holder was ready [ci/tests/demo-deploy-update.test.sh, ci/tests/demo-capacity-test.test.sh] — cases added; `live_check` waits for its command line.
- [x] [Review][Patch] LOW: `RESULT sessions` gave no `MaxConnections` and `RESULT step` no holders (E-233's live row needs both) [demo/capacity-test.py].
- [x] [Review][Patch] LOW: a baseline that did not settle was used without notice [demo/capacity-test.py] — every measurement prints `RESULT baseline units=<n> settled=yes|no`.
- [x] [Review][Patch] LOW: an abandoned session whose viewer did not open was timed as if it held a unit [demo/capacity-test.py] — `FAIL sessions`.
- [x] [Review][Patch] LOW: `busy` skipped its clear-wait when `sign-in.json` was not the demo form [demo/capacity-test.py] — `FAIL busy`.
- [x] [Review][Patch] LOW: `units.sh hold --fill` counted the reading session's holder `00` even with 0 units [demo/units.sh].
- [x] [Review][Patch] LOW: a restore that failed deleted the only copy of the earlier files; a crontab that could not be read ended `update_restore` before its cleanup [demo/deploy-host.sh] — the copy is kept; `step_cron` runs in a subshell.
- [x] [Review][Patch] LOW: `update-tag` could tag a one-off container's image [demo/deploy-host.sh `step_update_tag`] — `com.docker.compose.oneoff=False`.
- [x] [Review][Patch] LOW: the docstring gave no live form of `DEMO_CAPACITY_HOLD` [demo/capacity-test.py].

Deferred (ledger):

- [x] [Review][Defer] MED: `deploy.sh update` never fetches the dataset, so a package whose manifest changed can never be delivered [demo/deploy.sh update] — deferred: DW-332, escalated (fix-risk high: a fetch before the switch changes the earlier package's host copy).
- [x] [Review][Defer] MED: an update whose ssh session dropped is not finished on the host (the hold's expiry only turns cron on; an abort can race a running install) [demo/deploy-host.sh `step_update_hold`] — deferred: DW-333, escalated (fix-risk high).
- [x] [Review][Defer] LOW: a viewer path's 503 during a restart shows the busy page [demo/caddy/Caddyfile `(viewerupstream)`] — deferred: occurrence on DW-318.
- [x] [Review][Defer] LOW: an empty `OCUDOCKET_STEPS` in the config is not sent [demo/deploy-host.sh `step_configure`] — deferred: occurrence on DW-320.
- [x] [Review][Defer] LOW: the older stack tests still put the throwaway gate password on command lines [demo/tests/proxy.test.sh, stack.test.sh, release.test.sh, deploy.test.sh] — deferred: DW-334, wontfix-accepted.
- [x] [Review][Defer] LOW: `units.sh` repeats `lib.sh`'s `lu_sample` session text, and the Code Map's reason does not hold (`ci/` is in the release tree) [demo/units.sh] — deferred: DW-335, wontfix-accepted.
- [x] [Review][Defer] LOW: `dashboard.spec.mjs` records responses only, so a request that fails with no response is in no assertion [demo/tests/browser/dashboard.spec.mjs] — deferred: DW-336, wontfix-accepted.

Decided in review: `dashboard.spec.mjs`'s one exempt request, `GET /csp/sc/none` (the platform answers 404 there too, E-232), stays out of the allow-list: passing it would widen the proxy for no resource (AD-24). The one-line edit of `ci/tests/demo-release-test.test.sh` (it copies `demo/session.sh` too) is an Epic 18 test file outside the spec's named list, forced by the Rule 2 move of `session`; reported as a footprint extension.

Rejected (19, two of them decided in review above):
- false: `retag_image`'s failure only logs (a fall-back on the wrong image fails its health wait and raises the alert); the holder waits forever on a live check's lock (a host check run ends, and cron is off, so no new one starts).
- low, unlikely and the fix adds branches: `busy` does not re-read the license before the screen check (about 70 s of the 90 s hold remain; a lapse makes the screen check pass, the safe side); a fall-back that cannot remount exits 1 like a clean refusal (the host check's alerts report it); an indented crontab line with a trailing comment; `shared` judged by the units' rise; the 180 s wait for `HELD` (fails safe); `RELEASED` printed after a stop signal (the header says the sessions end by themselves); a revenue tile ending with a newline (the web spec reads it the same way); `FAIL visitors` names the path kind; a bad `--counts` fails after the gate; the `hostcheck` part runs the host check until a post-check.
- fix edits the spec: `busy` derives the full license from `HELD` (a reading session needs a unit, E-236); the hold sessions print no ready line (their output arrives only when they end); a label or end failure after the switch does not fall back (the earlier volume is gone); `visitors --count 0` is a usage error rather than a FAIL (neither is a pass).
- Rule 19 asks one mutation per AC, not per assertion: AC 2's "no call refused" and "units within the enforced units".

- [x] [Smoke] The live `bash demo/deploy.sh --config <file> --ref HEAD update` against the demo (deployed by Story 18.7's tooling, label 0.1.0-pre.3995f61604ee) failed at once with EXIT 1 and the host's usage line: `rhost update-begin` runs the HOST's existing `demo/deploy-host.sh`, which predates `update-begin` (and every other `update-*` step), because the tree is synced only after `update-begin` — `demo/deploy.sh` (the update block, `rhost update-begin`) — the fix must make every host step of `update` run the copy being deployed, so the first update onto a host that holds an earlier `deploy-host.sh` works, without changing the running demo before `update-begin` holds the host check's lock (for example: send the new `deploy-host.sh` by standard input, as `rscript` does, or copy only the host scripts to a staging path first); pin it with a test whose host starts with the earlier `demo/deploy-host.sh` (from commit 2d71446) and must reach `update-end`, plus its `mutation:` line. Nothing on the live host changed (label, cron and services as before).

Re-review of the rework (code review, 2026-12-06; diff d80d91b..HEAD): the `[Smoke]` item is met. Every host step of `update` and the abort run the package's `deploy-host.sh`, staged at `$HOME/<dir>.update/<12 characters of its sha256>/`. The deploy folder is unchanged until `update-begin` holds the lock, and a host that starts with the 2d71446 script reaches `update-end`. No high finding. Patched: 11 entries from 18 rows, every one checked below.

- [x] [Review][Patch] MED: `running_case` writes the changed class (`two`, the same size as `one`) in the same second as the first deploy's copy, and openrsync's size-and-time check skips such a file (5 of 5 in a direct trial). The four `src/a.cls = two` checks, the rework's new "earlier host script: the new volume's install ran ..." among them, passed or failed by timing. An unmutated run failed two of them, and the recorded mutation 7's extra red case was this. [ci/tests/demo-deploy-update.test.sh `running_case`] — the first deploy's `src/a.cls` gets the mtime 2020-01-01; mutation 7's line is corrected.
- [x] [Review][Patch] MED: the recovery line's check matched `$HOME/<anything>/deploy-host.sh`, the folder's own copy included [ci/tests/demo-deploy-update.test.sh `abortfail`] — the check now matches the exact staged path (`OcuDocket.update/<sha256 of the tree's script, 12>`), with a new mutation line.
- [x] [Review][Patch] MED: the mode-600 check of the staged copy depended on the runner's umask [ci/tests/demo-deploy-update.test.sh section 7] — the case runs the update under umask 022; the umask mutation is red under a runner umask of 022 and of 077.
- [x] [Review][Patch] MED: the new "no holder process is left" check read every process on the machine [ci/tests/demo-deploy-update.test.sh section 7] — it now counts only holders under this case's home folder.
- [x] [Review][Patch] MED: the earlier-host cases never checked that their first deploy, with the 2d71446 script, succeeded [ci/tests/demo-deploy-update.test.sh `running_case`, section 7] — `up_rc` is kept, and both cases check it.
- [x] [Review][Patch] MED: on the earlier host, nothing pinned that the earlier deploy's cron line was taken out and that the lock was held while `--install-now` ran. The earlier `host-check.sh` does not count a `deploy-host.sh` holder as a host check, so the cron line is its only guard [ci/tests/demo-deploy-update.test.sh section 7] — section 1's check is now the shared helper `install_held`, and section 7 calls it, with a new mutation line.
- [x] [Review][Patch] LOW: `rupdate log sync "... (update)"` passes `(update)` unquoted into the remote shell, so the host refuses it with a syntax error and the sync line never reached `deploy.log` (the same text was in `rlog` before the rework) [demo/deploy.sh update] — the text now reads "copied for the update", pinned by a deploy.log check with a mutation line.
- [x] [Review][Patch] LOW: the refusals (same digest, not running) did not show that nothing was staged [ci/tests/demo-deploy-update.test.sh section 2] — they now check for no `deploy-host.sh.new` call and no `OcuDocket.update` folder, with a mutation line (the stage moved above the refusals).
- [x] [Review][Patch] LOW: in the earlier-host rsync case, the "no usage line" part could not fail, because `fail_update` discards the abort's output [ci/tests/demo-deploy-update.test.sh section 7] — replaced by the host's `deploy.log` line `update aborted at step sync: the host runs the earlier package`.
- [x] [Review][Patch] LOW: `deploy.sh`'s `update` header did not name the stage or the kept folder. The test's header did not list the earlier-host pins, the new section repeated the number 5, and the fixture's source commit was given only in the spec [demo/deploy.sh header; ci/tests/demo-deploy-update.test.sh header, section 7] — all four updated.
- [x] [Review][Patch] LOW: the stage was a step that neither printed its seconds nor recorded which copy the update ran from [demo/deploy.sh update; demo/deploy-host.sh `step_update_begin`] — `step stage <s> s`, now pinned with the other steps, and `update-begin`'s log line names the staged copy (`steps from <path>`).

Rejected (9 entries, 14 rows):
- false: `rstage`'s `|| return 1` takes `cut`'s status (there is no `pipefail`), but a failing `$sha` is unreachable there: `package_digest` has already run it on the same tree and dies when it fails. `DEMO_DEPLOY_ROOT="$HOME/$dir"` is not normalized, but `cron_where` strips `"$HOME"/` either way, and `rscript` has passed the same root since the first pass. The read-only preflight runs the checkout's `deploy-host.sh` (`rscript`): the output and its parser are one pair, and it never runs the host's earlier copy, so it cannot cause the smoke failure. The fixture sits outside `demo/` and `ci/tests/demo-*`: `ci/**` belongs to no running epic, and the lead logged it as a footprint extension (Rule 11 (b)).
- low, unlikely and the fix adds logic: the fixed name `deploy-host.sh.new` (two updates of the same package must stage within the same few tens of milliseconds; a name per run needs cleanup of leftovers). An update to a package that predates the update steps (the staged copy prints its usage line at `update-begin`, the first host step, and nothing changes). The earlier `host-check.sh` taking the holder's lock over: this happens only on the first update from an earlier host, when a cron run started before `cron_off` reaches `take_lock` (after `docker compose version`) in the fraction of a second after the holder. That run does its minute and frees the lock (`DEMO_INSTALL_HOUR` is empty on the demo). `--install-now` then takes the lock, or skips and the update aborts to the earlier package.
- fix edits the spec: the Auto Run Result's count of rejected rows (10 against 9 in the triage log), and the Auto Run Result covering only the rework pass (Rule 14 asks for that) and its `followup_review_recommended`.

- [x] [Smoke] The live `python3 -I demo/capacity-test.py https://demo.ocudocket.com visitors` (defaults) failed: `FAIL visitors status 401`, refused=25, because the demo's token lives 60 s (a live probe: exp - iat = 60 s; status 200 at 55 s, 401 at 62 s) and the visitors poll for 60 s after their sign-in plus setup, while the screen's shell refreshes once on a 401 and signs in again (AD-16). With `--seconds 45` the same run passed (refused=0). — `demo/capacity-test.py` (the Visitor's status and kpis calls) — the fix must make a visitor do what the shell does on a 401 from any call but the sign-in: refresh once (the platform's `/ocudocket/api/refresh`, as the shell calls it), else sign in again, and repeat the call once; count those as `refreshed=<n>` on `RESULT visitors`, never as refused; a 401 that survives the refresh and the new sign-in is still refused. Pin it with a tier-1 stand-in whose tokens expire before the run ends, plus its `mutation:` line. A sign-out revokes only its own token (live probe), so nothing else changes.

Re-review of rework 2 (code review, 2026-12-06; diff fde35b4..HEAD): the second `[Smoke]` item is met. A visitor's status and KPIs calls refresh once on a 401 (`POST /ocudocket/api/refresh` with the login's refresh token and no Authorization), sign in again from `sign-in.json` when the refresh answers 401, and repeat the call once. A repeat that answers 2xx counts on `RESULT visitors` as `refreshed=<n>`, and a 401 that survives both is refused. No high finding. 29 rows: 7 entries after grouping (2 medium, 5 low), all patched in this pass; 13 rows rejected.

- [x] [Review][Patch] MED: the visitor's logout was refreshed, and could sign in again only to sign out. The shell sends the logout once and counts a 401 as signed out (the spine's Conventions row "Sign-in and session": "Logout is never refreshed"; DW-43; E-120). The shared `sign_out` also changed the sessions and busy sign-outs, with no test [demo/capacity-test.py `sign_out`, `work`, `measure_sessions`, `measure_busy`] — the visitors' and the eleventh's logout is now sent once, and a 401 counts as signed out (`signed_out`). The sessions and busy sign-outs, whose sign-ins make no calls in between, refresh once on a 401 (never a new sign-in) and send the logout again, so the hold is timed from a real sign-out. The usage text and docstrings say so, and three tier-1 cases pin it.
- [x] [Review][Patch] MED: `refreshed=<n>` was pinned only as "at least 2" or "0", so a count of one per visitor passed [ci/tests/demo-capacity-test.test.sh] — the expiry case now checks that it equals the visitors' refresh calls, and the KPIs case checks `refreshed=2`.
- [x] [Review][Patch] LOW: the usage text said a renewed call is "never" refused [demo/capacity-test.py docstring] — it now says a repeat that answers 2xx counts as refreshed and any other answer is refused.
- [x] [Review][Patch] LOW: in the refused-refresh cases, `door.refreshes == 0` could not fail (the stand-in counts only the refreshes it grants), and the per-visitor loops passed with no refresh call [ci/tests/demo-capacity-test.test.sh] — both cases now require the refresh requests.
- [x] [Review][Patch] LOW: the KPIs case did not show that the repeat carries the new token [ci/tests/demo-capacity-test.test.sh] — it does now.
- [x] [Review][Patch] LOW: no case showed that the refresh after a new sign-in uses the new login's refresh token [ci/tests/demo-capacity-test.test.sh] — the stand-in gains `refresh_refused_first`, with one case.
- [x] [Review][Patch] LOW: the both-refused check "the call is not repeated when no new token came" had no `mutation:` line — written under `## Verification`.

Rejected (13 rows):
- false: a refresh that answers a 2xx other than 200 (the contract's refresh answers 200 with a token pair, and `demo/tests/stack.test.sh` pins 200 on a real stack). The spec's "nine cases in four groups" against ten (the next paragraph of `## Verification` adds the review's KPIs case).
- low, unlikely, and the fix adds logic or output:
  - `refreshed` does not tell a refresh from a new sign-in. The shell signs in again in the same case, so the count is right either way, and `demo/tests/stack.test.sh` already pins this refresh request through the proxy on a real stack.
  - After a refused new sign-in, the visitor tries again at each poll where the shell ends the session. This happens only when the shared login is refused, which is already a FAIL.
  - A new sign-in that retries a 5xx with the outside check's pauses near the run's end, and a renewal's own failure hidden behind the first 401. Both were rejected in the rework's own triage, as was the shell's end of the session after a refused repeat.
  - The busy check's new visitor sends its status once. Its token is seconds old, and a 401 there under a full license is what `screen-when-full` reports.
  - The refresh endpoint was not exercised on a real stack by the rework. This pass ran `capacity.test.sh visitors`, and `stack.test.sh` pins the request.
- fix edits the spec:
  - the contract lines and matrix rows without `refreshed`, and the change log's sentence;
  - the rework triage's tally (15 low and 3 false are tagged, against "14" and "4");
  - `baseline_revision` and the cycle log's fields (the lead's bookkeeping).


## Spec Change Log

- 2026-12-06 (lead, rework iteration 2, trigger smoke): the live `visitors` run met the demo's 60 s token lifetime; the tool must refresh on a 401 as the shell does. One `[Smoke]` item added.
- 2026-12-06 (implement, rework iteration 2): the item is met in `demo/capacity-test.py` and `ci/tests/demo-capacity-test.test.sh`; no intent, boundary or AD changed.

- 2026-12-06 (lead, rework iteration 1, trigger smoke): the live update failed at `update-begin` (the host's earlier `deploy-host.sh` has no such step). One `[Smoke]` item added under Tasks & Acceptance.

- 2026-12-06 (lead): the implement commit 1422ea3 cut the body off mid-line in the Boundaries' Never list (from the I/O matrix to the Auto Run Result heading). The body below is restored from the plan (4067abb); the implement stage's task check marks, triage log and its own `mutation:` lines were lost with it. The implement stage's summary is the Auto Run Result, and QA's `mutation:` lines are under Verification, QA.


## Review Triage Log

### 2026-12-06 — Review pass (rework iteration 2, the visitors' token refresh; diff of the two files against HEAD fde35b4)
- verdicts: 25 findings — high 0, medium 7, low 14, false 4, maybe-false 0
- findings:
  - `[medium]` `[patch]` (blind) the stand-in never retires a refresh token, so a visitor that keeps its first one passes — the stand-in's refresh token is single-use and a mutation (rotated token not kept) is red.
  - `[low]` `[reject]` (blind) `renew()` branches no case reaches (a login with no refresh token, a refresh that answers 5xx, a retry pause) — unlikely on the demo and a guard would add branches; a refresh that is not 401 ends the renewal as in the shell.
  - `[low]` `[reject]` (blind) a new sign-in leaves the first session open — the shell does the same, and the demo gives one unit for each account and address (E-233), so units do not grow.
  - `[low]` `[reject]` (blind) the "not repeated" assertion of the last group rests on a 1.5 s gap — the "second repeat" mutation is pinned by the exact count in the survives group; the gap has 0.5 s margin.
  - `[low]` `[patch]` (blind) the header says "any call but the sign-in" — reworded to "a call that carries the token"; the eleventh visitor's own count is not in the total (reject for that part: its single status call uses a fresh token).
  - `[low]` `[reject]` (blind) the spec's line 98 does not list `refreshed` — the fix edits this build's spec, outside this item.
  - `[medium]` `[patch]` (edge) a repeat that answers 5xx or nothing was counted refreshed and refused — counted only when it answers 2xx.
  - `[low]` `[reject]` (edge) a refresh refused with 400 or 403 does not sign in again — false as a divergence: the shell signs in again only on a 401 too; reject.
  - `[low]` `[reject]` (edge) the first session stays open after a new sign-in — same root cause as the blind row.
  - `[low]` `[reject]` (edge) a sign-in again retries with the outside check's pause on a 5xx — same root cause as the `renew()` branches row.
  - `[medium]` `[patch]` (edge) the stand-in keeps refresh tokens valid — same root cause as the first row, patched with it.
  - `[false]` `[reject]` (edge) the stand-in's login raises when no gate cookie is sent — the gate check above the login answers the gate page first, so the cookie is always there.
  - `[false]` `[reject]` (edge) the stand-in's refresh handler raises on a JSON body that is not an object — only the tool posts that body.
  - `[medium]` `[patch]` (edge, claim) "never as refused" does not hold for a repeat that answers 5xx — same root cause as the repeat-count row.
  - `[false]` `[reject]` (edge, claim) the shell signs in again for any refused-class refresh — the shell's test is `status === 401`, as the visitor's.
  - `[medium]` `[patch]` (gap) the KPIs call's refresh is not pinned — a `kpis_first_401` flag and a case were added, with a mutation line.
  - `[medium]` `[patch]` (gap) a repeat that is still 401 is not asserted out of `refreshed` — the survives case asserts `refreshed=0`; mutation line written.
  - `[medium]` `[patch]` (gap) refresh-token rotation unpinned (the reviewer's route was defer) — patched with the first row.
  - `[low]` `[patch]` (gap) four ACs have no `mutation:` line (always signing in again, the eleventh's call, the logout, the RESULT field order) — three applied and written; the field order is not an acceptance criterion and stays unasserted.
  - `[low]` `[reject]` (gap) a refresh that answers 5xx, nothing or a 200 with no token is untested — same root cause as the `renew()` branches row.
  - `[low]` `[reject]` (intent) the stand-in's refresh model is the author's, and the live 60 s run is not exercised — the item asks for a tier-1 stand-in; the live run is the lead's smoke.
  - `[low]` `[reject]` (intent) the logout refreshes where the shell sends it once and ignores a 401 — the item says "any call but the sign-in"; a refreshed logout ends the token the visitor holds.
  - `[low]` `[reject]` (intent) a new sign-in's effect on units is not modeled — same root cause as the first-session row.
  - `[low]` `[reject]` (intent) the shell's shared refresh and its end of the session after a refused repeat are not copied — a visitor's calls run one at a time, and a refused repeat is a counted refusal.
  - `[low]` `[reject]` (intent) the eleventh visitor's refreshes are not in the RESULT total — its one status call follows a fresh sign-in; a 401 there fails `eleventh`.

### 2026-12-06 — Review pass (rework iteration 1, the smoke item)
- verdicts: 24 findings — high 0, medium 14, low 8, false 2, maybe-false 0
- findings:
  - `[medium]` `[patch]` (blind) fail_update's recovery line names `bash demo/deploy-host.sh update-abort` in the folder, which is the earlier script before the sync — the line now names the staged copy with `DEMO_DEPLOY_ROOT`; the test's message pattern follows.
  - `[medium]` `[patch]` (blind) a refused second update replaces the one staged file the first update's later steps run — the staged copy sits in a folder named by the first 12 characters of the script's sha256, so two updates never share a file and two of the same script share identical content; the staging line and the mutation lines say so.
  - `[medium]` `[patch]` (blind) the stage failure and the abort on a host with the earlier script have no test — two cases added in section 5 (a stage that fails: exit 1, one line, no update-begin, no rsync, folder, crontab and label as before; an rsync that fails on the earlier host: the abort runs from the staged copy); each has a mutation line.
  - `[false]` `[reject]` (blind) the `[Smoke]` item is ticked although the real-Compose parts were not re-run — `deploy.test.sh update` (13 PASS) and `update-fallback` (14 PASS) ran in this pass on the final tree; the live run is the lead's smoke, not this item's check.
  - `[low]` `[reject]` (blind) the staged folder is kept after an update, is not documented as an operator step, and the test hard-codes `OcuDocket.update` — it is kept on purpose (the abort line names it), the header documents it, and the test's deploy folder is fixed; the git-history part is the fixture patch below.
  - `[medium]` `[patch]` (edge) `rstage` sent the checkout's `deploy-host.sh`, not the package's, when `--ref` or `--from` names another tree — it sends `$tree/demo/deploy-host.sh`; the test's tree carries a changed copy and compares the staged file with it and not with the checkout's (mutation line).
  - `[medium]` `[patch]` (edge) same root cause as the blind finding on a shared staged file — patched with it.
  - `[medium]` `[patch]` (edge) same root cause as the blind finding on the recovery line — patched with it.
  - `[low]` `[patch]` (edge) `self` could become `/deploy-host.sh` when the `cd` fails — `self` is set only when the directory resolves and is not empty.
  - `[medium]` `[patch]` (edge) section 5 reads commit 2d71446 from git, so a shallow checkout (the hosted `static` job) fails it — the earlier script is vendored as `ci/tests/fixtures/demo-deploy-host-earlier.sh.txt` and the test checks it has no `update-begin`.
  - `[medium]` `[patch]` (edge) no failing-step case on a host with the earlier script — same root cause as the blind finding on missing tests; patched with it.
  - `[false]` `[reject]` (edge) a truncated staged copy is run without an integrity check — a transfer that ends early makes the local ssh exit non-zero, so `rstage` fails and the update stops before `update-begin`; the stage's `mv` replaces the file only after `cat` ends.
  - `[medium]` `[patch]` (edge, claim) the checkout's script is staged, not the tree's — same root cause as the first edge finding.
  - `[medium]` `[patch]` (edge, claim) the mutation lines cover only the success path — same root cause as the missing tests; seven mutation lines now (three more cases).
  - `[medium]` `[patch]` (gap) the 2d71446 fixture is read from git history — same root cause as the shallow-checkout finding.
  - `[medium]` `[patch]` (gap) the stage failure and the abort before the sync are unpinned — same root cause as the missing tests.
  - `[medium]` `[patch]` (gap) clauses with no mutation line (the order, mode 600, one file) — mutation lines for the stage order and one-file write, the umask and the abort.
  - `[low]` `[reject]` (gap) the "no holder process" check reads every process of the machine — copied from the existing update cases; a leftover holder of another run would fail them equally, which is the check's purpose; no fix is a direct correction.
  - `[medium]` `[patch]` (gap) the last `fail_update` branch names the folder's script — same root cause as the first blind finding.
  - `[low]` `[reject]` (gap) the `log sync` call is read by no test — it was unpinned before this pass and only logs.
  - `[low]` `[reject]` (intent) the proof runs on fakes, not the live ssh — the fake ssh runs the remote command text in a real shell, and `deploy.test.sh update` and `update-fallback` run the real Compose path with it; the live run is the lead's smoke.
  - `[low]` `[reject]` (intent) steps after the sync still run from the folder — by then the folder holds the package's script; the spec item names the steps up to `update-end`.
  - `[low]` `[reject]` (intent) the stage leaves a durable folder outside the deploy folder — the item names a staging path as an allowed route; the running demo is untouched before `update-begin`.
  - `[low]` `[reject]` (intent) the fixture's fidelity to the old usage line is unchecked — the case that matters is that the earlier script has no `update-begin`, which is asserted; the usage text is not part of the contract.

## Design Notes

**Governing ADs:**
- AD-24: the proxy, the allow-list, the busy page on a viewer path's 403, the host check, the new-volume install, and `demo/` only, setting nothing in the instance.
- AD-16: token sign-in takes no unit; "a dashboard session takes one license unit for each account and address", which this story measures.
- AD-12 and AD-17: new code reaches a captured instance only by a fresh install on a new volume. The update reuses the daily install.
- AD-8: dashboards under the product's application.
- AD-22 and AD-23: the tiers, stacks only through `ci/stack.sh`, and steps switched on by an instance's configuration.

No AC contradicts an AD's Rule as planned. Two AD sentences are measured here and may need amendment: AD-16's unit sentence (DW-251) and AD-24's "answers 403". The stage records and flags; the lead amends.

**Decided in-stage:**
- **One workstation tool, one host reader.** The tool never runs ssh; the lead supplies the sample and hold commands. This matches `release-test.py`'s override pattern, keeps every live action the lead's, and lets the local stack test run the same code. Samples are taken at fixed points, plus every 5 s during `visitors`, for the memory peak.
- **Python visitors, one browser spec.** Units and memory come from Python visitors with real token sign-ins and viewer GETs. These create the same page sessions with the same cookies. The render and figures come from the Chromium spec, because Zen pages need a browser.
- **The busy check fills the license with `License.Login` holds**, not dashboard sessions. If sessions from one address share a unit, dashboards alone cannot fill the license. The first `demo@<proxy>` page session then needs a new unit, which is the case AD-24 describes. `sessions` separately records whether dashboards alone fill it, and at what count.
- **Pass and fail limits:** no refused call, the enforced units, below 4096 MiB, the eleventh visitor, the busy page and the screen when full. Sharing, hold times and Basic are recordings, because the epic asks only that they be recorded. A result outside the limits is raised to the owner by the lead before the release.
- **`update` is a new subcommand,** and `up` keeps refusing. This keeps the 18.2 ruling's guard (U-46) and makes a code change an explicit act. The fall-back restores image, volume and files, so the host never runs mixed code.
- **The timeout value is 90 s.** It is explicit, testable statically, and above the gateway's 60 s. Caddy's own defaults are not relied on.
- **The `nws` rule is fixed paths**, not a configurable pattern, because the feed's grid is fixed. The gateway sets the generic User-Agent so that no other client string leaves the host.
- **Step 1 on the demo through `OCUDOCKET_STEPS=1`** in the root `.env` (AD-23). `release/steps` stays Epic 30's.

**Veto-window items (the spec proceeds on the working default):**
1. **Units taken on the live instance.** `units.sh hold` takes every free license unit with `$SYSTEM.License.Login` for up to 2 minutes on the gated demo, and `sessions` opens 30 dashboard sessions there. It writes nothing, and the units return when its processes end. Alternative rejected: holding units with page sessions of new accounts, which would create accounts on the instance.
2. **The busy rule.** If the platform answers a page path with 503 (DW-251's "License limit exceeded") rather than 403 when no unit is free, the working default is that the stage records it and also maps a viewer path's upstream 503 to the busy page. A viewer path's dial failure stays bare (E-209). This makes AD-24's sentence "the application answers 403" incomplete: the stage flags the amendment in `deferred:` for the lead.
3. **Step 1 on the gated demo** before the release (`OCUDOCKET_STEPS=1`): the demo shows step 1's features behind the gate.
4. **Public text:** the new scripts' output words, and holders printed with the instance's internal addresses in the addendum (as E-120 does).

**Ledger inbox:**
- DW-97: matrix row "Host check and outside job", the `hostcheck` part, E-238.
- DW-114: the update path, its tests, and AC 7.
- DW-170: the `lu_control` fix and matrix row "Sampler control".
- DW-251: `sessions`, E-233, AC 3.
- DW-269: the split and matrix row "Split".
- DW-270: the gateway `nws` rule and its matrix rows.
- DW-228: the timeouts and matrix row "Slow answer". This entry is in Epic 9's ledger, not this worktree's; the lead records its disposition there.

**Rule 2:**
- `capacity-test.py` loads `outside-check.py` by path, as `release-test.py` does.
- `units.sh` reuses `accounts-check.sh`'s helpers through `demo/session.sh`. Its session text copies `lib.sh`'s `lu_sample` idea, with the reason in the Code Map.
- `--install-now` reuses `daily_install`, and `update` reuses `up`'s sync, configure, validate and build steps.
- `dashboard.spec.mjs` follows `gate.spec.mjs` and copies `dashboards.spec.ts`'s chart read, with the reason in the Code Map.
- The tier-1 door is a new harness of 18.7's shape, with the reason in the commit.
- `capacity.test.sh` sources `overlay.sh`.

**Integration ACs, Consumed-by / Consumes:**
- Consumes: `outside-check.py` (18.6), `overlay.sh`, the Caddyfile and `check-exposure.sh` (18.1, 18.3, 18.7), the daily install (18.5), the deploy (18.2), Epic 8's dashboard, and the installer's demo setting.
- Integration AC: `capacity-test.py` with `units.sh` (consumers of the proxy and the instance) runs against a real demo stack through the real proxy, with the results above (`capacity.test.sh`). `deploy.sh update` runs against real Compose (`deploy.test.sh update`).
- Consumed-by:
  - Story 18.9 deploys Epic 12's code through `update` and switches the weather to `nws` after Epic 7.
  - Story 18.10 deploys through `update` and measures memory with `units.sh`'s `MEMORY` line.
  - Epic 30 deploys the release label through `update`.

## Verification

**Commands:**
- `(loop) bash ci/tests/demo-capacity-test.test.sh` -- expected: all PASS, exit 0
- `(loop) bash ci/tests/demo-deploy.test.sh` -- expected: all PASS
- `(loop) bash ci/tests/demo-deploy-checks.test.sh` -- expected: all PASS
- `(loop) bash ci/tests/demo-deploy-update.test.sh` -- expected: all PASS
- `(loop) bash ci/tests/demo-host-check.test.sh` -- expected: all PASS
- `(loop) bash ci/tests/demo-host-check-install.test.sh` -- expected: all PASS
- `(loop) bash ci/tests/demo-host-check-signal.test.sh` -- expected: all PASS
- `(loop) bash ci/tests/tier-checks.test.sh` -- expected: all PASS
- `(loop) bash ci/tests/demo-files.test.sh` -- expected: all PASS
- `(loop) bash ci/static-checks.sh` -- expected: exit 0, section 8 PASS
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/proxy.test.sh` (timeout 600000) -- expected: all PASS, no `ocd-epic18-proxy-*` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/capacity.test.sh render` (timeout 600000) -- expected: all PASS, no `demo188r` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/capacity.test.sh visitors` (timeout 600000) -- expected: all PASS, RESULT lines, no `demo188v` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/capacity.test.sh sessions` (timeout 600000) -- expected: all PASS, RESULT lines, no `demo188s` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/capacity.test.sh abandon` (timeout 600000) -- expected: all PASS, no `demo188a` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/capacity.test.sh hostcheck` (timeout 600000) -- expected: all PASS, RESULT lines, no `demo188h` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/capacity.test.sh busy` (timeout 600000) -- expected: all PASS, no `demo188b` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/deploy.test.sh update` (timeout 600000) -- expected: all PASS, no `ocd-epic18-deploy-*`/`-old-*` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/deploy.test.sh update-fallback` (timeout 600000) -- expected: all PASS, nothing left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/host-check.test.sh daily` (timeout 600000) -- expected: all PASS
- `(once) TMPDIR="$SCRATCH" bash demo/tests/host-check.test.sh fallback` (timeout 600000) -- expected: all PASS
- `(once) TMPDIR="$SCRATCH" bash demo/tests/deploy.test.sh up` (timeout 600000) -- expected: all PASS
- `(once) TMPDIR="$SCRATCH" bash demo/tests/deploy.test.sh rollback` (timeout 600000) -- expected: all PASS
- `(once) TMPDIR="$SCRATCH" bash demo/tests/stack.test.sh` (timeout 600000) -- expected: all PASS
- `(once) TMPDIR="$SCRATCH" bash demo/tests/release.test.sh demo` (timeout 600000) -- expected: all PASS (the exposure sweep after any allow-list change)
- `(once) TMPDIR="$SCRATCH" bash ci/install-tier.sh --dashboards` (timeout 600000) -- expected: exit 0, the license-control row PASS
- `(once) bash ci/tests/static-checks.test.sh` -- expected: all PASS ("unchanged copy: every check passes")
- `(once) bash ci/tests/addendum.test.sh` -- expected: all PASS
- `(once) for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null || echo "FAIL $t"; done` (timeout 600000) -- expected: no FAIL line
- `(once) for t in ci/tests/[n-z]*.test.sh; do bash "$t" >/dev/null || echo "FAIL $t"; done` (timeout 600000) -- expected: no FAIL line

`$SCRATCH` is the session scratchpad. Run one stack test per call, and never two stacks' tests in one message. Nothing contacts the live demo. No slot is used.

**Lead, live** (the stages never contact the server; U-37: ssh as the deploy user only, the gate ON, Coming soon at `/`, no sudo, no spending, no DNS change, no other server):
1. `(lead, live)` Add `OCUDOCKET_STEPS=1` to the deploy config, then run `bash demo/deploy.sh --config <file> update`.
   - Pass: exit 0, `installed` in the host-check log, a new label, exposure 0 failed.
   - Record: the seconds per step, and `/durable` size and free space after it.
2. `(lead, live)` From a workstation: `OCD_DEMO_SPEC=dashboard.spec.mjs OCD_DEMO_PROXY_URL=https://demo.ocudocket.com DEMO_GATE_PASSWORD=<from the host> playwright test` (as `stack.test.sh` runs it).
   - Pass: 1 passed.
   - Record: the request counts.
3. `(lead, live)` `DEMO_GATE_PASSWORD=... DEMO_CAPACITY_SAMPLE="ssh <host> 'cd ~/<dir> && bash demo/units.sh'" python3 -I demo/capacity-test.py https://demo.ocudocket.com visitors`, then `sessions`, then `basic`.
   - Pass: `visitors` exits 0, with PASS visitors, memory and eleventh.
   - Record: every RESULT line.
4. `(lead, live)` The same with `DEMO_CAPACITY_HOLD="ssh <host> 'cd ~/<dir> && bash demo/units.sh hold --fill 90'"` and `busy`.
   - Pass: PASS busy and PASS screen-when-full.
5. `(lead, live)` `python3 -I demo/outside-check.py https://demo.ocudocket.com` and `demo/release-test.py` (18.7's command, only if the allow-list changed).
   - Pass: as E-227 and E-231.
6. `(lead, live)` Record the live figures as new rows after E-239, and amend the section 3 lines.
   - Raise to the owner, through the Contest Planner, before the release: any FAIL, units refused, memory at or above 4 GB, `verdict=held` (task check 2's command), and any AD contradiction.
   - Mirror the config line, the update procedure and the gateway key into the Contest Planner's `demo-host/deploy` (host_changes). Do not switch `DEMO_WEATHER_SERVICE`.

**Shared surfaces:**
- `demo/caddy/Caddyfile`: `proxy.test.sh`, the `demo-files` pins, and `check-exposure.sh`'s open-door count if rows are added;
- `demo/gateway/Caddyfile`: section 16 of `proxy.test.sh`, the gateway pins;
- `deploy.sh`'s names and `up` refusal message: the `demo-deploy` tier-1 config and AC 11 cases;
- `host-check.sh`'s arguments and header: the `demo-host-check` tier-1 tests;
- `lu_control`'s lines: install-tier `default`, `demo`, `screen` and `dashboards`, and `tier-checks.test.sh`;
- the `ci/tests/*.test.sh` glob (new files);
- the `bash -n` list;
- `demo/tests/browser/` (`stack.test.sh` copies every spec);
- `.env.example` and `deploy.conf.example`;
- the addendum's rows and sections 3 and 6.

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Throwaway environments:**
- the stacks `demo188r`, `demo188v`, `demo188s`, `demo188a`, `demo188h` and `demo188b`, plus `demo181`, `demo187`, `demo184*` and `demo185*` reused by the once-commands;
- `ci/install-tier.sh`'s own stack;
- the projects `ocd-epic18-proxy-*`, `ocd-epic18-deploy-*` and `ocd-epic18-old-*`.

Each is started and removed by its own test. License holds, stopped containers and failing installs happen only on these.

**Planned mutations (Rule 19; the implement stage observes and records each):**
- AC 1: one viewer allow-list matcher narrowed (for example `@viewerscript` without `css`) -> `capacity.test.sh render` red.
- AC 2: the memory limit compared the wrong way -> tier-1 "Over memory" red. The eleventh visitor's status check skipped -> tier-1 "Eleventh refused" red.
- AC 3: `first_refused` always `none` -> the tier-1 sessions case with a door that refuses the 3rd session red.
- AC 4: `@busy status 403` removed from `(viewerupstream)` -> `capacity.test.sh busy` red.
- AC 5: `verdict` fixed to `moment` -> the tier-1 held case red.
- AC 6: one new row's id removed -> the `demo-files` addendum pin red.
- AC 7: the image re-tag dropped from the fall-back -> tier-1 fall-back case red, and `deploy.test.sh update-fallback` red. `--install-now` made to honor the hour -> tier-1 red.
- DW-228: `response_header_timeout 30s` -> the `proxy.test.sh` slow-answer cases red.
- DW-270: the stations pattern widened to `/stations/.*` -> the `proxy.test.sh` nws refusal cases red.
- DW-170: `lu_control_seen` back to `v == before+1` -> the tier-1 `_SYSTEM` case red.
- DW-269: one case dropped in a split file -> the PASS-line comparison differs.

### QA (Story 18.8 QA stage, 2026-12-06)


(QA stage, 2026-12-05. This section was missing from the spec as committed at 05594ea: the body between "Boundaries & Constraints" and "Auto Run Result" is absent from that file, and the earlier text is in git at 4067abb. The lines below are the QA stage's only.)

**Tests added (QA):**
- `ci/tests/demo-capacity-test.test.sh` (QA): five cases added to its harness, 65 to 70 PASS, all green on the final tree. A busy page without `no-store` fails `busy` and the screen check still runs; a hold that takes fewer units than the instance enforces fails `busy` with the units; a new visitor whose status is refused while every unit is held fails `screen-when-full`; a dashboard visitor whose viewer shows the sign-in form fails `visitors`; `visitors --count 0` is usage (exit 2), never a vacuous pass. The stand-in door gained the flags `busy_no_store`, `full_status` and `viewer_form`, and the hold stand-in takes the units it reports.

**Mutations (Rule 19). Each was applied, observed red, and reverted with `git checkout -- <file>` or a copy; `git status --short` showed only the QA test file afterwards. Mutations on one tool file that hit different cases were applied in one run, and each red line below is the case that names it.**
- mutation: AC 2, the memory check `mem_peak >= MEMORY_LIMIT_MIB` made unreachable (`mem_peak > MEMORY_LIMIT_MIB * 10`) -> `demo-capacity-test` "visitors: a memory peak of 4096 MiB fails memory with the peak, exit 1" red.
- mutation: AC 2, the eleventh visitor's status check skipped (`if False:`) -> `demo-capacity-test` "visitors: an eleventh visitor whose status call is refused fails eleventh naming the step and the status" red.
- mutation: AC 3, `first_refused` always `None` -> `demo-capacity-test` "sessions: the first session whose viewer did not open is recorded with its status and the busy page, and the run still passes" red.
- mutation: AC 4, the `Cache-Control: no-store` test dropped from the busy-page check in `measure_busy` -> `demo-capacity-test` "busy: a busy page that is not no-store is FAIL busy naming both pages and the status, and the screen is still checked" red (the case added by QA).
- mutation: AC 4 on a real stack, `@busy status 403 503` in `(viewerupstream)` changed to `@busy status 599` -> `demo/tests/capacity.test.sh busy` red ("FAIL busy home 503; viewer 503", "FAIL capacity-test.py busy: exit 1"), stack demo188b removed.
- mutation: AC 5, `verdict` held at `moment` -> `demo-capacity-test` "basic: a unit that stays after the calls gives verdict=held with the holder, and it is never a FAIL" red.
- mutation: AC 1, the viewer script matcher narrowed (`(js|css)` to `(js)`) in `demo/caddy/Caddyfile` -> `demo/tests/capacity.test.sh render` red ("the dashboard spec failed: the widget "Stock expiring within 3 weeks" shows ... hidden"), stack demo188r removed.
- mutation: AC 6, the addendum row id `E-237` changed to `E-2370` -> `demo-files` "the rows E-232 to E-239 follow E-231, once each and in order" red, with the four "E-237 lacks / does not name Story 18.8" cases.
- mutation: AC 7, the fall-back's image tag-back dropped from `update_restore` in `demo/deploy-host.sh` -> `demo-deploy-update` "fallback: the earlier image is tagged back as <project>-iris by the host's abort path" and "build: the earlier image is tagged back as <project>-iris and no install ran" red. On real Compose the same mutation survives: `host-check.sh`'s own `retag_image` tags the image back first, so only tier 1 pins `update_restore`'s tag.
- mutation: AC 7 on real Compose, `retag_image` in `demo/host-check.sh` made to return at once -> `demo/tests/deploy.test.sh update-fallback` red ("update-fallback: the instance mounts the earlier volume and runs the earlier image, which the project's tag names again").
- mutation: AC 7, `--install-now` made to honor the hour (`install_due || return 1` at the start of `install_now_run`) -> `demo-host-check-install` 15 cases red, first "--install-now with the hour later than serverTime's: the install runs ...".
- mutation: DW-228, every `response_header_timeout 90s` in `demo/caddy/Caddyfile` changed to 30s -> `demo/tests/proxy.test.sh` "slow answer, screen path", "api path" and "viewer path" red (503, 504, 504).
- mutation: DW-270, the gateway's station pattern widened to `stations/.*` in `demo/gateway/Caddyfile` -> `demo/tests/proxy.test.sh` "nws /stations/AB/observations/latest", "/stations/ABCDEF/...", "/stations/AB-C/..." red (applied in the same run as the DW-228 mutation; 679 PASS, 9 FAIL, none other).
- mutation: DW-170, `lu_control_seen` changed to "the units rose by exactly 1" with no holder test -> `tier-checks` "lu_control_seen with _SYSTEM", "with no control holder", "with an old control holder" and "with a prefix name" red.
- mutation: DW-269, one case (`AC 12: --from gives <Version>-pre.local`) deleted from `demo-deploy-checks.test.sh` -> the sorted PASS-line comparison of the old `demo-deploy.test.sh` (at 2d71446, run from a scratch copy) against the union of the new files shows that line missing, in addition to the intended one-line rename of the `up` message.

**PASS-line comparison for DW-269 (final tree against 2d71446).** `demo-deploy`: 155 old lines, 155 in the union of `demo-deploy.test.sh` and `demo-deploy-checks.test.sh`; the one difference is the line that changed by design ("AC 11 ... one line about a code update" now "... one line that names the update subcommand"). `demo-host-check`: 344 old lines, 388 in the union of the three files (44 added by this story); the one old line not found verbatim is the `logs-hang` line, which holds the run's own seconds ("took 2 s").

### Code review (2026-12-06)

The review's patches changed the pinning test of AC 2's eleventh visitor and added pins on AC 5 and AC 7. Each mutation was applied, observed red and reverted from a scratch copy (`cmp` equal afterwards); mutations on one file that hit different cases were applied in one run.
- mutation: AC 2, the eleventh visitor moved back after the ten visitors' join -> `demo-capacity-test` "visitors: the eleventh visitor signs in while the four are still signed in, before any of them signs out" red (logins at 12-15 and 51, logouts from 45).
- mutation: AC 2, the in-run reading check disabled (`during < 0`) -> `demo-capacity-test` "visitors: no reading taken while the visitors ran is FAIL visitors ..." red.
- mutation: AC 5, the Basic status check disabled -> `demo-capacity-test` "basic: a status call that is refused is FAIL basic ..." red.
- mutation: AC 7, the `.env` files not put back in `update_restore` -> `demo-deploy-update` "fallback / validate / build / tag: demo/.env and the root .env are as before ..." red (4 cases).
- mutation: AC 7, the switched-volume guard never set (`rc=0`) -> `demo-deploy-update` "an install that switched to the new volume before it failed ..." and "a new package that serves is not put back ..." red.

Tier 1 on the final tree, each exit 0: `demo-capacity-test` 81 PASS, `demo-deploy-update` 72, `demo-deploy` 105, `demo-deploy-checks` 50, `demo-host-check-install` 188, `tier-checks` 85, `demo-files` 625; `ci/static-checks.sh` exit 0. Real stacks after the patches: `capacity.test.sh visitors` 18 PASS (the eleventh visitor halfway through, `RESULT baseline units=1 settled=yes`, 438 calls, peak 1,550 MiB, `basic` 20 calls `verdict=moment`; the gate header and the login body off the command line), `deploy.test.sh update-fallback` 14 PASS (abort after the host's own restore: exit 1, one line naming install, earlier volume and image, files as before), `deploy.test.sh update` 13 PASS (106 s; install 89 s; new volume, new image and the class's new line served, label written, exposure passed, no hold, lock or copy left). Every stack and project was removed by its own test. Not re-run after the review (unchanged paths or verified by tier 1 and the bash semantics only): `capacity.test.sh render`, `sessions`, `abandon`, `hostcheck` (its outside check now gets the gate password from the environment) and `busy` (its clear-wait now shared with `basic`).

### Rework iteration 1 (smoke: the update on a host with the earlier deploy-host.sh)

The fix: `deploy.sh update` puts the package's own `deploy-host.sh` (the tree's, not the checkout's) on the host as `$HOME/<dir>.update/<12 characters of its sha256>/deploy-host.sh` (outside the deploy folder, mode 600, replaced as one file; the name follows the content, so one update never replaces the copy another runs) before `update-begin`, and runs every update step, `configure`, `validate`, `label`, `log` and `update-abort` from it with `DEMO_DEPLOY_ROOT` set; `update-begin` starts its holder from that copy. A stage that fails ends the update with one line before `update-begin`. The abort's recovery line names the staged copy. Section 5 of `ci/tests/demo-deploy-update.test.sh` deploys first with the earlier script (the vendored fixture `ci/tests/fixtures/demo-deploy-host-earlier.sh.txt`, a copy of `demo/deploy-host.sh` at commit 2d71446 with no update step, so the test needs no git history) and updates with a changed package copy; it must reach `update-end`; two more cases cover a stage that fails and an rsync that fails on the earlier host (the abort runs from the staged copy). Each mutation below was applied to a file, run (`ci/tests/demo-deploy-update.test.sh`), observed red and restored from a scratchpad copy (`cmp` equal afterwards).
- mutation: smoke fix, the update's host steps run the folder's own script again (`rupdate` made `bash demo/deploy-host.sh $*`, as `rhost`) -> five cases red: "earlier host script: the update exits 0, with no usage line from the host", "every update step ran from the staged copy, none from the folder's own copy", "the staged copy is put on the host before update-begin ...", "the new volume's install ran, the digest is the new package's ..." and "earlier host script, a failed rsync: ...".
- mutation: smoke fix, `update-begin` starts its holder from the folder's copy (`nohup bash "$root/demo/deploy-host.sh" update-hold`, not `"$self"`) -> the same five cases red.
- mutation: smoke fix, `fail_update` asks the folder's own script to abort (`rhost update-abort`, not `rupdate`) -> "earlier host script, a failed rsync: exit 1 naming the step sync, the abort ran from the staged copy ..." red.
- mutation: smoke fix, `rstage` sends the checkout's script (`"$here/deploy-host.sh"`, not the tree's) -> "earlier host script: the staged copy is the package's deploy-host.sh (not the checkout's), outside the folder, in one file, mode 600" red.
- mutation: smoke fix, a stage that fails does not end the update (`rstage || echo ...`, not `rstage || die ...`) -> "a staged copy that cannot be put on the host: exit 1, one line, no update-begin, no rsync, the folder, the crontab and the label as before" red.
- mutation: smoke fix, the stage runs without `umask 077` -> the mode 600 case ("the staged copy is the package's deploy-host.sh ... mode 600") red; the case runs the update under umask 022, and it is red under a runner umask of 022 and of 077.
- mutation: smoke fix, the stage writes the final name directly (no `.new` and `mv -f`) -> "earlier host script: the staged copy is put on the host before update-begin ..." and "a staged copy that cannot be put on the host ..." red, and no other case.

Tier 1 on the final tree, each exit 0: `demo-deploy-update` 82 PASS (72 before this pass), `demo-deploy` 105, `demo-deploy-checks` 50, `demo-host-check` 168, `demo-host-check-install` 188, `demo-host-check-signal` 32, `demo-capacity-test` 81, `tier-checks` 85, `demo-files` 625; `ci/static-checks.sh` exit 0, `ci/tests/static-checks.test.sh` and `ci/tests/addendum.test.sh` exit 0. Real Compose on the final tree: `demo/tests/deploy.test.sh update` 13 PASS (first deploy 86 s, update 107 s) and `update-fallback` 14 PASS; every stack was removed by its own test.

### Code review of the rework (2026-12-06)

The review's patches changed the pinning checks of the smoke item and added four. Each mutation below was applied to `demo/deploy.sh` or `demo/deploy-host.sh`, run (`ci/tests/demo-deploy-update.test.sh`), observed red and restored from a scratchpad copy (`cmp` equal afterwards). The two mutation lines above that name changed checks (the abort from the folder's copy, the umask) were run again and hold.
- mutation: the update's sync line written with parentheses again (`... was copied (update)`) -> "earlier host script: the host's deploy.log has the update's sync line" red.
- mutation: `runs_here` no longer matches the deploy's cron line in its `$HOME/<dir>` form (only `cd "$root" &&`) -> "earlier host script: host-check --install-now ran with the earlier deploy's cron line out and the lock naming the process update.hold names" red, with section 1's `install_held` check, its cron-line count and order checks, and the hold's time-limit case.
- mutation: `rstage` moved above the update's refusals -> "the same digest changes nothing ...", "the same digest: the host folder is byte-identical, and no copy of deploy-host.sh is staged beside it" and "a host that is not running (a first state): ..., nothing staged" red (and the stage-fail case, whose line then differs).
- mutation: the recovery line names the folder's copy (`bash \$HOME/$dir/demo/deploy-host.sh update-abort`) -> "an abort that cannot put the files back: ... names the command with the staged copy ..." red.
- The rsync timing: `rsync -a` of a same-size file rewritten in the same second left the old content 5 of 5 times (openrsync, this machine). Before `running_case` set the first copy's mtime, an unmutated run failed "a label that cannot be written after the install ..." and "earlier host script: the new volume's install ran ..."; after it, every run of the file passed.

Tier 1 on the final tree, each exit 0: `demo-deploy-update` 86 PASS, `demo-deploy` 105, `demo-deploy-checks` 50, `demo-host-check-install` 188, `demo-files` 625; `ci/static-checks.sh` exit 0. Real Compose: `demo/tests/deploy.test.sh update` 13 PASS before the review's patches (269 s) and 13 PASS after them (258 s; update 101 s), no container or volume left either time.

### Rework iteration 2 (smoke: the visitors' tokens expire at 60 s)

The fix: a visitor in `demo/capacity-test.py` does what the shell does with a 401 from any call but the sign-in (the status polls, the KPIs, the logout, the eleventh visitor's status call): one refresh with the login's refresh token (`POST /ocudocket/api/refresh`, no Authorization header), else (the refresh answers 401) it reads sign-in.json again and signs in again, then repeats the call once. A call cured that way is counted `refreshed`, not refused; `RESULT visitors` gains `refreshed=<n>` after `refused`; a 401 that the repeat gets again, or when neither a refresh nor a new sign-in gave a token, is refused as before. `--seconds` still defaults to 60. The tier-1 stand-in (`ci/tests/demo-capacity-test.test.sh`) gains `token_life`, a refresh endpoint, `refresh_refused` and `relogin_limit`, and nine cases in four groups.
- mutation: `renew()` returns False at once (no refresh, no new sign-in) -> "tokens that expire during the run: PASS visitors with refused=0 ...", "... every visitor refreshes at least once and nobody signs in again ...", "a refused refresh: the visitor signs in again ... refused=0", "... sign-in.json is read again and a new login follows ..." and the two "FAIL visitors status 401" pairing cases red.
- mutation: the sign-in-again block of `renew()` removed -> "a refused refresh: the visitor signs in again ...", "a refused refresh: sign-in.json is read again and a new login follows ..." and "a refresh refused with the new sign-in refused too: sign-in.json is read and the login asked again ..." red.
- mutation: `poll` accepts a 401 as a good answer -> "a 401 that survives the refresh is refused, never counted as refreshed: FAIL visitors status 401, refreshed=0, exit 1" and "a refresh refused with the new sign-in refused too: FAIL visitors status 401 ..." red.
- mutation: the refresh call also sends the Authorization bearer -> "the refresh is a POST with the grant, the login's refresh token, an Origin and no Authorization, and the repeated call carries the new token ..." red.
- mutation: the repeated call sends the old token -> that same case, "tokens that expire during the run: PASS visitors ..." and "a refused refresh: the visitor signs in again ... refused=0" red.
- mutation: a second repeat of a call that is still 401 -> "a 401 that survives the refresh: each refused status call is refreshed once and repeated once, and no more" red.
- mutation: the login's `refresh_token` not kept -> "... nobody signs in again ..." and the "FAIL visitors status 401" pairing case red.
Each mutation was applied to `demo/capacity-test.py`, run against the new cases, observed red and restored from a scratchpad copy (`git diff --stat` the same afterwards).

Review of this pass (code review layers, 2026-12-06): the stand-in's refresh token became single-use, a `kpis_first_401` flag and a KPIs case were added, and the repeat is counted `refreshed` only when it answers 2xx. Each mutation below was applied to a scratchpad copy of `demo/capacity-test.py` (the tree's file was not touched; `cmp` equal afterwards) and run with the token cases of the harness.
- mutation: `kpis()` sends a plain call again (`self.door.once("GET", KPIS, self.bearer())`) -> "a KPIs call refused with a 401 is refreshed once and repeated once ..." red (and `FAIL visitors kpis 401` in its output).
- mutation: the repeat counted as `refreshed` whatever it answers (`if True:`) -> "a 401 that survives the refresh is refused, never counted as refreshed ..." red (`refreshed` not 0).
- mutation: the rotated refresh token not kept after a refresh (the `self.door.refresh_token = ...` line removed) -> "tokens that expire during the run: every visitor refreshes at least once and nobody signs in again ...", the refresh-shape case and "a 401 that survives the refresh: each refused status call is refreshed once ..." red (the stand-in's refresh token is single-use).
- (Superseded by the code review of rework 2 below: the visitor's logout is now sent once, as the shell sends it, and a 401 to it counts as signed out. Its mutation lines are there.)
- mutation: the eleventh visitor's status call sent as a plain call -> "a 401 that survives the refresh: each refused status call is refreshed once and repeated once, and no more" red (its pairing loop counts the eleventh's calls).
- mutation: `renew()` always signs in again (the refresh branch skipped) -> "tokens that expire during the run: every visitor refreshes at least once and nobody signs in again ...", "a 401 that survives the refresh: each refused status call is refreshed once ..." and the KPIs case red.

Tier 1 on the final tree, each exit 0: `demo-capacity-test` 91 PASS (81 before this pass), `tier-checks`, `demo-files`; `ci/static-checks.sh` exit 0. The live 60 s run is the lead's smoke; nothing here contacted the demo.

### Code review of rework 2 (2026-12-06)

The review's patches changed how a 401 to the logout is handled: the visitor's logout now does what the shell's does, and the sessions and busy sign-outs refresh only. They also pinned `refreshed=<n>` exactly and added five cases. Each mutation below was applied to a scratchpad copy of `demo/capacity-test.py` and run with a scratchpad copy of the harness's token section. The tree's file was not touched (`cmp` equal afterwards).
- mutation: the visitor's logout refreshes on a 401 (`self.sign_out(refresh=True)` in `work`) -> "a logout refused with a 401 counts as signed out ... sent once, no refresh ..." red. Also red: "refreshed=<n> is the number of calls the refreshes cured ..." (4 against [3, 3]), and the "sign-in.json is read again" checks of both refused-refresh cases.
- mutation: a logout 401 noted as refused (`signed_out` dropped from the logout's `note`) -> "a logout refused with a 401 counts as signed out ..." red (`FAIL visitors logout 401`). Also red: "tokens that expire during the run: PASS visitors with refused=0 ...", "a refused refresh: the visitor signs in again ... refused=0" and "a refresh refused once ...".
- mutation: the sessions' sign-out without refresh (`v.sign_out()` after `--keep`) -> "sessions: a sign-out whose token has expired refreshes it once ... the unit is timed from a real sign-out" and "sessions: a sign-out whose refresh is refused is left at its 401 ..." red.
- mutation: the sign-out's renewal may sign in again (`self.renew()` for `self.renew(sign_in_again=False)`) -> "sessions: a sign-out whose refresh is refused is left at its 401: no sign-in again only to sign out" red.
- mutation: `refreshed` set to 1 instead of counted (`self.refreshed = 1`) -> "tokens that expire during the run: refreshed=<n> is the number of calls the refreshes cured ..." red (2 against [2, 2]).
- mutation: `Door.call` keeps only the first login's refresh token (`self.refresh_token = self.refresh_token or ...`) -> "a refresh refused once: the visitor signs in again, and its next refresh uses the new login's refresh token ..." red.
- mutation: the call is repeated even when no new token came (`(self.renew() or True)`) -> "a refresh refused with the new sign-in refused too: ... and the call is not repeated when no new token came" red.
- mutation: the repeated call sends the old token -> "a KPIs call refused with a 401 is refreshed once and repeated once with the new token ..." red. The expiry, refused-refresh and refused-once cases are red too.
- mutation: the refresh branch of `renew()` skipped (`if False:`) -> both refused-refresh checks are now red ("a refused refresh: the visitor signs in again ..." and "... sign-in.json is read again ..."). The expiry, survives, KPIs, both-refused and refused-once cases and both sessions cases are red too.

Tier 1 on the final tree, each exit 0: `demo-capacity-test` 96 PASS (91 before this pass), `demo-files` 625; `ci/static-checks.sh` exit 0.

Real stack: `demo/tests/capacity.test.sh visitors` gave 23 PASS both before the patches and after them (`refused=0 refreshed=0`, 438 calls, peak 1,482 and 1,505 MiB, `basic` `verdict=moment`). Stack demo188v was removed each time. The local 61 s run did not outlive the local token, so its refresh was not reached. `demo/tests/stack.test.sh` already pins the platform's answer to this refresh request through the proxy on a real stack ("POST /refresh with the https Origin is not refused (200)"): a POST with the grant and the refresh token, an Origin, the gate cookie and no Authorization. Nothing contacted the live demo.

## Auto Run Result

Status: done
Blocking condition: none

**Summary (rework iteration 1 only).** `deploy.sh update` now runs every host step of the update from the package's own `deploy-host.sh`, staged at `$HOME/<dir>.update/<12 characters of its sha256>/deploy-host.sh` (outside the deploy folder, mode 600, one file) before `update-begin`, so the first update onto a host that holds an earlier `deploy-host.sh` reaches `update-end`; the running demo is unchanged until `update-begin` holds the lock. `update-begin` starts its hold from that copy.

**Files changed.** `demo/deploy.sh` (`rstage`, `rupdate`, the recovery line), `demo/deploy-host.sh` (`self`, header), `ci/tests/demo-deploy-update.test.sh` (section 5: three cases groups, and the call patterns of the earlier cases), new `ci/tests/fixtures/demo-deploy-host-earlier.sh.txt` (a copy of `demo/deploy-host.sh` at commit 2d71446, outside `demo/`); this spec (the check mark, `## Verification`, the triage log).

**Review.** 24 findings: high 0, medium 14, low 8, false 2. Patched (every medium and one low; eight entries): the recovery line names the staged copy, one staged folder per script content, the package's script and not the checkout's, `self` guarded, the earlier script vendored as a fixture (no git history), a failing stage and a failing rsync on the earlier host pinned, seven mutation lines. Deferred: 0. Rejected: 10, with reasons in the triage log.

**Follow-up review recommended: false.** This pass patched no high finding.

**Verification.** See `## Verification`, "Rework iteration 1": tier 1 all exit 0 on the final tree and real Compose `update` 13 PASS and `update-fallback` 14 PASS.

**Residual risks.** The live update is the lead's smoke. Each update leaves a small staged folder beside the deploy folder (the abort line names it).

**Rework iteration 2 (the open `[Smoke]` item: the visitors' 401 refresh).** `demo/capacity-test.py`: a visitor refreshes once on a 401 from a call that carries the token (status, KPIs, logout, the eleventh's status), signs in again from sign-in.json when the refresh answers 401, repeats the call once, counts a repeat that answers 2xx as `refreshed` (new `refreshed=<n>` on `RESULT visitors`), and still refuses a 401 that survives both. `ci/tests/demo-capacity-test.test.sh`: a stand-in with token life, a single-use refresh endpoint and `kpis_first_401`, and ten new cases (91 PASS from 81). Review: 25 findings, high 0, medium 7, low 14, false 4; patched 7 medium and 2 low (single-use refresh token, KPIs case, 2xx-only count, `refreshed=0` assertion, header wording, three mutation lines); every rejected finding has its reason in the triage log. Follow-up review recommended: false (no high patched). Residual risk: only the live 60 s run (the lead's smoke) shows the platform's refresh behavior (inference: it rotates refresh tokens, as the shell assumes).

**Earlier findings that stand (from the first pass, in `deferred:`).** AD-24's "the application answers 403": with every unit held the platform answers 503 on the portal's Home page, the viewer and its SVG page (E-236). AD-16's sentence held for 10 and 30 sessions (E-233) and DW-251 was not reproduced; an abandoned session still held its unit after 480 s (E-234).
