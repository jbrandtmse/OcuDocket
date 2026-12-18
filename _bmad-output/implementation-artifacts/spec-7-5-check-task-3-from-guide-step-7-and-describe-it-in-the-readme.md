---
title: 'Story 7.5: Check task 3 from guide step 7, and describe it in the README'
type: 'feature'
created: '2026-12-05'
status: 'done'
baseline_revision: '4eb828a639811f3b510eb9507342fc361045fb5f'
baseline_commit: '4eb828a639811f3b510eb9507342fc361045fb5f'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred:
  - 'ci/tests/package-files.test.sh pins the tier3 job at the rule value 32, and .github/workflows/ci.yml holds 38 (raised before this story): the test fails on its tier3 pin and on its two tier3 timeout mutants, already at the baseline revision. Found while updating the install-probes pin (now 103); the tier3 pin and its mutants are left for the story that raised the timeout.'
---

<intent-contract>

## Intent

**Problem:** Task 3 is built (the recorded storm warning is raised and listed at install, the `Humidity` area serves it, the tile shows live, stale or recorded humidity), but a juror has no way to check it: `GET /v1/humidity/task-check` answers `not-built`, guide step 7 and task check 3 do not exist, and the README says nothing about task 3. `ci/readme.py` also refuses a README marker whose owner is the area `humidity` (DW-267).

**Approach:** Fill the contract's `getHumidityTaskCheck` in `Api/Humidity.cls` (rows from the listed recorded storm warning's facts, marked by `Api.Marks` against `expected/.../humidity.json`, plus the rule and the live reading), add the `humidity` screen area with guide step 7 and task check 3 composed on the shared `ocu-task-check` view, write task 3's README text into `docs/readme/53-humidity.md`, let `ci/readme.py` accept area owners, and prove it on a fresh step 1 install and after a reset (Chromium and a tier 2 HTTP test), with the two Epic 6 README/text items DW-224 and DW-225.

## Boundaries & Constraints

