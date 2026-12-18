# Verification review of the 2026-11-30 update: ARCHITECTURE-SPINE.md (OcuDocket)

- **Reviewed:** `ARCHITECTURE-SPINE.md` as rewritten on 2026-11-30, and facts E-52 to E-67 in `addendum.md`.
- **Evidence read:** every script and log of spike D (the saved-copy restore) and spike E (the platform's token sign-in), kept outside this repository in `spike-architecture-2026-11-29/spike-d/` and `spike-e/`.
- **Date:** 2026-11-30.
- **Not repeated:** the Stack table and facts E-1 to E-51, which `review-verify.md` checked.

## Verdict

Both spikes are real, ran on the required image (`2026.1-1.7.3`, IRIS 2026.1 Build 234U, per `spike-e/logs/setup.log`), and their logs back the core of both decisions: a restore of the whole durable folder works, and the platform's token sign-in works with no license unit. The update is not yet safe to build from as written:

- Of the 16 new facts, 5 are supported as stated, 8 are supported with a difference, and 3 contain a clause that no log or script shows.
- 2 rules are contrary to the evidence or unsafe as written (High).
- 8 rules go further than what was tested, and the table "Confirm on a running instance before a story relies on it" does not say so (Medium).
- 8 points are about precision and record-keeping (Low).

## How I checked

- I read all 26 logs of spike D with its shell scripts, its before-start command and the one class new to it (the other eight classes are byte-for-byte spike A's). I read all 30 logs of spike E with its scripts and classes. I ran nothing and started no container.
- Spike E's main probes were run twice, on two containers (`t*.log`, then `r-*.log`), with the same results.
- I counted and recomputed every number in E-52 to E-67 from the logs.
- I read the IRIS reference export in `irislib/` and `irissys/` for names only (the token endpoint parameters of `%CSP.REST`; the properties of `Security.Applications` and `Security.System`). No source is quoted here.
- Web search and page fetch were available. Part 4 gives the page used for each public fact.
- One limit: where a log does not explain a number, I say what I infer and mark it as an inference.

## 1. Facts E-52 to E-67

Sources are file names under `spike-d/logs/` (E-52 to E-60) and `spike-e/logs/` (E-61 to E-67), unless a script is named.

| No. | Stated | Found | Source | Verdict |
| --- | --- | --- | --- | --- |
| E-52 | `SC` is one database file, 81 MB. The whole durable folder (338 MB) restored a consistent instance every time, also after an unclean stop. Copying only the `SC` database failed to start after an unclean stop. | The main file is 84,934,656 bytes (81.0 MiB). `SC` also maps two 1 MB databases in sub-folders of the same folder (temporary interoperability data, and secondary data). The copy measured 398 MB at the first capture and 338 MB at the three later ones. 18 restores ran on the whole-folder layout; one followed a kill. The database-only layout stopped with a write-image mismatch and looped 11 times. | `02-T1-files.log`, `03-T1-sizes-mappings.log`, `11-T2-capture.log`, `21-…`, `25-unclean-stop-both-layouts.log`, `30-hook-log-main.txt` | Supported with a difference: "one file" is the main file plus two small ones, and 338 MB is the later size (398 MB at first). The unclean stop is one trial. |
| E-53 | Stop 5.1 s, copy under 0.1 s, API back 7.0 to 7.2 s. A capture while running works, but every later start from it runs crash recovery. | Stop 5.1, 5.1, 5.1 s (5.2 on the other layout). Copy 0.09, 0.07, 0.06 s. API back 7.1, 7.0, 7.0 s (7.2 on the other layout). One restore from the online copy ran: recovery, 8.2 s, and one new event-log error. | `11-…`, `21-…`, `26-T7-two-copies.log`, `27-T2-online-capture.log` | Supported with a difference: "every later start" is one start. |
| E-54 | A restore is a flag, then a restart. API back 5.5 to 7.2 s, in 18 restores. Changed rows back, later issues gone, production running. No flag, no restore. | The reset count reached 18. A time from trigger to API was logged for 13: twelve from a copy made while stopped (5.5, 5.7, 5.7, 5.7, 7.0, 7.0, 7.1, 7.1, 7.2, 7.2, 7.2, 7.2 s) and one from the online copy (8.2 s). The other five were special cases (IRIS already down, started by hand, started after a kill) with 1.9 to 3.3 s or no time. Two more restores on the database-only layout took 6.8 and 7.9 s. The state checks are as stated. | `13-T3-reset1-verify.log`, `14-…`, `15-…`, `21-…` to `28-…`, `30-hook-log-main.txt` | Supported with a difference: the range holds for 12 of the 18, one took 8.2 s, and five were not comparable. |
| E-55 | A press on a restored decision was accepted on the first try 10 of 10. The issue closed 10.8 to 13.5 s after the trigger. | 10 presses, all accepted on try 1: 8 on the whole-folder layout (one from the online copy) and 2 on the database-only layout. Seven closes were logged at 10.9, 10.9, 12.1, 12.2, 12.3, 13.2 and 13.5 s. Three were logged at 54.5, 54.5 and 54.8 s. 10.8 s is when a press call returned, not a close. | `14-T3-three-resets-with-press.log`, `16-…`, `21-…`, `26-…`, `27-…`, `28-…`; `cycle.sh` | Supported with a difference: three logged close times are left out. My inference: they are the script's wait loop running out (150 polls, each about 42 s after the press returned, in an earlier form of the script), and the state printed afterwards shows the issue closed. The log does not say so. |
| E-56 | For 130 s after a restore, from a copy up to 11 minutes old, no issue changed and no new error. | One watch of 130 s on a copy 4.8 minutes old, and one of 125 s (begun 7 s after the restore) on a copy 11 minutes old with records 20 minutes old. Errors stayed at 11. The minute task ran during both. The two daily tasks never ran. | `15-T4-watch-after-restore.log`, `28-T4-late-restore-watch.log` | Supported as stated. |
| E-57 | The before-start command is fatal on one line of standard error or a non-zero exit, and that loops under `always`. The volume's root must belong to uid 51773. The flag goes only after the copy; an interrupted restore completes on the next start. No `rsync`. | Both fatal cases are logged; the container ended as `exited`, `restarts=0`. No log shows a loop caused by the command. The only loop logged is the failed start on the database-only layout, under `unless-stopped`. `setup.sh` sets the owner before the first start; no log shows a start without it. The interrupted restore was simulated by deleting half the live folder by hand. `rsync` appears in no log or script. | `07-T5-hazard-before-hook.log`, `24-…`, `25-…`, `hook/before.sh`, `setup.sh` | Supported in part: the loop under `always`, the "must" on ownership and the missing `rsync` are not in the logs. InterSystems' documentation confirms the ownership rule (part 4). |
| E-58 | A sibling folder kept the copies, the flag, the counter and the log, and IRIS code could read and write there. Users, production settings and classes created after the capture went back. | The folder, the counter, the note written by IRIS code, the user (gone after the restore) and the production setting (5 back to 1) are logged. No log shows a class disappearing. | `24-T5-T6-plain-restart-and-hazards.log`, `31-volume-listing-main.txt` | Supported in part: the class is implied, not shown. |
| E-59 | The instance can restore itself by a flag and a TERM signal to process 1. `unless-stopped` and `always` bring the container back; `on-failure` does not (exit code 0). Stopping IRIS from inside leaves the container running. | All four are logged: four self-restores under `unless-stopped`, one under `always`, one under `on-failure`, one stop from inside. | `21-…`, `22-T5-variant-irisstop.log`, `23-T5-variants-term.log`, `26-…`, `27-…` | Supported as stated. |
| E-60 | Two copies side by side, chosen by the flag, worked; about 1 GB with the live folder. | 338 + 338 + 338 MB. | `26-T7-two-copies.log` | Supported as stated. |
| E-61 | The token sign-in works with web application settings only. POST to `login`, two tokens, no cookie. Refresh replaces both, sign-out refuses both, tokens survive a restart. | All logged, on an application that is not in the sign-in group. "No server session" is a parameter of the dispatch class, not an application setting. The application was created in code. The refresh token is accepted only in the JSON body. One restart. | `setup.log`, `t1.log`, `t3-refresh-signout.log`, `t3b-restart.log`, `r-checks.log`; `mount/scripts/setup.script` | Supported with a difference: one class parameter is needed, and none of it was run on the grouped application the spine uses. |
| E-62 | Every refused case is a bare 401. The header is missing because the gateway's account cannot read the class. Overriding the login step answers 404. | Twelve refused cases, three rounds of 40 parallel calls, and the first calls after a restart: all 401, empty body, no challenge header. The audit rows show the cause. With read access the header appeared on 2 of 40 and 4 of 40 calls. | `t2-platform.log`, `t2b-cspsystem.log`, `t2c-…`, `t2d-clean-processes.log`, `t3b-restart.log` | Supported as stated, on the application outside the sign-in group. |
| E-63 | No license unit. 30 clients on one account, and 20 clients on ten accounts from two addresses, held 0 units. Still answers with all 8 held. | Three load runs of 60 s (30 clients from one address; 15 and 15 from two; 10 and 10 on ten accounts), sampled once a second: 0 units, every call 200. With 8 units held, sign-in, calls and refresh answered. | `t4a-…`, `t4b-…`, `t4c-…`, `t4de-…`, `t4f-idle.log`, `t4g-units-full.log` | Supported as stated. On the grouped application the evidence is three sign-ins (`t7d-page-units.log`). |
| E-64 | A password rule that stopped every attempt. | The rule tested refuses a password change for the accounts on a list. With it on, four attempts on three applications were stopped, for two listed accounts. An administrator's change of a listed account was refused too. | `t5c-t6.log`; `mount/scripts/pwlock-on.script`; three more logs | Supported with a difference: the addendum's wording was wider than what was run. "Every attempt" is four, and the rule covers listed accounts only. |
| E-65 | The limit on wrong passwords set to 0. | With the limit at 0 the owner signed in 14 times out of 14 in one run of 15 s. One refusal with the limit at 0 is logged, on an account that had been refused seconds earlier. | `r-checks.log` and three more logs | Supported with a difference: the addendum's figures rest on single measurements, and "never" is one 15-second run. |
| E-66 | Basic credentials still work on the token application, and no setting turns that off. | Basic works on a call and in place of the JSON body at `login`. No log tries a setting. | `t4b-which-request.log`, `t5c-t6.log`, `r-checks.log` | Supported in part: the second half is not in the logs. |
| E-67 | In the portal sign-in group a token sign-in sets one cookie and an IRIS BI page opens with no second sign-in; sign-out ends both. It needs IRIS BI on for `/csp/sc` and the portal's resource. One unit for each account and address. | Logged with `curl` and a cookie jar. The viewer page answered 200 with an error title, because no dashboard was named. Sign-out was sent with the token and the cookie together. No log shows the page failing without the setting or the resource. Units: 1, then 2 from a second address, and still 2 for a second browser from the first. | `t7-group.log`, `t7d-page-units.log`, `r-bi-on.log`, `setup.log` | Supported with a difference: "needs" is shown only by the working case, and every address was a direct one. |

### In the logs, and not in the addendum

- Replaying a refresh token that was already used ends the whole sign-in: the new access token and the new refresh token are refused afterwards (`t3-refresh-signout.log`, lines 30 to 37).
- The rule that fixes a password also refuses an administrator's change (`t5c-t6.log`, line 20).
- With all units held, a page sign-in on `/csp/sc` answers 403 (`t4g-units-full.log`, line 15).
- In the sign-in group, a POST to `login` with only the cookie of a page sign-in returns tokens (`t7-group.log`, line 18).
- A token from one token application was accepted by a second one on the same instance (`t5c-t6.log`, line 6).
- Every refused request writes audit rows: 1,048 for the gateway's account and 436 failed sign-ins by the end of the spike (`final-state.log`).

## 2. The rules that rest on those facts

| Rule | Cited fact | Verdict |
| --- | --- | --- |
| AD-7: the install is ready only when every decision is listed; a restore brings every decision back ready | E-43, E-55 | Supported for five decisions with a workflow task, from a copy at most 11 minutes old. Jobs and warnings (no workflow task) were not in the copy. The age is in the Confirm table. |
| AD-8: two shipped settings are changed on every install | E-43, E-67 | Supported. Spike D shows the interval survives a restore. AD-24 adds a third change on the demo, the session timeout of the dashboard application, which is the product's own since the ruling of 2026-11-30. AD-8 and AD-16 do not list it. |
| AD-12: a durable folder and a sibling folder on one volume | E-58 | Supported. InterSystems recommends a sub-folder of the volume (part 4). |
| AD-12: the copy is the whole durable folder, made while IRIS is stopped; less can fail | E-52, E-53 | Supported. |
| AD-12: a flag, a restart, the before-start command copies, adds one to the number, removes the flag after the copy; no flag, no restore | E-54, E-57 | Supported by the script and the logs. A copy that fails (for example a full disk) was not tried. |
| AD-12: the command writes nothing to standard error and always exits 0 | E-57 | Supported: both fatal cases are logged. The spine names no restart policy, so the loop E-57 warns of has no rule to attach to. |
| AD-12: on the demo a host check asks the status call each minute | none | Not covered. The status call is on the token application, so the check needs credentials. Not in the Confirm table. |
| AD-16: two applications; the API with password and tokens and no server session | E-10, E-61 | Supported for an application outside the sign-in group. The spine's API application is in the group, where sign-in sets a cookie. |
| AD-16: sign-in, refresh and sign-out are the platform's own | E-61 | Supported at the application's own path. The spine lists them under `/ocudocket/api/v1/`, while its application is `/ocudocket/api`. See H2. |
| AD-16: a bare 401; no override; the gateway's account as shipped | E-62 | Supported. The bare 401 is a side effect of a failed read, and it was measured outside the sign-in group. |
| AD-16: on the demo, a password rule that refuses every password change | E-64 | Goes further than tested. The tested rule refuses listed accounts. It also refused an administrator. Not in the Confirm table. See M2. |
| AD-16: on the demo, the brake on wrong passwords turned off | E-65 | Supported by one run. The setting is system-wide. |
| AD-16: no shipped default account able to sign in | none | Not covered. No mechanism is named and no shipped account was tested. See H1. |
| AD-16: a token sign-in takes no license unit | E-63 | Supported under load outside the group; three sign-ins inside it. |
| AD-16: the API application is in the portal sign-in group, so a dashboard opens with no second sign-in | E-67 | Supported with `curl`. A dashboard in a browser is in the Confirm table. |
| AD-16: a dashboard session takes one unit for each account and address | E-67 | Supported for direct addresses. Behind the proxy every visitor has one address. See M5. |
| AD-17: the after-start command loads the package and writes the ready marker last | E-1, E-6 | The command itself is an earlier fact. It was never run together with a durable folder and a before-start command. The marker has no fact. The capture is in the Confirm table. |
| AD-17: the volume's root must belong to the instance's user; a new volume takes its ownership from the image's folder | E-57 | The first half is confirmed by InterSystems' documentation, not by a log. The second half is in the Confirm table. |
| AD-22: a restore takes about 7 s | E-54 | Supported on this host: 5.5 to 7.2 s. The copy took under 0.1 s from Docker Desktop's file cache. A CI runner was not measured, and the Confirm table names only the install's time. |
| AD-24: the proxy serves a page while the instance restarts, and passes the error status through on API paths | none | Fits Caddy's documentation (part 4). No fact covers what the proxy receives during the restart. Not in the Confirm table. |
| AD-24: a password gate whose credentials are not passed on | E-66 (implied) | Not covered, and it collides with the token header. See M1. |
| AD-24: a short session timeout frees dashboard units | E-63, E-67 | Not covered. See M5. |

## 3. What the spine relies on that no fact covers

| Behavior | Covered by a fact | In the Confirm table |
| --- | --- | --- |
| The capture started by the after-start command, with no host script | No. Spike D captured by a stop and a start from the host. | Yes. The row does not say how: stop IRIS in place, or a flag and a TERM signal under a restart policy. |
| The token application declared in the package's manifest | No. It was created in code. The public source of the package manager at 0.10.10 accepts any property of `Security.Applications` as an attribute, so the four settings should pass; a Developer Community thread of July 2025 reports that this element did not apply one authentication setting. | Yes. |
| IRIS BI through `/csp/sc` behind an allow-list | In part (E-67, E-24). The list of resources the viewer needs is unknown. | Yes, for rendering. No row for a test that nothing else under `/csp/sc` gets through. |
| A password rule that refuses every change, while the installer sets passwords | No. The class's own description says the rule also runs when a user is created. | No. |
| The wrong-password limit turned off | Yes (E-65), by one run. | Not needed. |
| No shipped default account able to sign in | No (E-64). | No. AD-24's release test tries a sign-in only. |
| The host check asking a status call that needs a token | No. | No. |
| A container restart policy | E-57 and E-59 are about policies; the spine names none. Spike D ran under `unless-stopped`. | No. |
| The before-start command on the first start, with no saved copy | Yes: "no flag, data kept" on the first start, and a flag naming a missing copy is set aside (`30-hook-log-main.txt`, `24-…`). | Not needed. |
| A signed-in browser across a restore: whether its tokens still work | No. Only an instance restart was tested. The signing keys and the session records go back with the copy. | No. |
| The platform's sign-in calls under `/v1/` | No. Only the default paths at the application's root were tested. | No. |
| The gate's credentials and the token in one `Authorization` header | No. | No. |
| What the proxy receives while the instance restarts | No. The spike's poll logged only the first 200. | No. |
| License units when every visitor arrives from the proxy's one address | No. | No. |
| A short session timeout on the product's `/csp/sc`, and the 403 when no unit is free | The 403 is logged; the timeout is not tested. | No. |
| Refusals, refresh, restart and sign-out of one visitor among several, on the grouped application | No. These ran outside the group. | No. |
| The package load on a durable instance: where the screen's files and the Python packages land | No. Spike C had no durable folder; spike D had no package. | No. |
| Where the ready marker lives, given that a restore replaces the durable folder | No. | No. |

## 4. Technology fit, on the web

| Claim | What the page says | Page | Verdict |
| --- | --- | --- | --- |
| REST web applications support token sign-in with `login`, `refresh` and `logout` | A REST application configured for JWT gains `/login`, `/logout`, `/refresh` and `/revoke`, which must not be in the URL map. Their names can be changed by four parameters of the dispatch class. `/login` takes Basic credentials or a JSON body. The documented `/refresh` body also carries `grant_type`. With Group-By-ID, `/logout` invalidates all sessions of the current group and `/revoke` only the current pair. "Reset Key Store" invalidates every token issued. | InterSystems Supply Chain Orchestrator 2026.1, Security Reference, "JSON Web Token (JWT) Authentication": `docs.intersystems.com/supplychain20261/csp/docbook/DocBook.UI.Page.cls?KEY=ROARS_iam_jwt` | Confirmed. Two differences from the spike: the spike's refresh sent no `grant_type` and worked, and sign-out in a group has a wider reach than the spike tested. |
| The container entrypoint accepts `--before` and `--after` | `-b, --before`: the executable to run before starting IRIS. `-a, --after`: after starting it. The page says nothing about a failing command or standard error. | Same documentation set, "Running InterSystems Products in Containers": `…?KEY=ADOCK` | Confirmed. The fatal behavior is known only from spike D. |
| `ISC_DATA_DIRECTORY` gives a durable `%SYS` | Yes. An absent or empty folder is filled from the image; a folder with a `mgr` sub-folder is used as it is; a folder with other data stops the container. The location must be writable by `irisowner` (UID 51773). A sub-folder of the volume is recommended. Named volumes are suggested for demos. The listed contents do not include a Python folder. | Same page | Confirmed. |
| Caddy can serve a fallback page while an upstream is down | Yes: `handle_errors 502 503` with `file_server`. `reverse_proxy` produces 502 when it cannot connect, or 503 with no upstream. An error status that the upstream itself returns does not trigger `handle_errors`; that needs `handle_response`. | `caddyserver.com/docs/caddyfile/patterns`, `…/directives/handle_errors`, `…/directives/reverse_proxy` | Confirmed, with the second case to plan for. |
| Caddy can strip a request header before proxying | Yes: `header_up -Some-Header` inside `reverse_proxy`, or `request_header` with an optional matcher. | `caddyserver.com/docs/caddyfile/directives/reverse_proxy`, `…/request_header` | Confirmed. |
| `unless-stopped` restarts a container that exits with code 0 | "Restarts the container irrespective of the exit code but stops restarting when the service is stopped or removed." `on-failure` restarts only on an error code. A policy takes effect once a container has been up 10 seconds; a manual stop suspends it. | `docs.docker.com/reference/compose-file/services/` (restart), `docs.docker.com/engine/containers/start-containers-automatically/` | Confirmed, and spike D saw it. The 10-second sentence did not prevent the 11 automatic restarts in spike D. |
| The package manager's manifest can carry the token settings | At tag `v0.10.10` the web application element copies every attribute and checks each against the properties of `Security.Applications`. The four settings (tokens on, the two timeouts, the group) are properties of that class in the reference export. A Developer Community thread of July 2025 reports the element not applying a delegated-authentication setting, and a reply advises the older element. | `github.com/intersystems/ipm`, `src/cls/IPM/ResourceProcessor/WebApplication.cls` at `v0.10.10`; `community.intersystems.com/node/584893` | Plausible from the source; not run. The Confirm table has the row. |
| A new named volume takes the content of the image's folder | "Docker copies the directory's contents into the volume." The page is silent on ownership. | `docs.docker.com/engine/storage/volumes/` | Content confirmed; ownership stays a row of the Confirm table. |
| One license unit for each user, and what happens behind an intermediary | Processes of one user share a unit up to a maximum; past it, one unit for each process, because the platform assumes an intermediary. Clients behind a firewall all show one address. A web session that visited one page keeps its unit for a grace period of up to 10 minutes after it ends. The page I read gives no number for the maximum. | Same documentation set, "Managing InterSystems IRIS Licensing": `…?KEY=GSA_license` | Not a claim of the spine, but it bears on AD-16 and AD-24. See M5. |

## 5. Findings

High means a rule is contrary to the evidence or unsafe as written. Medium means a rule goes further than what was tested and the Confirm table does not say so. Low is precision and record-keeping.

### High

**H1. "No shipped default account able to sign in" has no mechanism and no test.**

- No mechanism of the spine covered the accounts the image ships (E-64).
- The rule tested in spike E covers listed accounts, and was tried on two test accounts with no forced change. No shipped account was tried.
- The API application grants its role to any account that authenticates. In spike E an account whose only role holds nothing got 200 (`t1.log`). Nothing in the spine stops an account that the image ships from getting a token, if its password is known. That was not tried.
- AD-24's release test tries a sign-in only.
- **Fix:**
  - In AD-16, name the mechanism. Give the API application a resource that only `OcuDocket_User` holds, so an account that authenticates without that role gets nothing. Put every shipped account under the password rule.
  - In AD-24, widen the release test. For each shipped account and each path the proxy passes: a sign-in by JSON, a sign-in by Basic, and a password change. All must fail, and the stored password must be unchanged.
  - Add both to the Confirm table.

**H2. The spine lists the platform's sign-in calls under `/ocudocket/api/v1/`, but they sit at the application's own path.**

- AD-16 and AD-24 name the application `/ocudocket/api`. The block "API areas and their owners" lists `login, refresh, logout` under `/ocudocket/api/v1/`.
- E-61 and the documentation put them at the application's path plus `login`: `/ocudocket/api/login`. A path one level down was not tested.
- The screen, the MCP server, the host check and the tests all take this path from the contract.
- **Fix:** choose one and write it in AD-14 and the block: (a) list the three calls at `/ocudocket/api/login`, `/refresh` and `/logout`, outside the versioned base path; or (b) name the application `/ocudocket/api/v1`. Renaming the endpoints through the dispatch class's parameters is a third way, and is untested.

### Medium

**M1. The proxy's password gate and the token share one `Authorization` header.**

- A browser sends one `Authorization` header. The screen sets it to the token, which replaces the gate's Basic credentials, so a gate that covers the API paths refuses every API call.
- Stripping the header, the documented way to keep credentials from the upstream, removes the token too.
- Passing it hands the gate's credentials to IRIS, which acts on Basic credentials (E-66), also at `login`.
- The earlier cookie sign-in did not have this conflict. No fact covers it.
- **Fix:** in AD-24, gate the page paths only, not `/ocudocket/api`; strip `Authorization` only when its value starts with `Basic`. Add a Confirm row: sign-in and one call through the gate in a real browser.

**M2. The demo's password rule as written is not the rule that was tested, and it stops the installer.**

- Tested: a routine that refuses the accounts on a list. Written in AD-16: "refuses every password change".
- The tested routine refused an administrator's change of a listed account. By the description of `PasswordValidationRoutine` in `Security.System`, it also runs when a user is created.
- The installer generates the service account's password, creates the shared account, and must be safe to repeat (AD-17).
- **Fix:** in AD-16, say the rule covers named accounts (the shared account and every shipped account), that the installer turns it on last, and that a repeated install lifts it first. Add a Confirm row for a repeated install with the demo setting on.

**M3. Whether a signed-in browser's tokens survive a restore was not tested, and AD-22 tests that route in full.**

- Spike E tested an instance restart. A restore also puts the signing keys and the session records back to the saved copy.
- Depending on whether the keys existed at the capture, every token issued since is still accepted or is refused.
- If refused, each restore sends the person back to the sign-in screen: one button on the demo, a typed password on a local install. The status call that would tell the screen about the restore needs a token too.
- **Fix:** add a Confirm row, checked by the skeleton: sign in, restore, then call with the old access token and refresh with the old refresh token. Write the result into AD-16 as the rule for what the screen does on a 401 after a restore.

**M4. The sign-in facts were measured outside the sign-in group; the spine's API application is inside it.**

- E-61 to E-63 ran on an application with no group. On the grouped one the logs show: one cookie at sign-in, the page opening, sign-out ending both, two refused requests, and three sign-ins holding no unit.
- Not run on the grouped application: the refused cases, refresh, the restart, the load runs, and sign-out by one of several holders of one account.
- The documentation says sign-out in a group invalidates all sessions of the group. On the demo every visitor shares one account.
- **Fix:** rerun spike E's `host/checks.sh` and the load client against the grouped application (its variant `apigroup` already exists), with two sign-ins of the shared account and one sign-out. Until then, add a Confirm row.

**M5. Dashboard license units behind the proxy are not covered.**

- E-67 counts one unit for each account and address, from direct addresses. Behind Caddy every visitor of the shared account arrives from one address.
- By the licensing documentation, sessions of one user share a unit up to a maximum and then take one unit each.
- The same page gives a session that visited one page a grace period of up to 10 minutes after it ends, which blunts AD-24's short timeout.
- That timeout is a setting of the product's `/csp/sc`, and AD-8 does not list it.
- When no unit is free the platform answers 403 (spike E). AD-24's "try again" page has to be built on that status.
- **Fix:** add a Confirm row for the demo story: units held with 10 and with 30 dashboard sessions of the shared account through the proxy, and how long a unit stays after a session ends. Name the timeout in AD-8 as a demo-only change to a shipped setting. Say in AD-24 that the page answers the upstream's 403 on the viewer's paths.

**M6. The host check, the restart policy and the way the capture stops IRIS are not stated.**

- The host check asks the status call, which needs credentials. The spine does not say which.
- The spine names no restart policy. E-57 and E-59 are both about one, and a local install has no host check to start a stopped container.
- The capture "while IRIS is stopped" can run two ways. Stopping IRIS in place needs no policy, and starting it again inside the container was not tried. A flag and a TERM signal needs `unless-stopped` or `always`, and the after-start command must then run a second time.
- **Fix:** in AD-12, name the policy for the local compose file and for the demo. Pick one capture mechanism and put it in the existing Confirm row. For the host check, either have the change item write the due time to a file in the sibling folder (E-58 shows IRIS code can write there), or name the account whose credentials the host keeps.

**M7. What the proxy receives while the instance restarts is not covered.**

- Caddy's fallback page fires when it cannot connect. In spike D the instance's web server came up about 1 s before IRIS accepted sign-ins. In that window the upstream answers with its own error status, which the fallback does not catch.
- The spike's poll logged only the first 200.
- **Fix:** add a Confirm row for the demo story: log every status the proxy gets from the trigger to the first 200. Cover both cases in the Caddyfile (an error handler, and a response handler for 5xx on page paths).

**M8. The package load on a durable instance was never run.**

- Spike C loaded the package with no durable folder. Spike D had a durable folder and no package.
- Whether the screen's files and the Python packages land inside the durable folder decides whether they are in the saved copy and survive a new container.
- InterSystems' list of the durable folder's contents names no Python folder.
- **Fix:** add a Confirm row for the skeleton's first story: after the install, list where each copied folder is; then remove and re-create the container on the same volume and call the API.

### Low

- **L1. Correct the addendum where the logs differ.**
  - E-52: 398 MB at the first capture; two small side databases.
  - E-53: "every later start" is one start.
  - E-54: 12 of 18 restores in 5.5 to 7.2 s, one at 8.2 s, five not comparable.
  - E-55: closes at 10.9 to 13.5 s in seven presses; three logged at about 54.5 s and why.
  - E-57: mark the loop under `always`, the ownership "must" and the missing `rsync` as read or inferred, not logged.
  - E-58: the class was not shown.
  - E-61: one class parameter.
  - E-64: say exactly what was run; four attempts; listed accounts.
  - E-65: single measurements; one run with the limit at 0.
  - E-66: "no setting" was not tested.
  - E-67: `curl`, direct addresses.
- **L2. AD-22's "about 7 s" carries no caveat.** Fix: add "on the development host", and add the restore's time on the CI runner to the Confirm row for the x64 install.
- **L3. The ready marker's place is not fixed.** A marker inside the durable folder, written after the capture, is lost at every restore. Fix: say in AD-17 that it lives outside the durable folder.
- **L4. Record the six log facts listed at the end of part 1.** The replay of a used refresh token matters to the sign-in screen: two tabs that share a pair must not refresh at once. Fix: add them to the addendum, and add one line to AD-16 that the screen refreshes in one place.
- **L5. A copy that fails was not tried.** The command always exits 0, so IRIS then starts on whatever is there, and by the documented rules an empty folder starts as a new instance. Fix: copy to a temporary name and rename, and add the failed copy to the Install tier's tests.
- **L6. Section 4 of the addendum still lists reversed choices as chosen** (one gate, no durable volume, dashboards through an own application, the predefined accounts). Fix: mark each reversed row, or move section 5 above it.
- **L7. The refused requests fill the audit database on the demo**, and with the wrong-password limit off nothing slows them. A restore clears it, but a restore happens only after a change. Fix: note it under Deferred, with the size watched by the host check.
- **L8. The spike's refresh call omits the documented `grant_type` field.** It worked on this image. Fix: have the contract send it.
