---
title: 'Story 18.10: Serve the Superset report read-only on the demo'
type: 'feature'
created: '2026-12-06'
status: 'done'
baseline_revision: 'ea319d9396c9821b401e9352435662514987b187'
baseline_commit: '84a08ba0328aabd336321655cda7440820234dc4'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-18-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred:
  - summary: >-
      The proxy's Superset handles set no response timeout and no request body cap for the anonymous chart-data POST.
    evidence: |-
      The IRIS passes carry none either, so this is not new in kind. Superset refuses every chart-data body that is not the report's own, but a slow query or a large body still reaches its workers. A measurement with `capacity-test.py visitors --superset` and a larger load would show whether workers can be pinned; a limit is proxy posture, so it is an owner veto item.
    location: >-
      demo/caddy/Caddyfile (supersetupstream, @supersetdata)
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** FR-49 promises that the Superset report opens on the online demo, but the demo's overlay does not run Superset and the proxy refuses all of its paths. Six ledger items wait on this story:
- Superset's secrets reach the instance (DW-185).
- The demo setting would randomize the BI account's password (DW-190).
- A first deploy writes an empty profile line (DW-319).
- The owner's read-only conditions are not yet pinned by tests (DW-290).
- The capacity tools print internal addresses and can run inside the install hour (DW-354).
- Internal addresses are already pushed in five places (DW-362).

**Approach:**
- Add Superset to the demo overlay, on the internal network with no published port.
- Pass only the report's measured paths through the same proxy and gate, to the Superset service.
- Prove the refusals with the exposure check, a new outside check and a stack test.
- Deploy through Story 18.8's `update`, and measure memory with `units.sh`.
- Fix the six ledger items in the granted files.
- Live steps are the lead's.

## Boundaries & Constraints

**Always:**
- **Footprint (orchestrator ruling 2026-12-06).** You may edit:
  - `demo/**`, existing and new `ci/tests/demo-*` files and their helpers;
  - the root `docker-compose.yml` (DW-185);
  - `src/OcuDocket/Ops/DemoSetting.cls` with `src/OcuDocket/Test/Ops/DemoSettingTest.cls` (DW-190);
  - `src/OcuDocket/Ops/BiReaderRole.cls` with `src/OcuDocket/Test/Ops/BiReaderRoleTest.cls` (DW-290);
  - `superset/**`;
  - the DW-362 lines below.

  Report each file outside `demo/**` and `ci/tests/demo-*` under `footprint_extensions` in the Auto Run Result.
- **Superset on the demo.** `demo/compose.yml` overrides the root `superset` service:
  - `ports: !reset []`;
  - `networks: [inside]`, so it reaches `iris:1972` and Caddy reaches `superset:8088`;
  - no `outside` or `egress` network.

  It keeps the root's build, healthcheck, volume and `bi` profile. Every Superset container on the demo runs with `COMPOSE_PROFILES=bi`.
