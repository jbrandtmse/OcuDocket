# Verification review: ARCHITECTURE-SPINE.md (OcuDocket)

Reviewed on 2026-11-29. Reviewer role: independent verifier. Nothing was edited except this file, no container was started, and no sub-agent was used.

## Verdict

The Stack table is current: eleven of its twelve rows match the live sources today, and the hands-on evidence backs almost every platform claim I sampled. Three committed decisions do not survive the check, and each has a short fix: the MCP framework's fit (AD-25), the service account's reach to the data model API (AD-8, AD-13, AD-16), and the sign-in account with no role (AD-16).

No finding is critical. Counts: 3 high, 7 medium, 13 low.

## How I checked

- **Versions:** `npm view` and the npm registry's own JSON, `gh api` for GitHub releases, the nodejs.org release index, endoflife.date, PyPI, and Docker Hub tags. All on 2026-11-29.
- **Image:** `docker image inspect` on the local copy. It was not run.
- **Model:** the `claude-api` skill's model table (cached 2026-11-03).
- **Platform claims:** the working log (`.memlog.md`) against the log files under `sco-test/`. Paths in the tables below are relative to `contest-50/sco-test/`. `A/`, `B/` and `C/` stand for `spike-architecture-2026-11-29/spike-a/logs/`, `spike-b/logs/` and `spike-c/logs/`.
- **Starters and defaults:** angular.dev and caddyserver.com documentation pages, read today.
- **Package fit:** I downloaded the public tarballs of `@iris-mcp/shared` 1.3.0 and `@modelcontextprotocol/server` 2.4.0 into an empty folder, read their type definitions and README, and deleted them. Nothing from them was run.
- The spike folders in the session scratchpad and the copies under `sco-test/` hold the same log files. No log exists only in one place.

## 1. The Stack rows

| Row | Stated | Found today | Source | Verdict |
| --- | --- | --- | --- | --- |
| Supply Chain Orchestrator Community Edition image | `2026.1-1.7.3` (IRIS 2026.1) | Present locally, 6.47 GB, arm64. Label `platform-version` is `2026.1.0.234.1com`. Entrypoint is `/tini -- /iris-main`. The registry manifest lists `linux/amd64` and `linux/arm64/v8` | `docker image inspect`; `logs/04-manifest.log` | Confirmed |
| Embedded Python, in the image | 3.12.3, with `requests` 2.33.0 as shipped | `sys.version` 3.12.3. `requests.__version__` is 2.33.0 on a clean container and again after IPM was loaded | `logs/16-python.log`; `C/t5ab-python.log` | Confirmed, with a note (L6) |
| InterSystems Package Manager | 0.10.10, as a pinned release file | Latest release is v0.10.10 of 2026-10-14, with the asset `zpm-0.10.10.xml`. Newer tags are prereleases only (v0.10.11-beta.29 of 2026-11-23) | `gh api repos/intersystems/ipm/releases` | Confirmed |
| Python for tier 1 tests | 3.12 (3.12.16 current), `unittest` only | 3.12.16 of 2026-10-25 is the latest 3.12. The line takes security fixes only and ends 2028-10-31. The build machine has Python 3.14.7 and `uv` 0.12.9 | endoflife.date | Confirmed |
| Angular and the CDK | 22.3.0 | `latest` is 22.3.0 for `@angular/core`, `@angular/cdk`, `@angular/cli` and `@angular/build` (2026-11-18). GitHub carries a framework tag v22.3.1 of 2026-11-25 that is not on npm yet | npm registry; `gh api repos/angular/angular/releases` | Confirmed, with a note (L5) |
| TypeScript | 6.0.3 | npm `latest` is 7.0.2. Angular 22.3.0 requires `>=6.0 <6.1`, and 6.0.3 (2026-04-16) is the newest release in that range | npm registry; `@angular/build` and `@angular/compiler-cli` peer ranges; angular.dev version table | Confirmed. The working log records 7.0.2, which Angular 22 rejects (L5) |
| Node.js | 24 LTS (24.22.3 current) | v24.22.3 of 2026-11-10 is the latest 24. Line 24 moved to maintenance on 2026-10-20 and ends 2028-04-30. Line 26 is the active LTS since 2026-10-28 (26.13.1). The build machine has 26.8.1 | nodejs.org index; endoflife.date; `node --version` | Version confirmed. The choice of line is flagged (M5) |
| Playwright | 1.65.1 | `latest` is 1.65.1 (2026-11-13). Needs Node 20 or later | npm registry; GitHub release | Confirmed |
| `@iris-mcp/shared` | 1.3.0 | `latest` is 1.3.0 (2026-11-27), MIT, Node 22.17.0 or later, depends on `@modelcontextprotocol/server` 2.4.0. stdio is its only transport | npm registry; the package's `transport.d.ts` and README | Version and stdio confirmed. Fit with AD-16 and AD-25 is **not** confirmed (H1) |
| Caddy | 2.11.9 | Latest release is v2.11.9 of 2026-11-05. The official image has 2.11.9 tags for amd64 and arm64 | `gh api repos/caddyserver/caddy/releases`; Docker Hub | Confirmed |
| Docker Compose | 2.24 or later | v2.24.0 dates from 2024-01-11. Current is v5.8.1 (2026-11-27). The build machine has v5.7.1. No file in the evidence says why 2.24 | `gh api repos/docker/compose/releases` | **Unverified** (M4) |
| Model for the assistant demonstration | Claude Sonnet 5.5, `claude-sonnet-5-5` | Listed as the current Sonnet, with that exact ID, 1M context, $2 and $10 per million tokens | `claude-api` skill model table | Confirmed |

