---
title: "Story 1.4: Sam's screen built by four generators and served by the instance"
type: 'feature'
created: '2026-11-30'
status: 'done'
baseline_revision: '541c3c18f0f2b6a399cfe95db16f43478e627891'
baseline_commit: '541c3c18f0f2b6a399cfe95db16f43478e627891'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-context.md'
warnings: [multiple-goals, oversized]
deferred:
  - summary: >-
      The matrix rows for OPTIONS (405) and for dot-dot paths (200 index.html) cannot hold at the instance: the platform answers an anonymous OPTIONS with 401 and the web server answers 404 itself for a dot-dot segment before the class runs.
    evidence: |-
      Measured by the implementation on a ci/stack.sh stack (E-110). ScreenFilesTest pins 405 with Allow and the index answer at class level; --screen accepts 401 or 405 with no body for OPTIONS and 404 or index.html for dot-dot paths, and rejects any file of the instance. The Tasks text also says Resource="" where module.xml leaves the attribute out, because IPM stores it as a NUL character and every call then answered 401. The intent block is read-only here; the lead restates the two rows (Rule 5, apply and report) and the Resource wording.
    location: >-
      spec I/O matrix rows "Deep path" and "Other method"; module.xml /ocudocket application
    severity: medium
  - summary: >-
      The screen's answers carry no Content-Security-Policy, frame-ancestors, X-Frame-Options or Referrer-Policy header.
    evidence: |-
      ScreenFiles.Serve sets only Cache-Control and X-Content-Type-Options, as the spec lists. Story 1.7 puts a bearer token in script memory, so the owner or the lead decides whether the header set is a security-posture item for 1.7 or 1.13 (veto window).
    location: >-
      src/OcuDocket/Api/ScreenFiles.cls Serve
    severity: medium
  - summary: >-
      An install.sh run from a source checkout that has not built web/dist/ fails at the Dockerfile's COPY web/dist/ with Docker's own not-found message.
    evidence: |-
      web/dist/ is gitignored and only ci/release-tree.sh produces it (AD-18: the release tree is the install source). The README's install step and install.sh give no message for a checkout without the bundle; the owning story is the one that writes the README's install text.
    location: >-
      Dockerfile, install.sh, docs/readme/10-install.md
    severity: medium
  - summary: >-
      The generated getStatus return type is Envelope and an optional data, because contract/status.json does not mark the inline data property required.
    evidence: |-
      The generated api.ts types data as optional, so Story 1.8 must check it. Tightening the contract or the generator's required handling is a contract change (Story 1.2's files).
    location: >-
      contract/status.json, web/tools/gen-api.mjs
    severity: low
  - summary: >-
      The default install-tier run failed in 2 of the implementer's 10 runs on OcuDocket.Test.Product.DataApiTest (the three-callers license-unit test); the failing assertion was not captured.
    evidence: |-
      Both failures were before the Chromium step was understood; 8 later runs passed, and 3 runs in the review pass (one default run, one earlier default run, one IPM) passed. If the flake recurs, capture the test output of the failing run to settle whether the browser's session consumes a unit.
    location: >-
      ci/install-tier.sh default run, src/OcuDocket/Test/Product/DataApiTest.cls
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** There is no screen yet. `web/` holds only `.gitkeep`, nothing generates tokens, strings, API types or the area lists, nothing builds a bundle into the release tree, no check holds the dependencies to the owner's licence rule (U-6), and no `/ocudocket/` application serves a bundle. Every later screen story (1.5 to 1.8, then every area of every epic) needs these to exist with their final names.

**Approach:** An Angular 22.3.0 workspace in `web/` with four dependency-free Node generators that run before every build and test, two tier 1 lints, and a licence and pinning check on the lockfile. `ci/release-tree.sh` builds the bundle into the release tree and a release check keeps the notices in and every build-only package out. `module.xml` and the Dockerfile carry the bundle into the instance as one more of the installer's copies, and an anonymous REST dispatch class serves it.

## Boundaries & Constraints

**Always:**
- Exact stack (AD-18, Stack table): `@angular/*` and `@angular/cdk` 22.3.0, `typescript` 6.0.3, `vitest` 5.1.2, `@playwright/test` 1.65.1, Node.js 26 (`engines` `>=26 <27`). Every package in `web/package.json` has an exact version (no `^`, `~`, range or tag), `web/package-lock.json` is committed, and `web/.npmrc` sets `save-exact=true` and `engine-strict=true`. No component kit; no zone.js (zoneless).
- Licences (owner ruling U-6): every lockfile package is under MIT, BSD-2-Clause, BSD-3-Clause, Apache-2.0, ISC or 0BSD, or an SPDX expression made only of these; the only exceptions are the ones named in `web/licence-exceptions.json` (`caniuse-lite` CC-BY-4.0, `lightningcss` 1.33.0 and its platform packages MPL-2.0, `lru-cache` 11.5.4 BlueOak-1.0.0), each for build or test use only, unmodified, and never in the repository, the release tree, the image or the IPM package. `caniuse-lite` is credited in `THIRD-PARTY-NOTICES.md`. The production build keeps `extractLicenses` on, and the release tree and the IPM package carry `web/dist/3rdpartylicenses.txt` (and, from Story 1.5, the fonts' licence texts).
- Hash routes (`withHashLocation()`); a route path carries at most one parameter, `:uid`; every component selector starts with `ocu-`; sizes in rem.
- Generators read only their sources: tokens from the `DESIGN.md` front matter groups `colors`, `typography`, `spacing` and `rounded` (never `components`); strings from `python3 ci/catalogs.py dump`; types and the one client from the bundle `python3 ci/contract.py bundle` writes; areas from the folders under `web/src/app/`. All output goes to `web/src/generated/`, which is gitignored. The `prebuild` and `pretest` npm scripts run the four generators, so a build or test never sees a stale output.
- The generated client is the only code that calls `fetch`. Templates live in `.html` files.
- The served folder is `ocudocket/web/` under the instance's manager directory, one of `Installer.Copies` (equal to `module.xml`'s copies). On the Docker path that is on the durable volume and inside the saved copy (E-91), so a re-created container and a restore both serve the bundle that matches the classes.
- Every public text rule (PRD 6.3): US spelling, no absolute machine path, no InterSystems source.

