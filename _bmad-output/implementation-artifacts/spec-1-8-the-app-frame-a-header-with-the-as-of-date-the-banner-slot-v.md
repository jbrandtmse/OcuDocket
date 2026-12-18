---
title: 'Story 1.8: The app frame: a header with the as-of date, the banner slot, views and the shell''s shared states'
type: 'feature'
created: '2026-12-01'
status: 'done'
baseline_revision: '9358fa358675e5c35cd25aa052d23ea34f6a031d'
baseline_commit: '9358fa358675e5c35cd25aa052d23ea34f6a031d'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-context.md'
  - '{project-root}/_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/EXPERIENCE.md'
  - '{project-root}/_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/DESIGN.md'
warnings: [oversized, multiple-goals]
deferred: []
---

<intent-contract>

## Intent

**Problem:** A signed-in tab shows `ocu-brand` and "Sign out" in a bare bar over the routed view. It has no header with the as-of date, no banner slot, no status polling or in-place refetch, no shared first-load, no-answer or reset states, no view frame, and no home-view slot order or feature filter. An address that no route matches throws NG04002 and resets the hash to `#/` (DW-41).

**Approach:** Add a shell `Frame` service that polls the status call through `Session`/`ShellApi`. It exposes the as-of text, features, changes-stopped flag, state version, pause and press hooks, and the one banner. Around the outlet, the shell draws the frame: skip link, sticky `ocu-app-header` (home link, as-of readout, Guide switch slot, `ocu-demo-reset-info`, Sign out), banner slot, guide-strip slot and main column. Add an `ocu-view` frame for views, the fixed home-slot order with run-time feature dropping, and a not-found route that opens home with banner 3. Prove it with tier 1 tests, a test-only frame page in the gallery build (Chromium, stubbed API) and Chromium specs on `ci/stack.sh` stacks.

## Boundaries & Constraints

**Always:**
- Every call goes through `ShellApi`, and no code outside it handles a 401. The tokens stay under the one `sessionStorage` key `ocudocket.session`, and the reset number joins them in the same stored object. Only `src/app/shell/` reads `sessionStorage`.
- Every word comes from the `Shell` catalog through `ocuText`. The as-of readout uses the Fixed entry `shell.header.as-of` ("Data as of {date}"): the label is the template's text before `{date}`, and the value is the status envelope's `asOfText`, never `asOf`. The screen formats no date except through `clock-time.ts`.
- Use the 1.6 components and do not restyle them: `ocu-banner`, `ocu-failure-notice`, `ocu-progress-line`, `ocu-back-link`, plus `ocu-brand` and `.link`/`.link-standalone`. Colors, sizes and type come only from generated tokens and type classes (rem, `min-height` only). New shell components are standalone, `OnPush`, with their own `.html` and `.css`.
- Focus moves only when a view opens, to its title. The first load, a sign-in, a way back, a banner and a changing figure move nothing.
- Each browser test signs in itself and opens its own page. The secret rule of 1.7 holds: no password or token is printed.
- The screen raises no `securitypolicyviolation` and no console error, apart from the one Chromium line for a refused call (E-112).

**Never:**
- No Guide switch, guide strip, decision count, decision list or other area content. Epic 4 and Epic 11 fill those slots. No `startsFreshAt`/`changesStopped` server work (Story 1.12) and no demo form of `sign-in.json` (Story 1.13).
- No change to `ShellApi`'s 401 rules, the generators, `release/steps`, the root `README.md`, `module.xml`, roles or `irislib/`/`irissys/`. No new npm dependency. No ObjectScript beyond `Shell.cls` entries.
- No skeleton placeholders, countdown, icon or color change in `demo-reset-info`. No banner that warns before a reset or reports a change made elsewhere. No disabled or "coming soon" control for an absent feature. No orientation lock and no time limit.
- No browser, install or reset test on slot A or port 52773. DW-42 (Duplicate Tab shares tokens) is the owner's; do not design around it.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Frame order | signed-in tab, any view | top to bottom: skip link (visually hidden until focused), `ocu-app-header` (`<header>`, `position: sticky; top: 0` on every view), banner slot, guide-strip slot (`<section aria-label>` `shell.frame.guide`, rendered only when a strip is provided), `<main id="ocu-main" tabindex="-1">` with `spacing-24` above and `spacing-32` below; 1 px `line` between regions; over 1024 px the header content and main column are at most `content-max` wide (gutters included) and centered, the header background full width | none |
| Header at 1024 | local install, 1024 wide | one row, at least `header-height` high, a `hairline` `line` border below, no `box-shadow`. Left: home link `<a>` (aria-label `shell.header.home`, `ocu-brand` inside), a `spacing-36`-high divider, and the readout: label in `type-label`/`ink-muted` over value in `type-body-strong`. Right: Guide switch slot (empty), its divider only when the slot is filled, `ocu-demo-reset-info` (demo only), "Sign out" last (`button.link.link-standalone`, `type-body-strong`, at least `touch-min` high) | none |
| Header wraps | 600 wide; also text at 200% | the row wraps (`flex-wrap`) with `spacing-12` under its last line. Every part stays visible inside the viewport, and nothing is cut or moved into a menu | none |
| As-of, supplied | fresh install | header text "Data as of" + "Friday, December 11, 2026" (accessible text "Data as of Friday, December 11, 2026") | the readout appears with the first status answer; until then the header shows without it |
| As-of, Monday | stack started with `OCUDOCKET_AS_OF=2026-12-14` | "Data as of Monday, December 14, 2026", no note | none |
| Home link | press it from a scrolled view or a scrolled home | home view, `scrollY` 0 | none |
| demo-reset-info (tier 1, fixtures) | `sign-in.json` `demo` true; `startsFreshAt` `2026-12-11T15:19:00Z`, then null | "List starts fresh" over `formatInstant(…, 'time')` ("10:19 AM EST" in `America/New_York`), then over "Not due"; no icon; no timer; text unchanged as the time nears | `demo` false, or the file is unreadable: absent |
| Banner order (tier 1) | flags: changes stopped, moved reset number, not-available address, in any combination | only the lowest number shows. (1) warning tone, lead `shell.banner.stopped-lead`, sentence `shell.banner.stopped`, no Close, while `changesStopped`. (2) neutral `shell.banner.fresh`, no Close. (3) neutral `shell.banner.not-available`, with Close | none |
| Reset number (tier 1) | the first status answer after a sign-in, then each poll | nothing stored: store it, no banner. Same number: nothing. Different number: store it, banner 2 once, however far it moved. `Frame.pressStarted()` clears banner 2. Clearing the tokens (sign-out, ended session) keeps the stored number | storage throws: in memory for the page |
| Banner 3 lifetime (tier 1) | a not-available address, then Close or a navigation away from home | banner 3 goes | none |
| Changes stopped hook (tier 1) | `changesStopped` true, then false | `Frame.changesStopped()` is true then false; a test-only consumer removes its action control and leaves nothing in its place | none |
| First load | after sign-in, before the first status answer | header at once; `ocu-progress-line` `shell.frame.loading` in the main column; no outlet content; no skeleton | the first read fails: header plus `ocu-failure-notice` at the top of the main column, whose Try again reads the status again; polling goes on; the first answer replaces it with the view |
| Polling (tier 1, fake timers) | screen visible | a status read at most every 5 s (`POLL_MS` = 2000); one read at once on `visibilitychange` to visible; no reads while hidden or signed out | none |
| Version moved | a poll's `stateVersion` differs from the applied one | `Frame.version()` takes the new value; the open view (test-only, loads keyed on `version()`) loads again in place: scroll position, focus and an open `ocu-in-place` unchanged; nothing else reloads; no message | while `Frame.pause()` is held: no change; the latest version applies when the last pause is released |
| No answer | two reads in a row fail (network or non-401 error) after a first answer | `ocu-failure-notice` between the frame and the main column; the view and its figures stay; polling goes on; the next answer removes the notice | one failure alone shows nothing |
| Reset, local (browser, stack) [ruled A, U-22] | the frame open on a view; `./reset.sh` runs in the stack's folder | during the reset the no-answer failure notice with "Try again" shows. Afterward the tab's tokens are refused (measured, E-114), so the sign-in shows with `shell.sign-in.ended`. After the reader signs in again, the same address opens, loaded again, with banner 2 once | none |
| Not-found address (DW-41) | after a sign-in, `#/nowhere`; or an area route whose feature the status does not list; opened by reload, Back or link | home view with banner 3; hash `#/`; no NG04002 and no console error | none |
| Feature dropping (tier 1) | areas with features `a` and `b`; status lists only `a` | `b`'s slot, route and guide step are absent: no element, no disabled control, no empty space | none |
| Slot order (tier 1) | test areas using each `HOME_SLOT_ORDER` value, listed out of order | rendered as decision count, decision list, to-do, KPIs, task-ways, other views; a `guideOnly` slot only while `Frame.guideOn()` (true until Epic 4 drives it) | none |
| View (harness) | open a test-only view from a scrolled home | `ocu-view`: `ocu-back-link` (`shell.view.home`, to `/`), then `<h1 class="type-display-lg" tabindex="-1">` holding the title; opens at `scrollY` 0; focus on the h1; own hash address | none |
| Way back (harness) | back-link, or browser Back, from the view | home at the reader's earlier `scrollY` (±1 px); focus not moved by the shell | none |
| Reload (harness and stack) | reload on a scrolled view or home | same address, still signed in, same `scrollY` after the first render | none |
| Narrow | under 64rem (1024 px) wide | one `type-body` `ink-muted` line `shell.frame.narrow` at the top of the home view, above the slots; at 1024 it is absent; nothing is cut | none |
| First view (browser, stack, 1024x768) | fresh install, run twice: no banner; banner 2 (a stored reset number planted before load) | the as-of value's box lies inside the viewport without scrolling, both times; file `web/browser/frame.spec.ts`, the shell's own | none |
| Keyboard (harness and stack) | Tab from the top | first stop: the skip link, visible at the header's left end while focused. Pressing it focuses `#ocu-main` with no hash change. Then header controls, banner Close, guide strip, main column, in reading order. `<header>`, the guide section and `<main>` are landmarks; `lang="en"` | none |
| Integration (Rule 1) | the header and banner, consumers of `Frame`, on a stack | after a sign-in the header shows the instance's `asOfText`; status requests repeat at least every 5 s (network log over 12 s); a planted different reset number shows banner 2 | none |

