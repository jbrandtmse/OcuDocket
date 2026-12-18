---
title: 'Story 18.3: Serve the "starting fresh" pages and the dashboards-busy page'
type: 'feature'
created: '2026-12-02'
status: 'done'
baseline_revision: 'c40607bbe225074eba6761f7c117eedbd349f008'
baseline_commit: 'c40607bbe225074eba6761f7c117eedbd349f008'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-18-context.md'
warnings: [oversized]
deferred:
  - summary: >-
      A marker file left behind by a daily install that died keeps every page under /ocudocket/ on the long form, with no expiry.
    evidence: |-
      The proxy tests the file on every request and the spec rules that the marker wins unconditionally. Nothing in demo/ clears or ages it. Story 18.5's host check owns the file and must remove it on every exit path (or the proxy gets an age limit by a spec amendment).
    location: >-
      demo/caddy/Caddyfile (pageupstream)
    severity: medium
---

<intent-contract>

## Intent

**Problem:** Behind Story 18.1's proxy, a visitor who opens or reloads the demo while the instance restarts gets a bare 502, the daily install (Story 18.5) has no way to tell visitors to wait, and a dashboard opened with no license unit free shows the platform's bare 403. The demo looks broken, and the visitor does not come back to the view they were on.

**Approach:** Extend `demo/caddy/Caddyfile` so that, behind the gate, a page under `/ocudocket/` (not the API) gets the short "starting fresh" page at the asked-for address when the instance does not answer or answers 502, 503 or 504, and the long form whenever the host's daily-install marker file exists. A 403 from the viewer's paths becomes the dashboards-busy page. The pages are static files in `demo/site/pages/`, styled by the shared `demo.css`. A small script polls the same address and reloads it once the answer is no longer that page. API paths keep their error status and get no page. The restart is watched on a local stack with the overlay on and recorded in the addendum. The live re-check is left to Story 18.2.

## Boundaries & Constraints

**Always:**
- Everything from Story 18.1 still holds: the image `caddy:2.11.9` and no other; the rule order (refusals, the proxy's own files, the gate's check, the home folder, then the allow-list); the gate before anything is passed; `admin off`; folders mounted, never single files; `redir * …` inside a `handle`; secrets only in `demo/.env`; nothing in `demo/` sets anything on a running instance (AD-24); no `http://` or `https://` in a page, its script or its styles; ASCII only.
- The three pages answer with status 503, `Cache-Control: no-store`, and `X-OcuDocket-Proxy` set to `fresh` (short form), `install` (long form) or `busy`. They are served at the asked-for address: a `rewrite`, never a redirect.
- Page wording is exactly the UX-DR109 working default, split into a `display` heading (the first sentence) and the rest as `body` text. No other visible words except the `<title>` "OcuDocket demo" (the gate page's title, ruling R1 of Story 18.1).
- The daily-install marker is the file `demo/state/daily-install` on the host. The overlay mounts `./demo/state:/srv/state:ro` into `caddy`. The proxy tests for the file on every request, so no restart is needed when it appears or goes. Only `demo/state/.gitkeep` is committed, and everything else in that folder is gitignored.
- `{n}` in the long form comes from `DEMO_INSTALL_MINUTES` in `demo/.env`, rendered by Caddy's `templates`. Only a whole number from 2 to 99 is shown. Any other value, or no value, shows the working default `3` (Design Notes).
- The pages' script (`demo/site/fresh.js`, loaded from `/_demo/fresh.js`) reads and writes no storage and no cookie, so the tab's tokens are untouched. It never navigates anywhere but `location.reload()`.
- Tests name a state, never a page's sentence (AD-22; the wording is a working default, not Fixed). Committed text states what a page or rule does, never a weakness of the proxy or the platform.

**Never:**
- Do not edit `src/`, `python/`, `web/`, `contract/`, `data/`, `expected/`, `mcp/`, `install.sh`, `reset.sh`, `docker/`, `Dockerfile` or the root `docker-compose.yml`. A need there is a `## Clarification Needed`.
- No live host: no `ssh`, `scp` or `rsync`, no DNS or hosting API, no public certificate. Everything is measured on a local stack and on stand-ins.
- Do not serve a page for an API path (`/ocudocket/api` and below). Do not change a 403 outside the viewer's paths. Do not change the allow-list (Story 18.8 does that).
- Do not write the marker from anything in `demo/` but a test. Story 18.5's host check sets and clears it.
- Do not add a busy-page retry script, a redirect, a `meta refresh`, or any new image or runtime.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Instance down, page | Gate passed, GET or HEAD of `/ocudocket/…` (not the API), the instance stopped, or answering 502, 503 or 504 | 503, the short form at that address, `no-store`, `X-OcuDocket-Proxy: fresh` | A 500 or any other status passes through unchanged |
| Back up | The short form is open, and the instance answers that address again | The page reloads the same address (hash kept). The tab's session storage is unchanged | A failed poll keeps waiting |
| Daily install | `demo/state/daily-install` exists, page under `/ocudocket/`, gate passed | 503, the long form with `{n}` = `DEMO_INSTALL_MINUTES`, `no-store`, `X-OcuDocket-Proxy: install`. The instance is not asked | `{n}` falls back to 3 on a missing or out-of-range value |
| Install ends | The marker goes and the instance answers | The long form reloads the same address | — |
| API down | `/ocudocket/api…` while the instance is down, or the marker is set | The instance's status (502 from the proxy when nothing answers, else the instance's own) and no page, no `X-OcuDocket-Proxy` | — |
| Busy | A viewer path (the 18.1 `/csp/sc` allow-list, any method it passes) answers 403 | 503, the busy page at that address, `no-store`, `X-OcuDocket-Proxy: busy` | — |
| Other 403 | A 403 from `/ocudocket/…`, `/ocudocket/api…`, or the proxy's own gate 403 | Unchanged: the same status and body, no busy page | — |
| Gate first | No gate cookie, gate on, instance down or marker set | The gate page (18.1), never a fresh page | — |
| Own file | `/_demo/pages/install.html` or any `/_demo/pages/…` | 404 `refused`. Template text is never served raw | — |

</intent-contract>

## Code Map

