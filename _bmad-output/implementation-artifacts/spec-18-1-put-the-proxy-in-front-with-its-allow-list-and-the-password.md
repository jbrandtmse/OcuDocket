---
title: 'Story 18.1: Put the proxy in front, with its allow-list and the password gate'
type: 'feature'
created: '2026-12-02'
status: 'done'
baseline_revision: 'fb6f3e16e0587dd7d3d14d0c68a7eba6fa5371b4'
baseline_commit: 'fb6f3e16e0587dd7d3d14d0c68a7eba6fa5371b4'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-18-context.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** The online demo needs a front door: today `demo/` holds only `.gitkeep`, and the instance, run by the root `docker-compose.yml`, publishes its whole web server (Management Portal, `/api/*`, `/csp/sys`, the Analyzer, the Architect) on a host port. Nothing yet keeps the demo private before the release, refuses the platform's password-change page, or keeps the instance off the internet.

**Approach:** Add a Compose overlay in `demo/` that puts Caddy 2.11.9 in front of the same install with the demo setting on. The overlay moves the instance onto an internal network with no host port. A second Caddy container on that network is the instance's only way out, and it passes only the weather source's forecast call. The proxy's Caddyfile holds a strict allow-list, the password gate (switched by one value), the `Origin` rewrite and the password-page refusal. The demo's address, its TLS and every secret are configuration. Local tests run on `localhost` with Caddy's internal CA, and Story 18.2 deploys the same files to `demo.ocudocket.com`.

## Boundaries & Constraints

