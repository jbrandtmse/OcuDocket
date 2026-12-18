# Epic 2 Context: Step 1 contract: the shapes and engine the four tasks share (gate)

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Epic 2 is the gate that opens build step 1. It fixes everything the four contest-task lanes build against side by side. Done so far: the step 1 engine (stock, the can-ship rule, the next-expiring lot with its cutoff and skipped lots, on-time share, longest delivery on record, overdue shipments and the 48-hour humid-period look-ahead, checked against `expected/`, both readers agreeing), the three humidity custom objects and the storm warning's three settings, CI on GitHub-hosted runners, and an install that completes a partly written seed set. What remains is Story 2.4: the `kpis`, `lots/next-expiring` and `humidity` calls in `contract/`, with stub area classes and the step 1 engine seams pinned. Epics 3, 4 and 6 open only once Epic 2 merges, so keep it small and contract-shaped.

## Stories

- Story 2.0: Epic 1 deferred cleanup: the install's repeat and rerun cases (done)
- Story 2.5: Epic 1 deferred cleanup, part 2: the status call stands alone, and the small fixes (done)
- Story 2.6: Epic 1 deferred cleanup, part 3: the install tier and the installer in smaller files (done)
- Story 2.1: Stock, the can-ship rule and the next-expiring lot in the engine (done)
- Story 2.7: Epic 1 decision-sheet items: US spelling, planning records' wording, the demo setting's local name (done)
- Story 2.2: On-time share, longest delivery on record and the 48-hour look-ahead; both readers agree (done)
- Story 2.3: Declare the humidity readings, humid periods and feed events, and the storm warning's settings (done)
- Story 2.8: CI runs green on GitHub-hosted runners (done)
- Story 2.9: A later install completes partly written seed records, and a refusal says what remains (done)
- Story 2.10: The next-expiring-lot answer lists its cutoff and every lot it skipped (done)
- Story 2.4: Write the step 1 calls into the contract, with the warning's part of the shared shape (remaining)

## Requirements & Constraints