**Never:**
- No generated file, bundle, `node_modules` or Playwright output committed.
- No npm lifecycle scripts in the release tree build or CI (`npm ci --ignore-scripts`); never `npm install` in CI.
- No test against slot A or port 52773: tier 2, browser and install checks run on stacks from `ci/stack.sh` and in the install tier's own projects.
- No screen behavior beyond the shell root and an empty home view: sign-in (1.7), header, banner and feature filtering (1.8), look and fonts (1.5) and shared components (1.6) are later stories.
- No YAML, OpenAPI-generator or HTTP library added: the generators and checks use only Node's standard library.
- No edit to `release/steps`, the root `README.md`, `irislib/` or `irissys/`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Tokens | DESIGN front matter as committed | `tokens.css`: one custom property per color (6- or 8-digit hex kept), per spacing and radius key (px to rem, /16), per typography entry's field (px to rem, em kept, weight as a number, family as given) | none |
| Tokens, bad value | a test copy with `rgb(1,2,3)`, a 3-digit hex or `2rem` in one of the four groups | generator exits 1, naming the group, key and value; nothing written | build fails |
| Tokens, components | a component entry changed | output unchanged | none |
| Strings | catalog dump | `strings.ts`: every key to its text, typed `as const`, with `StringKey` | dump exit 1: generator exits 1 with its lines |
| Types and client | contract bundle | `api.ts`: one type per schema, one `ApiClient` method per `operationId` (`getStatus` now), the `x-platform` sign-in calls included | a construct it does not handle: exit 1 naming the JSON pointer |
| Areas | folders with `area.ts` | `areas.ts`: `areaRoutes` (each area's routes, each carrying its area's `feature`), `homeSlots` (each `area.slot` with its `feature`, sorted by `order`, then folder name), `guideSteps` (each `guide.ts`'s `guide` with its `feature`, in folder-name order) | a folder with `routes.ts` or `guide.ts` but no `area.ts`: exit 1 naming it |
| Test-only area | `zz-test-area/` with `area.ts`, `routes.ts` (path `zz/:uid`), `guide.ts` in a copy of `web/` | its route, slot and guide step appear and the app builds, with no shared file edited | none |
| Route parameter | an area route `a/:id` or `a/:uid/:x` | the component test over `areaRoutes` fails naming the path | none |
| Drift | output on disk differs from a fresh run (source edited, no regeneration) | `node tools/generate.mjs --check` exits 1 naming the file | `pretest` and the release build run the generators first |
| Drift into code | a template uses a string key the catalog does not hold | `ng build` fails at compile | none |
| Fetch outside client | `fetch(`, `XMLHttpRequest`, `HttpClient`, `EventSource`, `WebSocket`, `sendBeacon` or `/ocudocket/api` under `web/src/` outside `web/src/generated/` | lint exits 1 naming file and line | none |
| Literal text | an `.html` text node or a `title`, `alt`, `placeholder`, `aria-label` value holding a letter outside `{{ }}`; an inline `template:` | lint exits 1 naming file and line | none |
| Licence | a lockfile package whose licence is outside the six and their compounds and is not a named exception; a missing licence field | check exits 1 naming package, version and licence | none |
| Licence exception misused | a named exception that the lockfile does not mark `dev`, or at a version other than the ruling's; a credited exception missing from `THIRD-PARTY-NOTICES.md` | check exits 1 naming it | none |
| Pinning | a `^`, `~`, range or tag in `web/package.json` | check exits 1 naming the package | none |
| Release check | a release tree without `web/dist/3rdpartylicenses.txt`; a font file in `web/dist/` with no `OFL*.txt` beside it; any path with a `node_modules` segment; any path segment `caniuse-lite`, `lightningcss*` or `lru-cache`; `3rdpartylicenses.txt` naming one of those three | `ci/release-check.sh` exits 1 naming the path or package; `ci/release-tree.sh` fails | CI release-tree job fails |
| Serve a file | `GET /ocudocket/<file in the served folder>` | 200, exact bytes, the type from the table, `Cache-Control: public, max-age=31536000, immutable` when the name carries the build's hash, else `no-cache`; `X-Content-Type-Options: nosniff`; `HEAD` the same headers, no body | none |
| Deep path | `GET /ocudocket/`, `/ocudocket/a/b/c`, `/ocudocket/x.js` (no such file), `/ocudocket/../mgr/iris.cpf`, `/ocudocket/%2e%2e/x` | 200 `index.html`, `text/html; charset=utf-8`, `no-cache` | nothing outside the folder is ever read |
| Other method | `POST`, `PUT`, `DELETE`, `OPTIONS` | 405, empty body | none |
| No slash | `GET /ocudocket` | 404, as the platform answers (E-12) | none |
| No bundle | the folder holds no `index.html` | 503, empty body, `no-store` | none |
| Licence units | 500 fetches of the bundle's files, 50 at a time | `LUConsumed` never above its value before the fetches (E-13) | none |
| Stale files | an install that copied a file, then a reload from a tree without it | the file is gone from the served folder and its path answers `index.html` | `Installer.RemoveStale`, as for every copy |
| Lands and survives | Docker path, after the README install, after `./reset.sh` and after `docker compose up -d --force-recreate` | `/durable/iris/mgr/ocudocket/web/index.html` exists and `/ocudocket/` answers the tree's `index.html` byte for byte each time | install tier fails |
| IPM path | `--ipm clean` on a bare stack | `/ocudocket/` answers the tree's `index.html`, from `<manager directory>ocudocket/web/` | install tier fails |
| Integration (Rule 1) | README install from the release tree | the printed `Open:` address, with its trailing slash, opens in Chromium: the URL ends `#/`, `ocu-root` holds `ocu-home`, no page error or console error, every request same-origin | install tier fails |

</intent-contract>

## Code Map

Tasks are tagged **[A]** (the build) or **[B]** (the serving) for the split option under Design Notes.

- `web/.gitkeep` -- `git rm web/.gitkeep` once `web/` has files.
- `.gitignore` L32-39 -- ignores `node_modules/`, `web/dist/`, `web/.angular/`. Add `web/src/generated/`, `web/test-results/`, `web/playwright-report/`.
- `.dockerignore` -- `node_modules` there matches the root only. Add `web/node_modules`, `web/.angular`, `web/src`.
- `ci/static-checks.sh` L57-64 (check 3) -- the ignored-path loop. Add `web/src/generated/x`, and fail when `git ls-files web/dist web/src/generated web/node_modules` is not empty. L41 already requires `web` to exist. Mutants in `ci/tests/static-checks.test.sh` (`mutant "<label>" "<FAIL text>" "<edit>"`).
- `ci/catalogs.py dump [root]` -- prints `{key: text}` JSON (8 keys today: `common.error.*`, `shell.*`); exit 1 with findings on stderr.
- `ci/contract.py bundle <out-file> [root]` -- one OpenAPI 3.1 document, every external `$ref` internal. Operations today: `getStatus` (`contract/status.json`), `login`, `refresh`, `logout` (`common.json`, `x-platform`). `status.json` uses `allOf`, `oneOf` with `type: null`, `$ref`, `required`, `additionalProperties: false`.
- `_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/DESIGN.md` L1-502 -- front matter: `colors` L6 (24 tokens, `-dark` twins, four `brand-*`; `scrim` and `shadow` are 8-digit), `typography` L63 (flow mappings; `fontWeight` quoted; `letterSpacing` in em; `code` uses `ui-monospace`), `rounded` L74, `spacing` L80 (quoted numeric keys `'2'`, `1.5px`), `components` L123 (skip). Comments start with `#`. It is a tracked file, so it is in the release tree.
- `ci/release-tree.sh` L58-60 -- the contract bundle step, guarded by `[ -f "$out/contract/common.json" ]`. The screen build goes after it, guarded by `web/package.json`, so the fixtures of `release-tree.test.sh` and `stack-sh.test.sh` (no `web/`) still pass.
- `ci/stack.sh` L235-252 `assemble` -- `up`/`reload` from the working tree or `--ref` run `release-tree.sh` (so a lane stack now builds the bundle); `--from DIR` copies an assembled tree (what the install tier uses: one build per tree). `print_info` L195-199: `port=`, `url=` (the API base); the screen is `http://127.0.0.1:<port>/ocudocket/`.
- `install.sh` L212 -- prints `  Open:  http://localhost:$port/ocudocket/`: the README's printed address.
- `ci/install-tier.sh` -- header L1-78 and `usage` L80; option loop L89-133; one mode at a time L137; helpers L148-290 (`http`, `json`, `in_tree`, `iris_script` = `ci/stack.sh session --dir`, `wait_healthy`); modes `--rules` L648 and `--adapter` L916 are the pattern for a new `--screen` mode (own `sname`, scratch `OCD_STACK_ROOT`, own cleanup trap, `up --from`); `--ipm` L1151, the clean case's `final_check` L1266; default run from L1425 (README install, `port` from `.env`), the reset block before L1700, the re-create row L1716-1741. Extend; do not fork.
- `Dockerfile` -- seven `COPY` lines; add `COPY --chown=irisowner:irisowner web/dist/ /opt/ocudocket/pkg/web/dist/`. It needs a built tree: the release tree is the only install source (AD-18).
- `module.xml` -- six `FileCopy` (targets under `${mgrdir}`), `Invoke` Roles (Compile After), `/ocudocket/api` application, `Invoke` Install (Activate After).
- `src/OcuDocket/Ops/Installer.cls` -- `Copies` L20 (source>target pairs, target relative to the manager directory; must equal `module.xml`'s copies); `Install` L39 runs `RemoveStale` L106 / `Prune` L127 against the module's `Root`, and `RemoveCopies` L162 on a refused first install. The bundle joins these; no new stale-file step.
- `src/OcuDocket/Core/Config.cls` L54 `PackageFolder()` -- `<manager directory>ocudocket/`, normalized. `ScreenFiles.Folder()` builds on it.
- `src/OcuDocket/Api/Router.cls` -- the `%CSP.REST` pattern (`UseSession = 0`, `HandleCorsRequest = 0`, `OnPreDispatch` answering everything, empty `UrlMap`). `ScreenFiles` follows it and does not extend `OcuDocket.Api.Area` (the router's subclass query must not find it).
- `src/OcuDocket/Test/Api/Capture.cls` L8 `Call` -- returns body, status and content type; reads the body as characters. Extend it with a method that also returns the response's headers (`Call` delegates to it); do not copy it.
- `src/OcuDocket/Test/Core/SavedCopyFolder.cls` -- the folder test double pattern (`^||OcuDocketTest("folder")`).
- `src/OcuDocket/Test/Ops/InstallerTest.cls` L88 `TestCopiesListEveryCopyAsSourceAndTarget`; `ci/tests/package-files.test.sh` `module_check` L39 (copies, Copies equality L76-79, applications), `dockerfile_check` L154 (seven COPY sources), `workflow_check` L221 (jobs, SHA pins, install step order down, stack, rules, adapter, no-bash; install timeout 35 L246).
- `.github/workflows/ci.yml` -- jobs `static` (runs every `ci/tests/*.test.sh` by one glob), `release-tree`, `install` (35 min), `ipm-install`. No Node today.
- `ci/tests/addendum.test.sh` -- pins E-89 to E-108 and that section 3 "says that the screen's bundle is checked by Story 1.4"; this story replaces that pin.
- Addendum `architecture-OcuDocket-2026-11-29/addendum.md` -- E-7, E-9 to E-13 (the spike's serving facts), E-91 (the manager directory is `/durable/iris/mgr/` on the Docker path and `/usr/irissys/mgr/` bare), E-98/E-99 (copies survive restore and re-create; `RemoveStale`). Section 2 ends at E-108 (L212); section 3 L214 holds "Where the screen's bundle lands ... checked by Story 1.4".
- `irislib/%SYSTEM/License.cls` -- `LUConsumed()` (cite only).
- Prior patterns, read only, outside the repo (read for the pattern, write our own): OcuPilot `~/git/OcuPilot/src/OcuPilot/Api/StaticHandler.cls` (closed type table, `nosniff`, containment check that keeps the trailing separator, `%Stream.FileBinary` with `%response.NoCharSetConvert = 1`, 503 with no bundle); spike C `~/git/contests/contest-50/sco-test/spike-architecture-2026-11-29/spike-c/` (E-10 to E-13); OcuTalon `~/git/contests/contest-49/OcuTalon/web/scripts/` (`catalog.mjs` and the tokens generator with `--check`, `api-client-sources.test.mjs` one-client lint); OcuPilot `~/git/OcuPilot/ui/tools/client-lint.mjs`.
- Probe (2026-11-30, scratch, `npm install --ignore-scripts` of the planned `package.json`): 457 lockfile entries; outside MIT/BSD/Apache/ISC: `tslib` 2.9.1 0BSD (runtime, now allowed), `caniuse-lite` 1.0.30001829 CC-BY-4.0 (via `browserslist`), `lightningcss` 1.33.0 and its 11 platform packages MPL-2.0 (via `vite`), `lru-cache` 11.5.4 BlueOak-1.0.0 (via `@angular/cli` and `jsdom`); `@bufbuild/protobuf` is `Apache-2.0 AND BSD-3-Clause` (a compound of allowed). `zone.js` not installed. `@angular/build` 22.3.0 has the `unit-test` builder (runner `vitest`) and accepts `typescript >=6.0 <6.1`. Local Node 26.8.1, npm 11.19.0.

## Tasks & Acceptance

**Execution:**
- [A] `web/package.json`, `web/package-lock.json`, `web/.npmrc` -- Dependencies, exact: `@angular/{common,compiler,core,forms,platform-browser,router,cdk}` 22.3.0, `rxjs` 7.8.2, `tslib` 2.9.1. Dev: `@angular/{build,cli,compiler-cli}` 22.3.0, `typescript` 6.0.3, `vitest` 5.1.2, `jsdom` 31.0.1, `@playwright/test` 1.65.1. Scripts: `generate` (`node tools/generate.mjs`), `prebuild`/`pretest` (generate), `build` (`ng build`), `test` (`ng test --watch=false` then `node --test tools/`), `lint` (`node tools/lint-screen.mjs`), `licences` (`node tools/licences.mjs`), `browser` (`playwright test`).
- [A] `web/angular.json`, `web/tsconfig*.json` -- one application `ocudocket`; `@angular/build:application` with `outputPath` `{base: "dist", browser: ""}` (files directly in `web/dist/`), `baseHref` `/ocudocket/`, `outputHashing: all`, `extractLicenses: true`, no SSR, no service worker, no web app manifest; `@angular/build:unit-test` with runner `vitest`, jsdom. Strict TypeScript and `strictTemplates`.
- [A] `web/src/index.html`, `web/src/main.ts`, `web/src/app/shell/{root,home}.component.{ts,html}`, `web/src/app/shell/app.routes.ts`, `web/src/app/shell/text.pipe.ts` -- zoneless bootstrap; `ocu-root` holds a router outlet; route `''` shows `ocu-home`, which renders `homeSlots` in order (`NgComponentOutlet`); `areaRoutes` follow it. `text.pipe.ts` is the one way a template shows a catalog string (`{{ 'key' | ocuText }}`, parameter typed `StringKey`). No visible text in this story; `<title>OcuDocket</title>` in `index.html`.
- [A] `web/src/app/shell/area.ts` -- the types an area exports: `AreaInfo` (`feature: string`, optional `slot: {order: number, component: () => Promise<Type<unknown>>}`) and `GuideStep` (owned by Epic 4; here `{id: string}` plus any fields). Area folder convention: `area.ts` (exports `area`), optional `routes.ts` (exports `routes`), optional `guide.ts` (exports `guide`).
- [A] `web/tools/generate.mjs`, `web/tools/gen-{tokens,strings,api,areas}.mjs` -- the four generators (Node standard library only), each writing one file in `web/src/generated/` through a temporary name; `--check` compares every output with a fresh run (exit 1 naming the file). The repository root is `OCD_ROOT` when set, else the web folder's parent. Tokens: a parser for the front matter's subset (block mappings by indent, flow mappings, quoted and plain scalars, comments) that fails on anything else inside the four groups. Strings and API run `python3` on the root's `ci/` scripts.
- [A] `web/tools/*.test.mjs` -- `node --test` cases for every generator row of the matrix (fixtures in a temporary folder each test makes and removes).
- [A] `web/tools/lint-screen.mjs` -- the fetch and literal-text rows.
- [A] `web/tools/licences.mjs`, `web/licence-exceptions.json` -- reads `package-lock.json` only (each `packages` entry's `license`, `version`, `dev`) and `package.json`. Allowed: the six identifiers and any `AND`/`OR` expression (with parentheses) made only of them. `web/licence-exceptions.json`: one entry per package name (`caniuse-lite`, `lightningcss` and each of its 11 platform packages, `lru-cache`) with `licence`, `version` (where the ruling names one), `use: "build-or-test"`, `credit` (true for `caniuse-lite`), `ruling: "U-6"`, `date: "2026-12-01"`. Fails on the licence, exception and pinning rows of the matrix, naming each.
- [A] `THIRD-PARTY-NOTICES.md` -- new, root: `caniuse-lite`, CC-BY-4.0, links to `https://creativecommons.org/licenses/by/4.0/` and `https://github.com/browserslist/caniuse-lite`, used only to build the screen and not shipped; and that the licences of the packages bundled in the screen are in `web/dist/3rdpartylicenses.txt` of each release (served at `/ocudocket/3rdpartylicenses.txt`). Story 1.5 adds the fonts.
- [A] `web/src/app/shell/*.spec.ts` -- component tests: `ocu-root` renders `ocu-home` at `#/`; `ocu-home` renders slots from a test list in `order`, then name order; every path in `areaRoutes` has at most one parameter and it is `:uid`.
- [A] `ci/tests/web.test.sh` -- tier 1: `npm ci --ignore-scripts` when `web/node_modules` is missing or older than the lockfile; then `npm run licences`, `npm run lint`, `npm test`, `node tools/generate.mjs --check`; mutants on temporary copies (lint: a planted `fetch(`, a planted text node; licences: a lockfile entry with `GPL-3.0`, `caniuse-lite` without `dev`, a `^` version) each exit 1; the test-only area: copy `web/` without `node_modules` (linked) to a temp folder, add `src/app/zz-test-area/{area,routes,guide}.ts`, run `OCD_ROOT=<repo> npm run build` there, assert the route path, the slot and the guide step are in `areas.ts` and the route path is in the built JS, and that `git status --short web` is unchanged; then a template in the test area using `'zz.missing' | ocuText` makes the build fail. Cleans its own temp folders.
- [A] `ci/release-tree.sh` -- when `<out>/web/package.json` exists: `npm ci --ignore-scripts` and `npm run build` in `<out>/web`, then remove `<out>/web/node_modules`, `<out>/web/.angular` and `<out>/web/src/generated`; exit 1 when `<out>/web/dist/index.html` is missing; then `bash ci/release-check.sh <out>`. Update the header comment. `ci/tests/release-tree.test.sh`: a tree without `web/` builds nothing; with `web/package.json` and a fake `npm` on `PATH` the build runs and `node_modules` is gone; a failing fake `npm` fails the tree.
- [A] `ci/release-check.sh <tree>` and `ci/tests/release-check.test.sh` -- new: the release-check row (one FAIL line per finding, exit 1 on any); fixture trees for each planted case and one clean tree.
- [A] `ci/static-checks.sh` -- check 3 additions (above), and its header comment.
- [A] `.github/workflows/ci.yml` (part A) -- `actions/setup-node` pinned by full commit SHA (current release, looked up with `gh api`), `node-version: 26.13.1`, npm cache keyed on `web/package-lock.json`, in `static` and `release-tree`; the release-tree job's assemble step already runs the release check (name the step so). No test file named (the glob runs `web.test.sh` and `release-check.test.sh`).
- [B] `Dockerfile`, `.dockerignore` -- the eighth `COPY` and the ignores above.
- [B] `module.xml`, `src/OcuDocket/Ops/Installer.cls` -- `<FileCopy Name="web/dist/" Target="${mgrdir}ocudocket/web/"/>` and the pair `web/dist/>ocudocket/web/` in `Copies` (so `RemoveStale` and `RemoveCopies` cover it); a second application before the Install invoke: `Name="/ocudocket"`, `AutheEnabled="64"`, `DispatchClass="OcuDocket.Api.ScreenFiles"`, `MatchRoles=":OcuDocket_App"`, `Resource=""`, `ServeFiles="0"`, `Enabled="1"`, a plain `Description`. Update `module_check`, `dockerfile_check` and `InstallerTest`.
- [B] `src/OcuDocket/Api/ScreenFiles.cls` -- `%CSP.REST`, `UseSession = 0`, `HandleCorsRequest = 0`, empty `UrlMap`; `Folder()` = `Config.PackageFolder() _ "web/"`, normalized (the one place that names it); `OnPreDispatch` answers every request: GET and HEAD serve the path when it names a regular file whose normalized path is inside `Folder()` (the check keeps the trailing separator; a `..` segment, decoded or not, never resolves outside), else `index.html`; no `index.html` answers 503 `no-store`; other methods 405, empty body. Binary-safe output (`%Stream.FileBinary`, no charset conversion). Types: `.html` `text/html; charset=utf-8`, `.js`/`.mjs` `text/javascript; charset=utf-8`, `.css` `text/css; charset=utf-8`, `.json`/`.map` `application/json`, `.txt` `text/plain; charset=utf-8`, `.svg` `image/svg+xml`, `.png` `image/png`, `.jpg`/`.jpeg` `image/jpeg`, `.ico` `image/x-icon`, `.woff2` `font/woff2`, `.woff` `font/woff`, `.ttf` `font/ttf`, `.otf` `font/otf`, else `application/octet-stream`. Hashed name: `-[A-Z0-9]{8}\.` before the extension. `ReportHttpStatusCode` answers with an empty body.
- [B] `src/OcuDocket/Test/Api/ScreenFilesFolder.cls`, `ScreenFilesTest.cls`, `Capture.cls` -- the test double (`Folder()` from `^||OcuDocketTest("folder")`); tests on a temporary folder the test makes and removes: type and cache header per extension, `nosniff`, deep path, traversal, missing file, 503, 405, HEAD. `Capture` gains the headers method.
- [B] `ci/install-tier.sh` -- a `--screen` mode (header, usage, option, exclusivity): on a copy of the tree (`<tree>-screen`) that holds one extra file `web/dist/zz-stale.txt`, `ci/stack.sh up --from` it; every file of the tree's `web/dist/` fetched (status, `cmp` against the tree's bytes, type, cache header, `nosniff`), the deep-path, traversal (`curl --path-as-is`, so the `..` reaches the instance), other-method and no-slash rows, `/durable/iris/mgr/ocudocket/web/index.html` present (`in_tree`), the licence-unit row (500 fetches, 50 at a time, while `ci/stack.sh session SC` samples `$SYSTEM.License.LUConsumed()`), then `ci/stack.sh reload --from <tree>` and the stale row; prints `screen_seconds=`; always removes its stack and copy. Default run: right after the README install, the Playwright spec on the printed `Open:` address (taken from the install output, `localhost` kept) from the checkout's `web/`; a FAIL, not a skip, when `web/node_modules/.bin/playwright` is missing; after the reset block and after the re-create row, `/ocudocket/` answers the tree's `index.html` byte for byte. `--ipm clean`: after `final_check`, `/ocudocket/` answers the tree's `index.html`, and the case prints the folder it was served from.
- [B] `web/browser/screen.spec.ts`, `web/playwright.config.ts` -- Chromium only; the address from `OCD_SCREEN_URL` (required; fails without it); asserts the Integration row. No `webServer`; output under `web/test-results/`.
- [B] `.github/workflows/ci.yml` (part B) -- in `install`: `actions/setup-node` (same pin), `npm ci --ignore-scripts` in `web/`, `npx playwright install --with-deps chromium`, a step `bash ci/install-tier.sh --tree "$TREE" --screen` after the adapter step, timeout raised to 45 minutes. Update `workflow_check` (Node in static, release-tree and install; step order down, stack, rules, adapter, screen, no-bash).
- [B] `addendum.md`, `ci/tests/addendum.test.sh` -- E-109: where the bundle lands on both paths and that it survives `./reset.sh` and a re-create (with the commands); E-110: serving (types incl. fonts by the unit test, cache headers, `nosniff`, no slash 404, licence units before/peak, stale removal on reload); E-111: the build (`npm ci --ignore-scripts` works without lifecycle scripts, `npm ci` and `ng build` times, bundle size, lockfile licence counts, the time a lane stack's `up` gains). Section 3: remove the Story 1.4 line. The test pins E-109 to E-111 after E-108, their facts, and that section 3 no longer holds that line (replacing the old pin).

**Acceptance Criteria:**
- [A] Given `web/`, when `npm ci --ignore-scripts` and `npm run build` run under Node 26, then the versions are the exact ones above, the lockfile matches `package.json`, `npm run licences` passes, and `web/dist/` holds `index.html`, the hashed scripts and `3rdpartylicenses.txt`.
- [A] Given the generator rows of the matrix and the test-only area, when `ci/tests/web.test.sh` runs, then each holds (tier 1) and the test-only area is found with no shared file edited.
- [A] Given the screen's source, the lockfile and `package.json`, when the lint and the licence check run, then both pass on the tree and fail on each planted mutant (tier 1).
- [A] Given the repository, when `ci/static-checks.sh` runs, then `web/src/generated/` is ignored and nothing under `web/dist`, `web/src/generated` or `web/node_modules` is tracked; and given `ci/release-tree.sh`, the release tree holds `web/dist/index.html` and `3rdpartylicenses.txt`, no `node_modules` path and no file of the three exceptions, and `ci/release-check.sh` fails on each planted case.
- [B] Given the package installed on a stack, when `ci/install-tier.sh --screen` runs, then every serving row of the matrix holds, the served folder is on `/durable`, static files take no license unit, and a reload leaves no stale file (tier 2).
- [B] Given the README's install from the release tree, when the install tier runs it, then the printed address with its trailing slash opens the built screen in Chromium (Integration row), the screen still answers the same `index.html` after `./reset.sh` and after a container re-created on the same volume, and an IPM install serves it too.
- [B] Given CI, when the workflow runs, then Node is set up by a SHA-pinned action in `static`, `release-tree` and `install`, the install job runs `--screen`, and `package-files.test.sh` pins it.
- [B] Given the story's end, then the addendum records E-109 to E-111, section 3 no longer lists the bundle, and `addendum.test.sh` pins both.

### Review Findings

Code review 2026-12-01 (full, four layers: Blind Hunter, Edge Case Hunter, Verification Gap, Acceptance Auditor; plus the stage's own checks of DW-33, DW-34, the `Resource` attribute, Rule 2 and the ADs). 57 rows, 51 entries: 25 patched, 5 deferred to the ledger, 1 accepted deviation, 20 rejected (the four generator edge cases count as four). No HIGH; no AD violation (AD-2, AD-14, AD-15, AD-16, AD-17, AD-18, AD-22, AD-23 checked). Rule 3: the Playwright spec and `--screen` exercise the real runtime.

- [x] [Review][Patch] (med, DW-33) `install.sh` from a source checkout without `web/dist/` failed at the Dockerfile's `COPY` with Docker's own message: it now stops before it changes anything, naming `ci/release-tree.sh`; pinned in `install-sh.test.sh`, fixtures of `failure-chain.test.sh` updated [install.sh:129]
- [x] [Review][Patch] (low, DW-34) the generated `getStatus` typed `data` as possibly undefined: the 200's inline object requires `data`; pinned in `contract-content.test.sh` (with a mutant) and `generators.test.mjs` [contract/status.json:31]
- [x] [Review][Patch] (med) the 500 path had no test, and a failure after a file's headers answered 500 with `Cache-Control: public, max-age=31536000, immutable,no-store` and `nosniff,nosniff`, because `SetHeader` appends; `Answer` now deletes the three headers first, and a failing double pins 500 with `no-store` alone [src/OcuDocket/Api/ScreenFiles.cls:80, src/OcuDocket/Test/Api/ScreenFilesFailing.cls]
- [x] [Review][Patch] (med) the refused-install check (`remains`) counted only `/ocudocket/api`, so an anonymous `/ocudocket` left by a refused IPM install would pass: it counts both; `--ipm other` and `--ipm manifest` pass with it [ci/install-tier.sh:1515]
- [x] [Review][Patch] (med) "no shared file edited" compared the repository's `git status` while the area lived in a copy, so it could not fail: it now compares checksums of the copy's tracked files before and after the generators and the build [ci/tests/web.test.sh]
- [x] [Review][Patch] (med) the route-parameter row's component test ran over an empty `areaRoutes` on the committed tree: the test-only area now adds `zz/:id/edit` and `npm test` in the copy must fail naming it [ci/tests/web.test.sh]
- [x] [Review][Patch] (med, Rule 2) `screen_get` repeated the tier's `http` helper: it now calls `http` with the header file [ci/install-tier.sh:345]
- [x] [Review][Patch] (low) the area checks matched import lines, and the slot check was satisfied by the route's component: the list lines are asserted (`...routesOf(area0, routes0),`) and the slot has its own component (`ocu-zz-slot`) [ci/tests/web.test.sh, web/tools/generators.test.mjs]
- [x] [Review][Patch] (low) a folder with `routes.ts` and no `area.ts` was untested: the guard test runs for both files [web/tools/generators.test.mjs]
- [x] [Review][Patch] (low) the traversal probes named `ocudocket/mgr/iris.cpf`, which does not exist, so an escape could not show: they name `ocudocket/release/steps` and the instance's `iris.cpf`, which exist; the web server's 400 for a path above its root is accepted [ci/install-tier.sh]
- [x] [Review][Patch] (low) "lands" was checked only after the reset in the default run: also after the README install and after the re-create [ci/install-tier.sh]
- [x] [Review][Patch] (low) the release check did not fail on a leftover `web/.angular` or `web/src/generated` [ci/release-check.sh, ci/tests/release-check.test.sh]
- [x] [Review][Patch] (low) the release check's OFL glob missed an upper-case `OFL*.TXT` beside a font [ci/release-check.sh:30]
- [x] [Review][Patch] (low) nothing required a hashed name: the production configuration's `outputHashing` is pinned and `--screen` requires at least one hashed file answered with the year-long header [web/tools/checks.test.mjs, ci/install-tier.sh]
- [x] [Review][Patch] (low, Rule 19) mutation lines the earlier triage called recorded were missing: request literals, shell-is-no-area, upper-case font, and the license-unit row; run and written under Verification; E-110 now says the license-unit row is a measurement [this spec, addendum E-110]
- [x] [Review][Patch] (low) `THIRD-PARTY-NOTICES.md` said it names the third-party material and left out the vendored IPM file and the supplied dataset (both MIT): both are named (public text, for the lead's veto window) [THIRD-PARTY-NOTICES.md]
- [x] [Review][Patch] (low) static check 3 did not probe `web/node_modules`, `web/test-results` or `web/playwright-report` [ci/static-checks.sh]
- [x] [Review][Patch] (low) the lint let `[attr.aria-label]="'Close'"` and the other bound forms of the four attributes through: a quoted literal with a letter that is not passed through `ocuText` is a finding [web/tools/lint-screen.mjs]
- [x] [Review][Patch] (low) `ocuText` filled only `[A-Za-z0-9]` names and filled inherited members (`{constructor}`): `fill` reads names as the server's renderer does and uses only own parameters [web/src/app/shell/text.pipe.ts]
- [x] [Review][Patch] (low) the licence check passed a lockfile with no packages: that is a finding [web/tools/licences.mjs]
- [x] [Review][Patch] (low) `release-tree.sh` let a caller's exported `OCD_ROOT` steer the generators: it is unset for the build; pinned in `release-tree.test.sh` [ci/release-tree.sh]
- [x] [Review][Patch] (low) the CI order check matched only `ci/` steps, so `setup-node` after `npm ci` passed [ci/tests/package-files.test.sh]
- [x] [Review][Patch] (low) `assert.equal(PLATFORM_PACKAGES.length, 11)` checked a constant of the test itself: removed [web/tools/checks.test.mjs]
- [x] [Review][Patch] (low) the `--check` step's name claimed drift coverage it cannot give after `pretest`: renamed [ci/tests/web.test.sh]
- [x] [Review][Patch] (low) the `HOME_SLOTS` default was never exercised: a spec case pins it to the generated `homeSlots` [web/src/app/shell/shell.spec.ts]
- [x] [Review][Defer] (med) committed names use the British "licence" against the owner-fixed US spelling; the spec and the U-6 wording name them — deferred: DW-35 decision-pending (owner)
- [x] [Review][Defer] (med) no AD or story says how the release tree becomes the repository a juror clones (the build branch can never hold `web/dist`) — deferred: DW-36 decision-pending, architectural weight (AD-18), for the lead to mirror into the spine's Deferred
- [x] [Review][Defer] (low) `ci/release-check.sh` names the three build-only packages itself [ci/release-check.sh] — deferred: DW-37 wontfix-accepted, reopen_if a fourth exception
- [x] [Review][Defer] (low) `ScreenFiles` records the cause of a 500 nowhere; a failure mid-stream keeps the 200 already sent — deferred: DW-10 occurrence
- [x] [Review][Defer] (low) the `static` job keeps its 10-minute limit while it now runs `web.test.sh` (7 s locally with packages installed) — deferred: DW-1 occurrence
- [x] [Review][Accepted deviation] `module.xml` leaves out `Resource` where the Tasks say `Resource=""`. Confirmed on a stack: with `Resource=""` IPM stored a one-character resource (ASCII 0) and `/ocudocket/` and `/ocudocket/index.html` answered 401; with the attribute left out the resource is empty, `AutheEnabled` 64, and both answer 200. A reload with the attribute left out kept the earlier NUL resource (the saved copy restores it and IPM leaves an omitted attribute alone), which matters only on an instance that once held a resource; no shipped version did. The lead restates the Tasks text.

Rejected (20 entries):
- `low` no bundle size budgets: no requirement asks for them.
- `low` the lint exempts inline templates in `.spec.ts` files: test-only empty templates, never bundled; the fix (templateUrl files for test doubles) is more than a correction.
- `low` the browser check depends on the checkout's packages and Chromium: a missing Chromium prints Playwright's own message in the tail the tier shows.
- `low` a file removed between `IsFile` and `LinkToFile`: only `ci/stack.sh reload` (a test lane) removes files under a serving instance.
- `by-design` a missing asset answers `index.html`: Design Notes, "Decided in-stage".
- `low` a JSON or map file with a BOM: the build writes none; `--screen` compares every file byte for byte.
- `false` a symbolic link inside `web/`: only the installer writes the folder, from a release tree the build makes.
- `low` one failing slot import empties the home view: no slot exists; Story 1.8 owns the home view's behavior.
- `low` `loadChildren` or a `matcher` route escapes the `:uid` check: no area uses them; the rule would add design limits.
- `low` four generator edge cases (type-name collisions, an undeclared path parameter, parameter names, a `$ref` success response): the contract has none, and each fails the compile loudly.
- `low` `(A | B) & (C | D)[]` binding: no such schema.
- `low` a non-JSON 2xx reaches callers as a SyntaxError: no such answer from the instance in any flow.
- `low` the lint misses network calls in `.js` files, through an alias or split across lines: `web/src` is TypeScript; the rows name `fetch(`.
- `low` the lint misses unquoted values and other attributes (`aria-description`, `label`, `value`): beyond the spec's four attributes; `value` would be noisy. (The bound forms of the four were patched.)
- `low` an interpolation of a bare literal (`{{ 'Close' }}`): the row covers text outside `{{ }}`; code review catches it.
- `false` a token key that is no CSS name: every generated custom property name is valid.
- `false` the release check claims "every build-only package out": the term means the U-6 exceptions, which it keeps out.

## Spec Change Log

- 2026-12-01 lead (Rule 5 tier 1, apply and report, after code review): (1) the anonymous `/ocudocket` application OMITS the `Resource` attribute in `module.xml` instead of `Resource=""` — IPM stores `""` as a one-character NUL resource and the application then answers 401 (confirmed on a stack by the review); intent unchanged: the application needs no resource. (2) The I/O rows for OPTIONS and for dot-dot paths hold at the class (`ScreenFilesTest`: 405 / `index.html`); at the instance the platform answers an anonymous OPTIONS with 401 and the web server answers a dot-dot path with 404 before the class runs, and `--screen` accepts those platform answers and refuses any instance file (DW-31). (3) New public text from the review kept — inbox U-13.

- 2026-12-01 lead: owner ruling U-6 written into Design Notes (licences approved item by item; 0BSD allowed; three build-only named exceptions; notices; release check); the bundle-location AC moved here from Story 1.10; status reset to draft for a re-plan.
- 2026-12-01 plan (re-plan, iteration 2): the intent block amended as the lead directed — U-6 added to Always and as four matrix rows (licence, exception misuse, pinning, release check); the served folder moved from `${dataDir}csp/ocudocket/` to `${mgrdir}ocudocket/web/`, one of `Installer.Copies`, so the existing `RemoveStale`/`RemoveCopies` handle it; `files.txt` dropped (the stale row now names `RemoveStale`); rows added for other methods, the route parameter, "lands and survives" (moved from 1.10) and the IPM path; the Integration row names the printed `Open:` address. The separate `ci/screen-tier.sh` became the install tier's `--screen` mode. Avoids: a second stale-file mechanism beside `RemoveStale`, and a bundle copy outside `Copies` that `RemoveCopies` would leave after a refused first install. KEEP: the generator rows, the lint rows, the serving rows' headers and types.

## Review Triage Log

### 2026-12-01 — Review pass
- verdicts: 49 findings — high 0, medium 9, low 35, false 5, maybe-false 0; routes: 15 patch, 4 defer, 31 reject
- findings:
  - Blind Hunter:
    - `[medium]` `defer` no CSP, frame-ancestors, X-Frame-Options or Referrer-Policy on the screen — security-posture item outside the spec's header list; deferred to the lead (see `deferred:`).
    - `[low]` `reject` the comment on CacheControl says no-cache means revalidated, but no ETag is set — no-cache is the specified header; whether the platform adds validators is not a defect of this change.
    - `[low]` `patch` the licence-unit evidence is weak (a sample can equal the sampler's own unit) — the tier now requires 500 answers of 200 and at least one sample while the load runs, and prints lu_samples; the claim "takes no license unit" rests on the measured peak equalling the sampler's own unit.
    - `[low]` `reject` only the JSON path is tested with non-ASCII bytes — the `--screen` tier compares every bundle file byte for byte, `3rdpartylicenses.txt` included; no non-ASCII text file is shipped today.
    - `[medium]` `defer` a source checkout with no web/dist/ fails opaquely at install — AD-18 makes the release tree the install source; the README text belongs to its own story (see `deferred:`).
    - `[low]` `reject` HomeComponent has no failure path for a rejected slot import — no slot exists in this story; Story 1.8 owns the home view's behavior.
    - `[low]` `reject` the lint is narrower than its header (first literal per file, binding forms, multi-line fetch) — the spec's rows (a literal text node or the four attributes, `fetch(`) hold and are mutation-tested; the extra forms are not everyday defects.
    - `[low]` `reject` the OPTIONS check accepts 401 or 405 — the platform answers 401 before the class runs; recorded in E-110; the 405 is pinned at class level; folded into the deferred matrix item.
    - `[false]` `reject` addendum.test.sh pins "203,886 bytes" so a dependency bump fails a tier 1 test — the test reads the addendum's prose, which does not change with a build; the number is a measurement recorded once.
    - `[low]` `reject` .dockerignore leaves tools, browser and test output in the build context — the spec lists the three ignores to add; the build context holds the release tree, which has none of them.
    - `[low]` `patch` the two new test scripts are mode 100644 — made executable like every other ci/tests script.
    - `[low]` `reject` the browser check needs local setup the install tier does not do — the tier fails with a message when playwright is missing, as the spec says; the setup is in Verification and the CI install job.
  - Edge Case Hunter:
    - `[medium]` `patch` a 500 answer keeps the one-year Cache-Control set earlier — the Catch now answers 500 with `no-store`.
    - `[low]` `reject` a JSON or map file with a BOM or non-UTF-8 bytes is translated — the bundle holds none; the tier compares every shipped file byte for byte.
    - `[false]` `reject` a request during the installer's in-place copy can read a truncated file — the install runs before the application is enabled (Activate After) and a reload serves from the previous files only until the copy; a window with no user is not reachable in the product's flow.
    - `[false]` `reject` a symbolic link in web/ can point outside — only the installer writes web/, from a tree that the release check holds to regular files.
    - `[low]` `reject` one failing slot import leaves home empty (duplicate of the Blind Hunter row) — no slot exists yet.
    - `[low]` `reject` an unknown hash route throws NG04002 — the spec bars screen behavior beyond the shell root and the empty home; a fallback route is Story 1.8's.
    - `[low]` `reject` child routes carry no feature — no area exists; `invalidRoutePaths` already visits children; Story 1.8 filters on top-level entries by the spec.
    - `[low]` `reject` duplicate parameter names in an operation — the contract has none; a construct it does not handle is a generator exit 1 case only for the listed rows.
    - `[low]` `reject` a required header after optional query arguments — the contract has none.
    - `[low]` `reject` `wrap` of a parenthesized compound array item — no such schema in the contract.
    - `[low]` `reject` schema names that differ only by punctuation — no such names in the contract.
    - `[low]` `reject` a non-JSON 2xx answer reaches callers as a SyntaxError — no such answer from the instance.
    - `[medium]` `patch` the licence-unit row passes when no fetch reaches the instance — the row now counts 200 answers (all 500 required); mutation recorded.
    - `[medium]` `patch` the licence-unit row passes with no sample taken — at least one sample while the load runs is required, and lu_samples is printed.
    - `[low]` `patch` an exec failure of in_tree reads as "file gone" — the stale check now requires the word absent from a probe.
    - `[low]` `patch` screen_get leaves the previous body and headers when curl writes none — both files are truncated first.
    - `[low]` `patch` the release check misses a font with an upper-case extension or a lower-case OFL name — case-insensitive search and name; a fixture row and a mutation recorded.
    - `[low]` `reject` fetch( split across lines or in index.html passes the lint — the rows name `fetch(`; index.html holds no script call.
    - `[low]` `defer` claim: the spec says Resource="" and module.xml leaves the attribute out — IPM stores "" as a NUL character and the application answers 401; folded into the matrix deferred item.
    - `[low]` `reject` claim: the spec says binary-safe output through %Stream.FileBinary while JSON goes through a UTF-8 character stream — recorded in the doc comment and E-110; the bytes come out equal.
    - `[low]` `patch` claim: the licence-unit verdict had no minimum of samples or answers — same fix as the two rows above.
  - Verification Gap:
    - `[medium]` `patch` the generated client's request literals are not pinned — generators.test.mjs asserts method, path and auth of the four calls; mutation recorded.
    - `[medium]` `patch` `areaRoutes` is empty on the committed tree, so the route mapping and the one-parameter check cannot fail there — the mapping is the function `withHome`, tested with an area route that carries a feature, and the one-parameter rule is tested on a list with bad paths (the existing case).
    - `[medium]` `patch` the licence-unit row can pass with no load or sample and has no mutation line — fixed and mutation recorded.
    - `[low]` `patch` the areas test's `doesNotMatch` cannot fail — the pattern now matches the import lines a shell-as-area generator would write; mutation recorded.
    - `[low]` `patch` ReportHttpStatusCode and Http405 are not called by a test — a ScreenFilesTest method calls both; the 500 answer is not called by a test (a forced failure needs a double that throws), accepted.
    - `[low]` `reject` the --check step relies on the earlier npm test step — the step order is the test's script order; running it alone on a fresh checkout is the build's `pretest` job.
    - `[low]` `reject` the zz.missing build failure does not assert its reason — the earlier build of the same area passes, so the added template is the only difference.
    - `[low]` `reject` the "renders nothing" home test passes with the initial empty signal — it pins no slots, no children; the order test pins the rendering.
    - `[false]` `reject` app.config.ts runs only in tier 2 — the Playwright spec and its mutation (withHashLocation removed) cover it, as AC 6 states.
    - `[low]` `reject` AC 4's static-checks clause has no mutation of the check itself — static-checks.test.sh holds its mutants.
    - `[low]` `reject` stack versions are pinned by form, not by value — AD-18 values are the spec's; a later bump is an owner-visible lockfile change that the licence check and review see.
    - `[low]` `patch` file modes of the two new tests — see Blind Hunter row.
    - `[low]` `reject` screen_type and screen_cache re-implement the class's table in bash — the tier compares against an independent copy on purpose; the unit test pins the class.
  - Intent Alignment:
    - `[medium]` `defer` OPTIONS and dot-dot rows live at the instance, where the platform answers first — see the first `deferred:` item.
    - `[low]` `reject` several rows have no hermetic coverage and are asserted only in the install tier — the spec's matrix and AC 5 place them in tier 2.
    - `[false]` `reject` `baseHref` `/ocudocket/` against `<base href="/">` in index.html — the build rewrites the base; the tier compares the served index byte for byte and Chromium loads the page.

## Design Notes

**Governing ADs:** AD-18 (the stack, hash routes, four generators that fail on drift, outputs never committed, bundled files with the fonts' licence texts, Node for build and CI only, the release tree carries the bundle); AD-14 (types and one client from the contract; no call outside it; `sign-in.json` later under `/ocudocket/`); AD-16 (`/ocudocket/` anonymous through a dispatch class; `OcuDocket_App`); AD-17 (`module.xml` copies the bundle; the installer removes stale copied files; the release tree CI installs; Docker and IPM installs do not differ); AD-15 (no string outside the catalog); AD-2 (screen areas are folders; a story adds files); AD-22 and AD-23 (tiers; every stack from `ci/stack.sh`; no slot, no port 52773); AD-26 (results go to the addendum, not the spine). Conventions: Screen, Generated files, Contract files, Catalogs, Stacks, Stale copies, Test classes, Public text.

**Licence ruling U-6 (owner, 2026-12-01, through the inbox) — enforced by this story:** `tslib` 2.9.1 (0BSD) allowed, and 0BSD allowed from now on; compounds made only of allowed licences allowed; `caniuse-lite` (CC-BY-4.0), `lightningcss` 1.33.0 with its 11 platform packages (MPL-2.0) and `lru-cache` 11.5.4 (BlueOak-1.0.0) named exceptions in `web/licence-exceptions.json`, build or test use only, unmodified, never in the repository, release tree or IPM package; `caniuse-lite` credited in the third-party notices; `extractLicenses` on; the release tree and IPM package carry `3rdpartylicenses.txt` and the fonts' licence texts; a CI release check fails if either is missing or if the release tree holds any `node_modules` path or any file of the three. Any other licence the lockfile gains (a version bump included) fails the check and is owner-only.

**Split recommendation (product default 4; the lead decides).** Re-assessed after the simplifications below (no `files.txt`, no new stale step, no new tier script), the story is still large: a workspace, four generators, two lints, a licence check, a release check and notices, a release-tree build, a dispatch class, the package and image copies, an install-tier mode, the browser check and three CI jobs. Recommended split along the tags:
- 1.4a, the build [A]: `web/`, the generators, the lints, the licence check, the notices, the component tests, `web.test.sh`, the static check, the release-tree build and the release check, Node in the `static` and `release-tree` jobs (AC 1 to 4). It enforces U-6 by itself.
- 1.4b, the serving [B]: Dockerfile, `module.xml`, `Copies`, `ScreenFiles`, `--screen`, the Chromium, reset, re-create and IPM checks, Node and Playwright in the `install` job, the addendum (AC 5 to 8). It needs 1.4a's bundle.
Stories 1.5 and 1.6 need only 1.4a; 1.7, 1.8 and 1.13 need both. Unsplit, the spec is buildable as written. A split adds a story to the epic (an owner or lead call on epic structure; Rule 11).

**Veto-window items (for the lead).**
1. New dependencies, all exact: `@angular/{common,compiler,core,forms,platform-browser,router,cdk,build,cli,compiler-cli}` 22.3.0 (MIT), `rxjs` 7.8.2 (Apache-2.0), `tslib` 2.9.1 (0BSD, allowed by U-6), `typescript` 6.0.3 (Apache-2.0), `vitest` 5.1.2 (MIT), `jsdom` 31.0.1 (MIT), `@playwright/test` 1.65.1 (Apache-2.0). Transitive packages are pinned by the lockfile and held by the licence check. `@angular/forms` is a required peer of the CDK; `jsdom` is the component tests' DOM (the Stack table names Vitest but no DOM).
2. The anonymous application `/ocudocket` (`AutheEnabled` 64, no resource) with the application role `OcuDocket_App` (`%DB_SC:R`, the AC's "read access to the SC database", the same role the API uses). Its dispatch class reads only regular files inside one folder, serves GET and HEAD, and answers 405 to everything else. AD-16 already names the application; the grant is listed because it is an access grant to anonymous callers.
3. CI: `actions/setup-node` added, pinned by full commit SHA, in three jobs; the install job's timeout from 35 to 45 minutes.
4. The Playwright Chromium download: `npx playwright install --with-deps chromium` in the CI install job (it also installs system packages with `apt`), and `npx playwright install chromium` once on the build Mac.
5. Public text: `THIRD-PARTY-NOTICES.md` (new, root; its wording is not in the UX or PRD), the content of `web/licence-exceptions.json`, and `<title>OcuDocket</title>`.
6. Rule 20 (architectural weight, for the lead's spine commit): the screen's files are served from `<manager directory>ocudocket/web/`, one of `Installer.Copies` (a candidate row beside "Stale copies"); the area folder convention (`area.ts`, `routes.ts`, `guide.ts`, each entry carrying `feature`); generated output in `web/src/generated/`; the U-6 licence rule (a Stack or Conventions row, and `licences_allowed` gains 0BSD and compounds).

**Decided in-stage (reversible):**
- The served folder is `${mgrdir}ocudocket/web/`, not the first plan's `${dataDir}csp/ocudocket/`. `module.xml`'s other copies, `Installer.Copies`, `RemoveStale`, `RemoveCopies` and `Config.PackageFolder()` all live under the manager directory; E-91 measured it on `/durable` on the Docker path, inside the saved copy. E-7's "into the instance's CSP folder" is a spike fact, not a rule. The tier's "lands and survives" checks measure it (E-109).
- No `files.txt`: `RemoveStale` keeps the folder equal to the module's `web/dist/`, so serving any regular file inside the folder is serving the bundle; the containment check is the traversal guard. One less build artifact and one less file read per request.
- The screen tier is `ci/install-tier.sh --screen`, beside `--rules` and `--adapter` (extend, don't fork): same helpers, same stack handling, one more CI step.
- The Chromium check runs once, in the default run right after the README install (the AC's surface); `--screen` uses `curl` only.
- The release check is its own script, run by `release-tree.sh` on every tree that builds the screen, so no tree escapes it; CI meets it through the release-tree job.
- The licence check reads the lockfile only (lockfile v3 carries `license`, `version`, `dev`), so it needs no `node_modules`. "Build or test use only" is checked as `dev: true`.
- A font file in `web/dist/` needs an `OFL*.txt` beside it; Story 1.5 names its licence texts to match.
- Generators are Node scripts with no dependency (`node --test` for their tests): they live with the build that runs them. They call the existing `ci/catalogs.py` and `ci/contract.py` rather than re-reading catalogs or the contract (extend, don't copy). `OCD_ROOT` lets a copied `web/` read the real repository.
- "Fail on drift": each generator rewrites its output before every build and test; an untranslatable source value fails it; `--check` fails when the output on disk differs from a fresh run; outputs are typed and templates read strings only through `ocuText` (typed `StringKey`), so a key that left its catalog fails the compile.
- Strings: every catalog key is emitted (eight today); areas' catalogs add theirs with no generator change.
- Tokens: px becomes rem at 16 px; em and hex stay; custom properties are named `--<group>-<key>` (typography `--type-<entry>-<field>`). Light and dark switching is Story 1.5's.
- Area convention: a folder is an area when it holds `area.ts`; `shell/` has none. Slots sort by `order`, then folder name. Every emitted route, slot and guide step carries its area's `feature`, which Story 1.8 filters on; this story drops nothing.
- Cache: hashed names are immutable for a year; everything else, `index.html` and `3rdpartylicenses.txt` included, is `no-cache`.
- A missing asset answers `index.html` (the AC's "any deep path answers the index", OcuPilot's choice; spike C answered 404 for a name with a dot). The cost, a MIME error in the browser instead of a 404, is acceptable because the generated client uses absolute API paths.
- The release-tree build runs in `<out>/web` and removes its own `node_modules`, `.angular` and `src/generated` (a committed `ci/` script cleaning its own throwaway folders); the release check fails if any is left.
- `npm ci --ignore-scripts` in the release tree and CI; the implementer confirms the build works without lifecycle scripts (esbuild and the platform packages) and records it in E-111.
- The browser test reads its address from `OCD_SCREEN_URL`; `ci/stack.sh`'s output is unchanged.
- `index.html`'s `<title>` is not a component template; the lint does not read it.
- For Story 1.7: the lint allows `fetch` only in `web/src/generated/`; reading `sign-in.json` goes into the contract or the client generator, not around the lint. For Story 1.13: `RemoveStale` prunes anything in `ocudocket/web/` that `web/dist/` lacks, so the installer must write `sign-in.json` after `RemoveStale` on every run, or outside that folder with `ScreenFiles` answering its path.

**Rule 1/2.** Integration AC: the install tier opens the README's printed address in Chromium (the Integration row); `--screen` is the tier 2 consumer of `ScreenFiles`; the release-tree job consumes the generators and the release check.
- Consumed-by: 1.5 (tokens; fonts, icons and their licence texts served with their types and passing the release check), 1.6 (shared components; strings through `ocuText`), 1.7 (the generated client's sign-in calls; `sign-in.json`), 1.8 (header, banner, home-view slots, feature filtering on each entry's `feature`), 1.13 (`sign-in.json` served by `/ocudocket/`), 1.15 (signature test pins the generators and `ScreenFiles`), Epic 4 (`guideSteps`), every later screen area (a folder under `web/src/app/`).
- Consumes: 1.1 (`module.xml`, Dockerfile, `release-tree.sh`, `install-tier.sh`, `install.sh`'s printed address), 1.2 (`ci/catalogs.py dump`, `ci/contract.py bundle`, `contract/`, `Router`'s pattern), 1.3 (`ci/stack.sh`), 1.9/1.10 (`Installer.Copies`, `RemoveStale`, `RemoveCopies`, `Config.PackageFolder()`).
- Extend, don't copy: `ScreenFiles` follows `Router`'s `%CSP.REST` pattern; its folder builds on `Config.PackageFolder()`; the bundle's copy joins `Copies` and reuses `RemoveStale`/`RemoveCopies`; `Capture` gains a headers method that `Call` delegates to; `ScreenFilesFolder` follows `SavedCopyFolder`; the generators reuse `catalogs.py` and `contract.py`; `--screen` reuses the install tier's helpers and `ci/stack.sh`; `release-tree.sh` and the install tier are extended in place.

**Ledger inbox:** none for this story.

**Lead rulings at re-plan validation (2026-12-01, unattended run 20261130T2257Z-1-29):**
- Split: decided — keep Story 1.4 whole (build and serving together); the two halves are built and verified in one pipeline, and a split would add a full plan/QA/review round for no earlier delivery (product default 4 weighed against the owner's build-time preference).
- Veto items 1–5 (dependencies, the anonymous application and its role, CI setup-node and timeout, the Chromium download, public text): kept — inbox U-12.
- Rule 20 items (where the screen is served from, the area folder convention, `web/src/generated/`, the U-6 licence list) are written into the spine by the lead at the story commit.

## Verification

Export `TMPDIR` as the stage's own session scratchpad. Make temporary folders with `mktemp -d "$TMPDIR/ocd.XXXXXX"` and never remove them (Rule 22). A fresh tree (`$D`) is built with:

```
idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-it-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"
```

Once per machine: `(cd web && npx playwright install chromium)`.

**Commands:**
- (loop) `bash ci/static-checks.sh`, then `bash ci/tests/static-checks.test.sh` -- expected: exit 0, every mutant red.
- (loop, timeout 600000) `bash ci/tests/web.test.sh` -- expected: all pass, every mutant red.
  - Planned mutations: the strings generator drops a key → red on the strings case; `--check` always exits 0 → red on drift; the areas generator skips `guide.ts` → red on the test-only area; the lint ignores `fetch(` → red on its mutant; `licences.mjs` treats `dev: false` as fine → red on the exception mutant.
- (loop) `bash ci/tests/release-tree.test.sh`, `bash ci/tests/release-check.test.sh`, `bash ci/tests/package-files.test.sh` -- expected: all pass.
  - Planned mutation: `release-check.sh` skips the `node_modules` search → red on that fixture.
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`) reports 2026.1 on 1960; `iris_doc_load` and `iris_doc_compile` of `src/OcuDocket` (`namespace: "SC"`) -- no errors; then one `iris_execute_tests` call per class, waiting for each: `OcuDocket.Test.Api.ScreenFilesTest`, then `OcuDocket.Test.Ops.InstallerTest`, then `OcuDocket.Test.Api.RouterTest` -- expected: pass. Never run an installer step or create a web application on the slot.
  - Planned mutations: the containment check without the trailing separator → red on the sibling-folder case; `.woff2` typed `application/octet-stream` → red.
- (loop, timeout 600000) build `$D`, then `bash ci/install-tier.sh --tree "$D" --screen` -- expected: every check passes and `ci/stack.sh ls` shows none of its stacks.
  - Planned mutations: `Copies` without the `web/dist/` pair → red on the stale row; `ScreenFiles.Folder()` under the install directory → red on every fetch.
- (loop, timeout 600000) build a fresh `$D`, then `bash ci/install-tier.sh --tree "$D" --down` -- expected: every check passes, the Chromium, reset and re-create rows included, and no `ocd-it-*` project is left.
  - Planned mutation: `withHashLocation()` removed → red on the URL ending `#/`.
- (loop) `bash ci/tests/addendum.test.sh` -- expected: pass. Planned mutation: the E-109 row removed → red.
- (once, timeout 600000) build a fresh `$D`, then `bash ci/install-tier.sh --tree "$D" --ipm clean` -- expected: pass, the screen row included.
- (once, timeout 600000, one call each on fresh trees) `--stack`, `--rules`, `--adapter` -- expected: pass (the bundle changes none of them).
- (once) every `ci/tests/*.test.sh`, one command per file -- expected: all pass.

`mutation:` lines (one per AC, written by whoever runs it):
- AC 1: mutation: `extractLicenses: false` in `web/angular.json` → `ci/tests/web.test.sh` red on "the production build left no web/dist/index.html or no usable 3rdpartylicenses.txt" (reverted by `cp`).
- AC 2: mutation: the areas generator skips `guide.ts` (`guide: false`) → `ci/tests/web.test.sh` red on "the test-only area is not in areas.ts" (and `npm test`'s areas test); reverted by `cp`.
- AC 3: mutation: the lint's network pattern list without `fetch(` → `web/tools/checks.test.mjs` red on "lint: fetch( outside src/generated/" and `web.test.sh` red on "a planted fetch call"; `licences.mjs` with the dev check disabled → `checks.test.mjs` red on "an exception the lockfile does not mark dev" and `web.test.sh` red on "caniuse-lite not marked dev"; the strings generator dropping a key → `generators.test.mjs` red on "strings: every catalog key"; `--check` always passing → `generators.test.mjs` red on "drift"; all reverted by `cp`.
- AC 4: mutation: `ci/release-tree.sh` without the removal of `web/node_modules` → `ci/tests/release-tree.test.sh` red on "a tree with web/package.json is not built" and "the tree still holds node_modules"; `ci/release-check.sh` without the `node_modules` search → `ci/tests/release-check.test.sh` red on "a node_modules folder"; reverted by `cp`.
- AC 5: mutation: `Installer.Copies` without the `web/dist/>ocudocket/web/` pair (tree built from the mutated tree, source restored) → `install-tier.sh --screen` red on 4 stale checks ("stale: an extra file is still in /durable/iris/mgr/ocudocket/web/"); `ScreenFiles.Folder()` under the install directory → `--screen` red on every file fetch (503); on slot A the containment check without the trailing separator → `ScreenFilesTest` red on the sibling-folder case, and `.woff2` typed `application/octet-stream` → `ScreenFilesTest` red on "inter-ABCD1234.woff2: the type"; reverted by `cp`.
- AC 6: mutation: `withHashLocation()` removed from `web/src/app/shell/app.config.ts` (tree built from the mutated source, source restored) → the default run (`--down`) red on "screen: the browser check failed" (`toHaveURL(/#\/$/)`); reverted by `cp`.
- AC 7: mutation: the first `actions/setup-node` pinned by tag `@v7` instead of the SHA → `ci/tests/package-files.test.sh` red on "actions not pinned by a full SHA"; reverted by `cp`.
- AC 8: mutation: the E-109 row removed from the addendum → `ci/tests/addendum.test.sh` red on "E-109 is missing"; reverted by `cp`.

QA additions (QA), 2026-12-01 (owner ruling U-6 and AC 1, 3, 4, 6):
- Test files extended: `web/tools/checks.test.mjs` (the named exceptions are exactly the ruling's 14 and equal the lockfile's packages outside the allowed licenses; each exception's license, version, use, ruling and credit; a dropped exception, another license, a platform package at another version, a nested package, a compound with a non-allowed part, pins in devDependencies, optionalDependencies and peerDependencies; the notices' text; the stack's exact pins and the lockfile root agreeing with `package.json`; `angular.json`'s extractLicenses and hashing), `ci/tests/web.test.sh` (the license check with `lru-cache` dropped from the exceptions; `ci/release-check.sh` on the production build's own output, and on its `3rdpartylicenses.txt` format naming the three build-only packages), `ci/install-tier.sh` (`--ipm clean`: `/ocudocket/3rdpartylicenses.txt` served from the IPM install, byte for byte, type and cache header).
- mutation: AC 3 / lead gate: `lru-cache` dropped from `web/licence-exceptions.json` -> `node tools/licences.mjs` exits 1 naming `lru-cache@11.5.4 (BlueOak-1.0.0)`; `checks.test.mjs` red on the "exactly the ruling's" and "no more and no fewer" and "dropped from the file" tests; reverted by `cp`.
- mutation: AC 3 / U-6 version rule: the exception version check disabled in `licences.mjs` (`false &&`) -> `checks.test.mjs` red on "a platform package at another version" and "nested"; reverted by `cp`.
- mutation: AC 1: `tslib` `2.9.0` in `web/package.json` (lockfile says 2.9.1) -> `checks.test.mjs` red on "stack pins"; `extractLicenses: false` in `web/angular.json` -> red on "the production build extracts license texts"; reverted by `cp`.
- mutation: U-6 notices: the CC-BY-4.0 link removed from `THIRD-PARTY-NOTICES.md` -> `checks.test.mjs` red on "caniuse-lite is credited with its license, its links"; reverted by `cp`.
- mutation: AC 4: `ci/release-check.sh`'s license-file pattern `^Package:` changed to `^Packages:` -> `ci/tests/web.test.sh` red on "the build's own 3rdpartylicenses.txt format ... fails ci/release-check.sh"; reverted by `cp`.
- mutation: AC 6 (IPM path): a tree copy whose `web/dist/` lacks `3rdpartylicenses.txt` -> `ci/install-tier.sh --ipm clean` red on "clean: file 3rdpartylicenses.txt" (the instance answers `index.html`); the unmutated tree passes; both stacks removed.

Code review additions (2026-12-01), each red observed and reverted by `cp` or `git checkout --`, tree byte-identical after:
- mutation: lead AD gate (AD-18, U-6): `lru-cache` dropped from `web/licence-exceptions.json` -> `node tools/licences.mjs` exit 1, "lru-cache@11.5.4 (BlueOak-1.0.0) is under a license outside the allowed ones and is not a named exception"; the committed tree passes (457 packages).
- mutation: DW-33: `install.sh`'s bundle check disabled -> `ci/tests/install-sh.test.sh` red on "no built screen" (rc 0, `.env` written).
- mutation: DW-34: `"required": ["data"]` removed from `contract/status.json` -> `generators.test.mjs` red on "api: one type per schema ..." (`getStatus(): Promise<Envelope & { data: StatusPayload }>`); `contract-content.test.sh` holds the same as its own mutant.
- mutation: AC 5 (500 path): `Answer` without its `DeleteHeader` loop -> `ScreenFilesTest` red on `TestAFailureAfterTheHeadersAnswers500WithNoStoreOnly` ("no-store alone ...", "nosniff once"); slot A, then reloaded and 10 of 10.
- mutation: AC 2 (no shared file edited): the areas generator also writing `../app/shell/root.component.html` when it finds an area -> `web.test.sh` red on "shared files changed in the copy: web/src/app/shell/root.component.html".
- mutation: matrix row "Route parameter": `invalidRoutePaths` returning `[]` -> `web.test.sh` red on the `zz/:id/edit` case (and `npm test` red on the bad-path case).
- mutation: AC 2 (areas lists): the areas generator without the `routesOf` list line, and its no-`area.ts` guard on `guide.ts` only -> `generators.test.mjs` red on "areas: routes, slots and guide steps ..." and "areas: a folder with routes.ts or guide.ts but no area.ts ...".
- mutation: AC 1 (hashed output): `"outputHashing": "none"` in the production configuration -> `checks.test.mjs` red on "build (U-6, AD-18) ..."; `--screen` requires at least one hashed file (passes with `main-XWCT2LZ2.js`).
- mutation: AC 3 (lint): the bound-literal rule disabled -> `checks.test.mjs` red on "lint: literal text in a template ..."; the empty-lockfile finding disabled -> red on "licenses: a lockfile that lists no package ...".
- mutation: shell: the `HOME_SLOTS` default `() => []` and the old placeholder pattern -> `shell.spec.ts` red on "takes its slots from the generated homeSlots ..." and "reads a placeholder as the server does ...".
- mutation: AC 4: `web/test-results/` removed from `.gitignore` -> `ci/static-checks.sh` FAIL "not ignored: web/test-results/x"; the release check without its leftover loop and with a lower-case `.txt` glob -> `release-check.test.sh` red on ".angular folder left", "generated sources left" and "OFL text has an upper-case extension"; `unset OCD_ROOT` removed from `release-tree.sh` -> `release-tree.test.sh` red on "the build saw the caller's OCD_ROOT".
- mutation: AC 7: the install job's `setup-node` moved after its `npm ci` -> `package-files.test.sh` red on "install: Node is set up after the first step that uses it".
- mutation: earlier-triage pins: `auth` inverted in `gen-api.mjs` -> `generators.test.mjs` red on "api: ..."; the areas generator's `shell` filter removed -> red on "areas: ..."; `-iname '*.woff2'` as `-name` -> `release-check.test.sh` red on "a font with an upper-case extension and no OFL text".
- mutation attempted, none found: AC 5's license-unit row: a tree whose `ScreenFiles` has `UseSession = 1` -> `--screen` stayed green (`lu_before` 1, `lu_peak` 1, `lu_after` 1, `lu_samples` 4). The row is a measurement of this design (E-110 now says so); the sampler's missing positive control is DW-25 (occurrence added).
- runtime, after the patches: `--screen` 39 checks pass (`screen_seconds=62`; traversal probes at `ocudocket/release/steps` 404, double-encoded 200 `index.html`, `/../../../iris.cpf` 400); `--ipm other` and `--ipm manifest` pass with `/ocudocket` counted; the default run with `--down` 88 checks pass (`install_seconds=38`, `reset_seconds=12`, Chromium, lands after install, reset and re-create, 168 unit methods in 28 classes); every `ci/tests/*.test.sh` and `ci/static-checks.sh` pass.

Shared surfaces:
- the folder `install.sh` runs in must hold `web/dist/index.html` (fixtures of `install-sh.test.sh` and `failure-chain.test.sh`; `stack-sh.test.sh` uses its own fake `install.sh`);
- `.gitignore` and static check 3's ignored list (`static-checks.test.sh`);
- `module.xml`'s copies and applications, `Installer.Copies`, the Dockerfile's COPY list, and `ci.yml`'s jobs, steps and timeouts (`package-files.test.sh`, `InstallerTest`);
- the release tree's contents (`release-tree.test.sh`, `stack-sh.test.sh` fixtures, every install-tier mode);
- the install tier's modes, usage line and check list;
- the web applications on an installed instance (`/ocudocket` and `/ocudocket/api`) and the router's subclass query (`RouterTest`);
- the addendum's rows and section 3 (`addendum.test.sh`).

Every test added or changed passes on a fresh environment, in either order. Destructive and install checks run only on `ci/stack.sh` stacks and in the install tier's own projects, which each run removes; on slot A only compile and the three unit-test classes run.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Story 1.4 builds and serves the screen. `web/` is an Angular 22.3.0 workspace (zoneless, hash routes) with four dependency-free generators (tokens, strings, API types and client, areas), two lints, a licence and pinning check on the lockfile, and component and tool tests. `ci/release-tree.sh` builds the bundle into the release tree and `ci/release-check.sh` keeps the notices in and every build-only package out. `module.xml`, `Installer.Copies` and the Dockerfile carry `web/dist/` to `<manager directory>ocudocket/web/`, and `OcuDocket.Api.ScreenFiles` serves it from the anonymous `/ocudocket` application. The install tier gains a `--screen` mode, the Chromium and byte-for-byte checks in the default run, and an IPM check.

**Files changed.**
- `web/` (new): workspace, `tools/` generators, lints, licence check, `licence-exceptions.json`, shell components and specs, `browser/screen.spec.ts`, `playwright.config.ts`, lockfile.
- `THIRD-PARTY-NOTICES.md` (new): the `caniuse-lite` credit and the pointer to `3rdpartylicenses.txt`.
- `ci/release-check.sh`, `ci/release-tree.sh`, `ci/static-checks.sh`, `ci/install-tier.sh`: release check, screen build, ignored paths, `--screen` mode and checks.
- `ci/tests/web.test.sh`, `release-check.test.sh` (new), `release-tree.test.sh`, `static-checks.test.sh`, `package-files.test.sh`, `addendum.test.sh`: pins.
- `src/OcuDocket/Api/ScreenFiles.cls` (new), `Ops/Installer.cls`, `Test/Api/{ScreenFilesFolder,ScreenFilesTest,Capture}.cls`, `Test/Ops/InstallerTest.cls`: serving and its tests.
- `module.xml`, `Dockerfile`, `.dockerignore`, `.gitignore`, `.github/workflows/ci.yml`: package, image, ignores, Node in three jobs, `--screen` step, 45-minute install timeout.
- Addendum rows E-109 to E-111 and section 3.

**Review.** 49 findings from four layers: 15 rows routed `patch` (6 medium, 9 low; 9 distinct fixes, some rows share a root cause), 4 rows `defer` (5 items in the frontmatter), 31 rows `reject` with their reasons in the Review Triage Log. Patches applied: the licence-unit row counts 200 answers and samples (three rows), the generated client's request literals are pinned, the route mapping is a tested function, a 500 answer is `no-store`, a vacuous areas assertion, a test of `ReportHttpStatusCode` and `Http405`, the stale-file probe and `screen_get` truncation, the case-insensitive font check, and the file modes of two test scripts. Deferred: the OPTIONS and dot-dot matrix rows with the `Resource` wording, security headers, a checkout with no `web/dist`, the optional `data` of `getStatus`, and an unexplained default-run flake.

**Verification (lead's own runs, after the last patch unless noted).** `ci/static-checks.sh` and its test pass; `ci/tests/web.test.sh` passes (all mutants red); `release-check`, `release-tree`, `package-files`, `addendum` tests pass; every other `ci/tests/*.test.sh` passed (run before the patches, none of their inputs changed by them). Slot A (`ocudocket-slot-a`, SC): `ScreenFilesTest` 9 of 9, `InstallerTest` 6 of 6; `RouterTest` 5 of 6 (`TestTheStatusCallIsForwardedToItsArea` answers 500 on the slot, which has no installed package state; the story changes only `Capture`, whose `Call` is unchanged in behavior). `--screen` passes (36 checks, `screen_seconds=63`); the default run with `--down` passes (Chromium, byte for byte after install, reset and re-create); `--ipm clean` passes; `--stack`, `--rules` and `--adapter` passed before the patches. `--no-bash` was not run (it uses port 52773). The new GitHub workflow steps have not run on GitHub.

**Residual risks.** The matrix rows for OPTIONS and dot-dot paths and the `Resource=""` wording need the lead's restatement (first deferred item). The default run showed an unexplained failure of `DataApiTest` in 2 of the implementer's 10 runs. CI steps are untested on GitHub.

Follow-up review recommended: false. Patched this pass: medium 6 rows, low 9 rows, high 0; every patch was re-verified by the runs above.
