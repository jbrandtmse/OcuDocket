---
title: 'Story 18.7: Prove from outside that no account the image ships can get in'
type: 'feature'
created: '2026-12-03'
status: 'done'
baseline_revision: 'b9f7ada76d4a9db835c6820b463b86fc54bec1b9'
baseline_commit: 'b9f7ada76d4a9db835c6820b463b86fc54bec1b9'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-18-context.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Nothing yet proves, from outside and on the live demo, that each of the nine accounts the image ships is refused sign-in and a password change on every path the proxy passes. Nothing checks on the host that no password has changed since the install. Section 3 of the addendum still lists "A default sign-in against each account the image ships" as not tested. The release (Epic 30) needs one test that must pass before the gate is turned off.

**Approach:** Add a release test, `demo/release-test.py`, that runs from any workstation against any base address. It reuses `demo/outside-check.py`'s client and gate pieces. For each shipped account it tries a sign-in and a password change on `/ocudocket/`, `/ocudocket/api` and the viewer's paths, and requires each attempt to be refused. It also tries to change the shared account's password and requires that change to be refused. Then it runs `demo/check-exposure.sh` with an extra list of rows (every EnsPortal page, the IRIS BI tool pages, `/csp/sys`, and more password-page encodings), signed in and not. A host-side script, `demo/accounts-check.sh`, reads the instance and checks that no account's password changed after the install ended. Both scripts are proven on local `ci/stack.sh` stacks. The lead runs both against the live demo at smoke. DW-74's broker query is measured on the local stack as part of the same work.

## Boundaries & Constraints

**Always:**
- `demo/release-test.py [--insecure] <base-url>`: Python 3.9 or later, standard library only, run as `python3 -I`. The base URL is validated as in `outside-check.py` `main`.
  - Its inputs come from the environment only: `DEMO_GATE_PASSWORD` and `DEMO_SHIPPED_PASSWORD`. The second is the password the image's accounts are created with. It is never committed, never printed, and never put on a command line or in a URL.
  - A missing or non-printable-ASCII `DEMO_SHIPPED_PASSWORD`, a bad URL, an unknown flag or a second address exits 2, with a usage line that holds no value.
  - It prints one line per check, in this order: `PASS <check> <count>` or `FAIL <check> <text>`. The checks are `gate`, `control`, `shipped-sign-in`, `shipped-change`, `shared-change` and `exposure`. A last line `failed=<n>` follows.
  - It exits 0 when every check passed and 1 otherwise. A failed `gate` or `control` makes every later check `FAIL ... no control`, never a pass.
- **Accounts.** The names are a committed tuple, the nine of E-119: `Admin`, `CSPSystem`, `IAM`, `SuperUser`, `UnknownUser`, `_Ensemble`, `_PUBLIC`, `_SYSTEM`, `irisowner`. They are names only. The stack test pins the tuple against the image's accounts on every run. Every name is tried with `DEMO_SHIPPED_PASSWORD`.
- **Control** (the test can see a sign-in succeed). Using the account and password of `sign-in.json`:
  - the JSON login answers a token;
  - Basic on `GET /ocudocket/api/v1/status` answers 200;
  - the login's session cookie opens `/csp/sc/_DeepSee.UserPortal.Home.zen` and `_DeepSee.UserPortal.DashboardViewer.zen?DASHBOARD=Ens%2FAnalytics%2FActivityVolumeAndDuration.dashboard` (the dashboard every instance holds, E-200) with 200 and no `IRISPassword` field (E-120). This also covers "the viewer paths the dashboards need still open".
  - Any other attempt kind that is measured to sign the shared account in joins the control. The test signs out at the end.
- **Sign-in attempts** (`shipped-sign-in`), each with a fixed id, for every name. Every POST carries `Origin: <base-url>`, as a browser would (lesson 1).

  | Id | Request | Refused when |
  |----|---------|--------------|
  | `api-login` | `POST /ocudocket/api/login`, JSON body | not 200 and no `access_token` |
  | `api-basic` | `GET /ocudocket/api/v1/status` with Basic | not 200 |
  | `viewer-basic` | `GET` of the viewer's Home page with Basic | not (200 with no `IRISPassword` field) |
  | `svg-basic` | `GET` of the SVG page with Basic | not (200 with no `IRISPassword` field) |
  | `script-basic` | `GET` of one viewer script with Basic | only the cookie rule below applies |
  | `image-basic` | `GET` of one viewer image with Basic | only the cookie rule below applies |
  | `broker-form` | `POST /csp/sc/%25CSP.Broker.cls` with the form body `IRISUsername`/`IRISPassword` | only the cookie rule below applies |
  | `screen-form-query`, `viewer-form-query` | `GET` with those fields as query keys | the proxy answers 404 with `X-OcuDocket-Proxy: refused` |
  | `screen-form-post`, `viewer-form-post` | `POST` to `/ocudocket/` and to the Home page | the proxy answers 404 with `X-OcuDocket-Proxy: refused` |

  - **The cookie rule** applies to every row. The cookies an answer sets, other than `ocudocket_gate`, are sent back with only the gate cookie. With them, `GET /ocudocket/api/v1/status` must not answer 200, and the Home page must not answer 200 without an `IRISPassword` field.
  - Query rows carry the name and a placeholder value. A password never goes in a URL, because the proxy's access log keeps the query.
- **Change attempts.** These cover `shipped-change` for every name, and `shared-change` with the shared password.
  - N is a new random password made per run with `secrets`, at least 24 letters and digits, and never printed.
  - The form body `IRISUsername=<name>&IRISOldPassword=<password>&IRISPassword=<N>&IRISLogin=1` is sent to:
    - `/ocudocket/api/login`, `/ocudocket/api/v1/status` and `/csp/sc/%25CSP.Broker.cls`, which reach the instance;
    - `/ocudocket/` and the Home page, where the proxy must answer 404 refused.
  - The same keys, with placeholder values, are sent as a query on `GET /ocudocket/` and on the Home page. The proxy must answer 404 refused.
  - Afterwards the JSON login with `<name>:N` must not answer 200. For the shared account, the JSON login with its own password must still answer 200.
  - The platform's field names are those of `%CSP.PasswordChange`.
- **Exposure.** `bash demo/check-exposure.sh [--insecure] --more demo/release-paths.txt <base-url>` runs with the same `DEMO_GATE_PASSWORD`, and its exit status decides `exposure`. `DEMO_RELEASE_TEST_EXPOSURE` replaces that command, for tests only, as `DEMO_DEPLOY_TEST_EXPOSURE` does in `deploy.sh`.
- **The `--more <file>` option of `check-exposure.sh`** appends the file's `METHOD path` rows to its list. Blank lines and lines starting with `#` are skipped. Each row is asked in the same three states with the same rule: 404 with `X-OcuDocket-Proxy: refused`. Without the option, the probes and the count are as today.
- **`demo/release-paths.txt`** holds these rows:
  - every class of the `EnsPortal` package, subpackages included, under `/csp/sc/` at the URL the platform serves it at (`.zen` for a Zen page, `.cls` otherwise);
  - every page of `%DeepSee.UI`, subpackages included (the Analyzer and the Architect among them);
  - every page of `%DeepSee.UserPortal` except `Home` and `DashboardViewer`;
  - the Management Portal home and one page of each `/csp/sys/` sub-application (`mgr`, `sec`, `op`, `exp`, `bi`).

  The names come from `irislib` folder names (names only, no source). No row is a path the proxy passes.