- **Same answer everywhere:** a figure is the same on every machine and day for the same dataset, as-of date and settings; weather is the only exception and carries its own source and time.
- **No model, no key:** tier 1 tests run in seconds with no instance, model or API key, reading the dataset from the host cache, never the network.
- **Expected answers live only in `expected/<dataset>/<as-of>/<owner>.json`** (flat `{"figures": {...}}`, owners are plug-in ids or `step-<n>-engine`). No test, catalog entry, contract example or source file states an expected figure; a tier 1 scan enforces this, so contract examples must not copy a measured figure, uid or part id from `expected/`.
- **Next-expiring answer the contract must mirror:** every answer, whether or not a lot qualifies, gives the lot (uid, part, quantity, expiry) or none, the as-of date and minimum days used, the cutoff (as-of plus minimum days; a lot ships only if it expires after the cutoff, so a lot expiring on the cutoff is too soon), the three skipped counts (expired, too soon, empty), and the list of skipped lots of that part, each with uid, quantity, expiry and reason, ordered by expiry. Only skipped lots are listed. The contract also gives the current setting where it differs from the minimum days used, and, when no lot qualifies, the API's own sentence. Engine names are not binding: the contract picks its own JSON and enum spelling (the engine's reason key is `tooSoon`; existing contract enums are kebab-case), and converts `Decimal` quantities.
- **Errors for `lots/next-expiring`:** an unknown part and an invalid date each get a stable code added to `contract/codes.json` (the story names that file in its record, as a contract epic may).
- **CI proof:** push triggers exactly `main` and `ci-check/**`. A story's proof is a green run on the epic head pushed to a new `ci-check/epic2-run-<n>` branch (never `main`, no branch deleted), within the epic's budget of 10 runs; then the owner decides.
- **Spelling and wording:** US spelling in committed names and text (static check 9). Committed text never details the security weaknesses behind the demo settings.
- **Seams (DW-99):** Story 2.4 pins in `ci/seams.txt`, with the contract calls, the public step 1 engine functions of 2.1, 2.2 and 2.10 (stock, `can_ship`, `cutoff`, `next_expiring_lot`, `figures`/`worked` and 2.2's functions) and `ocudocket_io.expected.check`.

## Technical Decisions

- **Pure core (AD-1):** `python/ocudocket/engine/` is standard library only, reads no clock, file, network, environment value or setting, keeps money and units as `Decimal`, returns plain data and message keys, never prose. Only `OcuDocket.Rules.Bridge` crosses into Python; a float crossing it is an error. No figure is worked in ObjectScript.
- **One implementation per quantity (AD-4):** each quantity is one engine function; later epics reuse them (Epic 6's `Lots` area and Epic 23's pack-first list call the same next-expiring function). No figure may depend on a reader's row order.
- **Context and clock (AD-3):** dataset, as-of date, horizon and settings come from `OcuDocket.Core.Context`, loaded once per request; `OcuDocket.Core.Clock.Now()` is the only clock read.
- **Settings:** `OcuSetting` records (attribute `settingValue`, key `uid`), whole numbers as text: `minimum-days` 21; step 1's `humidity-threshold`, `shortest-humid-period`, `storm-look-ahead`.
- **Humidity shapes (fixed by 2.3, permanent):** instants are 20-character UTC strings in `Clock.Now()` form. `OcuHumidityReading`: `source`, `readingHour`, `humidity`, `readingType`, `dataTime`. `OcuHumidPeriod`: AD-6 head (`uid`, `kind`, `subject`, `state`, `issueUid`, `listedAt`), `cause`, `source`, `start`, `hours`, `highest`, `dataTime`. `OcuFeedEvent`: `attemptedAt`, `outcome`. Soft goods and "under way" are worked when the warning is read, not stored.
- **Declarations and seed:** gates that write nothing, then declarations, then the dataset (AD-12). A seed set short of its file's records is completed when every held record has the file's values; otherwise the install stops. A first install refused after declarations began says what may remain.
- **Contract (AD-14, AD-15, AD-28):** one OpenAPI 3.1 JSON file per area in `contract/`, bundled by `ci/contract.py`. Base `/ocudocket/api/v1`, kebab-case paths, camelCase fields, the envelope (as-of date, dataset, state version, payload under `data`), errors `{code, message}` with each new code in `contract/codes.json` plus a `common.error.<code>` catalog entry. No paging; money a two-place decimal string; dates `YYYY-MM-DD`; instants UTC ISO 8601 with `Z`. A standout figure is its own field (display text plus raw value). Warning part: head, facts with notes, source and data time as clock-time fields, assumption note, optional soft goods block; the two-counts block (a share beside its two counts) is declared once in `humidity`. Examples use HTTP Basic as `x-codeSamples`, runnable as one command. Generated screen API types regenerate with no drift.
- **Areas:** `Kpi`, `Lots`, `Humidity` extend `OcuDocket.Api.Area` with `Step` `1`, so status features list their prefixes only when step 1 is on. One shared class works a task-check row's mark (matches, changed since the list was last fresh, differs). An unfilled route answers a listed error code, never a figure or raw error. No sign-in gets the platform's bare 401. Parameter and field names and the dashboard's name come from one catalog class extending `OcuDocket.Text.Catalog`.
- **Records:** only a contract story edits `ci/seams.txt`. Epic 2 edits Epic 1's owned files only where its story names them. A changed convention is amended in the spine row with a dated `[AMENDED ...]` tag and a measured addendum row (after E-131) pinned by `ci/tests/addendum.test.sh`.
- **Tests (AD-22, AD-23):** tier 1 covers engine, generators and contract; tier 2 reader agreement, routes and the bare 401; the install tier (one file per case under `ci/install-tier/`) installs, refusals and repeats. Every stack starts through `ci/stack.sh`; destructive and install-level checks run on throwaway stacks only, never slot A.

## Cross-Story Dependencies

- 2.4 mirrors 2.10's next-expiring answer (cutoff, skipped lots) and reads 2.3's humidity shapes and settings; it builds on the standalone status call and the state-version ordering in `Area`/`Envelope`.
- 2.4's task check rows read the `step-1-engine` names in `expected/` (task check 2 reads the next-expiring cases; `stock.expiring.<N>.share-with-expired` sits beside the plain share).
- The tier 2 reader-agreement check runs on every story touching the readers or the engine.
- Downstream: Epic 3 builds the issue seam on `OcuHumidPeriod` and the warning shape; Epic 4 serves KPIs and task-check marks through `kpis`; Epic 6 fills `lots/next-expiring`; Epic 7 writes readings and feed events and adds the recorded sample's seed; Epic 9 extends the AD-28 shape without changing the warning part; Epic 18 installs the demo on a new volume with 2.9's seed behavior.
