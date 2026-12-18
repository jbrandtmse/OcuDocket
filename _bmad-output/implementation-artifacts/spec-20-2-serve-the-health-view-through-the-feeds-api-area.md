---
title: "Story 20.2: Serve the health view through the `Feeds` API area"
type: 'feature'
created: '2026-12-06'
status: 'done'
baseline_revision: 'b80252c687e52c99cd3f63494c74e52209c79eb8'
baseline_commit: 'b80252c687e52c99cd3f63494c74e52209c79eb8'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md'
warnings: ['oversized']
deferred:
  - summary: >-
      FeedsTest NO_ATTEMPT, NO_ERROR and WITH_ERRORS assert absolute OcuFeedEvent counts, so they pass only when no other class left feed events on the stack.
    evidence: |-
      Clean() removes only rows after the marks taken in OnBeforeAllTests, and the sibling FeedHealthTest.Events() counts every row. A class that leaves feed events behind would turn the NO_ATTEMPT test red in the one-stack tier 2 run (a false red, never a false green). Not observed: every run on e202 and e202c passed. Running the whole tier 2 list on one stack (ci/tier.sh 2) would settle it.
    location: >-
      src/OcuDocket/Test/Api/FeedsTest.cls, ci/tier2/feeds.test.sh
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** Story 20.1 counts the weather feed's attempts and errors in the raw KPI `OcuFeedHealth`, but no documented call serves them, so Sam's screen (Story 20.3) and any API or MCP caller have nothing to read and FR-31's health view has no contract.

**Approach:** Add `contract/feeds.json` (one call, `GET /v1/feeds`, with examples of its three states) first, then the area `OcuDocket.Api.Feeds` (prefix `feeds`, step `health-view`) that reads the KPI once through the KPI gate, works "counting since" from the latest restore or else the install, and answers in the envelope with every sentence from `OcuDocket.Text.Feeds`; pin it with a tier 1 contract test, a tier 2 class and a tier 2 HTTP script.

## Boundaries & Constraints

**Always:**
- Payload under `data` (schema `FeedHealth`, `additionalProperties: false`): `name` (catalog "Weather feed"), `countingSince` (an `Instant`), `attempts` and `errors` (each a `Figure`: text from `Formatter.Number`, value the raw count string), `types` (one `FeedErrorType` `{type, name, count}` for each failed outcome whose count is above 0, in the order of `FeedHealthKpi.Failed()`: `no-answer`, `refused-connection`, `unreadable-answer`; `name` from the catalog, `count` a `Figure`), `emptyLine` (string or null).
- `emptyLine` is the catalog's "No attempt has been made yet." when attempts is 0, "No attempt has failed." when attempts is above 0 and errors is 0, else null; `types` is `[]` whenever `emptyLine` is set. Counts only: no share, percentage or duration (AD-4, AD-20).
- The figures come from ONE `KpiGate.Read` of `FeedHealthKpi.Reads()` worked by `FeedHealthKpi.Counts()` (AD-4, AD-5). Each call reads afresh; the area keeps no cache (AD-14).
- `countingSince` = `Core.SavedCopy.RestoredAt()` when not empty, else `Core.Config.InstallEnded()`; with neither recorded the call answers `internal` (no guess).
- Every error is the error writer's `{code, message}`: a failed KPI read, a KPI whose cube class is not compiled (`FeedHealthKpi.Applied()` false) and a missing instant answer `internal`; no other code is added. No sign-in is the platform's bare 401 (the area handles none). With `health-view` off the area is not loaded: the path answers `not-found` like any unknown path and `feeds` is not a feature.
- New sentences go in `src/OcuDocket/Text/Feeds.cls` only (keys `feeds.<thing>.<part>`, US spelling, `ci/catalogs.py` clean); the two lines exactly as the ACs quote them.
- Tier 2 tests run only on ONE throwaway `ci/stack.sh` stack at a time, never on slot A; no live weather service (empty source or the `.invalid` pin).

