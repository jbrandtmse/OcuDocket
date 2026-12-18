---
title: "Story 2.4: Write the step 1 calls into the contract, with the warning's part of the shared shape"
type: 'feature'
created: '2026-12-03'
status: 'done'
baseline_revision: 'f54fcb1bcc3391d7c2bdfe6cade727d02167950f'
baseline_commit: 'f54fcb1bcc3391d7c2bdfe6cade727d02167950f'
review_loop_iteration: 0
followup_review_recommended: false
context: []
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** The four task lanes (Epics 4, 6, 7) and the screen cannot build step 1 side by side until the `kpis`, `lots/next-expiring` and `humidity` calls are agreed in `contract/` (AD-14: a call is in the contract before either side builds it). The step 1 engine's public functions are also not pinned as seams yet (DW-99).

**Approach:** Add three OpenAPI 3.1 area files, the new error codes, one names catalog, and three `Step 1` area classes whose routes match the contract and answer a listed code (`not-built`) until a task epic fills them. Regenerate the screen's API types, pin the engine and contract seams in `ci/seams.txt`, and prove the step switch and the bare 401 at tier 2 on a throwaway stack.

## Boundaries & Constraints

**Always:** Follow `contract/status.json` as the template. Every path is under `/v1/<file stem>`, and each operation has an `operationId`, `x-codeSamples` (HTTP Basic, `curl -s -u sam:ocudocket`, one command), a 200 response of `allOf[Envelope, {data}]`, a `401` response referencing `common.json#/components/responses/Unauthorized`, and a `default` response referencing `#/components/responses/Error`. Paths are kebab-case and fields camelCase. Dates are `{"type":"string","format":"date"}` and instants are `common.json#/components/schemas/Instant`. Units and counts are `integer`. Money and shares are `Figure` (`value` is a decimal string). Every object schema has `additionalProperties: false` and lists its `required` fields. A nullable value is `oneOf[X, {"type":"null"}]`. Use only the keywords `ci/contract.py validate` knows (no `minimum`, `maxLength` and so on). Mirror Story 2.10's engine names (`asOf`, `minimumDays`, `cutoff`, `skipped.{expired,tooSoon,empty}`, `skippedLots[{uid,units,expiry,reason}]`) except where the Design Notes say otherwise. New codes go in `codes.json`, `ErrorWriter` XData `Codes` and `OcuDocket.Text.Common` (`common.error.<code>`) together. Areas reach no engine and no product class. Every test added or changed passes on a fresh environment, in either order. Tier 2 and step-switch checks run on a `ci/stack.sh` stack this session starts and tears down, never slot A.