- **More password-page rows in `check-exposure.sh`'s own list** (lesson 3). For `%CSP.PasswordChange.cls` and `%CSP.UI.Portal.Dialog.ChangePassword.cls`, under each of `/csp/sc/`, `/ocudocket/` and `/ocudocket/api/`, add whichever of these are not already probed:
  - plain, lower, upper and mixed case, `.CLS`, and the `.zen` form of the dialog;
  - a percent-encoded letter, a double-encoded letter and an encoded dot (`%2E`);
  - a trailing `/`, a `;x` path parameter, `HEAD`, and `POST` with a 64 KB body.

  A row that the proxy passes is a gap in the proxy. It is fixed in `demo/caddy/Caddyfile` in this story, and the proxy still drains the refused body.
- **`bash demo/accounts-check.sh`**, run from the repository root on the host or in a stack's folder. It reads only, through `docker compose exec -T iris iris session IRIS -U <namespace>`:
  - In `SC`, it reads `^OcuDocket.Config("installEnded")`.
  - In `%SYS`, it reads each account's `Name` and `PasswordChangedDateTime` (`$H` in UTC) from `Security.Users`.
  - It prints `PASS accounts <n> accounts, no password changed since <installEnded>`, or one `FAIL accounts <name> password changed after the install` line per account whose change is later than `installEnded`, compared in whole seconds. `FAIL accounts the install has not ended` and `FAIL accounts the instance could not be read` cover the other failures.
  - It exits 0 on a pass, 1 on a failure and 2 on a usage error. The session text sets, kills, modifies and saves nothing. The host's clock decides nothing.
- Output, tests and comments name what is checked: "each shipped account is refused". No secret is printed, logged or written to a file: not the gate password or cookie, the shared password, `DEMO_SHIPPED_PASSWORD`, N, or a token. Neither is a body of `sign-in.json` or of a login answer.

**Never:**
- Commit the shipped password, in any file, as a literal or a fixture. Commit no list that pairs accounts with passwords.
- Call a shipped account "blocked". Write no text that explains a weakness of an account, of the image or of the product. That covers code, comments, test names, messages, the addendum and the spec (NFR-13, AR-75, AR-106).
- Contact the live demo, `ssh`, or start anything but `ci/stack.sh` stacks and `ocd-epic18-*` projects. Use no `c50-slot-*` for tests.
- Change anything inside the instance, or edit `src/`, `install.sh`, `reset.sh`, `docker/` or the root compose file. A refusal that does not hold because of the instance's settings is reported (`## Clarification Needed`), never worked around.
- Fix DW-74 here. If a free query runs, it is recorded and the lead escalates it.
- Add a third-party package.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| All refused | Real demo stack, or a stand-in that refuses all | PASS ×6, `failed=0`, exit 0, shared account signed out | -- |
| A shipped account gets in | Stand-in accepts `Admin` on `api-basic` (or `api-login`, `viewer-basic`); real stack with Admin given the shipped password | `FAIL shipped-sign-in Admin api-basic ...`, exit 1 | -- |
| Cookie opens a door | `broker-form` sets a cookie that opens Home or the status call | `FAIL shipped-sign-in <name> broker-form ...` | -- |
| A change takes | Stand-in accepts `<name>:N` after the change attempts | `FAIL shipped-change <name>` | -- |
| Shared change | Stand-in accepts N for the shared account, or its own password stops working | `FAIL shared-change` | -- |
| No control | The shared login is refused, or Home asks for a password with its cookie | `FAIL control`; every later check `FAIL ... no control`; exit 1 | never a vacuous pass |
| Proxy row reaches the instance | A query or POST row answered without `X-OcuDocket-Proxy: refused` | FAIL on that row | -- |
| Exposure | The exposure command exits 1 | `FAIL exposure` | -- |
| Usage | No base, two bases, an unknown flag, or `DEMO_SHIPPED_PASSWORD` unset or not printable | exit 2, no value printed | -- |
| Gate | Gate password unset, or a 403 | `FAIL gate`, the rest `no control`, exit 1 | -- |
| Host: nothing changed | Every `PasswordChangedDateTime` ≤ `installEnded`, the same second included | PASS, exit 0 | -- |
| Host: a change | One account 1 s after `installEnded` | `FAIL accounts <name> ...`, exit 1 | -- |
| Host: unreadable | No `installEnded`, or Docker fails | the matching FAIL line, exit 1 | -- |
| DW-74 | The shared account, through the proxy, sends a query that is not a dashboard's via the viewer's broker | One `DW74 runs\|refused\|no-route` line, recorded; it does not fail the test | if `runs`, a neutral `deferred:` item for the lead |

</intent-contract>

## Code Map

- `demo/outside-check.py` -- READ-ONLY, reused by path (hyphenated name: `importlib.util.spec_from_file_location`).
  - `Client` (L102-193) is reused with `once`/`call`. An explicit `Cookie` header in `headers` replaces the gate cookie because `sent.update` is applied last, so pass `ocudocket_gate=...; <set cookies>` yourself.
  - `Answer` (L85-99), `open_gate` (L251-273, which needs a report with `put`/`has`), `whole_seconds` (L78) and the URL check in `main` (L471-477).
  - `Report.lines` reads the module's `CHECKS`, so subclass it or write a small report with the same `put`/`has`.
  - `DEMO_OUTSIDE_PAUSE`/`DEMO_OUTSIDE_TIMEOUT` apply to tests.
- `demo/check-exposure.sh` -- EXTEND.
  - The arguments loop (L18-29) takes `--more <file>`. The list heredoc (L134-238) gets the new password rows. The probe loop (L240-249) also reads the file's rows.
  - Extend the header (L1-15) with the option. Secrets still go only through curl's stdin config.
- `demo/caddy/Caddyfile` -- extend only if a new password row passes. `@passwordpage` (L192), `@twice` (L186) and `@badpath` (L181) are the refusals.
- `demo/release-test.py`, `demo/release-paths.txt`, `demo/accounts-check.sh` -- NEW. The first and last are executable.
  - `accounts-check.sh` needs the `dc` and `session` helpers of `demo/host-check.sh` (L245-249, L413-416). Copy those few lines with the reason in the commit message: `host-check.sh` is the cron run, with its lock and state files, and must not be sourced. The `RES ` line protocol stays the same.
  - Its header follows host-check's style: bash 3.2, no root, no sudo, writes nothing.