- **DW-185.** The root `iris` service sets `SUPERSET_SECRET_KEY` and `SUPERSET_ADMIN_PASSWORD` to empty under `environment:`, which overrides `env_file`. `OCUDOCKET_BI_PASSWORD` still reaches the instance, because `BiReaderRole.Apply` reads it. The `superset` service keeps all three. Local installs keep the 127.0.0.1 bind for Superset and the instance (U-89, already true; pin it).
- **The proxy (`demo/caddy/Caddyfile`).** New Superset handles sit after the viewer allow-list and before the final refuse. Each `import pass { ... }` uses the gate, Origin rewrite, `@twice`, `@badpath` and password-page rules as they stand, with `reverse_proxy superset:8088`. They pass only:
  - `GET`/`HEAD /superset/dashboard/late-shipments/` (any query);
  - `GET`/`HEAD` of the static assets the page loads (`/static/...`, patterns no wider than the measured requests, E-201's style);
  - `GET` of the measured API reads by the report's slug, for example `/api/v1/dashboard/late-shipments`, `.../charts`, `.../datasets`, plus any other GET measured as needed;
  - `POST /api/v1/chart/data` (any query);
  - any other request the report makes, only when a browser run through the proxy shows the report fails without it. Each such pass is recorded in Design Notes and the addendum.

  Every other Superset path answers 404 `refused`, as every unknown path does today. This includes `/`, `/login/`, the security API, SQL Lab, explore, list pages and list APIs, numeric dashboard ids, import and export, and `/health`. The IRIS paths and the viewer allow-list do not change. A Superset dial failure or 5xx passes through bare: no proxy page.
- **Read-only (U-89).** Public stays exactly `database.py`'s `PUBLIC_PERMISSIONS` plus the report's `datasource_access`. On the demo, no Superset sign-in path is passed, so no account can sign in through the proxy. The admin account exists only for the host's owner inside the container. Its password lives only in the host's root `.env` (mode 600). It is never printed, logged, committed, or sent by `deploy.sh`.
- **`demo/deploy-host.sh` (DW-319).**
  - `step_configure` sets `COMPOSE_PROFILES=bi` in the root `.env` whether the line is absent, empty or other. The header says the demo runs Superset.
  - It generates `SUPERSET_SECRET_KEY`, `SUPERSET_ADMIN_PASSWORD` and `OCUDOCKET_BI_PASSWORD` once into the root `.env` when missing, and keeps them on later runs. Each is 64 hex characters from `gen_secret`, `install.sh`'s format. Files stay at mode 600, and nothing is printed.
  - The first install ends with `docker compose up -d caddy gateway` after `./install.sh`, which starts iris then Superset.
  - `update`:
    - `update-build` also builds `superset`, after tagging the current Superset image as it tags the instance's;
    - `update-end` runs `up -d caddy gateway superset` and restarts caddy and gateway;
    - every fall-back tags the earlier Superset image back, with the instance's.
- **`demo/outside-check.py`** gains a check named `superset`, run after the gate is open as an anonymous visitor with the gate cookie and no token. It requires:
  - the report page 200 with HTML;
  - the report's chart list read by slug, then one of its charts' saved queries posted to chart data, 200 with at least one row;
  - SQL Lab, the dashboard, chart, database and dataset list APIs, `/superset/dashboard/1/`, `/api/v1/dashboard/1` and the login API each 403 or 404, with no result body.

  Output is counts and statuses only. `--no-superset` prints `SKIP superset off`, for stacks without Superset. The deploy and the workflow never pass it.
- **`demo/units.sh` (DW-354).**
  - Every holder address is printed masked: `127.x.x.x` as `<loopback>`, and any other IPv4 or IPv6 literal as `<address>`. Holder lines stay one per holder.
  - The MEMORY line becomes `MEMORY iris_mib=<n> superset_mib=<n|none> host_available_mib=<n|unknown>`. `host_available_mib` comes from `/proc/meminfo` `MemAvailable` when readable.
  - A new `INSTALL hour=<h|none> now=<UTC hour> window=<yes|no>` line is added. `window=yes` when `DEMO_INSTALL_HOUR` (from `demo/.env`, as `host-check.sh`'s `demo_env` reads it) is set and the UTC hour is that hour or the hour before it, or when `demo/state/daily-install` exists.
  - `hold` refuses with exit 1 and `FAIL units inside the daily install hour` when `window=yes`, and takes nothing.
- **`demo/capacity-test.py` (DW-354).**
  - It masks every address it prints, the same way.
  - `sessions` and `busy` read the first sample's INSTALL line and stop with `FAIL install-hour ...` and exit 1 when `window=yes`, before opening anything.
  - Both end with a check `units-back`: PASS when a settled reading equals the settled baseline within `--hold-max`, FAIL otherwise.
  - `visitors` gains `--superset <n>`: the first n visitors also open the report page and post its three charts' saved queries and one filtered query. RESULT gains `superset_mib_peak` and `host_available_min_mib`. These are recordings: the existing `memory` check is unchanged.
- **DW-190.** `DemoSetting.Covered` leaves `BiReaderRole`'s `AccountName` out of both `randomize` and `listed`, compared without case, as for the service account. Doc comments are updated.
- **DW-290 grants.** A new `BiReaderRoleTest` method lists every SQL privilege that role `OcuDocket_BiReader` holds, for example from `INFORMATION_SCHEMA.TABLE_PRIVILEGES` and column privileges, confirmed on a stack. It fails unless the list is exactly SELECT on the three `Tables` and nothing else: any other table, any non-SELECT privilege, or any column privilege fails.
- **DW-362 (line-limited).** These edits only:
  - in the addendum's rows E-120, E-122 and E-132, replace each private address with `<address>` (E-240's style);
  - change only that address inside the needle of `ci/tests/addendum.test.sh` line 209;
  - do the same in `spec-1-13-*.md` (L403, L421, L422) and `spec-8-3-*.md` (L346, L364, L376).

  Leave untouched: the invented fixtures (10.0.0.x, 10.255.255.1), `127.0.0.1` text, and every other line. Then `git grep -nE '192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.'` over those five files returns nothing.
- **Addendum.** New rows from **E-241**, in number order, in a new section "Superset on the demo (Story 18.10, <UTC date>)" after the Story 18.8 section. They hold local figures only, and live ones read "pending the lead's smoke". Pin the new ids and facts in a new `ci/tests/demo-superset-files.test.sh`. `demo-files.test.sh` (987 lines) changes only its existing pins that the new service or rows break, such as the services list, the last-ten id list and the restart count, and stays at 1000 lines or fewer.
- Public text follows NFR-13. Tests name a state, never a sentence.

**Never:**
- Contact the live demo, `ssh`/`scp`/`rsync`, or use a `c50-slot-*` for tests (slot D only for read-only lookups).
- Edit `install.sh`, `reset.sh`, `docker/`, `Dockerfile`, `python/`, `web/`, `contract/`, `data/`, `expected/`, `mcp/`, any other `src/` file, `release/steps`, or `ci/install-tier/bi.sh`, which has 998 lines. A need there is an `intent gap` HALT naming the file.
- Publish a Superset port on the demo, pass a broad `/api/` or `/static/` prefix, or widen the instance's allow-list.
- Give Public any permission beyond the report's, turn on a feature flag, or add a Superset account.
- Print, log or commit a secret. Never put one on a command line or in a URL.
- Add a third-party package.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Report through proxy | Gate cookie, no account, demo stack with `bi`, Chromium | Report opens, 3 charts and Supplier filter; picking a supplier narrows; every request 2xx/304 with no `X-OcuDocket-Proxy` | a refused resource is a FAIL naming it |
| No gate cookie | `GET /superset/dashboard/late-shipments/`; `POST /api/v1/chart/data` | Gate page (GET); 403 `forbid` (POST) | -- |
| Refusals (DW-290) | Anonymous chart-data POST through proxy: non-`table` datasource type; `sqlExpression` not a column; own WHERE; own HAVING; another dataset; `result_format` csv and xlsx | Each 403, no `result` -- one test per refusal | -- |
| Report still answers (DW-290) | The 3 charts' saved queries and a filtered query | Each 200 with rows | -- |
| Not passed | `/`, `/login/`, `POST /api/v1/security/login`, `/sqllab/`, `/explore/`, `/api/v1/{dashboard,chart,database,dataset}/`, `/superset/dashboard/1/`, `/api/v1/dashboard/1`, export, import, `/users/list/`, `/health` | 404 `refused` in three states (`check-exposure.sh` rows) | -- |
| Outside check | Stack with Superset | `PASS superset` | Report down or a door open: `FAIL superset <name> <status>` |
| Without Superset | `--no-superset` | `SKIP superset off` | -- |
| Secrets (DW-185) | `.env` with the three secrets | iris env: both Superset names empty, BI password present; superset env: all three | -- |
| Demo setting (DW-190) | Demo stack (`OCUDOCKET_DEMO=1`) with `bi` | `ocudocket_bi` is not in `Listed()`; the report's chart data answers 200 | -- |
| Grants (DW-290) | Role after `Apply` | Exactly SELECT on the 3 tables | Extra table or write: FAIL naming it |
| After a restore | `ci/stack.sh restore` on the stack | Chart data 200 again within 120 s | -- |
| Configure (DW-319) | Root `.env` has `COMPOSE_PROFILES=` (or none) | Line is `bi`; secrets generated once, kept on re-run; mode 600; not in output | -- |
| Deploy | First deploy; then `update` | iris, superset, caddy, gateway running; exposure 0 failed | Fall-back tags both images back |
| Masking (DW-354) | Holders `demo@10.0.0.2`, `_SYSTEM@127.0.0.1` | `demo@<address>`, `_SYSTEM@<loopback>` | -- |
| Install hour (DW-354) | `DEMO_INSTALL_HOUR` = this or the next UTC hour, or the marker exists | `hold` exit 1, nothing held; `sessions`/`busy` `FAIL install-hour`, nothing opened | -- |
| Units back | Units not back at baseline by `--hold-max` | `FAIL units-back` | -- |
| Memory | `units.sh`, Superset idle and `visitors --superset 4` | MEMORY with `superset_mib`, `host_available_mib` (`unknown` on macOS) | -- |

</intent-contract>

## Code Map

- `demo/compose.yml` (60) -- add the `superset` override. The header says Superset is on `inside` only.
- `docker-compose.yml` L2-18 iris (env_file L6-8) and L20-37 superset (env L24-27, 127.0.0.1 port L29, healthcheck, `bi` profile) -- add the iris `environment:` blanks only.
- `demo/caddy/Caddyfile` (360):
  - `(pass)` L21-50 (gate, Origin rewrite L30-31);
  - `@twice` L171-177 (`%` in a path is refused; rison `%` in queries passes);
  - `@homeindex`/`@homefile`/`@root` L242-276 own `/`;
  - allow-list L279-350; the new handles go before the final refuse L352-354;
  - `(viewerupstream)` -- do not reuse it for Superset.
- `demo/check-exposure.sh` -- refusal rows live in the `LIST` heredoc L147-312. Every row must be 404 `refused` in three states. Add the Superset rows. The pin `rows*3+1` is at `ci/tests/demo-files.test.sh:788-790`. `demo/release-paths.txt` (338 rows; L911 pin: no row may be a passed path) is checked for overlap with the new passes.
- `demo/outside-check.py` (494) -- `CHECKS` L64; `Client.once` L118 (no retry); `Report` L224; `open_gate` L251; `run` L399-451 (add after `check_weather`). `capacity-test.py` loads `Client`, `Answer`, `open_gate` and `check_sign_in`: keep their signatures. Tests are in `ci/tests/demo-outside-check.test.sh` (702 lines; `CHECKS` copy L75, order case L302-307, header "eight checks" L6).
- `demo/deploy-host.sh` (1042):
  - `gen_secret` L207, `env_set` L188-201, `env_has`;
  - `step_configure` L313-392 (DW-319 line L387-389, header L28, `chmod 600` L390);
  - `step_install` L493-558 (`install.sh` L553);
  - `step_update` L561-564;
  - `update-build` L782 (builds iris only), `update-end` L802-806, and the image tag and fall-back steps around them.
- `demo/deploy.sh` (598) -- `local_names`/`sent_names` L136-137 stay as they are (no Superset name is sent). Its refusal list L150 gains `SUPERSET_*` and `OCUDOCKET_BI_PASSWORD`, so a config holding them is refused.
- `demo/units.sh` (211) -- session text L77, HOLDER print L115, `memory_mib` L87-101 (iris only), MEMORY L117, hold L48-64 and L127-170.
- `demo/host-check.sh` -- `demo_env` L554-563 and `install_due` L707-716 are READ-ONLY references for the hour and the marker. Do not change `host-check.sh`: Superset keeps running through restores and the daily install (`--no-deps iris`), and reconnects (proved by the matrix row "After a restore"). That the daily install's new volume serves it is an inference, which the lead's live outside check confirms.
- `demo/capacity-test.py` (1037) -- `Sample.holder_text` L203-208, `parse_sample` L228-247 (accept the longer MEMORY line), `measure_visitors` L511 (memory L583-588), `measure_sessions` L616, `measure_busy` L827, `main` about L1024.
- `ci/tests/demo-capacity-test.test.sh` (790) -- fixtures 10.0.0.x at L207, L209, L472, L699, L717 and L726 (keep them); units.sh fake-docker section L670. Add masking, install-hour, units-back and MEMORY cases. If the file would pass 1000 lines, put them in a new `ci/tests/demo-capacity-hour.test.sh`.
- `demo/tests/overlay.sh` -- `overlay_up` L42 passes its arguments to `ci/stack.sh up`, so `--bi` works. `overlay_configure` L56; `base=https://localhost:<port>`, so the Origin rewrite is exercised. Reuse every helper.
- `ci/stack.sh` -- `--bi` writes `COMPOSE_PROFILES=bi` and the BI port (L218-229). Without it the line is empty, so the existing overlay tests run no Superset and need no change, apart from the outside check's flag.
- `demo/tests/browser/gate.spec.mjs` -- the gate steps. `web/browser/supplier-report.spec.ts` (READ-ONLY): the report's requests, chart-data `form_data`, the supplier pick and the "no request ≥400" assertion. Copy it into `demo/tests/browser/superset.spec.mjs` with the reason: demo specs run from a scratch copy of `demo/tests/browser/` only, as `dashboard.spec.mjs` does.
- `ci/install-tier/bi.sh` L660-760 -- READ-ONLY model for the refusal bodies, the saved-query and filter calls, and the 403 shapes (L683, L715-721). Copy the body shapes into the new stack test, with the reason: `bi.sh` is at the 1000-line cap and runs without the proxy.
- `superset/superset_config.py` L32-78 -- the refusals: `ChartDataRestApi.data`, anonymous only, 403. `superset/database.py` L21-25 and L93-118 -- Public's exact permissions. Change these only if a measured refusal is missing, for example `result_format` csv. A change there comes with its tier-1 case in `ci/tests/superset-report.test.sh` style, written in a new `ci/tests/demo-superset.test.sh`.
- `src/OcuDocket/Ops/DemoSetting.cls` `Covered` L107-120 (the service-account skip at L115 is the sibling). `src/OcuDocket/Test/Ops/DemoSettingTest.cls` L40-50 and L101-113: add `ocudocket_bi` to the cases.
- `src/OcuDocket/Ops/BiReaderRole.cls` -- `Tables` L17, `RoleName` L12, `AccountName` L20; no change is expected. `src/OcuDocket/Test/Ops/BiReaderRoleTest.cls` -- `Holds` L80; add one Test method beside L100-114. Tier 2 (`ci/tier.sh 2` runs every class; skips when the stack holds the real password, L20-23).
- `src/OcuDocket/Ops/Installer.cls` L88-101 -- READ-ONLY: `RunDeclarations` (BiReaderRole) runs before `DemoSetting.Secure`.
- Addendum `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- rows E-120 L238, E-122 L240, E-132 L250; the Story 18.8 section L335-349. The needle is at `ci/tests/addendum.test.sh:209`.
- `ci/tests/demo-files.test.sh` (987) -- compose pins L69-91, L274 (services), L336; `.env.example` list L216; `bash -n` list L302; last-ten ids L969-970.

## Tasks & Acceptance

**Execution:**
- `docker-compose.yml`, `demo/compose.yml` -- the DW-185 blanks and the Superset override. Add a tier-1 case in the new `ci/tests/demo-superset.test.sh` on `docker compose config` with a `.env` holding three dummy secrets: the iris env holds empty Superset names and the BI password; Superset holds all three; on the demo overlay Superset has no port and only `inside`; locally its port is 127.0.0.1 only. -- DW-185, DW-290 (bind), AC 1.
- `demo/caddy/Caddyfile`, `demo/check-exposure.sh`, `demo/release-paths.txt` -- the Superset handles, measured first with the browser spec on a `--bi` stack, and the refusal rows. -- AC 1, DW-290.
- `demo/outside-check.py`, `ci/tests/demo-outside-check.test.sh` -- the `superset` check and `--no-superset`, with stand-in cases: pass, report 502, an open SQL Lab (200), and an open list API. Existing real-stack callers without Superset (`demo/tests/host-check.test.sh outside`, `capacity.test.sh hostcheck`, `proxy.test.sh` §19d) pass `--no-superset`. -- AC 1, DW-290.
- `demo/tests/browser/superset.spec.mjs` (new) -- through the gate: the report, the supplier pick, every request 2xx/304 with no proxy header. -- AC 1.
- `demo/tests/superset.test.sh` (new; parts `report`, `refusals`, `restore`, `memory`; each part on a `ci/stack.sh up --bi` overlay stack named `demo1810<part letter>`, sourcing `overlay.sh`):
  - `report`: the browser spec, check-exposure with the new rows plus `--more demo/release-paths.txt`, outside-check `PASS superset`, the iris env check (DW-185), and the demo setting with the report answering (DW-190);
  - `refusals`: one case per refusal (403, no result) and the report's own queries (200);
  - `restore`: `ci/stack.sh restore`, then chart data answers again;
  - `memory`: `units.sh` idle, then `capacity-test.py visitors --superset 4`, RESULT lines.
  - Each part tears its stack down. -- AC 1, 2, 4, DW-185, DW-190, DW-290.
- `demo/deploy-host.sh`, `demo/deploy.sh`, `demo/.env.example`, `demo/deploy.conf.example` -- DW-319 and the secrets, as specified. Tier-1 cases go in `ci/tests/demo-deploy*.test.sh`, or a new `demo-deploy-superset.test.sh` if a file would pass 1000 lines:
  - the profile line replaced in its three states;
  - the three secrets generated once, kept, mode 600, and absent from output;
  - the first install starts caddy and gateway;
  - `update` builds and tags superset and falls back with both images;
  - `deploy.sh` refuses a config holding a Superset secret name.

  The real deploys `demo/tests/deploy.test.sh up` and `update` assert that the four services run. -- AC 3, DW-319.
- `demo/units.sh`, `demo/capacity-test.py`, `ci/tests/demo-capacity-test.test.sh` -- masking, the MEMORY and INSTALL lines, the hold refusal, `install-hour`, `units-back` and `--superset`, with tier-1 cases for each matrix row. -- AC 2, DW-354.
- `src/OcuDocket/Ops/DemoSetting.cls`, `src/OcuDocket/Test/Ops/DemoSettingTest.cls` -- the DW-190 skip and its cases. Load and compile on a throwaway stack, or on slot D read-only. Never leave code on slot D. -- DW-190.
- `src/OcuDocket/Test/Ops/BiReaderRoleTest.cls` -- the grants-list test, run by `ci/tier.sh 2`. -- DW-290.
- Addendum rows E-120, E-122, E-132, `ci/tests/addendum.test.sh:209`, `spec-1-13-*.md`, `spec-8-3-*.md` -- the DW-362 masking. -- DW-362.
- Addendum (new section from E-241), `ci/tests/demo-superset-files.test.sh` (new pins), `ci/tests/demo-files.test.sh` (only the broken pins) -- record the local figures:
  - the passed paths and why each is needed;
  - each refusal's status;
  - memory: iris, Superset idle and in use, host available;
  - the first deploy and `update` timings;
  - Superset's reconnection after a restore. -- AC 2.

**Acceptance Criteria:**
- AC 1: Given a demo stack with Superset behind the gate, when an anonymous visitor opens the report, then it renders read-only with every request answered. Every non-report Superset path answers 404 through the proxy, and every Superset-level refusal answers 403. `check-exposure.sh` and `outside-check.py` (`PASS superset`) prove it.
- AC 2: Given Superset idle and the report in use by 4 of 10 visitors, when `units.sh` and `capacity-test.py visitors --superset 4` run, then the iris, Superset and host-available memory figures are printed and recorded in the addendum (live: pending the lead).
- AC 3: Given a deploy config, when `deploy.sh up` or `update` runs, then the Superset secrets exist only in the host's root `.env` at mode 600. They are never sent, printed or committed, and the instance's environment holds neither Superset secret.
- AC 4: Given any Superset account, when it tries to sign in or change anything through the proxy, then no sign-in path is passed. Public holds only the report's permissions, and the admin password appears in no output.
- AC 5 (orchestrator condition, AD-24 as amended, U-105): Given the proxy's Superset pass-list, when the stack tests run, then the list is exact and every listed Superset path and pattern is tested path by path through the proxy (passed to Superset, nothing else).
- AC 6 (orchestrator condition): Given any Superset path not on the pass-list (and any other unknown path), when it is asked through the proxy, then it answers 404 `refused`, in each state the exposure check covers.
- AC 7 (orchestrator condition): Given the demo stack with Superset, when its containers run, then the Superset service publishes no port on the host (`docker compose port` / `ps` shows none) and sits on the internal network only.
- AC 8 (owner ruling U-105, condition 1): Given the proxy, then its Superset passes are exact paths for the one report (its page, its static resources, and only the read calls that page makes), and Superset's sign-in, its admin and user screens, SQL Lab, the chart and dataset editors, and every API call that changes anything or runs a query other than the report's own answer 404 at the proxy.
- AC 9 (owner ruling U-105, condition 2): Given a visitor, then Superset serves the report under a role that can only read that report, no sign-in page is reachable, and the shipped Superset account's password is in no committed file and no image layer (as DW-40's rule), pinned by a test.
- AC 10 (owner ruling U-105, condition 3): Given each blocked area of AC 8, then the story's tests request it from outside through the proxy and expect the refusal, and `demo/outside-check.py`'s `superset` check gains a line for each.
- AC 11 (owner ruling U-105, condition 4): Given the report's calls (the chart-data POST included), then they carry the same limits as the other public reads (the 90 s timeouts and a request-body size cap; the proxy has no per-client rate limit on any public read, so none is added, and the spec says so), and the report's memory is counted in the demo's capacity numbers (DW-391).

- [x] [Owner] U-105 condition 1 (AC 8): confirm the pass-list is the exact one-report list and add any missing 404 rows to `demo/check-exposure.sh` for the named areas (sign-in `/login/`, the admin and user screens such as `/users/list/` and `/roles/list/`, SQL Lab, the chart editor `/explore/`, the dataset editor, and write or query API calls such as `POST /api/v1/sqllab/execute/`, `PUT`/`DELETE /api/v1/chart/<id>`, `POST /api/v1/dataset/`).
- [x] [Owner] U-105 condition 2 (AC 9): a tier-1 or stack test that the report's viewer role can only read that report, that no sign-in page is reachable through the proxy, and that the shipped Superset admin password (`SUPERSET_ADMIN_PASSWORD`, generated on the host) appears in no committed file and in no layer or config of the built Superset image.
- [x] [Owner] U-105 condition 3 (AC 10): add each blocked area of AC 8 to `SUPERSET_DOORS` in `demo/outside-check.py` (and its tier-1 test), and request each from outside in `demo/tests/superset.test.sh refusals`, expecting 404 from the proxy.
- [x] [Owner] U-105 condition 4 (AC 11, DW-391): give every Superset pass in `demo/caddy/Caddyfile` the same 90 s timeouts as the other passed paths and a request-body size cap on the chart-data POST, pinned by a test; record in the spec that the proxy has no per-client rate limit on public reads; keep Superset's memory in `units.sh`'s MEMORY line and the capacity figures.

### Review Findings

Code review 2026-12-06 (first review over the story's whole scope, baseline `84a08ba0`, QA's uncommitted files included). Layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor (full tier). 53 raw findings; 23 entries after grouping (high 0, medium 7, low 16); 22 rejected (appendix). Each entry: severity | fix-risk | footprint | spec-status.

- [x] [Review][Decision] A names-only query on the report's dataset that is not one of the report's own answers 200 -- AD-24 (U-105) and AC 8 say a query other than the report's own is refused; `chart_data_refusal` refuses only non-table sources, non-column SQL and WHERE or HAVING text, while Veto item 2 accepts "by names". Resolved by judgment: no AD violation (the refusal set is the owner's DW-290 conditions), but the wording claims more; tightening (`result_type`, `row_limit`, `force`) or rewording is a posture/AD veto item -- escalated DW-393. medium | high (posture, changes Epic 8's local behavior) | in-story | spec-bound
- [x] [Review][Decision] The static pass is seven hash shapes, not the report's measured paths -- `@supersetstatic` admits every bundle file of those shapes; AD-24 (U-105) says "exact paths ... its static resources", the spec's Boundaries say "E-201's style", which is shape patterns. Resolved by judgment: keep the shapes (E-201 precedent in the same AD bullet; the files carry no data and every API they would call answers 404; exact listing risks a 404 for a chunk the report's own menus load), correct the claim text (patch below), escalated DW-394 for the owner's reading of "exact paths". medium | high | in-story | spec-bound
- [x] [Review][Patch] Two private-range IPv4 literals in the masking probe (U-95) -> invented 10.0.0.x, and a U-95 scan of `demo/` and `ci/tests/demo-*` added to the files pin [ci/tests/demo-capacity-test.test.sh:697] medium | low | in-story | clear
- [x] [Review][Patch] Addendum E-242's counts are stale (112 rows, 280, 1,827 probes) and no row records the U-105 results (17 refused areas, the cap's 200 and 413, the 3,564-byte basis, role Public, the password scans) [addendum.md E-242, E-243] medium | low | in-story | clear
- [x] [Review][Patch] The restore part's "within 120 s" is counted in sleeps from before the restore, and `superset_restarted` is printed, not asserted [demo/tests/superset.test.sh:412-427] medium | low | in-story | clear
- [x] [Review][Patch] Two install-window cases rely on the previous case's hour file and `.env` (run order, Rule 19) [ci/tests/demo-capacity-test.test.sh:867-872] medium | low | in-story | clear
- [x] [Review][Patch] QA's pass-list model matches the raw path; the proxy matches the once-decoded path after `@badpath` and `@twice`, so `late-shipments%2fcharts` is passed (to the same read) while the test lists it refused, and moving `@badpath` below the Superset handles stays green [ci/tests/demo-superset-pass-list.test.sh:50-52,104] low | low | in-story | clear
- [x] [Review][Patch] The no-write scan of `units.sh` skips every line that holds `<address>` or `<loopback>` [ci/tests/demo-capacity-test.test.sh:935] low | low | in-story | clear
- [x] [Review][Patch] A case title claims an ownership check that is not made [ci/tests/demo-deploy-superset.test.sh:60] low | low | in-story | clear
- [x] [Review][Patch] Stale or misplaced comments: busy's wait comment sits above the install stop; `units.sh` says it prints the instance's own holder ids (now masked); the `update-abort` help is wrapped mid-sentence [demo/capacity-test.py:969; demo/units.sh:40; demo/deploy-host.sh:58] low | low | in-story | clear
- [x] [Review][Patch] Caddyfile comments say why the Superset timeouts exist and that "the static files the page loads" pass (they pass by shape) [demo/caddy/Caddyfile:10,111] low | low | in-story | clear
- [x] [Review][Patch] The first deploy clears its rollback trap before `docker compose up -d caddy gateway` [demo/deploy-host.sh:578] low | low | in-story | clear
- [x] [Review][Patch] The install-hour check passes when the first sample has no INSTALL line (fails open) [demo/capacity-test.py:698] low | low | in-story | clear
- [x] [Review][Patch] `Visitor.report` posts no filtered query and notes nothing when no bar carries a supplier, and its guard for an unusable chart list is pinned by no case [demo/capacity-test.py:517-536] low | low | in-story | clear
- [x] [Review][Patch] `wait_report`'s failure line reads a local `code` under `set -u` [demo/tests/superset.test.sh:95] low | low | in-story | clear
- [x] [Review][Patch] The E-241 to E-248 pin cannot see a duplicated row [ci/tests/demo-superset-files.test.sh:203] low | low | in-story | clear
- [x] [Review][Patch] The update-tag cases cannot tell Superset's image from the instance's: the fake answers one image for every container [ci/tests/demo-deploy-lib.sh:149; ci/tests/demo-deploy-superset.test.sh:95-124] low | low | in-story | clear
- [x] [Review][Patch] The fake `date` prints unpadded hours, so `hour_of` around `date -u +%H` is unpinned [ci/tests/demo-capacity-test.test.sh:811] low | low | in-story | clear
- [x] [Review][Patch] The `host_available_mib` assertions accept any output [ci/tests/demo-capacity-test.test.sh:835,840,850] low | low | in-story | clear
- [x] [Review][Patch] The run-level masking case names `_SYSTEM@<loopback>`, which the run never prints (its unit count is 0) [ci/tests/demo-capacity-test.test.sh:694] low | low | in-story | clear
- [x] [Review][Patch] The "host-check.sh is not changed" pin compares with HEAD, so it cannot fail once committed [ci/tests/demo-superset-files.test.sh:176] low | low | in-story | clear
- [x] [Review][Defer] The proxy sets no time limit on reading a request body on its passed POST paths [demo/caddy/Caddyfile global options] -- deferred: escalated DW-395 (proxy posture beyond U-105's "same limits as the other public reads"; the instance's passes share it). medium | med | in-story | spec-bound
- [x] [Review][Defer] `src/OcuDocket/Test/Ops/DemoSettingTest.cls` is outside the orchestrator's literal footprint grant (the spec lists it; `footprint_extensions` reports it; no epic claims the path) -- deferred: wontfix-accepted DW-396, reopen_if the merge gate flags it. low | low | out-of-footprint | clear

Rejected:
- Blind+Auditor: the scheduled outside check alerts until Superset is live -- low; the workflow is not on the default branch (DW-120 waits for the owner) and the lead's live step 1 deploys first.
- Blind: DW-190's owner reads burndown -- false; its latest trailer owns it to this story. The open DW-391 and the frontmatter `deferred:` item are the lead's adjudication gate and outside this review's edit zone.
- Blind+Auditor: spec status, counts and Auto Run Result prose are stale -- the fix edits the spec under review; `status:` is build-auto's machine state.
- Auditor: "another dataset" posts a dataset id that does not exist -- low; the demo's Superset holds one dataset, so a second is no reachable state.
- Auditor: the password scan reads the merged file system, not each layer -- low; the build takes no secret (pinned) and the password is generated on the host after it (recorded residual).
- Auditor: the grants test reads direct privileges only -- low; nothing grants a role to `OcuDocket_BiReader`, and the check needs a tier-2 change for an unreachable state.
- Auditor: the addendum's new section is outside the footprint -- false; the plan grants new rows from E-241.
- Auditor: the spec's deferred evidence, triage rows and DW-391's title describe loading Superset -- the spec under review and the append-only ledger are not edited here; the Caddyfile comment is patched above.
- Auditor: Superset's memory is a recording, not a verdict -- spec-bound (Approach and owner item 4).
- Auditor: documented deviations (ALERT wording, names-only queries, `gen_hex`, `/superset/log/`, the id pin) -- recorded in Design Notes, no defect.
- Edge: GET and HEAD passes carry an uncapped body -- low, theoretical; proxy posture.
- Edge: `update-end` drops the earlier Superset tag before the new container is healthy -- low; a tested ref rebuilds the same image, a redeploy recovers, and the lead's live outside check sees a down report; the fix adds a health wait and a tag-back branch.
- Edge: `busy` keeps `wait_clear`'s unsettled reading as the baseline -- low; it is the level the units return to, and `units-back` settles each reading and fails loudly with both numbers.
- Edge: a daily install delayed past its hour falls outside the window -- spec-bound (decided in-stage); the marker covers a running install.
- Edge: `--hold-max 0` makes `units-back` compare at once -- spec-bound ("within --hold-max").
- Edge: the install-hour stop prints no line for the other checks -- low, cosmetic; the run exits 1 with `FAIL install-hour`.
- Edge: a chart-data 200 with a dict `result` raises -- low, theoretical; Superset answers a list.
- Edge: a slow report runs past the visitor's join budget -- low; 120 s beyond the run covers the report's calls, and a slower one is worth a failure.
- Edge: a `metrics` or `groupby` string is split into characters -- low, theoretical; the report's charts carry lists (stack run).
- Edge: the daily install starts between the page check and `check_superset` -- low; a window of seconds once a day.
- Gap: `busy` has no `units-back` FAIL case -- low; the FAIL branch is pinned through `sessions` and busy's wiring by its PASS case; the stand-in models no unit left after a hold.
- Gap: AC 11's 90 s timeouts are pinned by text -- spec-satisfied; the pin has an observed mutation, and a timing test needs a slow upstream.

## Spec Change Log

- 2026-12-06 (lead, rework iteration 1, trigger owner_decision U-105): the owner kept the Superset pass-list with four conditions; ACs 8 to 11 and four `[Owner]` items added; AD-24's bullet reworded to match (blocked areas 404 at the proxy).

- 2026-12-06 (lead): AD-24 amended by the orchestrator's ruling (owner ruling U-64; veto item U-105) with the text proposed under Design Notes; status reset to ready-for-dev without re-planning (re-dispatch protocol); ACs 5 to 7 added for the ruling's conditions.

## Review Triage Log

### 2026-12-06 -- Review pass
- verdicts: 42 findings -- high 0, medium 7, low 34, false 0, maybe-false 1
- findings:
  - `[medium]` `[patch]` Edge: `check_superset` runs during the daily install, when the instance is being swapped, so a spurious ALERT is possible -- real; `outside-check.py` now prints `SKIP superset the daily install is under way` when the page kind is install, and the stand-in case asserts it
  - `[low]` `[reject]` Edge: the outside check fetches no static asset, so PASS superset can hold with a blank report -- the Superset image is pinned and the lead's live step 2 runs the browser spec through the gate; a static fetch adds a code path for a case not shown reachable
  - `[low]` `[reject]` Edge: a Superset rebuild could change chunk names so the static pattern 404s them -- the image tag is pinned so a rebuild yields the same bundle; the lead's live step 2 would show it
  - `[medium (unverified)]` `[defer]` Edge: the Superset handle has no response timeout or request body cap, so anonymous chart-data POSTs can occupy Superset workers -- the IRIS passes have none either; adding transport limits is new proxy posture (veto item) and the effect on the demo needs a measurement; see `deferred`
  - `[medium]` `[patch]` Edge: `Sample.held()` keys holders by masked id, so two holders of one account from two addresses overwrite each other and `holders_peak` undercounts -- real; `held()` now sums units, `holder_count()` counts HOLDER lines, and a probe case pins both
  - `[low]` `[reject]` Edge: the install window is read once, from the first sample, so a long run can cross into the install hour -- the spec says to read the first sample and stop before opening anything; a re-check during the run is new behavior beyond the spec
  - `[low]` `[reject]` Edge: `units-back` can overrun `--hold-max` by up to one 60 s settle -- the check compares the settled reading to the baseline; `--hold-max` bounds the hold, not the settle, and no one reads the figure to the second
  - `[low]` `[patch]` Edge: `Visitor.report` raises on a chart with no `form_data` dict or no usable query and posts nothing -- `AttributeError` is now caught and an empty query list is noted as a refusal
  - `[low]` `[reject]` Edge: the IPv6 mask matches any `x:y:z` token such as a time -- it errs toward hiding text, never toward showing an address, and no printed field holds a time
  - `[low]` `[reject]` Edge: `units.sh install_line` does not strip quotes or CR from `DEMO_INSTALL_HOUR` -- the spec reads it as `host-check.sh`'s `demo_env` does, and the file is written by `deploy-host.sh` without quotes
  - `[low]` `[reject]` Edge: a first update on a host with no Superset container leaves the new Superset image beside the earlier instance image on fall-back -- the new Superset image is built from the same Superset code and reads the instance by SQL; there is no earlier Superset tag to restore
  - `[low]` `[reject]` Edge: an existing secret that is not 64 hex characters is kept -- `install.sh` keeps an existing value the same way; the spec says generated once and kept
  - `[low]` `[reject]` Edge (claim): `gen_hex` replaces `gen_secret` for the three secrets -- `gen_secret` makes letters and digits (24 characters); the spec's format (64 hex, `install.sh`'s) needs another generator, recorded under Decided in-stage
  - `[low]` `[reject]` Edge (claim): `units-back` can run `--hold-max` plus one settle -- same as the `units-back` row above
  - `[low]` `[reject]` Edge (claim): the `superset` check does not prove the page renders -- same as the static-asset row above; the browser spec through the gate is the render proof
  - `[low]` `[patch]` Blind: two assertions in `demo-superset-files.test.sh` cannot fail (a count compared with itself; a heading compared with the empty string) -- both clauses removed
  - `[low]` `[patch]` Blind: `units.sh` install-window case printed PASS after a FAIL, and had no pass-gating flag -- a flag now gates the PASS
  - `[low]` `[reject]` Blind: the `host-check.sh` unchanged pin compares against HEAD, so it is vacuous once committed -- it guards the working tree during the story, the file has no other change path in this story, and a base comparison needs a branch that CI may not have
  - `[medium]` `[patch]` Blind: the DW-362 address scan misses the Story 18.10 spec, which held a private address in its mutation lines -- the two occurrences are reworded to `<address>` / no address; the scan keeps its five files as the spec limits
  - `[low]` `[patch]` Blind: the addendum-id pin used `tail -n 10`, so the next story's row breaks it -- it now matches the E-240 to E-248 run as a substring
  - `[medium]` `[patch]` Blind: the install page still reads chart data in the outside check -- same cause as the first Edge row; fixed by the same skip. The reconnection after the daily install stays the lead's live step 4
  - `[low]` `[reject]` Blind: the install window is checked once -- same as the Edge install-window row
  - `[low]` `[patch]` Blind: the spec's Auto Run Result read ready-for-dev while the frontmatter read in-review -- written at finalize
  - `[low]` `[reject]` Blind: addendum row E-239 is stale (it says configure writes an empty profile line) -- E-239 is a Story 18.8 row outside this story's line-limited addendum grant, and the new section's E-246 records the change
  - `[low]` `[patch]` Blind: `Visitor.report` can finish with no data call -- same fix as the Edge `Visitor.report` row
  - `[medium]` `[patch]` Gap: a Superset dial failure or 5xx passing through bare is pinned only by a comment grep -- `proxy.test.sh` (a stack with no Superset service) now asserts a bare 502, no proxy page and no `X-OcuDocket-Proxy` for the report page and a chart-data POST; observed red with the screen-error matcher widened to `/superset`
  - `[medium]` `[patch]` Gap: the first-deploy rollback when `docker compose up -d caddy gateway` fails after `./install.sh` was never run -- a `firstupfail` case in `demo-deploy-superset.test.sh` asserts exit 1 and `docker compose down`; observed red with the rollback replaced by `true`
  - `[low]` `[reject]` Gap: HEAD on the static pass and an extra named entry in the static pattern are checked as text only -- a lost or widened static pattern needs a change to the Caddyfile that the measured-path re-ask in `report` shows for a lost path; the near-miss rows cover widths; the remaining case is low and a fix adds probe rows without a measured need
  - `[low]` `[patch]` Gap: assertions that cannot fail in `demo-superset-files.test.sh` (two) -- same as the Blind row; both removed
  - `[low]` `[reject]` Gap: the `host-check.sh` pin cannot fail after the commit -- same as the Blind row
  - `[low]` `[reject]` Gap: some pins grep source wording -- each has a behavior test beside it except the two closed above
  - `[low]` `[reject]` Gap: `demo-superset.test.sh` prints SKIP and exits 0 without the `docker compose` plugin -- the plugin is required for every other stack test of the demo and `ci/stack.sh`; the model checks run wherever the tier runs
  - `[low]` `[patch]` Gap: the install-window case printed PASS after FAIL -- same as the Blind row
  - `[medium]` `[patch]` Gap: no mutation line for AC 4 (no sign-in path passed) -- observed: `/login/` and `/api/v1/security/login` passed to Superset -> `proxy.test.sh` red in the exposure check; line recorded
  - `[low]` `[reject]` Gap: no mutation line for the restore part -- the part asserts chart data answers again within 120 s; `superset_restarted` is a recording the spec does not ask to assert
  - `[low]` `[reject]` Gap: no mutation line for `four_running` in `deploy.test.sh` -- the tier-1 `demo-deploy-superset.test.sh` pins update-end's `up -d ... superset` with a mutation line already; the real deploy runs once
  - `[low]` `[patch]` Gap: the last-ten ids pin of `demo-files.test.sh` is looser -- it is the substring form the story was asked to keep; the new `demo-superset-files.test.sh` pin is now the same form
  - `[low]` `[reject]` Gap: `wait_report` waits for the chart list, not the dataset connection -- the `report` part's chart-data and browser cases follow it and passed in every run; a failed connection would fail them, not pass
  - `[low]` `[reject]` Gap: the `memory` part's fixed 20 s wait -- it affects the figure's steadiness, not a verdict; the figures are recordings
  - `[low]` `[reject]` Gap (other): the IPv6 over-match -- same as the Edge row
  - `[low]` `[reject]` Gap (other): E-239 stale -- same as the Blind row
  - `[low]` `[patch]` Gap (other): the Auto Run Result status -- written at finalize
- intent-alignment layer: descriptive only, no defect claimed; it reports the diff implements the proxy, overlay and ledger edits proved on local stacks, with the live outcomes pending the lead (as the spec says)
- patched in this pass; re-verified after the patches (see `## Verification`)

### 2026-12-06 -- Review pass (rework U-105, iteration 1)
- verdicts: 27 findings -- high 0, medium 4, low 21, false 1, maybe-false 1
- findings:
  - `[medium]` `[patch]` Blind: the image comparisons of the password test pass when a read fails or is empty -- real; each source is read first and an empty or failed read is a FAIL (positive control kept for the container's environment)
  - `[medium]` `[patch]` Gap: the same image comparisons have no read check -- same root cause and fix as the Blind row; the export is scanned in chunks and its byte count must exceed 1,000,000
  - `[medium]` `[patch]` Edge: a failed `git grep`, `docker image inspect`, `docker history` or `docker export` counts as not found -- same root cause and fix; a git failure (exit 2 or more) is a FAIL
  - `[low]` `[patch]` Blind: `git grep -I` skips tracked binary files -- real; now `-a`
  - `[low]` `[patch]` Edge: the same `-I` skip -- same fix
  - `[low]` `[patch]` Blind: the Dockerfile pin matches single lines starting ENV or ARG only -- real; continuation lines are joined and RUN is covered; mutation in `## Verification`
  - `[low]` `[patch]` Blind: no case just under the cap -- real; the refusals part builds a body of exactly the cap (expects 200 with rows) and one of cap plus one byte (413), both padded with trailing spaces
  - `[low]` `[patch]` Edge: the over-cap body was more than cap plus one byte, so the boundary was not pinned -- same fix
  - `[low]` `[reject]` Blind: the measured body size rests on one browser run -- the test fails loudly (a quarter of the cap) if the bodies grow; a fixed worst case adds a path not shown reachable
  - `[low]` `[patch]` Blind: `read ... < bodies.txt` with a missing file prints a shell error -- real; the read is guarded
  - `[low]` `[patch]` Gap (other): the same redirect order -- same fix
  - `[low]` `[patch]` Edge: the failure message expands an unset name under `set -u` -- real; the names are set first
  - `[low]` `[reject]` Blind: a duplicated `door_login` case in the outside-check test -- the repeated line is unchanged context from the earlier story, and both calls check a different property; not touched by this pass
  - `[low]` `[reject]` Blind: the monitor sends write-shaped calls (`PUT`, `DELETE`, `POST`) to the live demo -- the owner's condition names these calls; the proxy answers each 404 and Public holds no write permission; the fix is a spec edit
  - `[low]` `[reject]` Blind: the four owner boxes are ticked without an owner confirmation -- the stage prompt directs this pass to work the items; the fix is a spec edit
  - `[false]` `[reject]` Blind: the Caddyfile's no-rate-limit sentence says the screen, API, viewer and Superset share the 90 s timeouts -- `demo/caddy/Caddyfile` sets `response_header_timeout 90s` in all four upstream blocks (page, viewer, Superset and the screen's own reverse_proxy)
  - `[medium]` `[patch]` Gap: ten of the 28 new exposure rows had no tier-1 pin -- real; the ten are added to the pinned list and a mutation removed one row and went red
  - `[low]` `[reject]` Gap: a test case compares the test's own `DOORS` literal to a list of names -- harmless; the pins that read `outside-check.py` itself are in `demo-superset-files.test.sh`
  - `[low]` `[reject]` Gap (other): the cap's effect is shown only on a stack -- by design: Caddy's behavior needs the proxy; the refusals part is the stack run, and the tier-1 pin holds the text
  - `[low]` `[reject]` Edge: a quoted or commented value in `.env` would escape the password pattern -- `ci/stack.sh` and `deploy-host.sh` write bare 64-character hexadecimal values
  - `[low]` `[patch]` Edge: the shape scan misses a quoted long secret -- real; the pattern accepts an optional quote
  - `[maybe-false]` `[reject]` Edge: a chunked over-cap body might not answer 413 -- if true, low (the body is still cut by the cap); would need a stack run with a chunked POST
  - `[low]` `[reject]` Edge: the write doors are retried on a 5xx -- a door that answers 5xx is already an alert; the proxy never passes these calls
  - `[low]` `[reject]` Edge: the first failing door ends the loop -- by design: the alert names one call and status; the next run shows the next
  - `[low]` `[reject]` Edge: PATCH, OPTIONS and HEAD on write paths are not doors -- every Superset matcher names its methods, so another method falls to the final 404 handle
  - `[low]` `[reject]` Edge: `docker export` reads the merged file system, not each layer -- the build context is `superset/` only and no `ENV`, `ARG` or `RUN` can name a secret (pinned); the password is generated on the host after the build
  - `[low]` `[patch]` Edge (claim): the spec said "cap plus one byte" while the body was larger -- fixed by the cap-boundary patch above
- intent-alignment layer: descriptive only, no defect claimed; it reads the diff as the proxy-as-surface reading with tier-1 file pins and stack runs, and notes that the real-proxy answers are proved by the `report` and `refusals` stack parts and the lead's live outside check
- patched in this pass; re-verified after the patches (see `## Verification`)

## Design Notes

**Governing ADs:** AD-24 (proxy, gate, allow-list, `demo/` only, new-volume installs), AD-1 (Superset reads by SQL only; its image's pip exception), AD-16 (the demo setting's accounts), AD-17 (`install.sh` pins `bi` and the secrets; the compose file starts without `.env`), AD-12 (restore and the daily install), AD-22 and AD-23 (tiers, `ci/stack.sh` stacks). Conventions rows: Configuration (secrets only in `.env` on the host), Demo setting, Stacks (`up --bi`).

**AD conflict -- AD-24 (resolved 2026-12-06).** The orchestrator approved the amendment below (owner ruling U-64; the proxy pass-list is security posture, so it is veto item U-105 for the owner); it is in the spine, verbatim, with the marker [AMENDED 2026-12-06, Story 18.10, owner ruling U-64]. Its conditions are ACs 5 to 7. Originally: AD-24's Rule says the proxy passes only `/ocudocket/`, `/ocudocket/api` and the viewer under `/csp/sc`, and that every other path answers 404. Story 18.10's ACs, which are FR-49 under owner ruling U-64, pass the Superset report's paths and allow 403 for Superset's own refusals. The spine was amended for U-64 in AD-1 and AD-17, but not in AD-24. Recommended amendment, to the second bullet of AD-24's Rule:

> The proxy passes only `/ocudocket/`, `/ocudocket/api`, the dashboard viewer under `/csp/sc` with the resources it needs, and, to the Superset service alone, the Superset report's page and the resources and calls it needs (FR-49). Every other path answers 404; behind a passed Superset path, Superset's own refusals answer 403. Superset is on the instance's internal network and publishes no port. [AMENDED <date>, Story 18.10, owner ruling U-64]

The rest of this spec assumes that amendment.

**Decided in-stage:**
- Superset is on `inside` only. Superset reads the instance on 1972, and Caddy is already on `inside`. It needs no egress.
- Superset's paths use their natural root-relative form; there is no path prefix. Nothing in `superset/` sets one, and the epic names `/superset/dashboard/late-shipments/`. No IRIS path collides with them. `/` stays Coming soon.
- The secrets are generated on the host by `deploy-host.sh`, not sent from the workstation. "Only in the host's mode-600 env files" rules out the deploy config. A live `update` does not run `install.sh`. The format matches `install.sh`'s, so an existing value is kept by both.
- `ocudocket_bi` is treated like the service account: it is neither randomized nor listed. It is OcuDocket's own account, not one the image ships (AD-16), and its password must stay `.env`'s.
- `outside-check.py` runs the `superset` check by default. The flag that skips it exists only for stacks without Superset, and the workflow never passes it. That keeps the safe default.
- The install-hour window is that hour or the hour before it. One fixed rule, which covers runs of up to an hour.
- The masking is done at the source (`units.sh`), and `capacity-test.py` masks again everything it prints. Holder lines stay separate, so `shared` still counts.
- `host-check.sh` is unchanged. Superset's restart policy brings it back after a crash or reboot, and the outside check alerts when the report does not answer.

**Decided in-stage (implement):**
- The outside check prints the verdict word its other checks use: `ALERT superset <call> <status>` where the matrix says `FAIL superset <name> <status>` (the check counts as an alert and exits 1); the call names are `page`, `charts`, `datasets`, `chart-data`, `chart-query` and the eight doors (`sqllab`, `dashboard-list`, `chart-list`, `database-list`, `dataset-list`, `dashboard-1`, `dashboard-api-1`, `login-api`).
- The report's charts list carries each chart's `form_data` and no saved `query_context`, so the outside check and `capacity-test.py` build a names-only query from `form_data` (the columns, the x axis or the grouping, and the metric names, a row limit of 10) rather than reading a saved query.
- The page's `POST /superset/log/` (Superset's own event log, which Superset answers a visitor with no account with a redirect to its sign-in page) is not passed: the proxy answers it 404 `refused`. `superset.spec.mjs` names it as its one allowed exception and `superset.test.sh report` pins that it is the only one. The two requests of Superset's usage counter go from the browser to another site and never reach the proxy; they are not read.
- The static pattern is one case-sensitive anchored expression of seven shapes (E-241); the style files of the named entries are not passed, because only a numbered entry's style was measured.
- The grants test reads the role's privileges from `Security.SQLPrivileges` and `Security.SQLAdminPrivilegeSet` (`DirectPrivileges`) in `%SYS`: this image's `INFORMATION_SCHEMA` has no table or column privilege views. A table, view, procedure or column privilege is a row there, so one list covers them.
- `deploy-host.sh` makes the secrets with a new `gen_hex` (64 hexadecimal characters, `install.sh`'s `new_secret` format), because the host script's own `gen_secret` makes letters and digits of a given length.
- `capacity-test.py busy` gains `--hold-max` (default 300) for its `units-back`; `visitors` and `basic` do not refuse in the install window (the spec names `hold`, `sessions` and `busy`).
- The tier-1 files of the story are `ci/tests/demo-superset.test.sh` (compose model), `demo-superset-files.test.sh` (files and facts), `demo-deploy-superset.test.sh` (host steps and config); `demo-files.test.sh` changed in three pins (the services list, the install step's start of the proxy, the last-ten rows list) and `demo-outside-check.test.sh` and `demo-capacity-test.test.sh` carry the new cases (787 and 925 lines).

**Owner ruling U-105 (rework; conditions 1 to 4):**
- Condition 1: the pass-list stays the four exact shapes for the one report; the 17 refused areas of `demo/outside-check.py`'s `SUPERSET_DOORS` (sign-in page and API, the user and role screens, SQL Lab and its execute call, the chart and dataset editors, a dataset create, a chart update and delete, the four list APIs, the dashboard and its API by number) each have a row in `demo/check-exposure.sh`, with the write and import calls of charts, datasets, dashboards and databases and the editors' add and edit screens (28 rows added), each 404 `refused` in three states.
- Condition 2: `superset.test.sh report` reads the role Public inside the container and requires exactly the report's three permissions and its one dataset's access, with `AUTH_ROLE_PUBLIC` = Public; no sign-in path is passed (the refused areas include `/login/` and `/api/v1/security/login`). The admin password is read from the stack's root `.env` into a file at mode 600 and only compared (`grep -F -f <file>`, counts and verdicts printed, never the value) against every tracked file, the built image's configuration, its history and the file system of a container made from it and never started; a positive control finds it in the running container's environment, so the comparison cannot pass by finding nothing. The image build takes no secret (`superset/Dockerfile` has no `ENV` or `ARG` for one, and its context is `superset/`); a tier-1 pin holds that.
- Condition 3: the refused areas are one list in two places, `SUPERSET_DOORS` and the `AREAS` block of `superset.test.sh refusals`, and a tier-1 pin requires them equal. The outside check now requires 404 with `X-OcuDocket-Proxy: refused` and no result for each (a 403, or a 404 from Superset itself, is an alert), and the refusals part requests each through the proxy with the gate cookie.
- Condition 4: every Superset pass uses the 90 s response-header and read timeouts of the instance's passes (`supersetupstream`), and the chart-data POST, the one call with a body, is cut at `request_body { max_size 64KiB }`; a larger body answers 413 from the proxy. Measured basis: in the browser run of the report through the proxy (`superset.test.sh report`), the page made 6 chart-data posts and the largest body was 3,564 bytes, so the cap is 18 times that; the test fails unless the largest body is a quarter of the cap or less, and the refusals part shows a body of the cap plus one byte answering 413 with no result. The proxy has no per-client rate limit on any public read (the screen, the API, the viewer, the Superset report): none is added, the Caddyfile says so, and a tier-1 pin holds that no rate-limit directive exists. Superset's memory stays in `units.sh`'s MEMORY line (`superset_mib`) and in the capacity result (`superset_mib_peak`); the local figures are in E-244. This resolves the `deferred` item of this spec (no response timeout and no body cap).

**Veto-window items (working default applied):**
1. The demo's Superset admin account stays, reachable only inside the container, rather than being removed on the demo. `start.sh` needs it to import the bundle.
2. The Superset handles pass `POST /api/v1/chart/data`, the only write-shaped call. Superset refuses it for anything but the report's dataset by names.
3. The new public text is the outside check's check name and the addendum rows.

**Ledger inbox:**
- DW-185: task 1 and matrix row "Secrets".
- DW-190: the DemoSetting task and row "Demo setting".
- DW-319: the deploy task and row "Configure".
- DW-290: rows "Refusals", "Report still answers", "Not passed" and "Grants", plus the bind pin and the outside check.
- DW-354: rows "Masking", "Install hour" and "Units back".
- DW-362: the masking task.

**Rule 2:**
- `superset.spec.mjs` copies `supplier-report.spec.ts`'s logic, and `superset.test.sh` copies `bi.sh`'s request bodies, each with the reason in the Code Map.
- The `superset` check reuses `Client`, `open_gate` and `Report`.
- The secrets use `gen_secret` and `env_set`.
- The parts reuse `overlay.sh`.
- `Covered` extends its service-account skip.

**Integration ACs, Consumed-by / Consumes:**
- Consumes: Epic 8's `superset/` service and `BiReaderRole`; 18.6's outside check; 18.8's `update`, `units.sh` and `capacity-test.py`; `ci/stack.sh up --bi`.
- Integration AC: `outside-check.py` and `check-exposure.sh` (consumers) read the real Superset through the real proxy on a `--bi` overlay stack and produce `PASS superset` and the refusals (`superset.test.sh report`).
- Consumed-by:
  - Story 18.9 (the route check runs the outside check, including `superset`);
  - Epic 30 (the release deploy through `update` with `bi`; the README's demo link).

## Verification

**Commands:**
- `(loop) bash ci/tests/demo-superset.test.sh` -- all PASS
- `(loop) bash ci/tests/demo-superset-files.test.sh` -- all PASS
- `(loop) bash ci/tests/demo-files.test.sh` -- all PASS, file at 1000 lines or fewer
- `(loop) bash ci/tests/demo-outside-check.test.sh` -- all PASS
- `(loop) bash ci/tests/demo-capacity-test.test.sh` -- all PASS (and `demo-capacity-hour.test.sh` if created)
- `(loop) bash ci/tests/demo-deploy.test.sh`, then `demo-deploy-checks.test.sh`, `demo-deploy-update.test.sh` (and `demo-deploy-superset.test.sh` if created), one per call -- all PASS
- `(loop) bash ci/tests/superset-compose.test.sh` -- all PASS (unchanged file; proves DW-185 kept the local model)
- `(loop) bash ci/tests/addendum.test.sh` -- all PASS
- `(loop) bash ci/static-checks.sh` -- exit 0
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/superset.test.sh report` (timeout 600000) -- all PASS, no `demo1810r` left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/superset.test.sh refusals` (timeout 600000) -- all PASS
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/superset.test.sh restore` (timeout 600000) -- all PASS
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/superset.test.sh memory` (timeout 600000) -- all PASS, RESULT lines
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/proxy.test.sh` (timeout 600000) -- all PASS
- `(loop) TMPDIR="$SCRATCH" bash ci/tier.sh 2` (timeout 600000; split by class if it would pass 10 min) -- `BiReaderRoleTest` and `DemoSettingTest` green, method totals equal
- `(once) TMPDIR="$SCRATCH" bash demo/tests/deploy.test.sh up`, then `update`, then `update-fallback`, one per call (timeout 600000) -- all PASS
- `(once) TMPDIR="$SCRATCH" bash demo/tests/stack.test.sh`, `demo/tests/host-check.test.sh outside`, `demo/tests/capacity.test.sh hostcheck`, `demo/tests/release.test.sh demo`, one per call (timeout 600000) -- all PASS
- `(once) for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null || echo "FAIL $t"; done` and the same for `[n-z]`, one per call (timeout 600000) -- no FAIL line

`$SCRATCH` is the session scratchpad. Run one stack test per call and never two in one message. Nothing contacts the live demo.

**Lead, live** (U-37: the gate ON, Coming soon at `/`, no sudo, no spending, no DNS change, no other server):
1. `(lead, live)` `bash demo/deploy.sh --config <file> --ref <commit> update`. Pass: exit 0, `installed`, the four services running, exposure 0 failed. Record the step seconds.
2. `(lead, live)` From a workstation: `superset.spec.mjs` through the gate, then `python3 -I demo/outside-check.py https://demo.ocudocket.com`. Pass: 1 passed, `PASS superset`, 0 alerts.
3. `(lead, live)` `units.sh` with Superset idle, then `capacity-test.py visitors --superset 4`, outside the install-hour window. Record MEMORY and RESULT as rows after the local ones.
4. `(lead, live)` After the next daily install, run the outside check again. Pass: `PASS superset`, which confirms the reconnection inference. Mirror the configure change into the Contest Planner's `demo-host/deploy` notes (host_changes).

**Shared surfaces:**
- the overlay's services, networks and restart count (`demo-files` pins);
- the Caddyfile (`proxy.test.sh`, `check-exposure.sh` rows and count);
- `outside-check.py`'s `CHECKS` (`demo-outside-check.test.sh`, `proxy.test.sh` §19d, the host-check and capacity callers);
- `units.sh`'s MEMORY and holder lines (`capacity-test.py`, `demo-capacity-test.test.sh`);
- `deploy-host.sh` configure's root-`.env` lines and `update` steps (`demo-deploy*` tests);
- `DemoSetting.Listed()` (`DemoSettingTest`, install-tier `demo`);
- the role's grants (`BiReaderRoleTest`, `bi.sh`);
- the addendum's rows and `addendum.test.sh:209`;
- the `ci/tests/*.test.sh` glob and the `bash -n` list.

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Throwaway environments:**
- the stacks `demo1810r`, `demo1810f`, `demo1810s` and `demo1810m`, plus the existing tests' stacks;
- `ci/tier.sh`'s own stack;
- the projects `ocd-epic18-*`.

Each test starts and removes its own. Slot D is used read-only, if at all.

**Planned mutations (Rule 19; the implement stage observes and records each):**
- AC 1: the `/api/v1/dashboard/` list passed -> `superset.test.sh report` exposure red and the outside check's `superset` red.
- AC 1: the static pattern narrowed -> browser spec red.
- DW-290: `result_format` or HAVING check removed from `superset_config.py` -> that refusal's case red.
- DW-290: a 4th table added to `Tables` -> `BiReaderRoleTest` grants test red.
- DW-185: the iris blanks removed -> `demo-superset.test.sh` red.
- DW-190: the skip removed -> `DemoSettingTest` red.
- DW-319: the configure line back to empty -> the tier-1 profile case red.
- DW-354: the masking removed -> the masking case red. The window test inverted -> the install-hour case red.
- AC 2: `superset_mib` dropped -> the MEMORY parse case red.
- AC 3: a secret echoed by configure -> the "not in output" case red.
- DW-362: an address restored -> `demo-superset-files.test.sh` address scan red.

**Observed mutations (Rule 19, implement stage; each applied to a copy of the file in the scratchpad's folder, observed red, restored with `cp`, and `cmp` confirmed it byte-identical; `git status --short` was as before):**
- mutation: the read pattern of the Caddyfile widened to `^/api/v1/dashboard/.*$` (the dashboard list passed) -> `superset.test.sh report` red in three places: `check-exposure.sh` ("FAIL no-cookie GET /api/v1/dashboard/ answered 200" and the other two states), `outside-check.py` ("ALERT superset dashboard-list 200") and the three read pass-list patterns of the test; `demo-superset-files.test.sh` red too ("a Superset pattern is a wildcard").
- mutation: the numbered entry's pattern narrowed to `[0-9]{9}` (the static pattern narrowed) -> `superset.test.sh report` red: the browser spec fails ("the Superset spec failed") and the pass-list patterns of the entry scripts match no request.
- mutation: `"having"` taken out of `chart_data_refusal` in `superset/superset_config.py` -> `superset.test.sh refusals` red on "refusal: the visitor's own HAVING text answered 200 (result in body)", and the other eight refusals stay green.
- mutation: `SC_Data.SalesOrder` added to `Tables` of `BiReaderRole` -> `BiReaderRoleTest` red in `TestTheRoleHoldsExactlySelectOnTheThreeTables`, `TestTheRoleReadsTheThreeTablesAndWritesNothing` and `TestASecondApplyChangesNothing` (3 of 7); a column privilege (`GRANT SELECT (uid) ON SC_Data.SalesOrder`) and an `INSERT` on `SC_Data.Supplier` each turned the new grants test red alone or with the write-test (the grants were revoked afterwards and the 7 methods were green again).
- mutation: the BI account's skip taken out of `DemoSetting.Covered` -> `DemoSettingTest` red (3 of 9: `TestCoveredOnTheImagesAccounts`, `TestCoveredLeavesNoAccountOutAndNeverTheServiceAccount`, `TestSecureAndListedLeaveNoLocalAccountOut`), green again with the skip.
- mutation: the iris service's `environment:` blanks removed from `docker-compose.yml` -> `demo-superset.test.sh` red ("DW-185 local: iris SUPERSET_SECRET_KEY is not empty; ..."); `ports: !reset []` taken out of the overlay's Superset override -> the same test red ("demo overlay: superset publishes [...]").
- mutation: `COMPOSE_PROFILES ""` written in place of `bi` by `deploy-host.sh configure` -> `demo-deploy-superset.test.sh` red on the three profile states; a secret echoed by configure -> "no secret value is in the step's output" red; `docker compose up -d caddy gateway` taken out of the install step -> "the first deploy exits 0, and ./install.sh is followed by docker compose up -d caddy gateway" red; the Superset tag-back taken out of `update_restore` -> "update-abort tags both earlier images back" red; `update-build` back to `build iris` -> "update-build builds iris and superset" red; `SUPERSET_*` taken out of `deploy.sh`'s refusal -> the four refused-config cases red (the unknown-name layer still refuses, so the cases pin the secret message).
- mutation: the masking taken out of `capacity-test.py` (`mask_addresses` returns its text) -> `demo-capacity-test.test.sh` red on the masking cases; the window test inverted in `capacity-test.py` -> the install-hour and masking cases red (14 of the new block); the MEMORY parse of `superset_mib` dropped -> "memory: superset_mib and host_available_mib of the sample reach RESULT visitors" red; `units_back` made to pass whatever the units -> "units-back: units still held when --hold-max passes fail units-back" red.
- mutation: the masking taken out of `units.sh` -> the sample case red; the window test inverted -> the INSTALL cases red (4); `superset_mib` dropped from the MEMORY line -> the sample cases red (3).
- mutation: the door loop of `check_superset` skipped -> `demo-outside-check.test.sh` red (12 cases: the order of the calls and each open door).
- mutation: a private address put back in the addendum row E-242 -> `demo-superset-files.test.sh` red (its DW-362 address scan names the row).
- mutation (review pass): the screen-error matcher widened to `^/(ocudocket|superset)(/|$)` -> `demo/tests/proxy.test.sh` red ("Superset unreachable, report page: 503, proxy header 'fresh'"); restored, `cmp` identical.
- mutation (review pass): `|| rollback ...` after `up -d caddy gateway` in `step_install` replaced by `|| true` -> `demo-deploy-superset.test.sh` red (the `firstupfail` case); restored, `cmp` identical.
- mutation (review pass, AC 4): handles passing `/login/` and `/api/v1/security/login` to Superset added before the final refuse -> `demo/tests/proxy.test.sh` red in the exposure check (`GET /login/` answered 200 or 502, not a 404 from the proxy); restored, `cmp` identical.
- mutation (review pass, AC 3): `echo "$value"` added after the secret is written in `step_configure` -> `demo-deploy-superset.test.sh` red (the "not in output" and first-deploy cases); restored, `cmp` identical.
- mutation (review pass, AC 2): `superset_mem = None` in `parse_sample` -> `demo-capacity-test.test.sh` red (the memory case and `visitors --superset 2`); restored, `cmp` identical.
- mutation (review pass): the install skip in `outside-check.py` replaced by `if False:` -> `demo-outside-check.test.sh` red (the install-page `superset` case); restored, `cmp` identical.
- mutation (review pass): `held()` back to overwriting a shared masked id -> `demo-capacity-test.test.sh` red (the two-holders probe); restored, `cmp` identical.
- mutation (rework U-105, condition 4): the Superset snippet's timeouts changed from 90s to 600s -> `demo-superset-files.test.sh` red ("the Superset upstream's timeouts") and `demo-files.test.sh` red ("the proxy's transport timeouts"); restored, `cmp` identical.
- mutation (rework U-105, condition 4): the `request_body { max_size 64KiB }` block removed -> `demo-superset-files.test.sh` red (the body-cap handle and the cap value, 2 cases); with the block removed on a `--bi` stack, `superset.test.sh refusals` red ("an over-cap chart-data body answered 400"); restored, `cmp` identical.
- mutation (rework U-105, condition 4): `max_size 64KiB` changed to `1024KiB` -> `demo-superset-files.test.sh` red (the cap between 16 and 256 KiB); the comment that says the proxy sets no per-client rate limit changed to name a `rate_limit` -> the same test red; restored, `cmp` identical.
- mutation (rework U-105, condition 1): the row `PUT /api/v1/chart/1` removed from `demo/check-exposure.sh` -> `demo-superset-files.test.sh` red ("condition 1: rows of check-exposure.sh"); restored, `cmp` identical.
- mutation (rework U-105, condition 3): the `sqllab-execute` line removed from the `AREAS` block of `demo/tests/superset.test.sh` -> `demo-superset-files.test.sh` red (the two lists differ); the `chart-delete` door removed from `SUPERSET_DOORS` -> the same test red in 3 cases (the lists differ, the door list lacks the named area, the methods); restored, `cmp` identical.
- mutation (rework U-105, condition 3): the door loop of `check_superset` skipped -> `demo-outside-check.test.sh` red (56 cases); the `chart-update` door removed -> red (4 cases); the 404-with-refused-header rule loosened to accept a 403 or no proxy header -> red (34 cases: each door that answers 403 or 404 without the header must alert); restored, `cmp` identical.
- mutation (rework U-105, condition 3): with the refusals part on a `--bi` stack, a handle that passes `GET /users/list/` to Superset and no body cap -> `superset.test.sh refusals` red ("refused area users-screen: GET /users/list/ answered 302") and the over-cap case red; restored, `cmp` identical.
- mutation (rework U-105, condition 2): `ENV SUPERSET_ADMIN_PASSWORD=...` added to `superset/Dockerfile` -> `demo-superset-files.test.sh` red (the image build takes no secret); a 48-character value given to `SUPERSET_ADMIN_PASSWORD` in `demo/.env.example` -> red (the secret-value scan and the example-files pin); `cat "$pwfile"` added to the password case of `superset.test.sh` -> red ("the password test" pin: the value must never be printed); restored, `cmp` identical.
- mutation (rework U-105, condition 2): on a `--bi` stack, `can_write` on `Chart` added to the role Public in the running Superset -> `superset.test.sh report` red ("the role Public holds ... can_write|Chart"); the admin password appended to a tracked file (`superset/sco-data.uuid`, then `git checkout --` restored it) -> `report` red ("the admin password is in a committed file"); the test script restored from a backup, `cmp` identical.
- mutation (rework U-105 review pass): the row `POST /api/v1/chart/import/` removed from `demo/check-exposure.sh` -> `demo-superset-files.test.sh` red ("missing row", "condition 1: rows of check-exposure.sh"); a continued `ENV A=b \` line followed by `SUPERSET_ADMIN_PASSWORD=x` appended to `superset/Dockerfile` -> the same test red ("the Superset Dockerfile or its build context"); both restored with `cp`, `cmp` identical. The image-source guards and the exact cap and cap-plus-one bodies are stack-side: `superset.test.sh report` and `refusals` pass after the patches (44 and 40 cases), and the cap's pinning mutation stays the removed `request_body` block above (over-cap case red); a one-byte boundary is not demonstrable in a KiB setting.

**QA stage (2026-12-06)**

Files added or changed by QA (all uncommitted):
- `ci/tests/demo-superset-pass-list.test.sh` (QA, new): runs the four Superset matchers of `demo/caddy/Caddyfile` (method and anchored pattern) against the report's shapes (must pass, to one matcher only), 226 near misses and other doors (none may pass), and every row of `demo/check-exposure.sh` and `demo/release-paths.txt` with its own method (none may pass). It closes a gap: the structural pins of `demo-superset-files.test.sh` did not fix the language of the static pattern, so `(chunk\.js|woff2|map)` passed every tier-1 test.
- `demo/check-exposure.sh` (QA): 7 rows for the dot-segment and encoded forms that start at a passed Superset path (AC 5, AC 6); proved 404 `refused` in three states on a `--bi` stack (`superset.test.sh report`, 44 pass, 1932 probes).
- `ci/tests/demo-capacity-test.test.sh` (QA): the stand-in door can report different memory while a session holds a unit (`<name>_busy` flags), and a new case pins `mem_peak_mib` as a peak, `superset_mib_peak` as a peak and `host_available_min_mib` as a minimum (AC 2). Before, every sample carried one value, so `min` turned into `max` stayed green.

QA mutations (Rule 19; each applied to the file, observed red, restored with `cp`, `cmp` identical, `git status --short` as before):
- mutation (QA, AC 1): `or not rows` taken out of the chart-data check of `check_superset` in `demo/outside-check.py` -> `demo-outside-check.test.sh` red ("superset: chart data with no row").
- mutation (QA, AC 2): `host_min = min(host_avail)` turned into `max(...)` in `demo/capacity-test.py` -> first run green (the gap above), then with the new case `demo-capacity-test.test.sh` red ("memory (QA): readings that move ...").
- mutation (QA, AC 3): `log configure "made $name=$value"` added after a secret is written in `step_configure` of `demo/deploy-host.sh` -> `demo-deploy-superset.test.sh` red ("no secret value is in the step's output or in demo/log/deploy.log" and the first-deploy case).
- mutation (QA, AC 4): a handle passing `GET`/`POST /login/` to `superset:8088` added before the final refuse in `demo/caddy/Caddyfile` -> `demo-superset-files.test.sh` red ("the Superset upstream snippet or its four imports").
- mutation (QA, AC 5): the end anchor `$` taken off `supersetpage` -> `demo-superset-files.test.sh` red (the matcher and the exact path); the static pattern widened to `(chunk\.js|woff2|map)` -> `demo-superset-pass-list.test.sh` red (`/static/assets/<hash>.map` is passed; the static family and the near-miss case); `supersetread` widened with `[a-z/]*` -> the same file red (reads family, 3 cases).
- mutation (QA, AC 6): the row `GET /api/v1/dashboard/1` taken out of `demo/check-exposure.sh` -> `demo-superset-files.test.sh` red ("check-exposure.sh lacks rows", "condition 1: rows").
- mutation (QA, AC 7): `outside` added to the networks of the Superset override in `demo/compose.yml` -> `demo-superset.test.sh` red ("superset networks ['inside', 'outside']; superset is on outside").
- mutation (QA, AC 8): `PUT DELETE` added to the methods of `@supersetdata` -> `demo-superset-files.test.sh` red ("the methods of the Superset matchers").
- mutation (QA, AC 9): `ARG SUPERSET_ADMIN_PASSWORD` added to `superset/Dockerfile` -> `demo-superset-files.test.sh` red ("the Superset Dockerfile or its build context").
- mutation (QA, AC 10): the check of `"result"` and `"ids"` in a door's 404 body taken out of `check_superset` -> `demo-outside-check.test.sh` red ("a 404 that holds a result is not shut").
- mutation (QA, AC 11): `read_timeout 90s` of `(supersetupstream)` turned into `0s` -> `demo-superset-files.test.sh` red ("the Superset upstream's timeouts"). (A first try hit the instance's own snippet, line 87, and stayed green: that snippet is not this story's.)

QA runs after the last change: `demo-superset-pass-list` (28 pass), `demo-superset-files` (115), `demo-superset` (8), `demo-outside-check` (255), `demo-capacity-test` (124), `demo-deploy-superset` all pass; `superset.test.sh report` 44 pass with the new rows. `mutations_demonstrated=11` (one per AC 1 to 11, plus extra on AC 5).

**Code review (2026-12-06)**

- `(loop) bash ci/tests/demo-superset-pass-list.test.sh` -- all PASS (QA's file; it runs in the `ci/tests` glob too).

Review patches (uncommitted, beside QA's): `ci/tests/demo-capacity-test.test.sh`, `ci/tests/demo-deploy-lib.sh` (the fake answers each container's image and can send a hangup during `up`), `ci/tests/demo-deploy-superset.test.sh`, `ci/tests/demo-superset-files.test.sh`, `ci/tests/demo-superset-pass-list.test.sh`, `demo/capacity-test.py`, `demo/units.sh` (comment), `demo/deploy-host.sh`, `demo/caddy/Caddyfile` (comments only), `demo/tests/superset.test.sh`, and the addendum's rows E-242 and E-243 (the U-105 results and the current counts).

Review mutations (Rule 19; each applied to the file, observed red, restored with `cp`, `cmp` identical, `git status --short` as before):
- mutation (review, AC 5 and 6): `//` taken out of `@badpath` in `demo/caddy/Caddyfile` -> `demo-superset-pass-list.test.sh` red (five doubled-slash near misses passed, the page and static families, the check-exposure row `GET /superset/dashboard/late-shipments//`); the `@badpath` handle moved below the Superset handles -> red ("@badpath and @twice ... come before the Superset handles").
- mutation (review, U-95): a 172.20.x.x fixture put back in the masking probe -> `demo-superset-files.test.sh` red ("U-95: ..."); an E-243 row repeated after E-248 -> red ("the rows of the addendum are ...").
- mutation (review, DW-319): `trap - HUP INT TERM` put back above `docker compose up -d caddy gateway` in `step_install` -> `demo-deploy-superset.test.sh` red ("a hangup while the first deploy starts the proxy and the gateway rolls back"); Superset's image read from the instance's container (`$cid` for `$sid` in `step_update_tag`) -> red ("update-tag tags ... each from its own container").
- mutation (review, DW-354 and AC 2; one run, each case named): `hour_of` taken off `date -u +%H` in `demo/units.sh` -> `demo-capacity-test.test.sh` red on the INSTALL cases ("DEMO_INSTALL_HOUR=5 at hour 5: ... now=05 window=no", the last-line, no-env and marker cases); a write (`>"$root/demo/state/masked"`) put on the `<address>` line of `mask` -> red ("demo/units.sh writes a file or runs sudo, ssh, scp or rsync", and the sample case); the no-INSTALL-line stop taken out of `install_window_stop` -> red ("a sample with no INSTALL line stops sessions ..."); `Visitor.report`'s note for a missing supplier made a no-op -> red ("chart data with no supplier ... report-filtered"); its `if not queries` guard taken out -> red ("a chart list with no chart to query ... report-charts").
- not mutated: the restore part's new bound and restart assertion (stack-side; they hold E-245's recorded figures).

Runs after the review patches: `demo-superset-pass-list` 30 PASS; `demo-superset-files` 125; `demo-capacity-test` 127 (exit 0); `demo-deploy-superset` 29; `demo-deploy` 105; `demo-deploy-checks` 50; `demo-deploy-update` 86; `demo-files` 625 (989 lines); `addendum` 137; `ci/static-checks.sh` exit 0; `TMPDIR="$SCRATCH" bash demo/tests/superset.test.sh restore` on `demo1810s`: chart data 200 again 9 s after the restore began, `superset_restarted=no`, teardown clean (its shared prelude ran the patched `wait_report`). Not re-run: `report`, `refusals`, `memory` and `proxy.test.sh` (the patches touch only Caddyfile comments, the restore part and a failure message there; `bash -n` passes).

## Auto Run Result

Status: done
Blocking condition: none
footprint_extensions: docker-compose.yml (DW-185); src/OcuDocket/Ops/DemoSetting.cls and src/OcuDocket/Test/Ops/DemoSettingTest.cls (DW-190); src/OcuDocket/Test/Ops/BiReaderRoleTest.cls (DW-290; BiReaderRole.cls and superset/** are unchanged); _bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md (rows E-120, E-122 and E-132 by line, and the new section with E-241 to E-248); ci/tests/addendum.test.sh (line 209's needle); _bmad-output/implementation-artifacts/spec-1-13-the-demo-setting-inside-the-instance-and-what-a-sign-in-cost.md (L403, L421, L422) and spec-8-3-open-iris-bi-dashboards-whose-figures-agree-with-the-tiles.md (L346, L364, L376). The rest is under demo/** and ci/tests/demo-*.
followup_review_recommended: false

Summary: Superset runs on the demo overlay on the internal network only, with no published port. The proxy passes exactly four Superset shapes to `superset:8088` through the gate: the report page, the measured static files, the three reads by the report's slug, and the chart-data POST. Every other Superset path answers 404 `refused`, and `check-exposure.sh` has 112 new rows for it in three states. The outside check has a `superset` check with `--no-superset`, and it skips while the daily install is under way. The six ledger items are fixed: DW-185 (the instance's Superset secrets blanked), DW-190 (the BI account is covered by neither list), DW-319 (`deploy-host.sh` sets `bi` and generates the three secrets once), DW-290 (the grants test and nine refusals proved through the proxy), DW-354 (masking, the INSTALL and MEMORY lines, the hold refusal, `install-hour`, `units-back`, `--superset`) and DW-362 (addresses masked). Addendum rows E-241 to E-248 hold the local figures; the live ones read pending the lead.

Files changed: see the diff; outside `demo/**` and `ci/tests/demo-*` they are the `footprint_extensions` line above. New files: `demo/tests/superset.test.sh`, `demo/tests/browser/superset.spec.mjs`, `ci/tests/demo-superset.test.sh`, `ci/tests/demo-superset-files.test.sh`, `ci/tests/demo-deploy-superset.test.sh`.

Review: 42 findings from three layers (the intent-alignment layer reported no defect): 0 high, 7 medium, 34 low, 1 maybe-false. Patches applied: 17 rows (7 distinct fixes, each pinned and with a mutation line): the outside check's install skip, `Sample.held` summing shared masked ids with `holder_count`, `Visitor.report` guards, the two cannot-fail assertions, the PASS-after-FAIL gate, the tail-n-10 pin, the address in this spec, the bare-502 case in `proxy.test.sh`, and the `firstupfail` deploy case. Deferred: 1 (proxy timeout and body cap, medium, unverified). Rejected with reasons: 24, each recorded in the triage log. Follow-up review recommended: false (no high patched, one medium patch pair on the install skip and the held sum, each tested).

Verification performed (all after the last patch unless noted): `demo-superset`, `demo-superset-files`, `demo-files` (989 lines), `demo-outside-check`, `demo-capacity-test` (931 lines), `demo-deploy`, `demo-deploy-checks`, `demo-deploy-update`, `demo-deploy-superset`, `superset-compose`, `addendum` and `ci/static-checks.sh` all pass. Stack tests: `superset.test.sh report` (36 pass) and `memory` pass after the last patch; `proxy.test.sh` passes (690); `host-check.test.sh outside` and `capacity.test.sh hostcheck` pass. Before the review patches, the implement stage ran `refusals`, `restore`, `deploy.test.sh up|update|update-fallback`, `stack.test.sh`, `release.test.sh demo`, the `ci/tests` sweeps and `ci/tier.sh 2` (59 classes, 521 methods, `BiReaderRoleTest` and `DemoSettingTest` green); none of the patches touched those files. Local figures: Superset idle 258 MiB, in use 344 MiB peak; instance 1,414 MiB idle.

Residual risks: the live outcomes are the lead's (`(lead, live)` lines): the report through the gate on the host, memory with `host_available_mib`, and that Superset serves after the daily install on a new volume (an inference until the live outside check). `POST /superset/log/` (the page's event log) is refused and shown in the browser spec as the one allowed refusal. Superset's usage counter calls another site from the visitor's browser; it never reaches the proxy and is unchanged.

### Rework pass U-105, iteration 1 (this pass only)

Summary: the four `[Owner]` items are done: 28 more 404 rows in `demo/check-exposure.sh`; `SUPERSET_DOORS` holds 17 refused areas, each required to answer 404 from the proxy, and `demo/tests/superset.test.sh refusals` asks the same list; the admin-password and role-Public tests in the `report` part; the Superset upstream's 90 s timeouts and a 64 KiB body cap on the chart-data POST, with the no-rate-limit statement.

Files changed outside the story's earlier list: none beyond `demo/caddy/Caddyfile`, `demo/check-exposure.sh`, `demo/outside-check.py`, `demo/tests/superset.test.sh`, `demo/tests/browser/superset.spec.mjs`, `ci/tests/demo-outside-check.test.sh`, `ci/tests/demo-superset-files.test.sh` and `ci/tests/demo-files.test.sh` (pins only). No `footprint_extensions` are added.

Review: 27 findings: 0 high, 4 medium, 21 low, 1 false, 1 maybe-false. Patches applied: 14 rows (7 root causes): the password test's image reads, `git grep -a`, the Dockerfile pin, the cap boundary cases, the guarded read, the ten unpinned rows and the quoted-secret scan. Deferred: none. Rejected: 13 rows, with their reasons in the triage log.

followup_review_recommended: false (no patched high).

Verification: `demo-superset`, `demo-superset-files`, `demo-files` (989 lines), `demo-outside-check`, `addendum`, `superset-compose` and `ci/static-checks.sh` pass; `superset.test.sh report` (44 pass) and `refusals` (40 pass) pass after the patches; the subagent's earlier run of `proxy.test.sh` (690 pass) preceded the review patches, which did not touch the proxy.

Residual risks: live outcomes stay the lead's. The password comparison reads the merged file system of the image, not each layer; the build takes no secret. A chunked over-cap body is untested.
