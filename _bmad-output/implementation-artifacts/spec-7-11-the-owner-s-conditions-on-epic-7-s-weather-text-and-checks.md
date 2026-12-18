---
title: "Story 7.11: The owner's conditions on Epic 7's weather text and checks"
type: 'feature'
created: '2026-12-06'
status: 'done'
baseline_revision: '56a1339a1de403fdcb7116b2037d75f6e9a7fcd1'
baseline_commit: '56a1339a1de403fdcb7116b2037d75f6e9a7fcd1'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['multiple-goals', 'oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** Four owner answers (U-93, U-96, U-97, U-101) kept Epic 7's rulings with conditions, and four of the conditions do not hold today: the humidity tile labels its time "Weather source" or "Recorded", not as the data's time; `Api.Humidity.WarningsOf` builds its SQL text from an argument, and no test checks that an allow-listed `%ExecDirectNoPriv` read takes constant SQL text; task check 3 shows an empty table with no word when no recorded warning is listed (a tier 1 test pins that silence); the README's task 3 part says only "a recorded sample of the same source". The failed-warning sentence names no next step although a reset is one on a Docker install.

**Approach:** Label every tile state's time "Weather data from" (a Fixed string); make the area's warning read constant SQL text and pin constant text for every allow-listed read, with a frozen, exact list of the older reads that name their table from an argument; add a sentence for a check with no recorded warning listed and, where the instance has a saved copy, the next step under the failed sentence; name the sample's source and times in the README; add a US-spelling rule to the catalog lint and the README part's test. Pin each condition, including those that already hold.

## Boundaries & Constraints

**Always:** Every sentence and label comes from a catalog (`OcuDocket.Text.*`); a clock time is its own field after a catalog label, shown by `ocu-clock-time` in its one date-time form (AD-15). Tests name a state, not its sentence, except Fixed wording (AD-22; `ci/catalogs.py` `FIXED`). The `%ExecDirectNoPriv` allow list stays exact by file and count (`ALLOWED` unchanged: `Api/Humidity.cls: 1`). The recorded record, its issue and the sample are never touched by a test; browser tests stub only the two humidity calls with `page.route`. US spellings; no other contest entry; no InterSystems source quoted. Run `ci/` scripts with `TMPDIR` set to the session scratchpad.

**Never:** No edit to `src/OcuDocket/Flow/**` (none is needed: `Feed.WriteReadings` already reads constant text), `src/OcuDocket/BI/**`, `contract/**`, `src/OcuDocket/Api/Kpi.cls`, `README.md`, `web/src/app/task-check/**` (the shared table stays as it is), `irislib/`, `irissys/`. No new `%ExecDirectNoPriv` read. No change to the API's answers or the contract. No change to `storm-warning.warning.failed` or any other existing Fixed string. No test calls the real weather service. Nothing runs on slot A but compile.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| TILE_LIVE | fresh live reading with a peak | Fields: "Peak" + peak hour, then "Weather data from" + `live.dataTime` | No error expected |
| TILE_STALE | stale live reading | One field: "Weather data from" + `live.dataTime`; stale pill; no "now", no peak | No error expected |
| TILE_RECORDED | no live reading, a recorded one | One field: "Weather data from" + `recorded.dataTime`; recorded pill; no "now" | No error expected |
| TILE_NOTHING | no reading at all | Only the no-live sentence; no field | No error expected |
| CHECK_LISTED | rows from a listed recorded warning | No none-listed sentence, no failed sentence | No error expected |
| CHECK_NONE | check rows `[]`, no recorded warning | `humidity.task.none-listed` above the table; no failed sentence; no next step | No error expected |
| CHECK_FAILED_RESET | rows `[]`, recorded warning failed, status `capturedAt` set | none-listed above; under the rule the failed sentence, then `humidity.task.failed-next` | No error expected |
| CHECK_FAILED_NO_RESET | same, status `capturedAt` null (IPM: no saved copy, no reset) | none-listed and the failed sentence; no next step | No error expected |
| SQL_CONSTANT | allow-listed call whose SQL text is string literals joined by `_` with `..#Name` of a same-file literal `Parameter` | passes | — |
| SQL_NOT_CONSTANT | an allow-listed call outside the frozen list whose SQL text holds a variable, an argument, a call, a property or an expression | `test_lots_source.py` fails naming file and method | Test fails |
| WARNINGS_NO_TABLE | area class whose `WarningObject` names no table | `Warnings()` answers `[]` | SQLCODE -30 gives none |
| WARNINGS_SQL_ERROR | `WarningObject` names a table without the head's columns, or a served record's kind has no catalog | `Warnings()` throws `internal` | As today |
| CATALOG_BRITISH | a catalog entry with a British spelling (e.g. "colour") | `ci/catalogs.py check` prints a finding naming the key and the word, exit 1 | Static check fails |
| README_SOURCE | `docs/readme/53-humidity.md` | Names the National Weather Service, the gridpoint `CTP/109,38` and station `KCXY` (as `data/weather-sample.json` gives them), the recording time and the forecast's update time in words; no British spelling | Tier 1 fails otherwise |

</intent-contract>

## Code Map

- `src/OcuDocket/Text/Humidity.cls` -- the tile's labels (`humidity.tile.weather-source` "Weather source", `humidity.tile.recorded-at` "Recorded", `humidity.tile.peak`); task check 3's texts. `recorded-at` is also the check's compared-column heading (`humidity-check.component.html:1`, DW-327) and its "above" line label: keep it. `weather-source` is used only by `humidity-reading.component.html:16,28`.
- `web/src/app/humidity/humidity-reading.component.html:16,28` -- live and stale fields; `humidity-tile.component.html:15` -- recorded field. `ocu-clock-time` (`web/src/app/shell/clock-time.component.*`): label on one line, `formatInstant(.., 'date-time')` on the next ("Saturday, December 5, 2026, 1:31 PM EST"); the one helper (AD-15), so the owner's "3:00 pm" example becomes the date-time form.
- `web/src/app/humidity/humidity-tile.spec.ts:94-140` -- tier 1 states, assert labels by key (`field()`); `web/components/humidity-tile.spec.ts:70-112` -- Chromium gallery, labels by key; `web/browser/humidity.spec.ts:155` -- offline lane, recorded label; `web/src/app/humidity/humidity-check.spec.ts:205` -- live part via the reading component.
- `web/src/app/humidity/humidity-check.component.{html,ts}` -- `ocu-task-above` block (`.source`), `.under` with `.rule`, `.failed` (`storm-warning.warning.failed`), Raised time, strip link, live part. `loaded()` holds `task.check.rows`. `humidity-check.spec.ts:219-225` pins that nothing explains an empty table (`'shows neither the source line nor the failed sentence when the area lists no recorded warning'`): the AC's red-first.
- `web/src/app/shell/frame.ts:56-71` -- computed members from `session.status()`; `StatusPayload.capturedAt` (`web/src/generated/api.ts:41`, `contract/status.json`) is null without a saved copy (`Core.SavedCopy.CapturedAt`, `Api/Status.cls:37`); IPM has no saved copy and no reset (`docs/readme/40-ipm.md:40`). `frame.spec.ts:74` builds a status with `capturedAt: null`.
- `src/OcuDocket/Api/Humidity.cls:228-260` -- `Warnings()` calls `WarningsOf(object, kind)`, which concatenates `object` into the SQL text (`:243`). Only callers: `Warnings` and `Test/Api/HumidityWarningsTest.cls:264-292` (test (f): a missing table gives none; `OcuHumidityReading` and `"OcuHumidPeriod AS p"` answer internal; a kind with no catalog answers internal). `Shape.Warning(object, uid, context, .warning)` takes the object name.
- Measured (slot A, 2026-12-06, two throwaway classes compiled then deleted): an inherited class method's `..#Param` answers the subclass's override, so a test subclass of `Api.Humidity` can name another table with constant SQL text. Areas are found by `Core.Subclasses.Found` only when `Step` names a step that is on: a subclass with `Parameter Step = "";` is no area. `Test/Api/AreaTest.cls:11-40` and `Test/Core/ContextTest.cls:10` make and delete area classes at run time from an XData template: the pattern.
- `python/tests/test_lots_source.py` -- `ALLOWED` (exact by file and count, `ExecDirectNoPrivAllowListTest`); `calls()` and `arguments()` parse a call; only `Api/Lots.cls` is checked for one literal. The 20 allow-listed calls by method: constant today: `Lots.IsProduct`, `Lots.InventoryRows`, `Context.ReadSettings`, `Analysis.ReadIssue` (literals); `Issues.StatusOf`, `.Held`, `.IssueOf`, `.Latest`, `HumidityFigures.Newest`, `.Reading` (2), `Feed.WriteReadings` (literals + `..#IssueTable`/`..#AnalysisTable`/`..#Table`/`..#ReadingsObject`, each a literal `Parameter` of the same file). Not constant: `Humidity.WarningsOf` (Epic 7, to fix), and seven older reads that name a table or columns from an argument: `Issues.Count`, `Analysis.KindOf`, `Reconcile.Records`, `Shape.ReadRow`, `CandidateWriter.Held`, `.RecordListed`, `.RecordFailed`. Epic 7's reads (the U-56 comment in the file): `Feed.WriteReadings`, `HumidityFigures.Newest` and `.Reading` (2), `Issues.Held`, `Humidity.Warnings`.
- `ci/catalogs.py` -- `BANNED`, `FIXED`, `check()`; `ci/tests/catalogs.test.sh:84-140` -- `mutant`/`add_entry` pattern. A scan of every catalog and every `docs/readme/*.md` for British spellings found none (2026-12-06); `ci/catalogs.py check` passes.
- `docs/readme/53-humidity.md:9` -- "The sample was recorded on Saturday, December 5, 2026, 18:31 UTC." (pinned by `python/tests/test_readme_humidity.py` `test_the_recorded_line_is_the_time_humidity_json_gives`); `:3` says only "a recorded sample of the same source". The humidity terms (`:19-27`) are the catalog's texts (`ci/readme.py` definition markers). `README.md` at the root is a stub; `ci/release-tree.sh` assembles the parts.
- `data/weather-sample.json` -- `gridpoint` "CTP/109,38", `station` "KCXY", `recordedAt` "2026-12-05T18:31:22Z", `forecastUpdateTime` "2026-12-05T18:21:05+00:00"; the warehouse coordinates 40.264070, -76.795410 are the dataset's (PRD addendum).
- `src/OcuDocket/Text/StormWarning.cls:23` `storm-warning.warning.failed` -- Fixed (`ci/catalogs.py`), quoted by UX-DR75 and by Epic 11's story ACs (`epics.md:4382`): unchanged.
- `web/browser/humidity-task.spec.ts:155-213` and `web/browser/humidity.spec.ts` -- run by `ci/install-tier.sh --offline` (`ci/install-tier/offline.sh:156,187`) on a `ci/stack.sh` Docker stack. `.github/workflows/ci.yml:243` `install-probes` `timeout-minutes: 103` runs `--offline`.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Text/Humidity.cls` -- add `"humidity.tile.data-from": "Weather data from"`, remove `humidity.tile.weather-source`; add `"humidity.task.none-listed": "No storm warning from the recorded sample is listed, so the check has nothing to set beside the README's answers."` and `"humidity.task.failed-next": "A reset makes it ready again."`; update the header comment -- U-93, U-101, U-97.
- `ci/catalogs.py` -- add `"humidity.tile.data-from": "Weather data from"` to `FIXED`; add a `BRITISH` list of whole-word, case-insensitive patterns with their inflections (colour, favour, behaviour, honour, neighbour, flavour; labelled/labelling, cancelled/cancelling, modelled/modelling, travelled/travelling; centre, metre, litre, catalogue, programme, grey; analyse, organise/organisation, recognise, realise, summarise, prioritise, minimise, maximise; licence; whilst, amongst; judgement, defence, offence) checked on every entry ("holds the British spelling <word>"); docstring -- U-97, public text.
- `ci/tests/catalogs.test.sh` -- mutants: a British spelling in a new entry ("The colour of the tile"), an inflected one ("organised"); `humidity.tile.data-from` changed ("Weather source") fails as a fixed string; an allowed US form ("analysis", "parameter", "labeled") passes -- falsifies the rules.
- `web/src/app/humidity/humidity-reading.component.html`, `humidity-tile.component.html` (+ their doc comments) -- the live, stale and recorded fields use `humidity.tile.data-from` -- U-93.
- `web/src/app/humidity/humidity-tile.spec.ts` -- one test per state (live, stale, recorded) asserts the field reads `Weather data from <formatInstant(dataTime, 'date-time')>` word for word (Fixed) and that no field says "Weather source" or "Recorded"; the nothing state has no field.
- `web/components/humidity-tile.spec.ts`, `web/browser/humidity.spec.ts:155`, `web/src/app/humidity/humidity-check.spec.ts:205` -- expect the new label -- shared surface.
- `web/src/app/shell/frame.ts` -- `readonly savedCopy = computed(() => (this.session.status()?.data?.capturedAt ?? null) !== null)` with a doc comment (a reset exists only with a saved copy); `frame.spec.ts` -- true for a status with `capturedAt`, false for null.
- `web/src/app/humidity/humidity-check.component.{html,ts}` -- in the `ocu-task-above` slot, once a load has answered and `task.check.rows` is empty, a `.none-listed` muted line with `humidity.task.none-listed`; under the failed sentence, when `frame.savedCopy()`, a `.failed-next` line with `humidity.task.failed-next`; doc comment -- U-101, U-97.
- `web/src/app/humidity/humidity-check.spec.ts` -- replace the silence pin: no recorded warning gives the none-listed line and no failed or next-step line; a failed one with a saved copy gives none-listed, failed, then next step; without a saved copy no next step; a listed one shows neither; the frame stub gains `savedCopy` -- CHECK_* rows.
- `web/browser/humidity-task.spec.ts` -- one test on the stack: with `page.route` answering `/v1/humidity` and `/v1/humidity/task-check` with the real answers' warnings emptied (rows `[]`), the view shows the none-listed line and no failed line; with the recorded warning's state set to `failed`, it also shows the failed sentence and the next step (the stack's status, unstubbed, has a saved copy) -- Rule 3 for both sentences.
- `src/OcuDocket/Api/Humidity.cls` -- `Warnings()` reads with `"SELECT uid FROM SC_Data." _ ..#WarningObject _ " WHERE kind = ? AND ... ORDER BY ""start"", uid"` binding `..#WarningKind`, passes `..#WarningObject` to `Shape.Warning`; remove `WarningsOf` and its name check; keep -30 gives none, other SQL errors and a refused shape answer internal; doc comments -- U-96.
- `src/OcuDocket/Test/Api/HumidityWarningsTest.cls` -- test (f) makes, compiles and deletes (also when a test fails) area subclasses from an XData template with `Step` "" and `WarningObject`/`WarningKind` overridden (`OcuZz72NoSuchObject`; `OcuHumidityReading`; `OcuHumidPeriod` with kind `zz72-nokind`), calling `Warnings()`; drop the not-plain-name case; header comment -- WARNINGS_* rows.
- `python/tests/test_lots_source.py` -- add `ConstantSqlTest`: a `constant(text, parameters)` reading the call's SQL argument (the second) as `_`-joined parts, each a string literal or `..#Name` of a same-file `Parameter Name = "literal";`; `NOT_CONSTANT` = the seven older reads by `file:method` and count, exact; tests: (a) the non-constant allow-listed calls equal `NOT_CONSTANT`; (b) Epic 7's reads (`EPIC_7` by `file:method` and count) are all constant; (c) `constant()` refuses a variable, an argument, a method call, `$Select`, a property, a parameter not in the file and one whose value is not a literal, and accepts literals and same-file literal parameters; update the module docstring and the `ALLOWED` comment -- U-96 SQL_* rows.
- `docs/readme/53-humidity.md` -- before "The sample was recorded on ...", say where it came from (Design Notes example); after it, the forecast's update time; keep every existing pinned sentence -- U-101.
- `python/tests/test_readme_humidity.py` -- the part names "National Weather Service", "gridpoint", the `gridpoint` and `station` of `data/weather-sample.json`, and "updated at <HH:MM> UTC" from its `forecastUpdateTime`; no British spelling in the part (the patterns of `ci/catalogs.py`, imported as `catalog()` already does) -- U-101, U-93.
- `.github/workflows/ci.yml` -- `install-probes` `timeout-minutes` raised by the measured growth of `--offline`, at least 1 (103 to 104) -- common rule for added browser cases.

**Acceptance Criteria:**
- Given the humidity tile in each of its live, stale and recorded states, when Sam reads it, then its time stands under the label "Weather data from" as the reading's data time in the date-time form, with a tier 1 test for each state, the Chromium gallery for each, and the offline lane on a real stack for the recorded state (U-93).
- Given every catalog entry and the README's task 3 part with its humidity terms, when the static checks and tier 1 run, then each passes the catalog lint (banned words, Fixed strings) and holds no British spelling, and a planted British spelling fails (U-93, U-97).
- Given the `%ExecDirectNoPriv` allow list, when `test_lots_source.py` runs, then the reads equal `ALLOWED` by file and count, every allow-listed call outside the frozen `NOT_CONSTANT` list takes constant SQL text, Epic 7's six reads among them, and a read that concatenates a variable fails naming its file and method (U-96).
- Given the humidity area on a stack, when `HumidityWarningsTest` runs, then the area still serves the recorded warning, a missing table gives none and a table without the head or a kind without texts answers internal, with the SQL text constant (U-96).
- Given task check 3 with no recorded warning listed, when Sam opens it, then a sentence above the table says so; and given a failed recorded warning on an install with a saved copy, then under the failed sentence a second says a reset makes it ready again, and on one without (IPM) it does not (U-101, U-97; tier 1 and the stack's Chromium test).
- Given the README's task 3 part, when a reader opens it, then it says the recorded sample is the National Weather Service's forecast for the warehouse's gridpoint CTP/109,38 with station KCXY's latest reading, recorded on Saturday, December 5, 2026, 18:31 UTC, from a forecast updated at 18:21 UTC (U-101).

### Review Findings

Code review, 2026-12-06, tier full-opus: blind-hunter, edge-case-hunter, verification-gap and acceptance-auditor ran, none failed. Of 43 rows, 28 became 15 entries (high 0, medium 2, low 13; 12 patched, 2 deferred, 1 in the Fix Pack) and 15 rows (14 entries) were rejected. Ledger: DW-363, DW-364.

- [x] [Review][Patch] MED: the README spelling test read only the task 3 part. So the "## The humidity KPI" section, with its terms, went unchecked, and no banned-word check ran on README text (AC 2, U-93) [python/tests/test_readme_humidity.py]. The whole of `53-humidity.md` is now checked against `BRITISH` and `BANNED`. Red was observed for "colour" and for "please" in the KPI section's prose. Under the part-only test, both stayed green.
- [x] [Review][Patch] LOW: the `BRITISH` comment claimed every inflection, but "colourful", "favourable", "neighbourhood" and others passed. The domain words "mould" and "vapour" were missing [ci/catalogs.py:7-8,43-56]. The -our stems now take any ending (no US word holds them). Vapour and mould are added. The comment and docstring are reworded, and the docstring no longer quotes British words. QA's `test_catalog_spelling.py` gains those forms and their US forms (mold, vapor, favorable, behavioral, neighborhood and others), and all of them pass.
- [x] [Review][Patch] LOW: "that day" was not checked [python/tests/test_readme_humidity.py]. The test now asserts that the forecast update's UTC date equals the recording's, and that the text says "UTC that day".
- [x] [Review][Patch] LOW: after the new sentences, "The check runs on it" read as the forecast. "These times" also took in the update time, which the screen never shows [docs/readme/53-humidity.md:11]. It now reads "runs on the sample", and the screen sentence names the humid period's start and the time the sample was recorded.
- [x] [Review][Patch] LOW: the `Warnings` doc comment said the SQL text holds both class parameters. Only `WarningObject` is in the text; the kind is bound [src/OcuDocket/Api/Humidity.cls:229-232]. Compiled clean on slot A.
- [x] [Review][Patch] LOW: the lead's fix `95490536` left the header and label of the bare compose check without the weather pin. The Auto Run Result still calls its failure environmental [ci/tests/package-files.test.sh:14-15,253]. Both now name the pin. The mutation and the green run are under Verification.
- [x] [Review][Patch] LOW: the header and PASS line of `ci/install-tier/offline.sh` did not name the new Chromium case [ci/install-tier/offline.sh:18-20,194].
- [x] [Review][Patch] LOW: the timeout comments cited `task_three_seconds` 23 s, but the build and QA recorded 22 s [.github/workflows/ci.yml:244, ci/tests/package-files.test.sh:20]. The limit stays 104.
- [x] [Review][Patch] LOW: the `Frame.savedCopy` doc comment was garbled [web/src/app/shell/frame.ts:65].
- [x] [Review][Patch] LOW: two check tests asserted only absence [web/src/app/humidity/humidity-check.spec.ts]. The listed case now also asserts that rows are shown, and the failed-load case that the failure notice is shown.
- [x] [Review][Patch] LOW (Rule 19): pins had no `mutation:` line for AC 1 (gallery, live and stale), AC 4 (the two "answers internal" rows) and AC 6 (the update-time sentence). Each was observed red and the lines are under Verification.
- [x] [Review][Patch] LOW (lead action): `python/tests/test_catalog_spelling.py` (QA) is untracked. Commit it with the story, or CI never runs the per-word guard.
- [x] [Review][Defer] MED: U-96, read against the owner's words ("a test fails if an allow-listed call takes anything but constant SQL text") [python/tests/test_lots_source.py NOT_CONSTANT] — deferred: escalated, owner=burndown, DW-363. The AC as epics.md words it (Epic 7's reads) is met: six calls are constant and pinned, and a new call or a changed method fails. Against the owner's words, though, seven allow-listed calls still take non-constant text (Epic 3's, frozen), and every warning the area serves passes through `Flow.Shape.ReadRow`'s. The frozen list pins call sites, not callers, so a new caller of a frozen read could pass new non-constant text with no test failing. Story 7.0 already rewrote every `Reconcile.Records` caller (`NotClosedCondition` writes kpiName and objectName into SQL text). Constant text there needs per-head-object SQL in `Flow/Shape.cls` and `Flow/CandidateWriter.cls`, which are off-limits under the narrowed Flow grant. The owner should confirm the scope.
- [x] [Review][Defer] LOW: committed lint data names British forms (the `BRITISH` patterns, the `catalogs.test.sh` mutants, the QA forms) [ci/catalogs.py] — deferred: wontfix-accepted, DW-364, reopen_if=the owner or a static check rules that lint data may not hold a British form.