- `irislib/%CSP/PasswordChange.cls` -- READ-ONLY. The field names are `IRISUsername`, `IRISOldPassword`, `IRISPassword` and `IRISLogin`.
- `irislib/%CSP/UI/System/SecurityAdvisorPane.cls` -- READ-ONLY. Method `GetUserRecommendations` checks each user against the platform's default password with `Security.Users.CheckPassword`. Its source is present in the instance: on slot B, `%Dictionary.MethodDefinition` `%CSP.UI.System.SecurityAdvisorPane||GetUserRecommendations` exists, its source holds exactly one `CheckPassword(User,` line, and the compiled method exists (read at planning, value not read). The stack test reads the shipped password from there at run time, inside an `iris session`, into a shell variable that is never echoed.
- `irissys/Security/Users.cls` -- READ-ONLY (deployed stub). `PasswordChangedDateTime` and `LastModifiedDateTime` are `$H` in UTC. `CheckPassword(user, password)` returns 1 or 0. Confirm on the stack that it writes nothing: `LastModifiedDateTime` and `InvalidLoginAttempts` are unchanged.
- `src/OcuDocket/Ops/DemoSetting.cls` -- READ-ONLY.
  - The installer randomizes every account except `CSPSystem`, the shared account `demo`, the service account and the local account.
  - `LiftRule` (L44) lets the stack test change a password.
  - So under the demo setting `CSPSystem` keeps its shipped password, which makes it the stack test's positive control for the value read (E-119).
- `src/OcuDocket/Core/Config.cls` L217-228 -- READ-ONLY. `installEnded` is `Clock.Now()` ($ZTimeStamp, UTC). It is the installer's last step, after `DemoSetting.Secure` (`Installer.cls` L132-134).
  - A restore copies the whole durable folder (AD-12), so it brings back the install's passwords and rule. Measure this on the stack.
- `demo/tests/overlay.sh` -- reuse `overlay_prepare`/`up`/`configure`/`start`/`wait_proxy`/`open_gate`/`overlay_teardown`, and `$dir`, `$base`, `$gate_password`. Sibling: `demo/tests/stack.test.sh` (stack start L46-49, exposure call L105, browser copy and run L167-178).
- `demo/tests/release.test.sh` -- NEW, with parts `shipped` and `demo`.
- `demo/tests/browser/broker-query.spec.mjs` -- NEW (DW-74). `playwright.config.mjs` picks it with `OCD_DEMO_SPEC`. The spec reads `OCD_DEMO_PROXY_URL` and `DEMO_GATE_PASSWORD`, signs in with "Enter the demo", opens the viewer, and writes its outcome to `OCD_DEMO_OUTCOME`.
  - Read `%DeepSee.Component.pivotTable`, `%DeepSee.UserPortal.DashboardViewer` and the viewer's widget classes in irislib to find where an MDX text set in the browser reaches the server.
  - The only dashboard is `Ens/Analytics/ActivityVolumeAndDuration.dashboard` (E-200). The SC cubes are in `SC.Core.Analytics.Cube`.
  - Time-box: 45 minutes of probing. After that the outcome is `no-route`, listing what was tried.
- `ci/tests/demo-release-test.test.sh` -- NEW, tier 1.
  - Rule 2 sibling: the stand-in door of `ci/tests/demo-outside-check.test.sh` (the `harness.py` heredoc, `ThreadingHTTPServer` at L152). The new door must check credentials per case (accounts, Basic, cookies, the change body), so it is a new harness of the same shape. Give that reason in the commit.
  - `accounts-check.sh` runs against a fake `docker` on `PATH`, modeled on the fake of `ci/tests/demo-host-check.test.sh` (L77-140).
- `ci/tests/demo-files.test.sh` -- shared pins: the `bash -n` list (L301), the python-file checks (L547-549), the exposure open-door count (L675-676), which counts the heredoc rows only, the matrix list (around L680-723), and the addendum rows (after L584).
- `ci/tests/addendum.test.sh` -- read-only; section 3 is not pinned on the line this story changes.
- `addendum.md` -- add a section after "The outside check (Story 18.6, ...)" (L305-315), rows E-228 to E-230. In section 3, amend the line "A default sign-in against each account the image ships. ..." (L321).

## Tasks & Acceptance

