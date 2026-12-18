---
title: 'Story 1.7: Sign in with the platform''s tokens, stay signed in for one tab, and sign out'
type: 'feature'
created: '2026-12-01'
status: 'done'
baseline_revision: 'faf9fe34da72bdc1ef79ed4e8052413b3e48a02c'
baseline_commit: 'faf9fe34da72bdc1ef79ed4e8052413b3e48a02c'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-context.md'
  - '{project-root}/_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/EXPERIENCE.md'
  - '{project-root}/_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/DESIGN.md'
warnings: [oversized, multiple-goals]
deferred: []
---

<intent-contract>

## Intent

**Problem:** The served screen opens straight onto the home view and no call carries a token. There is no sign-in, no tab-scoped session, no shared handling of an ended session, and no sign-out. The installer writes no `sign-in.json` to say whether this is the demo. The screen's answers also carry no Content-Security-Policy, framing or referrer headers, and this story is the first to put a token in script memory (DW-32).

**Approach:** The installer writes `/ocudocket/sign-in.json` (`{"demo":false}`) on every run. The shell gets a session that keeps the platform's tokens in the tab's `sessionStorage`. It also gets a subclass of the generated `ApiClient` that is the one place a 401 is handled (one shared refresh, then `sign-in.json`), and an `ocu-sign-in` screen in place of the routed view while the tab holds no token. A "Sign out" control rounds this out. All of it is composed from Story 1.6's components, and every word comes from `Shell`. `OcuDocket.Api.ScreenFiles` adds the three security headers. Tests cover tier 1 (Vitest and the lint), the in-instance ObjectScript tests, the install tier (license units, the configured account) and Chromium specs on `ci/stack.sh` stacks.

## Boundaries & Constraints

**Always:**
- Only the platform's calls are used, through the generated client: `login({user, password})` (JSON POST to `/ocudocket/api/login`), `refresh({grant_type: 'refresh_token', refresh_token})` and `logout()` (Bearer). No class overrides the platform's login. No sign-in code is written on the server. `module.xml`'s applications are unchanged.
- Tokens are kept only in `sessionStorage`, under one key the shell owns, holding the access and refresh tokens. Nothing goes in `localStorage`, a cookie or the URL. Only `src/app/shell/` reads `sessionStorage` or handles a 401, and the lint enforces it.
- Every API call made after sign-in goes through `ShellApi` (it extends the generated `ApiClient` and overrides its `protected send`). `sign-in.json` is read through the same inherited `send` (`GET /ocudocket/sign-in.json`, no token). No `fetch(` is written outside `src/generated/`, and the generators are not edited.
- A tab with no token renders `ocu-sign-in` instead of `<router-outlet>` and never navigates. The hash it was opened on is therefore kept, and after a good sign-in the outlet shows that address (home when it is `#/`). Sign-out and an ended session also keep the address.
- The words come from new `Shell` entries, worded as EXPERIENCE S1/state table L776-786 gives them (see Tasks). The two Fixed strings are the existing `shell.sign-in.enter-demo` and `shell.demo.visitor-name`. The `"shell.demo.visitor-name": "Demo visitor",` line stays byte for byte (`ci/tests/catalogs.test.sh` anchors on it). Non-ASCII is escaped (`…`). Tests name a state, not its sentence, except Fixed wording.
- The sign-in is composed of 1.6 components only: `ocu-button-primary`/`ocu-button-secondary` (`large`, `progress`), `ocu-progress-line` (inside the button), `ocu-result-notice` (warning and success), `ocu-failure-notice`, `ocu-brand`, and the `.link` style. The fields are native `<label>` + `<input>` inside `ocu-sign-in`. No new shared component. Sizes come from DESIGN front matter `sign-in` (L488-501) through the generated tokens, in rem, with `min-height` only.
- In tests, a wrong password for an account is always followed by a good sign-in with that account before any other wrong attempt. The platform locks an account after repeated failures (E-65).
- The secret rule: no password, token or `sign-in.json` content from a stack is printed in test output or logs. The browser specs take the account through environment values.