</intent-contract>

## Code Map

- `web/src/app/shell/root.component.{ts,html,css}` -- today: signed-in → `.bar` (brand + Sign out) and `<router-outlet />`; otherwise `ocu-sign-in`. The effect starts `router.initialNavigation()` once and calls `session.readStatus()` at each sign-in. The frame template replaces `.bar`, and `Frame.start()`/`stop()` replace the bare `readStatus()` call.
- `web/src/app/shell/session.ts` -- `SESSION_KEY` `ocudocket.session`; `readStored`/`writeStored` (access and refresh, both non-empty); `status` signal (`Envelope & {data: StatusPayload}`); `readStatus()` swallows errors and drops an answer that arrives after sign-out (L116-124). Extend: stored `resetNumber?: number`; `clear()` keeps it; `readStatus(): Promise<boolean>`; `noteResetNumber(n): boolean` (true = moved from a different stored number).
- `web/src/app/shell/shell-api.ts` -- unchanged. `ShellApi.send` handles 401 and ends the session through `Session.end`. Frame reads only through `Session`.
- `web/src/generated/api.ts` -- `Envelope {asOf, asOfText, dataset, stateVersion}`, `StatusPayload {stateVersion, capturedAt, resetNumber, restoredAt, startsFreshAt, changesStopped, serverTime, features}`, `getStatus()` (auth). A shipped instance lists `features: ['status']` (measured 2026-12-01).
- `web/src/app/shell/app.routes.ts` -- `withHome(areas)`: `''` → `HomeComponent`, area routes with `data.feature`; no wildcard (DW-41). `app.config.ts`: zoneless, `withHashLocation()`, `withDisabledInitialNavigation()`.
- `web/src/app/shell/area.ts` -- `AreaInfo.slot {order, component}`, `HomeSlot`, `sortSlots`, `routesOf`/`slotsOf`/`guideOf`, `invalidRoutePaths`. `web/tools/gen-areas.mjs` emits `areaRoutes`, `homeSlots`, `guideSteps`; it is not edited.
- `web/src/app/shell/home.component.{ts,html}` -- `HOME_SLOTS` token (tests supply lists), loads slot components through `PendingTasks`, no filtering.
- `web/src/app/shell/text.pipe.ts` -- `fill(text, params)` and `ocuText`. Add `around(key, name): {before, after}` beside `fill`. It splits the catalog template at `{name}`, so the readout never parses a sentence.
- Components to compose: `banner.component.*` (`tone`, `closable`, `close`, `[lead]` slot), `failure-notice.component.*` (`read` required), `progress-line.component.ts` (`text`), `back-link.component.*` (`text`, `to`, routerLink), `clock-time.ts` `formatInstant(instant, 'time')`, `brand.component.*` (no inputs), `in-place.component.*` (harness), `web/src/styles/base.css` `.link`, `.link-standalone`, global `:focus-visible`.
- `src/OcuDocket/Text/Shell.cls` -- `XData Entries`; `shell.header.as-of` (Fixed, `ci/catalogs.py` `FIXED` L41-46, unchanged) and `shell.banner.close` exist. Keys must have three kebab segments, no `!`, no banned words. Escape non-ASCII (`…`).
- Tokens (`src/generated/tokens.css`): `--color-header`, `--color-line`, `--color-ink-muted`, `--spacing-header-height`, `--spacing-gutter`, `--spacing-content-max`, `--spacing-touch-min`, `--spacing-hairline`, `--spacing-12/16/20/24/32/36`. Type classes `type-label`, `type-body`, `type-body-strong`, `type-display-lg`. The lint (`web/tools/lint-screen.mjs`) refuses `px` (media queries use `64rem`), fixed heights, inline templates and styles, `Intl`/`toLocale*` outside `clock-time.ts`, and `sessionStorage` or 401 handling outside the shell.
- `web/src/app/shell/gallery/main.ts` -- the test-only gallery entry (`angular.json` configuration `gallery`, output `dist-gallery/`, base `/ocudocket/`). `web/playwright.gallery.config.ts` (`testDir: 'components'`), `web/components/shared-components.spec.ts` serves the build with `web/tools/serve-dist.mjs` (`serveDist(folder)`; a missing route path answers `index.html`). `ci/tests/web.test.sh` L182-189 asserts no gallery code reaches `web/dist/`.
- `web/src/app/shell/shell.spec.ts` -- `stubNetwork` (L31-40), `envelope` fixture, root tests that assert `.bar`, `button.link-standalone` and `ocu-brand` placement (L71-82), and the deep-address and sign-out tests on `#/probe`. `session.spec.ts` pins the stored shape.
- `web/browser/screen.spec.ts` (expects `ocu-home` and `#/` after sign-in), `sign-in.spec.ts` (Sign out press L333-390, `ocu-home` waits), `look.spec.ts` (`open()` L24-41, tab probes L145-175). All run in the install tier's default Playwright call (`ci/install-tier.sh` L1802, `OCD_SCREEN_URL`, user, password). The custom stack (L2187-2258) has `OCUDOCKET_AS_OF=2026-12-14` and runs `browser/sign-in.spec.ts` as `pat`.
- `ci/stack.sh` -- `up` writes `.env` with only `OCUDOCKET_WEB_PORT` (L360 bare, L421 and L460 normal, the retry included); `reload` keeps `.env`; `restore` runs `./reset.sh` in the stack folder; `info` prints `dir=`/`port=`. Usage text L3-8 and `usage()` L42-50. Hermetic test: `ci/tests/stack-sh.test.sh`.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- the last row is E-113, so the next is E-114. `ci/tests/addendum.test.sh` pins rows with `has(n, …)` and an order check.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Text/Shell.cls` -- add `shell.header.home` "OcuDocket, home", `shell.header.starts-fresh` "List starts fresh", `shell.header.not-due` "Not due", `shell.banner.stopped-lead` "Changes stopped.", `shell.banner.stopped` "An action could not be completed or put back. A reset starts changes again.", `shell.banner.fresh` "The list has started fresh. Earlier decisions and the decision log are cleared.", `shell.banner.not-available` "That page is not available now. This is the decision list.", `shell.frame.skip` "Skip to the decision list", `shell.frame.loading` "Loading the decision list…", `shell.frame.narrow` "This screen is designed for a tablet on its side or a laptop. In a narrower window it wraps.", `shell.frame.guide` "Guide", `shell.view.home` "Decision list". Each is quoted in EXPERIENCE or the epic's AC.
- `web/src/app/shell/session.ts` -- the extensions in the Code Map. Rows "Reset number" and "Reset, local".
- `web/src/app/shell/frame.ts` (new) -- `Frame` (`providedIn: 'root'`): `start()`/`stop()`, polling and visibility, first-load state, no-answer count, `asOfText`, `features`, `changesStopped`, `startsFreshAt`, `version` (applied; held while paused), `pause(): () => void`, `pressStarted()`, `banner` (computed lowest), `closeBanner()`, `notAvailable()`, `guideOn` signal (true), `demo` (from `Session.signInFile()` once per start; false on failure), `FRAME_PARTS` token `{guideSwitch?, guideStrip?}` (default `{}`; Epic 4's contract story provides it). Rows "Polling", "Version moved", "No answer", "First load", the banner rows, "Changes stopped hook".
- `web/src/app/shell/app-header.component.{ts,html,css}` (new, `ocu-app-header`) and `demo-reset-info.component.{ts,html,css}` (new, `ocu-demo-reset-info`, input `startsFreshAt`) -- rows "Header at 1024", "Header wraps", "As-of", "Home link", "demo-reset-info". The home link navigates to `/` and scrolls to the top.
- `web/src/app/shell/view.component.{ts,html,css}` (new, `ocu-view`, title projected) -- row "View". It focuses its h1 after the first render.
- `web/src/app/shell/root.component.{ts,html,css}` -- the frame (row "Frame order"), the skip link (`href="#ocu-main"`, with a click handler that prevents the hash change and focuses `<main>`), the first-load and no-answer notices, the banner slot, and scroll keeping. The home view's `scrollY` is remembered on leaving home and restored on a return by back-link or popstate, but not by the home link. On reload the open address's `scrollY` is restored after the first render (`history.scrollRestoration = 'manual'`, position kept in `history.state`).
- `web/src/app/shell/app.routes.ts` -- each area route gets `canMatch` (feature listed, waiting for the first answer); the last route is `{path: '**', redirectTo: () => { inject(Frame).notAvailable(); return ''; }}`. Rows "Not-found address" and "Feature dropping". DW-41.
- `web/src/app/shell/area.ts`, `home.component.{ts,html,css}` -- `HOME_SLOT_ORDER` (`decisionCount` 10, `decisionList` 20, `todo` 30, `kpis` 40, `taskWays` 50, `otherViews` 60), `slot.guideOnly?`, home filters by `Frame.features()` and `guideOn()`, plus the narrow line. Rows "Slot order", "Feature dropping", "Narrow".
- `web/src/app/shell/text.pipe.ts` -- `around()`.
- `web/tools/lint-screen.mjs`, `web/tools/checks.test.mjs` -- refuse `orientation.lock` in any `.ts` (one failing and one passing case), and update the header comment and success line.
- `web/src/app/shell/frame.spec.ts` (new), `session.spec.ts`, `shell.spec.ts` -- Vitest with `stubNetwork` and fake timers. Cover every row marked tier 1, plus the first-load and no-answer rows, version and pause, feature and slot rows, the not-found route in jsdom (`router.url` `/` and banner 3), and the stored-shape change. Update the 1.7 root assertions to the header.
- `web/src/app/shell/gallery/frame/` (new, test-only: a harness page bootstrapping the real `RootComponent` with `provideRouter(withHome(testAreas), …)`, `HOME_SLOTS`, `FRAME_PARTS` test strip and switch, a tall home slot, and a test view using `ocu-view` with tall content, an `ocu-in-place` and a load counter keyed on `Frame.version()`), `gallery/main.ts` (bootstraps the harness when `location.search` is `?frame`), `web/components/frame.spec.ts` (new; Chromium; `page.route` stubs `sign-in.json`, `/login`, `/v1/status` under `/ocudocket/`) -- rows "View", "Way back", "Reload", "Version moved", "Home link", "Header wraps", "Narrow", "Keyboard", "Frame order", light and dark.
- `web/browser/frame.spec.ts` (new; reads `OCD_SCREEN_URL`, `OCD_SCREEN_USER`, `OCD_SCREEN_PASSWORD`, optional `OCD_SCREEN_AS_OF_TEXT`, default "Friday, December 11, 2026") -- rows "Header at 1024" (computed sizes from the token front matter, as `look.spec.ts` does), "As-of" (test title contains `as-of`), "First view" (twice), "Keyboard", "Not-found address", "Integration", demo-reset-info absent on a local install.
- `web/browser/reset.spec.ts` (new; skips unless `OCD_SCREEN_RESET_DIR` names a stack folder holding `reset.sh`; runs it with `child_process`) -- row "Reset, local".
- `web/browser/screen.spec.ts`, `sign-in.spec.ts`, `look.spec.ts` -- follow the header: Sign out in `ocu-app-header`, the frame's first load, and the extra tab stops.
- `ci/stack.sh`, `ci/tests/stack-sh.test.sh` -- `up --env NAME=VALUE` (repeatable; the name matches `OCUDOCKET_[A-Z_]+` and is not `OCUDOCKET_WEB_PORT`; otherwise usage exit 2). Each line is written after the port line wherever `.env` is written, and kept by `reload`. Update the usage and the header.
- `ci/install-tier.sh` -- default Playwright call: add `OCD_SCREEN_RESET_DIR="$tree"`, and fail unless the reset test passed. Custom stack: also run `browser/frame.spec.ts --grep as-of` with `OCD_SCREEN_AS_OF_TEXT="Monday, December 14, 2026"`, scrubbed like the existing run. Update the header comment and the PASS texts.
- `ci/tests/web.test.sh` -- extend the gallery-stays-out check so it also covers the frame harness (no `ocu-frame-harness` and no harness test area in `web/dist/`).
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md`, `ci/tests/addendum.test.sh` -- E-114: "A refresh token issued after the capture is refused (401) after `./reset.sh`, like the access token (E-80): measured 2026-12-01 on a `ci/stack.sh` stack, 11 s after the sign-in, so a local install's tab signs in again after a reset." Pin it with `has(...)` and the order check.