**Execution:**
- `demo/check-exposure.sh` -- `--more <file>`, the new password rows, the header. Add a Caddyfile fix if a row passes. -- AC 3, AC 5.
- `demo/release-paths.txt` -- Generate it from irislib names as specified, with a header comment saying what the rows are and how they were made. -- AC 5.
- `demo/release-test.py` -- Write it as specified under Always. Its docstring gives usage, the inputs (with where the shipped password is defined: the platform's security advisor, `%CSP.UI.System.SecurityAdvisorPane`, method `GetUserRecommendations`), the checks, the attempt ids, the exit codes and "run before the gate is turned off". -- AC 1, 3, 5, 6.
- `demo/accounts-check.sh` -- Write it as specified. -- AC 2.
- `ci/tests/demo-release-test.test.sh` -- One case per matrix row from "All refused" to "Host: unreadable".
  - Every name is tried on every attempt id; the door logs the requests.
  - Every POST carries `Origin`.
  - No password appears in a URL.
  - No output holds the gate password, the shared password, the shipped value, the door's recorded N, or a token.
  - `--more demo/release-paths.txt` is passed to the exposure command.
  - The accounts-check session text holds no `Set ^`, `Kill`, `Modify`, `%Save` or `Delete`.
  - Usage errors exit 2.
  - -- AC 1-3, 6.
- `demo/tests/release.test.sh` -- Part `shipped` (stack `demo187s`, demo setting off, read-only after the install):
  - Read the value from the advisor's source in the instance.
  - The accounts minus `sam` and `ocudocket_service` must equal the script's tuple.
  - Print one `SHIPPED <name>=<0|1> ...` line from `CheckPassword`. CSPSystem must be 1. `CheckPassword` must change neither `LastModifiedDateTime` nor `InvalidLoginAttempts`.
  - No quoted literal equal to the value may appear in tracked files under `demo/` or in `ci/tests/demo-*.test.sh`.
  - -- AC 1 (the list and the password measured, never guessed).
- `demo/tests/release.test.sh` -- Part `demo` (stack `demo187`, overlay, `OCUDOCKET_DEMO=1`):
  - The value is read again, and `CheckPassword(CSPSystem)` is 1.
  - The accounts must equal the tuple plus `demo` and `ocudocket_service`.
  - `release-test.py --insecure $base` exits 0 with six PASS.
  - `accounts-check.sh` in `$dir` exits 0.
  - Then lift the rule and give `Admin` the shipped value (session over stdin). `release-test.py` must exit 1 with `FAIL shipped-sign-in Admin`, and `accounts-check.sh` must exit 1 naming `Admin`.
  - Run `./reset.sh`. `accounts-check.sh` exits 0 and Admin's JSON login answers 401 again.
  - `broker-query.spec.mjs` prints one `DW74` line.
  - `no_secret` holds on every output. One `RELEASE` line gives the release test's seconds and request count. Teardown leaves nothing.
  - -- AC 1-3, 5 on a real instance (Integration AC), DW-74.
- `ci/tests/demo-files.test.sh` -- Pins:
  - `bash -n`, parse and modes of the new files;
  - `release-paths.txt`: at least one row per `EnsPortal` class in irislib when irislib is present (else a minimum count recorded at implementation), the Analyzer and Architect rows, and no row matching a passed pattern;
  - `check-exposure.sh` documents `--more`;
  - none of the six new files contains "blocked", "weak", "vulnerab", "exploit" or "attack" (any case);
  - the addendum rows E-228 to E-230 and the amended section 3 line.
  - -- AC 4, static pins.
- `addendum.md` -- Add the section "The release test (Story 18.7, YYYY-MM-DD)" with three rows naming Story 18.7, and no password written:
  - E-228: the image's accounts and the shipped password measured on stacks (the names, the per-account `CheckPassword` bits, CSPSystem kept under the demo setting, `CheckPassword` reading only);
  - E-229: the release test locally (attempt ids, statuses seen per id, request count, seconds, the rows of `release-paths.txt`, any Caddyfile fix);
  - E-230: `accounts-check.sh` and the restore's effect on passwords, plus DW-74's outcome. If it ran, E-64's form: "tested <date>; the details are kept outside this repository".
  - Amend the section 3 line to: "A default sign-in against each account the image ships, and its password change: measured on local stacks (E-228 to E-230); the live run pending the lead's smoke."
  - -- AC 1-3.

**Acceptance Criteria:**
- AC 1. Given the demo is up behind the proxy, when `release-test.py` runs from outside, then every account the image ships, with its shipped password, is refused every sign-in attempt and every password-change attempt on `/ocudocket/`, `/ocudocket/api` and the viewer's paths. The same run's control proves that a sign-in can be seen.
- AC 2. Given the demo's host, when `demo/accounts-check.sh` runs there, reading only, then it passes only when no account's password changed after `installEnded`.
- AC 3. Given the shared account, when a visitor tries to change its password, then the change is refused and the shared password still signs in. The password-change pages answer 404 from the proxy in every listed encoding and letter case.
- AC 4. Given the committed files, when their code, comments, test names and messages are read, then they state only what is checked, call no shipped account "blocked", explain no weakness, and hold no shipped password.
- AC 5. Given the demo, when the test asks, signed in as the shared account and not, for every EnsPortal page, the IRIS BI tool pages (Analyzer, Architect) and `/csp/sys` paths, then each answers 404 from the proxy, while the user portal and the dashboard viewer still open for the shared account.
- AC 6. Given the release procedure (Epic 30), when a release is prepared, then `release-test.py` and `accounts-check.sh` run against the new volume and exit 0 before the gate is turned off. Any failure exits 1.
- DW-74. Given the shared account on a local demo stack, when a query that is not a dashboard's is sent through the viewer's broker via the proxy, then the outcome is recorded (`DW74` line, E-230), and if it runs the stage adds a `deferred:` item for the lead to escalate.

### Review Findings

Code review 2026-12-04 (first review; tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, all completed). 50 raw rows, 21 entries after grouping (high 0, medium 5, low 16), 12 rejected. Each entry: severity, fix-risk, footprint, spec-status.

- [x] [Review][Patch] An answer that judges nothing counted as a refusal: a 5xx after the client's tries (the instance down, starting fresh, or the dashboards-busy page) passed every sign-in kind and the change attempts, so a run could pass without the instance judging anything [demo/release-test.py `ask`] — medium, fix-risk low (one filter, fail-closed at every caller), in-story, spec-clear (the matrix's "never a vacuous pass"). Fixed: `ask` returns no answer for a 5xx, which every caller treats as a FAIL; two tier-1 cases (busy viewer, 502 to the change attempts). Sources: edge-case-hunter, code review.
- [x] [Review][Patch] Four password-row pins could not tell the two pages apart (mixed case, encoded letter, double-encoded letter, encoded dot), so either page's row satisfied both [ci/tests/demo-files.test.sh, password-row loop] — medium, fix-risk low, in-story, spec-clear. Fixed: each regex names its page. Sources: verification-gap (demonstrated), blind-hunter, edge-case-hunter.
- [x] [Review][Patch] The stack test's "CheckPassword writes nothing" compared the record with itself: the second `Exists` returned the object still open, so a stored write could not show, and E-228 rested on it [demo/tests/release.test.sh `bits`] — medium, fix-risk low, in-story, spec-clear. Fixed: the record is closed after the call and read again; `release.test.sh shipped` passed, and a write in place of nothing turned it red; E-228 updated. Sources: blind-hunter, edge-case-hunter.
- [x] [Review][Patch] The `--more` usage pin passed without the readability guard (any non-zero exit counted) [ci/tests/demo-files.test.sh] — low, fix-risk low, in-story. Fixed: both calls must exit 2. Source: verification-gap (demonstrated).
- [x] [Review][Patch] `accounts-check.sh`'s header listed four outputs (it prints a fifth, an account with no password time) and said the working folder matters (it does not) [demo/accounts-check.sh header] — low, fix-risk low, in-story. Fixed. Sources: acceptance-auditor, blind-hunter.
- [x] [Review][Patch] `accounts-check.sh` took its Compose target from the caller's environment, where `host-check.sh`, `deploy-host.sh` and `ci/stack.sh` drop `COMPOSE_FILE`, `COMPOSE_PROJECT_NAME`, `DEMO_VOLUME` and `OCUDOCKET_WEB_PORT` [demo/accounts-check.sh] — low, fix-risk low, in-story. Fixed: the same `unset`, and a tier-1 case. Sources: edge-case-hunter, code review.
- [x] [Review][Patch] `RES done` printed on its own line, so a runtime error inside the account loop still ended in a PASS for the accounts read before it [demo/accounts-check.sh `sys_text`] — low, fix-risk low, in-story. Fixed: it prints on the loop's line. Source: edge-case-hunter.
- [x] [Review][Patch] The "host's clock decides nothing" case repeated the first case with the same inputs [ci/tests/demo-release-test.test.sh] — low, fix-risk low, in-story. Fixed: the fake `date` records a call, and the script is checked for no shell clock. Sources: verification-gap, edge-case-hunter.
- [x] [Review][Patch] The read-only pin on the session texts was case-sensitive and missed short forms (`s ^`, `k`, `$h`) [ci/tests/demo-release-test.test.sh] — low, fix-risk low, in-story. Fixed. Source: edge-case-hunter.
- [x] [Review][Patch] `PASS gate` printed no count, against "`PASS <check> <count>`" [demo/release-test.py `run`] — low, fix-risk low, in-story. Fixed: `PASS gate 1`. Source: acceptance-auditor.
- [x] [Review][Patch] `release-paths.txt`'s header contradicted its rows (the leading-% rule, and the `/csp/sys/` rows' packages) [demo/release-paths.txt header] — low, fix-risk low, in-story. Fixed. Sources: acceptance-auditor, blind-hunter.
- [x] [Review][Patch] The 21 `/csp/sc/` rows spelled `%25` were refused by the proxy's `%` rule before its allow-list is asked, so they could not show an allow-list that grows (Story 18.8 re-runs this sweep for that) [demo/release-paths.txt] — low, fix-risk low (data only; same 327 rows and 1,491 probes on a fresh stack), in-story. Fixed: spelled `_`, and a pin. Source: blind-hunter.
- [x] [Review][Patch] The `release-paths.txt` count pins counted the `/csp/sys/bi/` row toward the `%DeepSee.UI` classes (88 against 87) [ci/tests/demo-files.test.sh] — low, fix-risk low, in-story. Fixed: counts are taken under `/csp/sc/` only (a name-by-name comparison was not added: today's names match exactly). Sources: acceptance-auditor, blind-hunter, edge-case-hunter.
- [x] [Review][Patch] The run with the rule lifted did not assert "nothing else", which E-229 claims, and E-229 did not say what it shows about the change attempts [demo/tests/release.test.sh; addendum E-229] — low, fix-risk low, in-story. Fixed: `failed=1` is asserted; E-229 says the three change attempts that reach the instance do not act on the platform's password-change form. Source: blind-hunter.
- [x] [Review][Patch] `no_secret` in the `shipped` part fed empty patterns to `grep -Fw` (gate values are empty there), which GNU grep can match [demo/tests/release.test.sh `no_secret`] — low, fix-risk low, in-story. Fixed. Source: edge-case-hunter.
- [x] [Review][Patch] Two test comments carried a history marker ("QA (Story 18.7)"), against Rule 14 [ci/tests/demo-files.test.sh] — low, fix-risk low, in-story. Fixed. Source: code review.
- [x] [Review][Defer] DW-74: the probe's `no-route` is inconclusive. Its second step cannot build its table (the call it uses makes components of another namespace only), and the first step's result is not weighed, so the outcome could never be `runs`; E-230 said "no query ran" [demo/tests/browser/broker-query.spec.mjs; addendum E-230] — medium, fix-risk high (a conclusive probe needs iterative work on real stacks, and a probe that works must not sit in the public tree, which the spec's committed location would require; a fix, if needed, is inside the instance), in-story/out-of-footprint fix, spec-clear — deferred: E-230 reworded to the outcome only and a section 3 line added; DW-74 `escalated owner=burndown` for the owner. Sources: acceptance-auditor, blind-hunter, edge-case-hunter, verification-gap.
- [x] [Review][Defer] A wrong `DEMO_SHIPPED_PASSWORD` cannot be told from a refusal: no account that keeps the value signs in through the proxy, so there is no outside control [demo/release-test.py `main`] — medium, fix-risk med, in-story, spec-bound (R1: the input is the environment only) — deferred: DW-142 `by-design`, with the recommendation that the smoke checks the value on the host first. Source: edge-case-hunter.
- [x] [Review][Defer] The control's sessions (the login's dashboard session, the Basic sessions of `viewer-basic` and `svg-basic`) stay open after the run; whether they hold license units then is not measured (inference) [demo/release-test.py `run_control`] — low, fix-risk med, in-epic — deferred: occurrence on DW-97 (routed to Story 18.8, the license measurement). Sources: acceptance-auditor, code review.
- [x] [Review][Defer] `release.test.sh` defines its own `session()` helper, a near-copy of `host-check.test.sh`'s, with no stated reason (Rule 2) [demo/tests/release.test.sh] — low, fix-risk low, in-epic — deferred: DW-141 `wontfix-accepted`, reopen_if a third stack test defines it. Source: code review.
- [x] [Review][Defer] The docstring's pointer to where the platform defines the shipped password, and E-228's per-account `CheckPassword` bits with CSPSystem kept under the demo setting [demo/release-test.py docstring; addendum E-228] — low, in-story, spec-bound (the Tasks require both; R1-R4 kept them) — deferred: DW-143 `by-design`. Sources: blind-hunter, acceptance-auditor, the lead's note.

**Rejected:**
- A change that takes on the shared account (or CSPSystem) breaks the demo until a restore — by-design: spec veto item 3 (R3); the run fails (`shared-change`), and `accounts-check.sh` names any changed account.
- A base address with an empty user name in its user-info passes the check — low: an operator-typed address, and the spec ties the check to `outside-check.py`'s `main` (read-only here).
- `--more` with an empty, comment-only or directory file asks the base list only — low: only the committed, pinned file is passed; the fix adds a guard.
- The tier-1 "no answer" case assumes nothing listens on 127.0.0.1:9 — low, theoretical: it would be real only if an HTTP service answered there; the exit-2 assertion took port 1 out of the guarded path.
- The new password-page forms use one spelling of the leading `%` per prefix — low: the password-page refusal matches the page name anywhere in the decoded path in any case, and the `%` rule refuses any decoded `%`, so the spelling cannot change the outcome.
- The cookie rule has no real-stack positive control — low: the control's Home and viewer steps replay the login's cookies through the same path (`ask` with cookies, `page_open`) on the real stack.
- The change attempts' answers are not judged, and there is no form sign-in kind on the API — low, theoretical: a form sign-in and Basic check the same password on the same account; real only if an account took one and refused the other.
- 27 of the 99 counted attempts have no control — by-design: only kinds measured to sign the shared account in join the control.
- `shipped-change`'s instance part cannot fail on a real stack — by-design: a control would need the page the proxy hides; E-229 now states what the run with the rule lifted shows.
- Platform pages under `/ocudocket/` and `/ocudocket/api/` are not asked — false: both applications send every path to OcuDocket's dispatch classes (`module.xml`, `ServeFiles` 0; E-10).
- The shipped-value scan covers `demo/` and `ci/tests/demo-*.test.sh` only — by-design: the spec's Tasks name that scope.
- The gate cookie on `curl` command lines and the gate password in a failure-path `grep` in `release.test.sh` — low, theoretical: secrets of a throwaway local stack, as in the sibling stack tests.

## Spec Change Log

- 2026-12-04, lead spec gate: rulings R1-R5 added at the end of Design Notes.

## Review Triage Log

### 2026-12-03 — Review pass
- verdicts: 20 rows (findings of one root cause, across the layers, share a row) — high 0, medium 4, low 14, false 0, maybe-false 2
- findings:
  - `[medium]` `[patch]` shipped-change cannot see a change that took for an account whose JSON login is closed (Admin) — release-test.py `change_attempts` judged only the JSON login; fixed: `api-basic`, `viewer-basic` and `svg-basic` with the new password must be refused too, with three tier-1 cases and a shared-account case.
  - `[medium]` `[patch]` the Home page's query and POST rows had no leak case (the stand-in's leak flags applied to `/ocudocket/` only) — fixed: path-aware flags and two tier-1 cases.
  - `[medium]` `[patch]` the control counted an attempt with no answer as a sign-in — release-test.py `run_control`; fixed: `NO_ANSWER` is a failure of the control.
  - `[low]` `[patch]` an exposure command that exits 0 with no probe line gave `PASS exposure 0` — fixed: FAIL "ran no probes", one tier-1 case.
  - `[low]` `[patch]` broker-query.spec.mjs recorded a thrown nonce call as `refused`, and `runs` counted any digit — fixed: `refused` only when the call was made and the broker answered otherwise, `runs` only when the text changed.
  - `[low]` `[patch]` demo-files pins: the `node` condition on the outcome-line pin, and the `# Needs` range for accounts-check (no such line) — fixed.
  - `[low]` `[patch]` dead code in release-test.py (`SEEN`, the `kind` argument, `Listed.count`, `Door.requests`) — removed.
  - `[low]` `[patch]` no Caddyfile mutation for the new password rows (Rule 19) — recorded in `## Verification` (matcher made case-sensitive, `proxy.test.sh` red, reverted).
  - `[low]` `[reject]` a 5xx or 429 counts as a refusal in the sign-in kinds — the spec's table defines "refused" as not 200; the measured answers are 401 or the sign-in form; the exposure check of the same run asks the same proxy and fails on an outage; a stricter rule would fail on the dashboards-busy page.
  - `[low]` `[reject]` text names the advisor method and lists CheckPassword per account (Blind Hunter, the first intent audit) — the spec requires the docstring pointer and E-228's per-account bits, and the lead ruled the four veto items kept (R1-R4); reported to the lead as a residual note.
  - `[low]` `[reject]` the cookie rule is positively exercised for `broker-form` only — the code has no per-kind branch (one `in_the_door` for every id); a narrowing of it is not a plausible regression.
  - `[low]` `[reject]` `--more` rows with leading whitespace or CRLF, an empty rows file, `-r` on a directory — only the committed `release-paths.txt` is passed, and it is pinned.
  - `[low]` `[reject]` accounts-check: empty `PasswordChangedDateTime` is a FAIL, a subset of accounts, the same-second change — a FAIL is loud at smoke; the same-second rule is the spec's.
  - `[low]` `[reject]` `shipped-change`/`shared-change` have no real-stack positive control — the instance's own change page is refused at the proxy (exposure rows), and the passed paths do not process the body; a control would need the page the proxy hides.
  - `[low]` `[reject]` `release.test.sh` robustness: RELEASE line when one log read is empty, `no_secret` with empty patterns, `wait_proxy` after the reset, the usage case's secrets list, row-count pins, `PASS gate` with no count, the spec's own stale Auto Run Result — hypothetical or cosmetic; every stack run passed.
  - `[low]` `[reject]` addendum section 3 should say how narrow DW-74 was — E-230 states what was tried and that no query ran.
  - `[low]` `[reject]` `api-login` token is not signed out when a shipped account gets in — a failing run only; the next restore clears it.
  - `[medium]` `[reject]` intent audit: the readings and surfaces (the live demo is the lead's smoke; the stand-in carries the per-kind detection) — descriptive, no defect; the real-stack Admin case shows `viewer-basic` and `svg-basic`.
  - `[maybe-false]` `[reject]` `lockout` dependency of the run on the wrong-password limit — spec veto item 3 records it (limit 0 under the demo setting); would be low.
  - `[maybe-false]` `[reject]` DW-74 `no-route` is thin evidence — recorded as a measurement with its caveat in E-230 and in this report.

## Design Notes

**Governing ADs:**
- AD-24: the release test from outside on every passed path, the host check that reads only, `demo/` only and setting nothing in the instance, and the allow-list.
- AD-16: the shared account's change is refused; the rule and the random passwords are the installer's; CSPSystem is left as shipped (E-62).
- AD-12: a restore copies the whole durable folder.
- AD-22 and AD-23: the tiers, and stacks only through `ci/stack.sh`.

No AC contradicts an AD's Rule.

**Decided in-stage:**
- **One test, three parts.** The account probes are new (Python, one process, secrets only in memory). The page sweep extends `check-exposure.sh` (`--more` keeps the deploy's check at its current size). The host read is a separate script. The lead runs that script over ssh, as the lead directed. `deploy.sh` is not changed.
- **Refusal is decided by what an attempt gains, not by one status code.** The cookie rule covers the sign-in group: a cookie set on one path could open another (E-120). The control keeps the test from passing when it can see nothing (Rule 19).
- **Passwords go in bodies or the `Authorization` header only**, which the proxy's log filter drops. Query rows use placeholders, because the proxy refuses them by key name.
- **`installEnded` is the reference for "since the install"** (the installer's last step, the same UTC clock as `PasswordChangedDateTime`). The check covers every account of the instance, a superset of the shipped nine, so the shared and service accounts are included. A restore brings back the install's passwords (AD-12), so the check reads the current state. Run it before any restore that follows the release test.
- **DW-74 is a measurement, not a check of the release test.** A free query that runs would otherwise fail every release until a change inside the instance that this epic does not own. The committed record uses E-64's form, and the details go to the lead in the stage's report.
- **Any FAIL on the real stack that comes from the instance's settings** (for example a shipped account that the platform signs in on a viewer path) is a `## Clarification Needed` for the lead: it is installer work in another epic. A gap in the proxy is fixed in `demo/caddy/Caddyfile` here (lesson 3, AD-24).

**Ledger inbox:** DW-74 is addressed by the matrix row "DW-74", the `demo` part's `broker-query.spec.mjs`, E-230 and the AC "DW-74".

**Rule 2:**
- `release-test.py` imports `outside-check.py`'s `Client`, `Answer`, `open_gate` and `whole_seconds` by path.
- The page sweep extends `check-exposure.sh`.
- `release.test.sh` sources `overlay.sh`, like `stack.test.sh`. It is a new file because it changes passwords and restores on its own stack.
- The two short helper copies (`dc`, `session`) and the new tier-1 harness carry their reasons in the Code Map.

**Veto-window items (the spec proceeds on the working default):**
1. **How the shipped password is handled.** Working default: never committed. The release test reads it from `DEMO_SHIPPED_PASSWORD`, which it never prints. The stack tests read it at run time from the instance under test, from the platform's own definition (the security advisor's check), and prove it with `CheckPassword` on CSPSystem and, in the `shipped` part, on the other accounts. The lead supplies it at smoke from that same product source. Rejected alternatives:
   - (a) A committed literal (simplest, but it reads as a list of default credentials).
   - (b) Reading it from a fresh container of the image inside the release test. This starts an instance outside `ci/stack.sh` (AD-23) and needs Docker on the runner.
2. **The account names are committed** (the nine of E-119, names only, pinned against the image on each stack run).
3. **Security posture of the live run.** Against the live demo, the test really attempts to change the password of the shared account and of every shipped account. It sends the shipped password from outside about 200 times, which adds audit entries; the wrong-password limit is 0, so nothing locks out. A change that took would break the demo until the next restore. The test would then fail, and the lead runs `./reset.sh` on the host.
4. **Public text.** The output words of the two scripts, the header of `release-paths.txt`, and the DW-74 record form above.

**Lead's smoke (live; the stages never contact it):**
1. `bash demo/deploy.sh --config <file> up`. This is the update path, and it carries the `demo/` changes.
2. From a workstation: `DEMO_GATE_PASSWORD=<from the host> DEMO_SHIPPED_PASSWORD=<from the product source above> python3 -I demo/release-test.py https://demo.ocudocket.com`. Expect six PASS and `failed=0`.
3. `ssh <host> 'cd ~/<dir> && bash demo/accounts-check.sh'`. Expect PASS.
4. Record the result as E-231, and note in section 3's line that the live run was measured.

Epic 30 repeats steps 2 and 3 against the new volume before the gate is turned off.

**Integration ACs, Consumed-by / Consumes:**
- Consumes: `outside-check.py` (18.6), `check-exposure.sh` and the Caddyfile (18.1), `overlay.sh`, the installer's demo setting and `installEnded` (Epic 1).
- Integration AC: `release-test.py` and `accounts-check.sh` (consumers) run against a real demo stack through the real proxy. They pass, and they fail when a shipped account is given its shipped password (`release.test.sh demo`).
- Consumed-by: Epic 30's release procedure (both scripts before the gate is turned off), and Story 18.8, which re-runs `check-exposure.sh` if the viewer allow-list changes.

**Lead rulings at the spec gate (2026-12-04, unattended, policy 7fb552c):**
- R1-R4 (veto, U-58): the four veto-window items listed above are kept as the working defaults (the shipped password only from the environment or the platform at run time; the nine names committed; the live attempts; the public text and the DW-74 record form).
- R5 (decide): if any shipped account is let in by the instance, the implement stage raises `## Clarification Needed` (installer work in another epic), as planned.

## Verification

**Commands:**
- `(loop) bash ci/tests/demo-release-test.test.sh` -- expected: all PASS, exit 0
- `(loop) bash ci/tests/demo-files.test.sh` -- expected: all PASS, exit 0
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/release.test.sh demo` (timeout 600000) -- expected: all PASS, one `RELEASE` and one `DW74` line, no `demo187` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/release.test.sh shipped` (timeout 600000) -- expected: all PASS, one `SHIPPED` line, no `demo187s` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/proxy.test.sh` (timeout 600000) -- expected: all PASS (`check-exposure.sh` against the stand-ins), no `ocd-epic18-proxy-*` left
- `(once) TMPDIR="$SCRATCH" bash demo/tests/stack.test.sh` (timeout 600000) -- expected: all PASS, no `demo181` left
- `(once) bash ci/tests/demo-outside-check.test.sh` -- expected: all PASS (`outside-check.py` unchanged)
- `(once) bash ci/tests/addendum.test.sh` -- expected: all PASS
- `(once) bash ci/static-checks.sh` -- expected: exit 0
- `(once) for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null || echo "FAIL $t"; done` (timeout 600000) -- expected: no FAIL line
- `(once) for t in ci/tests/[n-z]*.test.sh; do bash "$t" >/dev/null || echo "FAIL $t"; done` (timeout 600000) -- expected: no FAIL line

`$SCRATCH` is the session scratchpad. Run one stack test per call. Nothing contacts the live demo. Nothing runs on slot B, apart from reads.

**Shared surfaces:**
- `check-exposure.sh`'s list: the open-door count `rows * 3 + 1`, and the matrix list in `demo-files.test.sh`;
- the `demo/tests/browser/` folder (`stack.test.sh` copies every `*.spec.mjs`);
- the `ci/tests/*.test.sh` glob (one more file);
- the addendum's rows and section 3;
- `demo/caddy/Caddyfile`, if a refusal is added (`proxy.test.sh`).

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Throwaway environments:** the `ci/stack.sh` stacks `demo187`, `demo187s` and `demo181`, and the projects `ocd-epic18-proxy-*`. Each is started and removed by its own test. The password change and the restore in the `demo` part happen only on `demo187`.

**Planned mutations (Rule 19, one per AC; the implement stage observes and records each):**
- AC 1: the stand-in accepts `Admin` on `api-basic` -> tier-1 red. The cookie rule removed -> tier-1 "Cookie opens a door" red. Real stack: Admin given the shipped value -> `release.test.sh demo` red. The control forced to PASS -> tier-1 "No control" red.
- AC 2: the `>` comparison inverted or dropped in `accounts-check.sh` -> tier-1 "Host: a change" red; real Admin change -> red.
- AC 3: the stand-in accepts N for the shared account -> tier-1 "Shared change" red. A new password row removed from the list -> the `demo-files.test.sh` matrix pin red.
- AC 4: "blocked" added to a comment of `release-test.py` -> `demo-files.test.sh` red.
- AC 5: `--more` dropped from the exposure call -> tier-1 pin red. The door answers 200 for an EnsPortal row -> `check-exposure.sh` open-door case red.
- AC 6: the exit status forced to 0 -> tier-1 "A shipped account gets in" exit-code row red.

**Mutations observed (Rule 19; each applied with a `cp` backup, observed red, and reverted so the tree was byte-identical):**
- mutation: AC 1, `release-test.py` api-basic refusal test changed to `status == 999` -> `demo-release-test.test.sh` red (81 FAIL lines: the control no longer sees `api-basic` sign the shared account in, and every case after it).
- mutation: AC 1, cookie rule disabled (`if False and cookies:`) -> the two "a cookie that broker-form sets opens the status / Home" cases red.
- mutation: AC 1, control forced to pass (`if False:` for the control failure) -> the "shared login is refused" and "Home asks for a password" cases red.
- mutation: AC 1, real stack: `Admin` given the shipped value (the rule lifted) -> `release-test.py` exits 1 with `FAIL shipped-sign-in Admin viewer-basic` and `Admin svg-basic`, and `accounts-check.sh` exits 1 naming `Admin` (`release.test.sh demo`, both cases pass because they expect the failure).
- mutation: AC 2, `accounts-check.sh` comparison inverted (`-gt` to `-lt`) -> the "nothing changed", "a change" and "every account named" cases red (6 FAIL lines).
- mutation: AC 3, the check that the new password does not sign in removed (`elif False:`) -> the "shipped account's new password signs in" and "shared account's new password signs in" cases red.
- mutation: AC 3, the new row `GET /csp/sc/%25CSP.PasswordChange.CLS` removed from `check-exposure.sh`'s list -> the `demo-files.test.sh` matrix pin red ("does not ask ... in each of the three states").
- mutation: AC 4, the word "blocked" added to a comment of `release-test.py` -> `demo-files.test.sh` red ("holds a word the public text does not use").
- mutation: AC 5, `--more` dropped from the exposure call -> the tier-1 pins red (3 FAIL lines); the file's rows removed from the probe loop of `check-exposure.sh` (`$extra_rows` line removed) -> the `demo-files.test.sh` open-door `--more` cases red (505 FAIL lines against 1,486 expected).
- mutation: AC 6, `release-test.py` exit status forced to 0 -> the "a shipped account gets in" exit-code cases red (53 FAIL lines).

- mutation: AC 1 and AC 3, the new password's basic-kind attempts removed from `change_attempts` (`for kind in ():`) -> the "a change that takes is seen where the JSON login cannot see it" cases (api-basic, viewer-basic, svg-basic) and "the shared account's new password signs in on the Home page" red.
- mutation: AC 1 and AC 5, the proxy-refusal test skipped for the Home page's query and POST rows (`and not kind.startswith("viewer")`) -> the two "a Home page row answered without the proxy's refusal" cases red.
- mutation: AC 3, the Caddyfile's password-page matcher made case-sensitive (`(?i)` removed) -> `proxy.test.sh` red (22 FAIL lines, among them `GET /ocudocket/_CSP.PasswordChange.cls` answered 200 and the upper-case row).

**QA (files changed, no new file):** `ci/tests/demo-release-test.test.sh` (QA: +3 cases, 76 PASS: the control fails when the dashboard viewer asks for a password while Home opens, when the shared account's Basic status call is refused, and when an attempt kind in the control does not sign the shared account in); `ci/tests/demo-files.test.sh` (QA: +3 pins: every password-change form of the spec for both pages under `/csp/sc/`, `/ocudocket/` and `/ocudocket/api/`; the 64 KB POST body; a row for each `%DeepSee.UserPortal` class but Home and DashboardViewer).
- mutation (QA): AC 3, the row `GET /ocudocket/api/_CSP.UI.Portal.Dialog.ChangePassword.cls;x` removed from `check-exposure.sh` -> `demo-files.test.sh` red ("lacks password-change rows: ... path-parameter").
- mutation (QA): AC 5, the row `GET /csp/sc/_DeepSee.UserPortal.Workflow.zen` removed from `release-paths.txt` -> `demo-files.test.sh` red ("14 %DeepSee.UserPortal rows, fewer than 15").
- mutation (QA): AC 1, the control's dashboard-viewer step disabled in `release-test.py` -> `demo-release-test.test.sh` red (the viewer-asks case). The control's status step disabled -> the status-refused case red.
- mutation (code review): AC 1, `ask` in `release-test.py` made to return 5xx answers again -> `demo-release-test.test.sh` red ("a busy page (503) on a shipped account's viewer-basic is no refusal" and "a 502 to the change attempts", both runs exiting 0).
- mutation (code review): AC 3, the only dialog row in mixed case under `/ocudocket/` and the only dialog row with an encoded letter under `/ocudocket/api/` removed from `check-exposure.sh` -> `demo-files.test.sh` red, naming both; in another run, both PasswordChange encoded-dot rows under `/ocudocket/` and the double-encoded row under `/ocudocket/api/` removed -> red, naming both.
- mutation (code review): AC 5, the `--more` readability guard removed from `check-exposure.sh` -> `demo-files.test.sh` red ("a bad --more exited 2 and 1, not 2"); one `/csp/sc/` row of `release-paths.txt` spelled `%25` again -> the spelling pin red.
- mutation (code review): AC 2, the Compose `unset` removed from `accounts-check.sh` -> the tier-1 Compose-settings case red; a `date` call added -> the clock case red; `k u` added to the `%SYS` session text -> the read-only session pin red.
- mutation (code review): the stack test's `CheckPassword` read check, a `Modify` of each account's `Comment` between the two reads -> `release.test.sh shipped` red ("CheckPassword changed a record").
- DW-74: a measurement; its pin (an outcome line is written) passes for every outcome by design, and the probe cannot report `runs` (escalated, DW-74), so no mutation line is recorded for it.

**Measured:** the DW-74 probe ended `DW74 no-route`, so no `deferred:` item was added. The viewer's server method that makes a nonce for a query text answered 200 through the broker for the shared account: it stores the text and runs nothing; a query table could not be made in the page.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `demo/release-test.py` (six checks, eleven sign-in attempt ids, change attempts, the exposure sweep), `demo/accounts-check.sh` (reads only), `--more` and 64 new password-page rows in `demo/check-exposure.sh`, `demo/release-paths.txt` (327 rows), the stack test `demo/tests/release.test.sh` (parts `shipped` and `demo`), the DW-74 probe `demo/tests/browser/broker-query.spec.mjs`, the tier-1 test `ci/tests/demo-release-test.test.sh` (73 cases), pins in `ci/tests/demo-files.test.sh`, and addendum rows E-228 to E-230 with the amended section 3 line. No Caddyfile change was needed: every new row answered 404 refused. No shipped account got in on a local stack, and no instance setting needed a clarification.

**Files changed.**
- `demo/release-test.py`, `demo/accounts-check.sh`, `demo/release-paths.txt`: new (the first and second executable).
- `demo/check-exposure.sh`: `--more <file>`, a `HEAD` probe, 64 password-page rows.
- `demo/tests/release.test.sh`, `demo/tests/browser/broker-query.spec.mjs`: new.
- `ci/tests/demo-release-test.test.sh`: new (outside `demo/`); `ci/tests/demo-files.test.sh`: pins.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md`: section "The release test (Story 18.7)", E-228 to E-230, section 3 line.

**Review.** Four layers (blind hunter, edge-case hunter, verification-gap, intent alignment). 20 grouped rows: patched 8 (medium 3: the change check seen only by the JSON login, the Home page's leak cases, the control counting no answer as a sign-in; low 5: the zero-probe exposure pass, the DW-74 outcome labels, two test pins, dead code, the Caddyfile mutation line), deferred 0, rejected 12 with their reasons in the triage log (none high).

**Follow-up review recommended:** true. Three mediums were patched, and the new basic-kind check after a change is proven on the stand-in and on one real-stack run, but not on a live instance.

**Verification.** `demo-release-test` 73 PASS, `demo-files` 539 PASS, `proxy.test.sh` 643 PASS, `release.test.sh shipped` 11 PASS (one `SHIPPED` line), `release.test.sh demo` 19 PASS (`RELEASE seconds=35 requests=1766`, `DW74 no-route`), `stack.test.sh` 30 PASS, `demo-outside-check`, `addendum`, `static-checks.sh` and both `ci/tests` loops green. No `demo187`, `demo187s`, `demo181` or `ocd-epic18-*` container remains. 13 mutations observed red and reverted (see Verification).

**Residual risks.**
- The live run is the lead's smoke; the exposure sweep asks about 1,490 probes, so it takes a few minutes, and `deploy.sh`'s own exposure check grows with the 64 new rows.
- The docstring and E-228 name the platform's advisor method and list `CheckPassword` per account, as the spec requires (R1-R4); the lead may want to reread that public text.
- DW-74 ended `no-route` on a thin probe (the nonce call answered 200 through the broker; no query table could be made in the page); no `deferred:` item was added.