**Never:**
- Edit `contract/codes.json`, `contract/common.json` (existing shapes suffice; see Design Notes) or any other contract file; edit `src/OcuDocket/Flow/**`, `src/OcuDocket/Store/**`, `src/OcuDocket/Api/{Decisions,Settings}*`, `release/steps`, `web/**` or another worktree.
- Change `FeedHealthKpi`, the cube, the retention, or the meaning of any existing key, field or code.
- Call the KPI framework in-process (`SC.Core.API.KPI.KpiApiImpl`), the product's `kpiissues`, or any KPI listing; read the clock.
- Add screen labels ("Counting since", "Attempts", "Errors"), the README part, or the screen area (Story 20.3).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| NO_ATTEMPT | Signed in, `health-view` on, no `OcuFeedEvent` row | 200, envelope; attempts `{text:"0",value:"0"}`, errors the same, `types` `[]`, `emptyLine` = render(`feeds.line.no-attempt`) | No error expected |
| NO_ERROR | Two `good` feed commands sent through the gate | attempts = SQL count of events, errors 0, `types` `[]`, `emptyLine` = render(`feeds.line.no-error`) | No error expected |
| WITH_ERRORS | Feed commands: 1 good, 2 no-answer, 1 unreadable-answer | attempts = SQL count; errors 3; `types` = [no-answer 2, unreadable-answer 1] in that order with catalog names; no refused-connection entry; `emptyLine` null; each figure equals the KPI's count through the gate and the call sent one request to the reader | No error expected |
| COUNTING_SINCE | `Since(restoredAt, installEnded)` for ("T1","T0"), ("","T0"), ("",""); and live | "T1", "T0", internal; live `countingSince` = `SavedCopy.RestoredAt()` when set, else `Config.InstallEnded()` | ("","") -> coded `internal` |
| READ_FAILS | `Payload` with a test KPI declaration whose KPI has no definition | No data | Coded `internal` (the router's error writer answers a coded error as 500 `{code, message}`, already pinned by `AreaTest`) |
| NOT_COMPILED | `Payload` with a test declaration whose cube class does not exist | No data | Coded `internal` |
| NO_SIGN_IN | HTTP `GET /ocudocket/api/v1/feeds` with no credentials, step on and off | 401, empty body | Platform's bare 401 |
| STEP_OFF | Steps `0 1` | Router resolves no area for `/v1/feeds`; signed-in HTTP GET answers 404 `{code:"not-found", message}`; status features lack `feeds` | not-found |
| STEP_ON_FEATURE | Steps `0 1 health-view` | Status features hold `feeds` (consumer `Api.Status`) | No error expected |
| WHOLE_BODY | Any 200 answer over HTTP and through the router | The body is exactly one JSON document starting with `{`, validating against `getFeeds` 200 (`ci/contract.py validate`): nothing (no `%request` dump) before or after it | No error expected |

</intent-contract>

## Code Map

- `contract/humidity.json`, `contract/status.json` -- the area file shape to copy: `openapi 3.1.0`, `info.title "OcuDocket API: <area>"`, one GET with `x-codeSamples` (curl `-u sam:ocudocket http://localhost:52773/ocudocket/api/v1/...`), 200 = `allOf` [`common.json#/components/schemas/Envelope`, `{required:[data], properties:{data:{$ref}}}`], `401` -> `common.json#/components/responses/Unauthorized`, `default` -> `common.json#/components/responses/Error`. `contract/decisions.json:20-120` -- named `examples` under the 200 content (`{summary, value: <whole envelope>}`) and `noneLeft` (`oneOf` string/null with a description) for a one-line state.
- `contract/common.json` -- `Envelope`, `Figure {text, value}`, `Instant` (pattern with Z), `Error`, `Unauthorized`: all reused. `contract/codes.json` -- `internal` 500 and `not-found` 404 suffice.
- `ci/contract.py` -- `check` (a path of `feeds.json` must be under `/v1/feeds`; kebab paths, camelCase properties; unique operationIds; schema names must be unique across files), `bundle`, `validate <file> <operationId> <status> <answer> [root]`, `validate-schema`. `ci/tests/contract-step-one.test.sh` -- the sibling tier 1 pin script to copy the shape of (python heredoc `pin()`, area-class regex pins at lines 104-121, synthetic answers through `validate`, mutants on a temp copy).
- `src/OcuDocket/Api/Humidity.cls` -- the sibling area: `Prefix`, `Step`, `Parameter Declaration`, `UrlMap` `<Route Url="/" Method="GET" Call="Read"/>`, `Read()` -> `..Reply(..Payload())`, `Payload(declaration)` (`$ClassMethod(declaration, "Reads")`, `KpiGate.Read`, error -> `Throw ##class(OcuDocket.Api.CodedError).%New("internal")`).
- `src/OcuDocket/Api/Area.cls` -- `Reply(data)` writes the envelope (state version from the request's context); `Prefixes()`, `Resolve()` load areas through `Core.Subclasses.ByPrefix` (step-aware), so a step-off area is unknown (404) and absent from features. `src/OcuDocket/Api/Status.cls` `Features()` -- unions the loaded prefixes (consumer of the new prefix).
- `src/OcuDocket/Ops/FeedHealthKpi.cls` (20.1, read only) -- `Applied()`, `Reads()` ([] while not applied), `Counts(values)` -> `{attempts, errors, types:{<outcome>: "<n>"}}` (count strings), `Failed()` (ordered failed outcomes from `Flow.Feed.Outcomes`), `KpiNameOf()` from `Parameter HealthName`.
- `src/OcuDocket/Product/KpiGate.cls` -- `Read(reads, .values)`: one request to the `OcuDocket Kpi Reader` item, which runs as `_Ensemble` (pinned by `ci/tests/kpi-one-reader.test.sh` (d)); the KPI framework is never called in this process, so no `%request` dump reaches the reply (the WHOLE_BODY row still pins it).
- `src/OcuDocket/Core/SavedCopy.cls:64-67` `RestoredAt()` (sibling folder `restore-time`, empty on the IPM path or before any restore) and `src/OcuDocket/Core/Config.cls:271-275` `InstallEnded()` (`^OcuDocket.Config("installEnded")`, the installer's last step; inside the saved copy, so a restore keeps the install's value). `Store/**` holds no install or restore instant.
- `src/OcuDocket/Text/Feeds.cls` -- 20.1's catalog (prefix `feeds`, step `health-view`), five `feeds.kpi.*` entries; extend it. `src/OcuDocket/Text/Formatter.cls` `Number`, `Figure`; `Text/Renderer.cls` `Render(key)`.
- `src/OcuDocket/Test/BI/FeedHealthTest.cls` -- the tier 2 sibling: `OnBeforeAllTests` (guard `Config.InstallEnded()`, `ReadingsFixture.StepOne()`, steps `"0 1 health-view"`, `Installer.RunDeclarations()`, marks), `Clean()` (`WeatherTest.CleanSince`, `DeleteMessages`, `Recompute.BuildCubes(0)`), `Send(outcome, instant, rows)`, ClassMethods `Now`, `Shift`, `Rows`, `Events(outcome)`, `HeaderTop`. `src/OcuDocket/Test/Api/Capture.cls` `Dispatch(url, method, .httpStatus, .contentType)` -- body through the router in-process. `src/OcuDocket/Test/Api/KpiAreaTest.cls:158` `ReaderMessages()`. `src/OcuDocket/Test/Api/HumidityTest.cls:33-42,491-505` -- a seam KPI declaration made with `Test.Core.ClassFixture` (`Source`, `Create`, `Remove`) for READ_FAILS.
- `ci/tier2/step-one.test.sh` -- the HTTP sibling: env `OCD_TIER_STACK`, `OCD_TIER_URL`, `OCD_TIER_ROOT`; `session()` through `ci/stack.sh session`; steps saved and put back in a trap; `bare_401`, `code_of`, `features_of`, `validate` helpers; prints `<name>_fails=<n>`.
- `ci/tier.sh` -- tier 2 = every `OcuDocket.Test.*Test` class plus every `ci/tier2/*.test.sh`, on one stack in the CI configuration (`release/steps` = `0`, the `.invalid` pin, so the weather item makes no fetch).
- `web/tools/gen-api.mjs` -- generates one type per schema and one `ApiClient` method per operationId from the bundle (`web/src/generated/`, gitignored); the new operation is `getFeeds`.

## Tasks & Acceptance

**Execution:**
- [ ] `contract/feeds.json` -- new, written first: `/v1/feeds` GET `getFeeds` (summary, curl sample), 200 envelope with `data` `$ref` `#/components/schemas/FeedHealth`, 401, default; schemas `FeedHealth` and `FeedErrorType` per Always (`type` enum of the three failed outcomes; descriptions name the one-line states as catalog sentences); three 200 `examples` `no-attempt`, `no-error`, `with-errors` (asOf `2026-12-11`, dataset `supplied`, the catalog's exact texts) -- the contract precedes both sides (AD-14).
- [ ] `src/OcuDocket/Text/Feeds.cls` -- add `feeds.weather.name` "Weather feed", `feeds.type.no-answer` "No answer", `feeds.type.refused-connection` "Connection refused", `feeds.type.unreadable-answer` "Answer that could not be read", `feeds.line.no-attempt` "No attempt has been made yet.", `feeds.line.no-error` "No attempt has failed."; update the class doc -- all from UX EXPERIENCE.md lines 569/776 and the ACs.
- [ ] `src/OcuDocket/Api/Feeds.cls` -- new area extending `OcuDocket.Api.Area`: `Prefix "feeds"`, `Step "health-view"`, `Parameter Declaration = "OcuDocket.Ops.FeedHealthKpi"`, route `/` GET `Read` -> `..Reply(..Payload())`; `Payload(declaration)`: not `Applied()` -> internal; one `KpiGate.Read` (error -> internal); `Counts`; `Shape(counts, ..Since(SavedCopy.RestoredAt(), Config.InstallEnded()))`. `Since(restoredAt, installEnded)` and `Shape(counts, since)` are pure (no read, no clock) -- extends `Api.Humidity`'s pattern (Rule 2).
- [ ] `ci/tests/contract-health-view.test.sh` -- new tier 1 pin script (shape of `contract-step-one.test.sh`): `feeds.json` holds exactly `/v1/feeds` GET `getFeeds` with the envelope, 401, default, no `security` override, and the bundle holds it; each of the three examples validates and holds its state (no-attempt: `types` empty and the line; no-error: attempts above 0; with-errors: `emptyLine` null and types in Failed order); synthetic answers refused with their FAIL line (a `type` outside the enum, a `countingSince` without Z, an extra field, `types` missing); `Api/Feeds.cls` extends Area, `Prefix "feeds"`, `Step "health-view"`, serves exactly `/` GET; the catalog's two line entries equal the ACs' quoted sentences and the four names equal UX's; then one mutant per pin group goes red.
- [ ] `src/OcuDocket/Test/Api/FeedsTest.cls` -- new tier 2 class, STACK ONLY, lifecycle as `FeedHealthTest` (reusing its ClassMethods, its `Send` repeated as an instance method), each test cleaning what it wrote: NO_ATTEMPT (asserts no stored event first), NO_ERROR, WITH_ERRORS (with `ReaderMessages` +1 and figures equal to a direct `KpiGate` read), COUNTING_SINCE, READ_FAILS and NOT_COMPILED (seam declarations from an XData via `ClassFixture`, removed after), STEP_OFF and STEP_ON_FEATURE (steps put back in every path), WHOLE_BODY through `Capture.Dispatch` (200, content type `application/json`, the body's first character `{` and last `}`, and `{}.%FromJSON(body)` parses it). Assertions compare sentences to `Renderer.Render(key)`, never literals (AD-22).
- [ ] `ci/tier2/feeds.test.sh` -- new HTTP script (shape of `step-one.test.sh`; prints `feeds_fails=<n>`): NO_SIGN_IN with the step off and on; STEP_OFF 404 `not-found` and no feature; then (session: `ReadingsFixture.StepOne()`, steps `0 1 health-view`, `Installer.RunDeclarations()`, event marks) STEP_ON_FEATURE; NO_ATTEMPT (precondition: SQL count of events is 0) and WITH_ERRORS (one good and one no-answer feed command through `Flow.Gate.Send` with `WeatherTest.Feed`, instant from `Core.Clock.Now()`) each 200, validating against `getFeeds` 200 and WHOLE_BODY (first byte `{`, `json.loads` of the whole bytes); `countingSince` equals the status call's `restoredAt` when not null, else `Config.InstallEnded()` read in a session; a trap removes its events (`WeatherTest.CleanSince`), rebuilds the cubes and calls `ReadingsFixture.Restore()`.

**Acceptance Criteria:**
- Given Story 20.1 is merged, when `contract/feeds.json` is added before the area, then `ci/contract.py check` passes, the bundle holds `/v1/feeds`, and its `FeedHealth` declares the plain name, the counting-since instant, attempts, errors and one count per error type that has any as figures, and the two one-line states as catalog sentences (`contract-health-view.test.sh`).
- Given a signed-in caller, when it calls `/ocudocket/api/v1/feeds`, then the answer comes from the KPI through the one KPI reader and the matrix rows NO_ATTEMPT, NO_ERROR, WITH_ERRORS, COUNTING_SINCE and WHOLE_BODY hold against a live instance, and every sentence equals its `feeds.*` catalog entry.
- Given a call with no sign-in, or `health-view` off, or a KPI read that fails, when it reaches `/ocudocket/api/v1/feeds`, then the answers are the bare 401, `not-found`, and `internal` respectively, each error in the one shape.
- Given `health-view` on, when the status call answers, then `features` includes `feeds`; with it off it does not.
- Given the change, when every contract test (`ci/tests/contract*.test.sh`) and the generated-client checks run, then all pass and the generated client has `getFeeds`.

### Review Findings

Code review 2026-12-06 (cr-1; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 34 raw findings: 13 edge, 7 auditor, 5 gap, 9 blind; 11 entries, all patched; 20 rejected lines below). Each entry: severity, fix-risk, footprint, spec-status.

- [x] [Review][Patch] `countingSince` can be later than attempts the counts hold: after a repeat IPM install with no restore, `InstallEnded` moves while the earlier install's `OcuFeedEvent` rows stay counted (U-113), so the view claims a later start than its counts (AD-20 "says since when it counts", AC 1 "the instant counting started"). Design Note 1's cause is wrong: `ci/stack.sh reload` puts the saved copy back (no event survives) and the new capture clears `restore-time`, so the Docker path and the demo are exact. Fix: the instant is never later than the oldest stored attempt (`MIN(%EXACT(attemptedAt))`, read only, `%ExecDirectNoPriv` as `Api.Humidity`/`Api.Lots` do) [src/OcuDocket/Api/Feeds.cls:52, :63] (med; fix-risk low: one read-only query with an area precedent, every other path unchanged; in-story; spec-bound to the Always line, patched on the lead's instruction) -- fixed: `Since(restoredAt, installEnded, firstAttempt)` and `FirstAttempt()`; contract `countingSince` description; `TestAnAttemptOlderThanTheInstantMovesCountingSinceBack` and three pure rows
- [x] [Review][Patch] `ci/tier2/feeds.test.sh` cannot put back what `ReadingsFixture.StepOne` changed: the reconciler's pause and the saved install record live in process-private globals of the prepare session, so `ReadingsFixture.Restore()` in the trap's session finds nothing and the reconciler stays stopped for every later script and on a reused stack [ci/tier2/feeds.test.sh:66, :185] (med; fix-risk low; in-story; clear) -- fixed: the preparing session records `FeedsTest.Running()` first; the clean-up calls `FeedsTest.StartAgain` and fails the script when the reconciler and the weather item do not run as before
- [x] [Review][Patch] The weather item is a second writer of feed events: on a stack installed with step 1 and a weather source (the `.invalid` pin included) it attempts at once and every 10 minutes, so a failed event can land between the clean-up and the exact counts of `FeedsTest` and the script (false red; CI is safe only while `release/steps` is `0`) [src/OcuDocket/Test/Api/FeedsTest.cls:79, :169] (med; fix-risk med: production item control, the reconciler pause pattern; in-story; clear) -- fixed: `StopWeather` after the declarations (class and script), `StartAgain` at the end
- [x] [Review][Patch] `FeedsTest` compares the two one-line sentences with literals, against its own class doc and the Task line (AD-22); the tier 1 script already pins the wording [src/OcuDocket/Test/Api/FeedsTest.cls:278] (low; fix-risk low; in-story; clear) -- fixed: the two literal assertions removed
- [x] [Review][Patch] The `getFeeds` summary says "since the latest restore" and leaves out the install fallback that `countingSince` states [contract/feeds.json:11] (low; fix-risk low; in-story; clear) -- fixed
- [x] [Review][Patch] Docs say the class and the script remove what they stored; both remove every stored feed event, and the script header leaves out the step-off byte comparison [ci/tier2/feeds.test.sh:4, :18, src/OcuDocket/Test/Api/FeedsTest.cls:1, :147] (low; fix-risk low; in-story; clear) -- fixed
- [x] [Review][Patch] `FeedsTest.CleanAfter` repeats `FeedHealthTest.DeleteMessages`' query and delete loop (Rule 2, no stated reason): extend the sibling with a class method that takes the header mark [src/OcuDocket/Test/Api/FeedsTest.cls:202, src/OcuDocket/Test/BI/FeedHealthTest.cls:126] (low; fix-risk low; in-epic; clear) -- fixed: `FeedHealthTest.DeleteMessagesAfter(headerMark, foreign)`, called by `DeleteMessages` and `FeedsTest.CleanAfter`
- [x] [Review][Patch] `AssertCounts`' doc says it asserts the instant and answers the data; it does neither [src/OcuDocket/Test/Api/FeedsTest.cls:270] (low; fix-risk low; in-story; clear) -- fixed
- [x] [Review][Patch] `$$$AssertNotEquals(expected, "")` in the counting-since test cannot fail once `Guard()` passes (Ready requires `InstallEnded`) [src/OcuDocket/Test/Api/FeedsTest.cls:336] (low; fix-risk low; in-story; clear) -- fixed: removed
- [x] [Review][Patch] WHOLE_BODY's own property (nothing before or after the document) was never observed red: name and apply its mutation, write the `mutation:` line (Rule 19) [src/OcuDocket/Test/Api/FeedsTest.cls:474] (low; fix-risk low; in-story; clear) -- fixed: mutation applied, observed red, line written under Verification
- [x] [Review][Patch] The script's scratch folder is made before the step list is read, so that early exit leaves it behind (no trap yet) [ci/tier2/feeds.test.sh:48] (low; fix-risk low; in-story; clear) -- fixed: made after the read

Rejected:
- `maybe-false` A product 500 on one of the two KPI reads (`noValue`) while the other answers could serve a wrong one-line state (edge, blind): if real it is transient (the next state version refetches) and low; settle it by observing a 500 on one feed-health read while the other succeeds, during a cube build.
- `low` Two reads straddling a cube build can give attempts 0 with errors 1 (edge): a first-attempt race of milliseconds, healed by the refetch that follows the command's state version; a guard changes the specified line rule.
- `low` Cube class removed between the two `Applied` checks (edge): only at uninstall; `Reads` re-checks.
- `false` A `restore-time` that is not an instant (edge): `docker/before-start.sh` writes it with `now`, in the Instant form; `container-scripts.test.sh` pins it.
- `low` The restore-time test writes back the trimmed line, outside `Try` (edge, blind, auditor): the file holds one line; a fake stays only if the process dies mid-test on a throwaway stack; backup hooks add complexity.
- `false` The saved copy folder may not be writable (edge): the test passes on every `ci/stack.sh` stack (stack e20r, this review).
- `low` `ReadingsFixture.Mark` answers -1 for an unreadable table, so a clean-up would remove every weather-source row (edge, twice): the table exists once `StepOne` ran; the sibling uses the same helper.
- `low` The message-header query's failure is silent (edge): theoretical; a guard for a read of a system table.
- `false` Another process reading a KPI during `Payload` breaks the one-request count (edge): only API areas call `KpiGate`, and nothing calls the API during a class run.
- `false` The steps node with subnodes only (edge): nothing writes below `^OcuDocket.Config("steps")`.
- `low` `check_body` prints a traceback on a missing field (edge): the state is red either way, as the earlier review found.
- `low` `web/tools/generators.test.mjs` edited although the Never list names `web/**` (auditor): AC 5 needs it; fixing it means editing the spec. It is the only web change and it is right (30 of 30).
- `low` The spec's `deferred:` item, Residual risks and DW-411 still read open after QA closed it (auditor, gap): a spec and ledger edit; the lead's adjudication closes DW-411 (resolved by QA, `EventMark` 0 and `clear_events`).
- `low` The live counting-since assertion computes its expectation by the code's own rule (gap): the restore branch is pinned by the restore-time test, and the floor by the new test.
- `low` The restore-time test asserts nothing where no saved copy folder exists (gap): every `ci/stack.sh` stack has one; the IPM path has no restore by design.
- `false` `cmp -s` passes on two empty bodies (gap): the `code_of` check on the line before fails first.
- `low` The bare 401 has no mutation line (gap): the platform's answer, no code of ours to mutate, as recorded.
- `low` `EventMark` is always 0 and could be dropped (blind): a refactor with no harm named.
- `low` `attempts`, `errors` and `FeedErrorType.type` have no description (blind): `FeedHealth`'s description and the KPI's served definition (`feeds.kpi.*`) say what they count.
- `low` The schema does not refuse a line with types (blind): the server rule is pinned by the class and the script; an object-level `oneOf` risks the generated client.

### Rework 1 (lead smoke, 2026-12-07)
- [x] [Smoke] `python/tests/test_lots_source.py` `ConstantSqlTest.test_the_reads_with_no_constant_sql_text_equal_the_frozen_list` fails: the review's new read in `src/OcuDocket/Api/Feeds.cls` `FirstAttempt()` (line 65) builds its table name with `$Parameter("OcuDocket.Flow.Feed", "EventObject")`, which the owner's constant-SQL pin (U-96, DW-363) reads as non-constant text. Make the SQL text constant (a literal table name, or a parameter of `Api.Feeds` itself, as `Product/FeedRetention.cls` does with `..#ReadingsObject`); never add the read to the frozen non-constant list. Keep `FirstAttempt()`'s behavior and its tests.
- [x] [Smoke] `ExecDirectNoPrivAllowListTest.test_the_reads_of_the_product_code_equal_the_list_of_the_story` fails: list `"Api/Feeds.cls": 1` in `ALLOWED` with a comment line naming Story 20.2's read (the oldest stored feed attempt, constant SQL text) and its veto item U-117 (owner condition U-56), as Story 20.1's line does. Then `bash ci/tests/python-unit.test.sh` must pass (820 tests).

### Review Findings (cr-2, rework re-review, 2026-12-07)

Re-review of the rework range `b80252c6..HEAD` plus the working tree (layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 12 raw findings: 7 blind, 3 edge, 1 gap, 1 auditor; 2 entries, both low, both patched; 7 rejected lines below, covering 8 raw findings). Checklist: both [Smoke] items confirmed fixed (`ConstantSqlTest` and `ExecDirectNoPrivAllowListTest` pass; `bash ci/tests/python-unit.test.sh` 820 tests). Each entry: severity, fix-risk, footprint, spec-status.

- [x] [Review][Patch] `Api.Feeds` `Parameter EventObject` repeats `OcuDocket.Flow.Feed`'s value and no tier 1 check ties them: a rename on the writer's side (`Flow/**` is Epic 10's) leaves `FirstAttempt()` reading a table that does not exist, so every `/v1/feeds` call answers `internal`, caught only by a tier 2 run [src/OcuDocket/Api/Feeds.cls:22, :68; ci/tests/contract-health-view.test.sh] (low; fix-risk low: a source pin and three mutants in the story's tier 1 script, `Flow/**` unedited; in-story; clear) -- fixed: pin (e) "Feeds reads the feed command's event table" (12 lines with its mutants); the script passes 31 of 31; the Auto Run Result's residual risk on `EventObject` is closed
- [x] [Review][Patch] The rework's mutation line sits inside the cr-1 (stack `e20r`) block and says the mutants were applied to the working tree, which the spec's Mutations paragraph rules out [spec ## Verification] (low; fix-risk low: the sanctioned Verification edit, Rule 19; in-story; clear) -- fixed: moved to its own "Rework 1" entry under Verification, with the deviation recorded and the non-destructive re-observation

Rejected:
- `false` Nothing ran the changed `FirstAttempt()` on a live instance (blind): the SQL text is `"SC_Data." _ ..#EventObject`, a compile-time constant equal to the old run-time `$Parameter` value, so the statement sent is byte-identical; slot A holds the tree's `Api/Feeds.cls` and compiles it (`ck`, this review), and CI tier 2 runs `FeedsTest` on every `src/*` change.
- `false` cr-1's own patches (`d3bdf52f`) had no independent review because the baseline is `b80252c6` (blind, edge): the lead set the rework baseline; read wider here, `Since`'s floor compares two instants of one validated form (`Flow.Feed` refuses any other `AttemptedAt`), `FirstAttempt` fails closed (`internal`), and the test helpers (`StopWeather`, `StartAgain`, `Running`, `DeleteMessagesAfter`) touch only the throwaway stack: no HIGH.
- `low` The 2026-12-07 triage block's counts (low 4, false 4) do not match its rows (3 and 5), one claim graded two ways (blind): the fix edits the spec's triage log.
- `low` The Auto Run Result, Residual risks, Veto items, the "Counting since -- source" paragraph and Decision 1 still state the pre-floor rule (blind): the fix edits the spec; the Spec Change Log entry of 2026-12-07 records the supersession, and the tier 1 pin below closes the Auto Run Result's residual risk on `EventObject`.
- `low` Files changed and Footprint extensions omit `python/tests/test_lots_source.py` and cr-1's `src/OcuDocket/Test/BI/FeedHealthTest.cls`; the veto lists omit the new read (blind): the fix edits the spec; both paths are reported as footprint extensions in this review's closing summary, and U-117 was raised and answered (`keep`).
- `low` The new `dev_complete` cycle-log line lacks `loc_added`/`loc_removed` and writes `rework=1`, not `rework_iteration=1` (blind): the cycle log is the lead's; a review stage writes no cycle-log entry.
- `low` AC 3's bare 401 has no `mutation:` line, and the 401 comes from `module.xml`'s `AutheEnabled="32"`, not only the platform (gap): outside the rework range and not HIGH; cr-1 adjudicated it; observing it red needs a stack with the web application changed.

## Spec Change Log

- 2026-12-07 (lead, rework 1, trigger smoke): code review cr-1 moved "counting since" back to the oldest stored feed attempt (Api.Feeds.Since gains a third argument; FirstAttempt reads it). That supersedes the Always line "RestoredAt else InstallEnded" and Design Note 1's caveat: the served instant is the latest restore, else the install, never later than the oldest stored attempt (veto item U-117). The lead's python-unit run then found the new read not constant and not listed (two [Smoke] items above).

## Review Triage Log

### 2026-12-06 -- Review pass
- verdicts: 34 findings -- high 0, medium 1, low 12, false 20, maybe-false 1
- findings:
  - `[false]` `[reject]` Intent auditor: area errors (`internal`) asserted only at Payload, not on the wire -- the router's error writer answers a coded error as `{code, message}`, pinned by `AreaTest` (spec READ_FAILS row); nothing here changes it.
  - `[false]` `[reject]` Intent auditor: the HTTP script has no error cases -- the matrix gives READ_FAILS, NOT_COMPILED and a missing instant to the tier 2 class (they need test declarations); the script holds the wire states.
  - `[false]` `[reject]` Intent auditor: `features` holds `feeds` as a side effect -- AC 4 requires it.
  - `[false]` `[reject]` Intent auditor: `errors > 0` with every type at 0 answers an empty `types` and null `emptyLine` -- `Counts` makes `errors` the sum of the failed types' counts, so errors above 0 means a type above 0.
  - `[false]` `[reject]` Intent auditor: tier 1 area-class pins are regexes on source text -- they pin shape only by design; behavior is pinned by the class and the script.
  - `[false]` `[reject]` Intent auditor: most behavior is tested below HTTP -- the class tests the pure `Since` and `Shape` and the router; the script tests the wire.
  - `[low]` `[reject]` Intent auditor: `web/tools/generators.test.mjs` edited although the intent says never edit `web/**` -- the file is not contended and not the screen area; `web.test.sh` (a Verification command) cannot pass without the count 20 -> 21 (Rule 19: update the test of a shared surface). Recorded under Decisions.
  - `[false]` `[reject]` Intent auditor: tier 2 mutations are prose only -- Rule 19 records them in the spec.
  - `[low]` `[patch]` Blind: the generators test asserts `getFeeds` but not the two new types -- added `FeedHealth` and `FeedErrorType` to its type list; the generators test passes (30).
  - `[low]` `[patch]` Blind: mutant "the count of a type is a plain string" edits `attempts` -- renamed to "the attempts are no longer a Figure" (it stays red on its pin).
  - `[low]` `[reject]` Blind: Shape and Since tests run without `Guard()` and fail with a catalog error on an unprepared instance -- the class runs on a stack only; a red either way; a guard adds a branch for no reachable case.
  - `[false]` `[reject]` Blind: no end-to-end `refused-connection` test and `errors > 0` with empty types -- the type list is the `Failed()` order exercised by `Shape` for all three; the second state is unreachable (see above).
  - `[low]` `[reject]` Blind: the script's counting-since check reads `errors.json` and then reports a misleading message when the earlier branch failed -- the earlier branch's failure is already reported; a guard adds code for a diagnostic.
  - `[low]` `[reject]` Blind: the script's clean-up is silent on failure -- the next run's precondition names the stored events; `ci/tier2/step-one.test.sh` cleans the same way.
  - `[low]` `[reject]` Blind: two cube rebuilds per test -- 20 s for the class, the same pattern as the sibling `FeedHealthTest`.
  - `[false]` `[reject]` Blind: the contract lacks 404 and 500 -- `default` references the common Error response, as in every sibling area file.
  - `[false]` `[reject]` Blind: the spec's mutation text repeats the plan's -- a finding whose fix edits the spec is rejected.
  - `[low]` `[reject]` Blind: one over-long doc comment line in `FeedsTest` -- rewrapped in passing; cosmetic.
  - `[false]` `[reject]` Edge: the class never asserts the content type -- in-process the type is the web server's; the script asserts it over HTTP (class doc says so).
  - `[false]` `[reject]` Edge: attempts 0 with errors above 0 serves the no-attempt line -- needs the KPI to give errors without attempts; both come from the one cube.
  - `[false]` `[reject]` Edge: an empty catalog line is served as an empty state -- the catalog is loaded with the step; `Render` of a missing key is pinned by the catalog tests.
  - `[false]` `[reject]` Edge: an instant not in ISO form -- both instants are written by committed code in that form; the script validates the live value.
  - `[false]` `[reject]` Edge: a non-numeric count -- `Counts` makes every count `+value`.
  - `[false]` `[reject]` Edge: `OnAfterAllTests` restores the fixture when not Ready -- the sibling `FeedHealthTest` does the same; `Restore` is idempotent.
  - `[false]` `[reject]` Edge: `ClassFixture.Source` with Step empty -- the planned behavior (Design Note 7).
  - `[false]` `[reject]` Edge: `check_body` crashes on a malformed body -- the failing line then shows the traceback; the run is red either way.
  - `[low]` `[reject]` Edge: the counting-since check runs on empty input after a failed send -- a second failure line for one cause.
  - `[low]` `[reject]` Edge: an empty `events()` is reported as a stack holding events -- a red either way, with a less exact line.
  - `[medium]` `[patch]` Gap: the restore branch of the live `countingSince` is not pinned in CI (the expected value is computed with the same two calls) -- added `TestTheLiveCallCountsSinceTheRecordedRestoreTime` (writes the restore time into the saved copy's folder, calls Payload, puts the file back); mutation recorded; passes on e202 and e202c.
  - `[maybe-false]` `[defer]` Gap: absolute event counts depend on a stack with no other feed events -- deferred as medium (unverified); `ci/tier.sh 2` over the whole list would settle it.
  - `[low]` `[patch]` Gap: AC 3 bare 401, AC 4 features and AC 5 generated client have no `mutation:` line -- written (AC 4 and AC 5 mutations applied and observed red; AC 3 is the platform's, no code of ours to mutate).
  - `[false]` `[reject]` Gap: `TestTheWholeBodyIsOneJsonDocument` never asserts the content type -- see Edge row; asserted over HTTP.
  - `[low]` `[patch]` Gap: tier 1 mutant name mismatch -- same root cause as the Blind finding on that mutant; patched once.
  - `[false]` `[reject]` Gap: area-class regex pins are not behavior verification -- see the Intent row.

### 2026-12-07 -- Review pass (rework 1, follow-up pass; the two [Smoke] items)
- verdicts: 8 findings -- high 0, medium 0, low 4, false 4, maybe-false 0
- findings:
  - `[low]` `[reject]` Blind, Edge, Gap: `Api.Feeds` `Parameter EventObject` repeats `OcuDocket.Flow.Feed`'s value and nothing compares the two -- the live `TestAnAttemptOlderThanTheInstantMovesCountingSinceBack` reads the real table through `FirstAttempt()` and fails on a drift; `Api.Humidity` and `Product.FeedRetention` use the same own-parameter pattern the pin asks for; a new cross-class pin is more than a direct correction.
  - `[low]` `[reject]` Blind: the spec body (Always line, COUNTING_SINCE row, Design Note 1) still states the superseded counting-since rule -- the fix edits this build's spec; the Spec Change Log entry of 2026-12-07 records the supersession.
  - `[low]` `[reject]` Blind: the new mutation line says "applied on the tree" and the `ALLOWED` entry sits after the `Product/*` entries -- both are true as written (applied, observed red, reverted, tree byte-identical) and the dict is compared by equality, so order does not matter.
  - `[false]` `[reject]` Blind: `review_loop_iteration` and `followup_review_recommended` unchanged after a rework -- no bad_spec loopback happened in this pass and no `high` was patched, so both stay as they are.
  - `[false]` `[reject]` Edge: an empty `attemptedAt` makes the minimum empty and the floor skipped -- `OcuDocket.Flow.Feed` always writes the instant with the event; no row without one is reachable.
  - `[false]` `[reject]` Edge (claim): the mutation line is testimony and the 820-test run was not reproduced -- `bash ci/tests/python-unit.test.sh` was run on the tree in this pass and printed 820 tests passing.
  - `[false]` `[reject]` Gap, other finding: the repeated parameter value has no test -- same claim as the first row (the gap layer itself notes the repo pattern); no gap in the two pins.
  - `[false]` `[reject]` Intent auditor (descriptive): the rework touches only static Python pins and one parameter token, not the wire -- the served SQL text is byte-identical (`OcuFeedEvent`), and the tier 2 class and script pinned the behavior in the earlier pass; this pass's scope is the two [Smoke] items.

## Design Notes

**Superseded at review (cr-1, 2026-12-07):** "counting since" is the latest restore, else the install, never later than the oldest stored feed attempt (`Api.Feeds.Since` with `FirstAttempt()`, veto item U-117). Where a note below says `RestoredAt` else `InstallEnded` alone, or names the repeat-install caveat, the Spec Change Log entry of 2026-12-07 governs.

**Governing ADs:** AD-3 (no clock read; instants from the saved-copy and install records), AD-4 (one KPI reader; counts, no share), AD-5 (the KPI over OcuDocket's own cube), AD-12 (restore time in the sibling folder; install record inside the saved copy), AD-14 (contract first, envelope, one error shape, features = loaded prefixes, no area refetches or caches), AD-15 (server writes every sentence; each figure its own field; clock time its own field), AD-16 (bare 401), AD-20 (counts since the latest restore; one line for no attempt or no error), AD-22 (tiers; tests name states), AD-23 (step `health-view`, `ci/stack.sh` only).

**Counting since -- source (read only):** the latest restore is `OcuDocket.Core.SavedCopy.RestoredAt()` (the sibling folder's `restore-time`, written by the before-start command at a restore, AD-12; the status call's `restoredAt`); the install is `OcuDocket.Core.Config.InstallEnded()` (`^OcuDocket.Config("installEnded")`, written by `Installer.Install()` as its last step). Nothing in `Store/**` records either. On the Docker path the weather service makes no fetch before ready (after the capture), so no event predates either instant; with every event kept (U-113) the counts are exactly "since the latest restore".

**Decided in-stage (each reversible inside this story):**
1. *Install instant = `InstallEnded`*, not `InstallStarted` or `CapturedAt`: it is the "install" record both paths share (the IPM path has no capture). A repeat install (`ci/stack.sh reload`, an IPM upgrade) moves it while the earlier events stay counted, so after a repeat install with no restore the counts can include attempts from before `countingSince` (inference; dev and upgrade paths only, never the demo's daily install).
2. *Neither instant recorded -> `internal`*: an instance whose install never ended does not serve; no guess.
3. *Cube class not compiled -> `internal`* (unlike `Api.Humidity`'s null readings): "No attempt has been made yet." would be a false claim. With `health-view` on, the install compiles the cube or stops (20.1 Design Note 5).
4. *Type names served by the server* (`types[].name`), with the stable `type` id beside them, so Story 20.3 composes server text only (AD-15). Labels "Counting since", "Attempts", "Errors" are screen strings and stay with 20.3.
5. *`emptyLine`* (string or null) follows `decisions.json`'s `noneLeft`; `types` is always present (an empty array with a line).
6. *No signature seam lines* (`ci/seams.txt`) are added: `contract-health-view.test.sh` pins the shape; smaller is better.
7. *Seam declarations for READ_FAILS / NOT_COMPILED* are made at run time from XData (as `HumidityTest`), with `Step` empty so no install loads them.

**Contract additions (grant, option (a)):** only the new file `contract/feeds.json`. No `codes.json` or `common.json` entry: the errors are the existing `internal` and `not-found`, and `Envelope`, `Figure`, `Instant`, `Error` and `Unauthorized` are reused as they are.

**Platform leads:** `KpiApiImpl.GetKpiValue` dump -- not reachable (the read is in the reader item's job); WHOLE_BODY pins it over HTTP and through the router. `kpiissues` -- not called by this area; the reader item's account (`_Ensemble`) makes the only product KPI call, as for `/v1/kpis` and `/v1/humidity`; the HTTP test runs as `sam`. DDL `TIMESTAMP` -- no SQL in the area; both instants are stored text, ISO 8601 UTC.

**All stations failed (R2-9):** such an attempt is stored `good`, so it counts as an attempt and never as an error; a lasting station outage reads as "No attempt has failed." here and shows only in the feed messages. The counts are what `OcuFeedEvent` records.

**Rule 2 (extend, don't copy):** `Api.Humidity` (area shape, `Payload(declaration)`, internal on a failed read), `FeedHealthKpi.Reads/Counts/Failed/Applied`, `KpiGate.Read`, `Formatter.Number/Figure`, `Renderer.Render`, `SavedCopy.RestoredAt`, `Config.InstallEnded`, `Text/Feeds.cls` (extended), `FeedHealthTest` (ClassMethods reused; the unit-test lifecycle hooks are repeated, since inheriting the class would run its 14 tests again), `KpiAreaTest.ReaderMessages`, `Test.Api.Capture`, `Test.Core.ClassFixture`, `ReadingsFixture.StepOne/Restore`, `WeatherTest.Feed/CleanSince`, `step-one.test.sh` and `contract-step-one.test.sh` (script shape copied: committed scripts are self-contained by convention).

**Integration ACs (Rules 1-2):** consumer `OcuDocket.Api.Status.Features()` reads the loaded areas and lists `feeds` with the step on, not with it off (STEP_ON_FEATURE, STEP_OFF; observable in `GET /v1/status`). Consumer `web/tools/gen-api.mjs` reads `contract/feeds.json` from the bundle and produces `getFeeds` (Verification). Consumes: Story 20.1 (`FeedHealthKpi`, `Text/Feeds.cls`, the feed-health cube), Epic 7 (`OcuFeedEvent`, `Flow.Feed`, `WeatherTest` helpers), Story 1.2 (`Api.Area`, router, error writer, envelope), Story 1.12 (`SavedCopy`, `Config`). Consumed-by: Story 20.3 (the "Data feed health" view reads `getFeeds` through the generated client and shows `name`, `countingSince` via the clock helper, `attempts`, `errors`, `types` or `emptyLine`).

**Ledger inbox:** none.

**Veto items (for the lead):** public text added to `Text/Feeds.cls`: the two one-line states "No attempt has been made yet." and "No attempt has failed." (quoted by the ACs and UX), and "Weather feed", "No answer", "Connection refused", "Answer that could not be read" (UX EXPERIENCE.md lines 569 and 776). Decision 1 (repeat-install caveat of "counting since").

**Footprint extensions:** `contract/feeds.json` (contended, granted), `src/OcuDocket/Text/Feeds.cls`, `src/OcuDocket/Test/Api/FeedsTest.cls`, `ci/tests/contract-health-view.test.sh`, `ci/tier2/feeds.test.sh`. In footprint: `src/OcuDocket/Api/Feeds.cls`.

**Rule 3:** user-facing API: `ci/tier2/feeds.test.sh` makes real HTTP requests (status code, body, contract validation).

## Verification

All stack commands run with `TMPDIR=<tmp>/claude-501/-~-git-contests-contest-50-OcuDocket/8e547d87-0644-45ca-82e0-0fbe550f87b1/scratchpad` exported (call it `$TMPDIR`), from the worktree root, each with `timeout: 600000`; at most one stack exists at a time; output of long runs goes to a log under `$TMPDIR`.

**Commands:**
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`: IRIS 2026.1, web 52860), then `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of `Text/Feeds.cls`, `Api/Feeds.cls`, `Test/Api/FeedsTest.cls` -- expected: clean compile.
- (loop) `python3 -I ci/contract.py check && python3 -I ci/clock.py check && python3 -I ci/catalogs.py check` -- expected: no finding, PASS.
- (loop) `bash ci/tests/contract-health-view.test.sh` -- expected: every PASS, exit 0.
- (loop) `bash ci/stack.sh up --name e202 --env 'OCUDOCKET_STEPS=1 health-view' --env OCUDOCKET_WEATHER_SOURCE= > "$TMPDIR/e202.log" 2>&1; echo rc=$?` (after edits: `bash ci/stack.sh reload --name e202`) -- expected: rc=0, attempt=1; `bash ci/stack.sh info --name e202` gives `url=`.
- (loop) One `bash ci/stack.sh session --name e202 SC` running `##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test", "OcuDocket.Test.Api.FeedsTest", "/nodelete")` -- expected: all pass, methods run equal the class's Test methods; then the same again -- all pass.
- (loop) `OCD_TIER_STACK=e202 OCD_TIER_URL="$(bash ci/stack.sh info --name e202 | sed -n 's/^url=//p')" OCD_TIER_ROOT="$PWD" bash ci/tier2/feeds.test.sh` before any restore (install branch of `countingSince`), then `bash ci/stack.sh restore --name e202` and the script again (restore branch), then FeedsTest once more after the script -- expected: `feeds_fails=0` each time, FeedsTest all pass.
- (once) One session per class on `e202`, each in its own tool call: `OcuDocket.Test.BI.FeedHealthTest`, `OcuDocket.Test.Api.StatusTest`, `OcuDocket.Test.Api.StepOneAreasTest`, `OcuDocket.Test.Api.AreaTest` -- expected: all pass. Then `bash ci/stack.sh down --name e202`.
- (once) CI configuration: `bash ci/stack.sh up --name e202c > "$TMPDIR/e202c.log" 2>&1; echo rc=$?` (release steps `0`, `.invalid` pin), then `ci/tier2/feeds.test.sh` first and `FeedsTest` second (reverse order), then `ci/tier2/step-one.test.sh` -- expected: all pass; record the seconds of FeedsTest and of the script (tier 2 job budget, 20 minutes); `bash ci/stack.sh down --name e202c`; `docker compose ls -a` shows no `ocd-epic-20-*` project.
- (once) `bash ci/tests/contract.test.sh`, `bash ci/tests/contract-content.test.sh`, `bash ci/tests/contract-step-one.test.sh`, `bash ci/tests/contract-step-2a.test.sh`, `bash ci/tests/kpi-one-reader.test.sh`, `bash ci/tests/catalogs.test.sh`, `bash ci/static-checks.sh`, `bash ci/tests/signature.test.sh`, `bash ci/tier.sh 2 --list` (lists `FeedsTest` and `feeds.test.sh`) -- expected: each passes.
- (once) Generated client: `(cd web && node tools/generate.mjs) && grep -c 'getFeeds' web/src/generated/api.ts` -- expected: at least 1; then `bash ci/tests/web.test.sh > "$TMPDIR/web.log" 2>&1; echo rc=$?` (installs `web/node_modules` when missing) -- expected: rc=0.

**Mutations (Rule 19, one per AC; applied to a scratchpad copy loaded into the stack, or to a temp copy for tier 1, never the working tree):** `feeds.json` `emptyLine` made a plain string (no null) -> `contract-health-view.test.sh` red on the with-errors example; `Payload` reading the counts from SQL instead of the gate -> FeedsTest WITH_ERRORS red ("one request to the reader"); `Shape` setting the no-error line also when errors > 0 -> WITH_ERRORS red; `Since` preferring `InstallEnded` -> COUNTING_SINCE red and `feeds.test.sh` red after the restore; `Payload` returning zero counts on a failed read -> READ_FAILS red; `Feeds.cls` `Step "1"` -> STEP_OFF red (FeedsTest and the script); the catalog's no-attempt line changed by one word -> `contract-health-view.test.sh` red.

mutation: applied and observed red, then reverted (tree byte-identical). Tier 1 (`ci/tests/contract-health-view.test.sh`, 27 mutants on a temp copy, each red with its named pin): `emptyLine` a plain string (the with-errors example stops validating), the no-attempt and no-error lines changed by one word, a type name changed, `Step "1"`, a second route, the type enum reordered or extended. Tier 2 on stack `e202` (a scratchpad copy of `Api/Feeds.cls` loaded into the stack, the original loaded back after each): counts from SQL instead of the gate (FeedsTest WITH_ERRORS and the reader count red), the no-error line also when errors > 0 (types and WITH_ERRORS red), `Since` preferring `InstallEnded` (COUNTING_SINCE red; `feeds.test.sh` red after a restore), a failed read answering zero counts (READ_FAILS red), `Step "1"` (STEP_OFF red in FeedsTest and in `feeds.test.sh`). Added in the review pass: `Payload` passing `Since` the two instants in the other order -> `TestTheLiveCallCountsSinceTheRecordedRestoreTime` red (two assertions; stack e202); `Parameter Prefix = "feed"` -> `TestWithTheStepOnTheStatusCallListsFeeds` and `TestTheWholeBodyIsOneJsonDocument` red (AC4, features hold `feeds`; stack e202); `operationId` `getFeed` in `feeds.json` -> `web/tools/generators.test.mjs` red (AC5). The bare 401 (AC3) is the platform's: the area has no code to mutate, and `bare_401` is the helper `ci/tier2/step-one.test.sh` already pins the same way.

**QA pass (stack `e20q`, the CI configuration; changed files `src/OcuDocket/Test/Api/FeedsTest.cls` and `ci/tier2/feeds.test.sh`, no new file):**
- DW-411 closed in-story (QA). `FeedsTest` takes the feed-event mark as 0 (`OnBeforeAllTests`, `Marks()`), so every test starts with no stored feed event, whoever left one, and removes all it wrote; `ci/tier2/feeds.test.sh` clears every stored feed event before each state (`clear_events`). Before the change, with one `no-answer` event left on the stack, `FeedsTest` ran 11 methods with 4 red (NO_ATTEMPT, NO_ERROR, WITH_ERRORS, WHOLE_BODY); after it, 11 of 11 with the same leftover, and the script passes with a leftover. `FeedHealthTest` (14) run first, then `FeedsTest` (11): all pass, both orders.
- Gaps closed in `ci/tier2/feeds.test.sh`: NO_ERROR over HTTP (two good feed commands: 200, validates, one JSON document, 2 attempts, 0 errors, no type, the no-error sentence); the step-off answer of `/v1/feeds` is byte-equal to that of an unknown path; the script's states no longer depend on the order of the states or on a precondition about the stack. `countingSince` checked both ways (install branch before `ci/stack.sh restore`, restore branch after): `feeds_fails=0` each time, `FeedsTest` 11 of 11 after the restore.
- mutation (QA, DW-411): the original event mark (`ReadingsFixture.Mark`, a leftover event on the stack) -> `TestNoAttemptYetServesZerosAndTheLine`, `TestAttemptsThatAllSucceededServeTheNoErrorLine`, `TestFailedAttemptsServeTheirTypesInTheOrderOfTheOutcomes`, `TestTheWholeBodyIsOneJsonDocument` red (4 of 11); `clear_events` made a no-op in a scratchpad copy of the script, with a leftover event -> `feeds.test.sh` red (`no attempt: the stack holds 1 feed events`, no-error and with-errors counts wrong).
- mutation (QA, NO_ERROR over HTTP): `Shape` rendering `feeds.line.no-attempt` for the no-error state (scratchpad copy of `Api/Feeds.cls` loaded into `e20q`, the original loaded back) -> `feeds.test.sh` red on `no error: emptyLine 'No attempt has been made yet.'`.
- mutation (QA, STEP_OFF like an unknown path): `Api/Feeds.cls` `Step "1"` (same copy method) -> `feeds.test.sh` red on `health-view off: getFeeds answered 500 ...`, the features line and `getFeeds answers as an unknown path does`.
- `bash ci/tests/web.test.sh` run in full after the last edit of `web/tools/generators.test.mjs`: rc=0 (30 PASS, 0 FAIL). `contract-health-view.test.sh`: 28 pins and 27 mutants all PASS; `ci/static-checks.sh` rc=0. Stack `e20q` is down; `docker compose ls -a` shows no `ocd-epic-20-*` project.

**Review pass (cr-1, stack `e20r`, the CI configuration; the changed classes `Api/Feeds.cls`, `Test/Api/FeedsTest.cls` and `Test/BI/FeedHealthTest.cls` loaded into the stack with `$System.OBJ.LoadDir`, the current ones loaded back after each mutant):**
- `FeedsTest` 12 of 12 (12 Test methods, 21 s), `FeedHealthTest` 14 of 14 (31 s), `ci/tier2/feeds.test.sh` 17 PASS and `feeds_fails=0` (9 s), each run leaving the reconciler running. With the weather item started on the stack (what an install with step 1 and a weather source does; the source is the `.invalid` pin): `FeedsTest` 12 of 12 and the script pass, and both items run again afterwards (`Running()` = `1|1`). `FeedsTest` before the script and after it: all pass.
- mutation: `Since` ignoring `firstAttempt` (the floor line removed) -> `TestAnAttemptOlderThanTheInstantMovesCountingSinceBack` and `TestCountingSinceIsTheLatestRestoreElseTheInstall` ("an attempt stored before the install is counted") red (AC 2, "the instant counting started").
- mutation: `Read()` writing one space before `Reply` -> `TestTheWholeBodyIsOneJsonDocument` red ("the body starts with {" and "the body is the document's own text"): WHOLE_BODY's own property, nothing before or after the document (AC 2).
- mutation: the script's clean-up calling `StartAgain(0, 0)` (a scratchpad copy of the script) -> `feeds.test.sh` exit 1, "the reconciler and the weather item ran as 1|1 (1 runs) before the script and as '0|0' after it": the clean-up's own check, and the stopped reconciler the finding describes.
- Not mutated: the weather item's pause. Its attempts land at its start and every 10 minutes, so a red depends on timing; the branch is exercised with the item running instead (above).
- Tier 1 after the patches: `ci/contract.py check`, `ci/catalogs.py check`, `ci/clock.py check`, `ci/hermetic.py check`; `contract-health-view` (28 PASS), `contract` (54), `contract-content` (13), `contract-step-one` (30), `contract-step-2a` (31), `kpi-one-reader` (11), `catalogs` (61), `signature` (60), `static-checks` (70), `hermetic` (44), each 0 FAIL; `ci/static-checks.sh` rc=0; `node --test tools/generators.test.mjs` 30 of 30, and the generated client has `getFeeds`. Stack `e20r` is down; `docker compose ls -a` shows no `ocd-epic-20-*` project.

**Rework 1 (implement, 2026-12-07; tier 1 and slot A, no stack):**
- mutation: `FirstAttempt()` building its table name from `$Parameter("OcuDocket.Flow.Feed", "EventObject")` instead of `..#EventObject` (its own literal Parameter) -> `ConstantSqlTest.test_the_reads_with_no_constant_sql_text_equal_the_frozen_list` red; `"Api/Feeds.cls": 1` removed from ALLOWED -> `ExecDirectNoPrivAllowListTest.test_the_reads_of_the_product_code_equal_the_list_of_the_story` red (python-unit 820 pass after the revert).
- Both were applied to the working tree and reverted, not to a scratchpad copy as the Mutations paragraph asks; the tree held no source change afterwards (cr-2: `git status --short`). cr-2's verification-gap layer observed the first one again without touching the tree: the test file's own `reads()` and `constant()` on the pre-rework `Api/Feeds.cls` (`git show b80252c6`) report `FirstAttempt` not constant.

**Re-review (cr-2, 2026-12-07; tier 1 and slot A, no stack):**
- mutation: `contract-health-view.test.sh` pin (e) "Feeds reads the feed command's event table" (the area's `EventObject` equals `OcuDocket.Flow.Feed`'s, and `FirstAttempt()` names its table with `..#EventObject`), three mutants on the script's temp copy, each red on that pin: `Api/Feeds.cls` `Parameter EventObject = "OcuFeedEvents"`; `Flow/Feed.cls` `Parameter EventObject = "OcuFeedRecord"` (a rename on the writer's side); `FirstAttempt()` naming its table with `$Parameter("OcuDocket.Flow.Feed", "EventObject")`. The script: 31 PASS, 0 FAIL (28 before).
- `bash ci/tests/python-unit.test.sh` PASS (820 tests); `python3 -I ci/hermetic.py check` PASS; `bash ci/static-checks.sh` rc=0. Slot A (`ocudocket-slot-a`, IRIS 2026.1 Build 234U, namespace `SC`): `OcuDocket.Api.Feeds.cls` holds the tree's `EventObject` and `FirstAttempt()` and compiles (`ck`). No stack was started.

**Shared surfaces:** the status call's `features` (gains `feeds` whenever `health-view` is on; tests assert membership, not the whole list); the contract bundle's paths and the generated client (one more operation, two more types); the `feeds` catalog (six more keys); feed events and feed messages written by the tests (each test and the script remove theirs and rebuild the cubes). Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Implemented:** `contract/feeds.json` (`GET /v1/feeds`, `getFeeds`, schemas `FeedHealth` and `FeedErrorType`, three examples), the area `OcuDocket.Api.Feeds` (prefix `feeds`, step `health-view`; one KPI gate read worked by `FeedHealthKpi.Counts`; "counting since" from the latest restore, else the install, else `internal`), six catalog entries in `Text/Feeds.cls`, a tier 1 contract pin script, a tier 2 class (11 tests) and a tier 2 HTTP script. The generated client has `getFeeds`.

**Files changed:**
- `contract/feeds.json` -- new area contract (granted, footprint extension).
- `src/OcuDocket/Api/Feeds.cls` -- the area (in footprint).
- `src/OcuDocket/Text/Feeds.cls` -- six sentences: `feeds.weather.name`, `feeds.type.*` (3), `feeds.line.no-attempt`, `feeds.line.no-error` (footprint extension).
- `src/OcuDocket/Test/Api/FeedsTest.cls` -- tier 2 class (footprint extension).
- `ci/tests/contract-health-view.test.sh` -- tier 1 pins, 27 mutants (footprint extension).
- `ci/tier2/feeds.test.sh` -- tier 2 HTTP script (footprint extension).
- `web/tools/generators.test.mjs` -- the client method count 20 -> 21, `getFeeds`, and the two new types (footprint extension; see Decisions).

**Decisions (in-stage):** (1) `web/tools/generators.test.mjs` is edited although the Never list names `web/**`: it asserts the exact number of generated client methods, so the new operation breaks it, and `web.test.sh` is a Verification command. The file is not contended and holds no screen code. (2) `FeedsTest` does not assert the content type (in-process it is the web server's); `ci/tier2/feeds.test.sh` asserts it over HTTP. (3) The script's step-off phase uses steps `0 1` (only that turns red when the area is mutated to `Step "1"`). (4) `Shape` takes the declaration as an optional third argument for the order of the failed outcomes.

**Veto items (for the lead):** new public text in `Text/Feeds.cls`: "Weather feed", "No answer", "Connection refused", "Answer that could not be read", "No attempt has been made yet.", "No attempt has failed."; Decision 1 of the Design Notes (after a repeat install with no restore, the counts can include attempts from before `countingSince`).

**Review:** 34 findings -- patches applied 4 (the live restore-time test; the generators test's two types; the mutant's name; the missing mutation lines), deferred 1 (absolute event counts in `FeedsTest`, medium unverified, in the frontmatter), rejected 29 with their reasons in the Review Triage Log. Follow-up review recommended: false (one medium patched, no high).

**Verification performed (all green, after the last patch):** `contract.py check`, `clock.py check`, `catalogs.py check`; `contract`, `contract-content`, `contract-step-one`, `contract-step-2a`, `contract-health-view` (28 pins, 27 mutants), `kpi-one-reader`, `catalogs`, `signature` tests and `static-checks.sh`; `ci/tier.sh 2 --list` lists `FeedsTest` and `feeds.test.sh`. Stack `e202`: `FeedsTest` 11 of 11 after the install and after a restore, `feeds.test.sh` `feeds_fails=0` before and after the restore, `FeedHealthTest`, `StatusTest`, `StepOneAreasTest`, `AreaTest` all pass. Stack `e202c` (CI configuration): the script (71 s), `FeedsTest` (20 s) and `step-one.test.sh` pass. Web: `web.test.sh` rc=0 before the final two-line edit of the generators test; `node --test tools/` passes (30) after it. Both stacks are down; `docker compose ls -a` shows no `ocd-epic-20-*` project. Slot A was not used: the compile check ran on the stacks, which load and compile the classes.

**Residual risks:** the deferred absolute-count hermeticity item; Design Note 1's repeat-install caveat; a lasting station outage reads as "No attempt has failed." (R2-9).

**Rework 1 (this pass only; the two [Smoke] items):** `Api/Feeds.cls` `FirstAttempt()` builds its table name from the area's own `Parameter EventObject` (value `OcuFeedEvent`, equal to `OcuDocket.Flow.Feed`'s), so the SQL text is constant and the served SQL is unchanged; `python/tests/test_lots_source.py` lists `"Api/Feeds.cls": 1` in `ALLOWED` with a comment naming the read and veto item U-117 (owner condition U-56). Review: 8 findings, patches 0, deferred 0, rejected 8 with reasons in the Review Triage Log (2026-12-07). Follow-up review recommended: false (no patch). Verification: `bash ci/tests/python-unit.test.sh` passes (820 tests); `ci/tests/contract-health-view.test.sh` passes; `Api/Feeds.cls` compiles on slot A; mutation line written under Verification. Residual risk: the two `EventObject` values are pinned together only by the live tier 2 test.