**Acceptance Criteria:**
- Given a signed-in tab at 1024 px and wider, when the frame renders, then rows "Frame order", "Header at 1024" and "Header wraps" hold in Chromium in light and dark, and Sign out and the home link live in `ocu-app-header`.
- Given a fresh supplied install, and a `ci/stack.sh` stack started with `--env OCUDOCKET_AS_OF=2026-12-14`, when the home view opens, then the header reads "Data as of Friday, December 11, 2026" and "Data as of Monday, December 14, 2026" respectively, from `asOfText`.
- Given `demo` true or false in `sign-in.json`, when the header renders, then `ocu-demo-reset-info` shows per its row, or is absent.
- Given the banner, reset-number, changes-stopped, slot and feature rows, when their inputs occur, then the tier 1 tests observe exactly the stated outcomes.
- Given the screen is visible, when time passes, the version moves, a pause is held, or two reads fail, then rows "Polling", "Version moved" and "No answer" hold (tier 1 and harness).
- Given a local stack with the frame open, when `./reset.sh` runs, then row "Reset, local" holds (ruled A, U-22).
- Given an address that leads nowhere (DW-41), when it is opened after a sign-in, then the home view opens with banner 3 and no console error.
- Given a test-only view, when it is opened, left by back-link or Back, or reloaded, then rows "View", "Way back" and "Reload" hold in Chromium.
- Given a 1024x768 window on a fresh install, when the first-view test runs with no banner and with banner 2, then the as-of date is visible without scrolling both times.
- Given a keyboard, when the reader tabs from the top, then row "Keyboard" holds, and no focus moves on the first load, a sign-in, a way back or a banner.

