---
title: 'Story 1.2: Plain words and one error shape: the text catalogs, the contract layout, the router and the envelope'
type: 'feature'
created: '2026-11-30'
status: 'done'
baseline_revision: 'e70a033637a678ac781e5e86e5b7da2c78a76fd9'
baseline_commit: 'e70a033637a678ac781e5e86e5b7da2c78a76fd9'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-context.md'
warnings: [multiple-goals, oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Story 1.1 left one hard-coded route, an envelope with no display text, a status payload whose field names are provisional, a bare 500 on failure, and no contract and no text layer. Every later area needs one contract to write its calls into, one router seam to plug into, one error shape, and one place that writes every sentence and formats every figure.

**Approach:** Write `contract/` (common file, the code list, the status area's file) with a stdlib checker and bundler that CI runs. Replace the fixed route with areas found by subclass query (`OcuDocket.Api.Area`), add one error writer, give the envelope the as-of display text, and complete the status payload with its final fields. Add `OcuDocket.Text` (catalog base with entries readable from source, renderer, formatter), a tier 1 catalog check, and the README's API part.

## Boundaries & Constraints

**Always:**
- Spine ADs govern (Design Notes). Base path `/ocudocket/api/v1`, kebab-case paths, camelCase fields (the platform's three sign-in calls keep their own field names). Dates `YYYY-MM-DD`, instants ISO 8601 UTC with `Z`, money a decimal string, never a float.
- An error body is exactly `{code, message}`: `code` from `contract/codes.json`, `message` rendered from the catalog. No raw error, stack, status text or class name reaches a caller. A refused sign-in or missing token stays the platform's bare 401 (untouched).
- Catalog entries live in the catalog class's source as JSON (XData `Entries`), readable by `ci/catalogs.py` without an instance. Non-ASCII characters are written as escapes (`\u2026` in JSON, `$Char(8594)` in ObjectScript), never literal bytes (Rule 14).
- A sentence never holds a clock time: the renderer refuses a parameter that holds one (screen form). Only the product-record form writes a clock time, in UTC, saying so.
- Tier 1 scripts use the Python standard library and bash only. Tier 2 tests are `OcuDocket.Test.<Layer>.<Name>Test` and are self-contained: a test-only area or catalog is created by the test at run time and deleted after it, never shipped.
- Runtime HTTP checks run only in the throwaway compose project of `ci/install-tier.sh`. Slot A (`server: "ocudocket-slot-a"`, `namespace: "SC"`, identity checked first) is for load, compile and unit tests only.
- Public text: US spelling, plain words, no other entry named, no InterSystems source pasted, no absolute machine path.

**Never:**
- No later story's work: no press record, change item, command base, `OcuDocket.Store` state, change number or real `startsFreshAt` / `changesStopped` values (1.12); no generators, `web/`, or `/ocudocket/` app (1.4); no plug-in scan, kind/job/warning ids or step switch in `features` (1.10); no `ci/stack.sh` (1.3); no shell component strings beyond the four fixed ones (1.6 to 1.8); no product record is written (Story 1.11 and later).
- No new third-party dependency (no Redocly, Spectral or npm package; no pip). No edit to `.github/workflows/ci.yml` (tests are found by the `ci/tests/*.test.sh` glob), `module.xml`, root `README.md`, `.claude/`, `_bmad/`, `CLAUDE.md`, `irislib/`, `irissys/`, `HSCUSTOM`, any `c50-slot-*` container.
- No class overrides the platform's login step. No shared list that a later area or catalog must edit to be found.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Status, envelope | `GET /ocudocket/api/v1/status` (token or Basic) on a fresh install | 200 `{asOf:"2026-12-11", asOfText:"Friday, December 11, 2026", dataset:"supplied", stateVersion, data:{stateVersion, capturedAt, resetNumber, restoredAt:null, startsFreshAt:null, changesStopped:false, serverTime, features:["status"]}}`; the key sets equal `Envelope` and `StatusPayload` in `contract/` | none |
| Custom as-of date | `.env` `OCUDOCKET_AS_OF=2026-12-14` | `asOf` `2026-12-14`, `asOfText` `Monday, December 14, 2026` | none |
| No area serves the path | `GET /v1/no-such-area`, `GET /v1`, `POST /v1/status` | 404 `{code:"not-found", message:"OcuDocket has no such call."}` | error writer |
| Exception inside an area | an area's route throws any exception | 500 `{code:"internal", message:"OcuDocket could not load or do that."}`, no other text | error writer |
| Coded refusal inside an area | an area throws `OcuDocket.Api.CodedError` with `not-open` | 409 `{code:"not-open", message:<catalog>}`; an unknown code answers `internal` | error writer |
| Test-only area (tier 2) | a class extending `OcuDocket.Api.Area` with prefix `test-probe`, created at run time | `GET /v1/test-probe/echo` reaches it with the remainder `/echo`, answers an envelope; `features` lists `test-probe` while it exists and not after it is deleted | none |
| Sign-in calls as declared | `POST /login {user,password}`; `POST /refresh {grant_type:"refresh_token", refresh_token}`; `POST /logout` with Bearer | 200 token pair (`access_token`, `refresh_token`, `sub`, `iat`, `exp`); 200 new pair; 200, then the old access token answers 401 | platform's bare 401 |
| Render, screen form | `common.error.not-open`; `shell.header.as-of` with `{date:"Friday, December 11, 2026"}` | the entry's text; `Data as of Friday, December 11, 2026` | unknown key, missing parameter, or a parameter holding a clock time (`\d{1,2}:\d{2}`): an exception |
| Render, product-record form | key, parameters (an instant `2026-12-11T14:05:00Z` allowed), size 128, 64 or 512 | instant written `Friday, December 11, 2026, 2:05 PM UTC`; result at most `size` characters; when cut, ends in the ellipsis U+2026 at a word boundary when one exists | another size: an exception |
| Formatter | `Money("96134")`, `Money("-1234.5")`, `Money("0.005")`; `Count(1,"lot","lots")`, `Count(1234,"unit","units")`; `Share(186,292)`; `Humidity("86.5")`; `Date("2026-12-11")`; `Deadline("2026-12-11","2026-12-11")`, `Deadline("2026-12-13","2026-12-11")`; `Change("$1.00","$2.00")` | `$96,134.00`, `-$1,234.50`, `$0.01`; `1 lot`, `1,234 units`; `63.7% (186 of 292)`; `87%`; `Friday, December 11, 2026`; `Today, December 11`, `Sunday, December 13`; `$1.00`, a space, the arrow U+2192, a space, `$2.00`; `MoneyFigure("96134")` is `{text:"$96,134.00", value:"96134.00"}` | money not a decimal string (`1e3`, `abc`, a `$Double`), `Share` with whole 0, a non-calendar date: an exception |

</intent-contract>

## Code Map

- `src/OcuDocket/Api/Router.cls` -- Today: `UseSession = 0`, UrlMap with the one route `/v1/status` -> `GetStatus` (writes `Envelope.Wrap(Status.Get())`, empty 500 on failure). Becomes the forwarder; `GetStatus` moves to the status area.
- `src/OcuDocket/Api/Envelope.cls` -- `Wrap(data)` -> `{asOf, dataset, stateVersion, data}`. Extend with `asOfText` after `asOf`.
- `src/OcuDocket/Api/Status.cls` -- `Get()` -> five fields; `SetOrNull`. Extend into the status area.
- `src/OcuDocket/Core/Config.cls` (`AsOf()`, `Dataset()`), `Core/StateVersion.cls`, `Core/SavedCopy.cls`, `Core/Clock.cls` (`Now()`) -- read-only seams from Story 1.1; consume, do not change.
- `src/OcuDocket/Test/Api/{RouterTest,EnvelopeTest,StatusTest}.cls` -- assert the old shapes: `TestTheOnlyRouteIsGetV1Status`, `TestGetStatusAnswers500WithAnEmptyBodyOnFailure`, `TestWrapHasTheFourKeysInOrder`, `TestGetHasTheFiveFieldsInOrder`. `RouterTest.CallGetStatus` shows how to call a route with a `%response` of its own and capture output to a temp file; reuse that pattern. Each restores `^OcuDocket.Config`.
- `irislib/%CSP/REST.cls` (read only; cite names, never paste) -- `DispatchRequest` is Final but callable on another class with the remaining URL; `OnPreDispatch(pUrl, pMethod, .pContinue)` runs first and may answer itself; a route miss calls `ReportHttpStatusCode` (404) or `Http405`, which clears `ContentType`; `Page` turns an error status into `Http500` -> `ReportHttpStatusCode` -> `outputStatus` (the raw error text that must never reach a caller). `HandleTokenResponse` answers `/login` and `/refresh` with `access_token`, `refresh_token`, `sub`, `iat`, `exp`, and `/logout` with an empty 200.
- Subclass query for areas and catalogs: `%Dictionary.ClassDefinitionQuery` `SubclassOf` (or `%Dictionary.CompiledClass` with `PrimarySuper`); read parameters with `$Parameter`. XData of the class itself: `%Dictionary.CompiledXData` / `XDataDefinition` (as `RouterTest` reads `UrlMap`).
- `ci/install-tier.sh` -- `check_envelope` (L215-237), `token()` (L140), `wait_status`, `run_block` (verbatim README block by marker name), the custom stack (as-of `2026-12-14`), the unit-test step (runs every `OcuDocket.Test.*Test` class; counts are computed, so new test classes join by name). Extend; do not fork.
- `ci/release-tree.sh` -- `git archive` + README assembly. `ci/tests/release-tree.test.sh` builds temp repos with only `ci/release-tree.sh` and `docs/readme`, so the new bundle step must skip when the output tree has no `contract/common.json`.
- `ci/static-checks.sh` -- section 3 (ignored generated outputs probe list), section 5 (README content checks); `ci/tests/static-checks.test.sh` adds one mutant per check (`mutant "<label>" "<expected FAIL text>" "<shell edit>"`).
- `docs/readme/10-install.md`, `20-reset.md` -- part style: `## Title`, plain lines, `<!-- ci-run: name -->` then a fenced `sh` block.
- `.gitignore` -- "Generated outputs" block; add the bundle.
- UX source of message text: `_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/EXPERIENCE.md` L479 (failure notice), L478 (refusal message), L642 (changes-stopped banner). Banned words: epics.md UX-DR149 (L684); formats UX-DR151/152 (L688-690).
- Platform sign-in shapes: addendum E-61, E-68; InterSystems docs (JWT authentication for REST): `/refresh` body is `{"refresh_token", "grant_type":"refresh_token"}`, `/logout` takes the access token as Bearer.

## Tasks & Acceptance

**Execution:**
- `contract/common.json` -- OpenAPI `3.1.0`, `info` (title `OcuDocket API`, version `0.1.0`), `servers: [{url: "/ocudocket/api"}]`, security schemes `token` (HTTP bearer, JWT) and `basic`. Paths `/login`, `/refresh`, `/logout`, each `x-platform: true`, as in the matrix's sign-in row; 401 responses have no body. Components: parameter `Channel` (header `X-OcuDocket-Channel`, enum `screen`, `mcp`, optional); schemas `Envelope` (`asOf` date, `asOfText`, `dataset`, `stateVersion`, `data`), `Error` (`code` -> `codes.json`, `message`), `Figure` (`text`, `value`), `Instant` (string, UTC `Z` pattern), `TokenPair` (`x-platform: true`); responses `Unauthorized` (401, bare) and `Error` (JSON `Error`). Remove `contract/.gitkeep`.
- `contract/codes.json` -- JSON Schema 2020-12 `ErrorCode`: `oneOf` of `{const, description, x-http-status}`: `not-found` 404 (no call at that path and method), `not-open` 409 (a press on anything not open; the screen shows the refusal message), `changes-stopped` 409 (a press while changes are stopped; the screen shows the changes-stopped banner), `internal` 500 (anything else; the screen shows the failure notice).
- `contract/status.json` -- `GET /v1/status`, `operationId: getStatus`: 200 = `Envelope` with `data` = `StatusPayload` (`stateVersion`, `capturedAt` Instant|null, `resetNumber` integer, `restoredAt` Instant|null, `startsFreshAt` Instant|null = nothing due, `changesStopped` boolean, `serverTime` Instant, `features` array of strings: area prefixes, kind/job/warning ids, `soft-goods`); all required, `additionalProperties: false`; 401 -> `Unauthorized`; `default` -> `Error`.
- `ci/contract.py` -- stdlib. `check [root]` fails (one line per finding, exit 1) on: a file that does not parse; an area file not `openapi: 3.1.x`; a path outside `/v1/` except the three `x-platform` paths of `common.json`; a path in `<name>.json` not under `/v1/<name>`; a path segment not kebab-case or `{camelCase}`; a schema property not camelCase outside `x-platform`; a `$ref` that does not resolve; an operation without a unique `operationId`, a 2xx using `Envelope`, a `401` and a `default` (`x-platform` exempt); a code not kebab-case, duplicated, or without description and `x-http-status`; `codes.json` differing from the `Codes` XData of `src/OcuDocket/Api/ErrorWriter.cls`. `bundle <out-file> [root]` writes one OpenAPI document with every external `$ref` made internal, paths of all files, keys sorted, and then checks the bundle (no external `$ref`).
- `ci/tests/contract.test.sh` -- tier 1, hermetic (`pass`/`fail` lines like the other tests): `check` passes on the repository; `bundle` writes a file that parses, has no external `$ref`, and holds `/login`, `/refresh`, `/logout`, `/v1/status`; one mutant per check rule on a temp copy of `contract/` (and of `ErrorWriter.cls`) goes red with its own message.
- `src/OcuDocket/Text/Catalog.cls` -- abstract. `Parameter Prefix`; XData `Entries` (JSON object `key -> text`, or `key -> {text, allow:[...]}` where `allow` may only name the conditional words `dashboard`, `issue`, `AI`, `error`); `Entries()` returns the class's own entries as `%DynamicObject`.
- `src/OcuDocket/Text/Common.cls` -- `Prefix = "common"`: `common.error.not-found` "OcuDocket has no such call.", `common.error.not-open` "Not applied. Something changed before your press arrived, so your press changed nothing.", `common.error.changes-stopped` "Changes stopped. An action could not be completed or put back. A reset starts changes again.", `common.error.internal` "OcuDocket could not load or do that."
- `src/OcuDocket/Text/Shell.cls` -- `Prefix = "shell"`: `shell.header.as-of` "Data as of {date}", `shell.failure.try-again` "Try again", `shell.sign-in.enter-demo` "Enter the demo", `shell.demo.visitor-name` "Demo visitor".
- `src/OcuDocket/Text/Renderer.cls` -- `Render(key, params As %DynamicObject = "") As %String` and `RenderForRecord(key, params, size) As %String`, as in the matrix. Finds the catalog whose `Prefix` is the key's first segment by subclass query; `{name}` placeholders take string parameters.
- `src/OcuDocket/Text/Formatter.cls` -- `Money`, `MoneyFigure`, `Number`, `Count`, `Share`, `Humidity`, `Date`, `Deadline(date, asOf)`, `Change(before, after)`, `Figure(text, value)`, as in the matrix. English names and words are the formatter's own constants; nothing depends on the instance's locale or clock. Money uses decimal arithmetic and rounds half away from zero; it never goes through `$Double`.
- `src/OcuDocket/Api/ErrorWriter.cls` -- `Write(code)`: sets the status from its XData `Codes` (`{"not-found":404, ...}`), `ContentType` JSON, writes `{code, message}` with `message` from `Renderer.Render("common.error."_code)`; an unknown code, or a failure while writing, answers the `internal` body, whose fallback text is fixed so the writer itself cannot fail open.
- `src/OcuDocket/Api/CodedError.cls` -- an exception (extends `%Exception.AbstractException`) carrying `Code`; an area throws it to answer a listed code.
- `src/OcuDocket/Api/Area.cls` -- abstract, extends `%CSP.REST` (`UseSession = 0`, JSON, UTF-8, no CORS). `Parameter Prefix`. `Reply(data)` writes `Envelope.Wrap(data)` once, after the payload is complete. `ReportHttpStatusCode` (and `Http405`) overrides answer through `ErrorWriter`: 404 and 405 -> `not-found`, answered as 404; anything else -> `internal`. `Prefixes()` lists the loaded areas' prefixes, sorted; `Resolve(path, .remainder)` returns the area whose prefix is the longest match of the path under `/v1/` (whole segments only).
- `src/OcuDocket/Api/Router.cls` -- no static route. In `OnPreDispatch`, a path under `/v1/` that an area resolves is forwarded to that area's `DispatchRequest` with the remainder (`/` when empty); an error status or exception from it answers `CodedError`'s code or `internal`; anything unresolved answers `not-found`. Its own `ReportHttpStatusCode` answers through `ErrorWriter`. The sign-in calls stay the platform's.
- `src/OcuDocket/Api/Status.cls` -- extends `Area`, `Prefix = "status"`, UrlMap `GET /` -> `Reply(Get())`. `Get()` returns the eight fields in the order of `StatusPayload`: `startsFreshAt` null (no press exists yet), `changesStopped` false, `features` = `Area.Prefixes()`.
- `src/OcuDocket/Api/Envelope.cls` -- add `asOfText` = `Formatter.Date(Config.AsOf())` after `asOf`.
- `src/OcuDocket/Test/Text/{FormatterTest,RendererTest,CatalogTest}.cls` -- every Formatter and Renderer row of the matrix, including each error case; `CatalogTest` creates a test catalog at run time (its prefix, an entry with a placeholder) and deletes it.
- `src/OcuDocket/Test/Api/{AreaTest,ErrorWriterTest}.cls`; update `RouterTest`, `EnvelopeTest`, `StatusTest` -- `AreaTest` creates `OcuDocket.Test.Api.ProbeArea` (prefix `test-probe`, routes `GET /echo` replying `{remainder}`, `GET /boom` throwing, `GET /refuse` throwing `CodedError("not-open")`) at run time, compiles it, calls `Router.DispatchRequest` with a `%request`/`%response` of its own, and deletes the class in `OnAfterAllTests` (and before creating it). It covers the matrix's area rows, `not-found` for `/v1`, `/v1/no-such-area` and `POST /v1/status`, and that no answer body holds `ERROR`, `#`, `<` or a class name. Replace the four old-shape tests with the new key lists and the error shape.
- `ci/catalogs.py` -- stdlib. `dump [root]` prints one JSON object of every entry (`key -> text`) read from the source of every class under `src/` that extends `OcuDocket.Text.Catalog` (no instance). `check [root]` fails on: a key not `<prefix>.<thing>.<part>` (kebab-case segments) or not starting with its class's `Prefix`; a key in two catalogs; a literal non-ASCII byte in a catalog source; an exclamation mark; a clock time (`\d{1,2}:\d{2}`); a banned word of UX-DR149 (`card`, `ticket`, "Are you sure?", `OK` (case-sensitive), `oops`, `successfully`, `please`, `substitute`, `write off`/`write-off`, `pickable`, `in transit`, `store order`, plural and inflected forms included); `alert(s)` outside "humidity alerts"; `dashboard`, `issue`, `AI` (case-sensitive), `error` unless the entry's `allow` names it; a fixed shell string missing or not spelled exactly ("Data as of {date}", "Try again", "Enter the demo", "Demo visitor"); a code in `contract/codes.json` without a `common.error.<code>` entry.
- `ci/tests/catalogs.test.sh` -- tier 1, hermetic: `check` passes on the repository and `dump` lists the eight entries; one mutant per rule (a temp copy of `src/OcuDocket/Text/`) goes red with its own message, and an allowed `dashboard` passes.
- `ci/release-tree.sh` -- when `<out>/contract/common.json` exists, run `python3 <root>/ci/contract.py bundle <out>/contract/ocudocket-api.json <out>`; a failure fails the script. `ci/tests/release-tree.test.sh` -- add a case on the repository's own tree: the bundle exists and parses, and README.md holds the `api-status` block.
- `docs/readme/30-api.md` -- `## API`. Every call needs a sign-in, on every install. The platform's calls `POST /ocudocket/api/login` (name and password), `POST /ocudocket/api/refresh` (with `grant_type` `refresh_token`), `POST /ocudocket/api/logout`; HTTP Basic also works. Then `<!-- ci-run: api-status -->` and a fenced `sh` block with `curl -s -u sam:ocudocket http://localhost:52773/ocudocket/api/v1/status`, a line saying to use the port `./install.sh` printed if it differs, and that the published contract is `contract/ocudocket-api.json` (OpenAPI 3.1) in this folder.
- `ci/install-tier.sh` -- `check_envelope` also checks `asOfText`, `startsFreshAt` null, `changesStopped` false, `features` equal to `["status"]`, and that the envelope's and payload's key sets equal `Envelope` and `StatusPayload` in the tree's `contract/`. New checks: `/v1/no-such-area` and `POST /v1/status` answer 404 with exactly `{code:"not-found", message}`; refresh with `grant_type` gives a new pair; logout with Bearer answers 200 and the old token then 401; the README's `api-status` block runs verbatim when the pinned port is the default, else with the port replaced (printed as substituted), and prints an envelope; the custom stack's `asOfText` is `Monday, December 14, 2026`.
- `ci/static-checks.sh` + `ci/tests/static-checks.test.sh` -- `contract/ocudocket-api.json` is ignored (probe + mutant); `docs/readme/30-api.md` names the three sign-in calls, `grant_type`, `curl -s -u sam:ocudocket`, `/ocudocket/api/v1/status` and `contract/ocudocket-api.json` (check + mutant). `.gitignore` -- add `/contract/ocudocket-api.json`.

**Acceptance Criteria:**
- Given `contract/`, when `ci/contract.py check` reads it, then it holds `common.json` (the three sign-in calls as the platform documents them, `grant_type` included, the `X-OcuDocket-Channel` header with `screen` and `mcp`, the envelope and the error shape), `status.json` (every field of AD-14's status call), and `codes.json` (the list, with `not-open` as the one code for a press on anything not open), and the check passes.
- Given a change to `contract/`, when CI's static job runs every `ci/tests/*.test.sh`, then `contract.test.sh` lints the files, bundles them into one file with no external `$ref`, and fails on a non-kebab-case path or a non-camelCase field; the release tree carries the bundle at `contract/ocudocket-api.json`.
- Given an installed instance, when the install tier calls the status area over HTTP, then the answer's envelope and payload keys equal the contract's `Envelope` and `StatusPayload` (Integration: `ci/install-tier.sh` consumes the status area and the contract and observes the match), `asOfText` is the formatter's date, `startsFreshAt` is null, `changesStopped` false and `features` `["status"]`.
- Given a class extending `OcuDocket.Api.Area` created at run time, when a call arrives under `/ocudocket/api/v1/<its prefix>`, then the router forwards it by prefix with no list edited, and `features` lists it; a path or method no area serves answers 404 `not-found` in the error shape (tier 2, and the install tier over HTTP).
- Given an exception or a `CodedError` inside an area, when the call answers, then the error writer answers the listed status, the code and the catalog message, and nothing else; the sign-in refusal and a missing token stay the bare 401.
- Given the catalogs, when `ci/catalogs.py dump` runs with no instance, then it prints every entry; when `check` runs, then it fails on each banned word (with UX-DR149's exceptions), an exclamation mark, a clock time and a misspelled fixed string, and passes on the repository.
- Given the renderer and formatter, when tier 2 tests run, then every Formatter and Render row of the matrix holds, including the product-record cut to 128, 64 and 512 characters with clock times in UTC saying so.
- Given the release tree's README, when the install tier runs, then the API part's `api-status` command answers an envelope, and the part names the three sign-in calls and `contract/ocudocket-api.json`.

### Review Findings

Code review 2026-11-30 (full, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 48 raw findings (including 4 of the reviewer's own), 18 entries after grouping, 21 rejected).

- [x] [Review][Patch] (high, AD-22 and AD-2) Tests pin the catalogs' exact content: `catalogs.test.sh` `dump` requires exactly the eight entries with every text, `CatalogTest` pins the `not-open` and `changes-stopped` sentences and exactly four `common` entries, and `RendererTest:TestScreenFormRendersTheEntry` pins the `not-open` sentence. AD-22 lets a test name a sentence only when the wording is marked Fixed, and the exact entry set means every later catalog (one per area and kind, AD-2) must edit this story's test [ci/tests/catalogs.test.sh:57, src/OcuDocket/Test/Text/CatalogTest.cls:52, src/OcuDocket/Test/Text/RendererTest.cls:21] (acceptance-auditor + reviewer)
- [x] [Review][Patch] (medium) `Formatter.Scaled` detects a `$Double` by `$ListBuild` type byte 8 only: `$DOUBLE(1.1)`, `$DOUBLE(19.99)` are type 9 and `Money` formats them ($1.10, confirmed on slot A); a valid decimal string of 254 or more characters has a length byte there and is refused [src/OcuDocket/Text/Formatter.cls:89] (blind-hunter + edge-case-hunter)
- [x] [Review][Patch] (medium) `ErrorWriter`'s guarded `StatusOf` (a late medium patch) has no test: moving it back outside the Try leaves every test green, and the writer could then fail open [src/OcuDocket/Api/ErrorWriter.cls:25] (acceptance-auditor + verification-gap)
- [x] [Review][Patch] (medium) The Router's own error branches are untested: its `ReportHttpStatusCode` (the only guard against raw status text when the router itself fails and `Page` calls `Http500`) and the empty-code `CodedError` fallback to `internal` can be deleted with every test green [src/OcuDocket/Api/Router.cls:31,44] (blind-hunter + verification-gap)
- [x] [Review][Patch] (medium) `Area.Reply` builds the whole envelope as one string, so an all-rows answer longer than the longest string (AD-14, no paging) fails with `<MAXSTRING>` and answers `internal` [src/OcuDocket/Api/Area.cls:21] (edge-case-hunter)
- [x] [Review][Patch] (low) `Renderer.Value` accepts JSON numbers although placeholders take strings (spec, its own doc and refusal message), so a raw figure can skip the formatter (AD-15) [src/OcuDocket/Text/Renderer.cls:68] (blind-hunter + acceptance-auditor + reviewer)
- [x] [Review][Patch] (low) The `x-platform` exemption in `check_properties` is pinned nowhere: without `and name == COMMON` an area file can hide snake_case fields and all 25 cases pass (demonstrated on a scratch copy) [ci/contract.py:82, ci/tests/contract.test.sh] (acceptance-auditor + verification-gap + reviewer)
- [x] [Review][Patch] (low) Longest-prefix resolution is unobservable: no two test prefixes nest, so "first match wins" passes every test [src/OcuDocket/Test/Api/AreaTest.cls:86] (verification-gap)
- [x] [Review][Patch] (low) The release tree's skip of the bundle step without `contract/common.json` is unpinned: the r2 run's exit status is discarded and "no bundle" cannot fail [ci/tests/release-tree.test.sh:48,75] (verification-gap)
- [x] [Review][Patch] (low) `ci/catalogs.py` rules with no mutant: no XData Entries, Entries that do not parse, an entry with no text (the earlier crash fix), and `dump` exiting 1 on a finding [ci/tests/catalogs.test.sh] (blind-hunter)
- [x] [Review][Patch] (low) A malformed `allow` (a string or object) is silently replaced by `[]` in `entry_parts`, so the check's non-list branch never fires [ci/catalogs.py:109] (edge-case-hunter)
- [x] [Review][Patch] (low) A catalog Prefix holding a dot passes the check (`key.startswith(prefix + ".")`) but the renderer looks up only the key's first segment, so none of its keys renders [ci/catalogs.py:137, src/OcuDocket/Text/Renderer.cls:57] (acceptance-auditor + edge-case-hunter)
- [x] [Review][Patch] (low) The bundle rewrites every `codes.json` reference to the whole `ErrorCode` schema, dropping its fragment (`codes.json#/oneOf/1` widens to every code) [ci/contract.py:191] (blind-hunter)
- [x] [Review][Patch] (low) The contract carries no example call, while AD-16 and the Design Notes say the contract's examples use HTTP Basic [contract/status.json] (acceptance-auditor)
- [x] [Review][Patch] (low) `contract.test.sh`'s `mutant()` comment says bundle must fail too, but the helper runs only `check` [ci/tests/contract.test.sh:78] (blind-hunter)
- [x] [Review][Patch] (low) The header of `ci/static-checks.sh` lists every check but not the new API part check [ci/static-checks.sh:3] (blind-hunter)
- [x] [Review][Patch] (low) `ci/tests/catalogs.test.sh` and `ci/tests/contract.test.sh` are mode 100644; every other `ci/tests/*.test.sh` is 100755 (blind-hunter)
- [x] [Review][Defer] (low) An `internal` answer records its cause nowhere: the Router and both `ReportHttpStatusCode` overrides drop the status or exception, so a 500 on the demo or in CI cannot be traced [src/OcuDocket/Api/Router.cls:31, src/OcuDocket/Api/Area.cls:57] (blind-hunter + edge-case-hunter) — deferred: not spec-clear (where and what to log); DW-10, wontfix-accepted with a reopen probe

Rejected (21):
- `low` bundle rewrites a whole-file `$ref` to another area file as `#`: no contract file has one, and refusing it adds a new check rule (blind-hunter).
- `low` the "2xx uses Envelope" rule reads the response text and does not follow a `$ref`'d response: it fails closed with a visible finding, and following references adds resolution code (blind-hunter + edge-case-hunter).
- `false` a body-less 204 can never pass: AD-14 makes every answer an envelope, so the rule is meant to refuse it (edge-case-hunter).
- `low` nothing ties an area class's Prefix to a contract path: areas are added by contract-first stories (AD-23) and the screen reaches a call only through the generated client; a cross-check is a new rule (blind-hunter). Reopen if an area reaches the trunk with no `/v1/<prefix>` path in `contract/`.
- `low` `check_paths` accepts any number of `x-platform` paths in `common.json`: `contract-content.test.sh` pins its paths to exactly the three sign-in calls (acceptance-auditor).
- `low` no check after the install tier's unit step that test-made classes are gone: each fixture removes a leftover first and in `OnAfterAllTests`; a leftover needs a crash mid-suite (verification-gap).
- `low` the probe's `/echo` reply hard-codes its remainder: the remainder is pinned by the `Resolve` assertions (verification-gap).
- `low` the Router's `CodedError` catch branch and its `Http405` cannot run: a harmless safety net (a class deleted between `Resolve` and dispatch reaches the catch) (verification-gap + blind-hunter).
- `low` a route that writes and then fails gets the error JSON appended: `Reply` is the only writer and writes once, last (edge-case-hunter).
- `low` OPTIONS on an area path answers an empty 200: the platform's own OPTIONS handling; the screen is same-origin with no CORS; a guard adds a branch (edge-case-hunter).
- `low` a `common.error.<code>` entry with a placeholder makes that code answer the internal fallback: it fails safe and the writer's tests render every listed code (edge-case-hunter).
- `low` `XData Entries` holding a JSON array or scalar crashes or yields no entries in `ci/catalogs.py`: a loud failure, or a catalog whose keys fail in tier 2 (edge-case-hunter).
- `low` an entry value written as a JSON array of pairs passes the check: contrived input, and a guard adds a branch (edge-case-hunter).
- `low` an area Prefix with a slash at either end or capitals is listed but never served: author error caught by the area's own tests; validation adds a branch (edge-case-hunter).
- `low` a coded status embedded in a combined status loses its code: `DispatchRequest` returns a thrown `CodedError` as one status (edge-case-hunter).
- `low` the install tier's api-status substitution assumes `localhost:<default port>`: the README part is pinned by static checks and a drift fails the envelope check rather than passing (edge-case-hunter).
- `low` `release-tree.sh` bundles with the working tree's `ci/contract.py`, not the ref's: the spec names `<root>/ci/contract.py` (edge-case-hunter).
- `low` the spec's Shared surfaces line names RouterTest methods that were replaced: the fix edits the spec under review (edge-case-hunter).
- `low` the removed max-length RouterTest injected a `%ToJSON` failure the new not-a-date injection does not reach: both are an exception inside the route and take the same internal path; the `Reply` patch removes the string limit (edge-case-hunter).
- `low` `CodedError.CodeOf` has no direct unit test: it is exercised end to end by the coded-refusal and unlisted-code tests (blind-hunter).
- `low` test-only conveniences duplicated in two tier 1 scripts (`edit`, `mutant`): the existing pass/fail shell-test pattern, accepted as DW-8 (reviewer).

## Spec Change Log

## Review Triage Log

### 2026-11-30 — Review pass
- verdicts: about 50 raw findings from four layers, grouped below into 18 rows by root cause (a row names every layer that raised it) — high 0, medium 4 (all patched), low 14 (7 patched, 7 rejected), false 0, maybe-false 0
- findings:
  - `[medium]` `patch` (verification-gap) nothing ran `ci/catalogs.py check` on the real source tree — `catalogs.test.sh` now also checks the repository root.
  - `[medium]` `patch` (verification-gap) the error writer's fallback branch had no test — new `ErrorWriterTest:TestACodeWithNoCatalogEntryAnswersTheFixedInternalBody` with a run-time writer subclass; its mutation line is in Verification.
  - `[medium]` `patch` (blind, edge) `ErrorWriter.StatusOf` ran outside the Try — moved inside it.
  - `[medium]` `patch` (blind, edge) `x-platform` in an area file skipped the Envelope, 401 and default checks — honored in `common.json` only, with a mutant.
  - `[low]` `patch` (edge, blind) a `CodedError` with an empty code answered an empty 200 — Router falls back to `internal`.
  - `[low]` `patch` (edge, blind) `Count("01", ...)` rendered "1 lots" — compares the canonical number; assertion added.
  - `[low]` `patch` (verification-gap, blind) `ProbeAreaGone` could leak — removed in `OnAfterAllTests`.
  - `[low]` `patch` (blind, edge) `Capture.Call` ignored a failed open — throws and deletes the file.
  - `[low]` `patch` (verification-gap) `release-tree.test.sh` copied every `contract/*.json`, so a stale bundle could hide a missing bundle step — copies the three source files; mutation line written.
  - `[low]` `patch` (edge, blind) `ci/catalogs.py` crashed on an array entry, missed a repeated Prefix and a missing `contract/codes.json` — guarded, two findings added, two mutants added.
  - `[low]` `patch` (blind) `CodedError` named itself `OcuDocket.CodedError` — now its class name.
  - `[low]` `reject` (intent-alignment, 4 rows) run-time area and thrown-error cases are tested in-process, not over HTTP; the bare 401 and key-set-only comparison — the spec assigns these to tier 2 and to the key-set check (AC 3, 4); spec-bound.
  - `[low]` `reject` (blind) install tier pins `features` to `["status"]` — AC 3 says exactly that; spec-bound.
  - `[low]` `reject` (blind, edge) Router's own `ReportHttpStatusCode`/`Http405` duplicate Area's; a 400 or 403 answers `internal`; a code listed with a status other than 404, 409, 500 is written as 500 — the spec requires both overrides and "anything else is internal"; a later story that adds such a code adds its status line (reopen_if a code is added with another status).
  - `[low]` `reject` (blind) uncached subclass queries and XData parses per request — no measured cost; reopen_if the status call is measured above 50 ms.
  - `[low]` `reject` (blind, edge) two classes with one Prefix are resolved by class name — documented in `Subclasses.ByPrefix`; the catalog case is now a check finding.
  - `[low]` `reject` (blind) README API part is thin, `Channel` header is unreferenced, key-set-only live check, missing mutants for some contract rules, duplicate `xdata()` helper, `release-tree.sh` leaves a half-built output on a failed bundle, no bundle when `contract/` has no `common.json` — spec-defined content, or not worth more code (the last is the spec's own rule so older test repositories pass).
  - `[low]` `reject` (blind, edge, verification-gap) Formatter accepts `Number("-0")`, `Share` part above whole, `Humidity` out of range, `Money(".5")` refused; `Refuses` helpers accept any exception; sort order of `features` unpinned; `changes-stopped` text not pinned in a test; an entry object without `text` renders empty at run time (the check already reports it); unmatched braces; indirect catalog subclasses; non-object `codes.json`; `$ref` pointer into a scalar; `default_port` empty; login code unchecked — real but cosmetic or unreachable from any product call; none changes a promise of the spec.

## Design Notes

**Governing ADs:** AD-14 (contract layout, base path, envelope, one error shape, codes listed once, status fields, features, no paging), AD-15 (Text: renderer, formatter, keys, sentences without clock times, figures as fields, record text cut and UTC, money as decimal strings), AD-2 (areas and catalogs found by subclass query; README part by path; tests beside the layer; no shared list), AD-16 (the platform's three sign-in calls, bare 401, Basic in README and contract examples, channel header), AD-22 (tiers: catalog and contract checks tier 1, formatter/renderer/router tier 2, install tier), AD-23 (skeleton seams with final names, one owner), AD-3 (the status call's `serverTime` is the one clock read; the formatter reads no clock), AD-11 (`changesStopped` field), AD-12 (`startsFreshAt` is null while nothing is due). Conventions: Errors, Dates and times, Money and counts, Public text, Generated files, Test classes.

**Split (the lead decides; no AC is trimmed):** the story builds and verifies as one: every part is thin, and Story 1.1 (larger) went through as one. If the lead wants it smaller, the only clean cut is Text first (catalog, renderer, formatter, `ci/catalogs.py`) and then the contract, router, error writer, envelope and README API part, because the envelope's `asOfText` and the error messages depend on Text. Recommended: keep whole.

**For the lead: veto-window items:**
1. Public text not in UX or PRD: the `not-found` message "OcuDocket has no such call."; the `not-open` API message is EXPERIENCE's refusal message without its screen-only last sentence ("This screen is up to date now."); the `changes-stopped` message joins the banner's lead word and sentence; the product-record time form "Friday, December 11, 2026, 2:05 PM UTC"; the README API part's wording.
2. No new dependency: the contract is linted by our own stdlib checker (`ci/contract.py`), not a third-party OpenAPI linter. If the lead wants a meta-schema linter, `@redocly/cli` (MIT) pinned to an exact version at least two weeks old is the candidate, best added with Story 1.4's `web/` lockfile.
3. Security posture: unchanged. Errors now hide raw status text (stricter than Story 1.1's empty 500). The README example states `sam`/`ocudocket`, as the install part already does.

**Decided in-stage (reversible):**
- Contract files are JSON (stdlib can read them; the bundle is JSON). `servers` is `/ocudocket/api`; OcuDocket paths are written `/v1/...` and only the three `x-platform` paths sit outside it, so one bundle holds both. Area file `<name>.json` holds paths under `/v1/<name>`.
- The code list is `contract/codes.json`, referenced from `Error.code`; codes `not-found`, `not-open`, `changes-stopped`, `internal`; a later contract story adds a code there with its `common.error.<code>` entry. Any route miss, wrong method included, is 404 `not-found`. HTTP status per code is held twice (codes.json and `ErrorWriter`'s XData) and `ci/contract.py check` fails when they differ: the instance cannot read `contract/`.
- An error body is `{code, message}`, not enveloped (it may arise before the context loads). FR-1's "every REST response states its as-of date" is read as every answer that carries figures; the epics' AC and FR-41 define the error answer as code and message only.
- Envelope: flat `asOfText` beside `asOf` (keeps Story 1.1's `asOf` string). Status field names are final: `stateVersion`, `capturedAt`, `resetNumber`, `restoredAt`, `startsFreshAt`, `changesStopped`, `serverTime`, `features`. `features` is one flat array of strings (a screen area needs one feature string).
- Catalog entries: XData `Entries` JSON in each catalog class; key prefix = the class's `Prefix`; two catalogs now, `common` (error messages) and `shell` (the four fixed strings; Stories 1.6 to 1.8 add to it). Conditional banned words pass only with a per-entry `allow` list, so no checker list names later areas. UX-DR149's "recorded data never gets today, tomorrow or now" depends on meaning, not spelling: it stays a review rule, not a check.
- The test-only area and catalog are created at run time by their tests, so a shipped instance never lists `test-probe` in `features` (DW-3: test classes ship).
- "Today" and English month and weekday names are formatter constants (the screen never formats a date). The product-record cut keeps whole words and ends in the ellipsis U+2026 when it cuts.

**Architectural weight (the lead records under Rule 20 when the story is committed):** the contract layout (JSON files, `common.json`, `codes.json`, one `<area>.json` per prefix, `/v1/` paths, `x-platform`), the catalog form (XData `Entries` + `Prefix`, `allow`), the envelope's `asOfText`, the final status field names, and the error body with status per code.

**Rule 1/2:** Integration AC: `ci/install-tier.sh` consumes the status area over HTTP and the tree's `contract/` and observes their key sets match (AC 3); the status area consumes `Formatter` through the envelope.
- Consumed-by: 1.4 (the strings generator reads `ci/catalogs.py dump`; types and the client come from the bundle), 1.6 to 1.8 (shell strings in `OcuDocket.Text.Shell`; the failure and refusal messages), 1.7 (the sign-in calls in `common.json`), 1.12 (`startsFreshAt`, `changesStopped`, `CodedError("not-open")` for presses, the `Channel` header), 1.13 ("Demo visitor"), 1.15 (the signature test pins `Area`, `Catalog`, `Renderer`, `Formatter`, `ErrorWriter`), and every later contract story (areas, catalogs, codes).
- Consumes: Story 1.1's `Config`, `StateVersion`, `SavedCopy`, `Clock`, `Router`, `Envelope`, `Status`, `install-tier.sh`, `release-tree.sh`, `static-checks.sh`.
- Extend, don't copy: `Router`, `Envelope` and `Status` are extended in place (`GetStatus` becomes the status area's route); `install-tier.sh`, `release-tree.sh`, `static-checks.sh` and their tests are extended; the two new tier 1 tests follow the existing `pass`/`fail` shell-test pattern (DW-8 accepted that repetition). `ci/contract.py` and `ci/catalogs.py` have no sibling.

**Ledger inbox:** none.

**Lead rulings at spec validation (2026-11-30, unattended run 20261130T2257Z-1-29):**
- Split: decided — keep Story 1.2 whole, as recommended.
- Veto item 1 (public text not in UX/PRD): kept as planned — inbox U-3.
- The FR-1 reading (error bodies not enveloped): kept, classified veto because it narrows a PRD guarantee — inbox U-4.
- No new dependency (own contract checker; `@redocly/cli` not added). Security posture unchanged.
- Rule 20: the contract layout, the catalog form, `asOfText`, the final status field names and the error body with its HTTP status per code are written into the spine's Conventions by the lead when the story is committed.

## Verification

**Commands:**
- (loop) `bash ci/static-checks.sh` -- expected: exit 0.
- (loop) `bash ci/tests/contract.test.sh` -- expected: all cases pass. Planned mutation: `check` skips the camelCase rule -> the camelCase mutant goes red.
- (loop) `bash ci/tests/catalogs.test.sh` -- expected: all cases pass. Planned mutation: drop `please` from the banned list -> its mutant goes red.
- (loop) `bash ci/tests/release-tree.test.sh` and `bash ci/tests/static-checks.test.sh` -- expected: all cases pass.
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`) reports 2026.1 on port 1960; `iris_doc_load` + `iris_doc_compile` of `src/OcuDocket` with `namespace: "SC"` -- expected: no compile errors. Never run `Installer` methods on the slot.
- (loop) Slot A, one `iris_execute_tests` call per class, waiting for each: `OcuDocket.Test.Text.FormatterTest`, `RendererTest`, `CatalogTest`, `OcuDocket.Test.Api.AreaTest`, `ErrorWriterTest`, `RouterTest`, `EnvelopeTest`, `StatusTest` -- expected: all pass; `OcuDocket.Test.Api.ProbeArea` and the test catalog do not exist afterwards. Planned mutations: `Formatter.Money` without cents -> `FormatterTest` red; `Router` answering `internal` for an unresolved path -> `AreaTest` red; `ErrorWriter` writing the exception text -> `AreaTest` red on the no-raw-text assertion.
- (loop) `D=$(mktemp -d)/ocd-it-$(date +%s); bash ci/release-tree.sh "$D" && bash ci/install-tier.sh --tree "$D" --down` (timeout 600000) -- expected: every check passes and no `ocd-it-*` project is left in `docker compose ls -a`. Planned mutations: `Status.Get()` without `features` -> the key-set check red; `Envelope` without `asOfText` -> red.
- (once) every `ci/tests/*.test.sh`, one command per file (`container-scripts`, `install-sh`, `package-files`, `reset-sh` included) -- expected: all pass.
- (once) the install-tier command again on a fresh tree -- expected: green twice in a row.

Mutations (Rule 19), each applied, observed red and reverted with the tree byte-identical:
- mutation: AC 1 and 2, `ci/contract.py` skips the camelCase rule (`if not CAMEL.match(prop)` made `if False`) -> `contract.test.sh` red on "a property that is not camelCase" and on "bundle: a contract that fails the check writes no bundle".
- mutation: AC 6, `ci/catalogs.py` drops `please` from the banned list -> `catalogs.test.sh` red on "the word please".
- mutation: AC 7, `Formatter.Money` without the cents -> `FormatterTest:TestMoneyHasCentsAndSeparators` red.
- mutation: AC 7, `Renderer.Value` without the clock-time refusal -> `RendererTest:TestScreenFormRefusesWhatItCannotRender` and `TestRecordFormWritesAnInstantInUtc` red.
- mutation: AC 4, `Router.OnPreDispatch` answers `internal` for an unresolved path -> `AreaTest:TestAPathOrMethodNoAreaServesAnswersNotFound` red.
- mutation: AC 4, `Area.Resolve` never matches a prefix -> `AreaTest:TestResolveMatchesWholeSegmentsByLongestPrefix`, `TestACallIsForwardedByPrefixAndAnswersAnEnvelope` and the three error-answer tests red.
- mutation: AC 5, `Router.OnPreDispatch` writes the raw status text instead of going through `ErrorWriter` -> `AreaTest:TestAnExceptionInARouteAnswersInternal`, `TestACodedRefusalAnswersItsCode` and `TestAnUnlistedCodeAnswersInternal` red.
- mutation: AC 3, `Status.Get()` without `features` -> install tier red: "features is ?", "the keys differ from the contract" (token and Basic), and `AreaTest` inside the instance.
- mutation: AC 5, `ErrorWriter.Write` falls back to the body `{}` instead of the fixed internal body -> `ErrorWriterTest:TestACodeWithNoCatalogEntryAnswersTheFixedInternalBody` red.
- mutation: AC 2 (release tree), `ci/release-tree.sh` skips the bundle step -> `release-tree.test.sh` red on the bundle cases.
- mutation: AC 8, the README block marker `api-status` renamed -> `release-tree.test.sh` red on "README.md lacks the ci-run block api-status".

QA stage (2026-11-30), gaps found against the ACs and the matrix and filled; each mutation applied, observed red, reverted, tree byte-identical (`git diff` compared before and after):
- (QA) `ci/tests/contract-content.test.sh` (new, tier 1) -- pins what the contract says (AC 1): common.json (the three sign-in calls, `grant_type`, Bearer on logout, bare 401, `token` and `basic` schemes, `X-OcuDocket-Channel` with `screen` and `mcp`, `Envelope`, `Error`, `Figure`, `Instant`, `TokenPair`), status.json (`getStatus`, the eight required fields, no extra field, 401 and default) and codes.json (four codes, their statuses, `not-open` 409), with 11 mutants of its own on a temp copy.
- (QA) `ci/tests/contract.test.sh` -- two mutants added (AC 2): a `common.json` path that is not `x-platform`, and a path parameter that is not camelCase.
- (QA, narrowed in code review) `ci/tests/catalogs.test.sh` -- `dump` lists the eight entries and pins word for word only the four fixed shell strings and the two messages the matrix quotes (AD-22), as a superset so later catalogs need no edit (AD-2) (AC 6).
- (QA, narrowed in code review) `src/OcuDocket/Test/Text/CatalogTest.cls` -- `TestTheShippedCatalogsHoldTheirEntries` pins the fixed shell strings and the two matrix messages word for word, and that `not-open` and `changes-stopped` are non-empty sentences (AC 5, 6; AD-22).
- mutation: AC 1, `contract/common.json` channel enum without `mcp` -> `contract-content.test.sh` red on "Channel allows exactly screen and mcp".
- mutation: AC 2, `ci/contract.py` path rule `if not platform and not path.startswith("/v1/")` made `if False` -> `contract.test.sh` red on "a common.json path that is not x-platform".
- mutation: AC 4, `Area.Http405` answers `WriteForHttpStatus(500)` instead of 405 -> `AreaTest:TestAPathOrMethodNoAreaServesAnswersNotFound` red (POST /v1/status).
- mutation: AC 6, `Shell.cls` `shell.sign-in.enter-demo` written "Enter the Demo" -> `catalogs.test.sh` red on "dump" and "check passes on the repository's catalogs", and `CatalogTest:TestTheShippedCatalogsHoldTheirEntries` red (code review; replaces a mutation of the `changes-stopped` sentence, which AD-22 leaves unpinned).
- mutation: AC 7, `Formatter.Share` truncates instead of rounding half up -> `FormatterTest:TestShareHasOneDecimalAndItsCounts` red.
- QA runs: slot A (`ocudocket-slot-a`, SC, IRIS 2026.1) loaded and compiled `src/` with no errors; the eight Story 1.2 classes pass (45 methods, 0 failed) by `DebugRunTestCase` with a temporary folder, `^UnitTestRoot` left as found (`/tmp/ocd-unit`), no `ProbeArea` or `ProbeCatalog` left. Every `ci/tests/*.test.sh` and `ci/static-checks.sh` pass. The install tier (`ci/release-tree.sh --ref` of a temporary-index tree, then `ci/install-tier.sh --down`) passed: 61 PASS lines, 64 unit methods in 13 classes inside the instance, no `ocd-it-*` project left.

Code review (2026-11-30): each mutation applied, observed red, reverted, tree byte-identical (a hash of `git status --short` and `git diff` compared), slot A reloaded with the final tree:
- mutation: AC 7, `Formatter.IsDouble` reduced to `$ASCII($ListBuild(value), 2) = 8` -> `FormatterTest:TestMoneyRefusesAnythingButADecimalString` (`$DOUBLE(1.1)`) and `TestALongDecimalStringIsNotTakenForAFloatingPointNumber` red.
- mutation: AC 7, `Renderer.Value` accepting a JSON number again -> `RendererTest:TestScreenFormRefusesWhatItCannotRender` red.
- mutation: AC 5, `ErrorWriter.Write` calling `StatusOf` outside its Try -> `ErrorWriterTest:TestACodeTableThatCannotBeReadAnswersInternal` red.
- mutation: AC 5, `Router.ReportHttpStatusCode` answering `##super(pHttpStatus, pSC)` -> `RouterTest:TestAFailureOfTheRouterItselfIsAnsweredInternal` red; the Router's `If code = "" Set code = "internal"` removed -> `AreaTest:TestACodedErrorWithNoCodeAnswersInternal`, `TestAnExceptionInARouteAnswersInternal` and `RouterTest:TestAFailureWhileTheAnswerIsBuiltIsInternal` red.
- mutation: AC 4, `Area.Resolve` `(length > bestLength)` made `(best = "")` -> `AreaTest:TestResolveMatchesWholeSegmentsByLongestPrefix` red; `Area.Reply` building one string again -> `AreaTest:TestAReplyLongerThanTheLongestStringIsWrittenWhole` red.
- mutation: AC 2, `check_properties` without `and name == COMMON` -> `contract.test.sh` red on "x-platform on a schema in an area file"; `rewrite_refs` dropping a `codes.json` fragment -> red on "bundle: a reference to one code"; `release-tree.sh` bundling with no `contract/common.json` -> `release-tree.test.sh` red on "a tree with no contract/ is not assembled".
- mutation: AC 6, `entry_parts` turning a non-list `allow` into `[]` -> `catalogs.test.sh` red on "an allow that is not a list"; the Prefix segment rule made `if False` -> red on "a Prefix with a dot".
- mutation: AC 1, the status example call without `-u sam:ocudocket` -> `contract-content.test.sh` red on "getStatus carries its example call with HTTP Basic".
- Review runs: slot A (`ocudocket-slot-a`, SC, IRIS 2026.1) loaded and compiled `src/OcuDocket` (34 classes, no errors); the eight Story 1.2 classes pass (50 methods) by `DebugRunTestCase` with a temporary folder, `^UnitTestRoot` left as found (`/tmp/ocd-unit`), no probe class left. Every `ci/tests/*.test.sh` and `ci/static-checks.sh` pass. The install tier on a release tree built from a temporary index passed: 61 PASS, 0 FAIL in 91 s, 69 unit methods in 13 classes inside the instance, no `ocd-it-*` project left.

Shared surfaces: the envelope's keys and the status payload's fields (asserted by `EnvelopeTest`, `StatusTest`, `RouterTest` and `ci/install-tier.sh` `check_envelope`), the Router's UrlMap (`RouterTest:TestThereIsNoStaticRoute`, `RouterTest:TestTheStatusCallIsForwardedToItsArea`), the 500 body (`RouterTest:TestAFailureWhileTheAnswerIsBuiltIsInternal`, `RouterTest:TestAFailureOfTheRouterItselfIsAnsweredInternal`), the `docs/readme/` parts and their content checks (`release-tree.test.sh`, `static-checks.sh`, `static-checks.test.sh`), the ignored-outputs probe list (`static-checks.sh`), and the unit-test class count in the install tier (computed, so it grows by itself). Every test added or changed passes on a fresh environment, in either order. Destructive checks (sign-in, logout, installer, reset) run only in the throwaway compose project that `ci/install-tier.sh` starts and tears down; on slot A the only changes are the test-created classes, which the tests delete.

## Auto Run Result

Status: done
Blocking condition: none

Summary: the contract (`contract/common.json`, `codes.json`, `status.json`) with a stdlib checker and bundler; the text layer (`OcuDocket.Text` catalogs, renderer, formatter) with its tier 1 catalog check; the area router (`OcuDocket.Api.Area`, `Router`, `ErrorWriter`, `CodedError`) with one error shape; `asOfText` in the envelope; the status area with its eight final fields; the README API part; and the install-tier, release-tree and static-check extensions. One helper beyond the spec: `OcuDocket.Core.Subclasses.ByPrefix`, the subclass-by-prefix query that `Area` and `Renderer` share.

Files changed: `contract/*.json` (the contract), `ci/contract.py`, `ci/catalogs.py` and their two tier 1 tests, `ci/install-tier.sh`, `ci/release-tree.sh`, `ci/static-checks.sh` and the tests of the last two, `.gitignore`, `docs/readme/30-api.md`, `src/OcuDocket/Api/{Area,CodedError,ErrorWriter,Router,Envelope,Status}.cls`, `src/OcuDocket/Core/Subclasses.cls`, `src/OcuDocket/Text/{Catalog,Common,Shell,Renderer,Formatter}.cls`, and the tier 2 tests under `src/OcuDocket/Test/{Api,Text,Core}` (helpers `Capture` and `ClassFixture`).

Review: four layers, 18 grouped rows. Patches applied: 11 (4 medium, 7 low). Deferred: none. Rejected: 7 low rows, each with its reason in the triage log. Follow-up review recommended: true. Four medium patches landed after the layers ran (error writer's guarded status lookup and its fallback test, the `x-platform` rule limited to `common.json`, the whole-tree catalog check); they were verified by their own mutants and tests but not re-reviewed.

Verification: every `ci/tests/*.test.sh` and `ci/static-checks.sh` pass; slot A (`ocudocket-slot-a`, IRIS 2026.1, namespace SC) loads and compiles `src/OcuDocket` with no errors and the eight Story 1.2 test classes pass; the install tier passed twice in a row on fresh release trees built from a temporary index, with no `ocd-*` compose project left; no literal non-ASCII byte in `src`, `ci`, `contract` or `docs/readme`. `^UnitTestRoot` was restored as found. Mutations for each AC are in `## Verification`.

Residual risks: the HTTP-level checks cover the status call, the two 404 cases and the sign-in calls; the run-time area and thrown-error cases are tier 2 only, as the spec assigns. `Money` rejects a `$Double` by reading its internal type byte, which works on 2026.1.