**Never:** Fill a route (no figure, no engine call, no parameter validation: that is Epics 4, 6 and 7). Put a shared schema in `common.json`, whose schema list is pinned. Edit `release/steps`, `demo/**`, the Epic 18 worktree, `prd.md`, `epics.md` or the README parts (the README's call example is Story 6.1's). Copy a figure, uid or part id from `expected/` into a contract file, test or source file. Write public text beyond the strings listed under Design Notes item 9.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Step 1 on, signed in | each of the 6 routes (`GET /v1/kpis`, `/v1/kpis/task-checks`, `/v1/lots/next-expiring?part=X`, `/v1/lots/next-expiring/task-check`, `/v1/humidity`, `/v1/humidity/task-check`) | 501, body `{code:"not-built", message}` that `ci/contract.py validate <file> <operationId> default` accepts | never a raw error, never a figure |
| Step 1 on, status | `GET /v1/status` signed in | `features` holds `humidity`, `kpis`, `lots/next-expiring` | none |
| Step 1 off (release default `0`) | same 6 routes signed in; status | each answers 404 `not-found`; `features` holds none of the three | none |
| No sign-in, either step state | same 6 routes, no credentials | 401 with an empty body (the platform's bare 401) | none |
| Wrong method | `POST /v1/kpis` signed in, step 1 on | 404 `not-found` (Area.Http405) | none |
| Contract sample answers (tier 1, synthetic values) | found answer; none answer (`lot: null`); `reason: "tooSoon"`; `units: "10"`; a skipped lot carrying `part` | first two validate; the last three are refused | `validate` exit 1 |

</intent-contract>

## Code Map

- `contract/status.json` -- template for an area file (paths `/v1/status`, `x-codeSamples` shape, 200/401/default responses).
- `contract/common.json` -- `Envelope`, `Error`, `Figure` {text, value}, `Instant`, `responses/Unauthorized` and `Error`. Read-only: `ci/tests/contract-content.test.sh:79` pins its schema list.
- `contract/codes.json` -- `oneOf` of {const, description, x-http-status}. `ci/contract.py:194-211` requires that it equals `ErrorWriter` XData `Codes`.
- `ci/contract.py` -- `check` (`:113-175`: `/v1/<stem>` paths, kebab, camelCase, unique operationIds, Envelope on 2xx, 401 and default), `bundle` (`:262`: cross-file `$ref`s become internal, and a component name defined twice with different content fails), `validate` (`:363-372`: the allowed keywords; `oneOf` must hold exactly one branch).
- `src/OcuDocket/Api/Area.cls` -- base class: `Prefix`, `Step`, `Reply`, `Resolve` (longest whole-segment prefix, so `lots/next-expiring` works), `Http405`. `Subclasses.Found` filters by `Config.IsOn(Step)`, which drives `Prefixes()` and the status features. Epic 1 owned; this story adds one method (Tasks).
- `src/OcuDocket/Api/Status.cls` -- sibling area (UrlMap shape, `Step`).
- `src/OcuDocket/Api/Router.cls:25-47` -- catches a `CodedError` and calls `ErrorWriter.Write(code)`. Unchanged.
- `src/OcuDocket/Api/ErrorWriter.cls:7-15,43` -- XData `Codes`. The status line `$Case` knows only 404, 409 and 500; any other status is sent as 500.
- `src/OcuDocket/Text/Common.cls` -- `common.error.<code>` entries. They must live here: the renderer finds a catalog by key prefix (`Renderer.cls:55`).
- `src/OcuDocket/Text/Catalog.cls`, `ci/catalogs.py` -- catalog rules: one kebab Prefix, keys exactly `<prefix>.<thing>.<part>`, no banned words. "dashboard" needs `{"text":…, "allow":["dashboard"]}` (`:156-164`).
- `ci/steps.py` -- a non-abstract Area or Catalog subclass must declare `Step` from `Config.StepNames`.
- `ci/signature.py:225-284` (`SEAMS` table; `Py`, `Required`, `Members`, `Lines` extractors), `ci/seams.txt` (must equal `signature.py print` byte for byte), `ci/tests/signature.test.sh:65` (pins `31 seams`, with one mutant per seam).
- `python/ocudocket/engine/{stock,deliveries,weather,figures}.py`, `python/ocudocket_io/expected.py:115` `def check(found, worked)` -- the functions DW-99 pins (exact `def` lines: Story 2.4 investigation; `stock.py:183` is the `return {"lot": …}` line holding the answer's keys).
- `python/tests/test_reference_figures.py:52-83` -- the stated-figure scan. It covers `.py` and `.cls` only, not `contract/`.
- `web/tools/gen-api.mjs` (`SCHEMA_KEYS`/`ANNOTATIONS` at `:11-12`; refs must be internal, so it reads the bundle), `web/tools/generate.mjs --check` (drift), `web/tools/generators.test.mjs:147` (pins exactly 4 client methods). `web/src/generated/` is gitignored, and `web/node_modules` is present.
- `ci/tier2/status.test.sh` -- tier 2 script pattern: `OCD_TIER_STACK`/`OCD_TIER_URL`/`OCD_TIER_ROOT`, sessions through `ci/stack.sh session … SC`, `curl -u sam:ocudocket`, `ci/contract.py validate`, a restore trap. The bare-401 assertion precedent is `ci/install-tier/default.sh:153-154` (`[ "$code" = 401 ] && [ ! -s body ]`).
- `src/OcuDocket/Test/Api/AreaTest.cls:170-179` -- saves, sets and restores `^OcuDocket.Config("steps")` to switch steps in a test.
- `ci/tests/contract-content.test.sh:127` (codes pinned exactly), `src/OcuDocket/Test/Api/ErrorWriterTest.cls:45` (code list) -- shared surfaces to update.
- Story 2.10 answer (engine): `lot {uid, part, units: Decimal, expiry} | None`, `asOf`, `minimumDays`, `cutoff`, `skipped {expired, tooSoon, empty}`, `skippedLots [{uid, units: Decimal, expiry, reason: expired|tooSoon|empty}]` sorted by expiry, whole expiry text, uid. Story 2.3 shapes: `OcuHumidPeriod` head `uid, kind, subject, state, issueUid, listedAt` plus `cause, source, start, hours, highest, dataTime`. Sources are `weather-source` and `recorded-sample`.

## Tasks & Acceptance

**Execution:**
- `contract/kpis.json` -- NEW. `GET /v1/kpis` (`listKpis`, data `Kpi[]`) and `GET /v1/kpis/task-checks` (`listKpiTaskChecks`, data `TaskCheck[]`). Declares `Kpi`, `KpiRow`, `KpiDefinition`, `TaskCheck`, `TaskCheckRow`, `TaskValue` (Design Notes item 3).
- `contract/lots.json` -- NEW. `GET /v1/lots/next-expiring` (`getNextExpiringLot`, query `part` required, `asOf` date optional, `minimumDays` integer optional; data `NextExpiringLot`) and `GET /v1/lots/next-expiring/task-check` (`getNextExpiringTaskCheck`, data `TaskCheck` by `$ref` to `kpis.json`). Declares `NextExpiringLot`, `Lot`, `SkippedLot`, `SkippedCounts`. The example names a part of the supplied dataset that no `expected/` file names.
- `contract/humidity.json` -- NEW. `GET /v1/humidity` (`getHumidity`, data `Humidity`) and `GET /v1/humidity/task-check` (`getHumidityTaskCheck`, data `HumidityTaskCheck`). Declares `Humidity`, `Reading`, `Warning`, `Fact`, `SoftGoods`, `SoftGoodsGroup`, `TwoCounts` (the one declaration of the two-counts block; `kpis.json` `KpiRow.counts` refers to it), `HumidityTaskCheck`, `HumidityRule`.
- `contract/codes.json`, `src/OcuDocket/Api/ErrorWriter.cls`, `src/OcuDocket/Text/Common.cls` -- add `unknown-part` 404, `invalid-date` 400, `invalid-minimum-days` 400 and `not-built` 501, each with a description, an XData `Codes` entry and a `common.error.<code>` entry (text in Design Notes item 9). Extend the status-line `$Case` with `400: "400 Bad Request"` and `501: "501 Not Implemented"`.
- `src/OcuDocket/Api/Area.cls` -- add `ClassMethod NotBuilt() As %Status`, which throws `CodedError("not-built")`, documented as the answer of a route the contract lists before a task epic fills it.
- `src/OcuDocket/Api/Kpi.cls`, `Lots.cls`, `Humidity.cls` -- NEW. Extend `OcuDocket.Api.Area`. `Prefix` is `kpis`, `lots/next-expiring` and `humidity`; `Step = "1"`. The UrlMap holds exactly the contract's paths for the prefix (`/`, plus `/task-checks` or `/task-check`), `Method="GET"`, `Call="NotBuilt"`. Each class carries no other method.
- `src/OcuDocket/Text/Calls.cls` -- NEW catalog: `Prefix = "calls"`, `Step = "1"`, with the entries of Design Notes item 8.
- `ci/signature.py`, `ci/seams.txt` -- DW-99. Add seam `engine`: `Py(...)` rows for every public function of `stock.py` (`inventory_lots`, `unit_prices`, `cutoff`, `can_ship`, `stock_on_hand`, `expired_stock`, `expiring_within`, `shippable_stock`, `share`, `next_expiring_lot`), `deliveries.py` (all seven), `weather.py` (`humid_periods`) and `figures.py` (`figures`, `worked`, `OWNER`, `STEP`), plus `Lines(r'^\s*return \{"lot": ')` on `stock.py`, which pins the answer's keys including `cutoff` and `skippedLots`. Add `"check"` to the existing `plugin` row for `expected.py`. Add seam `step-1-calls`: `Members("Class","Prefix","Step")` for the three area classes, `Members("NotBuilt")` on `Area.cls`, and `Required(...)` for `Kpi`, `TaskCheck`, `TaskCheckRow`, `NextExpiringLot`, `SkippedLot`, `Humidity`, `Warning`, `TwoCounts`. Regenerate `seams.txt` with `python3 -I ci/signature.py print`.
- `ci/tests/signature.test.sh` -- 31 becomes 33 seams. Add one mutant per new seam (rename `stock.cutoff` gives FAIL `engine`; swap two `required` fields of `SkippedLot` gives FAIL `step-1-calls`) and one for `expected.check` renamed. Update the header.
- `ci/tests/contract-content.test.sh` -- the codes pin becomes the eight codes with their statuses. Update the header's counts.
- `ci/tests/contract-step-one.test.sh` -- NEW, tier 1, hermetic (copies `contract/`, `ci/contract.py`, the three area classes and `Text/Calls.cls` into a temp folder). It pins:
  - (a) the six operationIds, their paths and the `lots` parameters
  - (b) each area class's UrlMap `{Url, Method}` set equals its contract paths
  - (c) synthetic sample answers: found and none validate; `reason:"tooSoon"`, `units:"10"` and a skipped lot with `part` are refused; a `Warning` without `softGoods` validates; a `TaskCheck` with `compared:false`, `notCompared` and rows without `expected`/`mark` validates
  - (d) each `calls.next-expiring.*` entry (except `path`) names a `getNextExpiringLot` parameter or a `NextExpiringLot`/`Lot` field, and `calls.next-expiring.path` equals `/ocudocket/api` + the contract path
  - (e) every `x-codeSamples` source starts with `curl -s -u sam:ocudocket ` and names its own path
- `python/tests/test_reference_figures.py` -- extend the stated-figure scan to every string and number in `contract/*.json` (same rules as for `.py`/`.cls`), so no contract example states an `expected/` value.
- `web/tools/generators.test.mjs` -- the client-method count becomes 10 (4 + 6). Then run `node tools/generate.mjs` and `--check` in `web/` (`npm ci` first only if `node_modules` is missing; never commit it or `src/generated`).
- `src/OcuDocket/Test/Api/ErrorWriterTest.cls` -- extend the code list with the four codes and their statuses (400, 404, 400, 501 as status lines).
- `src/OcuDocket/Test/Api/StepOneAreasTest.cls` -- NEW `%UnitTest.TestCase` (tier 2). It saves `^OcuDocket.Config("steps")` and restores it in `OnAfterOneTest`. With `"0 1"`: `Area.Resolve` maps each of the six paths to its class with the right remainder; `Prefixes()` holds the three; `Renderer.Render("calls.dashboard.name")` is not empty; calling each class's `NotBuilt()` throws a `CodedError` with code `not-built`. With `"0"`: `Resolve` returns `""` for the six and `Prefixes()` holds none of the three.
- `ci/tier2/step-one.test.sh` -- NEW, same env contract as `status.test.sh`, restore trap. With no credentials, each of the six paths answers 401 with an empty body. With step 1 off, they answer 404 `not-found` and status `features` lacks the three. It sets `^OcuDocket.Config("steps")` to add `1` (restored in the trap). Then status `features` holds the three; each signed-in path answers 501, and `ci/contract.py validate <file> <operationId> default <body>` passes on the body (`validate` looks the response up by its literal key, `contract.py:451`), whose code is `not-built`; with no credentials, still 401 empty. It prints `step_one_fails=<n>` and exits non-zero when n > 0.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md` -- Rule 20 light path. Move the Deferred row "The parameters and fields of the next-expiring-lot call, and the dashboard's name" out of `## Deferred` into a Consistency Conventions row "Step 1 calls". It records the catalog class `OcuDocket.Text.Calls`, the four codes, reason values in kebab-case, and stub routes answering `not-built`. Refresh `updated:`, append to the memlog with `memlog.py append --type decision`, and lint with `lint_spine.py` (`"ok": true`).

**Acceptance Criteria:**
- Given the six operations, when `python3 -I ci/contract.py check` and `bundle` run, then both pass and the bundle holds `/v1/kpis`, `/v1/kpis/task-checks`, `/v1/lots/next-expiring`, `/v1/lots/next-expiring/task-check`, `/v1/humidity` and `/v1/humidity/task-check`.
- Given the bundled contract, when the screen's generator runs in `web/`, then `api.ts` has ten `ApiClient` methods and `node tools/generate.mjs --check` reports no drift (Integration AC: consumer `gen-api.mjs` reads the bundle and produces the six new methods).
- Given `contract-step-one.test.sh`, when it runs, then every pin in (a) to (e) holds, and each mutation listed under Verification turns it red.
- Given a tier 2 stack with step 1 switched on, when the status call is read, then `features` lists the three prefixes; with step 1 off, it lists none of them (Integration AC: consumer `OcuDocket.Api.Status` reads `Area.Prefixes()` on a real instance).
- Given any of the six paths with no sign-in, when it is called on the tier 2 stack, then the answer is 401 with an empty body.
- Given DW-99, when `python3 -I ci/signature.py check` runs, then it passes with 33 seams, including `engine` (the 2.1, 2.2 and 2.10 functions, `cutoff`, the answer's keys `cutoff` and `skippedLots`) and `expected.check`.

### Review Findings

Code review 2026-12-03, first review. Tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap and acceptance-auditor, with no model override. Raw findings: 37. After grouping: 26 rows, 10 entries kept (4 medium, 6 low) and 16 rejected. No high. Rule 3: `ci/tier2/step-one.test.sh` calls the six routes over HTTP on a real stack. Rule 6: the shapes match AD-14, AD-15, AD-28, AD-4, AD-5, AD-6, AD-20, AD-21, AD-23 and AD-27.

- [x] [Review][Patch] The refusal pins of (c) passed whenever `ci/contract.py validate` exited 1 for another reason: a crash, a contract that does not check, a missing operation. The earlier triage said this was fixed, but only exit 2 raised. Each refusal now requires its own `FAIL <json-path>: <keyword>` line [ci/tests/contract-step-one.test.sh:118] (medium; blind-hunter+edge-case-hunter)
- [x] [Review][Patch] The `minimumDays` parameter said the install's setting applies when the parameter is left out. The engine (`DEFAULT_MINIMUM_DAYS`) and Story 6.1 use 21 and state the current setting beside it [contract/lots.json:35] (medium; acceptance-auditor)
- [x] [Review][Patch] The `Calls` catalog lacked the field names `reason`, `expired`, `tooSoon` and `empty`, which the epic AC asks for ("the call's parameter and field names"), and pin (d) checked one direction only [src/OcuDocket/Text/Calls.cls:12] (medium; acceptance-auditor+edge-case-hunter)
- [x] [Review][Patch] The spine's "Errors on the wire" row listed four of the eight codes and left out what a new code also needs: its `ErrorWriter` `Codes` entry and status line. The "Step 1 calls" row repeated the codes in about 950 characters [ARCHITECTURE-SPINE.md:545,570] (medium; blind-hunter+acceptance-auditor, the lead's instruction)
- [x] [Review][Patch] A route written in another form (another attribute, ` />`, a `Map`) escaped both route pins of (b) [ci/tests/contract-step-one.test.sh:106] (low; blind-hunter+edge-case-hunter)
- [x] [Review][Patch] The `Calls` catalog keys were pinned nowhere, so a renamed key stayed green [ci/signature.py:272] (low; blind-hunter)
- [x] [Review][Patch] Pin (e) accepted an example whose path only begins with its own, such as `/v1/kpis-old` [ci/tests/contract-step-one.test.sh:202] (low; edge-case-hunter)
- [x] [Review][Patch] `Warning.source` and `Warning.cause` could be widened with every pin still green [ci/tests/contract-step-one.test.sh:162] (low; verification-gap)
- [x] [Review][Patch] The header of `signature.test.sh` named three of the six new mutants [ci/tests/signature.test.sh:9] (low; blind-hunter)
- [x] [Review][Patch] The step-on half of AC4 had no `mutation:` line (Rule 19) [## Verification] (low; verification-gap)

Rejected:
- `false`: a context that cannot load answers `internal` 500 before `not-built` (edge-case). An install whose context cannot load answers `internal` on every full-context area by design; only the status area sets `FullContext` 0.
- `false`: an empty `asOf` or `minimumDays` has no stated rule (edge-case). An empty value is not `YYYY-MM-DD` and not a whole number, so the descriptions of `invalid-date` and `invalid-minimum-days` already cover it.
- `low`: the one-command pin of (e) refuses `&` inside a quoted URL (blind-hunter). Only a later contract edit can reach it, and the failure is a loud red, never a false green.
- `low`: the HTTP status line is not driven from the code list (blind-hunter+edge-case). Only a contract story adds a code, `ErrorWriterTest` asserts each listed status, and the spine row now names the status line. A generic guard would live in `ci/contract.py`, outside the story.
- `low`: the contract's reason values are not checked against `figures.REASON_NAMES` (blind-hunter). Both sides are already pinned (pins (c) and the expected-file tests), and Story 6.1 validates its mapped answer against the contract.
- `low`: a duplicated query parameter collapses in the pin's dict (edge-case). Unlikely, and the generated client would fail to compile on a duplicate property.
- `low`: the tier 2 trap does not check its restore (edge-case). The stack is throwaway, `status.test.sh` runs before this script, and the precedent does the same.
- `low`: a contract number such as 2020 or 52773 could equal an expected figure (edge-case). No expected figure equals one today, and a match fails loudly, naming the line.
- `low` (theoretical): a `minimumDays` that pushes the cutoff past 9999-12-31 makes the engine raise (edge-case). It becomes real only if Epic 6 does not map the engine's `ValueError` to `invalid-minimum-days`; that parameter validation belongs to Epic 6.
- spec-bound: `units` is an integer, a `Figure` or a unit label depending on the schema, and the Boundaries sentence and Design Notes item 3 disagree (blind-hunter+acceptance-auditor). The shapes follow Design Notes item 3 and AD-15; the remaining fix is a spec edit.
- spec-bound: a `Fact` with neither `figure` nor `at` validates (acceptance-auditor). Design Notes item 3 makes both optional.
- spec-bound: the engine's answer cannot pass through unmapped (`tooSoon`, `lot.part`), and a lot with a non-whole quantity cannot be sent as integer units (edge-case). Design Notes item 4 and the "integers for units" convention give the mapping to Epic 6.
- recorded: `Warning.source` is an enum (acceptance-auditor). It is Design Notes item 11, consistent with AD-20, and the storm warning is the only warning kind; the Spec Change Log is a spec edit.
- not a defect of this diff: the memlog append for the spine rows (blind-hunter+acceptance-auditor). `.memlog.md` is gitignored and exists only in the main checkout, which this stage may not touch; it is passed to the lead.
- spec edits only: Design Notes item 11 sits before item 10, and the triage log still lists the `PART002` maybe-false that QA later settled (blind-hunter).
- forward notes, no defect: raw dates and integers in `lots.json` (Story 6.2 shows the API's `sentence`); `Warning`/`Fact` reuse by step 2a (the UX storm-warning row is a label with a time or figure, which `Fact` holds); generic schema names (the bundle fails loudly, naming a duplicate) (acceptance-auditor).

## Spec Change Log

## Review Triage Log

### 2026-12-03 — Review pass
- verdicts: 16 grouped rows (a row names every layer that raised it; the layers reported 26 raw findings) — high 0, medium 3, low 12, false 0, maybe-false 1
- findings:
  - `[medium]` `[patch]` verification-gap: the generated `ApiClient` shape of the new calls is unpinned (AC2 mutation line) — added signature and type assertions to `web/tools/generators.test.mjs` and a mutation line; observed red.
  - `[medium]` `[patch]` verification-gap: AC1's "bundle holds the six paths" has no named pin — added the bundle pins and a mutant to `contract-step-one.test.sh`.
  - `[medium]` `[patch]` edge-case: `validates()` treats every non-zero exit as a refusal, so refusal pins pass when the validator breaks — it now raises unless the exit is 0 or 1.
  - `[low]` `[patch]` edge-case and verification-gap: the two new scripts are mode 100644 — set executable.
  - `[low]` `[patch]` edge-case: `in None` TypeError when a listed path is absent (shown by the new bundle mutant) — guarded with `or {}`.
  - `[low]` `[patch]` verification-gap: the first mutation line names the wrong red pin — corrected.
  - `[low]` `[reject]` blind-hunter, edge-case, verification-gap: the tier 2 script leaves its scratch folder (three layers) — hygiene only, the precedent `status.test.sh` does the same.
  - `[low]` `[reject]` blind-hunter, edge-case: `set_steps` result unchecked — a failed set leaves the script red on the next assertion, never green.
  - `[low]` `[reject]` blind-hunter: `Lots` lists no 400/404 responses — the spec fixes 200/401/default per operation; the code list is the contract's vocabulary.
  - `[low]` `[reject]` blind-hunter, edge-case: `minimumDays`, `units`, `part` lack `minimum`/`minLength` — the spec forbids keywords `ci/contract.py validate` does not know.
  - `[low]` `[reject]` blind-hunter, edge-case: `Fact` figure-or-time and `TaskCheck` compared-conditional rules are not schema-enforced; `currentSetting` rule is prose — spec-bound (Design Notes item 3 defines them as optional with prose rules); owning lanes validate their answers.
  - `[low]` `[reject]` blind-hunter: the Calls catalog is checked one way only — spec-bound (d).
  - `[low]` `[reject]` blind-hunter, verification-gap: `TestEachNotBuiltRouteThrowsTheCode` proves only the inherited method — the route-to-method link is pinned by (b) and by the dispatch test.
  - `[low]` `[reject]` blind-hunter: no unit assertion for the 400/501 status lines — `ErrorWriterTest.TestEachListedCode` asserts each code's status prefix.
  - `[low]` `[reject]` verification-gap: many pins have no mutant of their own and refusal pins cannot name the cause — Rule 19 asks one mutation per AC; the pinning pins have them.
  - `[maybe-false]` `[reject]` edge-case: `PART002` may not be in the supplied dataset (the dataset files are not in the repo) — would be low if true (an example value only; `ci/tier2/step-one.test.sh` gets 501 for any part).
  - Intent-alignment layer: descriptive only, no finding. It notes the generated `api.ts` is gitignored (the gate is `generate.mjs --check` and the generators test) and the stack proof lives in `ci/tier2/step-one.test.sh`; no divergence from the intent's surfaces.

## Design Notes

1. **Governing ADs:** AD-14 (contract first; base path; envelope; one error shape; features are area prefixes; no paging), AD-15 (figures as `{text, value}`, clock times as their own instant fields, decimal strings, no prose from the engine), AD-28 (step 1 fixes the warning's part; soft goods block optional; a block is added only by a contract story), AD-6 (the head), AD-4 (one mark class; the next-expiring function is shared), AD-5 (KPIs serve the install's as-of date only, so `kpis` takes no date; next-expiring takes any), AD-20 (readings carry source and time; `stale` is task 3's), AD-21 (no stated figure outside `expected/`; task checks compare only on supplied data at the default as-of date), AD-22 and AD-23 (tiers; the contract story owns `ci/seams.txt` and the step's calls). No AC contradicts an AD. The two-counts block in `humidity.json` follows the AC and AD-28's "a new block is added only by a step's contract story". Story 9.1 reuses it.

2. **Decided in-stage: code names and statuses.** No planning document names them. `unknown-part` 404 (an absent or empty `part` is also unknown), `invalid-date` 400, `invalid-minimum-days` 400 (the engine refuses -1, 1.5 and non-integers; without a code a later lane could only answer `internal`, and only a contract story adds codes), `not-built` 501 for a route the contract lists but no task epic has filled. `not-found` keeps its meaning, "no call at that path".

3. **Decided in-stage: shapes** (all objects `additionalProperties: false`; `?` = optional, not in `required`):
   - `Kpi {id, name, figure: Figure, units: string, setting?: string, rows?: KpiRow[], definition: KpiDefinition}`. `KpiRow {name, value: Figure, counts?: TwoCounts}`. `KpiDefinition {counted, against, leftOut}` (the three terms).
   - `TwoCounts {share: Figure, count: Figure, total: Figure}`: share = count over total.
   - `TaskCheck {task: integer, compared: boolean, notCompared?: string, rows: TaskCheckRow[]}`. `TaskCheckRow {checked: string, expected?: TaskValue, now: TaskValue, mark?: "matches"|"changed"|"differs"}`. `TaskValue = oneOf[Figure, Instant]`, because a start time is a clock time, never a figure (AD-15). `expected` and `mark` are present only when `compared` is true. `notCompared` is present only when it is false. The mark's words are the screen's catalog strings.
   - `NextExpiringLot {part, lot: oneOf[Lot, null], asOf: date, minimumDays: integer, currentSetting?: integer, cutoff: date, skipped: SkippedCounts, skippedLots: SkippedLot[], sentence: string}`. `Lot {uid, units: integer, expiry: date}`. `SkippedLot {uid, units: integer, expiry: date, reason: "expired"|"too-soon"|"empty"}`. `SkippedCounts {expired, tooSoon, empty}` (integers). `part` moves to the top level, so the lot and a skipped lot share one form. `currentSetting` is present only when it differs from `minimumDays` (FR-25). `sentence` is the API's own sentence in both cases (UX-DR97 holds both texts; Story 6.1 renders it).
   - `Humidity {live: oneOf[Reading,null], peak: oneOf[Reading,null], stale: boolean, recorded: oneOf[Reading,null], warnings: Warning[]}`. `Reading {humidity: Figure, at: Instant, source: "weather-source"|"recorded-sample", dataTime: Instant}`.
   - `Warning {uid, kind, subject, state: "open"|"settled"|"confirmed"|"withdrawn"|"failed", issueUid: oneOf[string,null], listedAt: oneOf[Instant,null], cause?: oneOf["action"|"product", null], title: string, facts: Fact[], source, dataTime: Instant, assumption: string, softGoods?: SoftGoods}`. `Fact {name, figure?: Figure, at?: Instant, notes: string[]}`. `SoftGoods {sentence, units: Figure, value: Figure, groups: SoftGoodsGroup[]}`. `SoftGoodsGroup {name, units: Figure, value: Figure}`. `cause` is optional because Story 3.3 serves a failed record with its cause. `title` holds the warning's one line.
   - `HumidityTaskCheck {check: TaskCheck, live: oneOf[Reading,null], rule: HumidityRule}`. `HumidityRule {threshold: Figure, hours: Figure}` (Story 7.5's "Raised by the rule" line). The latest live reading is null when the weather source has not answered.

4. **Decided in-stage: reason spelling.** The contract's reason values are kebab-case, `too-soon`. This matches `codes.json`, the `expected/` names (`figures.REASON_NAMES`) and catalog key parts, which must be kebab (a later `lots.reason.<reason>` key works only then). The count keys stay `tooSoon`, because they are JSON fields (camelCase). The lane that fills `Lots` (Epic 6) maps `tooSoon` to `too-soon` and `Decimal` to an integer. The engine is unchanged.

5. **Extend, don't copy (Rule 2).**
   - The three areas extend `Area`, and the one stub answer is `Area.NotBuilt()`, never three copies.
   - `contract-step-one.test.sh` is a new sibling of `contract-content.test.sh` rather than an extension. That file pins Epic 1's three files, and a second set of pins for three more files would double its size. It reuses the same copy-to-temp and python-in-bash pattern.
   - `ci/tier2/step-one.test.sh` follows `status.test.sh`'s env contract and trap.
   - `StepOneAreasTest` follows `AreaTest`'s step save and restore.

6. **Consumes:** Story 2.10 (answer names), Story 2.3 (humidity shapes, sources), Stories 1.2 and 2.5 (contract layout, `ErrorWriter`, `Area`, `Router`, `Status.Features`).
   **Consumed-by:**
   - Story 4.1: `kpis` and the `Kpi` task-check call, and the mark enum.
   - Stories 6.1 and 6.2: `lots/next-expiring`, the codes, and the `calls` names for the README and the screen.
   - Stories 7.2, 7.4 and 7.5: `humidity`, the warning part, and `HumidityTaskCheck`.
   - Story 3.3: validates the test warning against `Warning`.
   - Story 8.x: the dashboard's name, `calls.dashboard.name`.
   - Story 9.1: reuses `TwoCounts` and the warning part unchanged.

7. **Ledger:** DW-99 is addressed by the seams task and the last AC (all three trailer lines: the 2.1 and 2.2 functions, `expected.check`, and 2.10's `cutoff` and answer keys). Python dict keys have no `Keys` extractor, so `Lines` on the return line pins them.

8. **Names catalog `OcuDocket.Text.Calls`** (prefix `calls`, Step 1):
   - `calls.next-expiring.path` "/ocudocket/api/v1/lots/next-expiring"
   - the parameters: `calls.next-expiring.part` "part", `.as-of` "asOf", `.minimum-days` "minimumDays"
   - the fields: `.lot` "lot", `.uid` "uid", `.units` "units", `.expiry` "expiry", `.cutoff` "cutoff", `.skipped` "skipped", `.skipped-lots` "skippedLots", `.current-setting` "currentSetting", `.sentence` "sentence"
   - `calls.dashboard.name` (item 9).

9. **Veto items for the lead (public text the UX/PRD does not give; kept plain, claiming only what the product does):**
   - The dashboard's name: "OcuDocket KPIs".
   - `common.error.unknown-part`: "There is no part with that identifier."
   - `common.error.invalid-date`: "That is not a date. Give the date as YYYY-MM-DD."
   - `common.error.invalid-minimum-days`: "The minimum days must be a whole number, 0 or more."
   - `common.error.not-built`: "OcuDocket does not answer this call yet."
   - The OpenAPI `summary`/`description` lines of the three files: one plain sentence each, describing the shape only.
   - The code names in item 2, and the reason spelling in item 4.
   The UX sentences (UX-DR97, the mark pills, the "nothing is compared" line) are NOT added here: the lanes that render them own them.

11. **Decided in-stage (implement):** `Warning.source` is the same two-value enum as `Reading.source` (`weather-source`, `recorded-sample`), because the warning's data comes from a reading. `lots.json` holds the part example `PART002` as `examples` on the `part` parameter and in its example call; no `expected/` file names it. The contract tests build their synthetic answers from invented values only. The spine's memlog is gitignored and lives only in the main checkout, so no entry was appended from this worktree.

10. **Known gaps passed on, not fixed:** DW-115 (step 1 in `release/steps` turns step 0 install-tier checks red) stays with burndown. This story switches steps only through `^OcuDocket.Config("steps")` on its own stack. Platform lead L5: `KpiApiImpl.GetKpiValue` writes to the device, so the `Kpi` stub calls nothing.

## Verification

Run from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-2` with `export TMPDIR=<this session's scratchpad>`. Fresh tree for stack runs: `idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-24-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"`. Long runs write to `"$TMPDIR/<name>.log"` and print `rc=$?`.

**Commands:**
- (loop) `python3 -I ci/contract.py check && bash ci/tests/contract.test.sh && bash ci/tests/contract-content.test.sh && bash ci/tests/contract-step-one.test.sh` -- expected: all PASS.
- (loop) `python3 -I ci/catalogs.py check && python3 -I ci/steps.py check && bash ci/tests/catalogs.test.sh` -- expected: PASS.
- (loop) `python3 -I ci/signature.py check && bash ci/tests/signature.test.sh` -- expected: `PASS signature: 33 seams`, every mutant red.
- (loop) `bash ci/static-checks.sh` then `bash ci/tests/python-unit.test.sh` -- expected: both green.
- (loop) `cd web && node tools/generate.mjs && node tools/generate.mjs --check && node --test tools/generators.test.mjs` -- expected: no drift, all tests pass.
- (loop) Slot A compile only: `iris_server_info` (server `ocudocket-slot-a`, IRIS 2026.1, port 1960), then `iris_doc_load` and `iris_doc_compile` (namespace `SC`) of `Area`, `ErrorWriter`, `Kpi`, `Lots`, `Humidity`, `Text.Common`, `Text.Calls`, `ErrorWriterTest`, `StepOneAreasTest` -- expected: compile clean. No test that switches steps runs on the slot.
- (loop) `bash ci/stack.sh up --name s24 --from "$D" > "$TMPDIR/s24.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) Unit classes on s24, one per call: `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","OcuDocket.Test.Api.StepOneAreasTest","/nodelete")\n' | bash ci/stack.sh session --name s24 SC`, then the same for `OcuDocket.Test.Api.ErrorWriterTest` -- expected: all methods pass, and the count equals the class's `Test` methods.
- (loop) `U=$(bash ci/stack.sh info --name s24 | sed -n 's/^url=//p'); OCD_TIER_STACK=s24 OCD_TIER_URL="$U" OCD_TIER_ROOT="$PWD" bash ci/tier2/step-one.test.sh` -- expected: `step_one_fails=0`.
- (loop) `bash ci/stack.sh down --name s24` -- expected: stack gone (this session's own stack only).
- (loop) `bash ci/tests/addendum.test.sh && uv run --no-cache .claude/skills/bmad-architecture/scripts/lint_spine.py --workspace _bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29` -- expected: PASS and `"ok": true`.
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: rc=0 (may run longer than 3 minutes: wait for its completion notice, start nothing else stateful).
- (once) `bash ci/install-tier.sh --tree "$D" --screen > "$TMPDIR/screen.log" 2>&1; echo rc=$?` -- expected: rc=0 (the screen builds with the new types).
- (once) `bash ci/tests/web.test.sh > "$TMPDIR/web.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (once) `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done`, then the same for `[n-z]*` -- expected: no RED line.

**Mutations to record (Rule 19; apply, observe red, restore, confirm the tree is unchanged):**
- mutation: `SkippedLot.reason` enum `too-soon` changed to `tooSoon` in `contract/lots.json` -> `contract-step-one.test.sh` (c) red (`the reason tooSoon is refused` and `the reason too-soon validates`; mutant rows `the skipped reason is spelled tooSoon`). Observed red, restored by copy.
- mutation: `Lots.cls` route `/task-check` removed -> `contract-step-one.test.sh` (b) red (`Lots serves exactly the paths of lots.json`). Observed red, restored by copy.
- mutation: `Lots.cls` `Step` changed to `"0"` (on s24 only, through the class definition, then recompiled) -> `StepOneAreasTest` `TestStepOneOffServesNoPathAndListsNoPrefix` red and `step-one.test.sh` (off: 404; features) red. Observed red, restored on the stack, which was torn down.
- mutation: `Kpi` `NotBuilt` overridden to answer `Quit 1` (on s24 only, in place of pointing the route at another method) -> `step-one.test.sh` (501 `not-built`) red (`listKpis answered 200`). Observed red.
- mutation: `not-built` removed from `ErrorWriter` XData `Codes` -> `contract.py check` red (the XData differs from `codes.json`). Observed red, restored by copy.
- mutation: `calls.next-expiring.minimum-days` text changed to `minDays` -> `contract-step-one.test.sh` (d) red (`calls.next-expiring.minimum-days names a parameter or a field`). Observed red, restored by copy.
- mutation: on s24 only, the `/ocudocket/api` web application set to `AutheEnabled` 96 with no resource and `MatchRoles` `:%All` -> `step-one.test.sh` (401) red on every path with no credentials. Setting only `AutheEnabled` to 64 or 96 leaves the bare 401 (the application's resource still refuses the unknown user), so that variant alone is not a mutation of the 401 pin. Observed red, restored on the stack, which was torn down.
- mutation: a part id copied from `expected/` (`PART001`) into the `lots.json` example -> `test_reference_figures.py` `test_no_source_file_states_a_figure_of_the_expected_files` red (`contract/lots.json:20: PART001`). Observed red, restored by copy.
- mutation: `/v1/kpis/task-checks` renamed to `/v1/kpis/checks` in `contract/kpis.json` -> `contract-step-one.test.sh` (a) red (`the bundle holds /v1/kpis/task-checks`; mutant row `a path is renamed in kpis.json`). Observed red in the test's own mutant run.
- mutation: the `part` query parameter of `getNextExpiringLot` made not required in `contract/lots.json` -> `web/tools/generators.test.mjs` `api: one type per schema and one client method per operationId` red (the signature assertion). Observed red, restored by copy, `cmp` identical.
- mutation: `stock.cutoff` renamed -> `ci/signature.py check` FAIL `seam engine` and `signature.test.sh` mutant `stock.cutoff renamed`. Observed red, restored by copy.
- mutation: `expected.check` renamed, two `required` fields of `SkippedLot` swapped, `Area.NotBuilt` renamed, the `Lots` prefix changed, `cutoff` dropped from the answer's keys -> one `signature.test.sh` mutant each (FAIL `plugin`, `step-1-calls`, `step-1-calls`, `step-1-calls`, `engine`). Observed red inside the test.
- mutation: the other pins of `contract-step-one.test.sh` (units as a string, a skipped lot with a part, a Warning requiring `softGoods`, a TaskCheck row requiring `expected`, a start time dropped from `TaskValue`, `Kpi` step `0`, a route calling another method, an operationId renamed, `minimumDays` a string, the path of the call, an example without HTTP Basic, an example with another path) -> one mutant each inside the test. Observed red.

- (QA) mutation: the part example `PART002` in `contract/lots.json` changed to `PART999` (a part the dataset does not hold) -> `python/tests/test_reference_figures.py` `test_each_part_a_contract_file_names_is_a_part_of_the_supplied_dataset_that_no_expected_file_names` red (`['PART999'] != []`). Observed red, restored by copy, `cmp` identical and `git status --short` unchanged.
- (QA) mutation: the same example changed to `PART001` (the part of an expected file) -> the same test red and `test_no_source_file_states_a_figure_of_the_expected_files` red (`contract/lots.json:20: PART001`, `:47`). Observed red, restored by copy.
- (QA) mutation: a `POST` route to `/` added to `Kpi.cls` (the wrong-method row of the I/O matrix) -> `contract-step-one.test.sh` (b) red (`Kpi serves exactly the paths of kpis.json`). Observed red, restored by copy.
- (CR) mutation, the step-on half of AC4: `OcuDocket.Api.Humidity` `Step` set to `"2a"` on the throwaway stack `cr24` only (through its parameter definition, then recompiled) -> `StepOneAreasTest` red in `TestStepOneOnListsTheThreePrefixes`, `TestStepOneOnMapsEachPathToItsAreaWithTheRemainder` and `TestADispatchThroughTheRouterAnswersNotBuilt`; `step-one.test.sh` red (`the status call's features lack humidity`, and `getHumidity` and `getHumidityTaskCheck` answered 404; `step_one_fails=3`). Observed red; reverted on the stack, the class green again, and the stack torn down.
- (CR) mutation: `ci/contract.py` prints a bare `FAIL` with no path and keyword -> `contract-step-one.test.sh` (c) red (`the reason tooSoon is refused`; mutant row `the validator refuses without naming the cause`). Before the review, this mutant left every refusal pin green. Observed red in the test's own mutant run.
- (CR) mutation: `Warning.source` widened to a third value, and `Warning.cause` to `other` -> `contract-step-one.test.sh` (c) red (`a Warning with a source outside the list is refused`, `a Warning with a cause outside the list is refused`). Observed red in the test's own mutant run.
- (CR) mutation: the `calls.next-expiring.reason` entry removed -> `contract-step-one.test.sh` (d) red (`the Calls catalog names the parameter or field reason`). Observed red in the test's own mutant run.
- (CR) mutation: a `Kpi` route written with an extra `Cors` attribute -> (b) red (`Kpi writes every route in the one form these pins read`); the `/v1/kpis` example pointed at `/v1/kpis-old` -> (e) red (`/v1/kpis example names its own path`). Observed red in the test's own mutant run.
- (CR) mutation: the key `calls.next-expiring.as-of` renamed -> `ci/signature.py check` FAIL `seam step-1-calls: src/OcuDocket/Text/Calls.cls` (`signature.test.sh` mutant `a key of the Calls catalog renamed`). Observed red inside the test.

**QA files:** `python/tests/test_reference_figures.py` (QA) gains the test above. It reads the supplied dataset's host cache and pins that every `PARTnnn` a `contract/*.json` file names is a `Part` of the product table, has a lot in the inventory table, and is named by no figure of the `expected/` files. `PART002` is in the dataset (a `Part` with several lots), and no `expected/` file names it.

**Shared surfaces:**
- the error code list: `codes.json`, `ErrorWriter` `Codes`, `Common` entries, `contract-content.test.sh`, `ErrorWriterTest`
- the status `features` list and `Area.Prefixes()` (switched by step 1)
- the generated `ApiClient` method count (`generators.test.mjs`)
- the seams count (`signature.test.sh`)
- the contract file set (`contract.py` lists the folder)
- the catalog class set (`catalogs.py`)

Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The step 1 calls are in the contract: `contract/kpis.json`, `lots.json` and `humidity.json` (six operations), the four codes `unknown-part`, `invalid-date`, `invalid-minimum-days` and `not-built` (in `codes.json`, `ErrorWriter` and `Text/Common.cls`), the `OcuDocket.Text.Calls` catalog, and three Step 1 area classes (`Kpi`, `Lots`, `Humidity`) whose routes answer `not-built` (501) through the one `Area.NotBuilt()`. DW-99 is pinned: `ci/signature.py` has the `engine` and `step-1-calls` seams and `expected.check` (33 seams). The spine's Deferred row became the Conventions row "Step 1 calls".

**Files changed.** `contract/{kpis,lots,humidity}.json` (new), `contract/codes.json`; `src/OcuDocket/Api/{Kpi,Lots,Humidity}.cls` (new), `Area.cls` (`NotBuilt`), `ErrorWriter.cls` (codes, 400 and 501 status lines); `src/OcuDocket/Text/{Calls(new),Common}.cls`; `src/OcuDocket/Test/Api/{StepOneAreasTest(new),ErrorWriterTest}.cls`; `ci/signature.py`, `ci/seams.txt`, `ci/tests/{signature,contract,contract-content}.test.sh`, `ci/tests/contract-step-one.test.sh` (new), `ci/tier2/step-one.test.sh` (new); `python/tests/test_reference_figures.py` (scans `contract/*.json`); `web/tools/generators.test.mjs`; the spine `ARCHITECTURE-SPINE.md`.

**Review.** Four layers (blind hunter, edge case hunter, verification gap, intent alignment) reported 26 raw findings, grouped to 16 rows. Patches applied: 3 medium (generated client shape pinned in `generators.test.mjs`; named bundle pins and a mutant for the six paths; `validates()` raises unless the validator exits 0 or 1), and 3 low (script modes set to executable, a `None` guard in the pin script, a wrong pin name in a mutation line). Deferred: none. Rejected (with reasons in the triage log): 9 low, and 1 maybe-false (`PART002` may not be in the dataset; the dataset files are not in the repo; example value only).

**Follow-up review recommended: false.** Three medium findings were patched, but each patch is a test pin whose red was observed and whose suites ran green afterward; no unverified risk remains.

**Verification.** After the last patch: every (loop) command green (`contract.py check`, contract tests, catalogs, steps, signature 33 seams, static checks, python unit, web generate and `--check` and tests, addendum test, `lint_spine.py` `"ok": true`); `ci/tier.sh 2` rc 0 (39 classes, 308 methods, 2 scripts, `step_one_fails=0`); `install-tier.sh --screen` rc 0; `web.test.sh` rc 0; the `ci/tests` sweep with no RED. Slot A compile of the changed classes was clean (before the patches, which touched no class).

**Residual risks / notes for the lead.**
- The spine memlog step was not run: `.memlog.md` is gitignored and exists only in the main checkout, so `memlog.py append --type decision` for the "Step 1 calls" convention still has to be run there (lint is green).
- The spine's "Errors on the wire" row still lists the original four codes; the new Conventions row lists the added four.
- `Warning.source` is the same two-value enum as `Reading.source` (Design Notes item 11).
- The bare-401 mutation goes red only with the web application's resource removed (`MatchRoles` `:%All`, `AutheEnabled` 96), recorded in the mutation line.