**Always:**
- The contract is fixed: `HumidityTaskCheck` is `{check, live, rule}` (contract/humidity.json L321-L360); `check` is `TaskCheck` (kpis.json). No contract edit.
- Rows come only from the recorded storm warning that the area lists: the first warning of `Humidity.Warnings()` whose `source` is `recorded-sample` and whose `state` is `open` or `confirmed`. Rows, in order: "Humid period starts" (now = the fact's `at` instant), "Humid period lasts" (now = the fact's figure), "Highest forecast humidity" (now = the fact's figure); each row's `checked` is the fact's `name` as `Flow.Shape` served it. No listed recorded warning (none, or only a failed one) gives `rows: []`, which reads as a mismatch (spine Conventions "Task check rows").
- Expected answers come only from `expected/<dataset>/<as-of>/humidity.json` through `Api.Marks.Expected(["humidity"], context)` (`humid-period.start`, `humid-period.hours`, `humid-period.highest`); the expected figure texts are made by the same Formatter calls as the shape's (`Count` with `storm-warning.length.one/many`, `Humidity`); marks only through `Api.Marks.Check(3, rows, context)`. A compared context whose file lacks one of the three figures answers `internal`. No value of `humidity.json` is restated in code or tests.
- `rule` = `{threshold: Figure(Formatter.Humidity(v), v), hours: Figure(Formatter.Count(n, storm-warning.length.one, .many), n)}` from the context's settings `humidity-threshold` and `shortest-humid-period`, each falling back to its setting declaration's `Default` when the record is missing. `live` = the same reading `Payload()` serves as `live` (reuse `Payload`, do not re-read).
- Fourth row (decided in-stage, Design Notes 3): only when the recorded warning carries `softGoods`: `checked` = `humidity.task.soft-goods` with `{groups}` = the block's group names joined ", " and, before the last, " " + `humidity.task.and` + " "; `now` = Figure(`humidity.task.exposed` with `{units}` = Count(units, `humidity.task.unit`, `humidity.task.units`) and `{value}` = Money(value), value `"<units>|<value>"`) from `softGoods.units.value` and `softGoods.value.value`; `expected` the same from `expected/.../soft-goods.json` figures `soft-goods.units` and `soft-goods.value` when that file has both (else no expected).
- The screen shows only API texts and catalog strings; every clock time is an `ocu-clock-time` field after its catalog label; no sentence holds a time; recorded data never reads "today", "tomorrow" or "now" (the live reading's "now" is the weather source's own reading, as on the tile).
- The task-view event convention as built (orchestrator ruling, Epic 6 retro A-4): the view reports `taskCheckLoaded(3)` with `checkSummary(check)` as the detail, through `ocu-task-check`, once both of its calls have answered; a failed load reports nothing.
- "See it in To do and watch" shows only when `Frame.features()` lists `strip`; it is a router link to the home view (`/`). No strip file is read or edited.
- Every automated test uses the recorded sample or a stand-in; nothing calls the real weather service; stacks only through `ci/stack.sh` / `ci/install-tier.sh`, never slot A for tests.

**Never:**
- Edit `contract/**`, `src/OcuDocket/Flow/**`, `web/src/**/strip/**`, `web/src/**/guide/part1*`, `web/src/app/guide/**`, `README.md`, `expected/**` or `release/steps`.
- Add an `%ExecDirectNoPriv` read (owner condition U-56; `python/tests/test_lots_source.py` ALLOWED keeps `Api/Humidity.cls: 1`).
- Let the install's figure gate (`ocudocket_io.expected.owners`/`compare_steps`, `Ops.Figures`) read `humidity.json`.
- Delete the recorded sample, its record or its issue in any test; store a `recorded-sample` forecast row; call the live weather service.
- Write the spine (the lead writes it at spec validation, Design Notes 1).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Fresh step 1 install | supplied data, as-of 2026-12-11, recorded warning listed | `check`: task 3, compared, 3 rows, each now equal to `humidity.json`, mark `matches`; `rule` 90% / 12 hours; `live` null offline | none |
| After a reset | the same stack after `ci/stack.sh restore` | identical answer, every mark `matches` | none |
| Other data | as-of 2026-12-14 (or another dataset) | compared false, `notCompared` sentence, 3 rows with `now` only | none |
| No listed recorded warning | step 1 on, no record / only a failed one | compared true, `rows: []` (mismatch) | none |
| Soft goods block | recorded warning with `softGoods` (test-built) | 4 rows; 4th `checked` "Cookies and Candy exposed"-shape, now "<n> units worth $<v>", value `"<units>|<value>"`; expected only when `soft-goods.json` has both figures | none |
| Missing figure in humidity.json on a compared context | file lacks `humid-period.hours` | `internal` 500, one error shape | coded error |
| No credentials | GET without auth | 401, empty body | platform |
| Screen, weather never answered | `/v1/humidity` `live: null` | "The weather source has not answered yet. The check above does not need it." | none |
| Screen, live reading, no live period | `live` set, no `weather-source` warning open/confirmed | the reading in the tile's words with its "Weather source" time, then "No humid period in the live forecast for the next 48 hours." | none |
| Screen, live reading stale | `live` set, `stale: true` | "Last reading: {value}" with the "stale" pill and its time (tile's stale words) | none |
| Screen, a call fails | either GET rejects | failure notice with "Try again"; no guide event; nothing above or under the rows | retry loads both |

</intent-contract>

## Code Map

- `src/OcuDocket/Api/Humidity.cls` -- the area. L31-L35 UrlMap (`/task-check` → `NotBuilt` today); `Payload(declaration)` L44-L67 (reuse for `live` and `warnings`); `Warnings()`/`WarningsOf` L72-L102 (the one SELECT; reuse, no new read); `ReadingOf` L123. Class doc L8 says "answers not-built": rewrite.
- `src/OcuDocket/Api/Lots.cls` L35-L64 -- sibling task check (`Parameter Task`, `GetTaskCheck`, `TaskCheck(context)`, `Marks.Expected` with a fixed owner, `internal` on a missing figure). Extend this shape.
- `src/OcuDocket/Api/Marks.cls` -- `Compared`, `Check(task, rows, context)` (rows `{checked, now, expected?}`; compares `figure.value` or the instant text), `Expected(owners, context)`.
- `src/OcuDocket/Flow/Shape.cls` L40-L48, L109-L131 (read-only) -- fact order start/length/highest; `at` for start, figures `{text, value}` via `Formatter.Count`/`Humidity`; `softGoods` block `{sentence, units, value, groups[{name, units, value}]}` (contract/humidity.json `SoftGoods`).
- `src/OcuDocket/Text/Humidity.cls`, `Text/StormWarning.cls`, `Text/Checks.cls` -- catalogs; add task 3 keys to `Humidity.cls`. `ci/catalogs.py` L49-L62 `FIXED`; L159 "alert" rule (only "Humidity alerts" passes); `issue` needs `allow`.
- `src/OcuDocket/Core/Context.cls` `Settings` (uid → settingValue); `Ops/HumidityThresholdSetting.cls`, `Ops/ShortestHumidPeriodSetting.cls` (`Key`, `Default`).
- `python/ocudocket/marks.py` `same`/`mark_rows`; `python/ocudocket_io/expected.py` `read` (accepts `humidity`; `owners()` L137 excludes it -- keep).
- `ci/readme.py` L131-L134 owners from plug-ins and engine owners, L178-L188 `marker_owner` FAILs any other, L161-L176 `loaded_figures`.
- `ci/tests/readme.test.sh` -- already copies `53-humidity.md` (L69) and asserts its counts ("18 figures and 3 definitions" L19); new markers change those counts.
- `docs/readme/52-lots.md`, `51-on-time.md`, `58-warehouse-kpis.md` -- README pattern (task heading, "With the guide on, open ... under "The four tasks""); `53-humidity.md` holds the KPI part (Story 7.4).
- `python/tests/test_readme_lots.py` -- README pins and `ReadmeLotsMarkers` (step 1 on in a temp copy); DW-224/DW-225 land here. `contract/lots.json` L91 x-codeSamples (`curl -s -u sam:ocudocket http://localhost:52773/ocudocket/api/v1/lots/next-expiring`), `src/OcuDocket/Text/Lots.cls` `lots.task.request`/`lots.task.checked`.
- `web/src/app/warehouse/{area,guide,routes}.ts`, `warehouse-check.component.{ts,html}` -- sibling composition: `ocu-task-check` with a two-call `load` (Promise.all, request counter), content after the table. `web/src/app/on-time/guide.ts` -- `event: taskCheckLoaded(n)`.
- `web/src/app/task-check/task-check.component.{ts,html}` -- `[ocu-task-above]` slot before the table, other content after; reports `taskCheckLoaded(check.task)` with `checkSummary`. `task-check-route.ts` (`guideOnly`), `task-ways.component.ts` (ways from guide files with `task`+`opens`).
- `web/src/app/humidity/humidity-tile.component.{ts,html}` -- live/stale/no-live markup and `stateOf`; extract the live and stale parts into a shared component (Rule 2). `humidity-tile.spec.ts` must stay green.
- `web/src/app/shell/{frame.ts,clock-time.component.ts,status-pill.component.ts,text.pipe.ts}` -- `features()`, the clock field, pills, `fill`.
- `web/tools/gen-areas.mjs` -- a folder with `routes.ts`/`guide.ts` needs `area.ts`.
- `web/browser/warehouse-task.spec.ts` L104 (completes steps 5 and 6, then expects step 8 current), `web/browser/next-expiring.spec.ts` L86-L106 (`completeStepEight`; finish after the run), `web/browser/guide.spec.ts` L112-L140 (humidity task-check stand-in while 501) -- shared surface of the guide route.
- `ci/install-tier/offline.sh` -- step 1 install, network cut, weather `.invalid`; runs `humidity.spec.ts`. `ci/install-tier/dashboards.sh` L41-L97 -- sibling "tier 2 fresh mode + Chromium spec, restore, again" pattern. `ci/tier2/task-four.test.sh` -- sibling fresh-mode script; `ci/tier2/lots.test.sh` -- 401 and contract validation (`ci/contract.py validate`).
- `src/OcuDocket/Test/Product/IssueKpiFixture.cls` L64 `LoadHeads`, L95 `ListRecorded`; `src/OcuDocket/Test/Api/HumidityWarningsTest.cls` -- STACK ONLY pattern.
- `src/OcuDocket/Test/Api/StepOneAreasTest.cls` L16, L92-L110, `ci/tier2/step-one.test.sh` L35, L161, `ci/tests/contract-step-one.test.sh` L356 -- pin humidity task-check as `not-built`; change.
- `.github/workflows/ci.yml` L204-L241 `install-probes` (98 min, rationale comment); `ci/tests/package-files.test.sh` pins it.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Text/Humidity.cls` -- add: `humidity.task.title` "Task 3, humidity alerts: the storm warning"; `humidity.task.asks` "The contest asks for humidity data taken in from a weather source, and an issue raised when humidity is high." (`allow: ["issue"]`); `humidity.task.heading` "Storm warning"; `humidity.task.rule` "Raised by the rule: {threshold} or more for {hours} in a row."; `humidity.task.raised` "Raised"; `humidity.task.strip-link` "See it in To do and watch"; `humidity.task.no-live` "The weather source has not answered yet. The check above does not need it."; `humidity.task.no-period` "No humid period in the live forecast for the next 48 hours."; `humidity.task.soft-goods` "{groups} exposed"; `humidity.task.and` "and"; `humidity.task.exposed` "{units} worth {value}"; `humidity.task.unit` "unit"; `humidity.task.units` "units"; `humidity.guide.label` "Humidity alerts"; `humidity.guide.next` "Check task 3: humidity alerts." Update the class doc. -- every screen and server string from the catalog (AD-15).
- `ci/catalogs.py` -- add `humidity.task.title` to `FIXED` (UX-DR154 Fixed). -- pins the Fixed title.
- `src/OcuDocket/Api/Humidity.cls` -- `Parameter Task = 3`; route `/task-check` → `GetTaskCheck`; `TaskCheck(context) As %DynamicObject` = `{check: Marks.Check(..#Task, CheckRows(...), context), live, rule}` reusing one `Payload()`; `CheckRows(warnings, figures, softGoodsFigures) As %DynamicArray` (pure: no SQL, no clock; figures empty when not compared) per Always; `Rule(context)`; rewrite the class doc. -- extends Lots' shape (Rule 2).
- `src/OcuDocket/Test/Api/HumidityTaskCheckTest.cls` (new, STACK ONLY, `IssueKpiFixture.LoadHeads` in `OnBeforeAllTests`, `UnloadHeads` after) -- tests: the fresh answer (3 rows, names = catalog fact names, now = `humidity.json` via `ocudocket_io.expected:read`, marks matches, rule = settings, `live` = `Payload().live`); other as-of context (compared false, notCompared, no marks/expected); `CheckRows` with no recorded warning, a failed recorded one, a live-only list (rows []); the soft goods block (4 rows, texts and value, with and without its expected figures); a missing figure → `internal`; the rule's default fallback. -- server I/O matrix.
- `src/OcuDocket/Test/Api/StepOneAreasTest.cls` -- the humidity task-check route answers `TaskCheck`, no longer `not-built`; keep the `Area.NotBuilt()` pin on the base class. -- shared surface.
- `ci/tier2/humidity-task.test.sh` (new; normal and `OCD_HUMIDITY_TASK_FRESH=1` modes, after `task-four.test.sh`) -- normal: one session `IssueKpiFixture.LoadHeads()`, exit trap `UnloadHeads()`; fresh: changes nothing. Both: no credentials → 401 empty; as sam → 200, validates `getHumidityTaskCheck` 200 with `ci/contract.py validate`; task 3, compared, 3 rows whose checked are the catalog's fact names (`ci/catalogs.py dump`) and whose now/expected equal `humidity.json`, marks matches; rule values equal the stack's `OcuSetting` records; prints `humidity_task_fails=<n>`. -- AC 4 (HTTP), AC 10.
- `ci/tier2/step-one.test.sh`, `ci/tests/contract-step-one.test.sh` -- humidity task-check now validates its 200 answer (not 501); add the mutant "Humidity answers task-check with NotBuilt again" as for Kpi (L356). -- shared surface.
- `ci/readme.py` -- `AREAS = {"humidity": "1"}` (spine "Expected answers": an area owner and its step); `self.owners.update(AREAS)`; include area owners whose step is on in `loaded_figures`; update the doc string. The install's owners stay untouched. -- DW-267.
- `ci/tests/readme.test.sh` -- cases: a `humidity` marker with step 1 on matches; step 1 off → SKIP; a changed number → FAIL naming both values; an unknown area owner (`zz-area`) still FAILs "no plug-in"; an unmarked 3-digit `humidity` figure in another part FAILs with step 1 on; update the counts the repository's `53-humidity.md` now gives. -- DW-267.
- `docs/readme/53-humidity.md` -- above the KPI part, `## Task 3, humidity alerts: the storm warning` (draft in Design Notes 4): the contest's ask, the one step (with the guide on, open "Humidity alerts" under "The four tasks"), the three answers (start in words in UTC; hours and highest behind `<!-- expected: supplied/2026-12-11/humidity/... -->` markers), the sample's recorded time in UTC, that the check runs on the recorded sample labeled "recorded" and needs no network, and that it also shows the latest live reading or says the source has not answered. -- AC 6.
- `python/tests/test_readme_humidity.py` (new) -- the heading is the Fixed title; one step line naming "Humidity alerts" and "The four tasks"; the start line equals `humid-period.start` written as "<Weekday>, <Month> <d>, <yyyy>, <HH:MM> UTC"; the recorded line equals `sample.recorded-at` the same way (seconds dropped); the words "recorded sample", "recorded" and "latest live reading" stand in the part; with step 1 on (temp copy, `ReadmeLotsMarkers` pattern) `ci/readme.py` reads every figure marker of the part and each matches, 0 skipped. -- AC 6.
- `python/tests/test_readme_lots.py` -- DW-224: `lots.task.request` and `lots.task.checked` hold the found part's product name (its trailing pack size "(...)" dropped) and `lots.task.request` holds `found.minimum-days`; DW-225: the `api-next-expiring` command's scheme, host, port, path and `-u <user>:<password>` equal contract/lots.json's `getNextExpiringLot` x-codeSamples source (query string aside). -- DW-224, DW-225.
- `web/src/app/humidity/humidity-reading.component.{ts,html,css}` (new, `ocu-humidity-reading`) -- the tile's live and stale markup moved here unchanged (input: the `Humidity` answer); `humidity-tile.component.{ts,html}` uses it for those two states. -- Rule 2: one place for the reading's words.
- `web/src/app/humidity/area.ts` (feature `humidity`, no slot, no entry), `routes.ts` (`taskCheckRoute({path: 'humidity-alerts', ...})`), `guide.ts` (`{id: 'humidity-alerts', number: 7, label: 'humidity.guide.label', next: 'humidity.guide.next', event: taskCheckLoaded(3), opens: '/humidity-alerts', task: 3}`). -- AC 1.
- `web/src/app/humidity/humidity-check.component.{ts,html,css}` (new, `ocu-humidity-check`) -- `ocu-task-check` with title/asks/heading keys and `load` = Promise.all(`getHumidityTaskCheck`, `getHumidity`) returning `check`, request counter as in `WarehouseCheckComponent`; once loaded: `[ocu-task-above]` the recorded warning's "recorded" pill (`humidity.tile.recorded`, neutral), "Recorded sample" (`storm-warning.source.recorded-sample`) and the `humidity.tile.recorded-at` field over its `dataTime`; after the table: the rule sentence filled with `rule.threshold.text`/`rule.hours.text`, the `humidity.task.raised` field over `listedAt`, the strip link when `features()` has `strip`, `storm-warning.warning.failed` when the recorded warning is failed; then the live part (I/O matrix: `ocu-humidity-reading`, `no-live`, `no-period`). -- AC 2, AC 3.
- `web/src/app/humidity/humidity-check.spec.ts` (new, Vitest) -- guide file shape and route `guideOnly`; rows as the API gives them (4 rows render with no extra code); above/under parts; rule text exactly "Raised by the rule: 90% or more for 12 hours in a row." for the stub's figures; strip link present with `strip`, absent without; each live-part state; failed recorded warning; a failed call → notice, no event; event `task-check-loaded-3` with the summary. -- AC 1-3 at tier 1.
- `web/browser/humidity-task.spec.ts` (new; header in the house style; catalogs from `ci/catalogs.py dump`; values from `expected/.../humidity.json`) -- on the stack `OCD_SCREEN_STACK` (fresh step 1 install, network cut): way "Humidity alerts" under "The four tasks"; after steps 5 and 6 are done, strip step 7 with "Check task 3: humidity alerts." and "Open it" → `#/humidity-alerts`; title, asks line, pill and source line with the recorded time; three rows text for text with the page's own answer and `humidity.json`, each "Matches the README"; the rule line with the answer's figures; "Raised" over the page's `listedAt`; no strip link; the not-answered line; step 7 done; guide off → way, strip step and view gone, "Humidity alerts" nowhere in the page text, the address falls to home; no console error, no 4xx after sign-in, no other origin. -- AC 1, 2, 3, 4, 5; Epic 4 retro A-6.
- `web/browser/next-expiring.spec.ts`, `web/browser/warehouse-task.spec.ts` -- complete step 7 (open task check 3 from its way, wait for its table) wherever they complete the steps before 8 or read the finish; one shared helper (`web/browser/task-steps.ts`, extending `completeStepEight`). `web/browser/guide.spec.ts` -- drop the humidity task-check stand-in (`servedOr` and its 501 branch, A-6); keep the counting from the served answers. -- shared surface of the guide route.
- `ci/install-tier/offline.sh` -- after the existing checks: `ci/tier2/humidity-task.test.sh` in fresh mode and `humidity-task.spec.ts`; then `ci/stack.sh restore --name` (seconds printed); then both again ("after a reset"); same pass rules (exit 0, spec named, none skipped); update the header. -- AC 4.
- `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh` -- raise `install-probes` by the measured `offline_seconds` increase, twice it, rounded up to 5 minutes, with the rationale line; update the pin. -- common.md CI rule.

**Acceptance Criteria:**
- AC 1: Given the `humidity` area folder with its routes and `guide` files, when the screen is built, then guide step 7 reads "Humidity alerts", its Next line is "Check task 3: humidity alerts.", its "Open it" opens task check 3, and step 7 is done once task check 3 is open and its answer and the recorded storm warning have loaded.
- AC 2: Given task check 3 opens on a step 1 install, when it loads, then its title is "Task 3, humidity alerts: the storm warning", its line is the contest's line, the "recorded" pill and "Recorded sample" with its "Recorded" time stand above the rows "Humid period starts", "Humid period lasts" and "Highest forecast humidity" (each README answer from `expected/` beside the figure now, with the API's mark), and under them "Raised by the rule: 90% or more for 12 hours in a row." (the settings' values) and "Raised" over its date and time; with a soft goods block the API gives a fourth row and the view shows it; with `strip` among the features the link "See it in To do and watch" shows, and with step 1 alone it is absent.
- AC 3: Given the live weather, when task check 3 shows its last part, then it shows the latest live reading in the tile's words with its time, or "The weather source has not answered yet. The check above does not need it.", or, with a live reading and no live humid period, "No humid period in the live forecast for the next 48 hours."
- AC 4: Given a fresh step 1 install and the same install just after a reset, when `humidity-task.spec.ts` (Chromium, production build served by the instance) and `ci/tier2/humidity-task.test.sh` (HTTP as sam) read task check 3, then every row reads "Matches the README" and the answer validates against `getHumidityTaskCheck`.
- AC 5: Given the guide hidden, when the home view shows, then task check 3, its way in and its step are gone and "Humidity alerts" shows nowhere.
- AC 6: Given `docs/readme/53-humidity.md`, when the README check runs with step 1 on, then the part names the task "Task 3, humidity alerts: the storm warning", gives one step and the expected answer from `expected/`, says the check runs on the recorded sample labeled "recorded" and also shows the latest live reading, and `ci/readme.py` and `test_readme_humidity.py` find its figures equal to `expected/`.
- AC 7 (DW-267): Given a README marker whose owner is the area `humidity`, when `ci/readme.py check` runs, then it is compared with `humidity.json` while step 1 is on and skipped while it is off, an unknown owner still fails, and the install's figure gate still reads no `humidity.json`.
- AC 8 (DW-224): Given the Lots catalog, when tier 1 runs, then the product name and minimum days in `lots.task.request` and `lots.task.checked` are asserted equal to the found case in `expected/`.
- AC 9 (DW-225): Given `docs/readme/52-lots.md`, when tier 1 runs, then its command's scheme, host, port, path and `-u` account are asserted equal to the contract's example call.
- AC 10: Given the call, when it is made without credentials, on other data, with no listed recorded warning, or with a compared context whose `humidity.json` lacks a figure, then it answers 401, compared false with the other-data line, `rows: []`, or `internal`, as the I/O matrix states.

### Review Findings

Code review 2026-12-06 (epic-cycle code-review stage; tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; diff `4eb828a..3212eea` without `_bmad-output/`; 31 raw findings, 14 entries: 0 high, 3 medium, 11 low; 8 patched, 6 deferred, 15 rows rejected).

- [x] [Review][Patch] (medium, fix-risk low) The "no rows" half of the report test could not fail: it reused the first view's report through `toHaveBeenLastCalledWith`. Split into two cases, each `toHaveBeenCalledExactlyOnceWith` [web/src/app/humidity/humidity-check.spec.ts:243]
- [x] [Review][Patch] (medium, fix-risk low) Tests restated `humidity.json`'s values (Always rule, AD-21): the `RequireFigures` stand-ins and the Vitest stub's recorded time now use made-up values, and the `in_words` example no longer quotes the file [src/OcuDocket/Test/Api/HumidityTaskCheckTest.cls:239, web/src/app/humidity/humidity-check.spec.ts:67, python/tests/test_readme_humidity.py:76]
- [x] [Review][Patch] (medium, fix-risk low) `TaskCheck`'s soft goods branch (`ExpectedSoftGoods`) had no test: new `TestASoftGoodsBlockThroughTheCheckHasNoReadmeAnswerWithoutItsFile` passes a recorded warning with a soft goods block through `TaskCheck` on the compared install context (four rows, three match, no README answer for the fourth, no error). The file-present half waits for Story 27.2 (DW-331) [src/OcuDocket/Test/Api/HumidityTaskCheckTest.cls:308]
- [x] [Review][Patch] (low) The server test pinned non-Fixed catalog wording word for word (Catalogs convention): the soft goods label and figure texts, "75%", "1 hour" and the literal "hour"/"hours" now come from the catalog and the formatter (`Exposed`, `Worth`, `Hours`, `And`) [src/OcuDocket/Test/Api/HumidityTaskCheckTest.cls:91]
- [x] [Review][Patch] (low) The tier 2 script restores the configuration itself instead of calling `UnloadHeads` (Tasks line): the header now says why (UnloadHeads' saved copy is process-private) [ci/tier2/humidity-task.test.sh:5]
- [x] [Review][Patch] (low) The "after a reset" half of `--offline` ran with the network back: the restore restarts the container, which gets its default route again. `offline.sh` now cuts it again and requires `cut=1` before the second pass [ci/install-tier/offline.sh:207]
- [x] [Review][Patch] (low) `ci/readme.py`'s `AREAS` was not tied to the Humidity area: `test_readme_humidity.py` now pins it to `Api/Humidity.cls`'s `Prefix` and `Step` [python/tests/test_readme_humidity.py:127]
- [x] [Review][Patch] (low) Two of the README's three answer labels were not pinned: the three answer lines must be the catalog's Fixed fact names, in order [python/tests/test_readme_humidity.py:104]
- [x] [Review][Defer] (low) The shared table heads the recorded rows with "Now" (Always rule; AD-20) [web/src/app/task-check] — deferred: by-design, U-101 keeps the planned text; reported to the lead (DW-327)
- [x] [Review][Defer] (low) "for the next 48 hours" is a length counted from now (AD-15) [src/OcuDocket/Text/Humidity.cls:40] — deferred: by-design, UX-DR99 and AC 3 wording kept by U-101; reported to the lead (DW-328)
- [x] [Review][Defer] (low) The README task 3 part lacks the "supplied data on the default as-of date" line the task 1 and 4 parts carry [docs/readme/53-humidity.md:1] — deferred: by-design, Design Notes 4 text kept by U-101; new public text; reported to the lead (DW-329)
- [x] [Review][Defer] (low) `task_three_checks` near-copies `dashboards.sh`'s task-four block (Rule 2, sibling named, no reason for not sharing) [ci/install-tier/offline.sh:174] — deferred: same root cause as DW-163 (occurrence appended)
- [x] [Review][Defer] (low) `humidity-task.spec.ts` repeats `warehouse-task.spec.ts`'s steps 5 and 6 loop (Rule 2, weak reason) [web/browser/humidity-task.spec.ts:136] — deferred: wontfix-accepted with reopen_if (DW-330)
- [x] [Review][Defer] (low) With a soft goods block and no `soft-goods.json` the fourth row marks differs, and the file-present path is untested [src/OcuDocket/Api/Humidity.cls:67] — deferred: wontfix-theoretical until Story 27.2 adds the file (DW-331)

Rejected:
- verification-gap: `TestTheFreshAnswer...` live line compares null with null on an offline stack — low: it still fails when `TaskCheck` invents a live part; `TestTheLivePartIsThePayloadsReading` pins the reading.
- verification-gap: `openCheck` may capture the home tile's `GET /v1/humidity` — low: both answers come from the same unchanged install, so no assertion reads differently; a fix needs request tracking.
- verification-gap: the stack tests rely on the install's stored sample — false as a gap: they fail loudly ("the area lists the recorded sample's storm warning").
- acceptance-auditor: the Vitest case pins label, Next, asks, no-live and no-period word for word — low: ACs 1 and 3 state these words, the Tasks line requires the rule pin, and the on-time and warehouse specs pin the same way.
- acceptance-auditor: the timeout comment cites `task_three_seconds` 19 s, not an `offline_seconds` increase — false: 19 s is what this run measured again (`task_three_seconds=19`); `offline_seconds` shows no increase over Story 7.4's 127 s, and either way the raise is 5 minutes.
- edge-case-hunter: a non-whole threshold is rounded in the rule line — low: the setting is set at install (FR-33) with default 90; a guard adds complexity.
- edge-case-hunter: an empty `groups` renders " exposed" — low: no producer before Epic 27; a guard adds complexity.
- edge-case-hunter: `CheckRows` reads facts by position — false: `Flow.Shape` always builds start, length and highest in that order, and the rows are pinned to the shape's names (same as the first pass).
- edge-case-hunter: the no-period line with a failed, stale, settled or unlisted live warning — spec-bound for failed and stale (I/O matrix row "no weather-source warning open/confirmed"); false for settled and unlisted (`Warnings()` serves only listed or failed ones).
- edge-case-hunter: "48 hours" is literal — spec-bound: Design Notes 5 (same as the first pass).
- edge-case-hunter: the browser spec does not branch for other data, network or strip — false: its header limits it to a fresh offline step 1 install, and another stack fails loudly.
- edge-case-hunter: a failed cleanup session leaves step 1 on — low: throwaway tier stacks, and later scripts set their own step list.
- edge-case-hunter: a killed earlier run overwrites the saved configuration — low: throwaway stacks (same as the first pass).
- edge-case-hunter: the scratch folder is not removed — false as a defect: Rule 22 keeps temporary folders.
- edge-case-hunter: `command_parts` and single quotes — low: neither file quotes that way (same as the first pass).
- blind-hunter: the PASS line and `Ready` trust `LoadHeads` OK without checking the listing — low: a missing listing fails loudly in the next checks; a guard adds complexity.

## Spec Change Log

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 28 findings — high 0, medium 2, low 26, false 0, maybe-false 0
- findings:
  - `[low]` `[reject]` Blind: the page ignores the check's `live` and reads `getHumidity` — spec-bound: Design Notes "Decided in-stage" 2 and the matrix row "a call fails" name it.
  - `[low]` `[reject]` Blind: "48 hours" is literal in `humidity.task.no-period` — spec-bound: Design Notes "Decided in-stage" 5 and AC 3 word it.
  - `[low]` `[reject]` Blind and Edge: `CheckRows` reads facts by position — `Flow.Shape` always builds the three facts in the order start, length, highest (spec Code Map); no path serves a listed warning with fewer, so no user-reachable failure.
  - `[low]` `[reject]` Blind and Edge: `ExpectedFigures` runs before the recorded warning is known, so a compared context with a short file and no recorded warning answers internal — spec-bound: Always rule "A compared context whose file lacks one of the three figures answers internal"; `RecordedOf` run twice is a pure scan.
  - `[low]` `[defer]` Blind and Verification-gap: `ci/tests/package-files.test.sh` fails on its tier3 pin and two tier3 mutants — pre-existing at the baseline revision (Story 7.2's tier3 raise), already in `deferred:`; the install-probes pin of this story passes.
  - `[low]` `[reject]` Blind: the `Auto Run Result` block still reads `ready-for-dev` — finalize rewrites it.
  - `[low]` `[reject]` Blind: README start and recorded times carry no `expected:` markers — spec-bound: Tasks (start in words, hours and highest behind markers); `test_readme_humidity.py` pins both lines to `humidity.json`.
  - `[low]` `[reject]` Blind: README omits the rule line, the fourth row and what "differs" means — spec-bound: Design Notes "Decided in-stage" 4 fixes the text.
  - `[low]` `[reject]` Blind: the check component's CSS repeats `p`, `.fields` and `.muted` — the two `.fields` rules differ (the shared one has a top margin), so sharing would change the layout; two lines of repeat are not worth a layout change.
  - `[low]` `[patch]` Blind, Edge and Verification-gap: `warehouse-task.spec.ts` discards `completeStepSeven`'s result — patched: the spec expects it not null (the way is on a step 1 install), so a missing way fails at step 7.
  - `[low]` `[patch]` Blind: `lines_of` copies a list — patched to return the split.
  - `[low]` `[reject]` Edge: the no-period line shows with a stale reading — spec-bound: matrix row "live set, no weather-source warning" and AC 3 say "a live reading"; the stale words stand beside it.
  - `[low]` `[reject]` Edge: an older load that resolves after a newer one feeds its rows to `ocu-task-check` — the sibling `WarehouseCheckComponent` has the same counter and `ocu-task-check` takes the answer of the call it made; a user-reachable overtaking needs two loads in flight, and the guard keeps the parts above and under the rows from the older one.
  - `[low]` `[reject]` Edge: `humidity-task.test.sh` overwrites the saved config when an earlier run died before its exit trap — runs on throwaway stacks only.
  - `[low]` `[reject]` Edge: `command_parts` fails on a single-quoted address — the README and the contract use none; a failure would be loud.
  - `[low]` `[reject]` Edge: `offline.sh` counts only an exit 0 and a named PASS line for the tier 2 script — the named line is "task check 3 compares on the supplied dataset", which a truncated run does not print.
  - `[low]` `[reject]` Edge: same finding as the stale-reading one, for a failed weather-source warning — the failed-warning state is pinned by a Vitest case and AC 3 words it.
  - `[medium]` `[patch]` Verification-gap: the answer's `live` part is never observed holding a reading (the stack has none) — patched: `TaskCheck(context, data)` takes the payload to answer from (left out, it reads `Payload()` as before) and `TestTheLivePartIsThePayloadsReading` pins a reading and a null; mutation recorded.
  - `[low]` `[reject]` Verification-gap: the missing-figure clause of AC 10 is pinned at `RequireFigures`, not through `ExpectedFigures` — the HTTP mutation of AC 4 (a figure read under another name) goes red through that path, and a compared context cannot be given a short file without editing `expected/`.
  - `[low]` `[reject]` Verification-gap: nothing in tier 1 executes the reset half of `offline.sh` — the case needs a hosted install, as `dashboards.sh`'s own reset half; it ran green here and on the lead's tiers.
  - `[low]` `[reject]` Verification-gap: `package-files.test.sh` red at baseline — the same finding as the deferred one above.
  - `[low]` `[reject]` Verification-gap: `completeStepEight` waits for the table, not the first row — spec-bound: Tasks name the table as the wait ("waits for its table"); a check with no row still shows it.
  - `[low]` `[reject]` Verification-gap: `readme.test.sh` reads `$out` of the run before it — the use follows the run on the next line in one script and no other test writes it.
  - `[low]` `[reject]` Verification-gap: `test_readme_lots.py` reads the dataset host cache — the file's existing pattern, and it fails loudly.
  - `[low]` `[patch]` Verification-gap: `HumidityTaskCheckTest` header says "deletes nothing and writes nothing" while `LoadHeads` writes the configuration — patched: the header says what it does.
  - `[medium]` `[patch]` Blind (same root as the live-part finding): the screen shows `live` from the humidity call, so the answer's `live` serves API callers only — covered by the live-part patch.
  - `[low]` `[reject]` Edge: the new `offline.sh` pass rule differs from "same pass rules" for the tier 2 script — the script's exit code and its named line are both checked.
  - `[low]` `[reject]` Intent-alignment layer: descriptive divergences between readings (live from the humidity call, step 7 done when both calls answer, AC 10 at method level) — each a Design Notes decision or an I/O matrix row; no defect claimed.

## Design Notes

**Governing ADs:** AD-2 (areas and later steps found by convention; step `soft-goods` adds files only), AD-4 (one mark class for the three areas; one owner of each figure), AD-14 (the contract written first, unchanged here; refetch on a state-version move), AD-15 (server texts and figures; clock times as fields; screen strings from catalogs), AD-18 (area folders, hash routes, guide files, the five generators), AD-19/AD-20 (recorded never replaced by live), AD-21 (`expected/` the only expected figures; compare only on the supplied dataset at the default as-of date), AD-22 (tiers; Chromium and install tier on merge), AD-23 (owners; `ci/stack.sh`), AD-28 (the shape is `Flow.Shape`'s). Conventions: Expected answers (area owner), Task check rows (zero rows), Catalogs, README parts, Step 1 calls, Soft goods hook, Test tiers and seams, Stacks, Shared screen components.

1. **Lead action at spec validation (orchestrator ruling; the implement stage does not edit the spine):** add to the spine's Consistency Conventions table, then append the memlog and run `uv run --no-cache .claude/skills/bmad-architecture/scripts/lint_spine.py --workspace _bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29` (require `"ok": true`):
   `| Task-view events | A task check view reports the event its guide step names, with \`checkSummary(check)\` as the detail, once every call its step's done condition names has answered: \`taskCheckLoaded(<task>)\` from \`ocu-task-check\` for a view that loads on opening, or a named event (\`taskTwoAnswered\`) for a view whose answer needs a press. A failed load reports nothing. [ADDED 2026-12-05, Story 7.5, orchestrator ruling] |`
2. **Recommended to the lead (Rule 20, binds Epic 27):** amend the "Soft goods hook" row: "Task check 3 renders the block's fourth row from step 1 catalog keys (`humidity.task.soft-goods`, `.and`, `.exposed`, `.unit(s)`) and compares it with `expected/<dataset>/<as-of>/soft-goods.json` figures `soft-goods.units` and `soft-goods.value`; Epic 27 adds that file and edits no step 1 file." If Epic 27's owner id differs, its contract story changes one parameter of `Api/Humidity.cls`.

**Decided in-stage:**
1. `rule` falls back to each setting declaration's `Default` when its `OcuSetting` record is missing (a step switched on without its install, as on the `--screen` stack); with the record present the record wins.
2. The screen reads `/v1/humidity` beside the task check: the contract's task check has no `listedAt`, `dataTime`, `stale` or `peak`, and the tile's reading words need them; `live` in the task-check answer serves API callers (same `Payload()`).
3. The fourth row's texts are step 1 catalog keys filled from the block, so Story 27.2 edits no step 1 file; its value is `"<units>|<value>"`, the task 4 precedent (`"<lots>|<units>"`), so units and value both count.
4. README draft (new public text; veto window, lead raises it): "## Task 3, humidity alerts: the storm warning / The contest asks for humidity data taken in from a weather source, and an issue raised when humidity is high. OcuDocket reads the forecast of the US National Weather Service for the warehouse, and the product's own KPI raises one issue for each humid period: the storm warning. Step 1 also loads a recorded sample of the same source, labeled "recorded" on the screen, and its storm warning is raised at install with no network call. / With the guide on, open "Humidity alerts" under "The four tasks" on the home view. Task check 3 sets the storm warning raised from the recorded sample beside these answers: - Humid period starts: Monday, December 7, 2026, 02:00 UTC. - Humid period lasts: [marker]12 hours. - Highest forecast humidity: [marker]100%. / The sample was recorded on Saturday, December 5, 2026, 18:31 UTC. The check runs on it, so it needs no network. The screen shows these times in your browser's time zone. Under the rows, task check 3 also shows the latest live reading from the weather source with its time, or says that the source has not answered yet." The implementer keeps the meaning, fixes wording only for the lints.
5. "48 hours" stays literal as the AC words it: `storm-look-ahead` is set at install, not changeable on the screen, and the README answers assume default settings (DW-61); the contract carries no look-ahead field.
6. The strip link goes to the home view (`/`), where "To do and watch" stands; no row anchor exists to target yet.
7. Step 7's view loads even with no listed recorded warning (rows `[]`, summary no match), as every task check does; the failed sentence shows when the recorded warning is failed.
8. New catalog wording beyond the AC and the mockup ("Storm warning" heading, "{groups} exposed", "{units} worth {value}") is public text in the veto window; the lead lists it.

**Ledger inbox:**
- DW-224 -- addressed: Tasks `python/tests/test_readme_lots.py`, AC 8.
- DW-225 -- addressed in part: the tier-1 README check now covers the command's path, port and `-u` (AC 9). Declined DW-225 (its second half, `docs/` in `ci/instance-changed.sh`): with the command pinned to the contract at tier 1, a docs-only change is caught without running tier 2 on every README edit, and Epic 6 retro A-5 offers the two as alternatives.
- DW-267 -- addressed: `ci/readme.py` and `ci/tests/readme.test.sh`, AC 7.

**Rule 2 siblings:** `Humidity.TaskCheck` extends `Lots.TaskCheck`'s shape; `HumidityCheckComponent` follows `WarehouseCheckComponent`; `humidity/guide.ts` follows `on-time/guide.ts`; `ocu-humidity-reading` is extracted from the tile (no copy); `humidity-task.test.sh` follows `task-four.test.sh`; `humidity-task.spec.ts` follows `warehouse-task.spec.ts`; the offline.sh additions follow `dashboards.sh`; `test_readme_humidity.py` follows `test_readme_lots.py`; the browser step helper extends `completeStepEight`.

**Integration ACs and linkage:**
- Consumes: Story 7.2 (the listed recorded warning and its `listedAt`, `Humidity.Warnings`), Story 7.4 (`Payload`, the tile's words, `53-humidity.md`), Story 7.1 (`humidity.json`), Story 4.1 (`Api.Marks`), Story 4.3/4.4 (`ocu-task-check`, task ways, guide), Story 6.2 (event convention), Story 1.14 (`ci/readme.py`).
- Integration AC: the task check 3 view (consumer) reads `GET /v1/humidity/task-check` and `GET /v1/humidity` on a real fresh install and after a reset and shows every row "Matches the README" (AC 4, Chromium); the guide (consumer) completes step 7 from the view's event (AC 1).
- Consumed-by: Story 11.5 (the strip; the link appears with its feature), Story 18.9 (the demo's scheduled check reads the four task checks), Story 19.3 (the whole guide route), Story 21.3 (other data: nothing compared), Story 27.2 (the fourth row, Design Notes 2).

**Footprint extensions (none contended):** `src/OcuDocket/Text/Humidity.cls`, `src/OcuDocket/Test/Api/{HumidityTaskCheckTest,StepOneAreasTest}.cls`, `ci/{catalogs.py,readme.py}`, `ci/tier2/{humidity-task,step-one}.test.sh`, `ci/tests/{readme,contract-step-one,package-files}.test.sh`, `ci/install-tier/offline.sh`, `.github/workflows/ci.yml`, `docs/readme/53-humidity.md`, `python/tests/{test_readme_humidity,test_readme_lots}.py`, `web/src/app/humidity/**`, `web/browser/{humidity-task,next-expiring,warehouse-task,guide}.spec.ts`, `web/browser/task-steps.ts`. In footprint: `src/OcuDocket/Api/Humidity.cls`.

## Verification

Export `TMPDIR` as the session scratchpad. Folders only by `mktemp -d "$TMPDIR/ocd.XXXXXX"`, never removed (Rule 22). Trees from the working tree (scratchpad `GIT_INDEX_FILE`, `git add -A`, `git write-tree`, `bash ci/release-tree.sh "$(mktemp -d "$TMPDIR/ocd-e7-75.XXXXXX")/e7tree" --ref <tree>`), each in its own folder (DW-165). One stateful call per foreground tool call, `timeout: 600000`, output to a scratchpad log; a backgrounded run is waited for, never restarted. A stack session runs one class: `Set ^UnitTestRoot="/tmp/ocd-unit"`, `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")`. Slot A (`ocudocket-slot-a`, namespace `SC`) is compile-only.

**Commands:**
- (loop) `python3 -I ci/catalogs.py check`, `python3 -I ci/clock.py check`, `python3 -I ci/layers.py check`, `bash ci/tests/readme.test.sh`, `bash ci/tests/catalogs.test.sh`, `bash ci/tests/contract-step-one.test.sh`, `python3 -I ci/readme.py check` -- expected: each passes.
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 python3 -B -m unittest tests.test_readme_humidity tests.test_readme_lots tests.test_lots_source` -- expected: OK (the dataset host cache filled by `python3 -I ci/dataset.py fetch`, as `test_readme_lots.py` needs).
- (loop) `cd web && npm test` -- expected: Vitest (with `humidity-check.spec.ts` and `humidity-tile.spec.ts`) and `node --test tools/` pass.
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`, 2026.1), then `iris_doc_load`/`iris_doc_compile` (`namespace: "SC"`) of every new or changed class -- expected: clean; no test on slot A.
- (loop) `bash ci/stack.sh up --name s75 --from "$D" > "$TMPDIR/s75.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) One `ci/stack.sh session --name s75 SC` per class: `Api.HumidityTaskCheckTest`, `Api.HumidityWarningsTest`, `Api.HumidityTest`, `Api.StepOneAreasTest`, `Api.LotsTest` -- expected: all pass, counts equal each class's Test methods; then the same five in reverse order, one per call -- expected: all pass.
- (loop) `OCD_TIER_STACK=s75 OCD_TIER_URL=<s75 url> OCD_TIER_ROOT="$PWD" bash ci/tier2/humidity-task.test.sh`, then `... bash ci/tier2/step-one.test.sh` -- expected: `humidity_task_fails=0`, step-one passes. Then `bash ci/stack.sh down --name s75`.
- (loop) `bash ci/install-tier.sh --tree "$D" --offline > "$TMPDIR/offline.log" 2>&1; echo rc=$?` -- expected: rc=0; `humidity.spec.ts` and `humidity-task.spec.ts` (twice) and the fresh-mode tier 2 script (twice) passed, none skipped; `offline_seconds=` recorded (drives the ci.yml raise).
- (once) `bash ci/install-tier.sh --tree "$D2" --screen > "$TMPDIR/screen.log" 2>&1; echo rc=$?` -- expected: rc=0 (`next-expiring.spec.ts` and `guide.spec.ts` with step 7 present).
- (once) `bash ci/install-tier.sh --tree "$D2" --dashboards > "$TMPDIR/dash.log" 2>&1; echo rc=$?` -- expected: rc=0 (`warehouse-task.spec.ts` with step 7 completed first).
- (once) `bash ci/static-checks.sh`, `bash ci/tests/python-unit.test.sh`, `bash ci/tests/web.test.sh`, `bash ci/tests/package-files.test.sh`, `bash ci/tests/signature.test.sh`, `bash ci/tests/instance-changed.test.sh` -- expected: each passes.
- (once) `bash ci/tier.sh 2 --from "$D3" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: PASS, methods = baseline + new.

**Shared surfaces:** the guide route and its finish (steps 5-8 now four with step 1; `web/browser/{next-expiring,warehouse-task,guide,on-time}.spec.ts`, `web/components/guide.spec.ts`); "The four tasks" ways; the humidity task-check `not-built` pins (`Api.StepOneAreasTest`, `ci/tier2/step-one.test.sh`, `ci/tests/contract-step-one.test.sh`); README marker and definition counts (`ci/tests/readme.test.sh`, `ci/readme.py` PASS line); catalog keys and `FIXED` (`ci/tests/catalogs.test.sh`); the humidity tile's DOM (`humidity-tile.spec.ts`, `web/components/humidity-tile.spec.ts`, `web/browser/humidity.spec.ts`); `install-probes` timeout pin (`ci/tests/package-files.test.sh`); tier 2 class and script totals. Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; the implement stage applies each, observes red, restores byte-identically, and writes the `mutation:` line):** AC 1 -- `guide.ts` `event: taskCheckLoaded(4)`; AC 2 -- `CheckRows` taking the first warning whatever its source; AC 3 -- the no-period line shown with a live warning listed; AC 4 -- `humidity.json` figure read under another name (rows differ); AC 5 -- `routes.ts` without `taskCheckRoute`; AC 6 -- the hours marker's number changed; AC 7 -- `AREAS` emptied; AC 8 -- "Candy Canes" changed in `lots.task.checked`; AC 9 -- the README command's port changed; AC 10 -- `CheckRows` keeping a failed recorded warning.

**Mutation results (Rule 19; each applied to a scratch copy or reverted to a byte-identical file, red observed):**
- AC 1 -- mutation: `web/src/app/humidity/guide.ts` `event: taskCheckLoaded(3)` to `taskCheckLoaded(4)`; red: `humidity-check.spec.ts` "is step 7 of task 3, done when task check 3 has loaded" (Vitest, 1 failed of 457); reverted.
- AC 2 -- mutation: `Api/Humidity.cls` `RecordedOf` taking the first open or confirmed warning whatever its source; red: `Api.HumidityTaskCheckTest` `TestNoListedRecordedWarningGivesNoRow` ("a warning of the weather source gives none") on a stack; restored.
- AC 3 -- mutation: `humidity-check.component.ts` `noPeriod` without the live-warning condition (the line shown with a live warning listed); red: `humidity-check.spec.ts` "shows no 'no humid period' line when a warning of the weather source is open or confirmed"; reverted.
- AC 4 -- mutation: `Api/Humidity.cls` reading the figure `humid-period.highest2` in place of `humid-period.highest`; red: `Api.HumidityTaskCheckTest` (4 of 8 tests) and `ci/tier2/humidity-task.test.sh` (`humidity_task_fails=3`, the call answers 500) on a stack; restored. The Chromium spec reads the same answer.
- AC 5 -- mutation: `web/src/app/humidity/routes.ts` without `taskCheckRoute`; red: `humidity-check.spec.ts` "routes the way to task check 3 only while the guide is on"; reverted.
- AC 6 -- mutation: `docs/readme/53-humidity.md` hours marker's number `12` to `13`; red: `python/tests/test_readme_humidity.py` (2 failures); reverted.
- AC 7 -- mutation: `ci/readme.py` `AREAS = {}`; red: `ci/tests/readme.test.sh` (the repository and the test root FAIL as "names the owner humidity, which is no plug-in"); reverted.
- AC 8 -- mutation: `lots.task.checked` "Candy Canes" to "Candy Cane"; red: `python/tests/test_readme_lots.py` `ReadmeTaskTexts`; reverted.
- AC 9 -- mutation: the README command's port `52773` to `52774`; red: `python/tests/test_readme_lots.py` `ReadmeTaskTexts`; reverted.
- AC 10 -- mutation: `RecordedOf` keeping a failed recorded warning (the state condition dropped); red: `Api.HumidityTaskCheckTest` `TestNoListedRecordedWarningGivesNoRow` ("a failed recorded warning gives none"); restored.
- AC 3 / AC 2 (answer's `live`, review patch) -- mutation: `TaskCheck` always setting `live` to null; red: `Api.HumidityTaskCheckTest` `TestTheLivePartIsThePayloadsReading` ("a payload with a reading gives a live object", "and it is that reading") on a stack; restored.

**Code review patches (2026-12-06; each applied, red observed, restored byte-identically or applied on a throwaway stack only):**
- AC 1 / Task check rows (zero rows report) -- mutation: `humidity-check.component.ts` `load` never settling when the check has no rows (no report); red: `humidity-check.spec.ts` "reports a compared answer with no rows as no match" (Vitest, 1 failed of 458); reverted.
- AC 2 (soft goods row through `TaskCheck`) -- mutation: `Api/Humidity.cls` `ExpectedSoftGoods` throwing `internal` when `soft-goods.json` is missing, compiled on the throwaway stack `cr75`; red: `Api.HumidityTaskCheckTest` `TestASoftGoodsBlockThroughTheCheckHasNoReadmeAnswerWithoutItsFile` ("the call answers with a soft goods block and no soft-goods.json"); the stack was removed. Unmutated: the class 10/10 on that stack.
- AC 6 (answer labels) -- mutation: README "Humid period lasts:" to "Humid period runs:"; red: `test_readme_humidity.py` `test_the_three_answer_lines_are_named_as_the_catalog_names_the_facts_in_order`; reverted.
- AC 7 (area owner tied to the area) -- mutation: `ci/readme.py` `AREAS = {"humidity": "2"}`; red: `test_readme_humidity.py` `test_the_area_owner_of_readme_py_is_the_humidity_areas_prefix_and_step`; reverted.
- AC 4 (the second pass offline) -- `bash ci/install-tier.sh --tree <working tree> --offline`: rc 0, 0 FAIL, "after a reset: the outbound network is cut again and proven", both passes of the tier 2 script and `humidity-task.spec.ts` pass, `task_three_seconds=19`, `offline_seconds=123`.

**QA stage (2026-12-05; no test file added, no gap found):** every AC has a pinning test, and the QA stage applied each of these mutations again on a copy, saw red, and restored the file byte-identically (`git status --short` empty after each):
- AC 1 -- mutation: `humidity/guide.ts` `event: taskCheckLoaded(4)` → `humidity-check.spec.ts` "is step 7 of task 3, done when task check 3 has loaded" red.
- AC 2 -- mutation: `RecordedOf` ignoring the source → `Api.HumidityTaskCheckTest` `TestNoListedRecordedWarningGivesNoRow` red (stack).
- AC 3 -- mutation: `noPeriod` without the live-warning condition → `humidity-check.spec.ts` "shows no 'no humid period' line when a warning of the weather source is open or confirmed" red.
- AC 4 -- mutation: figure read as `humid-period.highest2` → `Api.HumidityTaskCheckTest` (`TestTheCallAnswersTheTaskCheckInTheEnvelope` red) and `ci/tier2/humidity-task.test.sh` `humidity_task_fails=3` (stack); Chromium `humidity-task.spec.ts` and the tier 2 script green on the unmutated tree, fresh and after a reset (`--offline`: rc 0, `offline_seconds=107`).
- AC 5 -- mutation: `routes.ts` without `taskCheckRoute` → `humidity-check.spec.ts` "routes the way to task check 3 only while the guide is on" red.
- AC 6 -- mutation: README hours marker 12 → 13 → `test_readme_humidity.py` 2 failures.
- AC 7 -- mutation: `AREAS = {}` → `ci/tests/readme.test.sh` FAIL "names the owner humidity, which is no plug-in".
- AC 8 -- mutation: `lots.task.checked` "Candy Canes" → "Candy Cane" → `test_readme_lots.py` `ReadmeTaskTexts` red.
- AC 9 -- mutation: README command port 52773 → 52774 → `test_readme_lots.py` `ReadmeTaskTexts` red.
- AC 10 -- mutation: `RecordedOf` keeping a failed recorded warning → `TestNoListedRecordedWarningGivesNoRow` red (stack).

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `GET /v1/humidity/task-check` now answers task 3's check (`{check, live, rule}`) from the listed recorded storm warning, marked against `humidity.json`; the `humidity` screen area adds guide step 7 ("Humidity alerts") and task check 3 on `ocu-task-check`; the README has the task 3 part; `ci/readme.py` accepts the area owner `humidity`; DW-224, DW-225 and DW-267 are pinned at tier 1.

**Files changed.**
- `src/OcuDocket/Api/Humidity.cls` -- `TaskCheck`, `CheckRows`, `Rule`, `RequireFigures` and the route; `src/OcuDocket/Text/Humidity.cls` -- task 3 catalog keys; `ci/catalogs.py` -- the Fixed title.
- `src/OcuDocket/Test/Api/{HumidityTaskCheckTest,StepOneAreasTest}.cls` -- server tests (9 methods in the new class).
- `web/src/app/humidity/**` -- area, routes, guide step 7, `ocu-humidity-check`, `ocu-humidity-reading` (extracted from the tile), Vitest spec; `web/browser/{humidity-task.spec,task-steps,next-expiring.spec,warehouse-task.spec,guide.spec}.ts`.
- `docs/readme/53-humidity.md`, `ci/readme.py`, `ci/tests/readme.test.sh`, `python/tests/{test_readme_humidity,test_readme_lots}.py`.
- `ci/tier2/{humidity-task,step-one}.test.sh`, `ci/tests/{contract-step-one,package-files}.test.sh`, `ci/install-tier/offline.sh`, `.github/workflows/ci.yml` (`install-probes` 98 to 103).

**Review.** 28 findings: 5 patched (one medium: the answer's `live` part now takes the payload it answers from and is pinned with a reading and a null; four low), 1 deferred (pre-existing tier3 pin in `package-files.test.sh`), 22 rejected with reasons in the triage log. Follow-up review recommended: false (one medium entry patched).

**Verification (after the last patch).** `ci/{catalogs,clock,layers}.py check`, `readme.py check`, `readme.test.sh`, `catalogs.test.sh`, `contract-step-one.test.sh`: pass. Python README tests (21), `npm test` (Vitest and 216 node tests): pass. Slot A: classes compiled clean (no tests there). Stack: the five classes forward and in reverse (`HumidityTaskCheckTest` 9/9, others green), `humidity-task.test.sh` (`humidity_task_fails=0`), `step-one.test.sh` (`step_one_fails=0`). Install tier: `--offline` (`task_three_seconds=20`, `offline_seconds=125`) and `--dashboards` (`dashboards_seconds=289`) pass, each with the fresh and after-a-reset runs; `--screen` passed in the implement pass and is unaffected by the patches. Tier 2 total: 67 classes, 587 methods, 10 scripts. `static-checks.sh`, `python-unit`, `web`, `signature`, `instance-changed` tests pass. `package-files.test.sh` fails only on three tier3 lines that already fail at the baseline revision (deferred).

**Residual risks.** The tier3 pin in `package-files.test.sh` stays red until the story that raised the tier3 timeout repins it. Public text in the veto window for the lead: the README part (Design Notes 4) and the catalog wording "Storm warning", "{groups} exposed", "{units} worth {value}".

**Footprint extensions (none contended).** Everything listed above outside `src/OcuDocket/Api/Humidity*`, plus `web/src/app/humidity/{humidity-lines.css,humidity-reading.component.*}`, `ci/tier2/step-one.test.sh` and `ci/tests/contract-step-one.test.sh`. No `Flow/**` path touched.