**Always:**
- Use the image `caddy:2.11.9`, pinned exactly, for both the proxy and the gateway. Add no other image.
- Activate the overlay by the line `COMPOSE_FILE=docker-compose.yml:demo/compose.yml` in the root `.env`. Then `./install.sh` and `./reset.sh` run unchanged, and the install is the same install as a local one (AD-12, AD-17).
- The overlay changes nothing inside the instance. Its `iris` block only removes the published port (`ports: !reset []`) and sets the networks. Nothing in `demo/` sets anything on a running instance (AD-16, AD-24). The weather address reaches the instance as the installer's existing `OCUDOCKET_WEATHER_SOURCE` value, recorded at install.
- Every refusal the proxy makes carries the header `X-OcuDocket-Proxy` (`refused`, or `gate` for the gate page), so a test can tell a proxy answer from an IRIS answer.
- The allow-list is evaluated before the gate. A path outside it answers 404 whether or not the gate cookie is sent and whether or not the caller is signed in.
- The proxy passes `Authorization` untouched. Its access log deletes `Authorization`, `Cookie`, `Set-Cookie` and the gate's password header.
- Secrets (the gate password and the gate cookie's value) live only in the host's `demo/.env`, mode 600. That file is gitignored. The instance's container never loads it, because the instance loads only the root `.env`. Tests generate throwaway values and never print them.
- Proxy values use the prefix `DEMO_`. The prefix `OCUDOCKET_` stays the installer's (AD-17).
- Caddy rules (lesson 4): inside a `handle` block a redirect is written `redir * <target> 302`. Mount the `demo/caddy/` and `demo/gateway/` folders, never a single file. Keep `admin off`. After a Caddyfile change, run `docker compose restart caddy`. After a change to `demo/.env`, run `docker compose up -d caddy`.
- Every page the proxy serves loads nothing from another site. The proxy holds its own copies of the mark and font files, byte-identical to `web/public/`, with the OFL texts beside the fonts.

**Never:**
- Do not edit `src/`, `python/`, `web/`, `contract/`, `data/`, `expected/`, `mcp/`, `install.sh`, `reset.sh`, `docker/`, `Dockerfile` or the root `docker-compose.yml`. A need there is a `## Clarification Needed`.
- Do not connect to any remote server or DNS/hosting API, and do not request a public certificate. Do not run any `ssh`, `scp` or `rsync`. The weather source is a local stand-in in every test.
- Do not use HTTP Basic for the gate. Do not strip or rewrite `Authorization`.
- Do not hard-code the weather source's host or path. Story 7.3 owns them; they are `DEMO_WEATHER_UPSTREAM` and `DEMO_WEATHER_PATH`.
- Do not add a sidecar filter or a new language runtime image.
- The dashboard render check, the license units and the 10-visitor measurement are Story 18.8's. The starting-fresh and busy pages are Story 18.3's. The host check is Story 18.4's. The live host is Story 18.2's.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Allowed screen | GET `/ocudocket/…` with the gate cookie | Passed to `iris:52773` | No error expected |
| Allowed API | any method `/ocudocket/api` and `/ocudocket/api/…` with the cookie | Passed. `Authorization` and the body arrive unchanged | IRIS's own 401 passes through |
| Viewer allow-list | GET of the measured viewer paths (Design Notes), POST only to `/csp/sc/%25CSP.Broker.cls` | Passed | Any other method on a page path: 404 `refused` |
| Outside the list | any path not on the list, among them `/csp/sys/…`, `/api/…`, `/csp/broker/…`, `/csp/documatic/…`, `/csp/user/…`, `/isc/…`, `/ui/interop/…`, `/csp/sc/EnsPortal.*`, `_DeepSee.UI.Analyzer.zen`, `_DeepSee.UserPortal.Analyzer.zen`, `_DeepSee.UI.Architect.zen`, `_DeepSee.UI.MDXQuery.zen`, `_DeepSee.UI.MDXExcel.zen?MDX=…`, `_DeepSee.UI.Dialog.CubeBuild.zen`, `_CSP.UI.Portal.About.zen` | 404 with `X-OcuDocket-Proxy: refused`, with and without the cookie, with a Bearer token and with the dashboard session cookie | Never reaches IRIS |
| Root | GET `/`, `demo/home/` empty | `302` to `/ocudocket/` | — |
| Root, home page | GET `/`, `demo/home/index.html` present (the host's Coming soon page until launch) | `200` from `/srv/home`, no gate, `Cache-Control: no-cache`; a top-level file present there is served too; any other path keeps the allow-list | — |
| Password page | `%CSP.PasswordChange.cls` or `%CSP.UI.Portal.Dialog.ChangePassword.cls` under `/csp/sc/`, `/ocudocket/` or `/ocudocket/api/`: plain, `%25`-encoded, lower, upper and mixed case, a letter percent-encoded (`Pass%77ord`), a letter double-encoded (`%2577`), with a dot segment or a double slash, as GET and as a POST with a 64 KB body | 404 `refused`. A second request on the same keep-alive connection is answered correctly | No desync |
| Password fields in a query | `IRISOldPassword`, `CacheOldPassword`, `IRISPassword`, `IRISUsername` as query keys on any passed path | 404 `refused` | — |
| Double encoding | a once-decoded path that still holds `%`, other than the two allowed `%CSP.Broker.cls` and `%ZEN.SVGComponent.svgPage.cls` paths | 404 `refused` | — |
| Gate, page | gate on, no or wrong cookie, GET or HEAD of an allowed non-API path | The gate page at the requested address (no redirect), `Cache-Control: no-cache`, `X-OcuDocket-Proxy: gate` | — |
| Gate, API | gate on, no cookie, `/ocudocket/api…`, or any non-GET/HEAD | 403 `refused`, so a 401 always comes from the platform | — |
| Gate, right password | POST `/_demo/gate` with header `X-OcuDocket-Gate: <password>` | 204 and `Set-Cookie: ocudocket_gate=<DEMO_GATE_COOKIE>; Path=/; HttpOnly; Secure; SameSite=Lax; Max-Age=2592000`. The page reloads the asked-for address | — |
| Gate, wrong password | a wrong, empty or prefix-only password, or a cookie value that only starts with the right one | 403, no `Set-Cookie`, still gated | — |
| Gate off | `DEMO_GATE=off` (exactly) in `demo/.env`, after `docker compose up -d caddy` | Allowed paths pass with no cookie, and the allow-list is unchanged | Any other value, or none, keeps the gate on |
| Origin | POST with `Origin: https://<host[:port]>` equal to the request's own address, on `/ocudocket/api…` or the broker | Arrives at IRIS as `Origin: http://<host[:port]>` | Any other `Origin` passes unchanged |
| Gateway, forecast | from inside `iris`: GET `http://gateway:8090<DEMO_WEATHER_PATH>…` | Forwarded to `DEMO_WEATHER_UPSTREAM` with its query. The upstream's answer and status come back, and the gateway's access log holds the status | — |
| Gateway, refusal | from inside `iris`: the gateway on another path or method, the stand-in's own address, a TEST-NET address (192.0.2.1) | 403 from the gateway, or the connection fails. The instance has no other route | — |

</intent-contract>

## Code Map

- `docker-compose.yml` -- READ-ONLY base: service `iris` (build `.`, `env_file .env`, ports `127.0.0.1:${OCUDOCKET_WEB_PORT:-52773}:52773`, volume `durable`, healthcheck reads the ready marker). The overlay leaves it as it is; `ci/static-checks.sh` pins it at lines 94-101.
- `install.sh`, `reset.sh` -- READ-ONLY. Each unsets the shell's `COMPOSE_FILE`, so the root `.env` decides it. Each waits on `docker compose ps`/`exec`, never on an HTTP port, so both work with the overlay. `install.sh` still pins `OCUDOCKET_WEB_PORT` (unused under the overlay; it prints a localhost address that does not apply on the demo).
- `ci/stack.sh` -- the only way to start an instance. `up --name N --env OCUDOCKET_DEMO=1 --env OCUDOCKET_WEATHER_SOURCE=…` (only `OCUDOCKET_*` names) prints `project= dir= port= url=`. Then `session --name N SC` and `down --name N`. The project is `ocd-epic-18-<N>`, and its folder is under `$TMPDIR/ocd-stacks`. Run it with `TMPDIR`=scratchpad.
- `ci/install-tier.sh` -- READ-ONLY patterns to reuse (copy the small helpers; it is not a library): `signin_read` L2697-2716 (reads `sign-in.json`, never prints the password), `demo_login` L2718, `http` L366, `json` L374, `portal_asks` L477-481, and the stack start with `--env OCUDOCKET_DEMO=1` at L2738.
- `ci/tests/reset-sh.test.sh:1-24` -- the shape of a hermetic tier-1 test: a header with "Pins:" and "Needs", `set -u`, `pass`/`fail`, and `[ "$fails" -eq 0 ]` last. The CI `static` job (`.github/workflows/ci.yml:33-40`) runs every `ci/tests/*.test.sh`, so a file there must not need Docker.
- `ci/tests/addendum.test.sh` -- READ-ONLY. It pins addendum rows up to E-126. New rows must keep it green; pin our rows in `ci/tests/demo-files.test.sh` instead.
- `web/browser/demo.spec.ts:46-60`, `web/browser/sign-in.spec.ts:312-340` -- READ-ONLY patterns. "Enter the demo" is `ocu-sign-in ocu-button-primary button`. Tokens live in `sessionStorage['ocudocket.session']`. A new tab holds no token and shows the sign-in (EXPERIENCE.md:383). `web/playwright.config.ts` runs Chromium with one worker. `web/node_modules` is not installed in the worktree: run `npm ci --ignore-scripts` in `web/` (gitignored), and the browsers are in `~/Library/Caches/ms-playwright`.
- `web/public/OcuDocket-Mark-light.png`, `web/public/OcuDocket-Mark-dark.png`, `web/public/fonts/{Inter-Regular,Inter-SemiBold,Montserrat-Bold}.woff2`, `web/public/fonts/OFL-{Inter,Montserrat}.txt` -- the sources to copy byte for byte.
- `web/src/app/shell/brand.component.html` and `sign-in.component.{html,css}` -- the look to copy by hand: the wordmark "Ocu" in `ink` and "Docket" in `#E04B2D`, Montserrat 700 24/32; the mark 36 px high; a 440 px panel with 24 px padding; the field min-height 48 px with radius 8; full-width buttons.
- `_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/DESIGN.md:8-71,463-494,1098-1104` -- the token values (`canvas` #F3F6F9/#0D2033, `surface` #FFFFFF/#122D44, `ink` #102840/#F1F4F8, `ink-muted` #44576E/#AEBBCB, `line-strong` #6F8197/#6E859B, `action` #1B696A/#4BBBBD, `on-action` #FFF/#0A1826, hover #145556/#66C9CB; `display` Montserrat 24/32 700; `body` Inter 18/26 400; button Inter 600 18/26, min-height 48, padding 0 28, border 1.5, radius 8) and the section "The proxy's pages".
- `src/OcuDocket/Core/Config.cls:23-24,91-93,202-205` -- READ-ONLY. `OCUDOCKET_WEATHER_SOURCE` is empty or an `http(s)://` address, recorded at install. Story 7.3 owns how it is used.
- `~/git/contests/contest-49/demo-host/deploy/caddy/Caddyfile.gated` -- READ-ONLY worked example: the site block, the log filter, the header block, the `Origin` rewrite on the API, `handle_errors`. Copy no names, addresses or comments.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- add the story's rows after E-126 (section 2) and update section 3.

## Tasks & Acceptance

**Execution:**
- `demo/compose.yml` -- Create the overlay. Services:
  - `iris`: `ports: !reset []`, and networks `inside` only.
  - `caddy`: `caddy:2.11.9`, `restart: unless-stopped`, `env_file: demo/.env` (required), ports `${DEMO_BIND:-0.0.0.0}:${DEMO_HTTP_PORT:-80}:80`, `…:${DEMO_HTTPS_PORT:-443}:443` and `443/udp`. Volumes: `./demo/caddy:/etc/caddy:ro`, `./demo/site:/srv/demo:ro`, and the named volumes `caddy-data` and `caddy-config`. Networks `outside` and `inside`. It depends on nothing, so it serves while `iris` restarts.
  - `gateway`: `caddy:2.11.9`, `restart: unless-stopped`, `env_file: demo/.env`, `./demo/gateway:/etc/caddy:ro`, networks `inside` and `egress`, no published port.
  - Networks: `inside` with `internal: true`; `outside`; `egress`.
  - A header comment names the root `.env` line that activates it. -- One install, one overlay.
- `demo/caddy/Caddyfile` -- Create the proxy. Global options: `admin off`. One site at `{$DEMO_SITE}` (automatic TLS: a public name gets ACME, `localhost` gets the internal CA). Then:
  - the log filter and the security headers of the worked example;
  - refusals first (`X-OcuDocket-Proxy: refused`, 404): the password-page pattern (case-insensitive, on the decoded path), the double-encoding rule, the password query keys;
  - `/_demo/*` static files from `/srv/demo`, with no gate;
  - `POST /_demo/gate`, which checks the header against `{$DEMO_GATE_PASSWORD}` and sets the cookie;
  - `/` and the home folder (lead ruling R4 below): when `/srv/home/index.html` exists (the overlay mounts `./demo/home:/srv/home:ro`), `GET`/`HEAD` of `/` and of a top-level file present in `/srv/home` (path `^/[A-Za-z0-9_.-]+$`) are served from it with no gate, `Cache-Control: no-cache` on `/` and `/index.html`; otherwise `/` → `redir * /ocudocket/ 302`;
  - the allow-list of the matrix and Design Notes (with method limits), all else 404 `refused`;
  - inside the allow-list: the gate unless `{$DEMO_GATE}` is `off` (gate page `rewrite` to `/gate.html` from `/srv/demo` with `no-cache`, or 403 for the API and for non-GET/HEAD);
  - the exact-`Origin` rewrite on `/ocudocket/api*` and the broker path (match `https://{http.request.hostport}`);
  - then `reverse_proxy iris:52773` with the host left as asked.
  Leave a second site block for the names in `{$DEMO_ALIASES}` that redirects 302 to `https://{$DEMO_SITE}{uri}`. The gate's password and cookie values are letters and digits only (documented in the example) so that Caddy's env substitution and header matching stay exact. -- AD-24 front door.
- `demo/gateway/Caddyfile` -- Create the gateway. `admin off`, and `auto_https off`. Listen on `:8090` (plain HTTP inside the internal network). Only `GET` whose path starts with `{$DEMO_WEATHER_PATH}` goes to `reverse_proxy {$DEMO_WEATHER_UPSTREAM}` with `header_up Host {upstream_hostport}`. Every other request gets 403 `refused`. Access log in JSON to stdout with the status, host and path (Story 18.6 reads a run of non-200 answers from it). -- The owner-approved single way out.
- `demo/site/gate.html`, `demo/site/demo.css`, `demo/site/gate.js` -- Create the gate page (UX-DR109, DESIGN "The proxy's pages"). It has:
  - a 440 px column centered on `canvas`;
  - `<picture>` with the light and dark marks by `prefers-color-scheme`, beside the wordmark;
  - a `display` heading, one `body` sentence, the sign-in field (label "Password", `type=password`, `autocomplete=current-password`) and a large `button-primary`.
  Light and dark tokens are copied by hand, and `@font-face` points to `/_demo/fonts/`. Every reference is an absolute `/_demo/…` path, because the page is served at any address. `gate.js` POSTs the password in `X-OcuDocket-Gate` to `/_demo/gate`. On 204 it runs `location.reload()`. On 403 it shows the wrong-password line in an `aria-live` region and clears the field. No inline script; `demo.css` is shared with Story 18.3's pages. Use the working-default wording in Design Notes, ASCII only. -- The gate page.
- `demo/site/OcuDocket-Mark-light.png`, `demo/site/OcuDocket-Mark-dark.png`, `demo/site/fonts/*.woff2`, `demo/site/fonts/OFL-*.txt` -- Copy from `web/public/` byte for byte. -- Nothing loads from another site.
- `demo/.env.example` -- Create: the names of `demo/.env` with no values: `DEMO_SITE`, `DEMO_ALIASES`, `DEMO_GATE`, `DEMO_GATE_PASSWORD`, `DEMO_GATE_COOKIE`, `DEMO_WEATHER_UPSTREAM`, `DEMO_WEATHER_PATH`. Each gets a comment line with its form, the local test value and the demo's value where it is not a secret (`DEMO_SITE`: `localhost` locally, `demo.ocudocket.com` on the demo; `DEMO_ALIASES`: `www.localhost` locally, `ocudocket.com www.ocudocket.com` on the demo; `DEMO_GATE`: `on`). Below them, as comments, add the lines the root `.env` gets on the demo: `COMPOSE_FILE=docker-compose.yml:demo/compose.yml`, `OCUDOCKET_DEMO=1`, `OCUDOCKET_WEATHER_SOURCE=http://gateway:8090<forecast path and query>`, `DEMO_BIND`, `DEMO_HTTP_PORT`, `DEMO_HTTPS_PORT`. Note the file mode 600, and that a changed value takes effect after `docker compose up -d caddy gateway`. -- AR-10.
- `demo/check-exposure.sh` -- Create the exposure check (bash 3.2, read-only HTTP). It takes `<base-url>`, plus the gate password in the environment `DEMO_GATE_PASSWORD` (never printed, optional when the gate is off). Each run:
  - gets the gate cookie through `/_demo/gate`;
  - signs in as the shared account from `sign-in.json`: a token through `/ocudocket/api/login`, which also leaves the dashboard session cookie;
  - asks every "Outside the list" row and every password-page and query row of the matrix in three states: no cookie, gate cookie, and gate cookie plus Bearer plus session cookie;
  - prints one `PASS`/`FAIL` line per probe and exits non-zero on any failure;
  - takes `--insecure` for a local internal-CA run.
  This is the check that runs again before the gate is turned off. -- U-9, U-17.
- `demo/tests/stub/Caddyfile`, `demo/tests/stub-iris.yml` and `demo/tests/stub-weather.yml` -- Create test-only stand-ins on `caddy:2.11.9`, in two compose files so that each test takes only what it needs:
  - `stub-iris.yml`, an `iris` override for the proxy test only (`build: !reset null`, healthcheck reset, no volume). It listens on 52773 and answers JSON with the method, URI, `Host`, `Origin`, `Authorization` and the body length, and 401 on `/ocudocket/api/zz-401`;
  - `stub-weather.yml`, a `weather-stub` on `egress` only (both tests), answering the forecast path with a fixed JSON and 503 on a second path.
  -- Proxy and gateway tests with no IRIS.
- `demo/tests/proxy.test.sh` -- Create (Docker, no IRIS, about 1 minute). It starts the overlay plus both stub files as compose project `ocd-epic18-proxy-<random>` on free 127.0.0.1 ports, with `DEMO_SITE=localhost` and generated secrets in a scratch `demo/.env` copy. It asserts:
  - `caddy validate` passes for both Caddyfiles;
  - every matrix row against the stub, including the keep-alive drain and the gate on and off (recreate `caddy`);
  - the `Origin` rewrite (seen by the stub) and `Authorization` passthrough;
  - gateway pass and refusal from a container on `inside`;
  - the stand-in unreachable from `inside`;
  - TLS issued by Caddy's local authority.
  It removes only its own project, volumes and networks, and asserts none remain. -- The fast loop.
- `demo/tests/stack.test.sh` -- Create (a real instance, under 10 minutes). It runs `ci/stack.sh up --name demo181 --env OCUDOCKET_DEMO=1 --env OCUDOCKET_WEATHER_SOURCE=http://gateway:8090/zz-forecast`. It then appends `COMPOSE_FILE=docker-compose.yml:demo/compose.yml:demo/tests/stub-weather.yml` and the `DEMO_*` ports to the stack's `.env`, writes a mode-600 `demo/.env` in the stack folder, and runs `docker compose up -d` there. It asserts:
  - `iris` has no host port binding and is attached only to the `internal: true` network;
  - `./reset.sh` still works under the overlay;
  - a real API POST (`login`, `refresh` and `logout`) through the proxy with the https `Origin` is not refused;
  - `check-exposure.sh` passes against the proxy;
  - from inside `iris`, `irispython` GETs `$OCUDOCKET_WEATHER_SOURCE` (200 from the stub) and is refused elsewhere;
  - the browser spec passes;
  - after teardown (`docker compose down -v` in the folder, then `ci/stack.sh down --name demo181`), no container, volume or network of the stack remains. -- The real-instance proof.
- `demo/tests/browser/gate.spec.mjs`, `demo/tests/browser/playwright.config.mjs` -- Create. The config is plain `.mjs`: Chromium, `ignoreHTTPSErrors`, one worker, and the base from `OCD_DEMO_PROXY_URL`. The spec imports `@playwright/test` through a scratch folder whose `node_modules` links to `web/node_modules`. In one context it checks:
  - the gate page shows at `/ocudocket/` with no external request;
  - a wrong password sets no cookie;
  - the right one reloads `/ocudocket/` to the sign-in, and "Enter the demo" opens Sam's screen with tokens in session storage;
  - a reload keeps the sign-in and the view;
  - a new tab passes the gate and shows the sign-in with no token;
  - then `/csp/sc/_DeepSee.UserPortal.Home.zen` and the viewer with `DASHBOARD=Ens/Analytics/ActivityVolumeAndDuration.dashboard` open with no `IRISPassword` field. Every request they make is a 2xx or 304 from the proxy's own origin, including at least one `POST …%25CSP.Broker.cls`, and none is a 403 or a proxy 404.
  -- AC 7 and the dashboard half of the origin AC.
- `ci/tests/demo-files.test.sh` -- Create a hermetic test (no Docker, so the CI `static` job runs it). It pins:
  - only `caddy:2.11.9` in `demo/compose.yml`, `ports: !reset []`, `internal: true`, and no `command`, `entrypoint`, `volumes` or `environment` under `iris`;
  - `admin off` in both Caddyfiles, and no `redir /` form;
  - `no-cache` on the gate page;
  - `demo/.env.example` names only, with no value after any `=`;
  - `.env` under `demo/` ignored;
  - no `http://` or `https://` in `demo/site/*`;
  - the copies byte-identical to `web/public/`;
  - ASCII only in `demo/` text files;
  - no `docker compose exec` or `session` in a non-test `demo/` file;
  - the addendum rows this story adds. -- Rule 19 static pins.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- Add a section "The demo proxy (Story 18.1, YYYY-MM-DD)", dated the day the rows are measured, with new E-rows (the next free numbers):
  - the planning measurements in Design Notes;
  - the viewer allow-list with why each path is passed;
  - the gate cookie with the token sign-in in Chromium (sign-in, reload, new tab);
  - the dashboard pages through the proxy;
  - the API POST and broker POST through the proxy with an https `Origin`;
  - the gateway's pass and refusal;
  - the keep-alive result after a refused body.
  In section 3, replace "A proxy's cookie gate together with the token sign-in in a browser." with its result, and leave the dashboard render and the units through a proxy to Story 18.8. -- The ACs name the addendum.
- `demo/.gitkeep` -- `git rm demo/.gitkeep` once `demo/` holds files.

**Acceptance Criteria:**
- Given the root `.env` holds the overlay line and `OCUDOCKET_DEMO=1`, when `./install.sh` and then `./reset.sh` run in that folder, then both succeed unchanged. Caddy serves the site with automatic TLS for `DEMO_SITE`: the local authority on `localhost`, and ACME for `demo.ocudocket.com` (a live check in Story 18.2). `iris` publishes no host port and sits only on an internal network.
- Given the stack runs behind the proxy, when `demo/check-exposure.sh` runs against it with no cookie, with the gate cookie, and signed in as the shared account, then every `/csp/sys`, Management Portal, EnsPortal, Analyzer, Architect, free-query, cube-change, `/api/…` and other non-listed path answers 404 from the proxy, and the script exits 0. The same script is the pre-release check.
- Given the viewer's allow-list, when the story is done, then the addendum lists each passed path and resource, why it is passed and how it was measured. The dashboard render check is left to Story 18.8.
- Given the gate is on, when a browser without the cookie opens any proxied page, then it gets the gate page (UX-DR109 look, light and dark, nothing external, `Cache-Control: no-cache`). The right password sets the cookie and reloads the asked-for address. A wrong one sets nothing. An API call without the cookie gets 403. `Authorization` passes untouched.
- Given `DEMO_GATE=off` and `docker compose up -d caddy`, when a page or API path is asked for with no cookie, then it passes, with no code change.
- Given the gate cookie and the token sign-in in Chromium through the proxy, when a visitor passes the gate, presses "Enter the demo", reloads and opens a new tab, then each behaves as on a local install with the demo setting on, and the result is in the addendum.
- Given the instance on the internal network, when it calls out from inside the container, then the forecast path through the gateway reaches the stand-in weather source, and every other destination is refused or unreachable.
- Given a POST through the proxy with the request's own `https://` origin on `/ocudocket/api` and on the broker, when it reaches IRIS, then its `Origin` is the `http://` form (seen by the stub), and a real API POST and a real dashboard's broker POST through the proxy are not refused.
- Given a request for the platform's password-change page in any encoding or letter case, or with a password field in its query, when the proxy receives it, then it answers 404 `refused`, and the next request on the same connection is answered correctly.
- Given the merged tree, when it is searched, then no secret is in it. `demo/.env.example` has names and no values, and `demo/site/` holds byte-identical copies of the mark and font files with their OFL texts.

### Review Findings

Code review 2026-12-02 (first review; full tier, layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). Each line: severity, fix-risk, footprint.

- [x] [Review][Patch] The gate tests named the gate page's working-default sentences; AD-22 lets a test name a sentence only when it is Fixed. They now assert the state (a heading, a sentence, a button that is not "Enter the demo", the page's own wrong-password line) — high (Rule 6, AD-22), fix-risk low (test text), in-story [demo/tests/browser/gate.spec.mjs:53,67; ci/tests/demo-files.test.sh:97]
- [x] [Review][Patch] The gate's password field had a `name`, so a form submit without the page's script would have carried it in the address; the field is unnamed and the static test pins it — medium, fix-risk low (one attribute), in-story [demo/site/gate.html:25]
- [x] [Review][Patch] No row asked a dot segment or a doubled slash whose cleaned path is a passed path, so that part of the path refusal was unpinned; four rows added to `check-exposure.sh` (asked through the proxy test and the stack test) with a mutation line — medium, fix-risk low (probe rows), in-story [demo/check-exposure.sh:162]
- [x] [Review][Patch] The exposure check's self-test passed with most of the probe list removed; it now requires a FAIL line in all three states for every path the matrix names — medium, fix-risk low (test only), in-story [ci/tests/demo-files.test.sh:246]
- [x] [Review][Patch] The exposure check's three states were labels only in its self-test; two stand-in modes now answer one path only to the gate cookie, or only to the bearer token with the session cookie, and the FAIL lines must fall in exactly those states — medium, fix-risk low (test only), in-story [ci/tests/demo-files.test.sh:204]
- [x] [Review][Patch] Three scans of the static test read the folder itself (ignored files such as a `.DS_Store`, a host's `demo/.env` or `demo/home/*` included); all scans now take the tracked and not-ignored file list — medium (Rule 19), fix-risk low, in-story [ci/tests/demo-files.test.sh:131,143,145]
- [x] [Review][Patch] A Caddyfile comment and E-206 said why the path refusal exists; both now state only what is refused — medium (the epic's public-text rule), fix-risk low (text), in-story [demo/caddy/Caddyfile:80; addendum E-206]
- [x] [Review][Patch] E-206's counts predated the control-character rows and the QA additions (95 paths and 289 probes, 482 cases) and it did not name the control characters; corrected to the measured counts — low, fix-risk low, in-story [addendum E-206]
- [x] [Review][Patch] E-205 credited the proxy test with removing the leftover network; it is the stack test — low, fix-risk low, in-story [addendum E-205]
- [x] [Review][Patch] E-201 listed GET for the SVG page, scripts and images, which also pass HEAD — low, fix-risk low, in-story [addendum E-201]
- [x] [Review][Patch] `demo/.env.example` did not say which values are required (an empty `DEMO_SITE` or `DEMO_ALIASES` stops the proxy from starting; measured with `caddy validate`), the weather values' forms and local test values, or that only a new cookie value closes the gate to browsers that hold the old one; the proxy test now also validates the demo's own site and two alias names — low, fix-risk low, in-story [demo/.env.example:8-20; demo/tests/proxy.test.sh:116]
- [x] [Review][Patch] The exposure check signed in and never signed out, and its header called every request read-only; it now signs out at the end and the header says so — low, fix-risk low, in-story [demo/check-exposure.sh:12,243]
- [x] [Review][Patch] The exposure check did not confirm that the sign-in left the dashboard session cookie of its third state; it now reports it — low, fix-risk low, in-story [demo/check-exposure.sh:100]
- [x] [Review][Patch] A missing python3 or curl printed PASS for the skipped self-test, and two proxy-test cases had no line when the proxy did not come back — low, fix-risk low, in-story [ci/tests/demo-files.test.sh:278; demo/tests/proxy.test.sh:532,543]
- [x] [Review][Patch] The stack test's cleanup on an early exit left the project's labeled network; the removal moved into the cleanup — low, fix-risk low, in-story [demo/tests/stack.test.sh:46,211]
- [x] [Review][Patch] The "no Origin stays no Origin" row did not check that the request was answered by the stand-in — low, fix-risk low, in-story [demo/tests/proxy.test.sh:429]
- [x] [Review][Patch] The TEST-NET rows cannot fail on a container with a route out; both Docker tests now also check that the instance's container has no default route, with a mutation line — low, fix-risk low, in-story [demo/tests/proxy.test.sh:476; demo/tests/stack.test.sh:178]
- [x] [Review][Patch] An unused local in the check's probe function — low, fix-risk low, in-story [demo/check-exposure.sh:115]
- [x] [Review][Defer] Whether outside names resolve from the internal network depends on the host's Docker Engine (26.0 and later do not forward them; the build Mac runs 29.9.3) [demo/compose.yml:44] — deferred: maybe-false, medium if the host's engine is older; settled by recording the host's engine version at Story 18.2 (DW-77, routed to 18-2)

Rejected (not fixed, with the reason):
- `low` The committed spec's own triage log and notes describe the proxy's limits — the fix edits the spec under review; the lead decides at the bookkeeping commit (what goes public is DW-36's open question).
- `low` `.ico` in the viewer's image pattern was not measured — the spec's own allow-list names it (spec-bound).
- `low` A top-level file in `demo/home/` is served when `index.html` is absent — harmless public files the host put there, and launch empties the folder (R4); a CEL `file()` condition tried in review answered inconsistently, so no change to the Caddyfile.
- `low` AC 1 is proven by a second install under the overlay — the spec's stack-test task prescribes it; the first install under the overlay is Story 18.2's.
- `low` The bare-percent rows accept a refused connection — the documented residual risk; the same run shows the proxy answering.
- `low` Dark mode has no browser check — the static pin fails if the dark tokens go; reopen with Story 18.3, which shares `demo.css`.
- `false` The `Origin` rewrite on every passed path — it applies only to an `Origin` equal to the site's own https address, and is harmless on a GET.
- `false` E-127 skipped, the http pin narrowed to the three page files, the frontmatter status — each has its stated reason (addendum test's own E-127; the OFL texts' addresses; build-auto's machine state).
- `low` The gateway container also loads the gate values — the spec's overlay task names `env_file: demo/.env` for it; nothing in the gateway serves its environment.
- `false` Password fields in a form body on the broker or the API — Story 18.7's release test tries sign-in and a password change on every passed path; the proxy refuses the fields in a query, as the matrix names.
- `false` Stale numbers in the Auto Run Result, E-126 and E-202 — the Auto Run Result is that pass's record, E-126's loop is still under its mark, and E-202 states that the files are copies.
- `low` Gate page opened at `/_demo/gate.html`, a fetch that never settles, a gate cookie that expires with the screen open, an alias redirect on a port other than 443, a weather path without a leading slash, the check not reporting the gate's state, `up_caddy` not checking a recreate, the gateway's empty-path guard without a row, and a stray broken-pipe line — each unlikely in use, and each fix adds a branch or a guard.
- `low` The Docker tests have no CI host — out of the epic's footprint; reopen if a Caddyfile change lands without a `proxy.test.sh` run in its spec's Verification.
- `low` The browser spec is serial — the spec asks for one context and one flow.

## Spec Change Log

- 2026-12-03, lead spec gate: rulings R1-R5 added under Design Notes; the `/` task line and the Root matrix rows changed for R4 (the home folder).

## Review Triage Log

### 2026-12-02 — Review pass
- verdicts: 33 findings — high 0, medium 3, low 24, false 4, maybe-false 2
- findings:
  - `[low]` `[patch]` Blind: the gateway matches the start of the path, but its header comment and E-205 read as an exact path — the spec's own wording is "starts with", so the code is right; comment and E-205 corrected (and the proxy test's header line).
  - `[low]` `[reject]` Blind: gate.js shows the wrong-password line for a non-403 answer or a network error — the proxy itself answers the gate POST (204 or 403), so a 5xx cannot come from it in practice; a new line of public wording would need the veto window. Reopen if a deploy puts a layer in front of the proxy.
  - `[medium]` `[patch]` Blind, Verification-gap, Edge (one root cause): AC 3 had no `mutation:` line and its pinning test only matched keywords anywhere in the rows — one check per passed path and resource added to `demo-files.test.sh`, and the mutation recorded (E-201 `svgPage` renamed -> red).
  - `[low]` `[reject]` Blind: Compose 2.24 or later is needed for `!reset` and `required:` — the host installs a current Docker; Story 18.2 meets the host's version.
  - `[low]` `[reject]` Blind: no read-only filesystem, capability drop or limits on the two containers — not asked for by AD-24 or the spec; a change to what the proxy container may do needs a measurement of Caddy's writable paths. Reopen at Story 18.2 if the host review asks for it.
  - `[low]` `[reject]` Blind: no CSP or frame header on the proxy — a CSP must be measured against the platform's own inline scripts (Story 18.8's pages); the gate page loads only its own files.
  - `[low]` `[reject]` Blind, Edge (same root cause): no limit on gate attempts and a plain comparison — the secret is 20 or more letters and digits, which no unlimited guessing reaches, and a network timing difference is not measurable at that length; R3 fixes the mechanism.
  - `[low]` `[reject]` Blind: `check-exposure.sh` asks only GET and POST — other methods on passed paths are pinned in `proxy.test.sh` against the stand-in; the check is read-only on purpose.
  - `[low]` `[reject]` Blind: bare-percent rows accept 000, a fixed 1500 ms wait and `networkidle` in the browser spec — the rows are described in the addendum as "not passed", and the spec waits for the broker POST and passed twice.
  - `[low]` `[reject]` Blind: the platform's own cookie attributes through the proxy are not recorded — not an AC; Story 18.8 measures the viewer. Reopen if a session cookie is seen without `Secure`.
  - `[medium]` `[patch]` Gap: no row for a control character in a path, so the `@badpath` control-character branch was unpinned (verified: the mutation `|[\x00-\x1f\x7f]` removed -> `/ocudocket/x%00y` answered 200, 5 rows red) — rows for `%00`, `%0a`, `%0d%0a`, `%7f` and `...Home.zen%00` added to `proxy.test.sh` and `check-exposure.sh`; mutation recorded.
  - `[low]` `[patch]` Gap: AC 7's recorded mutation covered only the network half — the gateway filter mutation (method test removed -> `FAIL gateway POST ... 200`) recorded.
  - `[low]` `[reject]` Gap: dark mode and the picture element are pinned by source text only — the page was checked in both modes in Chromium during the build; a scheme-parameterized spec belongs with Story 18.3's pages. `reopen_if`: a page change that breaks dark mode.
  - `[low]` `[reject]` Gap: the proxy and stack tests are not in CI — by the spec's Verification, the lead runs them in the loop; `OCD-epic18` has no push trigger.
  - `[low]` `[patch]` Gap: `demo-files.test.sh` read the gitignored `demo/.env` and `demo/home/*` — the scans now take `git ls-files -co --exclude-standard demo`; `proxy.test.sh` copies `demo/` without `.env` and `home/*` (tar with excludes), and waits for the stand-in instance and the gateway before the first row that needs them.
  - `[low]` `[reject]` Gap: the browser spec is serial — the spec asks for one context, one flow.
  - `[low]` `[reject]` Gap (other): gate.js shows one line for every failure — same row as the Blind gate.js finding.
  - `[low]` `[reject]` Gap (other): the bare-percent rows do not pin which layer refuses — they pin "not passed", which is the contract.
  - `[low]` `[patch]` Gap (other): `grep -qF A || grep -qF B` with B inside A in `demo-files.test.sh` — reduced to one test.
  - `[low]` `[patch]` Gap (other): unused `args=""` in `check-exposure.sh` — deleted.
  - `[false]` `[reject]` Edge: password fields in a POST body reach the instance — the matrix and the spec name the query; the platform's password-change page is the thing refused, and no passed path reaches one.
  - `[false]` `[reject]` Edge (repeat of the rate-limit finding) — see the Blind row.
  - `[low]` `[reject]` Edge: the access log keeps a refused request's query, which can hold a password field — only a visitor's own value; the spec lists the headers to delete and the log is mode-restricted on the host. Reopen if a deploy logs to a shared place.
  - `[maybe-false]` `[reject]` Edge: the gateway's access log keeps the weather source's query (an API key, if the source has one) — Story 7.3 owns the source's address; if it carries a key, Story 18.6 (which reads this log) decides the redaction. Would be medium if a key exists (unverified).
  - `[low]` `[patch]` Edge (same root cause as the first Blind row): the prefix match lets `/zz-forecast-x` through — by the spec's "starts with"; comment and E-205 corrected, the test keeps the 503 row.
  - `[maybe-false]` `[reject]` Edge: `{upstream_hostport}` is `host:443` for an https upstream — the spec names this exact value; Story 18.2 meets the live source. A `Host` with a default port is valid.
  - `[medium]` `[patch]` Edge: `check-exposure.sh` without a password printed PASS "the gate is off" when the gate page answered 200 — the check now requires no `X-OcuDocket-Proxy` header; red-then-green shown by the control check that followed, and the page's header is the new test.
  - `[low]` `[reject]` Edge: no request body size limit — not in the spec, and the instance's own limits apply. Reopen if Story 18.7 finds a resource problem.
  - `[low]` `[reject]` Edge: a secret with a quote, semicolon or space breaks the expression — the example file states "letters and digits only"; the host generates it (Story 18.2).
  - `[false]` `[reject]` Edge (claim): the Origin rewrite applies on every passed page, not only on the API and the broker — it is harmless on a GET; the same-origin rule is what the rewrite serves.
  - `[low]` `[patch]` Edge (claim): AC 3 has no mutation line — same as the AC 3 row above.
  - `[false]` `[reject]` Edge (claim): E-205 says a path that only starts like the forecast path answers 403 — the row is corrected (see the first row).
  - `[low]` `[reject]` Intent-alignment: the stack test installs first without the overlay, and then runs `./install.sh` and `./reset.sh` again under it — `ci/stack.sh` installs before a caller can write `.env`; the overlay changes nothing in the instance, and the install is a no-op the second time. The first install with the overlay is Story 18.2's live-host check.

## Design Notes

**Governing ADs:** AD-24 (the demo: Caddy, allow-list, gate, no port, internal network), AD-16 (tokens, `Authorization` untouched, the sign-in group, the demo setting is the installer's), AD-12 and AD-17 (the same install, `reset.sh` the only restore, configuration as `OCUDOCKET_*` for the installer), AD-14 (`sign-in.json`, the status call), AD-22 and AD-23 (tiers; instances only through `ci/stack.sh`; extra projects named `ocd-epic18-*`). No AC contradicts an AD.

**Planning measurements (2026-12-02):** throwaway `ci/stack.sh` stack `plan181` with `OCUDOCKET_DEMO=1`, removed afterwards. Record these in the addendum.
- The instance's only IRIS BI folder item is `Ens/Analytics/ActivityVolumeAndDuration.dashboard`, from the interoperability library. The product ships cubes and no dashboard. Epic 8 adds OcuDocket's.
- After a token sign-in of `demo` (the sign-in group), Chromium opened `/csp/sc/_DeepSee.UserPortal.Home.zen` with no sign-in form. Its requests were:
  - the page;
  - generated `ZEN_*.js|css`, `DeepSee*.js|css`, `skin_simple.*`, `zenutils.js`, `cspxmlhttp.js`, `cspbroker.js`, `zenCSLM.js`, `zenMenus.js`, `zenESVG.js`, all at `/csp/sc/<file>`;
  - images under `/csp/sc/deepsee/`, `/csp/sc/images/` and `/csp/sc/portal/`;
  - one `POST /csp/sc/%25CSP.Broker.cls`.
- `_DeepSee.UserPortal.DashboardViewer.zen?DASHBOARD=Ens%2FAnalytics%2FActivityVolumeAndDuration.dashboard` answered 200. It added `dsparser.js`, `zenSnapGrid.js`, `ZEN_Component_timer.js`, `ZEN_ComponentEx_svgImageProvider.js` and `DeepSee_Component_SVG.*`, plus `GET /csp/sc/%25ZEN.SVGComponent.svgPage.cls?…`. Its widget read "Not connected to data source" for this account. Nothing was requested from `/csp/broker/`.
- The portal's About link names `_CSP.UI.Portal.About.zen`, a Management Portal page that the proxy refuses.
- Directly on the instance, `/ocudocket/api/login`, `/refresh` and `/logout` answered 200 with `Origin` set to the same `http://` address, to its `https://` form and to a foreign site. So these platform calls do no wrong-origin refusal. A made-up broker POST got the same session-timeout answer for every `Origin`, which settles nothing. The rewrite is still required by the AC and is pinned against the stub; the real-instance tests confirm nothing is refused.
- The instance has 32 web applications, including `/api/*` (deepsee, atelier, mgmnt, docdb and the product's `/api/SC/*`), `/csp/broker`, `/csp/documatic`, `/csp/sys*`, `/csp/user`, `/isc/studio/*` and `/ui/interop`. Only `/ocudocket`, `/ocudocket/api` and the viewer subset of `/csp/sc` are passed.

**The `/csp/sc` allow-list (from the measurement, never guessed):**
- GET or HEAD of `_DeepSee.UserPortal.Home.zen` (the user portal) and `_DeepSee.UserPortal.DashboardViewer.zen` (the viewer), with any query.
- GET `%ZEN.SVGComponent.svgPage.cls` (the viewer's SVG frame).
- POST `%CSP.Broker.cls` (Zen hyperevents; the platform checks them against the page's resources).
- GET `^/csp/sc/[A-Za-z0-9_]+\.(js|css)$` (scripts and styles that the platform serves from its broker folder).
- GET `^/csp/sc/(deepsee|images|portal)/[A-Za-z0-9_.-]+\.(png|gif|ico)$`.
Everything else under `/csp/sc` gets 404, including every dialog, export, analysis page, the Analyzer, the Architect, MDXQuery, `EnsPortal.*`, `_CSP.*` and `%CSP.Login.cls`. Story 18.8 corrects this list if Epic 8's dashboards need more.

**Decided in-stage:**
- No split. The 12 ACs share one Caddyfile, one overlay and one harness, and splitting would duplicate the harness. The gateway is a second Caddy container with about 20 lines of configuration. The spec is marked `oversized`.
- The gateway is a Caddy reverse proxy reached by the installer's existing `OCUDOCKET_WEATHER_SOURCE` (an endpoint override, the brief's named pattern). It adds no image and no new `OCUDOCKET_*` value, it logs HTTP statuses for Story 18.6, and Story 7.3's own stand-in pattern stays as it is.
- Page paths take GET/HEAD only. POST goes only to the API and the broker. So a viewer opened before any token sign-in shows the platform's sign-in form, which the proxy does not pass. The sign-in group (E-120) makes that form unnecessary from Sam's screen.
- ~~`/` redirects to `/ocudocket/`.~~ Superseded by lead ruling R4.
- The gate cookie lasts 30 days. Proxy values use the prefix `DEMO_`. The gate's password and cookie value are letters and digits only (at least 20 and 32 characters).
- The E-row numbers are the next free ones at implementation time. Epic 2 runs in parallel and may also take E-127+, so the lead renumbers at merge if they collide.

**Veto-window items for the lead (the spec proceeds on the working default):**
1. The gate page's public wording, which no UX or PRD text specifies (DESIGN.md:1151 lists it as open). The working default:
   - title "OcuDocket demo";
   - heading "The demo opens at its release";
   - sentence "Until then it needs a password.";
   - label "Password";
   - button "Open the demo" (not "Enter the demo", which is reserved);
   - wrong password "That password is not the demo's password."
2. Secret storage: the gate secrets live in a separate `demo/.env` (mode 600) that the instance's container never loads, not in the root `.env`.
3. The gate mechanism: the password is checked by the proxy from a request header that the gate page's script sends, and the cookie carries a separate random value (`HttpOnly; Secure; SameSite=Lax`, 30 days).
4. `/` redirects to the screen (the brief keeps the Coming soon page at `/` until launch). Under the gate, `/` shows the gate page instead.
5. (inference) The irislib reading found that the viewer's pivot accepts an MDX string set from the browser. If the platform allows it for `%DeepSee_Portal`, a free query may be possible through the passed broker path. The proxy cannot see it. Probing it belongs with Story 18.7 or 18.8, and it is related to DW-29 (wontfix-accepted).

**Lead rulings at the spec gate (2026-12-03, unattended, policy 7fb552c):**
- R1 (veto, U-38): the gate page's wording is the working default listed in item 1 above, kept as written.
- R2 (veto, U-38): the gate secrets live in `demo/.env` (mode 600, gitignored), which the instance's container never loads (item 2).
- R3 (veto, U-38): the gate mechanism of item 3 is kept: the page's script sends the password in a request header, the proxy compares it, and the cookie carries a separate random value (`HttpOnly; Secure; SameSite=Lax`, 30 days). The proxy's access log never records that header.
- R4 (decide; follows the demo-host brief, which keeps the host's Coming soon page at `/` until launch): the overlay mounts `./demo/home:/srv/home:ro`. The repository ships `demo/home/` with only `.gitkeep` (anything else in it gitignored). When `/srv/home/index.html` exists, `/` and the top-level files present in `/srv/home` are served from it with no gate (`no-cache` on the page); otherwise `/` redirects 302 to `/ocudocket/`. The host fills `demo/home/` with its Coming soon page until launch, and launch empties it: no Caddyfile change. The alias names (`{$DEMO_ALIASES}`, the apex and `www` the host serves today) keep their 302 to `https://{$DEMO_SITE}{uri}`. A test covers both `/` cases.
- R5 (decide): item 5 (a possible free MDX query through the viewer's broker) is filed as a ledger entry routed to Story 18.7, whose outside test probes it as the shared demo account. This story does not change the allow-list for it.

**Images and licenses:** `caddy:2.11.9`, Apache-2.0, for the proxy and the gateway. No other image. The stand-ins also use `caddy:2.11.9`.

**Integration ACs, Consumed-by / Consumes:**
- Consumed-by: Story 18.2 deploys `demo/` unchanged with the live `demo/.env`. Story 18.3 adds its pages to `demo/site/` and `handle_response` rules to the Caddyfile. Story 18.4 runs its host check through the `inside` network. Story 18.6 reads the gateway's access log. Stories 18.7 and 18.9 and Epic 30 run `demo/check-exposure.sh` from outside. Story 18.8 corrects the viewer allow-list.
- Consumes: Epic 1's `install.sh`, `reset.sh`, `ci/stack.sh`, `sign-in.json`, the token sign-in and the sign-in group (E-120), and the `OCUDOCKET_WEATHER_SOURCE` configuration.
- The integration AC is the stack test: Sam's screen (consumer) signs in through the proxy and gate and keeps its view across a reload, and the IRIS BI portal and viewer (consumers) open through the allow-list.
- Extend, don't copy: the small curl and sign-in helpers are copied from `ci/install-tier.sh` (L366-387, L2697-2718), because that file is a 4,378-line runner and not a library, and `demo/` must work on the host without `ci/`.
- Ledger inbox: none.

## Verification

**Commands:**
- `(loop) bash ci/tests/demo-files.test.sh` -- expected: all PASS, exit 0
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/proxy.test.sh` (timeout 600000) -- expected: all PASS, and no `ocd-epic18-proxy-*` project, volume or network left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/stack.test.sh` (timeout 600000) -- expected: all PASS including the browser spec, and `ci/stack.sh ls` shows no `demo181`
- `(once) bash ci/static-checks.sh` -- expected: exit 0
- `(once) for t in ci/tests/*.test.sh; do bash "$t" >/dev/null || echo "FAIL $t"; done` (timeout 600000, about 6 minutes per E-126) -- expected: no FAIL line

`$SCRATCH` is the running session's scratchpad folder (common.md, deletion safety); the tests leave their temp folders there.

**Shared surfaces:** the architecture addendum's section 2 rows and section 3 list (`ci/tests/addendum.test.sh` asserts on them), and the cap of `ci/stack.sh` (`ocd-*` projects; the proxy test's project counts toward it while it runs). Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Throwaway environments:** `ci/stack.sh` stack `demo181`, and compose projects `ocd-epic18-proxy-<random>`, each started and removed by its own test. Nothing runs on slot B or any `c50-slot-*`, and nothing remote is contacted.

**Mutations to demonstrate (Rule 19, one per AC, recorded here at implementation):** each was applied to the file named, the pinning test run, red observed, and the file restored from a scratchpad copy (`diff -r` against the copy empty, so the tree is byte-identical).
- AC 1, no host port: `mutation:` delete the `ports: !reset []` line of `demo/compose.yml` -> `ci/tests/demo-files.test.sh` printed `FAIL iris does not reset its ports`. Reverted.
- AC 2, the exposure check: `mutation:` change `@viewerpage` in `demo/caddy/Caddyfile` to `^/csp/sc/_DeepSee\.(UserPortal|UI)\.(Home|DashboardViewer|Analyzer)\.zen$` -> `demo/tests/proxy.test.sh` printed `FAIL check-exposure.sh failed: FAIL no-cookie GET /csp/sc/_DeepSee.UI.Analyzer.zen answered 200` and 7 more FAIL lines (8 in all). Reverted.
- AC 3, the addendum's allow-list: `mutation:` change `svgPage` in the E-201 row of the addendum to `svgXXXX` -> `demo-files.test.sh` printed `FAIL the allow-list row lacks: %ZEN.SVGComponent.svgPage.cls`. Reverted.
- AC 4, the gate: `mutation:` drop the equality from the `@right` expression (the gate accepts any password) -> `proxy.test.sh` printed `FAIL a wrong password answered 204` (8 FAIL lines). `mutation:` drop `header Cache-Control no-cache` from the gate page's block -> `demo-files.test.sh` printed `FAIL the gate page's headers`. Reverted both.
- AC 5, the gate off: `mutation:` make the off test `size('{$DEMO_GATE}') >= 0` (any value turns the gate off) -> `proxy.test.sh` printed 33 FAIL lines, the first `FAIL gate on, no cookie: GET /ocudocket/ shows the gate page`. Reverted.
- AC 6, the gate cookie with the token sign-in in Chromium: `mutation:` replace `location.reload();` in `demo/site/gate.js` with `void 0;` (the page does not load the asked-for address again) -> `demo/tests/stack.test.sh` printed `FAIL the browser spec failed: ... locator.waitFor ... waiting for locator('ocu-sign-in form') to be visible` at the test 'the right password reloads the asked-for address into the sign-in'. Reverted.
- AC 7, the gateway and the internal network: `mutation:` add `- egress` to the `iris` networks of `demo/compose.yml` -> `proxy.test.sh` printed `FAIL the instance's network reached http://weather-stub:8080/zz-forecast` and `FAIL the instance's networks: ..._egress ..._inside`; `demo-files.test.sh` printed `FAIL iris networks: ...`. Reverted.
- AC 7, the gateway's own filter: `mutation:` delete `{http.request.method} == 'GET' && ` from the `@forecast` expression of `demo/gateway/Caddyfile` -> `proxy.test.sh` printed `FAIL gateway POST: ... HTTP/1.1 200 OK`. Reverted.
- AC 2 and AC 9, control characters in a path: `mutation:` delete `|[\x00-\x1f\x7f]` from `@badpath` in `demo/caddy/Caddyfile` -> `proxy.test.sh` printed `FAIL double encoding or a dot segment: /ocudocket/x%00y (status 200, ...)` (4 such rows, and the check-exposure rows). Reverted.
- AC 8, the Origin: `mutation:` delete the `request_header @sameorigin Origin http://{http.request.hostport}` line -> `proxy.test.sh` printed `FAIL Origin on /ocudocket/api/v1/x: https://localhost:<port>` and 3 more (4 FAIL lines). Reverted.
- AC 9, the password pages: `mutation:` delete the `@passwordpage` block (a first version of the rows passed without it, because the `%25` forms are also refused by the double-encoding rule; the `_CSP.` rows, which only this block refuses, were added) -> `proxy.test.sh` printed 25 FAIL lines, the first `FAIL check-exposure.sh failed: FAIL no-cookie GET /ocudocket/_CSP.PasswordChange.cls answered 200`. Reverted.
- AC 10, the copies: `mutation:` write one byte into `demo/site/fonts/Inter-Regular.woff2` -> `demo-files.test.sh` printed `FAIL not identical: fonts/Inter-Regular.woff2`. Reverted.

**QA additions (QA stage, 2026-12-02; all uncommitted):**
- (QA) `ci/tests/demo-files.test.sh` extended (no Docker, needs python3 and curl): a stand-in front door in Python on a loopback port pins `demo/check-exposure.sh` itself: usage errors exit 2; an open door exits 1 with 300 FAIL lines; a closed door with the gate off exits 0; a gated door passes with the right password and fails (exit 1) with a wrong or missing one; the password, the sign-in password, the token and the gate cookie are never printed.
- (QA) `demo/tests/proxy.test.sh` extended (section 19b): the gate cookie among other cookies (first, middle, in an API POST) and look-alike cookies (`x` prefix, value inside another cookie); `no-store` on the 404 refusal, the 403s and the 204; the gate page no-cache and not no-store; ten names under `/_demo/` that are not served; the plain-HTTP port redirects to https; none of it reaches the stand-in instance. 510 PASS, was 488.
- mutation (AC 2, the check's own exit code; run again at code review after the self-test changed): in `demo/check-exposure.sh` replace the probe's `404` plus `refused` condition with `[ "$code" -ge 0 ]` -> `ci/tests/demo-files.test.sh` printed `FAIL check-exposure.sh on an open door: exit 0, 0 FAIL lines`, `FAIL open door: 0 FAIL lines for 104 paths, summary 'exposure: 317 probes, 0 failed'`, `FAIL check-exposure.sh does not ask: [no-cookie GET /csp/sys/UtilHome.csp] ...`, `FAIL leakgate door: exit 0, FAIL in '', 0 FAIL lines` and the same for `leaksigned`. Reverted from a scratchpad copy; `cmp` equal.
- mutation (AC 4/9, refusal caching): in `demo/caddy/Caddyfile` delete `header Cache-Control no-store` from the `(refuse)` snippet -> `demo/tests/proxy.test.sh` printed `FAIL 404 refusal cache-control ''`. Reverted; tree unchanged.
- mutation (AC 2 and AC 9, a dot segment or a doubled slash whose cleaned path is a passed one; code review): in `demo/caddy/Caddyfile` delete `(^|/)\.\.?(/|$)|//|` from `@badpath` -> `demo/tests/proxy.test.sh` printed `FAIL check-exposure.sh failed: FAIL no-cookie GET /csp/sys/../sc/_DeepSee.UserPortal.Home.zen answered 200, not a 404 from the proxy` (and in the other two states), the same for the gate-off run of the check, and two `/_demo/` rows (4 FAIL lines). Reverted from a scratchpad copy; `cmp` equal.
- mutation (AC 7, the instance's route table; code review): add `- egress` to the `iris` networks of `demo/compose.yml` -> `proxy.test.sh` printed `FAIL the instance's container has a default route`, beside the two network rows of the earlier AC 7 mutation. Reverted; `git diff` for the file empty.
- mutation (AC 2, the check's three states; code review): delete the `probe "gate-cookie" ...` line of `demo/check-exposure.sh` -> `ci/tests/demo-files.test.sh` printed `FAIL open door: 208 FAIL lines for 104 paths ...`, `FAIL check-exposure.sh does not ask: [gate-cookie GET /csp/sys/UtilHome.csp] ...` and `FAIL leakgate door: exit 1, FAIL in 'signed-in ', 1 FAIL lines`; and `signed_cfg=$cookie_cfg` in place of the bearer line -> `FAIL leaksigned door: exit 0, FAIL in '', 0 FAIL lines`. Reverted both; `cmp` equal.
- mutation (AC 4, the gate's password field; code review): put `name="password"` back on the gate's input -> `demo-files.test.sh` printed `FAIL the gate's password field: <input id="gate-password" name="password" ...>`. Reverted; `cmp` equal.
- Observed, not an AC: the gate cookie's name is matched in any letter case, and its value exactly. Not pinned.

**Code review run (2026-12-02, after the review's patches):** `bash ci/tests/demo-files.test.sh` 99 PASS, exit 0; `bash demo/tests/proxy.test.sh` 512 PASS, exit 0, 52 s (`check-exposure.sh` 317 probes), no `ocd-epic18-proxy-*` project, volume or network left; `bash demo/tests/stack.test.sh` 26 PASS, exit 0, 97 s (`check-exposure.sh` 317 probes against the real instance, the browser spec 9 passed), `demo181` removed; `bash ci/static-checks.sh` exit 0; all 27 `ci/tests/*.test.sh` in three calls, no FAIL line. Measured directly on a throwaway `ci/stack.sh` stack with the demo setting on (removed afterwards): under `/ocudocket/` every platform class name answers the screen's own `index.html` from its dispatch class, and under `/ocudocket/api/` the platform's 401 without a token and the router's 404 with one.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The demo's front door is in `demo/`: a Compose overlay that puts `caddy:2.11.9` in front of the same install, takes the instance's host port away and puts it on an internal network, and adds a second `caddy:2.11.9` gateway as the instance's only way out (the forecast path of the weather source, GET only). The proxy's Caddyfile refuses first (dot segments, doubled slashes, control characters, double encoding, the password-change pages in any case, password fields in a query), serves the gate page and its files, serves the host's home page or redirects `/`, then passes only the allow-list (screen, API, the viewer's measured paths) behind the password gate (`DEMO_GATE=off` turns it off), with the exact-`Origin` rewrite. `demo/check-exposure.sh` is the outside check, run again before the gate is turned off. The addendum has rows E-200 to E-206 (E-127 is left free: `ci/tests/addendum.test.sh` inserts its own E-127 row, so the lead renumbers at merge if Epic 2 collides).

**Files.**
- `demo/compose.yml`, `demo/caddy/Caddyfile`, `demo/gateway/Caddyfile`: overlay, proxy, gateway.
- `demo/site/` (`gate.html`, `demo.css`, `gate.js`, the marks, the fonts and OFL texts): the gate page and byte-identical copies.
- `demo/.env.example`, `demo/home/.gitkeep` (replaces `demo/.gitkeep`), `.gitignore` (`demo/home/*`): configuration.
- `demo/check-exposure.sh`: the exposure check.
- `demo/tests/` (`proxy.test.sh`, `stack.test.sh`, `stub-iris.yml`, `stub-weather.yml`, `stub/Caddyfile`, `stub/weather.Caddyfile`, `browser/gate.spec.mjs`, `browser/playwright.config.mjs`): the test stand-ins and the three Docker tiers.
- `ci/tests/demo-files.test.sh` (outside `demo/`): hermetic pins for the CI `static` job.
- The architecture addendum: section "The demo proxy (Story 18.1, 2026-12-02)" with E-200 to E-206, and section 3's cookie-gate line replaced by its result.

**Review.** 33 findings from four layers: high 0, medium 3, low 24, false 4, maybe-false 2. Patched (8 rows): the gateway's comment and E-205 (it matches the start of the path, as the spec says); AC 3's per-path pins and mutation line; control characters in a path (five rows added; the rule was unpinned); AC 7's gateway mutation; the tests' use of a host's gitignored files, and the stand-in readiness waits; the check-exposure gate-off false PASS; two small clean-ups. Deferred: none. Rejected, each with its reason in the Review Triage Log: gate attempt limits, container hardening, CSP, dark-mode test, CI wiring, body-size limit, query redaction in the logs, the https `Host` port, and the other lows.

**Follow-up review recommended: true.** Three medium entries were patched on this first pass. The risk not verified by a second reader: the new control-character refusal and the proxy test's tar-based scratch copy and readiness waits (each passed twice and the control-character rule was shown red by mutation, but no reviewer saw the patched tree).

**Verification** (after the last patch).
- `bash ci/tests/demo-files.test.sh`: 86 PASS.
- `bash demo/tests/proxy.test.sh`: 488 PASS, exit 0, no `ocd-epic18-proxy-*` project, volume or network left.
- `bash demo/tests/stack.test.sh`: 25 PASS including the browser spec (9 tests), `demo181` removed.
- `bash ci/static-checks.sh`: exit 0.
- Sweep of all 27 `ci/tests/*.test.sh` in two calls: no FAIL line.

**Residual risks.**
- A request with a bare `%` never reaches the proxy's rules (the server answers 400 or resets the stream); the matrix's 404 `refused` for that form is not reachable, and the addendum says so.
- The first install under the overlay (rather than a re-run) and the live certificate belong to Story 18.2; the license units and dashboard render to Story 18.8.
- The free MDX query through the viewer's broker (R5) is routed to Story 18.7 by the lead.
- `cycle-log-epic-18.md` has an uncommitted line by the lead; it is not part of this commit.
