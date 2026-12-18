# Epic 20 Context: Data feed health view

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

A person running OcuDocket can see how the weather feed is doing: total attempts, total errors and errors by type (no answer, refused connection, an answer that could not be read), counted since the latest restore (or the install) and saying since when. It is built the product's way, as an OcuDocket cube, a KPI in the product's KPI framework and a "Data feed health" view on Sam's screen, so it implements Ideas Portal idea DPI-I-772 and earns that bonus, and it tells whether stale humidity figures come from a failing feed. The epic opens by clearing Epic 7's deferred findings (so the new cube is built through a cube-build lock retry that cannot miss) and closes with two owner reversals of Epic 7 behavior, one story each: humidity figures beside a "{n}% or more" rule are rounded down (20.4), and a live storm warning survives one dropping forecast (20.5).

## Stories

- Story 20.0: Epic 7 Deferred Cleanup
- Story 20.1: Count the weather feed's attempts and errors in a cube and a KPI
- Story 20.2: Serve the health view through the `Feeds` API area
- Story 20.3: Show "Data feed health" on Sam's screen
- Story 20.4: Epic 7 warning fixes: round-down humidity
- Story 20.5: Withdraw a live storm warning only after two good fetches in a row no longer hold it

## Requirements & Constraints

- Health view scope is the weather service only. Counts only, never a share, percentage or duration, so it reads right after one attempt; only error types with a count are listed.
- "Counting since" is the time of the latest restore, or of the install if none. The saved copy holds no feed event, so a fresh install or a restore reads 0 attempts and 0 errors.
- Empty states: "No attempt has been made yet." (no counts by type) and "No attempt has failed." (attempts shown, no counts by type). One line, never an empty table.
- Before Story 20.1 starts, re-check idea DPI-I-772. If it is no longer a Community Opportunity, stop and tell the owner and the Contest Planner what its page now says.
- Pruning (owner ruling, narrowed by orchestrator ruling): feed messages and weather-source humidity readings older than 14 days are pruned on a schedule; every feed event is kept, so the counts since restore stand. The recorded sample's readings and the storm warning task check 3 uses are never pruned; a test with 15-day-old rows proves both. The humidity cube's newest-reading lookup is reshaped to run once per source and type per build (no index is added). Each feed command's cube build time is measured before and after, with its growth over a day of attempts, and recorded in the spec.
- Round-down (20.4, the only scope of that story): a humidity figure shown beside a "{n}% or more" rule (the humidity tile, task check 3, the README's answer row) is rounded down to a whole percent: 89.58 shows as 89%, not 90%. A test pins each of the three places; task check 3 keeps passing and the recorded sample's warning is unchanged.
- Two-fetch withdrawal (20.5): a live weather-source warning that is open or confirmed is withdrawn only when two good fetches in a row no longer hold its humid period, or when the period has passed. One dropping fetch then one that holds the same start again leaves the same open or confirmed record; a test shows exactly that sequence. Once withdrawn it does not come back before a reset. The recorded-sample warning never leaves.
- Only good fetches count toward "two in a row": a failed attempt stores no forecast, so it neither drops nor keeps a warning. A fetch that moves a period's start makes a new warning, so for one fetch the old and the new are both live; then the home tile and task check 3 refer only to the newest, and the issue list labels the two so a reader can tell which replaced which. One test drives a start-moving fetch through all three places.
- README text goes in a new file under `docs/readme/`, never `README.md`; for the health view it says what is counted and since when, and quotes and links DPI-I-772. The README check must pass.
- Screen: designed at 1024 px; values at least 18 px, labels at least 16 px; WCAG 2.1 AA contrast in light and dark; nothing cut at 200% text.
- "Error" appears on the screen only in the health view's counts (and one existing packaging note).
- Tests name a state, not a sentence. Tier 2 tests run against a live instance started only through `ci/stack.sh`; every test stack pins `OCUDOCKET_WEATHER_SOURCE` to the stand-in or an `.invalid` host, while shipped install files must never set it.
- Committed text is public: US spellings (the British-spelling lint in `ci/catalogs.py` is extended in 20.0).

## Technical Decisions

- **Source data:** `OcuFeedEvent`, one record per attempt, good or failed, written by the feed command, with its outcome type. Its shape is fixed by step 1; do not change it.
- **Feed command:** each attempt is one command to the change item that stores readings and the feed event, recomputes, builds the cubes and moves the state version. It is not a press: no press record, no log entry, and it does not count toward the demo's restore timer.
- **Cube:** a new cube class in `OcuDocket.BI` named `OcuDocket<Subject>`, declared by a class in `OcuDocket.Ops` (a subclass of `OcuDocket.Core.Declaration`). No as-of levels; counts every stored feed event; never calls the rules core. The one cube-build method in `OcuDocket.Product` builds it with a full build in every command that recomputes; only the change item calls it. `OcuDocket.BI.BuildCubes.Build` matches the build-lock error by status code, not text.
- **KPI:** `Ocu<Name>` over that cube; raw figures are counts for attempts, errors and each type, never a percentage. Read only through the one reader `OcuDocket.Product.Kpis`; the API reaches it through the existing read-only production read hop (the API process cannot open the service credential). A new KPI takes the next free grid place after 8.
- **Step switch:** every declaration and plug-in names `STEP = "health-view"`. With it off nothing loads, the `feeds` area answers as an unknown path, and the status call's features omit `feeds`. Never edit `release/steps`.
- **API:** the `feeds` contract file goes into `contract/` before either side is built: `/ocudocket/api/v1/feeds`, camelCase, the standard envelope with payload under `data`, ISO 8601 UTC instants, each figure its own field with display text and raw value. `OcuDocket.Api.Feeds` extends `OcuDocket.Api.Area` with prefix `feeds`; sentences come from its own `OcuDocket.Text.Catalog` subclass; errors are `{code, message}` through the one error writer; an unsigned call gets the platform's bare 401.
- **Server writes every sentence and formats every number:** humidity is a whole percent produced by the server's formatter; the screen never formats or parses. Clock times show only through the shell's `clock-time.ts` (date with time).
- **Storm warning withdrawal (20.5):** AD-27 and AD-1 stand as written, with no architecture change: the candidate writer in `OcuDocket.Flow` is the only writer of a candidate record and withdraws a warning its module's `detect` no longer returns; the rules core is pure, its weather input being the stored readings with their time, and reads no clock. The two-fetch rule therefore comes through storage: the stored readings keep the previous good fetch's forecast rows beside the newest, so the warning module can see that the previous fetch held the period. `OcuDocket.Product.FeedRetention` bounds them: it keeps the forecast rows of the newest two good fetches and, for each past hour, the newest row that holds it, and prunes every other weather-source forecast row. The recorded sample's readings are never pruned.
- **Clock:** the only clock read is `OcuDocket.Core.Clock.Now()`; a CI check fails on any other.
- **Contended code:** `src/OcuDocket/Flow/**` is not edited in this epic beyond what an orchestrator ruling grants. Tests call Flow methods and do not change them. If a change seems to need a Flow class (such as `Flow/CandidateWriter.cls`), stop the plan and ask the orchestrator first.
- **Story 20.0 scope:** `ci/tests/package-files.test.sh` fails, shown red by mutation, on any shipped setting of `OCUDOCKET_WEATHER_SOURCE` (compose iris `environment`, Dockerfile `ENV`, `docker/`), empty or placeholder included. A tier 2 test holds a declared cube's lock while `Recompute.BuildCubes(0)` runs. The after-install weather-item restart wait covers a worst-case attempt of about 225 s (five 45 s requests with one retry) within the install's wait ceiling, budgeted in `ci/tests/install-sh.test.sh`; DW-341's serialization stays with Story 30.3. `OcuDocket.Product.Issues` and its test include `WaitsOnWorkflow`. Small fixes: the `Text/Humidity.cls` header, `Config.IsSet`'s Python-load message, and `Product/HumidityFigures.cls` accepting values like `.5`.

## UX & Interaction Patterns

- Entry: `view-entry` "Data feed health", last under "Other views" (after "Dashboards"), guide on or off. Absent with no disabled entry and no gap when `feeds` is not in the features.
- One screen-area folder under `web/src/app/` with its routes file and home-view slot, collected by the generators; calls only the generated client; composes only the shell's shared components (back link, progress line, failure notice with "Try again", empty-state line, clock time).
- Layout: back-link "Decision list", title in display-lg, one container with one row: "Weather feed" in body-strong, then label-over-value readings side by side that wrap when narrow: "Counting since", "Attempts", "Errors", then "No answer", "Connection refused", "Answer that could not be read" for each type with a count. The empty-state line is in ink-muted.
- States: `progress-line` while loading; failure notice with "Try again"; when the state version moves after a feed command the shell refetches in place. The view never refetches by itself.
- Failure journey: with the weather source unreachable, "To do and watch" is unchanged, the humidity tile keeps its last reading with source and time, and the health view shows attempts, errors and the matching type. A Chromium browser test proves it after two attempts.

## Cross-Story Dependencies

- The epic opens after Epic 7 (task 3) merged; it is first in the cut-survival order of planned work, targeted to complete with step 2a.
- 20.0 lands first so 20.1's cube goes through the status-code lock retry. 20.1 (cube, KPI, prune) feeds 20.2 (contract plus `Feeds` area), whose generated client feeds 20.3.
- 20.4 and 20.5 are fix-forwards of Epic 7 (DW-390 and DW-389), independent of the health view. 20.4 touches the humidity tile, task check 3 and the README answer row. 20.5 was split from 20.4 after its plan halted on the withdrawal's design; it extends the 14-day prune of 20.1 (`FeedRetention`) and touches the home tile, task check 3 and the issue list. Neither edits Flow without a ruling.
- 20.3 also carries DW-366 (add a `screen_seconds` budget line for the `--screen` case's `decision-list.spec.ts`) and DW-368 (make `web/src/app/shell/changed-figures.spec.ts` deterministic on a slow machine: pass 20 times in a row or under CPU throttle in the Linux Playwright container, fail with the old wait). Before Epic 20's completion contract, the whole static job runs locally in the Linux container, with its result and minutes reported, because only one hosted run remains for feature work.
- Later steps must not change this view's shipped wording or layout; they may only add surfaces.