**Fix Pack (for the lead; planning artifacts are not this stage's to edit):** UX-DR80 (`epics.md:525`), the tile-state table of `EXPERIENCE.md` (lines 715-717) and Story 7.4's ACs (`epics.md:3317`, `3321`) still name the tile's time fields "Weather source" and "Recorded". Since U-93, all three states read "Weather data from" (`humidity.tile.data-from`, Fixed). Add an [AMENDED 2026-12-06, U-93, Story 7.11] note there, so that a later story does not bring the old labels back.

**Veto-window notes (new public text):**
- "A reset makes it ready again." stands under "This warning could not be made ready.". "Again" is true: `AfterInstall.WaitListed` stops an install that has a failed row, so every saved copy holds the recorded warning listed. Read after "could not", though, it sounds odd.
- On the online demo a visitor cannot start a reset, and none is due while nothing has changed.
- "No storm warning from the recorded sample is listed" also stands beside a failed warning (matrix CHECK_FAILED_RESET). AD-27 keeps a failed warning "on the list ... marked as failed" on the strip, and the sentence means the product's listing.
- The README sentence is reworded in review.

**Rejected:**
- Edge, `false`: a subclass can override a parameter of a read. Decision 1 defines an override as a compile-time constant.
- Edge, `false`: removing the plain-name check lets a `WarningObject` like "OcuHumidPeriod AS p" run. It is a class parameter, code, and no runtime value reaches it.
- Auditor, `false`: the IPM case has no real-runtime check. `ci/install-tier/ipm.sh:251` pins `capturedAt` null on an IPM install, and tier 1 pins that the line is then left out.
- Verification gap, `low`: `assertFalse(set(EPIC_7) & set(NOT_CONSTANT))` cannot fail from product code. It guards the test's own two tables; the AC's pins are the other assertions.
- Edge, `low`: a typed or commented `Parameter` reads as not constant. That fails safe, by turning the test red with the read named, and no read in the tree uses one.
- Edge, `low`: `%ExecDirectNoPriv(` in a comment, Query or Trigger. This is the existing `CALL` behavior and fails loud.
- Edge, `low`: the route handler throws on a non-ok answer. That happens only on a broken stack, and the test is then red. Already rejected in the build's review.
- Edge, `low`: the two calls can land on either side of a listing. The recorded warning is listed during the install, before the ready marker, and a restore brings it back listed.
- Verification gap, `low`: the stack case does not assert `capturedAt` or the recorded warning first. It turns red, never falsely green, and design note 13 records the reliance.
- Verification gap, `low`: the no-head case relies on the install's `OcuHumidityReading` table. That table is declared by every step 1 install, and the old test relied on it too.
- Auditor, `low`: "Weather data from" and the date-time sit on two lines. AD-15 sets this (one helper, a label then the field); spec-bound.
- Auditor, `low`: only US spelling has a check. The other two public-text rules were checked in this review: the new text names no other contest entry and quotes no InterSystems source.
- Auditor and blind, `low`: the next-step sentence's wording and its showing on the demo. The spec gives the exact text (Tasks, decision 4), so this goes to the lead's veto window (notes above).
- Auditor, `low`: the none-listed sentence stands beside a failed warning. This is matrix row CHECK_FAILED_RESET (decision 5), and goes to the veto window.

## Spec Change Log

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 33 findings — high 0, medium 4, low 23, false 6, maybe-false 0
- findings:
  - `[medium]` `[patch]` Blind: the `BRITISH` patterns with an optional `u` (`colou?rs?` and kin) match the US words color, behavior, favorite, honor, neighbor, flavor — measured: each matched; fixed to the British forms only (`colours?|coloured|colouring` and kin), US forms added to the clean case in `catalogs.test.sh`.
  - `[low]` `[reject]` Blind: the closed `BRITISH` list misses other British forms (customise, labour, fibre) — it is a stated sample, a general `-ise` rule would flag US words; not worth the complexity.
  - `[low]` `[reject]` Blind: double-l forms (cancelled, travelled, modelled, judgement) are accepted by some US dictionaries — the spec's Tasks list them by name (spec-bound).
  - `[low]` `[patch]` Blind: a comma was missing before "1 for Story 7.11's" in the `package-files.test.sh` comment — added.
  - `[low]` `[reject]` Blind: the timeout rounding differs from "rounded up to 5 minutes" — the spec asks for the measured growth, at least 1 minute; a 5-minute step would be padding the job's limit.
  - `[low]` `[patch]` Blind: "fourth Chromium case" in the `ci.yml` and `package-files.test.sh` comments disagrees with the spec file's order (it is the third test of four) — reworded to "added Chromium case".
  - `[low]` `[patch]` Blind: the README test formats `forecastUpdateTime` without converting to UTC — `.astimezone(timezone.utc)` added.
  - `[false]` `[reject]` Blind: the README test does not check the recording time — `test_the_recorded_line_is_the_time_humidity_json_gives` already pins the recorded line, and the new test pins the order of recorded then updated.
  - `[low]` `[reject]` Blind: `savedCopy` reads `capturedAt`, not `resetNumber` or the demo state — Design Notes decision 4 and AD-17 name the saved copy as the condition; the demo has a saved copy and a reset.
  - `[false]` `[reject]` Blind: constant-SQL resolution at compile time is untested for `Api.Humidity` — `ConstantSqlTest` pins the source text and test (f) runs the compiled subclasses on a stack (6 of 6 green, red under the `-30` mutation).
  - `[low]` `[reject]` Blind: `METHOD` and `concatenated` parser gaps — the regex is anchored at line start, so a `///` comment never matches; a misparse fails safe (a read outside the frozen list fails).
  - `[low]` `[reject]` Blind: `RemoveAreas` after every test costs time — `ClassFixture.Remove` first tests existence, one dictionary lookup per class.
  - `[low]` `[patch]` Blind: the `HumidityWarningsTest` header comment had one over-long line — rewrapped.
  - `[medium]` `[patch]` Edge: same defect as the first Blind finding (US spellings match `BRITISH`), grouped with it — one fix.
  - `[medium]` `[patch]` Edge: `analyse[sd]?` flags "analyses", the US plural of analysis; and on checking it the pattern wrapper `\b%s\b` bound the word boundary to the first and last alternative only — the wrapper is now `\b(?:%s)\b`, `analyse|analysed|analysing`, and "analyses" and "color" are in the clean case (red observed before the fix).
  - `[low]` `[reject]` Edge: double-l forms — as the second Blind row (spec-bound).
  - `[low]` `[reject]` Edge: the `page.route` handler would hang on a non-ok real answer — only when the stack is already broken, and the test then times out in its own 240 s; no user-reachable failure.
  - `[false]` `[reject]` Edge: the second view may show the first stubbed answer — the hash change to home and back reopens the check, which makes new calls; the case ran green fresh and after a reset.
  - `[false]` `[reject]` Edge: `task.check` may be missing — the generated type has it required and the API's shape is pinned by the contract.
  - `[false]` `[reject]` Edge: `capturedAt` as an empty string — `contract/status.json` gives a time or null; an empty string is not an answer the API gives.
  - `[low]` `[reject]` Edge: the failed-next line is missing until the status arrives — the shell loads the status before any view opens; a late status shows the line when it arrives.
  - `[low]` `[reject]` Edge: a typed or inherited `Parameter` counts as not constant — it fails safe, and no read in the tree uses one.
  - `[low]` `[reject]` Edge: an empty method name keys a read as `file:` — it is not in the frozen list, so the test fails.
  - `[low]` `[patch]` Edge: a run that died leaves a Zz72 area class — `RemoveAreas` added to `OnBeforeAllTests`.
  - `[low]` `[patch]` Edge: the missing comma in `package-files.test.sh` — same fix as the Blind row.
  - `[low]` `[reject]` Edge (claim, low confidence): `noneListed` also holds beside a failed warning — as the matrix's CHECK_FAILED rows say.
  - `[low]` `[patch]` Verification gap: no `mutation:` line for the offline and gallery label, the area's `-30` branch (test (f)) and the browser next step — each applied and observed red (gallery 2 tests red in light and dark; `humidity.spec.ts:155` red; `HumidityWarningsTest` 1 of 6 red; `humidity-task.spec.ts` red at `.failed-next`, fresh and after a reset), restored byte-identical; lines written under `## Verification`.
  - `[low]` `[patch]` Verification gap: a unit test title claims a state before a load answers — renamed "when the load fails"; the stack case's reliance on the stack's saved copy is Design Notes decision 13 (a Docker stack has one), kept.
  - `[medium]` `[patch]` Verification gap (other): the `BRITISH` US-spelling defect — grouped with the first Blind finding.
  - `[low]` `[reject]` Verification gap (other): the spec's Code Map and decisions still describe `WarningsOf` — the fix is an edit to this build's spec.
  - `[low]` `[reject]` Intent alignment: task check 3's source line and column heading still say "Recorded" (reading A3) — Design Notes decision 3 keeps `humidity.tile.recorded-at` there.
  - `[low]` `[reject]` Intent alignment: no browser test covers the no-saved-copy case — the stack always has a saved copy; `frame.spec.ts` and `humidity-check.spec.ts` pin it and the always-true mutation went red.
  - `[false]` `[reject]` Intent alignment: the none-listed sentence shows also with a failed warning — it is the matrix's CHECK_FAILED_RESET row.

## Design Notes

**Owner answers:** U-93, U-96, U-97, U-101 (delegated, `answers-2026-12-06b.md`; cycle log lines 253-256). Measured against the code before planning: README recording time already stated and pinned (keep, mutation line only); allow list exact and pinned (mutation line only); catalog and README texts pass `ci/catalogs.py` and hold no British spelling (pin with the new rule); everything else falls short as stated in the Intent.

**Governing ADs:** AD-15 (a clock time is a field after a catalog label, one helper, one date-time form: so "Weather data from" is a label, not a sentence holding a time); AD-22 (tests name a state, except Fixed wording: the owner's label becomes Fixed); AD-20 (the tile shows the data time; recorded data never "now"); AD-7, AD-12, AD-27 (a failed candidate stays failed until a restore; the saved copy holds every warning listed, so a reset makes the recorded warning ready again); AD-17 (IPM has no saved copy and no reset); AD-14 (no contract change); AD-18 (screen strings from the catalogs, `npm run lint`); AD-28 (the area's warning comes from `Flow.Shape`, unchanged).

**Decided in-stage:**
1. *"Constant SQL text"* is string literals joined by `_` with `..#Name` of a literal `Parameter` in the same class: resolved at compile time and never from a caller (measured: an override in a subclass is also a compile-time constant). Bound values (`?`) are not SQL text.
2. *Scope of U-96's test:* the AC's Given is "the allow list of reads Epic 7 added"; Epic 7's six reads are pinned constant, and every allow-listed call outside a frozen, exact list of seven older reads must be constant, so a new read cannot be non-constant. Making those seven constant would edit `Flow/Shape.cls` and `Flow/CandidateWriter.cls` (off-limits under the narrowed Flow grant) and Epic 3 or 7.0 code outside this story's conditions. Observation for the lead, not a ledger entry: they compose SQL from arguments (object names, column lists, a condition).
3. *The tile's label:* the owner's "Weather data from" for all three states (the recorded sample's time is its data time, as the KPI's "against" term says); `humidity.tile.recorded-at` "Recorded" stays for task check 3's column heading and its source line.
4. *Next step:* a reset is the one next step for a failed warning (AD-27); it exists only with a saved copy, so the line shows when the status's `capturedAt` is set. The Fixed sentence `storm-warning.warning.failed` (UX-DR75, Epic 11's ACs) is not changed: the step is a second sentence, in the Humidity catalog because only task check 3 shows it for the recorded warning (for a live warning a reset does not promise it back).
5. *None-listed:* shown when the check's rows are empty (what the reader sees), above the table, also beside a failed warning; the shared table component is unchanged.
6. *README golden text* (between the opening paragraph's facts and the pinned line):
   > The recorded sample comes from the US National Weather Service: its forecast for the warehouse's gridpoint, CTP/109,38 (the square of the service's forecast grid that holds the warehouse's coordinates), and the latest reading of the nearby station KCXY. The sample was recorded on Saturday, December 5, 2026, 18:31 UTC. The forecast in it had been updated at 18:21 UTC that day.
7. *US spelling rule* lives in `ci/catalogs.py` (the catalog lint) and is imported by the README part's test (extend, don't copy); the static checks' `licence` rule stays.