### Do the versions fit each other?

| Pair | Requirement | Fits |
| --- | --- | --- |
| Angular 22.3.0 and Node 24.22.3 | `^22.22.3 \|\| ^24.15.0 \|\| >=26.0.0` | Yes |
| Angular 22.3.0 and TypeScript 6.0.3 | `>=6.0 <6.1` | Yes |
| CDK 22.3.0 and Angular 22.3.0 | `@angular/core ^22.0.0 \|\| ^23.0.0` | Yes |
| `@iris-mcp/shared` 1.3.0 and Node 24 | `>=22.17.0`; its dependency needs `>=20` | Yes |
| Playwright 1.65.1 and Node 24 | `>=20` | Yes |
| Vitest 5.1.2 (Angular 22's default test runner) and Node 24 | `^22.12.0 \|\| ^24.0.0 \|\| >=26.0.0`; `@angular/build` accepts `^4.0.8 \|\| ^5.0.0` | Yes. Vitest is not in the Stack table (L4) |

### Starters and defaults (Angular 22, Caddy 2)

| Assumption in the spine | Found | Source |
| --- | --- | --- |
| Standalone components | Components are standalone by default since version 19 | angular.dev/guide/components |
| The build output has a `browser` folder | The application builder is the default for new projects and writes to `dist/<project>/browser` | angular.dev build-system page and workspace configuration reference |
| Hash routes | `withHashLocation()` is marked stable, with no deprecation notice | angular.dev/api/router/withHashLocation |
| The CDK at the same version | `@angular/cdk` 22.3.0 | npm registry |
| Not stated in the spine | New projects are zoneless by default since version 21, and use Vitest with jsdom for unit tests | angular.dev zoneless and testing guides |
| Path allow-list, everything else 404 | Request matchers and `respond` do this | caddyserver.com directives |
| A busy page when the instance answers 503 | `reverse_proxy` takes `handle_response` with a status matcher. The documentation says `handle_errors` does **not** fire for a response the upstream wrote | caddyserver.com `reverse_proxy` and `handle_errors` pages |
| A maintenance page when the instance does not answer | The proxy raises an error that `handle_errors` catches | caddyserver.com `handle_errors` page |
| A password gate | `basic_auth` (named `basicauth` before 2.8.0), bcrypt by default, and it takes a path matcher | caddyserver.com `basic_auth` page |
| Automatic TLS | On by default for a public name. Needs ports 80 and 443, DNS pointing at the server, and a persistent data folder | caddyserver.com automatic HTTPS page |

## 2. Platform claims and their evidence

"Sampled" means I opened the log and saw the figure or the behavior. "Log missing" means the working log states it and no log file shows it.

| # | Claim in the spine | AD | Evidence | Result |
| --- | --- | --- | --- | --- |
| 1 | An own cube works its as-of levels at build time and reproduces the reference figures (8 lots, 5,091 units; 10 lots and 7,691 units on 2026-12-14; 70,248 at 14 days) | AD-3, AD-5 | `B/t1-design-a.log`, `B/t4-as-of-switch.log` | Sampled, supported |
| 2 | A computed dimension goes stale after a date switch | AD-5 | `B/t1-design-b.log` | Sampled, supported |
| 3 | Full build, not a synchronize (error 20008 on purchase order lines; a per-fact update leaves the KPI stale) | AD-5 | `B/t3-large-cubes.log`, `B/t3-processfact-stale-cache.log` | Sampled, supported |
| 4 | The product's tasks do not maintain own cubes | AD-5 | `B/t3a-wait-for-minute-task.log` (unchanged after 200 s) | Sampled, supported |
| 5 | "All of them rebuild in about 0.2 s" | AD-5 | `B/t4-as-of-switch.log` (four spike cubes, 120 to 2,974 rows: 0.21 s) | Supported for four cubes only (L1) |
| 6 | A share comes back rounded up; a zero denominator returns a 500 | AD-4 | `B/t2-kpi-create-and-values.log`, `B/t2-kpi-listings.log` line 30 | Sampled, supported |
| 7 | KPI listings cannot be the rows behind a figure | AD-4 | `B/t2-kpi-listings.log` (500 on purchase order line KPIs) | Sampled, supported |
| 8 | "The measured core of a reset is 6 to 9 s" | AD-12 | `B/t6-reset-run1.log`, `B/t6-reset-run2.log`, `B/t3-final-and-reset-run3.log` (9.0, 6.4, 7.7 s) | Supported as measured, but not the reset AD-12 describes (M1) |
| 9 | Run-time records are removed by direct delete | AD-8, AD-12 | `A/90-T9-reset.log` (0.02 s), `A/96-fresh-container-chain.log` (0.285 s) | Sampled, supported. Run from a terminal, not from the change item (the spine lists this as untested) |
| 10 | Data is never loaded over existing rows; row IDs and creation times change on a reload | AD-12, AD-13 | `platform-findings-2026-11-27.md`; `B/t3a-wait-for-minute-task.log` shows the creation time is the load time | Supported |
| 11 | The custom-object chain end to end, as a non-superuser | AD-6, AD-7, AD-9 | `A/96-fresh-container-chain.log`, `A/11-T1-decide.log` | Sampled, supported |
| 12 | Every issue of one KPI shares the KPI's description | AD-6 | `A/11-T1-decide.log` | Sampled, supported |
| 13 | A returning candidate is a new record with a new uid; the same record does not raise again | AD-6 | `A/30-T3-comes-back.log` | Sampled, supported |
| 14 | `completeissueworkflow` returns after about 5 s; the process waits for "workflow action triggered" | AD-9 | `A/11-T1-decide.log` (5.083 s), `A/82-T8c-prepoll.log` (5.0 to 5.1 s), `A/80-T8-two-at-once.log` (10 s without the wait) | Sampled, supported |
| 15 | Two presses at once both close correctly | AD-10 | `A/82-T8c-prepoll.log` | Sampled, supported. More than two is on the spine's untested list |
| 16 | Poll interval 1 s with documented calls only: ten analyses dispatched one per second, stamped at the next minute | AD-7, AD-8 | `A/extra-runnow.log` (running after 7.3 s, waiting at 57.5 s) | Sampled, supported for one run. The 22.1 s run has no log (M2) |
| 17 | "1 second measured at under 2% CPU" and "the smallest value that does not load the instance" | AD-8 | Working log only | **Log missing**, and the superlative was not tested (M2) |
| 18 | The stamp comes from the product's own task, once a minute | AD-7 | `A/21-T2a-defaults.log` (stamps at each minute), `A/extra-runnow.log` | Sampled, supported |
| 19 | The listed REST calls are documented | AD-8 | `logs/openapi/scbiAPI_spec.json`, `logs/docs/SCAPI_issue.html`, `logs/docs/SCAPI_kpi.html` | Supported |
| 20 | The service account holds `SC_SC_API_CRUD` and `SC_SC_API_Analytics`, plus select on the cube's listing table | AD-16 | `A/71-T7-roles-data.log`, `A/73-T7-issue-calls.log`, `A/76-T7-minimal-grants.log` | Sampled, supported |
| 21 | The same account reaches the data model API (implied by AD-8 and AD-13) | AD-8, AD-13 | `A/76-T7-minimal-grants.log`: `POST /api/SC/scmodel/v1/objects` answers 403 | **Contradicted** (H2) |
| 22 | The service account takes no license unit | AD-16 | `A/72-T7-license.log`, `A/75-T7-license-curl.log` | Sampled, supported |
| 23 | `closeissue` withdraws a waiting issue and leaves nothing behind | AD-7 | `A/73-T7-issue-calls.log` (200 after 5.013 s) | Supported. The 5 s is not in the spine (M3) |
| 24 | A warning: analysis with no options, issue stays open, closes when the condition passes | AD-19 | `A/50-T5-warning.log`, `A/43-T4-T5-product-alone.log` | Sampled, supported across one minute tick |
| 25 | The mixed application: own JSON 401, one unit per user, freed at sign-out, a distinct answer at the limit (error 5971) | AD-16 | `C/t3-signin-in-code.log`, `C/t3-license-code-signin.log`, `C/t3-nine-code.log`, `C/t3-nine-code-refusing.log` | Sampled, supported, with users that hold roles |
| 26 | "The account Sam signs in with holds no role of its own" | AD-16 | None. `C/t3-roles.log`: a user with no role is refused (403) on a password application | **Unsupported** (H3) |
| 27 | One application role, with none of the product's roles, holds what the API needs | AD-16 | `C/t4-anon-clean.log` (a narrow role with two granted tables reads them) | Partly supported (L13) |
| 28 | With every unit in use, the screen, anonymous calls and the product API still answer; a dashboard page answers 503 | AD-16, AD-24 | `C/t3-nine-code.log` | Sampled, supported |
| 29 | Anonymous calls take no unit | AD-16 | `C/t4-anon.log`, `C/t4-anon-clean.log`, `C/t2-license.log` | Sampled, supported |
| 30 | Static files through a dispatch class: right types, index for any path, 404 without the trailing slash | AD-16, AD-17 | `C/t2-static.log`, `C/t1c-verify.log` | Sampled, supported |
| 31 | The IPM module: classes, web applications (64, 32, 96), folder copies, calls after Compile and Activate, roles before applications | AD-17 | `C/t1a-ipm.log` (12.3 s), `C/t1b-load-1.log` (0.7 s), `C/t1c-clean.log`, `spike-architecture-2026-11-29/spike-c/mount/module/module.xml` | Sampled, supported |
| 32 | The after-start hook runs at first start and again after a restart; a restart keeps state with no volume | AD-17 | `B/t7-run.log`, `B/t7d-restart.log` | Sampled, supported |
| 33 | The published port changes on restart | AD-17 | `B/t7d-restart.log` (64772 to 49431) | Sampled, supported |
| 34 | The hook must write nothing to standard error | AD-17 | Working log, as a lesson from the prior project | Not tested on this image (L8) |
| 35 | Embedded Python works from a REST request and from the production; `iris.sql.exec` reads 7,161 rows in 0.04 s | AD-1, AD-20 | `C/t5cf-rest-reload.log`, `C/t5c-bp.log`, `C/t5d-data.log` | Sampled, supported |
| 36 | "It reloads them when the installed version stamp changes" | AD-1 | `C/t5cf-rest-reload.log` | Partly supported (M7) |
| 37 | The weather fetch runs in Embedded Python | AD-20 | `logs/37-weather-egress.log` | Partly supported (L7) |
| 38 | Field sizes 128, 64 and 512 | AD-15 | `spike-issue-analysis/findings-2026-11-27.md`; the reference copies of the issue, analysis and option classes | Supported |
| 39 | The data API checks no references and does not recompute an order's value | AD-11 | PRD addendum, section 8 | Supported |
| 40 | A custom object is permanent | AD-13 | `platform-findings-2026-11-27.md`, `logs/32-custom-object.log` | Supported |
| 41 | A custom attribute on supplier shipments (`ocuChasedTime`) | Seed | None. No test created a custom attribute | **Unsupported** (L3) |
| 42 | The viewer-only role opens the dashboard viewer and is refused on the Analyzer, the Architect and the production pages | AD-24 | `C/t6-bi.log`, `C/t6-viewer.log`, `C/t36-timeout.log` | Sampled, supported. Browser rendering is on the spine's untested list |
| 43 | "The instance idled at 1.95 GB here" | Deferred | None. `logs/15-memory.log` and the findings say about 1.5 GiB idle and 2.3 GiB under load | **Unsupported** (L2) |

## 3. Findings

### High

**H1. `@iris-mcp/shared` 1.3.0 does not fit the API it is meant to wrap, as far as its own documentation shows (AD-25, AD-16, AD-14).**

- The working log records its version, license, Node range and dependency. It records no test of fit.
- The package's base class requires `IRIS_USERNAME` and `IRIS_PASSWORD` at startup. On the first use of a profile by any tool call it sends `HEAD /api/atelier/` with HTTP Basic, then negotiates the Atelier version. If that check fails, the tool call returns "Could not connect to server profile".
- Against the spine: the service account got 401 on `/api/atelier/` (`A/76-T7-minimal-grants.log`). The account the install creates holds no role (AD-16), and FR-44 has the MCP server sign in with that account. The demo has no account at all.
- Basic sign-in is also a second way in. On the mixed application the platform's own login signed a user in without OcuDocket's sign-in call and took no license unit, where the sign-in call takes one (`C/t3-license-code-signin.log`). AD-16 exists to prevent two authentication paths.
- The package's README calls it an internal shared library for a suite of servers that work through the Atelier API.

Fix: decide before the step 2a contract story, in one of two ways.
1. Run a one-hour test: one tool on the base class calling the status call, against an instance with sign-in on (the install's account) and with sign-in off. Record the result in the working log.
2. Or build `mcp/` directly on `@modelcontextprotocol/server` 2.4.0, which exports a `./stdio` entry and needs Node 20 or later, and reword AD-25 and the Stack row.

**H2. The service account cannot create custom objects or attributes, and the spine gives the installer no other credential (AD-8, AD-13, AD-16).**

- AD-8 lists the data model API among the calls OcuDocket uses. AD-13 says custom objects are created only by the installer. AD-1 and AD-16 say every product call goes out as one service account holding `SC_SC_API_CRUD` and `SC_SC_API_Analytics`.
- Measured with exactly those two roles: `POST /api/SC/scmodel/v1/objects` answers 403 (`A/76-T7-minimal-grants.log`). The working log says the same ("cannot reach the data model API"). The spike created its custom object as the superuser (`spike-a/setup.sh`, step 4).
- Both roles hold the data model resource for read only. The role list in `A/01-roles.log` shows `SC_SC_API_Datamodel_Admin` holds it for write.
- This blocks the skeleton: `OcuSetting` is the skeleton's own custom object.

Fix: state in AD-16 who calls the data model API. The smallest change is a third role for the service account, `SC_SC_API_Datamodel_Admin`, or the same role on an install-only account. Then test the call once as that account and add the result to the working log.

**H3. The sign-in account with no role was never signed in (AD-16).**

- Every sign-in test on the mixed application used accounts that held two roles of their own (`C/t3-signin-in-code.log`, `C/t3-nine-code.log`).
- The one test of an account with no role was on a password-only application with no application role. It was refused with 403 (`C/t3-roles.log`, `C/t3-login-override.log`).
- The rule may well hold on the mixed application, because its application role grants the database. That was not observed.

Fix: one test in the skeleton's sign-in story, before the gate is built on it: an account with no role signs in through the JSON call on the mixed application, reads through the application role, signs out, and the license unit is freed. If it is refused, give the account one small role and reword the rule.

### Medium

**M1. The reset figure was measured with two calls the spine forbids, and the reset AD-12 describes was never run (AD-12, AD-8).**

- The three runs of 6.4 to 9.0 s spend 3.6 to 4.9 s in the product's cube-build task for the shipped cubes. The run-time reset in spike A calls the product's issue-cube task. AD-8 says OcuDocket "calls no product task class", with two exceptions that cover neither.
- The same runs leave out the custom-object rows, OcuDocket's tables, the recorded sample, the recompute, the reconcile and the baseline.
- Without the two task calls, nothing was observed about the shipped cubes and the issue cube after a reload. Change tracking is off for purchase orders and their lines (`B/t3-large-cubes.log`), so a synchronize cannot refresh a cube over them. Whether the product's minute task brings its own cubes up to date after a reload was not observed.

Fix: either add the two task calls to AD-8's exceptions, or run the reset as AD-12 lists it and record the time and the state of the shipped cubes. Then replace "6 to 9 s" with what that run gives.

**M2. Three statements about the poll interval rest on the working log alone (AD-8, AD-7).**

- "The smallest value that does not load the instance": only 1 s and 30 s were tried. Nothing below 1 s was tested, so 1 s is the smallest value tried, not the smallest that is safe.
- "Under 2% CPU": no log holds the eight samples.
- The 22.1 s run and the run-now test of the product's task have no log. `A/extra-runnow.log` holds only the 57.5 s run.

Fix: reword AD-8 to "set to 1 second; measured at under 2% CPU against 30 seconds", and save the samples and the run-now output beside the other logs, or repeat them.

**M3. A withdrawn decision costs 5 s, and the spine does not say so (AD-7, AD-9, AD-10).**

- `closeissue` on an issue that is waiting returned after 5.013 s (`A/73-T7-issue-calls.log`). On an open issue with no task it took 0.004 s (`A/50-T5-warning.log`).
- AD-7 has the reconciler withdraw issues inside every change, and AD-10 runs changes one at a time. A change that makes three waiting decisions invalid holds the change item for about 15 s if the calls run in turn.
- The spine quotes 5 s for the press and nothing for the withdrawal.

Fix: state the 5 s in AD-7 and say where withdrawals run (in parallel, or after the change item has answered). Add one tier 3 test with two withdrawals in one change.

**M4. The Docker Compose floor has no source and no test.**

- 2.24.0 is from January 2024. Every test ran on v5.7.1. The line went from 2.x to 5.0.0 in December 2025.
- Nothing in the working log, the PRD or the handoff says which feature needs 2.24.

Fix: name the feature the floor rests on and have `install.sh` check it, or state "tested with 5.7; current 5.8.1" and set the floor at the oldest version CI runs.

**M5. Node 24 is the maintenance line, and the build machine runs 26.**

- Line 24 left active support on 2026-10-20. Line 26 is the active LTS, and every package in the Stack accepts it.
- The build machine has Node 26.8.1, so local lanes would build on 26 while the spine says 24.
- The working log records both lines as candidates and no choice between them.

Fix: record the choice. Either pin 24 in `.nvmrc` and `engines` and install it on the build machine, or move the row to 26 (26.13.1 current).

**M6. The demo's password gate will send its Basic header to the instance (AD-24, AD-16).**

- Caddy passes request headers through to the upstream unchanged by default.
- The mixed application answered a wrong Basic header with 401 and `WWW-Authenticate: Basic` (`C/t3-authe96.log`). With the gate on, every API call would carry the gate's credentials, and the instance would answer 401 with the browser's own password dialog.

Fix: add to AD-24 that the proxy removes the `Authorization` header before it forwards (`header_up -Authorization`), and cover it in the browser tier while the gate is on.

**M7. The reload rule was tested on one file, and the log does not show a clean reload (AD-1).**

- `C/t5cf-rest-reload.log`: after the file was written as v3, `importlib.reload` returned v2. After the next write it returned v3. A fresh process also read one version behind. This may come from how the test wrote the file; the log does not say. The working log reports only "0.6 ms".
- The test module was a single file. `ocudocket` is a package with plug-in modules, and reloading a package does not reload the modules under it.
- Web server processes kept the first version through every change, which is the case the rule exists for.

Fix: test the bridge's reload on a package with two sub-modules, across a web server process and a production process, and record how the stamp is compared. Until then, mark the rule as unproven in the table "Confirm on a running instance".

### Low

- **L1. "All of them rebuild in about 0.2 s" (AD-5).** The figure is for four spike cubes. Fix: write "four cubes of up to 2,974 rows rebuilt in 0.2 s".
- **L2. "The instance idled at 1.95 GB here" (Deferred).** The evidence says about 1.5 GiB idle and 2.3 GiB under load. Fix: use those figures, or cite the measurement.
- **L3. `ocuChasedTime` (Structural Seed).** No test created a custom attribute, and the call needs the same role as H2. Fix: add "Creating a custom attribute on a shipped object, and reading it through the data API" to the untested table, owned by step 3.
- **L4. Tools the spine relies on but does not name.** The component test runner (Vitest 5.1.2 is Angular 22's default), the OpenAPI bundler, the type generator and the "generated client" (AD-14), and the provider SDK for `assistant/` (`@anthropic-ai/sdk` 1.14.0 is current). Fix: add a row for each, or say the generators are hand-written with no dependency.
- **L5. TypeScript and Angular pins.** A plain `npm install typescript` gives 7.0.2, which Angular 22.3.0 rejects. A 22.3.1 tag is on GitHub and not yet on npm. Fix: note "6.0.x, held by Angular's range" in the row, and commit the lockfile.
- **L6. `requests` "as shipped", and "nothing is installed with pip" (AD-1).** The image's Python folder holds metadata for `requests` 2.33.0 and 2.34.2; the code reports 2.33.0. IPM's own installer adds eleven bundled wheels with pip, among them `requests` 2.32.3, without replacing what is there (`C/t1a-ipm.log`). Fix: reword to "OcuDocket installs nothing with pip", and use only calls common to 2.32 and later.
- **L7. The weather fetch in Embedded Python (AD-20).** The container's `python3` reached the weather source 4 times in 5. The one attempt from Embedded Python failed on a test error, so that path was never seen to work. Fix: add it to the untested row for the weather source.
- **L8. The hook's standard-error rule and "offline" (AD-17).** Both come from the prior project. The IPM file was loaded from disk with the network up, and its installer prints pip warnings. Fix: the skeleton's first story loads it with the network off and confirms the instance stays up.
- **L9. The stop grace.** A plain `docker stop` killed the instance at 10 s (`platform-findings-2026-11-27.md`, line 667). State lives only in the container (AD-17). Fix: add a 60 s stop grace to AD-17.
- **L10. Caddy details (AD-24).** The busy page needs `handle_response` and the maintenance page needs `handle_errors`: two mechanisms. Automatic TLS needs Caddy's data folder kept across restarts. Fix: one line each in AD-24.
- **L11. The "Checked on" line.** It names four sources. Python 3.12.16, the model ID and the Compose floor have no check in the working log. The first two are right; see M4 for the third. Fix: add the sources.
- **L12. "Hosted Windows runners cannot run the image" (Deferred).** Nothing in the evidence shows it. Fix: cite the runner documentation, or drop the reason.
- **L13. What `OcuDocket_App` must hold (AD-16).** Reading product tables under an application role worked with the product's dictionary role or with explicit grants on two tables. Writing OcuDocket's tables, sending a message to a production item and running the bridge under that role with no signed-in user were not tested. Fix: add them to the skeleton's untested rows.

## 4. Asserted with no evidence

Each of these names a technology behavior that I could confirm neither on the web nor in the evidence.

| Statement | Where | Finding |
| --- | --- | --- |
| An MCP server on `@iris-mcp/shared` can wrap OcuDocket's API | AD-25 | H1 |
| The installer can create custom objects with the service account | AD-8, AD-13, AD-16 | H2 (the evidence says it cannot) |
| An account with no role can sign in | AD-16 | H3 |
| 1 s is the smallest poll interval that does not load the instance; the CPU figures | AD-8 | M2 |
| A reset without the product's cube tasks leaves the product consistent | AD-12 | M1 |
| The bridge's reload works for a package | AD-1 | M7 |
| Docker Compose 2.24 is enough | Stack | M4 |
| A custom attribute can be created and used | Seed | L3 |
| The instance idles at 1.95 GB | Deferred | L2 |
| The hook must write nothing to standard error, on this image | AD-17 | L8 |
| Hosted Windows runners cannot run the image | Deferred | L12 |
| One application role is enough for writes, messages and the bridge | AD-16 | L13 |

The spine's own table "Confirm on a running instance before a story relies on it" is accurate as far as it goes: none of its eight rows has evidence, and none is claimed as tested elsewhere in the document.