**Never:**
- No header, banner slot, app frame, status polling, reset-number comparison or feature filtering. Those are Story 1.8's (1.7 reads the status call once after a sign-in, nothing more). No demo-setting work: the shared account and `demo: true` are Story 1.13's.
- No new npm dependency. No edit to the four generators, `release/steps`, the root `README.md`, `logo/`, `irislib/` or `irissys/`. No change to `module.xml`, roles or resources. Nothing is added to `OcuDocket_User` (owner ruling U-9).
- No `autofocus` and no focus moved by the sign-in, a refusal, a good sign-in or sign-out (EXPERIENCE "Where focus goes"). No browser `alert`/`confirm`, and no question before sign-out.
- No browser test on slot A or on port 52773. No installer step, `Test/Product` class or security write on slot A.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| File written | `Installer.Install()` on a local install (and a second run) | `<PackageFolder>web/sign-in.json` holds exactly `{"demo":false}`, written after `RemoveStale` and before `RecordInstallEnded` (still last); `GET /ocudocket/sign-in.json` answers it as `application/json`, `no-cache` | the write fails: `Install` returns the installer's plain `$$$GeneralError` status, as the other steps do |
| No token, any address | a fresh tab opens `/ocudocket/#/` or `/ocudocket/#/anything` | `ocu-sign-in` shows; the hash is unchanged; the network log's fetch/XHR requests are exactly one, to `/ocudocket/sign-in.json`; nothing to `/ocudocket/api/` | file unreadable, not JSON, or `demo` true without string `name` and `password`: lockup, title and `ocu-failure-notice`, whose Try again reads the file again |
| Local layout | `{"demo":false}` | centered column on `canvas`; one panel 27.5rem wide (surface, `line` border, radius lg, padding 24): `ocu-brand`, title `shell.sign-in.title` (display), fields Name and Password (label type in `ink-muted` above a box at least 48 high with a 1.5 `line-strong` border, radius md, padding-x 16, body), "Show" as a `button.link` at the password box's right end and as tall as it, then a large full-width `button-primary` `type=submit` "Sign in", then the muted body line `shell.sign-in.readme`; no guide and no header controls | none |
| Demo variant (tier 1, fixture) | `{"demo":true,"name":"n","password":"p"}` | "Enter the demo" (large full-width `button-primary`, `type=button`) is the first control under the title, with the line `shell.sign-in.demo-line` under it; the fields follow; "Sign in" is a large full-width `button-secondary`; the README line is absent; pressing Enter the demo calls `login({user:'n', password:'p'})` | as in the local rows |
| Fields | Name, Password, Show | `<label for>` names each input; Name `autocomplete="username"`, `autocapitalize="none"`, `spellcheck="false"`; Password `type=password`, `autocomplete="current-password"`; Show toggles the input to `text`, its words become `shell.sign-in.hide`, `aria-controls` names the input; Enter in either field submits | empty fields are sent as they are (no client check); the platform's 401 is a refusal |
| Checking | a press of Sign in (or Enter the demo) | in the same change detection the pressed button's `progress` is `{text: 'shell.sign-in.checking'}` (no `later`); any notice is removed; a second press of either button while checking calls nothing | none |
| Refused | `login` answers 401 | the button returns; directly above it (under the fields; on the demo, under the button pressed) a warning `ocu-result-notice` with `shell.sign-in.refused` (`shell.sign-in.refused-demo` on the demo); the Name value is kept, the Password value is kept; no browser dialog | none |
| No answer | `login` rejects for a network error, or answers non-401 | the button returns; `ocu-failure-notice` above it; its Try again repeats the same sign-in | none |
| Good sign-in | `login` 200 | tokens are stored, the outlet shows the asked address, the shell reads `getStatus()` once through `ShellApi` and keeps the answer in a signal (Story 1.8's polling starts from it); focus is not moved | the status read fails with non-401: kept as no answer, nothing shown (1.8 owns first-load failure) |
| Reload / new tab | signed-in tab reloads; a new tab (new page) opens the same address | the reload shows the same view, no sign-in, no login call; the new tab shows the sign-in and, after one, the address it opened | `sessionStorage` throws or holds a value of the wrong shape: treated as no token |
| One refresh | a call through `ShellApi` answers 401 (not `login`/`refresh`) | `refresh` is called once with the stored refresh token, the new pair is stored, the call is repeated once; three calls refused together cause exactly one `refresh` and three repeats; a call refused while carrying an older access token than the stored one is repeated with the stored one, with no refresh | none |
| Refused again, local | the refresh answers 401, or the repeated call answers 401 | `sign-in.json` is read; tokens are cleared; the sign-in shows with a warning notice above Sign in: `shell.sign-in.ended`, or `shell.sign-in.ended-action` when any call in that refused group was a press (method not GET); the address is kept; the caller's promise rejects with the `ApiError` 401 | the file cannot be read: the sign-in shows the failure notice |
| Refused again, demo (tier 1) | the same, with `demo` true | `login` with the file's `name`/`password`, tokens stored, the refused call repeated once and its answer returned; no sign-in shown | that `login` or the repeat answers 401: tokens cleared and the demo sign-in shown with no notice |
| Sign out | a press of "Sign out" (a `button.link.link-standalone` beside `ocu-brand` above the outlet, `shell.sign-out.link`) | `logout()` is called with the current access token, then the tokens are removed, then the sign-in shows with a success notice `shell.sign-in.signed-out` above Sign in (above Enter the demo on the demo); no question | `logout` fails or answers 401: the tokens are still removed and the notice shown |
| 401 only in the shell (lint) | a `401` literal, `.status ===`/`.status==` against an `ApiError`, or `sessionStorage` in a `.ts` under `src/` outside `src/app/shell/` and `src/generated/` | `npm run lint` exits 1 naming the file and line | none |
| DW-32 headers | every `ScreenFiles` answer: 200 of each type, HEAD, the index fallback, 405, the 503/500 paths | `Content-Security-Policy: default-src 'none'; script-src 'self'; style-src 'self'; img-src 'self'; font-src 'self'; connect-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'`, `X-Frame-Options: DENY`, `Referrer-Policy: no-referrer`; the served screen in Chromium raises no `securitypolicyviolation` and no console error | if Chromium refuses Angular's runtime component styles under `style-src 'self'`, the value becomes `style-src 'self' 'unsafe-inline'` (everything else unchanged), and the measurement is recorded (Design Notes, addendum E-113) |
| License units (install tier, on the instance) | 20 token sign-ins, each followed by a status call with its token, one after another | `$SYSTEM.License.LUConsumed()` after (and at every sample) is not above the value before | none |
| Configured account (install tier, browser) | the custom stack (`OCUDOCKET_USER=pat`, generated password) | `sign-in.spec.ts` signs in as `pat` in Chromium; `sam`/`ocudocket` is refused with the app's notice | none |
| Integration (Rule 1) | the root component, the first consumer of `ShellApi` | after a sign-in on a stack, the root's status read reaches the instance with the token; with the access token replaced by a bad value and the page reloaded, exactly one `/refresh` request is seen, then the status call answers 200 | none |

</intent-contract>

## Code Map

- `web/src/app/shell/root.component.{ts,html}` -- `ocu-root`, today `<ocu-brand />` over `<router-outlet />`. It becomes: signed in → brand, Sign out, outlet; not signed in → `ocu-sign-in`.
- `web/src/app/shell/app.config.ts` -- zoneless, `provideRouter(routes, withHashLocation())`, no HTTP providers. `ShellApi`/`Session` are `providedIn: 'root'`. `app.routes.ts` `withHome(areas)` has only `''` plus area routes (no area exists yet), so a deep address is tested in tier 1 with a test route.
- `web/src/generated/api.ts` (from `web/tools/gen-api.mjs` `CLIENT_BASE` L179-240): `ApiClient extends ApiTransport`, constructor `ApiClientOptions {token?: () => string|null; channel?}`. `protected async send<T>(request: ApiRequest)` adds Bearer only when `request.auth` is set, always adds `X-OcuDocket-Channel`, calls `fetch` at its one site, and throws `ApiError(status, code)` on non-2xx (a 401 has `code` null). `login`, `refresh` and `getStatus` are `auth:false`/`true` as the contract declares. `ApiRequest` is not exported (use `Parameters<ApiClient['send']>[0]` in the override). `TokenPair = {access_token, refresh_token, sub, iat, exp}`.
- `contract/common.json` L22-126 -- `/login`, `/refresh` (`grant_type` enum `refresh_token`), `/logout` with `x-platform`. Unchanged. `sign-in.json` is not in the contract (its path is outside the bundle's `/ocudocket/api` server; `ci/contract.py check_paths` L98 refuses it).
- `web/src/app/shell/button.base.ts` L12-17 -- `type`, `large`, `progress: ProgressWords|null`, `press` output. `button-primary.component.ts` (also has `unavailable`), `button-secondary.component.ts` (`tone`). `progress-line.component.ts` L8-13 `ProgressWords {text, params?, later?, laterParams?}`. `result-notice.component.ts` (`tone`, `[lead]` slot, default slot, `role=status`). `failure-notice.component.ts` (`read` required). `brand.component.ts` (no inputs). `web/src/styles/base.css` L22-49: `a, .link`, `:where(button.link)`, `.link-standalone`. The focus ring is global (`:focus-visible`, L50-53).
- `web/src/app/shell/shell.spec.ts` L26-34 -- "ocu-root renders ocu-home at /". This must now hold a stored session first; add the no-token case. `shared-components.spec.ts` shows the Vitest pattern (TestBed, `componentRef.setInput`, `whenStable`, `vi.useFakeTimers`). Under jsdom no component CSS applies, so rendered sizes go to the browser spec.
- `web/tools/lint-screen.mjs` -- `NETWORK` L30 (`fetch(`, `/ocudocket/api`, … in any `.ts` outside `src/generated/`, spec files included: tier 1 stubs use `vi.stubGlobal('fetch', …)` and match URLs by suffix such as `/login`). `lintScreen` L220-229 (`.ts` block). File-scoped exemption constants L113-115. Success line L247. Cases go in `web/tools/checks.test.mjs` (table L20-38 and look table L59-153). `web/tools/shell-gates.test.mjs` runs the lint as a command.
- `src/OcuDocket/Text/Shell.cls` -- `XData Entries`, 11 keys (`shell.sign-in.enter-demo`, `shell.demo.visitor-name` Fixed). `ci/catalogs.py`: 3 kebab segments, `FIXED` L41-46 unchanged, no `!`, no banned words. `gen-strings.mjs` → `StringKey`.
- `web/browser/screen.spec.ts` L5-26 -- expects `ocu-root ocu-home` and `#/` with no sign-in. It must now sign in first, or assert the sign-in. `web/browser/look.spec.ts` `open()` L24-41 waits for `ocu-brand img` (the sign-in has it), counts console warnings, and at L145-175 tabs to injected probes (the form adds four stops). `web/playwright.config.ts` has `testDir: 'browser'` and is run by the install tier with `OCD_SCREEN_URL`.
- `src/OcuDocket/Api/ScreenFiles.cls` -- `Serve()` L51-76 sets `Cache-Control` and `nosniff` (L65-66). `Answer()` L80-90 deletes `Cache-Control`/`Allow`/`X-Content-Type-Options` (L84), then sets them. `.json` is served as `application/json` (`IsJson` L160). An unhashed name is `no-cache`. `src/OcuDocket/Test/Api/ScreenFilesTest.cls` calls it directly through `Test/Api/Capture.CallWithHeaders` and `ScreenFilesFolder`; header asserts at L84-85, L98-99 and L167-168; the parameter pins at L182-190.
- `src/OcuDocket/Ops/Installer.cls` -- `Install()` L39-61: gate, `Config.Record`, `RemoveStale` L46, `CheckPlugins`, `EnsureUser` L48, `EnableAnalytics`, `RunDeclarations`, `Dataset.Load`, `RecordInstallEnded` L52 (last). A failure with no earlier install runs `ServiceAccount.Remove` and `RemoveCopies` (the latter removes `ocudocket/web/`). There is no file-writing helper (`Config.ReleaseSteps` reads through `%Stream.FileCharacter`). `src/OcuDocket/Test/Ops/InstallerTest.cls` `TestInstallRecordsItsEndLast` L41-73 pins each step's order and text.
- `src/OcuDocket/Core/Config.cls` -- `UserName()` L41 (`OCUDOCKET_USER`, default `sam`), `Password()` L47 (default `ocudocket`), `PackageFolder()` L54-57. Test double `Test/Core/ConfigEnv`.
- `ci/install-tier.sh` -- header L1-75 (default run, the custom stack, `--screen`). Default account `user=sam pw=ocudocket` L1721-1722. Playwright runs at L1759-1768 (`OCD_SCREEN_URL` only, no account). `token()` L252-257. The refresh and logout checks are near L1846-1862. `lu_read` L1347 sits inside the `--screen` branch (move it to a shared helper). The custom stack L2124-2172 (`pat`, `$pw2`, `sam` refused by Basic). The `--screen` header checks use `screen_get`/`screen_header` (L346).
- `ci/tests/web.test.sh` L209-235 -- the test-area build's eight-icon check, and its header comment L12-13 ("the production bundle holds no icon"). After this story the real bundle holds `loader-circle`, `check` and `triangle-alert`.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- section 2 table `| ID | Fact |` (L203 on). The last row is E-111; the next rows are E-112 and on. `ci/tests/addendum.test.sh` pins E-89 to E-111 with phrase checks (`has(n, …)`), plus mutants.
- Read-only references: the platform's token handling is in `irislib/%CSP/REST.cls` (`HandleTokenResponse`, the `Token*Endpoint` parameters). E-61, E-62, E-66 and E-68 are in the addendum, and E-80 says a pre-restore token gets 401.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Text/Shell.cls` -- add `shell.sign-in.title` "Sign in to OcuDocket", `shell.sign-in.name` "Name", `shell.sign-in.password` "Password", `shell.sign-in.show` "Show", `shell.sign-in.hide` "Hide", `shell.sign-in.submit` "Sign in", `shell.sign-in.readme` "Use the account from the README.", `shell.sign-in.demo-line` (EXPERIENCE L786's sentence, quotes as written there), `shell.sign-in.checking` "Signing in…", `shell.sign-in.refused` (L783, both sentences), `shell.sign-in.refused-demo` (its first sentence), `shell.sign-in.ended` "Your session ended. Sign in again. Nothing was changed.", `shell.sign-in.ended-action` "Your session ended. Sign in again.", `shell.sign-in.signed-out` "You signed out.", `shell.sign-out.link` "Sign out".
- `src/OcuDocket/Ops/Installer.cls` -- `WriteSignIn(folder As %String) As %Status`: writes `{"demo":false}` (a `%DynamicObject` `%ToJSON`, UTF-8, LF) to `folder_"sign-in.json"`, replacing any file, and creates the folder if missing. Call it from `Install()` as `WriteSignIn(Config.PackageFolder()_"web/")` after `Dataset.Load` and before `RecordInstallEnded`. Story 1.13 extends it with the demo form. Row "File written".
- `src/OcuDocket/Test/Ops/InstallerTest.cls` -- add the step to `TestInstallRecordsItsEndLast`. Add `TestWriteSignInWritesDemoFalse` (temp folder: exact bytes, a second call replaces it, a missing folder is created).
- `src/OcuDocket/Api/ScreenFiles.cls` -- one `ClassMethod SecurityHeaders()` sets the three headers. `Serve()` and `Answer()` both call it, and `Answer()`'s delete list includes them. Row "DW-32 headers".
- `src/OcuDocket/Test/Api/ScreenFilesTest.cls` -- assert the three exact values wherever `Cache-Control`/`nosniff` are asserted (200 per type, HEAD, the index fallback, 405, 500/503).
- `web/src/app/shell/session.ts` -- `Session` (`providedIn: 'root'`): `signedIn` signal, read once from `sessionStorage` (wrong shape or throw → none), `store(pair)`, `clear()`, `accessToken()`, `signInFile(): Promise<SignInFile>` (validates the shape), `signIn(name, password)`, `signOut()`, `notice` signal (`ended` | `ended-action` | `signed-out` | null) for the sign-in to show, `status` signal (the one status answer). `SignInFile = {demo: false} | {demo: true; name: string; password: string}`, exported for Story 1.13 and 1.15's pin.
- `web/src/app/shell/shell-api.ts` -- `ShellApi extends ApiClient` (`token: () => session.accessToken()`, channel `screen`): overrides `send` for rows "One refresh", "Refused again, local" and "Refused again, demo", with one shared refresh promise and the token-sent check. It exempts the `/login` and `/refresh` paths, and treats a 401 from `/logout` as done. It adds `readSignInFile()` = `this.send({method: 'GET', path: '/ocudocket/sign-in.json', auth: false})`.
- `web/src/app/shell/sign-in.component.{ts,html,css}` -- `ocu-sign-in`: rows "Local layout", "Demo variant", "Fields", "Checking", "Refused", "No answer", plus the file-unreadable case. A `<form novalidate>` whose submit is handled with `preventDefault`. Busy guard. The notice place is directly above the button it belongs to.
- `web/src/app/shell/root.component.{ts,html,css}` -- the signed-in and signed-out branches; the Sign out control (row "Sign out"); the status read after each sign-in and at start with a stored session (row "Good sign-in", "Integration"). Story 1.8 moves brand and Sign out into `app-header`.
- `web/src/app/shell/session.spec.ts` (new) and `shell.spec.ts` -- Vitest, with `vi.stubGlobal('fetch', …)` returning planned answers and `sessionStorage` cleared in `beforeEach`. Every row marked tier 1 or with no Chromium/stack input: the demo fixture; the three-at-once single refresh; the older-token repeat; local and demo refused-again; the press form of the ended notice; the deep address kept (a test route `probe`) and shown after sign-in; reload (a new `Session` reads storage); sign-out order (logout called with the old token before storage is empty); the busy guard; refusal keeps the Name; the field attributes; the words read from `strings[...]`; and a check that each new entry's wording appears quoted in EXPERIENCE.md, except `shell.sign-in.hide`.
- `web/tools/lint-screen.mjs`, `web/tools/checks.test.mjs`, `web/tools/shell-gates.test.mjs` -- the rule of row "401 only in the shell" with one passing case (in `src/app/shell/`) and one failing case per pattern. Update the header comment and the success line.
- `web/browser/sign-in.spec.ts` (new; Chromium; reads `OCD_SCREEN_URL`, `OCD_SCREEN_USER`, `OCD_SCREEN_PASSWORD`, and optional `OCD_SCREEN_REFUSED_USER`/`OCD_SCREEN_REFUSED_PASSWORD`; fails on page errors, console errors and `securitypolicyviolation`, as `look.spec.ts` does): rows "No token, any address" (network log), "Local layout" (computed sizes and colors from `parseFrontMatter`/`modeColors`, both modes), "Refused" with `page.on('dialog')` counting zero and then a good sign-in, "Good sign-in", "Reload / new tab", "Sign out", "Integration", and the configured-account row when the refused variables are set. `web/browser/screen.spec.ts` signs in first (or asserts the sign-in), and `look.spec.ts` is adjusted to the sign-in as the first screen.
- `ci/install-tier.sh` -- default run: pass `OCD_SCREEN_USER=sam OCD_SCREEN_PASSWORD=ocudocket` to Playwright; check `GET /ocudocket/sign-in.json` is `{"demo":false}`, `application/json`, `no-cache`; add the license row (20 sign-ins) using `lu_read`, moved to a shared helper (extend, don't copy), printing `lu_signin_before=`/`lu_signin_peak=`; on the custom stack run `playwright test browser/sign-in.spec.ts` with `pat`/`$pw2` and the refused `sam`/`ocudocket`. `--screen`: assert the three headers on every checked answer, and allow `sign-in.json` beside `web/dist/`'s files wherever the folder is compared. Update the header comment and the PASS texts.
- `ci/tests/web.test.sh` -- correct the header comment and the icon check's wording (the production bundle now renders icons). The test-area check stays.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md`, `ci/tests/addendum.test.sh` -- E-112: "A refused sign-in in Chromium shows the app's own warning and no browser dialog (sign-in.spec.ts); Safari and Firefox are checked by hand at the rehearsal." Add E-113 only if the CSP measurement required `'unsafe-inline'`. Pin each with a `has(...)` check and extend the order check.

**Acceptance Criteria:**
- Given a local install, when the installer runs (and runs again), then `/ocudocket/sign-in.json` answers `{"demo":false}` and the screen reads it before showing the sign-in.
- Given a tab with no token on any address, when it opens, then it shows the sign-in and its only fetch/XHR request is `sign-in.json` (Chromium network log).
- Given the sign-in on a local install and with a demo fixture, when it renders, then it has the layout, controls and words of rows "Local layout", "Demo variant" and "Fields", and pressing Enter the demo signs in with the file's account.
- Given a sign-in that is checking, refused or unanswered, when it settles, then the progress line, the warning notice that keeps the Name, or the failure notice shows in the button's place, and in Chromium a wrong password shows the app's notice with no browser dialog (recorded as E-112).
- Given any sign-in, when it signs in or out, then only the platform's `login`, `refresh` (with `grant_type`) and `logout` are called, and no ObjectScript sign-in code or login override exists.
- Given a good sign-in, a reload and a new tab, when each happens, then the tab opens the asked address (home by default), the reload stays signed in on the same view, and the new tab asks again and then opens its address.
- Given 401s from calls other than the sign-in, when the shell receives them, then three refused together cause one refresh; refused again, the demo signs in from `sign-in.json` and repeats the call once, and a local install shows the session-ended notice (without "Nothing was changed." after a press); and the lint finds 401 handling and `sessionStorage` only in the shell.
- Given a signed-in tab, when "Sign out" is pressed, then `logout` is called, the tokens are cleared, and the sign-in shows "You signed out." with no question.
- Given the custom stack's configured account, when `sign-in.spec.ts` runs, then that account signs in and `sam`/`ocudocket` is refused.
- Given 20 token sign-ins, when the install tier reads `LUConsumed()`, then it never rises above its value before them.
- Given any answer of `ScreenFiles`, when it is served, then it carries the CSP, `X-Frame-Options: DENY` and `Referrer-Policy: no-referrer` (ScreenFilesTest and `--screen`), and the served screen raises no CSP violation in Chromium (DW-32).

### Review Findings

Code review, 2026-12-01 (tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap and acceptance-auditor, plus the reviewer's own checks and the lead's QA note). 58 rows, 27 entries after grouping: 0 high, 8 medium, 19 low. 22 patched, 5 deferred to the ledger, 14 rejected (appendix). Each entry: severity | fix-risk | footprint | spec-status.

- [x] [Review][Patch] A failed re-run of the installer left no `sign-in.json`: `RemoveStale` prunes it on every run, and it was written again only after `Dataset.Load`, so a re-run that stopped in between (an earlier install had ended, so nothing was rolled back) left a screen that shows only the failure notice. The call now stands directly after `RemoveStale`, which the frozen row allows ("after `RemoveStale` and before `RecordInstallEnded`") [src/OcuDocket/Ops/Installer.cls:49] -- med | low (one call moved; InstallerTest pins the order) | in-story | clear (the Tasks line said after `Dataset.Load`; the intent row is kept)
- [x] [Review][Patch] The `.status` lint rule matched every receiver, so a later area comparing a data field with a string (`row.status === 'open'`) would fail the shell's lint; it also missed `!==`/`!=`. It now flags a `.status` compared (`===`, `==`, `!==`, `!=`) with anything but a string literal, as row "401 only in the shell" says ("against an `ApiError`") [web/tools/lint-screen.mjs:184] -- med | low (one pattern, cases in checks.test.mjs) | in-story | clear
- [x] [Review][Patch] Sign-out and an ended session were tested only on the home address, so a sign-out that drops the reader's address would pass; both `shell.spec.ts` tests now start on `#/probe` [web/src/app/shell/shell.spec.ts:140] -- med | low (tests only) | in-story | clear
- [x] [Review][Patch] `isSessionCall` was dead (the generated `login` and `refresh` carry no token, so `!request.auth` returns first) and matched any path ending in `/login` or `/refresh`; the test "never refreshes for the sign-in or the refresh themselves" could not fail (no session held). The suffix check is gone, and the test holds a session first [web/src/app/shell/shell-api.ts:20] -- med | low (dead branch removed; test rewritten) | in-story | clear
- [x] [Review][Patch] `sign-in-words.test.mjs` read the generated `strings.ts`, which it does not make (stale words when run without `npm test`'s generate step); it now reads the catalogs through `ci/catalogs.py dump`, the generator's own source [web/tools/sign-in-words.test.mjs:30] -- med (Rule 19 hermeticity) | low | in-story | clear
- [x] [Review][Patch] Sign out waited for the logout answer before it ended the tab's session (EXPERIENCE L376: "ends at once"); a slow or hung logout kept the tab signed in and a second press sent a second logout. Logout is now sent (it carries the current token from the moment it is called), then the tokens go and the notice shows, then the call is awaited [web/src/app/shell/session.ts:104] -- low | low (order of three statements; the order test is unchanged) | in-story | clear
- [x] [Review][Patch] The configured-account browser test could not tell a refusal from a failure (the failure notice is also a warning `ocu-result-notice`) and checked no page problems; it now waits for the refused `/login` answer, asserts 401 and no failure notice, and asserts the page problems [web/browser/sign-in.spec.ts:364] -- low | low | in-story | clear
- [x] [Review][Patch] The 401 console filter dropped any problem naming 401 (page errors too), and E-112 said one test used it where three do; the filter now passes over Chromium's "Failed to load resource ... 401" line alone, and E-112 says the tests that expect a refused call ignore it [web/browser/sign-in.spec.ts:266] -- low | low | in-story | clear
- [x] [Review][Patch] Failure output could print secrets: four `expect(await tokens(...)).toBeNull()` print the stored pair on failure, and two install-tier FAIL lines printed the body of `sign-in.json` (the spec's secret rule); the asserts compare a flag and the FAIL lines print only the size [web/browser/sign-in.spec.ts:263] -- low | low | in-story | clear
- [x] [Review][Patch] The lockup stood 16 above the title where DESIGN `sign-in.lockupGap` is `spacing.24`; the brand now carries the difference, and the layout test measures 24 [web/src/app/shell/sign-in.component.css:12] -- low | low | in-story | clear
- [x] [Review][Patch] "Show" passed the wording check by matching an unrelated "Show the full response"; it is listed with "Hide" as the two entries with no EXPERIENCE source (Show from the mockup) [web/tools/sign-in-words.test.mjs:28] -- low | low | in-story | clear
- [x] [Review][Patch] The words test pinned the non-Fixed "Hide" word for word and asserted EXPERIENCE lacks it (AD-22, Catalogs convention); it now checks only that the entry exists [web/tools/sign-in-words.test.mjs:46] -- low | low | in-story | clear
- [x] [Review][Patch] Not every checked `ScreenFiles` answer asserted the three headers: `--screen`'s outside-the-folder answers of `index.html`, and the reported-status (404) path in ScreenFilesTest [ci/install-tier.sh:1354] -- low | low | in-story | clear
- [x] [Review][Patch] AC 1's second run was never read over HTTP; `--screen` now reads `/ocudocket/sign-in.json` after its reload [ci/install-tier.sh:1434] -- low | low | in-story | clear
- [x] [Review][Patch] Four `--screen` FAIL lines did not say that a security header (or the cache header) was what failed [ci/install-tier.sh:1344] -- low | low | in-story | clear
- [x] [Review][Patch] Three comments did not match the code: `ScreenFiles` said the tokens are in script memory (they are in the tab's `sessionStorage`), `addendum.test.sh`'s header did not name Story 1.7, and the install tier's header left out three `sign-in.spec.ts` cases [src/OcuDocket/Api/ScreenFiles.cls:96] -- low | low | in-story | clear
- [x] [Review][Patch] `ShellApi`'s doc said it is the one place a 401 is handled; the sign-in also tells a refused login from no answer. It now says a 401 from a call after sign-in [web/src/app/shell/shell-api.ts:31] -- low | low | in-story | clear
- [x] [Review][Patch] InstallerTest's header said it runs no installer step, while two tests call `WriteSignIn` (on temporary folders only) [src/OcuDocket/Test/Ops/InstallerTest.cls:4] -- low | low | in-story | clear
- [x] [Review][Patch] "Any notice is removed" at a press was tested only for the press's own notice; a case now holds the signed-out notice and presses [web/src/app/shell/session.spec.ts:618] -- low | low | in-story | clear
- [x] [Review][Patch] The Chromium sign-out test clicked before the status read had answered, so a slow stack could log a refused status call and go red; it now waits for that answer [web/browser/sign-in.spec.ts:326] -- low | low | in-story | clear
- [x] [Review][Patch] `look.spec.ts` waited only for the brand image, so its checks could run before the sign-in's form existed; it now waits for the form [web/browser/look.spec.ts:35] -- low | low | in-story | clear
- [x] [Review][Patch] Rule 2: `ShellRequest` copied the generated `ApiRequest` with the reason "not exported", while `Parameters<ApiClient['send']>[0]` compiles in the subclass (probed with tsc); it is now that alias [web/src/app/shell/shell-api.ts:7] -- low | low | in-story | clear
- [x] [Review][Defer] After a sign-in, an address no route matches throws NG04002 (no wildcard route) and the hash resets to `#/` [web/src/app/shell/root.component.ts:31] -- deferred: med | low | in-epic -- DW-41 routed to 1-8 (its AC: an address that leads nowhere opens home with banner 3)
- [x] [Review][Defer] Duplicate Tab copies `sessionStorage`; the second refresh with the shared refresh token ends the sign-in in both tabs (E-68) [web/src/app/shell/session.ts:60] -- deferred: med | high | in-story -- DW-42 escalated (telling a duplicate from a reload is a design question; credential handling is a veto-window category)
- [x] [Review][Defer] The 20-sign-in license row has no positive control for its sampler [ci/install-tier.sh:1902] -- deferred: med -- DW-25 occurrence (owner 1-13)
- [x] [Review][Defer] A refused logout is treated as done with no refresh, so the platform keeps that refresh token until its 900 s timeout; AD-16's "any call but the sign-in" read literally includes logout [web/src/app/shell/shell-api.ts:53] -- deferred: low | med | in-story | spec-bound -- DW-43 by-design (the task says a 401 from `/logout` is done; for the lead's Rule 20 session row)
- [x] [Review][Defer] No automated check that no OcuDocket class overrides the platform's login or token handling (AC 5, second clause) -- deferred: low | low | in-epic -- DW-44 wontfix-accepted (reopen_if in the ledger)

**Rejected:**
- `low` A refresh or repeat that answers after Sign out can replace "You signed out." -- needs a refresh in flight during the press (a window of milliseconds), and the fix adds guards.
- `low` `sign-in.json` is not checked after a reset, a re-create or `--ipm clean` -- the folder is restored and kept whole (E-109 compares `index.html` in it after each), and the IPM path writes and serves the same `PackageFolder()`; `--ipm clean` itself was run and passes with the headers.
- `low` The CSP weighs a nonce against `'unsafe-inline'` but not build-time hashes -- the lead's veto-window ruling; not re-litigated.
- `low` `WriteSignIn` drops the cause of a failure -- the installer's stop messages are plain by convention, and this one names the file.
- `low` A login that never answers keeps "Signing in..." -- needs a hung platform; a timeout needs an abort in front of the generated client, which every call shares (1.8 owns first-load failure).
- `low` "Nothing was changed" with a press still running -- wontfix-theoretical: real only if a press the server accepted is still running when a refresh is refused, which needs a revoked or expired refresh token (a restore or 15 idle minutes).
- `low` On the demo, an unreadable `sign-in.json` during a renewal shows the local notice -- the file is missing only between `RemoveStale` and `WriteSignIn` (now adjacent), and the demo's daily install runs behind the proxy's page (AD-24).
- `false` A login answer with no tokens signs in with nothing -- the platform's login answers with both tokens (E-61), and the generated type requires them.
- `low` The license loop passes when no sample is read -- the same `lu_read` reads the value before; a guard for it alone is not worth it.
- `false` A `sign-in.json` in `web/dist/` would be listed twice -- the build never writes one; `brand.test.mjs` lists `web/public/` exactly.
- `low` A 401 in an `.html` template passes the lint -- row "401 only in the shell" names `.ts` files.
- `low` The demo's refusal notice stands above Enter the demo, where the row's parenthetical says "under the button pressed" -- the row's main clause says "directly above it", DESIGN L978 gives the place of the pressed button, and the Design Notes chose "directly above the button that was pressed"; changing it means editing the spec.
- `false` `sign-in.json` has no LF although the task says "UTF-8, LF" -- the frozen row requires exactly `{"demo":false}`; the file has one line and no CR.
- `low` The layout test's sizes are literals, not read from the front matter -- they equal today's values, and a design change turns the test red, not green.

## Spec Change Log

## Review Triage Log

### 2026-12-01 -- Review pass
- verdicts: 39 findings -- high 0, medium 6, low 31, false 2, maybe-false 0
- findings:
  - `low` `patch` Blind: the "no dialog" count cannot see a browser sign-in box from a Basic challenge -- a refused `/login` response is now asserted to be 401 with no `www-authenticate` header (`sign-in.spec.ts`); green on a stack.
  - `low` `reject` Blind: section 3 loses its refused-sign-in line -- E-112 records the Chromium result and that Safari and Firefox are checked by hand at the rehearsal, as the spec task words it; the open item lives in E-112.
  - `low` `reject` Blind: `WriteSignIn` runs after the dataset load -- the spec task fixes that position (after `Dataset.Load`, before `RecordInstallEnded`); a failed write rolls back as the other steps do.
  - `low` `reject` Blind: `WriteSignIn` drops the cause of a failure -- the stop message names the file; a diagnostic detail only, and the fix adds parameters.
  - `medium` `patch` Blind: no test for the failure path of `WriteSignIn` -- added `TestWriteSignInFailsWhenTheFolderCannotBeMade` (slot A: 8 of 8 pass); mutation recorded.
  - `low` `reject` Blind: the status-comparison lint is narrow and also flags unrelated `.status ===` -- the spec row names exactly `.status ===` and `.status ==`; a later story widens or narrows it with its own case.
  - `low` `patch` Blind: the wording check matches a prefix -- `sign-in-words.test.mjs` now requires the whole quoted string, with the three entries that EXPERIENCE.md words as a first part listed by name; mutation recorded.
  - `low` `reject` Blind: Show/Hide has no longer accessible name or `aria-pressed` -- EXPERIENCE (L837) names the control by its visible words and the spec fixes `aria-controls` without `aria-pressed`.
  - `medium` `patch` Blind: the demo layout is measured only under jsdom -- added a Chromium test that serves a demo `sign-in.json` through `page.route` (widths, order, filled and outlined buttons, one line); mutation recorded.
  - `low` `patch` Blind: a hash leaks between tests in `shell.spec.ts` -- `afterEach` now resets the address and restores the spies.
  - `low` `patch` Blind: a late status answer lands after sign-out -- `Session.readStatus` drops an answer when no token is held; test and mutation recorded.
  - `low` `reject` Blind: password scrubbing in `ci/install-tier.sh` -- the password is generated from letters, digits and hyphens, and the raw output stays in the install tier's own scratch folder.
  - `low` `patch` Edge: a refresh or demo login that answers after sign-out stores tokens again -- `ShellApi.renew` stores nothing when no token is held; test and mutation recorded.
  - `low` `patch` Edge: the same late status answer as the Blind finding -- same patch.
  - `low` `reject` Edge: an unreadable `sign-in.json` after a refused refresh is taken as a local install -- the sign-in then reads the file itself and shows the failure notice; the wording is only the notice.
  - `low` `reject` Edge: a refresh refused with a non-401 leaves the session in place -- the platform answers 401 for a dead refresh token (E-62, E-66); no other reachable case.
  - `low` `reject` Edge: a login answer without tokens signs in with nothing -- the generated client types the answer; the platform always sends both tokens (E-61).
  - `low` `reject` Edge: a refused repeat ends a newer session -- needs a sign-in to finish inside one `sign-in.json` read; theoretical.
  - `low` `reject` Edge: `WriteSignIn` is not atomic -- the install is running (the window is the reload E-110 describes), and the screen's own failure notice covers it.
  - `false` `reject` Edge: the `sed` scrub breaks on a metacharacter in the password -- the generated password holds only letters, digits and hyphens.
  - `low` `patch` Edge: the stale-file answers of `--screen` are not asserted to carry the three headers -- `screen_security_ok` added to that check; `--screen` passes.
  - `low` `reject` Edge: the lint matches a few status comparisons only -- same as the Blind lint finding.
  - `low` `reject` Edge: `localStorage` reached through a bracket or `globalThis` passes the lint -- no such code exists; a reviewer sees it.
  - `low` `reject` Edge: a 403, 423 or 429 from login shows the failure notice -- the spec makes a non-401 "no answer".
  - `low` `reject` Edge (claim): the lint claim is broader than its patterns -- the spec states the patterns.
  - `low` `patch` Edge (claim): the stale-path answers of `--screen` lack the header check -- same patch.
  - `medium` `patch` Gap: no test for a failed sign-in-file write -- same as the Blind finding; patched.
  - `medium` `patch` Gap: an ended session is never tested through the root -- added a `shell.spec.ts` test (refused status, refused refresh, the notice, the address kept); mutation recorded.
  - `medium` `patch` Gap: the `ended-action` form is tested for one input -- added a mixed-group test and a refreshed-then-refused POST test; mutations recorded.
  - `medium` `patch` Gap: the demo layout is not measured in a browser -- same as the Blind finding; patched.
  - `false` `reject` Gap: `withDisabledInitialNavigation()` is not pinned in tier 1 -- the Chromium no-token test (`#/anything` kept) fails when the router starts at bootstrap.
  - `low` `reject` Gap: two `shell.spec.ts` assertions cannot see a later extra call -- they pin the first read; the Chromium network log pins the whole tab.
  - `low` `reject` Gap: acceptance criteria have sub-behaviours with no `mutation:` line -- every criterion has a pinning line, which is the Rule 19 bar.
  - `low` `reject` Gap: the words test reads the generated strings -- `npm test` generates them first; the prefix part is patched with the Blind finding.
  - `low` `patch` Gap: three Chromium tests do not assert the page problems -- the reload, new-tab, sign-out and refresh tests now do (a 401 console line is ignored in the refresh test).
  - `low` `patch` Gap: the `alert` and `confirm` spies stay in place -- restored in `afterEach`.
  - `low` `reject` Gap: the license sampler samples after each sign-in and has no positive control -- the spec records this and gives the control to Story 1.13 (DW-25).
  - `low` `reject` Gap: the default install-tier run skips the configured-account test -- by design: the custom stack runs it and checks that nothing was skipped.
  - `low` `reject` Intent: the CSP value differs from the contract in `base-uri` (`'self'` for `'none'`) besides the `style-src` fallback -- measured on Chromium 159 (E-113): `base-uri 'none'` refuses the `base` element the build writes. Decided in-stage and listed as a veto-window item for the lead (security posture); the exposure of a same-origin `base-uri` is negligible.

## Design Notes

**Governing ADs:**
- AD-16: the platform's three calls; the bare 401; one refresh shared by calls refused together; `sign-in.json` read after a refused refresh; tokens in the tab's storage; a tab with no token calls only `sign-in.json`; no license unit.
- AD-14: the sign-in calls as the contract declares; `sign-in.json` read before sign-in; no API call outside the generated client.
- AD-15: no string outside the catalog.
- AD-18: native controls, hand-built components, hash routes, light and dark.
- AD-17: the installer writes the file on every run and stays safe to repeat; `RemoveStale` runs first; `installEnded` is last.
- AD-22: tier 1 component tests and the lint; install tier; Chromium; Safari and Firefox by hand.
- AD-23: browser and install tests only on `ci/stack.sh` and install-tier stacks; never slot A.
- AD-24: a 401 always comes from the platform; the proxy passes `Authorization` untouched.

Conventions: Screen; Screen look (strict CSP); Shared screen components; Catalogs; Errors; Contract files; Stale copies; Ready; Stacks; Public text.

**Decided in-stage (reversible):**
- *`sign-in.json` is read through the generated transport, with no generator edit.* The epic context says both "never edit the generators" and "reads `sign-in.json` through a generator (never a bare `fetch`)". `ApiTransport.send` is `protected` and takes any path, so `ShellApi.readSignInFile()` uses it. The one `fetch` site stays in `src/generated/`, and no generator changes. The shape (`SignInFile`) lives in `session.ts` and in `Installer.WriteSignIn`. Story 1.15's signature test pins it. The contract cannot hold it (its server is `/ocudocket/api`).
- *1.7 reads the status call once after each sign-in* (and at start with a stored session) and keeps the answer. This gives the 401 path a real call on a stack (row "Integration") and is the call 1.8 turns into polling. Nothing is shown from it in 1.7.
- *Sign out in 1.7:* a `button.link.link-standalone` beside `ocu-brand` above the outlet (it acts, it does not navigate). 1.7 owns UX-DR45's behavior; 1.8 draws the header and moves it there, as it moves `ocu-brand`.
- *Notice place:* DESIGN L960-978 puts a sign-in notice in "the place of the button that was pressed". The button must stay pressable, so the notice stands directly above that button. The session-ended and signed-out notices take the same place above Sign in (above Enter the demo for the demo's signed-out notice). A notice stays until the next press (1.6's result-notice rule).
- *Show-password words:* "Show" (the mockup, key-home L782-802) and "Hide" (new). It is named by its visible words (EXPERIENCE L837), with `aria-controls` and no `aria-pressed`.
- *No progress `later` words:* no source gives a ten-second sign-in line, and 1.6 made `later` optional.
- *No client-side check of empty fields:* the platform refuses them, and a check would add new text.
- *"An action was running"* = a call with a method other than GET in the refused group. There are no presses before Story 1.12, so tier 1 proves it with a stubbed POST.
- *The demo when the shared sign-in is also refused:* the demo sign-in with no notice. The AC is silent, and no wording exists for it.
- *An unreadable or malformed `sign-in.json`* shows the failure notice with Try again (NFR-7) and never a form whose variant is a guess. During a reload's installer run the file is briefly missing, and `ScreenFiles` then answers `index.html`, which fails the JSON parse; no ready marker is written in that window.
- *License units:* the 20-sign-in check lives in the install tier's default run (an instance with no issue flow, so tier 2 by AD-22's table), reusing `lu_read` and `token()`. An in-instance ObjectScript test would need a second HTTP client outside `OcuDocket.Product` (`ci/layers.py`). The positive control for the sampler is Story 1.13's (DW-25).
- *Configured account:* reuses the install tier's custom stack (`pat`, a generated password, `sam` absent) rather than a new stack.
- *No addendum row for tokens:* E-61, E-62, E-63, E-66, E-68 and E-80 already hold them. E-112 records the browser refusal (AR-102: addendum, never the spine).
- *Measured in Chromium 159 (implement stage; E-112 and E-113):* with `style-src 'self'` the framework's runtime style elements are refused (5 `style-src-elem` violations on the sign-in, no component style applied), so the header carries `style-src 'self' 'unsafe-inline'` as the lead ruled, with `script-src 'self'` and no nonce. With `base-uri 'none'` the `base` element that the build writes into `index.html` is refused (1 violation and a console error), so the header carries `base-uri 'self'`, the one other change to the planned value; every other directive is as planned. Both are veto-window items (security posture) for the lead.
- *The router starts at the first sign-in:* `provideRouter(..., withDisabledInitialNavigation())`, and `ocu-root` calls `Router.initialNavigation()` once, when a token is first held (at once for a stored session). A tab with no token therefore never navigates: with the router started at bootstrap an address that no route matches (`#/anything`) is reset to `#/`, which broke "the hash it was opened on is kept". Story 1.8 owns the page-not-available banner for such an address after sign-in.
- *Chromium reports a border of 1.5 px as 1 px,* at any device scale, so `sign-in.spec.ts` reads the field border's width from the token and the rule (`--spacing-control-border`, 1.5 px) and the color and radius from the computed style.
- *Chromium logs a console error for the refused call itself* (`Failed to load resource ... 401`), so the refusal test alone ignores a console line that names a 401 (E-112).
- *The wording check lives in `web/tools/sign-in-words.test.mjs`,* not in `session.spec.ts`: the Vitest tsconfig has no Node types, so the component tests cannot read EXPERIENCE.md. It runs under `npm test`'s `node --test tools/`.
- *`ApiRequest` is not exported by the generated client,* so `ShellApi` declares the same shape locally (`ShellRequest`) for its `send` override; no generator changed.
- *The lint also refuses `localStorage` in any non-spec `.ts`,* so that tokens kept in `localStorage` fail it (the planned mutation line says so).
- *The two large buttons fill the panel through `::ng-deep` on `.wide .button` in `sign-in.component.css`,* so no shared component changed.
- *On a local install a refused refresh reads `sign-in.json` once in `ShellApi`, and the sign-in then reads it again* when it shows; a second read costs nothing and keeps the sign-in's own read as its only source.
- *The notice stands directly above the button that was pressed* in every case, including a refusal after "Enter the demo".
- *Review pass additions (decided in-stage):* `Session.readStatus` and `ShellApi.renew` store nothing when no token is held any more, so an answer that arrives after sign-out cannot sign the tab in again; the browser specs also assert that a refused `/login` carries no `www-authenticate` header, and measure the demo layout with a demo `sign-in.json` served through `page.route`.
- *Split (product default 4):* not recommended. If the lead wants one, the cut line is A: the screen side (session, `ShellApi`, sign-in, sign-out, lint, catalogs, browser specs); B: the server side (`WriteSignIn`, DW-32 headers, the install-tier checks, the addendum). A's stack tests need B's file, so B would land first.

**For the lead: veto-window items.**
1. *Security posture (DW-32):* the CSP value in row "DW-32 headers", `X-Frame-Options: DENY` and `Referrer-Policy: no-referrer`. The one open choice is `style-src`. If Angular's runtime component `<style>` elements are refused, the plan falls back to `'unsafe-inline'` for styles only; `script-src` stays `'self'`, which is what protects the token. The safer alternative is a per-response nonce written into `index.html` by `ScreenFiles`. It breaks the install tier's byte-for-byte `index.html` checks and adds per-request rewriting, so it is not planned (inference until measured).
2. *Credential handling:* the tokens sit in `sessionStorage` (AD-16's "tab's storage"). The browser specs receive the configured password through environment values (the install tier's existing `$pw2`), and it is never printed.
3. *Public text not in the UX:* "Hide". All other new entries quote EXPERIENCE (S1, L363-386, L776-786).
4. *Rule 20 (architectural weight, for the lead's spine commit):* candidate Conventions rows. (a) `sign-in.json` is `<manager directory>ocudocket/web/sign-in.json`, written by `Installer.WriteSignIn` on every run after `RemoveStale` and before `installEnded`, with the shape `{demo:false} | {demo:true, name, password}`. (b) The shell session: one `sessionStorage` key; `ShellApi` (a subclass of the generated client) is the one 401 handler; the lint keeps 401s and `sessionStorage` in `src/app/shell/`. (c) The screen's security headers.

**Rule 1/2.**
- Integration AC: the root component reads the status call through `ShellApi`, and a 401 from it produces one refresh (row "Integration", browser test on a stack). `ocu-sign-in` is also the first served consumer of the 1.6 buttons, progress line and notices.
- Consumed-by:
  - Story 1.8: status polling and the refetch through `ShellApi` and `Session.status`; the reset number beside the tokens in `sessionStorage`; Sign out and brand moved into `app-header`; the shell's "next press" hook.
  - Story 1.13: `WriteSignIn` extended to the demo form; the demo sign-in and silent re-sign-in already built here.
  - Story 1.15: the signature test pins `SignInFile` and the shell hooks.
  - Epic 18: the host check and the scheduled job read `sign-in.json`.
  - Every later area calls through `ShellApi` and handles no 401.
- Consumes:
  - Story 1.6: the buttons, the progress line, the result and failure notices, `.link`.
  - Story 1.5: tokens, type classes, `ocu-brand`, the look lint.
  - Story 1.4: the generated client, `ScreenFiles`, `web.test.sh`, Playwright, the install tier.
  - Story 1.2: `Shell`, `ci/catalogs.py`.
  - Story 1.11: `Installer.Install`, `Config.PackageFolder`.
- Extend, don't copy:
  - `ShellApi` extends the generated `ApiClient` (no second transport).
  - `ScreenFiles.SecurityHeaders()` is one helper used by `Serve` and `Answer`.
  - `lu_read` moves to a shared install-tier helper.
  - The 401 lint rule extends `lintScreen`'s `.ts` block.
  - `sign-in.spec.ts` follows `look.spec.ts`'s `open()` and color table.
  - `WriteSignIn` has no sibling writer; `ScreenFilesTest.Put` is test-only.

**Ledger inbox:** DW-32 is addressed by row "DW-32 headers", the ScreenFiles and `--screen` tasks, and the last acceptance criterion.

## Verification

Export `TMPDIR` as the stage's session scratchpad. Make temporary folders with `mktemp -d "$TMPDIR/ocd.XXXXXX"` and never remove them (Rule 22). Restore a mutated file with `cp` or `git checkout --`, then confirm `git status --short`. Run once per machine: `(cd web && npx playwright install chromium)`. A fresh tree:
`idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-17-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"`

**Commands:**
- (loop) `cd web && npm run licences && npm run lint` -- expected: exit 0.
- (loop, timeout 600000) `cd web && npm test` -- expected: every component test (old and new `session.spec.ts`) and the node tests pass.
- (loop) `python3 ci/catalogs.py check`, then `bash ci/tests/catalogs.test.sh` -- expected: pass.
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`) reports 2026.1 on 1960. `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of `Shell.cls`, `ScreenFiles.cls`, `Installer.cls`, `ScreenFilesTest.cls` and `InstallerTest.cls`. Then one `iris_execute_tests` call each, waiting for each: `OcuDocket.Test.Api.ScreenFilesTest`, `OcuDocket.Test.Ops.InstallerTest`, `OcuDocket.Test.Text.CatalogTest` -- expected: pass, and the totals equal the `Test` methods.
- (loop, timeout 600000) `bash ci/tests/web.test.sh` -- expected: all PASS.
- (loop) `bash ci/tests/addendum.test.sh` -- expected: pass, with E-112 pinned.
- (loop, timeout 600000) A fresh tree, then `bash ci/stack.sh up --name sc17 --from "$D"`; then `port=$(bash ci/stack.sh info --name sc17 | sed -n 's/^port=//p'); cd web && OCD_SCREEN_URL="http://127.0.0.1:$port/ocudocket/" OCD_SCREEN_USER=sam OCD_SCREEN_PASSWORD=ocudocket node_modules/.bin/playwright test`; then `bash ci/stack.sh down --name sc17`. One command per call -- expected: `sign-in.spec.ts`, `screen.spec.ts` and `look.spec.ts` pass in light and dark with no CSP violation, and `ci/stack.sh ls` no longer lists the stack.
- (loop, timeout 600000) A fresh tree, then `bash ci/install-tier.sh --tree "$D" --down` -- expected: pass, including `sign-in.json`, the 20-sign-in license row, the custom-account browser run, and every unit-test class in the instance.
- (once, timeout 600000) A fresh tree, then `bash ci/install-tier.sh --tree "$D" --screen` -- expected: pass, with the three headers on every answer.
- (once, timeout 600000) `cd web && npm run gallery` -- expected: pass (the shared components are unchanged).
- (once) `bash ci/static-checks.sh`, then each `ci/tests/*.test.sh`, one command per file -- expected: all pass.

Planned `mutation:` lines (the implement stage applies each one, sees red, reverts, and records it):
- File: the `WriteSignIn` call removed from `Install()` -> `InstallerTest` "end last" red, and the install tier's sign-in.json check red.
- No token: the root renders the outlet when no token is held -> the `sign-in.spec.ts` network-log test red.
- Layout: the panel width set to 30rem -> the `sign-in.spec.ts` layout test red. The demo `button-primary` swapped for the secondary -> the tier 1 demo test red.
- Refused: the Name cleared on refusal -> the tier 1 refusal test red.
- Calls: `refresh` sent without `grant_type` -> the tier 1 refresh-body test red.
- Tab: the tokens kept in `localStorage` -> the tier 1 reload/new-tab tests and the lint red.
- One refresh: the shared promise removed -> the tier 1 "three refused, one refresh" test red.
- Sign out: `clear()` before `logout()` -> the tier 1 sign-out order test red.
- Lint: a `status === 401` planted in a non-shell `.ts` -> `npm run lint` red, naming the file and line.
- Configured account: the Playwright env on the custom stack set to `sam` -> the install tier red.
- License: the row's bound lowered from `lu_before` to `lu_before - 1` -> its row red. This shows the comparison can fail; the sampler's positive control is Story 1.13's (DW-25).
- DW-32: `SecurityHeaders()` not called from `Answer()` -> `ScreenFilesTest` 405 test red.

Recorded `mutation:` lines (each applied, red observed, reverted, `git status --short` and the diff unchanged; a mutated bundle was put on the stage's own stack with `docker compose cp`, and the stack was removed at the end):
- mutation: the `WriteSignIn` call removed from `Install()` -> `InstallerTest` `TestInstallRecordsItsEndLast` red on slot A, and the install tier red on "sign-in.json", "unit tests" (`InstallerTest`) and the two browser checks.
- mutation: `<router-outlet />` rendered in `ocu-root` beside the sign-in (the outlet shown with no token) -> `sign-in.spec.ts` "a tab with no token" red.
- mutation: the panel width `27.5rem` -> `30rem` -> `sign-in.spec.ts` layout tests red in light and dark (480 against 440).
- mutation: the Enter the demo button swapped to `ocu-button-secondary` -> five tier 1 demo tests red.
- mutation: the Name input cleared in the refusal path -> the tier 1 refusal test ("keeps the name and the password") red. (First tried by rebuilding the form; that was green, because the form never rendered empty between two change detections, so the mutation is the direct clear.)
- mutation: `refresh` sent with no `grant_type` -> the tier 1 refresh-body test red.
- mutation: `sessionStorage` -> `localStorage` in `session.ts` -> six tier 1 tests (the one-key, reload and new-tab tests among them) and `npm run lint` red, naming `session.ts` and the lines.
- mutation: the shared promise removed (`this.startGroup()` for each refused call) -> the tier 1 "three refused together" test red.
- mutation: `clear()` before `logout()` -> the tier 1 sign-out order test red.
- mutation: `error.status === 401` appended to `src/main.ts` -> `npm run lint` exit 1, naming `src/main.ts:10` twice (the 401 literal, the status comparison).
- mutation: the custom stack's Playwright account set to `sam` -> the install tier red on "custom stack: the browser sign-in check failed or skipped a test", and nothing else.
- mutation: the license row's bound `lu_signin_before` -> `lu_signin_before - 1` -> the install tier red on "license units: before 1, peak 1 after 20 token sign-ins", and nothing else.
- mutation: `SecurityHeaders()` not called from `Answer()` -> `ScreenFilesTest` `TestEveryOtherMethodAnswers405WithNoBody` red on slot A.

Recorded `mutation:` lines of the review pass (each applied, red observed, reverted, files byte-identical):
- mutation: `WriteSignIn`'s failed-folder branch returns `$$$OK` -> `InstallerTest` `TestWriteSignInFailsWhenTheFolderCannotBeMade` red on slot A.
- mutation: `end(press)` ignores the press (`'ended'` always) -> the tier 1 "refresh worked and the repeat of a call that is not a read was refused" test red.
- mutation: `group.press = press` for `if (press) group.press = true` -> the tier 1 mixed-group test red.
- mutation: `renew` stores the refresh answer with no check that a token is still held -> the tier 1 "refresh whose answer arrives after the tab signed out" test red.
- mutation: `readStatus` sets the answer with no check that a token is held -> the tier 1 "drops a status answer that arrives after the tokens went" test red.
- mutation: `ocu-sign-in` clears the session notice when it is built -> the `shell.spec.ts` session-ended test red (and the signed-out test).
- mutation: `class="wide"` removed from the demo's Enter the demo button -> `sign-in.spec.ts` demo-layout test red (a mutated bundle put on the stage's `ci/stack.sh` stack with `reload`, then the stack removed).
- mutation: the Password entry shortened to "Pass" in the generated strings -> `sign-in-words.test.mjs` red (the old prefix check stayed green).

QA stage (QA): tests added to existing files `web/src/app/shell/session.spec.ts`, `web/src/app/shell/shell.spec.ts` and `web/browser/sign-in.spec.ts` (no new file). Recorded `mutation:` lines (each applied, red observed, reverted, `git status --short` showing only the three spec files; the Chromium mutation was a mutated bundle copied onto the stage's own `ci/stack.sh` stack `qa17`, then the original bundle copied back and the full Playwright run green, then the stack removed):
- mutation: `isRefused` accepts any `ApiError` (a 500 treated as a refusal) -> the tier 1 "passes an answer that is not a 401 on unchanged" test red (QA).
- mutation: the shared group never reset after its refresh -> the tier 1 "starts a new refresh when a later call is refused with the tokens the first refresh brought" test red (QA).
- mutation: the "no token held" guard of `afterRefusal` removed -> the tier 1 "rejects a call refused after the tab signed out" test red (QA).
- mutation: `readFile` lets an unreadable `sign-in.json` throw instead of answering "none" -> the `shell.spec.ts` "shows the failure notice in place of the form ... sign-in.json cannot be read" test red (QA).
- mutation: the sign-in moves focus to the Name field after each attempt -> the tier 1 "moves no focus on a refusal or on no answer" test red (QA).
- mutation: the Name input detached from the form (`form="detached"`) -> `sign-in.spec.ts` "Enter in the Name field submits the form" red (QA).

Code review (2026-12-01): recorded `mutation:` lines for the tests the review added or changed (each applied, red observed, reverted with `cp` from a scratchpad copy and compared byte for byte; the Chromium mutation was a bundle put on the review's own `ci/stack.sh` stack `cr17` with `reload`, then the real tree reloaded and all 27 Chromium tests green, then the stack removed):
- mutation: the `WriteSignIn` call put back after `Dataset.Load` -> `InstallerTest` `TestInstallRecordsItsEndLast` red on slot A ("scans the plug-ins after the sign-in file") (code review).
- mutation: the `!request.auth` guard of `ShellApi.send` disabled -> the tier 1 "never refreshes for the sign-in or the refresh themselves, while a session is held" test red (the refresh joined its own group and hung), with seven other tier 1 tests (code review).
- mutation: `signOut` awaits the logout answer before it clears the tokens -> the tier 1 "ends the session at once, before the logout answers" test red (code review).
- mutation: `attempt` no longer clears the session notice -> the tier 1 "removes a session notice at a press, while the sign-in is checking" test red (code review).
- mutation: `ocu-root` navigates to `/` when the session ends -> the `shell.spec.ts` session-ended and sign-out tests red, which on the home address had stayed green (code review).
- mutation: the `.status` rule put back to `/\.status\s*===?/` -> the node tests "a status comparison with !==" and "a .status compared with a string literal is no finding" red (code review).
- mutation: the Password entry shortened to "Pass" in `Shell.cls`, with no generate step -> `sign-in-words.test.mjs` red, since it now reads the catalogs (code review).
- mutation: the lockup's margin set to 0 -> the `sign-in.spec.ts` layout tests red in light and dark (16 against 24) (code review).

Verification after the review's patches: `npm run licences` and `npm run lint` exit 0; `npm test` 121 Vitest and 199 node tests pass; slot A (`ocudocket-slot-a`, SC) `InstallerTest` 8 of 8 and `ScreenFilesTest` 10 of 10; stack `cr17` (reloaded twice, so the installer ran again with the moved call; `sign-in.json` answered `{"demo":false}`): Playwright 27 passed, 0 skipped, with the configured-account test run against an account the install does not have; `ci/install-tier.sh --tree <fresh tree> --screen` 66 PASS and `--ipm clean` 23 PASS; `ci/tests/addendum.test.sh`, `ci/tests/web.test.sh` (27 PASS) and `ci/static-checks.sh` pass.

Shared surfaces:
- the `Shell` catalog and `strings.ts` (`CatalogTest`, the `catalogs.test.sh` anchor, `shell.spec.ts`);
- `ocu-root`'s content (`shell.spec.ts` L26-34, `screen.spec.ts`, `look.spec.ts`);
- the lint's rules and success line (`checks.test.mjs`, `shell-gates.test.mjs`, the `web.test.sh` mutants);
- `Installer.Install`'s step list (`InstallerTest`);
- `ScreenFiles`' header set (`ScreenFilesTest`, `--screen`);
- the contents of the `ocudocket/web/` folder (`--screen`'s stale-file and folder checks, `screen_index_check`);
- the install tier's PASS texts and header comment;
- the addendum row list (`addendum.test.sh`).

Every test added or changed passes on a fresh environment, in either order. Each browser test opens its own page, and each sign-in test signs in itself. Destructive and stateful checks run only on `ci/stack.sh` stacks and install-tier stacks that the stage starts and tears down. On slot A only compiles and the three test classes run.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The installer writes `sign-in.json` (`{"demo":false}`) on every run. `ScreenFiles` adds the Content-Security-Policy, `X-Frame-Options: DENY` and `Referrer-Policy: no-referrer` to every answer. The shell has a tab-scoped `Session` (tokens in `sessionStorage` under one key), `ShellApi` (a subclass of the generated client, the one place a 401 is handled, one shared refresh), an `ocu-sign-in` screen in place of the routed view while no token is held, and a "Sign out" control. The lint keeps 401 handling and `sessionStorage` inside `src/app/shell/`. Fifteen `Shell` entries carry the words.

**Files changed.**
- `src/OcuDocket/Text/Shell.cls`: the sign-in, sign-out and session notice entries.
- `src/OcuDocket/Ops/Installer.cls`, `src/OcuDocket/Test/Ops/InstallerTest.cls`: `WriteSignIn`, its call before the end record, and its tests (success, replacement, folder made, failure).
- `src/OcuDocket/Api/ScreenFiles.cls`, `src/OcuDocket/Test/Api/ScreenFilesTest.cls`: `SecurityHeaders()` on every answer, and its assertions.
- `web/src/app/shell/session.ts`, `shell-api.ts`, `sign-in.component.{ts,html,css}`, `root.component.{ts,html,css}`, `app.config.ts`: the screen side.
- `web/src/app/shell/session.spec.ts`, `shell.spec.ts`, `web/tools/sign-in-words.test.mjs`, `checks.test.mjs`, `shell-gates.test.mjs`, `lint-screen.mjs`: tier 1 tests and the lint rule.
- `web/browser/sign-in.spec.ts`, `screen.spec.ts`, `look.spec.ts`: the Chromium specs.
- `ci/install-tier.sh`, `ci/tests/web.test.sh`, `ci/tests/addendum.test.sh`, the addendum (E-112, E-113): the install tier checks, the license row, the configured-account run, the headers on every `--screen` answer.

**Review findings.** 39 findings from four layers (rows in the triage log); 0 high. Patched: 16 rows, which are 4 medium entries (the failed-write test, the demo layout in Chromium, the ended session through the root, the `ended-action` forms) and the low ones (the `www-authenticate` check, the whole-string wording check, the address and spy reset in `shell.spec.ts`, the late status and late refresh guards, the stale-answer header check, the page-problem asserts). Deferred: none. Rejected, each with its reason in the log: 23 rows (spec-bound, theoretical or already recorded).

**Follow-up review recommended:** false. No unverified risk is named: every patch has a test and a recorded mutation, and the full verification ran after the last patch.

**Veto-window items for the lead (security posture).** (1) The CSP carries `style-src 'self' 'unsafe-inline'`, as the lead ruled, after Chromium 159 refused Angular's runtime component styles under `'self'` (5 violations, E-113). (2) The CSP carries `base-uri 'self'` where the contract says `'none'`: Chromium refuses the `base` element the build writes into `index.html` under `'none'` (1 violation, E-113). `script-src 'self'` and `frame-ancestors 'none'` are as planned; no nonce.

**Verification performed (after the last patch).** `npm run licences` and `npm run lint` exit 0. `npm test`: 114 Vitest tests and 197 node tests pass. `npm run gallery`: 42 pass. `python3 ci/catalogs.py check` ok. Slot A (`ocudocket-slot-a`, SC): `ScreenFilesTest` 10 of 10, `InstallerTest` 8 of 8, `CatalogTest` 3 of 3. `ci/tests/web.test.sh` 27 PASS, no FAIL; every other `ci/tests/*.test.sh` and `ci/static-checks.sh` pass. Stack `sc17`: Playwright `look`, `screen` and `sign-in` specs, 25 pass and 1 skipped (the configured account, which the install tier runs); the stack was removed. `ci/install-tier.sh --down` passes (91 PASS, `lu_signin_before=1`, `lu_signin_peak=1`, the custom stack signs in as `pat` and refuses `sam`); `--screen` passes with the three headers on every checked answer.

**Residual risks.** The sampler of the license row has no positive control until Story 1.13 (DW-25). Safari and Firefox are checked by hand at the rehearsal (E-112). The lint's status rule matches `.status ===` and `.status ==` only, on any receiver.