**Decided in-stage (build):**
8. The new `BRITISH` list in `ci/catalogs.py` writes the license pattern with a bracket (`licen[c]es?`), as `ci/static-checks.sh` does, because that check forbids the British spelling anywhere in the tree, this file included; the finding names the word found.
9. `ConstantSqlTest` reads the SQL argument as the second argument of each call and names each call by the nearest preceding method; a parameter whose value is not one string literal counts as not constant.
10. The failed-next line reads a computed `savedCopy` of the check component, which reads `Frame.savedCopy`; the check's frame stays private.
11. `ci/tests/package-files.test.sh` pins the `install-probes` timeout (103) and holds the comment that sums it: both moved to 104 with `ci.yml` (outside the story's footprint list, needed so the pin and the workflow agree).
12. The area subclasses of test (f) are named `OcuDocket.Test.Api.Zz72NoTableArea`, `Zz72NoHeadArea` and `Zz72NoKindArea`, made from an `AreaSource` XData with `Step` "" and removed in `OnAfterOneTest`, `OnAfterAllTests` and at the end of the test.
13. The stack's Chromium case answers `/v1/humidity` and `/v1/humidity/task-check` from the real answers (`route.fetch()`), with the rows and warnings changed; it does not read the saved copy through a session (the failed next step showing proves it).

**Veto window (for the lead):** new public text not in the UX or PRD: `humidity.task.none-listed`, `humidity.task.failed-next`, the README sentences in note 6. "Weather data from" is the owner's wording (U-93).

**Ledger:** none owned by this story.

**Integration ACs:** no new service. Consumer `HumidityCheckComponent` reads the new `Frame.savedCopy` (from the real status call) and shows the next step on a real Docker stack (`humidity-task.spec.ts`). Consumes: Story 7.4 (tile), 7.5 (task check 3), 7.2 (area warnings, catalog), 1.x frame and status call. Consumed-by: Epic 11 (may reuse `humidity.tile.data-from` and the saved-copy flag), Epic 18 (the demo has a saved copy, so the next step shows there).

**Extend, don't copy (Rule 2):** `ConstantSqlTest` reuses `calls()`/`arguments()`; the British list sits beside `BANNED`; the runtime area subclasses follow `AreaTest`'s template; the new lines reuse the check's `.failed`/`.no-live` muted style.

**Footprint extensions (none contended):** `src/OcuDocket/Text/Humidity.cls`, `src/OcuDocket/Test/Api/HumidityWarningsTest.cls`, `python/tests/test_lots_source.py`, `python/tests/test_readme_humidity.py`, `ci/catalogs.py`, `ci/tests/catalogs.test.sh`, `docs/readme/53-humidity.md`, `web/src/app/humidity/**`, `web/src/app/shell/frame.ts`, `web/src/app/shell/frame.spec.ts`, `web/components/humidity-tile.spec.ts`, `web/browser/humidity.spec.ts`, `web/browser/humidity-task.spec.ts`, `.github/workflows/ci.yml`. In footprint: `src/OcuDocket/Api/Humidity.cls`. No Flow class is touched.

**Rule 3:** user-facing: the offline lane's Chromium specs on a real stack (tile label, both new sentences) and the gallery in Chromium.

## Verification

Export `TMPDIR` as the session scratchpad. Folders only with `mktemp -d "$TMPDIR/ocd.XXXXXX"`; never remove them (Rule 22). Build each tree from the working tree (scratchpad `GIT_INDEX_FILE`, `git add -A`, `git write-tree`, `bash ci/release-tree.sh "$(mktemp -d "$TMPDIR/ocd-e7-711.XXXXXX")/e7tree" --ref <tree>`), each in its own folder (DW-165): `$D` is the tree built for a loop pass, `$D2` the one built from the final working tree before the once runs. One stateful call per foreground tool call, `timeout: 600000`, output to a scratchpad log; a run the harness backgrounds is waited for, never restarted. A stack session runs one class as in Story 7.10 (`^UnitTestRoot`, `DebugRunTestCase(...,"/nodelete")`). Destructive checks only on throwaway `ci/stack.sh` stacks this stage starts and takes down; never slot A for tests.

**Commands:**
- (loop) `cd python && python3.12 -I -B -m unittest discover -s tests -t . -p 'test_lots_source.py'`, then the same with `test_readme_humidity.py` and `test_storm_warning_catalog.py` -- expected: OK.
- (loop) `bash ci/tests/catalogs.test.sh`, `bash ci/tests/readme.test.sh`, `bash ci/static-checks.sh` -- expected: each exits 0.
- (loop) `cd web && npm run lint`, then `cd web && npm test` -- expected: pass.
- (loop) `cd web && npm run gallery > "$TMPDIR/gallery.log" 2>&1; echo rc=$?` -- expected: rc=0; `humidity-tile.spec.ts` passes in light and dark.
- (loop) Slot A, compile only: `iris_server_info` (`server: "ocudocket-slot-a"`, 2026.1), then `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of `Api/Humidity.cls`, `Text/Humidity.cls`, `Test/Api/HumidityWarningsTest.cls` -- expected: clean.
- (loop) `bash ci/stack.sh up --name s711 --from "$D" > "$TMPDIR/s711.log" 2>&1; echo rc=$?`; one session each for `Api.HumidityWarningsTest`, `Api.HumidityTest`, then the two in reverse order; `bash ci/stack.sh down --name s711` -- expected: all pass, method counts equal the classes' `Test` methods, no `Zz72` class left compiled, `ci/stack.sh ls` lists no `s711`.
- (loop) `bash ci/install-tier.sh --tree "$D" --offline > "$TMPDIR/it-offline.log" 2>&1; echo rc=$?` -- expected: rc=0; `humidity.spec.ts` and `humidity-task.spec.ts` PASS; record `offline_seconds=` against 142 s (Story 7.10).
- (once) `bash ci/tests/python-unit.test.sh`, then `bash ci/tests/static-checks.test.sh`, each its own call -- expected: PASS each.
- (once) `bash ci/tier.sh 2 --from "$D2" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: PASS, methods 599 + added (last 560 s).

**Mutations (Rule 19; each red observed, restored byte-identical with `cp` from a scratchpad copy, `git status --short` unchanged):**
- U-93: the recorded field back to `humidity.tile.recorded-at` -> `humidity-tile.spec.ts` recorded test red; `humidity.tile.data-from` text changed -> `catalogs.test.sh`'s repository case and `ci/catalogs.py check` red (Fixed).
- U-93/U-97: "labeled" changed to "labelled" in `53-humidity.md` -> `test_readme_humidity.py` red; a British entry -> `catalogs.test.sh` mutant.
- U-96 exact (existing pin): one more `%ExecDirectNoPriv` call in `Api/Humidity.cls` -> `ExecDirectNoPrivAllowListTest` red.
- U-96 constant: the current `WarningsOf` (red-first, before the change) and `Feed.WriteReadings`' `..#ReadingsObject` replaced by a local variable -> `ConstantSqlTest` red naming the file and method.
- U-101/U-97: the none-listed `@if` removed -> `humidity-check.spec.ts` and `humidity-task.spec.ts` red; `savedCopy()` read as always true -> the IPM case red.
- U-101 README: the source sentence removed -> `test_readme_humidity.py` red.

**Mutations observed (Rule 19, each restored with `cp` from a scratchpad copy; `git status --short` identical before and after):**
- U-93 tile: mutation: the recorded field back to `humidity.tile.recorded-at` in `humidity-tile.component.html` -> `humidity-tile.spec.ts` red (2 tests: the recorded state and the "Weather data from" recorded test).
- U-93 Fixed: mutation: `humidity.tile.data-from` text "Weather source" in `Text/Humidity.cls` -> `ci/catalogs.py check` and `catalogs.test.sh` repository cases red ("not spelled exactly").
- U-93/U-97 README: mutation: "labeled" to "labelled" in `53-humidity.md` -> `test_readme_humidity.py` red (2 tests: the labeled sentence and no British spelling); catalog: `catalogs.test.sh` mutants "The colour of the tile" and "Organised by lot" red with "holds the British spelling colour" / "organised", and the US forms pass.
- U-96 exact: mutation: one more `%ExecDirectNoPriv` call in `Api/Humidity.cls` -> `ExecDirectNoPrivAllowListTest` and `test_epic_7_reads_take_constant_sql_text` red.
- U-96 constant: mutation: `..#WarningObject` replaced by a local variable `object` in `Api/Humidity.cls` (the shape of the old `WarningsOf`) -> `ConstantSqlTest` red naming `Api/Humidity.cls:Warnings`; mutation: `..#ReadingsObject` replaced by a local variable in `Flow/Feed.cls` -> red naming `Flow/Feed.cls:WriteReadings`.
- U-101 none-listed: mutation: the none-listed `@if` removed from `humidity-check.component.html` -> `humidity-check.spec.ts` red (3 tests) and, on a `--offline` stack, `humidity-task.spec.ts` red (fresh and after a reset).
- U-101/U-97 next step: mutation: the check's `savedCopy` always true -> the no-saved-copy test red; mutation: `Frame.savedCopy` always true -> `frame.spec.ts` no-saved-copy test red.
- U-93 gallery and offline lane: mutation: the recorded field back to `humidity.tile.recorded-at` in `humidity-tile.component.html` -> `components/humidity-tile.spec.ts` red in light and dark (the recorded-sample test), and on a `--offline` stack `humidity.spec.ts:155` red.
- U-96 area: mutation: the `-30` branch of `Api.Humidity.Warnings` made to throw `internal` -> `HumidityWarningsTest` red on a stack (`TestAMissingTableGivesNoWarningsAndARecordTheShapeRefusesAnswersInternal`; the other five pass).
- U-101/U-97 browser next step: mutation: `Frame.savedCopy` always false -> on a `--offline` stack `humidity-task.spec.ts` red at the `.failed-next` assertion, fresh and after a reset.
- U-93/U-97 lint: mutation: the group `(?:%s)` of the `BRITISH` pattern wrapper removed -> `catalogs.test.sh` clean case "the US forms of the British spellings" red ("analyses" matched), restored.
- U-101 README: mutation: the source sentence removed from `53-humidity.md` -> `test_readme_humidity.py` red (the source-and-times test).

**QA (2026-12-06; each restored with `cp` from a scratchpad copy, `git status --short` identical before and after):**
- (QA) `python/tests/test_catalog_spelling.py` (new, tier 1, found by `unittest discover`): every British form of `ci/catalogs.py` `BRITISH` is found and named by its label (44 forms, every label of the list covered), and 93 valid US words and their stem neighbors (analysis, analyses, analyst, organism, organist, programmer, greyhound, parameter, license in four forms, among, while, judgment, defense) are not refused. Measured: no valid US word is refused today; the closed list's double-l and variant forms (cancelled, modelled, travelled, traveller, labelled, catalogue, judgement, grey, whilst, amongst) are refused by design (spec-bound; some US dictionaries list them as variants), a note for the lead.
- (QA) mutation: the `analyse` pattern widened to `analys\w*` -> `test_catalog_spelling.py` red (4: "analysis", "analyses", "analyst", the US sentence). mutation: `traveller` dropped from the `travelled` pattern -> red (the British-forms test, word `traveller`).
- (QA) U-93 live and stale fields (the spec observed only the recorded one): mutation: the live field of `humidity-reading.component.html` back to `humidity.tile.recorded-at` -> `humidity-tile.spec.ts` red (3: live, live with no peak, the Fixed live test); mutation: the stale field the same -> red (2: stale, the Fixed stale test). (A key that does not exist, `humidity.tile.weather-source`, fails the Angular build first: red too.)
- (QA) Independent re-run on throwaway stacks (all torn down, `ci/stack.sh ls` lists no `qa711`): `HumidityWarningsTest` 6 of 6 on stack `qa711` and no `Zz72` class left compiled; `install-tier.sh --offline` passes (`offline_seconds=127`, `task_three_seconds=22`).

**Code review (2026-12-06). Each mutation was restored with `cp` from a scratchpad copy, and `git status --short` and the files' md5 were identical before and after.**
- (CR) U-93, gallery live and stale. mutation: the live and stale fields of `humidity-reading.component.html` back to `humidity.tile.recorded-at` -> `components/humidity-tile.spec.ts` red in 4 tests (live and stale, in light and dark). After restoring, the gallery was rebuilt: 24 passed.
- (CR) U-96, area internal rows. mutation: in `Api.Humidity.Warnings`, the first `%SQLCODE < 0` throw made `Quit warnings`, and the shape's refusal made `Continue` -> on throwaway stack `cr711` (tree `3b0492d`, the working tree with the mutation), `HumidityWarningsTest` is red at "a table without the head's columns answers internal" and "the call answers internal". The -30 row and the other five methods pass, and no `Zz72` class was left. The stack is down, and `ci/stack.sh ls` lists no `cr711`.
- (CR) U-101, update time. mutation: the sentence "The forecast in it had been updated at 18:21 UTC that day." removed -> `test_readme_humidity.py` red (the source-and-times test).
- (CR) U-101, "that day". mutation: `forecastUpdateTime` in `data/weather-sample.json` set a day earlier -> red (the update's date is not the recording's).
- (CR) U-93, the whole README file. mutation: "colour", then separately "please", added to the prose of the humidity KPI section -> `test_the_file_holds_no_british_spelling_and_no_banned_word` red. The part-only test before review stayed green on both.
- (CR) U-93/U-97, the lint list. mutation: the colour pattern back to its closed forms -> `test_catalog_spelling.py` red (colourful). mutation: the mould entry dropped -> red (mould, mouldy, and every label covered).
- (CR) The lead's fix `95490536`. mutation: a second environment line in `ci/bare-compose.yml` -> `package-files.test.sh` red at the bare compose check ("want only the weather pin"). After restoring it exits 0, so the failure the Auto Run Result calls environmental is fixed.
- (CR) Final tree: the four Python modules OK; `python-unit.test.sh` 593 tests; `catalogs.test.sh`, `readme.test.sh`, `static-checks.sh`, `package-files.test.sh`, `install-tier-cli.test.sh` and `storm-checks.test.sh` exit 0; `npm run lint` and `npm test` (16 files, 471 tests) pass; `Api/Humidity.cls` compiles clean on slot A (IRIS 2026.1, `SC`). The `BRITISH` list, run over the catalogs and README parts of `feature/OCD_OcuDocket_Build`, `OCD-epic10` and `OCD-epic18` (via `git archive`), refuses nothing.

**Shared surfaces:** the Humidity catalog's keys (`humidity.tile.weather-source` removed: every web spec using it), `ci/catalogs.py` `FIXED` and its lint rules (every catalog), `Frame`'s members (spec stubs of the humidity check), `Api.Humidity.WarningsOf` (removed; `HumidityWarningsTest`), `test_lots_source.py` lists, the offline lane's browser cases and seconds, tier 2 class and method totals, `install-probes` timeout. Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary:** the humidity tile labels its time "Weather data from" in the live, stale and recorded states (Fixed string `humidity.tile.data-from`); `Api.Humidity.Warnings` reads constant SQL text (`WarningsOf` removed) and `ConstantSqlTest` fails any allow-listed read outside the frozen list of seven older reads whose SQL text is not constant; task check 3 says in words when no recorded warning is listed and, with a saved copy, gives the next step under the failed sentence (`Frame.savedCopy`); the README's task 3 part names the National Weather Service, gridpoint CTP/109,38, station KCXY, the recording time and the forecast's update time; the catalog lint and the README part's test reject British spellings.

**Files changed:** `src/OcuDocket/Text/Humidity.cls` (labels, two sentences); `src/OcuDocket/Api/Humidity.cls` (constant SQL, `WarningsOf` gone); `src/OcuDocket/Test/Api/HumidityWarningsTest.cls` (run-time area classes); `ci/catalogs.py` (Fixed entry, `BRITISH`); `ci/tests/catalogs.test.sh` (mutants and clean cases); `ci/tests/package-files.test.sh` and `.github/workflows/ci.yml` (`install-probes` 103 to 104); `python/tests/test_lots_source.py` (`ConstantSqlTest`); `python/tests/test_readme_humidity.py`; `docs/readme/53-humidity.md`; `web/src/app/humidity/*` (tile, reading, check and their specs), `web/src/app/shell/frame.ts` and `frame.spec.ts`; `web/components/humidity-tile.spec.ts`; `web/browser/humidity.spec.ts`, `web/browser/humidity-task.spec.ts`.

**Footprint extensions (none contended):** as listed under Design Notes, plus `ci/tests/package-files.test.sh` (pins the timeout) and doc comments in `web/src/app/humidity/humidity-reading.component.ts` and `humidity-tile.component.ts`. No Flow class is touched.

**Review:** 33 findings; patches applied 9 entries (medium 2: the `BRITISH` US-spelling false positives, and the `analyses` match with the unscoped alternation wrapper; low 7: comma, label wording, UTC conversion, header rewrap, area cleanup before the class, test title, mutation lines); none deferred; 17 rejected with the reasons in the triage log (6 false, 11 low not worth fixing or spec-bound).

**Follow-up review recommended:** true. Two medium entries were patched, both in the `BRITISH` list of `ci/catalogs.py`; the unverified risk is another valid US word that a pattern still matches, which only a later catalog or README text would show.

**Verification performed (final tree):** Python tier 1 modules OK (`test_lots_source`, `test_readme_humidity`, `test_storm_warning_catalog`); `catalogs.test.sh`, `readme.test.sh`, `static-checks.sh` exit 0; `npm run lint` and `npm test` pass; `npm run gallery` 198 passed; slot A compile of the test class clean; stack `s711` (torn down): `HumidityWarningsTest` 6 of 6 and `HumidityTest` 14 of 14 in both orders, no Zz72 class left; `install-tier.sh --offline` passes (`offline_seconds=132` against 142, `task_three_seconds=22` against 19); `python-unit.test.sh` 588 tests and `static-checks.test.sh` pass; tier 2 passes (68 classes, 599 methods, 10 scripts, `tier_seconds=560`). `ci/tests/package-files.test.sh` has one failing check, `bare compose file ... builds or changes the image`, which reads `docker compose config` of `ci/bare-compose.yml`, a file this story does not touch (environmental; the 104 timeout cases pass).

**Residual risks:** the seven older reads that name a table or columns from an argument stay frozen in `NOT_CONSTANT` (they need `Flow/Shape.cls` and `Flow/CandidateWriter.cls`); veto window for the lead: `humidity.task.none-listed`, `humidity.task.failed-next` and the README sentences.