### Review Findings

Code review 2026-12-02 (stage `cr`, tier full-opus; layers blind-hunter B, edge-case-hunter E, verification-gap V, acceptance-auditor A, plus the reviewer's own Rule 2 and Rule 14 checks R). Diff: `9358fa3` to the working tree, `_bmad-output/` left out. Each entry: severity, fix-risk, footprint, spec-status.

- [x] [Review][Patch] (high; fix-risk low: two imports and one guard test; in-story; clear) The browser specs import the gitignored `src/generated/strings`, which CI's install job never generates (it runs only `npm ci --ignore-scripts` and the Chromium install), so `frame.spec.ts` and `reset.spec.ts` fail to load and the install tier goes red on merge. Reproduced: a copy of `web/` with no `src/generated/` lists 0 tests (E) [web/browser/frame.spec.ts:6, web/browser/reset.spec.ts:7]
- [x] [Review][Patch] (high, Rule 6; fix-risk low: test-only rewrite; in-story; clear) `frame-words.test.mjs` pins twelve catalog texts word for word, none of them Fixed: against AD-22 ("A test names a state, not its sentence, except for wording marked Fixed") and the Catalogs convention ("Tests pin word for word only Fixed strings") (A) [web/tools/frame-words.test.mjs:13-27]
- [x] [Review][Patch] (medium; fix-risk med: polling timing; in-story; clear) A status read that never settles stops the polling for good: every tick and "Try again" join it, `failures` never rises, and the no-answer notice never shows. The generated client has no timeout (B+E+A) [web/src/app/shell/frame.ts:116-125]
- [x] [Review][Patch] (medium, Rule 19; fix-risk low: one tier 1 test; in-story; clear) Row "Reset, local": "the same address opens" cannot fail on a stack, where `#/` is the only address a signed-in tab can be on (B+V) [web/browser/reset.spec.ts:38-42]
- [x] [Review][Patch] (medium, Rule 19; fix-risk low: one tier 1 test; in-story; clear) The root's `frame.stop()` on a sign-out or an ended session has no test: removing it leaves the earlier sign-in's banner, pause and phase on the next sign-in, and every test still passes (V) [web/src/app/shell/root.component.ts:39-40]
- [x] [Review][Patch] (medium, Rule 19 hermeticity; fix-risk low: one line; in-story; clear) The harness way-back test reads `scrollY` before the shell has placed the page (`placed()` not awaited) (V) [web/components/frame.spec.ts:1201-1207]
- [x] [Review][Patch] (medium, Rule 19 hermeticity; fix-risk low: assertion and title; in-story; clear) `shell.spec.ts` "reads the status once at start with a stored session" passes only while it finishes inside `POLL_MS` of real time (V) [web/src/app/shell/shell.spec.ts:140-151]
- [x] [Review][Patch] (low; fix-risk low; in-story; clear) AC 5 says "tier 1 and harness", but the harness has no "No answer" test, and its `failing` switch is never set (B+A) [web/components/frame.spec.ts:894-921]
- [x] [Review][Patch] (low; fix-risk low: a title; in-story; clear) `--grep as-of` selects three tests, because both first-view titles contain "as-of", so the custom-stack step runs more than its PASS text says (B) [web/browser/frame.spec.ts:584, ci/install-tier.sh:71]
- [x] [Review][Patch] (low; fix-risk low; in-story; clear) If the failure-notice wait fails, `./reset.sh` keeps running while the install tier moves on (B+E) [web/browser/reset.spec.ts:727-733]
- [x] [Review][Patch] (low; fix-risk low; in-story; clear) "A stack that already exists keeps the .env it has" (`up --env`) has no test (B) [ci/tests/stack-sh.test.sh:357-395]
- [x] [Review][Patch] (low; fix-risk low; in-story; clear) The stack spec's "no demo line on a local install" can pass before the frame has read `sign-in.json` (B) [web/browser/frame.spec.ts:573]
- [x] [Review][Patch] (low; fix-risk low; in-story; clear) On an existing stack that is not healthy, a failed in-place install retries with `write_env`, which drops the stack's earlier `--env` lines (E) [ci/stack.sh:478]
- [x] [Review][Patch] (low; fix-risk low; in-story; clear) "keeps no state of a sign-in after stop" asserts `demo()` false on a frame whose `demo` was never true (V) [web/src/app/shell/frame.spec.ts:1883-1889]
- [x] [Review][Patch] (low; fix-risk low; in-story; clear) `ocu-demo-reset-info` has no stylesheet of its own (Always: "with their own `.html` and `.css`") (A) [web/src/app/shell/demo-reset-info.component.ts:17]
- [x] [Review][Patch] (low, Rule 2; fix-risk low; in-epic; clear) `frame-words.test.mjs` repeats `sign-in-words.test.mjs`'s catalog read with no stated reason; the read becomes one helper in `fixture.mjs` (R) [web/tools/frame-words.test.mjs, web/tools/sign-in-words.test.mjs:31-33]
- [x] [Review][Patch] (low, Rule 14; fix-risk low; in-story; clear) A literal U+2026 in source code (R) [web/tools/frame-words.test.mjs:22,44]
- [x] [Review][Defer] (low, Rule 2; fix-risk med: one helper module for five spec files; in-epic; clear) `web/browser/frame.spec.ts` and `web/components/frame.spec.ts` copy `style`, `box`, `px` and the front-matter read of `shared-components.spec.ts`/`look.spec.ts`, and `watch`/`requireEnvironment` of `sign-in.spec.ts`; the spec's reason is "follows look.spec.ts's open() and token reads" (R) [web/browser/frame.spec.ts:21-91, web/components/frame.spec.ts:16-131] — deferred: DW-46, wontfix-accepted, reopen when a later story's spec file adds a further copy of these helpers

Rejected:
- B6 (false) The `beforeunload` listener adds nothing `pagehide` does not do: measured in this pass, with the listener removed the harness reload test went red in light and dark (the position came back as 0, not 400), so in Chromium the position written at `pagehide` is not kept for a reload; the listener stays.
- B7+E5 (low) A Ctrl, Cmd, Shift or middle click on the skip link opens `#ocu-main`, a route that leads nowhere: unlikely, and the new tab shows the home view with banner 3; a fix would reverse the modifier-key rule pinned in the last pass.
- E2 (low) `pause()` while the frame is stopped leaves `pauses` at 1: only views call `pause()`, and views render only while the frame runs.
- E3 (low) An answer read before a sign-out lands after a new sign-in: needs a sign-out and a sign-in inside one in-flight read; the guard would add state to the session.
- E4 (low) A scrolled sign-in page carries its offset into the first view: the sign-in fits a 1024 by 768 window; a fix adds guards to the keeper.
- E7 (low) `up --env` on an existing stack keeps its `.env` without a warning: documented ("A stack that already exists keeps the .env it has"), adjudicated in the last pass (B5).
- E8 (low) An `--env` value with `$`, `#` or quotes: the grammar is the name's; adjudicated in the last pass (B5).
- E9 (low) `reset.sh`'s own wait can outlast the 200 s child timeout: a reset that slow already fails the 60 s target.
- E11 (maybe-false; would be low) A restarting instance answers 404: not seen on two stacks and the install tier; settling it needs a 404 observed during `./reset.sh`.
- E13 (low) The `orientation.lock` lint misses `?.` and bracket forms: adjudicated in the last pass (B11).
- V3 (low) "the frame hooks" test checks types: adjudicated in the last pass (V10).
- V6 (low) The changes-stopped consumer is test code: the row names a test-only consumer, and the flag itself is pinned.
- V7 (low) Rows inside covered criteria have no `mutation:` line of their own: every criterion has one (last pass, V2); "Header wraps" is pinned by the 600-wide case.
- A3 (low) `gapTight` is not applied before the header wraps: DESIGN measured the demo header in one row at its default gap at 1024; tight gaps matter only below 1024, where the page wraps by design.
- A5 (low) `ocu-demo-reset-info` is never drawn in Chromium: the readout style is shared with the as-of readout, which Chromium checks; Story 1.13's demo stack draws the line for real.
- A6 (low) The harness plants tokens rather than signing in: each harness test is self-contained, the stack specs sign in, and a sign-in in the harness would move Chromium's focus start point under the keyboard tests.
- A8 (low) `reset.spec.ts` passes over transport and 4xx/5xx lines and has no policy listener: the exception for a restarting instance was adjudicated in the last pass (V15); the screens it reaches are watched by `frame.spec.ts` and `sign-in.spec.ts`.
- A9 (low) A not-found address reached by Back is not tested: the `**` route and the feature check do not depend on what started the navigation.

## Spec Change Log

- 2026-12-02, lead (unattended ruling U-22, veto window): the intent gap on the local reset is ruled reading A. `epics.md` Story 1.8's AC and UX-DR114, and EXPERIENCE "A reset under an open screen", are amended with `[AMENDED 2026-12-02, Story 1.8, unattended ruling U-22 ...]`: on the demo the tab stays signed in (it signs in again by itself); on a local install the sign-in shows with "Your session ended. Sign in again. Nothing was changed." and the same view opens after it, reloaded, with banner 2 once. Reading B (keeping the password in the tab) is rejected. Status set to `ready-for-dev`.

## Review Triage Log

### 2026-12-01 - Review pass
- verdicts: 42 findings - high 0, medium 12, low 29, false 1, maybe-false 0
- findings (blind hunter B, edge-case hunter E, verification-gap V, intent-alignment auditor I reported no finding, only readings):
  - `[low]` `patch` B1 reset.spec: the `./reset.sh` promise has no handler until it is awaited - handler attached at creation, output buffer raised.
  - `[false]` `reject` B2 reset test assumes behavior E-114 never measured - the spec passed on two real stacks and the install tier; E-114 is only the post-reset 401 fact, the test waits for the failure notice itself.
  - `[medium]` `patch` B3 ScrollKeeper writes `replaceState` on every scroll event, unguarded - saved 200 ms after the last scroll, on `pagehide` and `beforeunload`, and in a try/catch.
  - `[medium]` `patch` B4 Frame.stop leaves pauses and a stale read behind - generation counter; stop resets the pauses; tier 1 test added.
  - `[low]` `reject` B5 `up --env` is silent on an existing stack and checks only the name - a reload keeps the stack's `.env` by design and the value check is the stated grammar; the newline hole is V3.
  - `[medium]` `patch` B6 the HOME_SLOT_ORDER test cannot see four slots swap - six distinct components, the whole order asserted.
  - `[low]` `patch` B7 a test title claims more than it checks, and an unused `server` - title and the unused value corrected.
  - `[low]` `patch` B8 a divider shows before the first answer - the divider moved inside the readout's `@if`.
  - `[low]` `reject` B9 the skip link's left edge uses `100vw` - half a scrollbar width, visible only while the link has focus; a fix adds layout code for a few pixels.
  - `[low]` `reject` B10 the gallery's `?frame` flag is never cleared - test-only build, each Playwright context starts empty.
  - `[low]` `reject` B11 the `orientation.lock` lint misses `?.` and bracket forms - a guard against a stated Never, not a security boundary; the spelling in the spec is the dotted one.
  - `[low]` `reject` B12 `POLL_MS` 2000 has no stated reason - the reason is in the spec's Design Notes (a reset takes 6 to 11 s); the tests pin "at most 5 s apart".
  - `[medium]` `patch` E1 a stop then a start while a read is in flight lets the old read apply - same fix as B4 (generation checked in `read()`, `inFlight` cleared only by its own read).
  - `[medium]` `patch` E2 a pause held over a stop freezes the next sign-in - same fix as B4; a release from an earlier generation does nothing.
  - `[low]` `patch` E3 the sign-in.json answer after a stop sets the demo flag - guarded by the generation.
  - `[medium]` `patch` E4 `#/nowhere?x=1` keeps its query after the redirect, so banner 3 is cleared at once - the path alone is compared; tier 1 test added.
  - `[medium]` `patch` E5 unthrottled `replaceState` - same fix as B3.
  - `[low]` `patch` E6 an older `place()` can scroll a newer view - a sequence number guards the scroll.
  - `[low]` `patch` E7 `toHome` rejection escapes - caught.
  - `[low]` `patch` E8 Ctrl, Cmd, Shift or Alt on the home link and the skip link is swallowed - such clicks are left to the browser.
  - `[low]` `patch` E9 reset promise rejection - same fix as B1.
  - `[low]` `reject` E10 `install-tier.sh` redacts with `sed "s/$pw/.../"` - the sed form is the existing pattern for the tier's fixed generated password; unverified for a password with `/`, and the account is the tier's own.
  - `[low]` `reject` E11 focus moves to the h1 when a view opens at a reload or a sign-in - a reopened view is a view that opens (EXPERIENCE: focus to the title when a view opens); the first load of the home view moves nothing.
  - `[low]` `reject` E12 guide steps are not filtered by feature - the generated step list is Epic 4's to consume, and `Frame.features()` is what it filters on; nothing in Story 1.8's tasks renders a step.
  - `[low]` `reject` E13 the default install-tier call does not carry `OCD_SCREEN_RESET_DIR` - the reset runs once after the first stack's final check, because running `./reset.sh` mid-tier broke the later restoredAt checks; the tier still fails unless the reset spec ran and passed.
  - `[low]` `reject` E14 E-114 says "11 s after the sign-in" - the wording is the spec's own text for the row.
  - `[low]` `patch` V1 the first-view criterion has no mutation line - mutation applied (a 900 px top padding on the header bar, stack built from it), red in both runs, reverted with `cp`, line recorded in `## Verification`.
  - `[low]` `reject` V2 rows inside covered criteria have no mutation line of their own - Rule 19 asks one demonstrated mutation per criterion; the criteria are covered by the 17 earlier lines and the new ones.
  - `[medium]` `patch` V3 the newline guard of `up --env` has no test - `stack-sh.test.sh` case added; mutation recorded.
  - `[medium]` `patch` V4 the demo-false and unreadable assertions can pass before the file is read - the stub counts reads of sign-in.json and the tests wait for it to have been read and settled.
  - `[medium]` `patch` V5 absence assertions on the harness have no positive wait - banner 3 first, then `ocuPlaced()` (which waits for the slot loads), then the absence.
  - `[medium]` `patch` V6 fixed sleeps against the keeper's deferred scroll - `ScrollKeeper.whenPlaced()` exposed to the harness as `window.ocuPlaced()`; the 150 ms wait is gone.
  - `[low]` `patch` V7 `statusTexts` read before the async handler filled it - `expect.poll`.
  - `[low]` `patch` V8 the demo-reset-info text is compared with the formatter it uses - the 10:19 AM EST fixture of the spec row is pinned with an explicit time zone.
  - `[medium]` `patch` V9 order not observed - same fix as B6.
  - `[low]` `reject` V10 the "frame hooks" test checks function names the types already fix - harmless; not worth a change.
  - `[low]` `patch` V11 title does not match assertions - same fix as B7.
  - `[low]` `reject` V12 sign-in assertions loosened to "at least one answer, all 200" - polling makes the exact count wrong by design; each answer is asserted 200.
  - `[low]` `reject` V13 the install tier's new gates are not tested hermetically - they run on every full tier run, which is where they are verified.
  - `[low]` `patch` V14 reset.spec unhandled rejection - same fix as B1.
  - `[low]` `patch` V15 reset.spec console-error filter too broad - narrowed to transport errors and 401, 403 and 5xx statuses.
  - `[low]` `reject` V16 `Frame.waiters` are not released at a stop - they are the first-answer waiters of the next sign-in by design; the stale scroll is covered by E6.

## Design Notes

**Governing ADs:** AD-14 (the status call; the reset number in the tab's storage compared after every sign-in and status answer; refetch in place, none while paused, none by an area; features drop routes and slots at run time), AD-15 (catalog strings, the screen's one clock helper, the starts-fresh time alone), AD-16 (401 only in `ShellApi`; a local install shows the sign-in when refused again; the demo signs in again), AD-18 (Angular, hash routes, one layout from 1024, native controls, light and dark), AD-2 (areas and slots by convention), AD-12 (reset), AD-22 (tiers; Chromium; Safari and Firefox by hand), AD-23 (browser tests only on `ci/stack.sh` and install-tier stacks). Conventions: Screen, Screen look, Shared screen components, Sign-in and session, Screen security headers, Envelope and status, Stacks, Catalogs, Public text.

**Intent gap (this spec is `blocked` on it).** The AC "a local install … when `./reset.sh` runs … afterward the tab is still signed in on the same view, reloaded, with banner 2 once" and EXPERIENCE "A reset under an open screen" ("the tab is signed in as before") contradict AD-16's Rule ("Refused again … otherwise it shows the sign-in screen") once the platform refuses the tab's tokens after a restore. Measured in this stage (stack `ocd-epic-1-p18`, started and removed by this stage): sign-in as `sam`, status 200, `ci/stack.sh restore` (11 s), then Basic 200, the old access token 401 (as E-80) and the old refresh token 401. A local tab therefore cannot stay signed in without keeping the password, which would be a security posture change. Recommended amendment (A): the AC and the EXPERIENCE row read "…afterward, on the online demo the tab is still signed in on the same view, reloaded, with banner 2 once; on a local install the sign-in shows with the session-ended notice, and after signing in again the tab opens the same view, reloaded, with banner 2 once (the reset number is kept in the tab's storage when the tokens are cleared)". This spec is written to (A). Rejected alternative (B): keep the password in the tab to sign in again silently (it weakens AD-16's protection of credentials). E-114 records the measurement.

**Decided in-stage (reversible):**
- *The readout splits the Fixed template at `{date}`* (`around()`): the label is the template's own text and the value is `asOfText`, so the screen never parses a server sentence and the Fixed entry stays byte for byte.
- *The header shows at once without the readout,* which appears with the first status answer. The as-of text exists only in the envelope (AD-14).
- *First load = the first status read.* Features are needed before any slot or area route can show. One failure shows the first-load failure notice, and later failures need two in a row.
- *`POLL_MS` = 2000 (an implementation detail; the AC asks for at least every 5 s).* A reset takes about 6 to 11 s, so two failed reads fall inside it, and the reset test is not timing-dependent. Polling only while the page is visible, plus one read when it becomes visible.
- *The reset number is kept when the tokens are cleared,* so a re-sign-in in the same tab after a reset still shows banner 2. This follows (A).
- *Banner 3 clears on Close or the next navigation away from home.* Banner 2 clears at `pressStarted()` and does not come back on a reload (the stored number then equals the current one).
- *The Guide switch's divider shows only when the switch slot is filled.* A lone divider would separate nothing. The guide-strip landmark renders only with content. `FRAME_PARTS` is the seam Epic 4's contract story provides. `guideOn` stays true until Epic 4 drives it.
- *`demo-reset-info` calls `formatInstant(…, 'time')`* rather than composing `ocu-clock-time`, so both readouts share one label-over-value style. `clock-time.ts` stays the one formatter.
- *The skip link targets `<main>`.* The decision list does not exist until Epic 11, and the link keeps its words ("Skip to the decision list").
- *The home view has no title of its own in Epic 1.* Its slots bring their headings. A view has exactly one h1.
- *The test-only view lives in the gallery build* (`?frame`) with a stubbed API. A shipped instance never lists a test area, and Chromium can measure scroll, focus and landmarks there. The stack specs cover the real instance.
- *The Monday stack uses a new `ci/stack.sh up --env`,* as the AC names `ci/stack.sh`. The install tier's custom stack (already `2026-12-14`) also runs the as-of test for regression.
- *Split (product default 4):* not done; the owner decides. Cut line if wanted. A: the frame, header, banners, polling, home slots, DW-41 and the harness. B: views, scroll keeping, keyboard, first view, the reset and Monday stack tests, and `ci/stack.sh --env`.

**Rule 1/2.**
- Integration AC: row "Integration" (the header and banner read `Frame` on a real stack).
- Consumed-by: Epic 4 (`FRAME_PARTS` guide switch and strip, `guideOn`, `HOME_SLOT_ORDER.taskWays` with `guideOnly`); Epic 11 (`decisionCount`/`decisionList` slots, `version`, `pause`, `pressStarted`, `changesStopped`, `notAvailable`, `ocu-view`); Epic 10 (`changesStopped`); Story 1.12 (fills `startsFreshAt`/`changesStopped`, which the header and banner 1 read); Story 1.13 (`demo-reset-info` on the demo); Story 1.15 (the signature test pins `Frame`'s hooks, `HOME_SLOT_ORDER`, `ocu-view`); every later area (refetch keyed on `version()`).
- Consumes: Story 1.7 (`Session`, `ShellApi`, `sign-in.json`), Story 1.6 (banner, failure notice, progress line, back link, in-place, `formatInstant`), Story 1.5 (tokens, type, `ocu-brand`, lint), Story 1.4 (areas generator, gallery build, `serve-dist.mjs`, Playwright, install tier), Story 1.3 (`ci/stack.sh`), Story 1.2 (`Shell`, `ci/catalogs.py`).
- Extend, don't copy: `Session` grows (stored shape, `readStatus` result) rather than a second store. `Frame` has no sibling and polls through `Session.readStatus`. The harness extends the gallery build, `serve-dist.mjs` and the gallery Playwright config. `ci/stack.sh` and the install tier's Playwright calls are extended in place. `frame.spec.ts` follows `look.spec.ts`'s `open()` and token reads.

**Ledger inbox:** DW-41 is addressed by row "Not-found address", the `app.routes.ts` task and the DW-41 acceptance criterion. DW-42 (not ours) is noted under Never.

## Verification

Export `TMPDIR` as the stage's session scratchpad. Make temporary folders with `mktemp -d "$TMPDIR/ocd.XXXXXX"` and never remove them (Rule 22). Restore a mutated file with `cp` or `git checkout --`, then check `git status --short`. A fresh tree: `idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-18-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"`.

**Commands:**
- (loop) `cd web && npm run licences && npm run lint` -- expected: exit 0.
- (loop, timeout 600000) `cd web && npm test` -- expected: all Vitest and node tests pass, the new `frame.spec.ts` included.
- (loop) `python3 ci/catalogs.py check`, then `bash ci/tests/catalogs.test.sh` -- expected: pass.
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`) reports 2026.1 on 1960; `iris_doc_load` + `iris_doc_compile` (`namespace: "SC"`) of `Shell.cls`; one `iris_execute_tests` call for `OcuDocket.Test.Text.CatalogTest` -- expected: pass, total equals its `Test` methods.
- (loop, timeout 600000) `cd web && npm run gallery` -- expected: the shared-component and frame harness specs pass in light and dark.
- (loop, timeout 600000) `bash ci/tests/web.test.sh` -- expected: all PASS.
- (loop) `bash ci/tests/stack-sh.test.sh`, then `bash ci/tests/addendum.test.sh` -- expected: pass.
- (loop, timeout 600000) A fresh tree, then `bash ci/stack.sh up --name sc18 --from "$D"`; then `dir=$(bash ci/stack.sh info --name sc18 | sed -n 's/^dir=//p'); port=$(bash ci/stack.sh info --name sc18 | sed -n 's/^port=//p'); cd web && OCD_SCREEN_URL="http://127.0.0.1:$port/ocudocket/" OCD_SCREEN_USER=sam OCD_SCREEN_PASSWORD=ocudocket OCD_SCREEN_RESET_DIR="$dir" node_modules/.bin/playwright test`; then `bash ci/stack.sh down --name sc18`, one command per call -- expected: every spec in `web/browser/` passes, `reset.spec.ts` included and not skipped, and `ci/stack.sh ls` no longer lists the stack.
- (loop, timeout 600000) `bash ci/stack.sh up --name sc18m --from "$D" --env OCUDOCKET_AS_OF=2026-12-14`; then Playwright `browser/frame.spec.ts --grep as-of` with `OCD_SCREEN_AS_OF_TEXT="Monday, December 14, 2026"`; then `bash ci/stack.sh down --name sc18m` -- expected: pass.
- (loop, timeout 600000) A fresh tree, then `bash ci/install-tier.sh --tree "$D" --down` -- expected: pass, including the reset spec and the custom stack's Monday as-of test.
- (once, timeout 600000) A fresh tree, then `bash ci/install-tier.sh --tree "$D" --screen` -- expected: pass.
- (once) `bash ci/static-checks.sh`, then each other `ci/tests/*.test.sh`, one command per file -- expected: all pass.

Recorded `mutation:` lines (each applied, seen red, reverted with `cp`, the file's checksum equal before and after). "Harness" is `web/components/frame.spec.ts` on the gallery build; "tier 1" is `web/src/app/shell/frame.spec.ts`, `session.spec.ts` or `shell.spec.ts`.
- mutation: `position: sticky` removed from `ocu-app-header` -> harness "the frame holds its order, its landmarks and its look" red.
- mutation: `Frame.asOfText` reads `asOf` instead of `asOfText` -> harness "the header at 1024 is one row ..." red (tier 1 "has the home link, the as-of label ..." and the `as-of` test of `web/browser/frame.spec.ts` read the same text, and the stack run shows the text from the envelope).
- mutation: `ocu-demo-reset-info` drawn whatever `demo` is (`@if (true)`) -> tier 1 "shows the online demo line on the demo, and none on a local install ..." red.
- mutation: banner 2 ranked above banner 1 -> tier 1 "shows the lowest number only, in any combination" red.
- mutation: banner 2 shown with no stored number (`moved` without the null check) -> tier 1 reset-number tests red (six tests, among them "is stored at the first answer after a sign-in with no banner").
- mutation: `pressStarted()` made a no-op -> tier 1 "shows banner 2 once for a different number ..." red.
- mutation: `POLL_MS` 6000 -> tier 1 "reads the status at once, then at most 5 s apart ..." red.
- mutation: `pause()` ignored (the latest version applied at once) -> tier 1 "applies a new state version at once, and holds it while a pause is held ..." red.
- mutation: the no-answer notice after one failed read (`failures() >= 1`) -> tier 1 "shows no notice after one failed read, and the notice after two in a row ..." red.
- mutation: the no-answer notice disabled in `root.component.html` (`@if (false)`), stack rebuilt with `ci/stack.sh reload` -> `web/browser/reset.spec.ts` red (the failure notice never shows, 120 s wait).
- mutation: the `**` route removed from `withHome` -> harness "an address that leads nowhere opens the home view with banner 3 ..." red.
- mutation: the home filter by feature removed -> harness "a slot and a route whose feature the status does not list are absent ..." red (tier 1 "drops a slot whose feature the status does not list" reads the same filter).
- mutation: no focus to the h1 in `ocu-view` -> harness "opening a view starts it at the top ..." red.
- mutation: the home position not restored on a way back (`ScrollKeeper.place` uses 0) -> harness "the back link and the browser's Back return to home at the reader's earlier position ..." red.
- mutation: the narrow media query set to `70rem` -> harness "under 1024 wide one muted body line ..." red at 1024.
- mutation: the skip link moved after `ocu-app-header` -> harness "Tab from the top stops at the skip link, then the header controls ..." red.
- mutation: `ci/stack.sh` writes `.env` without the `--env` lines on the retry path -> `ci/tests/stack-sh.test.sh` "up --env: after a failed install the new .env holds the new port and the same lines" red.
- mutation: `padding-top: 900px` on the header's bar, stack built from the mutated tree, torn down, file restored with `cp` (checksum equal) -> `web/browser/frame.spec.ts` "first view at 1024 by 768" red in both runs (the as-of value's bottom 953 against 768).
- mutation: the newline guard of `ci/stack.sh up --env` removed -> `ci/tests/stack-sh.test.sh` "usage: an --env value with a second line exits 2 ..." red.
- mutation: `Frame.stop()` keeps its pauses (`this.pauses = 0` removed) -> tier 1 "holds no pause over a stop ..." red.
- mutation: the query kept in the address compared as part of the path (`urlAfterRedirects !== '/'`) -> tier 1 "shows banner 3 for an address that leads nowhere and carries a query" red.

QA stage (2026-12-02): gaps found by mutating the shell's source and running the tier 1 suite and the gallery harness. Each mutation was applied, seen red, and reverted with `cp` (`git status --short` showed only the QA files afterward). Tests added or extended (QA):
- `web/src/app/shell/frame.spec.ts` (QA): "takes banner 2 with it at a stop ...", "ignores the answer of sign-in.json that arrives after a stop", "gives a view the first version at the first answer even when a pause was taken before it", "leaves a click with Ctrl, Cmd, Shift or Alt on the skip link and the home link to the browser ...", and a no-answer assertion added to "fails the first load on one failed read ...".
- `web/components/frame.spec.ts` (QA): the reload test also asserts `history.scrollRestoration` is `manual`.
- `web/tools/frame-words.test.mjs` (QA, new; code review removed its word-for-word pin, AD-22): each of the twelve frame entries of `Shell` is a quoted string of EXPERIENCE.md or `epics.md`, the texts read from the catalogs.
- mutation (QA): `Frame.stop()` leaves `fresh` set (the `this.fresh.set(false)` line removed) -> tier 1 "takes banner 2 with it at a stop: the next sign-in on the same reset number shows no banner" red.
- mutation (QA): the modifier-key guard removed from `RootComponent.skip` -> tier 1 "leaves a click with Ctrl, Cmd, Shift or Alt on the skip link and the home link to the browser ..." red.
- mutation (QA): the modifier-key guard removed from `AppHeaderComponent.goHome` -> the same tier 1 test red.
- mutation (QA): `noAnswer` without the `ready` phase (`failures() >= 2` alone) -> tier 1 "fails the first load on one failed read, keeps polling ..." red (two notices would show at a failed first load).
- mutation (QA): the generation check removed from the `sign-in.json` answer in `Frame.start()` -> tier 1 "ignores the answer of sign-in.json that arrives after a stop" red.
- mutation (QA): `Frame.accept` applies the version only when no pause is held (the `phase !== 'ready'` clause removed) -> tier 1 "gives a view the first version at the first answer even when a pause was taken before it" red.
- mutation (QA): `history.scrollRestoration = 'manual'` removed from `ScrollKeeper` -> harness "a reload on a scrolled view or home keeps the address, the sign-in and the position" red (light and dark).
- mutation (QA, applied again in code review): the text of `shell.banner.fresh` changed ("Earlier" to "Older") in `Shell.cls`, restored with `cp` (checksum equal) -> `web/tools/frame-words.test.mjs` "frame words: each of the twelve entries of the frame is a quoted string of EXPERIENCE.md or of the epics file" red.
Code review (2026-12-02): tests added or changed, each mutation applied, seen red and reverted with `cp` (checksum equal before and after).
- mutation (cr): the overdue count removed from the poll tick in `Frame.start()` -> tier 1 "counts a read that stays unanswered as reads with no answer, starts no second read meanwhile, and takes its late answer" red.
- mutation (cr): `untracked(() => this.frame.stop())` removed from `RootComponent`'s effect -> tier 1 "starts over at the next sign-in after a sign-out: no banner of the earlier sign-in, and the first load again" red (and "opens the same address with banner 2 ...").
- mutation (cr): `RootComponent` navigates to `/` at every sign-in after the first -> tier 1 "opens the same address with banner 2 at the sign-in that follows a reset, which ended the session" red.
- mutation (cr): `this.demoState.set(false)` removed from `Frame.stop()` -> tier 1 "keeps no state of a sign-in after stop" red.
- mutation (cr): the no-answer notice disabled in `root.component.html` (`@if (false)`), gallery rebuilt -> harness "two status reads in a row with no answer show the failure notice above the main column ..." red (light and dark).
- mutation (cr): `import ... from '../src/generated/strings'` added back to `web/browser/reset.spec.ts` -> `web/tools/shell-gates.test.mjs` "the install tier's browser specs load in a checkout where the generators have not run ..." red.
- mutation (cr): the retry path of `ci/stack.sh up` writes `.env` with `write_env` again instead of `repin_port` -> `ci/tests/stack-sh.test.sh` "up on a stack that is not healthy: after a failed install in its folder, the new .env holds the new port and the stack's own lines" red.
- Equivalent, not pinned: `asOfLabel` without `trimEnd()` (the readout's label then ends in a space that the inline gap collapses; no reader or accessible-name difference).

Shared surfaces: the `Shell` catalog and `strings.ts` (`CatalogTest`, `catalogs.test.sh`, `sign-in-words.test.mjs`); `ocu-root`'s content (`shell.spec.ts`, `screen.spec.ts`, `sign-in.spec.ts`, `look.spec.ts`); the route list (`shell.spec.ts` route tests, `web.test.sh` area build); the `ocudocket.session` stored shape (`session.spec.ts`); the gallery build's contents and the out-of-dist check (`web.test.sh`); the lint's rules and success line (`checks.test.mjs`, `shell-gates.test.mjs`, `web.test.sh` mutants); `ci/stack.sh`'s options and usage (`stack-sh.test.sh`); the install tier's PASS texts and header; the addendum rows (`addendum.test.sh`).

Every test added or changed passes on a fresh environment, in either order. Each browser test opens its own page and signs in itself. `reset.spec.ts` restores only the stack folder it is given. Destructive and stateful checks run only on `ci/stack.sh` and install-tier stacks that the stage starts and tears down. On slot A, only the catalog compiles and `CatalogTest` runs.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Story 1.8 is in: the shell `Frame` service (status polling, first-load, no-answer, version, pause and press hooks, the one banner), the sticky `ocu-app-header` with the as-of readout and Sign out, `ocu-demo-reset-info`, the banner slot, the skip link and main column, `ocu-view`, the fixed home-slot order with run-time feature dropping, the narrow-window line, the `**` route that opens home with banner 3 (DW-41), scroll keeping, the stored reset number (kept when the tokens are cleared; ruled reading A, U-22), `ci/stack.sh up --env`, the install-tier changes, addendum row E-114, and the `orientation.lock` lint.

**Files changed (one line each).**
- `src/OcuDocket/Text/Shell.cls`: twelve new `Shell` entries.
- `web/src/app/shell/frame.ts`, `scroll-keeper.ts`, `app-header.component.*`, `demo-reset-info.component.*`, `view.component.*`, `readout.css`: the frame's new parts.
- `web/src/app/shell/root.component.*`, `home.component.*`, `app.routes.ts`, `area.ts`, `session.ts`, `text.pipe.ts`: the frame drawn, the slot order and filter, the not-found route, the stored shape, `around()`.
- `web/src/app/shell/gallery/frame/`, `gallery/main.ts`, `web/components/frame.spec.ts`: the test-only harness and its Chromium specs.
- `web/src/app/shell/frame.spec.ts`, `session.spec.ts`, `shell.spec.ts`: tier 1 tests.
- `web/browser/frame.spec.ts`, `reset.spec.ts`, `screen.spec.ts`, `sign-in.spec.ts`: the stack specs.
- `web/tools/lint-screen.mjs`, `checks.test.mjs`: the orientation-lock rule.
- `ci/stack.sh`, `ci/install-tier.sh`, `ci/tests/stack-sh.test.sh`, `ci/tests/web.test.sh`, `ci/tests/addendum.test.sh`, the addendum: `--env`, the install tier, the harness-out check, E-114.

**Review.** Four layers, 42 findings: 0 high, 12 medium, 29 low, 1 false. Patched: 8 medium groups and 12 low (frame generation and pause handling, scroll saving and place ordering, query-string not-found address, modifier-key clicks, the divider, test hardening and the newline guard test); rejected: 1 false and 16 low with reasons in the triage log; deferred: none.

**Follow-up review recommended: true.** Eight medium groups were patched, so the rule asks for it. The unverified risk is the scroll keeper's new timing (saved 200 ms after a scroll, on `pagehide` and `beforeunload`): the reload and way-back specs pass on the gallery build and on the install tier, but Safari and Firefox are by hand (AD-22).

**Deviations from the spec text (recorded, AC holds).** The install tier's default Playwright call excludes `reset.spec.ts` and a later call runs it with `OCD_SCREEN_RESET_DIR` after the first stack's final check, because `./reset.sh` in the middle of the tier broke later restoredAt checks; the tier fails unless the reset spec ran and passed. The harness remembers `?frame` in `sessionStorage` (the router drops the query at its first navigation). The header measures its wrap with a `ResizeObserver` to add `spacing-12` under the last line.

**Verification performed (after the last patch).** `npm run licences`, `npm run lint`, `npm test` (177 Vitest, 200 node): pass. `npm run gallery`: 80 Chromium specs pass, twice. `ci/catalogs.py check`, `catalogs.test.sh`: pass (`Shell.cls` unchanged since the slot A compile and `CatalogTest` 3 of 3 in the implement pass). `web.test.sh` (28 PASS), `stack-sh.test.sh`, `addendum.test.sh`: pass. A `ci/stack.sh` stack: every spec in `web/browser/` passes, `reset.spec.ts` included. A stack with `--env OCUDOCKET_AS_OF=2026-12-14`: the `as-of` specs pass. `install-tier.sh --down` (93 PASS, no FAIL) and `--screen`: pass. `static-checks.sh` and every other `ci/tests/*.test.sh`: pass. All stacks started here are down.

**Residual risks.** The 2 s poll interval is a decision recorded in the Design Notes. Safari and Firefox are checked by hand. DW-42 is not addressed (the owner's).