- `demo/caddy/Caddyfile` -- the proxy (Story 18.1). `(pass)` (L12-38) holds the gate, the `Origin` rewrite and `reverse_proxy iris:52773`. Every allow-list route imports it: `@screen` (L176-182) also matches `/ocudocket/api` GETs today, so the page route must exclude `^/ocudocket/api(/|$)`; `@api` (L184-187); and the five viewer matchers (L189-227). Split `(pass)` so that the gate and the `Origin` rewrite stay one definition, and the upstream block differs per kind: page (marker, then `reverse_proxy` with `handle_response` 502/503/504 → short form), API (plain), viewer (`handle_response` 403 → busy). Add a site-level `handle_errors` that serves the short form for a page path (the instance not answering) and leaves every other error bare. Update the header comment's rule list.
- `demo/compose.yml` -- add `./demo/state:/srv/state:ro` to `caddy` (L22-27).
- `demo/site/gate.html`, `demo/site/demo.css`, `demo/site/gate.js` -- the siblings. The pages copy `gate.html`'s head and brand block. `demo.css` already has the panel, brand, `h1`, `p`, and light and dark tokens. Change it only if a page needs it.
- `demo/.env.example` -- add `DEMO_INSTALL_MINUTES` with no value.
- `.gitignore` L45-47 -- the `demo/home/*` pattern to mirror for `demo/state/*`.
- `demo/tests/proxy.test.sh` -- extend it. Helpers `req`/`expect`/`hdr` are at L96-113. Section 6 (L218-239) is the passed paths, 7 (L241-253) the viewer, 18 `up_caddy`/`write_env` (L80-91, L509-520) the env and recreate, 19b (L570-607) the `/_demo/` names, and 20 (L609-616) the stopped instance, which asserts 502/503/504 today and must now assert the short form for a page path and a bare 502 for an API path. The scratch copy (L73-75) must also exclude `demo/state/*` and `mkdir` it.
- `demo/tests/stub/Caddyfile`, `demo/tests/stub-iris.yml` -- the stand-in instance. Add routes: `/ocudocket/zz-503` → 503, `/ocudocket/api/zz-503` → 503 (JSON body), `/ocudocket/zz-403` and `/ocudocket/api/zz-403` → 403, and a viewer page and a viewer `.js` → 403 when the query holds `zz=busy`. Add a 503 for every request while `/etc/stub/down` exists (the spec creates that file on the host through the mounted folder).
- `demo/tests/stack.test.sh` -- extend it. The browser block (L190-199) copies `gate.spec.mjs` and runs it. Copy every `*.spec.mjs` and run each spec in turn. The marker rows use `$dir/demo/state/daily-install` (`ci/stack.sh` copies the tree with `cp -R`, so `demo/state/.gitkeep` must exist).
- `demo/tests/browser/playwright.config.mjs` -- `testMatch: 'gate.spec.mjs'` becomes `process.env.OCD_DEMO_SPEC || 'gate.spec.mjs'`.
- `demo/tests/browser/gate.spec.mjs` -- the pattern for a context, request and response recording, and the gate's password from the environment.
- `web/browser/reset.spec.ts:23-72` -- READ-ONLY pattern for a reset under an open screen: `execFile('bash', ['./reset.sh'], {cwd})`, waiting for `ocu-failure-notice`, `ocu-banner` holding banner 2, and a reload showing no banner. On the demo the shell signs in again by itself (AD-16; `web/browser/demo.spec.ts:60-100`, the `ocu-app-header ocu-demo-reset-info` and `enterTheDemo` patterns). Locators: `ocu-sign-in ocu-button-primary button` is "Enter the demo", `ocu-app-header .readout` means signed in, and the tokens live in `sessionStorage['ocudocket.session']`.
- `web/src/app/shell/frame.ts:8,63-64` -- READ-ONLY. The status poll runs every 2 s, and the failure notice shows after two reads with no answer, so the open tab's behavior is Epic 1's.
- `ci/tests/demo-files.test.sh` -- extend it. The pages' pins are at L93-106, the exact `demo/site` list at L136-137 (a shared surface), the `.env.example` names at L111 (a shared surface), the ignore rules at L117, and the addendum at L156-169.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- add a section after E-206 (L258). In section 3, the line "What a proxy receives from the instance during the seconds of a restart." (L270) gets its result. E-206's last sentence ("a passed path answers 502") gets updated for page paths. `ci/tests/addendum.test.sh` is READ-ONLY and must stay green.
- Install times for `{n}`: addendum E-126 (`install_seconds` 49 on the Mac) and E-205 (the stack's first install 59 s). E-54 (a restore answers after 5.5 to 7.2 s) and E-126 (`reset_seconds` 12) set the expected short-form window.

## Tasks & Acceptance

**Execution:**
- `demo/site/pages/fresh.html`, `demo/site/pages/install.html`, `demo/site/pages/busy.html` -- Create the three pages from `gate.html`'s structure: a 440 px panel with the mark (`<picture>` by mode) and the wordmark, an `h1`, and one `p` holding the remaining sentences. They take no form and use absolute `/_demo/…` references only. `fresh.html` and `install.html` load `/_demo/fresh.js` (`defer`) and carry `data-form="fresh"` or `data-form="install"` on `<main>`. `install.html` renders `{n}` with Caddy template actions: `DEMO_INSTALL_MINUTES` when it matches `^([2-9]|[1-9][0-9])$`, else `3`. `busy.html` has no script. -- UX-DR109 pages. `pages/` is outside the `/_demo/` file pattern, so they are never served raw.
- `demo/site/fresh.js` -- Create. Every 3 s it does `fetch(location.href, {cache: 'no-store', credentials: 'same-origin'})`. When the answer's `X-OcuDocket-Proxy` is not the page's own `data-form`, it calls `location.reload()` once. A network failure keeps polling. No storage, cookie or navigation API besides `location.reload`. -- Goes on by itself.
- `demo/caddy/Caddyfile` -- Make the changes in the Code Map: a page route (GET/HEAD `^/ocudocket(/|$)` but not the API) whose upstream block first serves `install.html` (with `templates`) when `/srv/state/daily-install` exists, else proxies with `handle_response` for 502/503/504 → `fresh.html`; an API route with a plain proxy; the viewer routes with `handle_response` 403 → `busy.html`; and a `handle_errors` that gives the short form to a page path and a bare status to everything else. Each page is served with `file_server { status 503 }`, `Cache-Control no-store` and its `X-OcuDocket-Proxy` value. The gate stays in front of all of it. -- AD-24.
- `demo/compose.yml` -- Mount `./demo/state:/srv/state:ro` on `caddy`, and name the marker in the header comment.
- `demo/state/.gitkeep`, `.gitignore` -- Add the placeholder. Add `demo/state/*` and `!demo/state/.gitkeep` beside the `demo/home` lines. -- The marker folder.
- `demo/.env.example` -- Add `DEMO_INSTALL_MINUTES=` with a comment: a whole number of minutes from 2 to 99, shown in the long form; `3` (the working default) when empty; Story 18.5 sets it from the install time it measures on the demo's server. The comment also names the marker file and says that the daily install creates it and removes it. -- Configuration.
- `demo/tests/stub/Caddyfile` -- Add the stand-in routes listed in the Code Map. -- Triggers with no IRIS.
- `demo/tests/browser/pages.spec.mjs` -- Create (run by `proxy.test.sh` against the stand-ins). It takes `OCD_DEMO_PROXY_URL`, `DEMO_GATE_PASSWORD`, `OCD_DEMO_STATE_DIR` and `OCD_DEMO_STUB_DIR` (host paths of the scratch copy's `demo/state` and `demo/tests/stub`). For each of the short form (the stub's `down` file), the long form (the marker), the busy page (`zz=busy`) and the gate page, in `colorScheme` light and in dark, it checks:
  - the page's own `X-OcuDocket-Proxy` and `no-store`;
  - the URL is still the asked-for one;
  - the body background is the mode's `canvas` value, and the mark's `currentSrc` is the mode's mark;
  - the panel is at most 440 px wide and centered;
  - one `h1` in Montserrat 700 and one or two `body` sentences;
  - every request goes to the proxy's own origin, with no console error.
  Then it checks the return. On a page at `/ocudocket/zz-view#/decisions` holding a planted `sessionStorage['ocudocket.session']`, it creates the `down` file and reloads: the short form shows. It removes the file: the page reloads itself to the stand-in's answer at the same URL with the hash, and the storage is byte-identical. The same for the long form with the marker, which also shows the configured `{n}`. -- The look in both modes, the gate page's dark-mode check left by 18.1, and the auto-return.
- `demo/tests/proxy.test.sh` -- Extend it with these rows:
  - the short form for a page path with the instance stopped (section 20, replacing its 502/503/504 row) and for the stand-in's 503;
  - API paths: a bare 502 with the instance stopped, the stand-in's 503 and 403 unchanged, and no page or proxy header with the marker set;
  - the long form with the marker, with `{n}` from `DEMO_INSTALL_MINUTES=7` in `write_env`, and `3` after `up_caddy` with an out-of-range value; no stand-in request while the marker is set (log marker); back to passing when the marker goes;
  - the busy page for the viewer page and the `.js` path, and the 403 unchanged for `/ocudocket/zz-403`, `/ocudocket/api/zz-403` and the gate's own API 403;
  - the gate before the pages (no cookie and the marker set: the gate page);
  - HEAD on each page;
  - `/_demo/pages/…` and `/_demo/fresh.js` (served, `no-cache`) in section 19b.
  It runs `pages.spec.mjs` (Playwright from `web/node_modules`, the same scratch-folder link as `stack.test.sh`), and its header and "Needs" lines name it. -- The fast loop.
- `demo/tests/browser/fresh.spec.mjs` -- Create (run by `stack.test.sh` on the real instance). It takes `OCD_DEMO_PROXY_URL`, `DEMO_GATE_PASSWORD`, `OCD_DEMO_RESET_DIR` and `OCD_DEMO_TIMELINE` (an output path). It works in one context, past the gate:
  - Tab A presses "Enter the demo" and stays on `#/`. Tab B does the same.
  - It runs `./reset.sh` in `OCD_DEMO_RESET_DIR` while it samples every 250 ms, with timestamps: `GET /ocudocket/` (status and `X-OcuDocket-Proxy`) and `GET /ocudocket/api/v1/status` with no token (status and proxy header).
  - At the first `fresh` sample it reloads tab B, and the navigation's answer must be the short form at the same URL.
  - It then requires, in this order: tab A shows `ocu-failure-notice` during the restart; tab B returns by itself, signed in (`ocu-app-header .readout`, tokens in session storage) on the same URL, with `ocu-banner` holding banner 2 (the catalog's `shell.banner.fresh`, read with `ci/catalogs.py dump` as `reset.spec.ts` does); tab A ends signed in on the same hash with banner 2; a reload of tab A shows no banner (once).
  - It writes the timeline (first and last second of each status, from the reset's start) to `OCD_DEMO_TIMELINE`, and lets `reset.sh` finish even when a wait fails.
  -- The demo's restart, measured locally.
- `demo/tests/stack.test.sh` -- Extend it:
  - run `fresh.spec.mjs` after `gate.spec.mjs`, and print the timeline as one `RESTART` line (seconds per status, for the proxy and the screen), with no secret;
  - with `$dir/demo/state/daily-install` created by hand, `/ocudocket/` answers the long form and `/ocudocket/api/v1/status` reaches the instance (401); after the marker is removed, `/ocudocket/` reaches the instance;
  - update the header's Pins. -- The overlay's mount on a real stack.
- `ci/tests/demo-files.test.sh` -- Extend it (it stays hermetic):
  - the exact `demo/site` list with `fresh.js` and `pages/*`;
  - the `.env.example` names with `DEMO_INSTALL_MINUTES`;
  - `demo/state/*` ignored and its `.gitkeep` not;
  - the `./demo/state:/srv/state:ro` mount;
  - in the Caddyfile: `no-store`, `status 503` and the three proxy values; `handle_response` with 403 only inside the viewer routes; no page served for the API pattern; `/srv/state/daily-install`;
  - each page: no other site, no inline script or style, an `h1` and one `p`, the mark `<picture>`, `/_demo/demo.css`, and the template fallback `3` in `install.html`;
  - no word UX-DR148/149 bans in the pages' visible text (`please`, `oops`, `OK`, `successfully`, `restore`, `Are you sure`, `!`);
  - `fresh.js` uses no storage or cookie and only `location.reload()`;
  - the addendum's 18.3 section, rows and facts, and section 3's line rewritten. -- Static pins.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- Add the section "The proxy's pages (Story 18.3, <date>)", where `<date>` is the day the rows are measured in the form `2026-12-02` (as Story 18.1's section title), with the next free E-rows after E-206 (E-207 onward unless another epic took them; the lead renumbers at merge on a collision):
  - the pages, what triggers each, their statuses and headers, the marker's path and mount, `{n}` and its working default, and the 403 rule, as measured against the stand-ins;
  - the restart watched from the proxy and from two Chromium tabs on a local `ci/stack.sh` stack with the overlay on: the seconds of each status, when the failure notice and banner 2 showed, and tab B's return. The row states it was measured locally and that the live re-check on the demo's server is pending Story 18.2's deploy.
  In section 3, replace the restart line with "What the demo's proxy and an open screen see during a restart on the demo's server: measured on a local stack (<the restart row's id>); the live re-check is pending Story 18.2." Change E-206's last sentence so that a passed API path answers 502 with the instance stopped and a page path gets the short form (<the pages row's id>). -- The ACs name the addendum.

**Acceptance Criteria:**
- Given the instance behind the proxy is restarting, when a browser asks for a page under `/ocudocket/`, then the proxy serves the short "starting fresh" page at that address with no redirect. The page tries again by itself and reloads the same address once the instance answers, and the tab returns to its view, still signed in, with its tokens untouched.
- Given the marker `demo/state/daily-install` exists on the host (set by hand in the tests), when a browser asks for a page under `/ocudocket/`, then the proxy serves the long form with `{n}` from `DEMO_INSTALL_MINUTES` (working default 3 until Story 18.5 measures the host), and it goes on by itself in the same way once the marker is gone.
- Given the instance is restarting, when an API path under `/ocudocket/api` is called, then the proxy passes the error status through and serves no page, and an open screen shows its failure notice and tries again.
- Given a viewer path answers 403, when the proxy receives it, then it serves the dashboards-busy page, and a 403 on any path outside the viewer's paths passes through unchanged.
- Given any of the three pages, when a browser loads it, then it carries `Cache-Control: no-store`.
- Given the three pages (and the gate page), when opened in light and in dark mode in Chromium, then each is a sign-in-width column centered on `canvas` with the mode's mark, the wordmark, a `display` heading and one or two `body` sentences. Each loads nothing external, and none uses a word that UX-DR148 or UX-DR149 bans.
- Given a browser has Sam's screen open through the proxy on a local stack with the overlay on, and a restore runs, when the test watches the seconds of the restart from the proxy and from the screen, then the addendum records what each saw (measured locally; the live re-check is pending Story 18.2). After the restart the tab is still signed in on the same view, and banner 2 ("The list has started fresh. Earlier decisions and the decision log are cleared.") shows once.

### Review Findings

Code review 2026-12-03 (first review; full tier, every layer on the session's model: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, plus the reviewer's own pass). 40 raw findings, 15 entries after grouping (high 0, medium 4, low 11), 10 rows rejected. 12 entries patched in this pass; 2 deferred to the ledger with an owner, 1 closed `wontfix-theoretical`.

- [x] [Review][Patch] (medium) pages.spec.mjs acted before a mounted folder showed a file it had just created or removed, and the "no page request reached the instance while the marker was set" row counted settle's own early tries [demo/tests/browser/pages.spec.mjs, demo/tests/proxy.test.sh:707] -- fixed: a `settle` helper polls the address until its `X-OcuDocket-Proxy` value is the expected one (or none) after every state change; the shell row settles on `settle-<name>` and asks `<name>` once the long form shows.
- [x] [Review][Patch] (medium) fresh.spec.mjs counted banners after a reload by waiting on `ocu-app-header .readout` `.first()`, which the demo's reset-info readout satisfies before the status answer that raises banner 2 [demo/tests/browser/fresh.spec.mjs:44,129,136,141] -- fixed: every signed-in wait uses the as-of readout (`.group.start .readout`), which shows only with the status answer; stack.test.sh 30 PASS with it.
- [x] [Review][Defer] (medium) For about 0.6 s of each restart a page under /ocudocket/ gets the instance's own 500, not the short page (E-208); the intent matrix passes a 500 unchanged [demo/caddy/Caddyfile (pageupstream)] -- deferred: spec-bound product call, DW-81 decision-pending (owner: burndown, the decision sheet).
- [x] [Review][Defer] (medium) The demo's Docker tests run in no CI workflow [.github/workflows/ci.yml] -- deferred: out of footprint, DW-82 escalated (owner: burndown, the decision sheet).
- [x] [Review][Patch] (low) The short page served by the site's error route (the instance stopped, the main restart path) carried `Server: Caddy` and no HSTS, `nosniff` or `Referrer-Policy` [demo/caddy/Caddyfile:96,135,141] -- fixed: the header block is the `(siteheaders)` snippet, imported by the site and by `handle_errors`; `page_row` and the stopped API row assert it.
- [x] [Review][Patch] (low) E-207's case counts and the proxy test's duration were stale (10 Chromium cases, "about a minute") [addendum E-207, demo/tests/proxy.test.sh:26] -- fixed from the final runs (611 cases in 108 s, 11 Chromium cases; about two minutes), and E-207 records the failed poll and the form switch.
- [x] [Review][Patch] (low) E-209 said a path outside the list keeps a 502 with the instance stopped; it is refused with 404 [addendum E-209] -- corrected, and E-209 records the error route's headers.
- [x] [Review][Patch] (low) Section 3 did not list the busy trigger's real 403 through the proxy or the pages' Chromium-only check [addendum section 3] -- two lines added (Story 18.8; Firefox and Safari not tested).
- [x] [Review][Patch] (low) The banned-word pin covered part of UX-DR149 and not the gate page [ci/tests/demo-files.test.sh:143-173] -- it now uses `BANNED` of ci/catalogs.py, "restore" in any form and `!`, on the three pages and the gate page.
- [x] [Review][Patch] (low) A variable name in British spelling [demo/tests/browser/pages.spec.mjs] -- renamed `panelCenter`.
- [x] [Review][Patch] (low) The browser specs passed on the runner's exit status alone [demo/tests/proxy.test.sh:819, demo/tests/stack.test.sh:252] -- the rows require `11 passed` and `1 passed` and no skipped, flaky or failed test.
- [x] [Review][Patch] (low) Cleanups in proxy.test.sh: a trailing space, and `iris_log` both a variable and a function -- the function is `instance_log`.
- [x] [Review][Patch] (low) The RESTART line's first span started at -0.0 [demo/tests/browser/fresh.spec.mjs:70] -- seconds are clamped at 0.
- [x] [Review][Patch] (low) A redundant clause in the marker pin of demo-files.test.sh and a pass message it did not support -- removed.
- [x] [Review][Defer] (low) A GET or HEAD under /ocudocket/ whose api segment differs in letter case takes the page route; the instance matches web application paths case-insensitively (slot B: `/API/atelier/` answered 401 as `/api/atelier/` did) -- closed DW-83 wontfix-theoretical: no client sends it (the contract, the screen and the outside checks use /ocudocket/api); refusing other spellings is an allow-list change (Story 18.8).

Rejected:
- edge 1 (low): fresh.js reloads into a non-page error -- the reload rule is specified; E-208 shows the 500 before the short page, not after.
- edge 2 (false): a hung poll stops polling -- the fetch settles when the instance answers or the connection drops, and the page reloads or polls again.
- edge 4 (false): a viewer 403 for another reason shows the busy page -- AC 4 words the rule on the status (by design, adjudicated in the implement review).
- edge 5 and auditor 6 (false): DEMO_INSTALL_MINUTES needs the proxy recreated, unsaid -- demo/.env.example lines 3-4 say a changed value takes effect after `docker compose up -d caddy gateway`.
- edge 6: a stale marker -- already DW-80 (owner Story 18.5).
- edge 7 (low): fresh.spec's 300 s timeout on reset.sh -- the reset takes 11 s; the timeout guards against a hang.
- blind 7 (low): check-exposure.sh names a gate fault when sign-in.json answers a page during a restart or the install -- it did the same with 18.1's bare 502; a run in the few seconds of a restart is unlikely; the page's X-OcuDocket-Proxy value is there for Story 18.9's job to read.
- verification-gap other 4 (false): clauses without a mutation -- Rule 19 asks one demonstrated mutation per AC, and each AC has one.
- auditor 7: the spec's own text names failure modes -- the fix edits the spec; the text is operational, not how to attack anything.

## Spec Change Log

- 2026-12-03, lead spec gate: rulings L1-L2 added under Design Notes (the two veto-window candidates ruled decide).

## Review Triage Log

### 2026-12-02 — Review pass
- verdicts: 33 findings — high 0, medium 4, low 21, false 8, maybe-false 0 (the intent auditor's descriptive notes are counted as low or false)
- findings:
  - `[low]` `[reject]` Blind 1: any 403 on a viewer path shows the busy page; trigger only stubbed — AC 4 and the Decided in-stage list word it that way (every viewer path, broker and scripts included); Story 18.8 measures the real trigger; the addendum rows already say the busy trigger is a stand-in.
  - `[medium]` `[defer]` Blind 2 and Edge 1: a marker left behind keeps every page on the long form with no expiry — real and reachable if the daily install dies; the marker's owner is Story 18.5 (clears it on every exit path); an age limit would change the spec's "marker wins unconditionally" ruling, so it is not a patch here. Deferred to 18.5.
  - `[medium]` `[patch]` Blind 3 and Verification-gap 2: upstream 502 and 504 on a page path pinned only by source text — added stand-in routes `zz-502` and `zz-504` and two `proxy.test.sh` rows; mutation line written.
  - `[low]` `[reject]` Blind 4: no jitter on reload after a restart — a few visitors; a reload is one page load.
  - `[low]` `[reject]` Blind 5 and Edge 2: a poll that never settles or a throwing success handler — fetch goes to the proxy, which always answers or fails; the handler reads one header; no reachable case.
  - `[low]` `[reject]` Blind 6: two weak pins in `demo-files.test.sh` — one tautology and one count that includes comments; the behavior rows in `proxy.test.sh` pin the same rules.
  - `[low]` `[reject]` Blind 7: long-form minutes checked by substring in `pages.spec.mjs` — `proxy.test.sh` reads the first number of the paragraph with two values (7 and the fallback 3).
  - `[low]` `[reject]` Blind 8 and Edge 6: no `Retry-After`, no live region — not in the ACs or the UX pages; adding a header or markup changes the specified pages.
  - `[low]` `[reject]` Blind 9: Playwright default `testMatch` hides the other specs — the spec pins this surface; `stack.test.sh` and `proxy.test.sh` set `OCD_DEMO_SPEC`.
  - `[low]` `[reject]` Blind 10: the scratch `.env.bak` copy — it lives in the throwaway scratch folder of the test and goes with it.
  - `[low]` `[reject]` Edge 3: a poll that meets the instance's own 500 reloads into it — a 500 passes through by the spec; measured at 0.5 s of a restart before the short form (E-208), and the page is not open then.
  - `[false]` `[reject]` Edge 4: a viewer 403 for another reason shows the busy page — same as Blind 1; the spec words the busy rule on the status alone.
  - `[false]` `[reject]` Edge 5: a viewer subresource or broker 403 becomes an HTML 503 — by AC 4 and the spec's decision ("broker and scripts included").
  - `[low]` `[reject]` Edge 7: the restart spec depends on sampling the short form every 250 ms — the short form lasts 4 s on the real stack (E-208); two runs agreed.
  - `[medium]` `[patch]` Edge 8 and Edge 11: the console filter dropped any 503 console error from any URL — now only the page's own address (hash removed) is allowed; the pages spec runs green with it.
  - `[low]` `[patch]` Edge 9: the marker folder in the stack copy — `mkdir -p` added before the marker is created in `stack.test.sh`.
  - `[false]` `[reject]` Edge 10: a non-read request answered as a GET keeps its body headers — the proxy rows send a POST with a body to the busy page (the broker row, and POST to the marker's viewer path) and pass; the file server does not read the body.
  - `[medium]` `[patch]` Verification-gap 1: the poll's rejection branch and the form-to-form switch were untested — added a `pages.spec.mjs` test (an aborted poll, then the marker set while the short form is open); two mutation lines.
  - `[low]` `[patch]` Verification-gap 3: the marker row with the instance stopped acted before the folder mount showed the file — the row now waits for the long form.
  - `[low]` `[reject]` Verification-gap 4: the new test scripts are not wired into CI — the spec lists them as `(loop)` commands, no workflow runs on this branch, and Story 18.1's gate spec is run the same way.
  - `[low]` `[reject]` Verification-gap 5: the AC 1 and AC 6 mutations were run in one pass — each is attributed by test name; the new lines do not repeat it.
  - `[false]` `[reject]` Intent 1: the busy trigger is a stand-in — descriptive; the spec and the addendum say so and leave the real trigger to 18.8.
  - `[false]` `[reject]` Intent 2: no browser return test for the busy page — the spec forbids a retry script there.
  - `[false]` `[reject]` Intent 3: the real restart shows a bare 500 for 0.5 s — the spec passes a 500 through; recorded in the addendum.
  - `[false]` `[reject]` Intent 4: the short form is reached by two routes — both are covered by rows.
  - `[low]` `[reject]` Intent 5: the live host is untouched — as the spec requires.
  - `[low]` `[reject]` Intent 6: page wording not asserted — by the spec (AD-22: tests name states, not sentences).
  - `[low]` `[reject]` Intent 7: figures were not re-run by the auditor — the lead re-ran the three suites green.
  - `[low]` `[reject]` Intent reading list (R1 to R4): descriptive readings; the diff implements R1 and R2, and R3 is deferred by the spec.
  - `[low]` `[reject]` Intent: no `display` class on the pages — the heading is the page's `h1`, styled by `demo.css` as the gate page's is.
  - `[low]` `[reject]` Intent: tests use stand-ins for the 403 and the 5xx — by the spec's Design Notes.
  - `[low]` `[reject]` Intent: the restart check uses two tabs on a local stack — as the spec words AC 7.
  - `[false]` `[reject]` Intent: no divergence between the intent's surface (the proxy's HTTP answers and the browser) and the tests' surface other than the busy trigger — covered above.

## Design Notes

**Governing ADs:** AD-24 (the proxy's pages, the API status passed, the busy page on the viewer's 403, `demo/` only), AD-12 (a restore is a restart, and `reset.sh` its only trigger; the daily install of 18.5), AD-14 (the status call the screen polls, the restore notice once), AD-16 (tokens in the tab's storage; on the demo the shell signs in again by itself), AD-22 (tests name states, not working-default sentences; browser checks in Chromium), AD-23 (instances only through `ci/stack.sh`; extra projects `ocd-epic18-*`). No AC contradicts an AD.

**Planning measurements (2026-12-02):** these used a throwaway `docker run --rm caddy:2.11.9` on a loopback port, removed afterwards. No stack was started.
- `caddy validate` accepts the shape below.
- A dial failure on a page path went to `handle_errors` and served the page with 503, `no-store` and the proxy header. The same dial failure on an API path answered a bare 502.
- `handle_response` on an upstream 403 under `/csp/sc` served the busy page with 503. An upstream 200 passed through.
- A marker file created on the host after the container started was seen on the next request through a read-only folder mount.
- The `templates` action `{{env "DEMO_INSTALL_MINUTES"}}` with a `regexMatch` guard rendered `7`.

```
handle @screenpage {                       # GET/HEAD ^/ocudocket(/|$), not ^/ocudocket/api(/|$); gate in front
	@install file { root /srv/state; try_files /daily-install }
	handle @install { root * /srv/demo; rewrite * /pages/install.html; templates
		header X-OcuDocket-Proxy install; header Cache-Control no-store; file_server { status 503 } }
	handle { reverse_proxy iris:52773 { @down status 502 503 504
		handle_response @down { …fresh.html, X-OcuDocket-Proxy fresh, no-store, file_server { status 503 } } } }
}
handle_errors { @screenerr …same path test…; handle @screenerr { …fresh.html… } }   # nothing answered
```

**Decided in-stage:**
- The marker wins unconditionally: while it exists, every page under `/ocudocket/` gets the long form, and the instance is not asked. This follows the AC's wording ("given the marker … then the long form"), and it keeps visitors off a half-installed instance. API paths still pass during the install.
- A "page under `/ocudocket/`" is any GET or HEAD under `/ocudocket/` outside `/ocudocket/api`. That includes `sign-in.json` and the bundle's files, which simply get an error status mid-restart. No `Accept` or `Sec-Fetch-Dest` test is used.
- Upstream statuses 502, 503 and 504 and a dial failure count as "restarting". A 500 passes through.
- All three pages answer 503 (the instance is unavailable). The busy page replaces the platform's 403 on every viewer path, as the AC words it, broker and scripts included.
- The poll runs every 3 s (a restore answers again after 5.5 to 7.2 s, E-54) and compares the proxy header with the page's own form. So the short form switches to the long form, or to the gate page, by itself as well.
- `{n}` working default: 3. Measured locally, an install took 49 s (E-126) and a stack's first install 59 s (E-205). The daily install adds a new volume, the switch and the checks, and an x64 server may be up to twice as slow (inference, E-126). It is a working default until Story 18.5 measures the host. Only 2 to 99 are shown, so the plural "minutes" is always right.
- The pages live in `demo/site/pages/`, outside the `/_demo/` file pattern, so the template text is never served raw.
- New spec files beside `gate.spec.mjs` rather than more tests in it (Rule 2). `gate.spec.mjs` is one serial context for the gate flow. The look check runs against stand-ins (a 403 for want of a unit cannot be caused on demand on a real stack; that is Story 18.8's), and the restart needs a reset. All three share the one Playwright config and the scratch-folder link.
- `fresh.js` is a separate script from `gate.js` (different behavior, no shared code).
- (Implementation) A heading is written without a final period, as the gate page's heading is: "The demo is starting fresh", "The demo is being installed again from scratch, as it is once a day", "The dashboards are busy". The body sentences keep theirs.
- (Implementation) `(pass)` takes the way an upstream is reached as the block of its import (`{block}`): `import pass { ... }`. The page route imports the `(pageupstream)` snippet, the five viewer routes the `(viewerupstream)` snippet, and the API route a plain `reverse_proxy iris:52773`. The `(page)` snippet takes the page's name as its argument: the rewrite, the `X-OcuDocket-Proxy` value and the file are the same word.
- (Implementation) A request that is not a read is answered as a `GET` by `(page)` (`method @notread GET`), because the file server answers a `POST` with 405 and the viewer's broker takes `POST`.
- (Implementation) The site's error route serves the short form only for a `GET` or `HEAD` outside the API when the error's status is 502, 503 or 504. Every other error keeps its bare status.
- (Implementation) `pages.spec.mjs` also reads `OCD_DEMO_MINUTES` (the `DEMO_INSTALL_MINUTES` the proxy holds), and `fresh.spec.mjs` also reads `OCD_DEMO_ROOT` (the repository, to read the screen's catalog texts with `ci/catalogs.py dump`). The look tests of `pages.spec.mjs` are independent of each other (no serial mode), so one failure does not hide the others.
- (Implementation) No test shows or pins a page's sentence. The long form's minutes are read as the first number of its paragraph.

**Veto-window items (the spec proceeds on the working default):**
1. Visible text not given by the ACs or the UX documents: the `<title>` "OcuDocket demo" on the three pages (as ruled for the gate page, R1), and the split of each page's specified sentences into a heading (the first sentence) and body text (the rest). No new words.
2. The public number `{n}` = 3 until Story 18.5 measures the daily install on the demo's server.

**Lead rulings at the spec gate (2026-12-03, unattended, policy 7fb552c):**
- L1 (decide): the pages' title "OcuDocket demo" (the gate page's, U-38) and the split of each specified wording into a heading and body text add no new public words; kept.
- L2 (decide): `{n}` = 3 is a working default (an implementation value, labeled as such), replaced by Story 18.5's measurement on the host.

**Integration ACs, Consumed-by / Consumes:**
- Consumed-by: Story 18.5 creates and removes `demo/state/daily-install` and sets `DEMO_INSTALL_MINUTES` from its measured install time. Story 18.8 shows the busy page when every unit is held by dashboards. Story 18.2 deploys these files and re-checks the restart live.
- Consumes: Story 18.1's Caddyfile, overlay, `demo/site/` and tests. Epic 1's `reset.sh`, `ci/stack.sh`, the shell's failure notice, its sign-in again on the demo, and banner 2.
- Integration AC: `fresh.spec.mjs` covers the consumer Sam's screen (Epic 1's shell) through the proxy on a real instance across a reset (tab A stays signed in with banner 2 once; tab B returns from the short form by itself). The marker's consumer, Story 18.5's host check, is stood in for by hand in `stack.test.sh`.
- Ledger inbox: none.

## Verification

**Commands:**
- `(loop) bash ci/tests/demo-files.test.sh` -- expected: all PASS, exit 0
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/proxy.test.sh` (timeout 600000) -- expected: all PASS including `pages.spec.mjs`, and no `ocd-epic18-proxy-*` project, volume or network left
- `(loop) TMPDIR="$SCRATCH" bash demo/tests/stack.test.sh` (timeout 600000) -- expected: all PASS including `gate.spec.mjs` and `fresh.spec.mjs`, one `RESTART` line, and `ci/stack.sh ls` shows no `demo181`
- `(once) bash ci/static-checks.sh` -- expected: exit 0
- `(once) for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null || echo "FAIL $t"; done` (timeout 600000) -- expected: no FAIL line
- `(once) for t in ci/tests/[n-z]*.test.sh; do bash "$t" >/dev/null || echo "FAIL $t"; done` (timeout 600000) -- expected: no FAIL line

`$SCRATCH` is the running session's scratchpad folder. Install `web/node_modules` with `npm ci --ignore-scripts` in `web/` if it is missing (gitignored).

**Shared surfaces:**
- `ci/tests/demo-files.test.sh`: the exact list of `demo/site` files and the names in `demo/.env.example`.
- `demo/tests/proxy.test.sh` section 20: the stopped instance's row.
- The Playwright config's `testMatch`, which `stack.test.sh` relies on for `gate.spec.mjs`.
- `.gitignore`.
- The addendum's section 2 rows, its section 3 list (`ci/tests/addendum.test.sh` asserts on both) and E-206's last sentence.
- The cap of `ci/stack.sh`.

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Throwaway environments:** `ci/stack.sh` stack `demo181` and compose projects `ocd-epic18-proxy-<random>`, each started and removed by its own test. Nothing runs on slot B or any `c50-slot-*`, and nothing remote is contacted.

**Mutations (Rule 19, one per AC; each applied, observed red, then reverted with `cmp` against a copy in the scratchpad):**
- AC 1: mutation: the site's `handle_errors` page route answers `respond "x" 599` instead of `import page fresh` -> `proxy.test.sh` red on the three stopped-instance page rows (short form for `/ocudocket/`, HEAD and `sign-in.json`). mutation: `location.reload();` in `fresh.js` replaced by `void 0;` (with the dark block of `demo.css` deleted in the same run) -> `pages.spec.mjs` red on both return tests (short form and long form: the page never reloads) and on the four dark-mode tests.
- AC 1 (review pass, the poll and the upstream statuses): mutation: `@down status 502 503 504` -> `@down status 503` in the Caddyfile -> `proxy.test.sh` red on the 502 and 504 short-form rows. mutation: the poll's rejection handler `}, wait);` -> `}, function () {});` in `fresh.js` -> `pages.spec.mjs` red on "a failed poll keeps the page polling". mutation: the poll's comparison `=== form` -> `!== null` (reload only when the answer carries no proxy header) -> the same test red at the form switch (short form to long form by itself).
- AC 2: mutation: `try_files /daily-install` -> `try_files /daily-install-x` in the Caddyfile -> `proxy.test.sh` red on every long-form row (the marker set, the HEAD row, `/ocudocket/`, the minutes row).
- AC 3: mutation: both `not path_regexp ... ^/ocudocket/api(/|$)` lines (the page route's and the error route's) deleted -> `proxy.test.sh` red on the API rows (the stand-in's 503 gets the short form, the stopped instance's API call and `/ocudocket/api` answer 503 instead of a bare 502, and the same with the marker set).
- AC 4: mutation: the viewer snippet's `@busy status 403` -> `@busy status 499` -> `proxy.test.sh` red on every busy row (six viewer paths, HEAD, the broker's POST, the marker's viewer row). mutation: a `handle_response` for 403 added to the API route (`import page busy`) -> the "403 from /ocudocket/api is unchanged" row red (503 with `busy`).
- AC 5: mutation: `header Cache-Control no-store` removed from the `(page)` snippet -> `proxy.test.sh` red (cache-control '' on every page row, and `pages.spec.mjs`) and `demo-files.test.sh` red ("the page snippet").
- AC 6: mutation: the `@media (prefers-color-scheme: dark)` block of `demo.css` deleted -> `pages.spec.mjs` red on the short form, the long form, the busy page and the gate page in dark mode (4 of 6 failures; the other two are AC 1's `fresh.js` mutation in the same run).
- AC 7: mutation: `rewrite * /pages/{args[0]}.html` -> `redir * /ocudocket/ 302` in the `(page)` snippet -> `stack.test.sh` red: "with the marker set, /ocudocket/ answered 302", and `fresh.spec.mjs` red at the same-address check of tab B's reload (expected 503, received 200).
- AC 3 (QA, the API boundary): mutation: the two exclusions `not path_regexp screenapi` and `screenerrapi` loosened from `^/ocudocket/api(/|$)` to `^/ocudocket/api` in the Caddyfile -> `proxy.test.sh` red on the three new (QA) rows (`/ocudocket/apiary` and `/ocudocket/api-view?a=1` with the stand-in down, `/ocudocket/apiary` with the instance stopped: 404 refused instead of the short form). Reverted; `demo/caddy/Caddyfile` byte-identical (`git diff --quiet`).
(QA) Files extended, none created: `demo/tests/proxy.test.sh` (three rows for names that only start with `api`). `mutations_demonstrated=1` (the QA pass added tests for one AC only).
- AC 1 and the site headers that Story 18.1 set (code review, after the readiness wait in `pages.spec.mjs` and the shared site headers; one run on a scratch copy of `demo/`, the rows distinct): mutation: `location.reload();` -> `void 0;` in `fresh.js` -> `pages.spec.mjs` red on both return tests and on the failed-poll test (3 failed, 8 passed), and the proxy test's Chromium row red. mutation: `import siteheaders` removed from `handle_errors` -> `proxy.test.sh` red on the four stopped-instance page rows (a `Server` header, no `nosniff`, no HSTS) and on the stopped-instance API row (`server 'Caddy'`). The worktree was not touched.
- AC 6 (code review, the banned words): mutation: "with a ticket" added to `busy.html`'s sentence -> `demo-files.test.sh` red "busy.html uses a word or mark the UX rules ban: ticket". Restored with `git checkout`; `git diff --quiet -- demo/site`.
- AC 7 (code review): the banner count after tab A's reload now waits on the as-of readout; no new mutation (the clause's code is Epic 1's shell), and the AC 7 line above stands.

Code review runs on the finished tree (2026-12-03): `demo-files.test.sh` 177 PASS; `proxy.test.sh` 611 PASS in 108 s (11 passed in Chromium) with no `ocd-epic18-proxy-*` project, volume or network left; `stack.test.sh` 30 PASS in 106 s with one `RESTART` line and no `demo181` stack left; `static-checks.sh` exit 0; `addendum.test.sh`, `catalogs.test.sh`, `readme.test.sh` and `tier-checks.test.sh` exit 0; the two `ci/tests` sweeps print no FAIL line.

The look and the return of the pages are pinned by `pages.spec.mjs` in `proxy.test.sh` (stand-ins); the restart on a real instance by `fresh.spec.mjs` in `stack.test.sh`. Final runs on the finished tree: `demo-files.test.sh` 176 PASS; `proxy.test.sh` 601 PASS in 98 s (10 Chromium cases); `stack.test.sh` 30 PASS in 105 s with one `RESTART` line; `static-checks.sh` exit 0; the two `ci/tests` sweeps with no FAIL line.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Behind the gate the proxy serves three static pages at the asked-for address with status 503, `no-store` and `X-OcuDocket-Proxy` set to `fresh`, `install` or `busy`. The short form answers a page path under `/ocudocket/` (not the API) when the instance does not answer or answers 502, 503 or 504. The long form answers every such page while `demo/state/daily-install` exists, with the minutes from `DEMO_INSTALL_MINUTES` (3 when empty or out of range). The busy page answers a 403 from a viewer path. API paths and every other 403 pass unchanged. `fresh.js` polls the same address every 3 seconds and reloads once when the answer is no longer its own page. The restart was watched on a local stack (addendum E-207 to E-209).

**Files changed.**
- `demo/caddy/Caddyfile`: the `(pass)` block import, the `(page)`, `(pageupstream)` and `(viewerupstream)` snippets, the site-level `handle_errors`, and the page/API/viewer routes.
- `demo/site/pages/fresh.html`, `install.html`, `busy.html`, `demo/site/fresh.js`: the pages and their script.
- `demo/compose.yml`, `demo/.env.example`, `.gitignore`, `demo/state/.gitkeep`: the marker mount, `DEMO_INSTALL_MINUTES`, the ignore rule and the placeholder.
- `demo/tests/stub/Caddyfile`, `demo/tests/proxy.test.sh`, `demo/tests/stack.test.sh`, `demo/tests/browser/playwright.config.mjs`, `demo/tests/browser/pages.spec.mjs`, `demo/tests/browser/fresh.spec.mjs`, `ci/tests/demo-files.test.sh`: the tests.
- The architecture addendum: the section "The proxy's pages" (E-207 to E-209), section 3's restart line and E-206's last sentence.

**Review findings.** 33 findings, none high. Patches applied (4 entries): the stand-in 502 and 504 routes and rows; the console-error filter limited to the page's own address; the poll-failure and form-switch test with its two mutation lines; the marker-folder `mkdir` and the wait before the stopped-instance marker row. Deferred (1): a stale marker has no expiry (owner Story 18.5). Every rejected finding and its reason is in the Review Triage Log.

**Follow-up review recommended:** false (no high finding; three medium findings patched, all in tests: the 502 and 504 rows, the console-error filter and the poll test).

**Verification.** After the last patch: `ci/tests/demo-files.test.sh` 0 FAIL; `demo/tests/proxy.test.sh` 605 PASS, including `pages.spec.mjs` (11 passed in Chromium) and no leftover project; `demo/tests/stack.test.sh` 30 PASS including `gate.spec.mjs`, `fresh.spec.mjs` and one `RESTART` line, and `ci/stack.sh ls` shows no `demo181`; `ci/static-checks.sh` exit 0; the two `ci/tests` sweeps print no FAIL line. Every AC has a `mutation:` line in `## Verification`.

**Residual risks.** The busy trigger is a stand-in until Story 18.8; a 500 from the instance passes through unchanged (about 0.5 s at the start of a restart); the live re-check is pending Story 18.2; the marker has no expiry (deferred to 18.5).
