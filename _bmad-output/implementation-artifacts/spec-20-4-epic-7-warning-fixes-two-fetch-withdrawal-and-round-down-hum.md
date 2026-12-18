---
title: 'Story 20.4: Epic 7 warning fixes: round-down humidity'
type: 'bugfix'
created: '2026-12-07'
status: 'done'
baseline_revision: '40490962bb475652fe796ebf4ddc53d4a5e2b6cc'
baseline_commit: '40490962bb475652fe796ebf4ddc53d4a5e2b6cc'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md'
warnings: ['oversized']
deferred: []
---

# Story 20.4: Epic 7 warning fixes: round-down humidity

<intent-contract>

## Intent

**Problem:** The recorded sample's current reading, 89.58, is served and shown as "90%" beside task 3's rule "90% or more", so a reading under the threshold reads as meeting it (DW-390). The owner reversed the earlier veto (U-111): a humidity figure shown beside a "{n}% or more" rule is rounded down to a whole percent.

**Approach:** Add one round-down humidity form to the one formatter (`OcuDocket.Text.Formatter`) and use it, server side (AD-15), for the figures that sit beside the rule: the humidity KPI's figures (the humidity tile and the readings under task check 3's rule) and task check 3's highest-humidity row (its "now" and the README's answer). A test pins each of the three places: the tile, task check 3 and the README's answer row.

## Boundaries & Constraints

**Always:**
- Round down means floor to a whole percent: 89.58 is "89%", 89.99 is "89%", 90 is "90%", 100 is "100%", .5 is "0%". The figure's `value` stays the raw stored value; only `text` changes. Non-decimal text is refused, as `Humidity` refuses it.
- Figures beside a rule (changed): `GET /v1/humidity` `live`, `peak` and `recorded` (the home humidity tile and the reading block under task check 3's rule), the humidity KPI's figure in `GET /v1/kpis` (the tile's own KPI, kept equal to the tile's reading), `GET /v1/humidity/task-check` `live`, and task check 3's third row (highest humidity: `now` and `expected`). The README's answer row "Highest forecast humidity" states the expected highest rounded down.
- Figures not beside a rule (unchanged, still `Formatter.Humidity`, half up): the storm warning's title and facts as `OcuDocket.Flow.Shape` serves them (the strip, the issue list, the warning in `GET /v1/humidity` `warnings`), the product issue's text, and the rule's own threshold (a whole-percent setting, so both forms agree).
- Task check 3 keeps passing (marks compare values, which do not change) and the recorded sample's warning record is unchanged (FR-30).

**Never:**
- Edit `src/OcuDocket/Flow/**` (`Shape.cls` included), `src/OcuDocket/Store/**`, `contract/**`, `demo/**`, `mcp/**`, `expected/**`, or any catalog text. No rounding or parsing in the browser.
- Change `Formatter.Humidity`'s behavior, or plan anything for U-110, the two-fetch withdrawal (Story 20.5).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| TILE_RECORDED (DW-390) | Offline step 1 install: only the recorded sample, current 89.58 | `/v1/humidity` `recorded.humidity` = {text "89%", value "89.58"}; the tile shows "Recorded sample: 89%"; `/v1/kpis` OcuHumidity figure text "89%" | No error expected |
| TILE_LIVE | Live fetch: current 89.58, forecast peak 92.5 | `live` "89%", `peak` "92%"; tile figure equals `live` text | No error expected |
| CHECK_LIVE | Same live fetch; `GET /v1/humidity/task-check` | `live.humidity.text` "89%" beside `rule.threshold.text` "90%" | No error expected |
| CHECK_ROWS | Recorded warning whose highest fact value is 95.6; humidity.json highest 95.6 | Third row `now.text` and `expected.text` "95%", values "95.6" (a mark compares values, so it is unchanged) | No error expected |
| CHECK_FRESH (FR-30) | Install's recorded warning (highest 100) | Three rows match the README; highest text "100%"; warning record and strip title unchanged | No error expected |
| README | `expected/supplied/2026-12-11/humidity.json` highest "100" | Answer row states "100%", the expected highest rounded down; `ci/readme.py` PASS | No error expected |
| NOT_BESIDE | A warning fact or title with 95.6 | Still `Formatter.Humidity`: "96%" (unchanged path; `FormatterTest.TestHumidityIsWholePercent` keeps pinning half up) | No error expected |
| REFUSED | Text "wet", "." or a `$Double` | Refused with the formatter's exception, as `Humidity` | Exception, as today |

</intent-contract>

## Code Map

- `src/OcuDocket/Text/Formatter.cls` -- `Humidity` (line 74, half up through `Scaled`, line 109); `Scaled` refuses non-decimals and adds 1 when the first dropped digit is 5 or more (line 121). The new method extends this (Rule 2).
- `src/OcuDocket/Ops/HumidityKpi.cls` -- `Humidity(raw)` (line 90) is the one formatting of the humidity KPI's figures: `Figure` (line 79, the `/v1/kpis` figure) and `Api.Humidity.ReadingOf` (line 278, via `$ClassMethod(declaration, "Humidity", raw)`) both call it. Allowed path (`Ops/`).
- `src/OcuDocket/Api/Humidity.cls` -- `CheckRows` (line 99): highest row `now` passes Shape's fact figure through (line 112), `expected` formats with `Formatter.Humidity` (line 115). `Rule` (line 186) formats the threshold. `TaskCheck`'s `live` is `Payload`'s reading. Marks compare by value (`Api/Marks.cls` `ValueOf`).
- `src/OcuDocket/Flow/Shape.cls` -- `FactOf` line 173 formats a humidity fact with `Formatter.Humidity`. Read-only (contended); this is why `CheckRows` re-forms the row's text from the fact's value.
- `src/OcuDocket/Test/Text/FormatterTest.cls` -- `TestHumidityIsWholePercent` (line 103): keep; add a sibling test.
- `src/OcuDocket/Test/Api/HumidityTest.cls` -- `AssertSampleCurrent` line 261 (text = `Formatter.Humidity`), `TestALiveReadingShowsItsFiguresItsPeakAndNoStaleMark` line 302 ("93%" for 92.5); helpers `Fetch`, `Rebuild`, `Envelope`, `Tile`, `Capture.Dispatch`. The only tier 2 class that reads these texts (grep of `src/OcuDocket/Test`, `ci/tests`, `web/browser`, `python/tests`).
- `src/OcuDocket/Test/Api/HumidityTaskCheckTest.cls` -- `Recorded`, `Warning` helpers (lines 63-78); CheckRows is pure, tested with built warnings (as `TestASoftGoodsBlockGivesAFourthRow`).
- `python/tests/test_readme_humidity.py` -- `test_the_hours_and_highest_lines_are_marked_and_state_the_figures` (line 128) states the highest verbatim.
- `docs/readme/53-humidity.md` -- answer row "Highest forecast humidity: ...100%." Already the rounded-down form; no edit expected.
- `ci/readme.py` -- compares a marked figure exactly (`expected.same`); unchanged (see Design Notes).
- `web/browser/humidity.spec.ts` -- offline install tier: tile text equals the API's; `committedCurrent` is the sample's 89.58 row.
- `web/src/app/humidity/humidity-tile.spec.ts` line 30, `web/components/answers.ts` line 79 -- stubs pair value "92.5" with text "93%".

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Text/Formatter.cls` -- add `HumidityDown(text)`: whole percent rounded down ("89%"), sharing `Scaled`'s parsing and refusals (for example an optional round-down argument to `Scaled`); `Humidity` unchanged -- one formatter (AD-15).
- `src/OcuDocket/Ops/HumidityKpi.cls` -- `Humidity(raw)` text from `Formatter.HumidityDown`; doc comment says rounded down -- tile, its KPI figure and the readings under the rule.
- `src/OcuDocket/Api/Humidity.cls` -- in `CheckRows`, the highest row's `now` is `Figure(HumidityDown(fact value), fact value)` and its `expected` uses `HumidityDown`; doc comments updated -- task check 3's row beside the rule.
- `src/OcuDocket/Test/Text/FormatterTest.cls` -- add `TestHumidityDownIsWholePercentRoundedDown`: 89.58, 89.99, 90, "90.00", 100, .5, 0, and the refusals.
- `src/OcuDocket/Test/Api/HumidityTest.cls` -- line 261 asserts `HumidityDown`, and for the sample "89%" (not "90%"); line 302 becomes "92%" ("92.5 is written 92%"); add `TestAReadingUnderTheThresholdIsRoundedDownOnTheTileAndUnderTheRule` (DW-390): a live fetch with current 89.58 and a 92.5 peak, rebuilt; `/v1/humidity` live "89%" and peak "92%", `/v1/kpis` tile figure "89%", and `/v1/humidity/task-check` `live.humidity.text` "89%" with `rule.threshold.text` "90%".
- `src/OcuDocket/Test/Api/HumidityTaskCheckTest.cls` -- add `TestTheHighestRowIsRoundedDown`: a recorded warning (from `Recorded`) whose third fact figure is {text "96%", value "95.6"}, with figures `humid-period.highest` "95.6", gives `now.text` and `expected.text` "95%" and values "95.6"; with no figures, `now.text` is still "95%".
- `python/tests/test_readme_humidity.py` -- add a `whole_percent_down(value)` helper (Decimal floor), test it (89.58 is "89", 89.99 is "89", "100" is "100"), and state the highest line as `whole_percent_down(expected highest) + "%"`; header updated -- README pin (DW-390).
- `web/browser/humidity.spec.ts` -- assert the committed current's fraction is .5 or more (so half up would differ), `recorded.humidity.text` equals `Math.floor(committedCurrent.humidity) + '%'` ("89%"), and the tile line reads "Recorded sample: 89%"; header updated -- the tile at the screen.
- `web/src/app/humidity/humidity-tile.spec.ts`, `web/components/answers.ts` -- stub peak value "92.5" becomes "93" (text "93%" stays) -- stubs stop pairing a value with half-up text.

### Rework 1 (lead, 2026-12-07: the epic's whole static job in the Linux container, after the integrate-forward)

- [x] [CI] ci/tests/signature.test.sh: FAIL "print differs from ci/seams.txt": `python3 -I ci/signature.py print` lists `catalog	src/OcuDocket/Text/Formatter.cls	ClassMethod HumidityDown(text As %String) As %String` and `ci/seams.txt` lacks it (this story added the public Formatter method) -- record the new catalog line in `ci/seams.txt` exactly as `print` writes it (the file is the pinned catalog of the seams), then `bash ci/tests/signature.test.sh` passes; add `ci/tests/signature.test.sh` to this spec's Verification `(once)` lines.

**Acceptance Criteria:**
- Given an offline step 1 install, when the home view loads, then the humidity tile reads "Recorded sample: 89%" for the recorded 89.58 and `GET /v1/humidity` serves {text "89%", value "89.58"} (DW-390, U-111).
- Given a live reading of 89.58, when task check 3 is read through `GET /v1/humidity/task-check`, then its live reading reads "89%" beside the rule's "90%", and its highest row is rounded down the same way.
- Given the README part, when the README test and `ci/readme.py check` run, then the answer row states the expected highest rounded down to a whole percent and every marker matches.
- Given the install's recorded storm warning, when task check 3 runs on the screen, then all three rows still read "Matches the README" and the warning's title, facts and record are unchanged (FR-30).
- Given a figure not beside a rule (a warning's title or fact), when it is served, then it is unchanged (`Formatter.Humidity`).

### Review Findings

Code review 2026-12-07 (cr-1, full tier: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; diff `d66a0937..HEAD` plus the untracked QA class, bookkeeping left out). 14 findings after triage: 0 decision-needed, 4 patch, 1 defer, 9 rejected. The patches add two footprint extensions (neither contended): `src/OcuDocket/Test/Product/IssueKpiFixture.cls` and `web/components/humidity-tile.spec.ts`.

- [x] [Review][Patch] `HumidityFigureScopeTest.Make` copies `IssueKpiFixture.Record`'s record to change only `highest` (Rule 2, no reason stated) [src/OcuDocket/Test/Api/HumidityFigureScopeTest.cls:58] -- med, fix-risk low (an optional trailing argument with today's default), in-story. Fixed: `IssueKpiFixture.Record` takes an optional `highest` (default 93, written as a number as before) and `Make` calls it; `CandidateKpiFixture`'s four-argument override compiles.
- [x] [Review][Patch] Test headers no longer state what the classes pin and do [src/OcuDocket/Test/Api/HumidityTaskCheckTest.cls:1, src/OcuDocket/Test/Api/HumidityTest.cls:1, src/OcuDocket/Test/Text/FormatterTest.cls:1, src/OcuDocket/Test/Api/HumidityFigureScopeTest.cls:1] -- low, fix-risk low, in-story (Rule 14). `HumidityTaskCheckTest` says the texts are "never written out" (the new test writes 95% and 96%); `HumidityTest` omits the task check call; `FormatterTest` names only half away from zero; `HumidityFigureScopeTest` understates what its fixture does and names surfaces the test does not call. Fixed: each header states what the class now pins and does.
- [x] [Review][Patch] The web peak stubs (value 93, text 93%) no longer catch a screen that formats `value` itself (AD-15): every stub the tile shows has text equal to value plus "%" [web/src/app/humidity/humidity-tile.spec.ts:30, web/components/answers.ts:79] -- low, fix-risk low, in-story. Value 92.5 with the served round-down text 92% keeps the Task's aim (no value paired with half up text) and fails `${value}%` and `Math.round`. Fixed: both stubs are {text "92%", value "92.5"}, and the peak assertions read 92% (also `web/components/humidity-tile.spec.ts:74`).
- [x] [Review][Patch] The docstring of `test_readme_humidity.py` keeps one 208-character line [python/tests/test_readme_humidity.py:10] -- low, fix-risk low, in-story. Fixed: reflowed.
- [x] [Review][Defer] AD-15's "Formats do not depend on context", EXPERIENCE.md's Humidity row (line 334), UX-DR151 and the formatter AC (epics.md lines 689 and 1180) do not record U-111: humidity beside a "{n}% or more" rule is rounded down and every other humidity half up, so a stored 95.6 reads 96% in the warning and 95% in task check 3's row -- deferred: med, out-of-footprint (planning artifacts; an AD amendment is a veto item, Rule 20); the code follows the Story 20.4 AC (orchestrator ruling under the owner's delegation, U-120 kept). Ledger: escalated owner=burndown.

Rejected:
- low: the README pin cannot tell floor from half up while the expected highest is 100, and a fractional highest would set the README test against `ci/readme.py` (edge, gap, auditor) -- Design Note 3's deliberate tripwire; `expected/` is fixed at 100 (spine Deferred row).
- low: `Scaled` with `down` cuts a negative value toward zero while the Python helper floors (edge, auditor, gap) -- humidity is never negative; making both floor adds a branch.
- low: a fractional threshold would read half up beside a floored reading (edge) -- the threshold is a whole-number setting written only by its declaration (spine Settings row, Design Note 4).
- false: `CheckRows` raises when the third fact has no figure (edge) -- `Shape.FactOf` always builds `{text, value}` for a humidity fact and refuses a non-decimal value before.
- false: the new `HumidityTest` method dereferences after a non-200 status (edge) -- the test still fails with the error recorded; its siblings have the same shape.
- false: the QA class is untracked, so CI never runs it (gap) -- the lead commits QA output with this review's patches; reviewers may not commit.
- low: the new `HumidityTest` method hard-codes the threshold's "90%" (gap) -- the class's `StepOne` runs the declarations that write the default; a different setting fails loudly; 90 is the DW-390 scenario.
- false: AC4's FR-30 half has no mutation line of its own (gap) -- Rule 19 asks for one mutation per AC, and QA recorded AC4's.
- low: `Figure(HumidityDown(x), x)` is composed in three places (blind) -- the expected row already used this composition with `Humidity`; the formatting is one method, and both paths serve string values (Shape's value is a string, `ShapeTest`).

Code review 2026-12-07 (cr-2, rework 1 re-review, full tier: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; diff `40490962..HEAD` plus the working tree: the one `ci/seams.txt` line and bookkeeping). 11 rows from the layers (verification-gap: none), 1 entry after triage: 0 decision-needed, 0 patch, 1 defer, 9 rows rejected. Checklist: (1) `[CI]` fixed: `python3 -I ci/signature.py print` is byte-identical to `ci/seams.txt` on the host and in the pinned Linux image `ocd-linux-static:c787851cb3be` (Python 3.12.3); the rework's only `ci/seams.txt` change is the one `HumidityDown` line (numstat 1/0); `bash ci/tests/signature.test.sh` rc=0 (60 PASS, no FAIL); `bash ci/static-checks.sh` rc=0. (2) Story 20.5's new public members (`IssueKpiDeclaration.Replaced`, `Product/FeedRetention.cls`, `ocudocket_io.weather.records(named=...)`) sit in files that `ci/signature.py`'s seam table does not pin (it pins `Formatter.cls` whole, `engine/weather.py` `humid_periods` only and `CandidateKpiDeclaration`'s class line), so they have no `ci/seams.txt` line; `signature.test.sh` passing on HEAD (print equals the file) is the evidence. Rule 3: exempt (the rework changes no user-facing surface). Footprint extension of the rework: `ci/seams.txt` (not contended).

- [x] [Review][Defer] A bugfix story edits `ci/seams.txt`, which the spine's Conventions row "Test tiers and seams" leaves to a contract story; the tooling forces the edit: `ci/signature.py` pins `Formatter.cls` with `Public()`, `check` (and so `ci/static-checks.sh`) passes an added method, and only `signature.test.sh`'s print compare catches it, which is why the story's `(once)` run missed it [ci/seams.txt:110] -- deferred: med, fix-risk low, out-of-footprint (the spine row; Rule 20, a veto item). The edit is what the rework item orders and the only way to keep the AC's formatter method with CI green. Third case after DW-195 and DW-276, each ratified by-design one at a time. Ledger: DW-433 escalated owner=burndown (ratify, or amend the row to allow an added public member of an open seam).

Rejected (cr-2):
- low: the rework triage log's reason that `baseline_commit` is "the story's first base (Rule 17)" (edge, blind, auditor) -- the fix edits this spec. For the record: `baseline_commit` is the rework baseline the lead mirrors for the scoped re-review (both keys now read 40490962), and the story's first base is `story_base=21338c7f` in the cycle log.
- low: two rework triage rejections say "the fix is a spec edit" without making it, and the Design Notes footprint list omits `ci/seams.txt` and cr-1's two patch files (auditor, blind) -- spec edits; each extension is reported where its pass wrote it (`ci/seams.txt` in the rework's Auto Run Result, cr-1's two in its Review Findings header).
- false: the spec reads `done` while the tracker reads `review` (auditor) -- the documented order: build-auto finishes the spec, the lead sets `review`, and this review syncs the key.
- false: the `(once)` line is a hand-picked 6 of the 42 tier 1 scripts, and with `ci=unavailable` the full suite was owed (blind) -- the rework changes only `ci/seams.txt`, whose content only `ci/signature.py` reads (through `static-checks.sh` and `signature.test.sh`; `instance-changed.test.sh` uses the path name only), and the lead's Linux run at 19:24 had the other 41 tier 1 scripts PASS with this story's code.
- false: the fix was not checked on the failing platform (blind) -- this review ran `signature.py print` and `check` in the pinned Linux image (`ocd-linux-static:c787851cb3be`, Python 3.12.3, `--network none`, repository read-only): byte-identical to `ci/seams.txt`, 36 seams, 505 lines.
- low: the rework's mutation line sits under the "observed at implement time on stack e204" heading (blind) -- the line labels itself "(rework 1, the catalog line)" and is accurate; a heading change is a spec edit.
- false: Epic 20 reads `done` in the tracker while 20.4 is in review, and nothing records it (blind) -- the cycle log's `rework_opened` line records the re-open after the burn-down and the retrospective; this review sets the key back to `done`; cycle-log entries are the lead's.

## Spec Change Log

- 2026-12-07, rework 1 (lead): the Linux-container static job found ci/tests/signature.test.sh red: ci/seams.txt lacked the new Formatter.HumidityDown catalog line. One [CI] item.

## Review Triage Log

### 2026-12-07 — Review pass
- verdicts: 17 findings — high 0, medium 1, low 6, false 0, maybe-false 0 (10 reject on their evidence below)
- findings:
  - `[medium]` `[reject]` Blind: README check cannot tell floor from half up while the expected highest is 100 — spec Design Note 3 accepts this; the pin is the exact marker compare of `ci/readme.py`, and the limit is now stated beside the mutation line (spec edit outside the intent block).
  - `[low]` `[reject]` Blind: the recorded warning's own highest fact stays half up beside the floored row — decided in-stage (Design Note 2): `Flow/Shape.cls` is contended; no shipped data shows a difference.
  - `[low]` `[reject]` Blind: the rule's threshold stays half up — Design Note 4: settings are whole numbers (spine Settings row), both forms agree.
  - `[low]` `[reject]` Blind and Edge: `CheckRows` raises when the third fact has no figure value — `Shape.FactOf` always builds the figure with a value; a loud refusal of a malformed record is correct behavior, no reachable input shown.
  - `[low]` `[reject]` Blind and Edge: hard-coded "89%" in `AssertSampleCurrent` and `humidity.spec.ts` — the spec's Tasks ask for the literal tile line; the fraction precondition fails loudly on a data change.
  - `[low]` `[reject]` Blind: no test of `down` with a .5 fraction, `places` above 0 or a negative value — `.5` and 89.58 are pinned; humidity is never negative and `places` is 0 at the only caller.
  - `[low]` `[patch]` Blind: spec carries a future-tense "Each becomes mutation" sentence, a mutation record that names `Scaled`, and a broken docstring in `test_readme_humidity.py` — fixed: sentence removed, record names `HumidityDown`, docstring reflowed; python test, `ci/readme.py` and `ci/catalogs.py` re-run green.
  - `[low]` `[reject]` Edge: `whole_percent_down` could emit exponent form for "1E+2" — the input is the expected file's plain decimal string; theoretical.
  - `[low]` `[reject]` Edge: a fractional expected highest turns the step-1 README marker check red — intended by Design Note 3 so the two cannot drift silently.
  - `[low]` `[reject]` Gap: AC3's README row has no product-code mutation while the figure is 100 — same as the first finding; recorded as a limit in the spec's mutation record.
  - `[low]` `[reject]` Gap: the strip title and fact are not pinned with a fractional highest in `ShapeTest` — the matrix row NOT_BESIDE names `FormatterTest.TestHumidityIsWholePercent` as the pin; `Shape` and its test are Epic 10's contended path and this story does not change them.
  - `[low]` `[reject]` Gap: the web peak stubs no longer pair value 92.5 with text 93% — the spec's Tasks order this change; the unit lane still asserts the served text on the other readings.
  - `[low]` `[reject]` Gap: `CheckRows` `expected` line and AC4 have no separate mutation or new test — `TestTheHighestRowIsRoundedDown` asserts `expected.text` "95%" for 95.6 and fails if the line reverts (readable from the assertion); AC4 is held by the existing fresh-answer test and `humidity-task.spec.ts`, which passed offline.
  - `[low]` `[reject]` Gap: hermeticity — no breach found (report only).
  - `[low]` `[reject]` Intent: README row not changed in the diff — `docs/readme/53-humidity.md` already states 100%, the floored form (spec Code Map); descriptive report, no defect.
  - `[low]` `[reject]` Intent: task check 3 page not browser-tested for the floored row — the spec pins it at `GET /v1/humidity/task-check` (Design Note 5).
  - `[low]` `[reject]` Intent: `AssertSampleCurrent` comment wording ("rounded down form") — cosmetic.

### 2026-12-07 — Review pass (rework 1)
- verdicts: 3 findings — high 0, medium 0, low 3, false 0, maybe-false 0 (edge-case, verification-gap and intent-alignment layers reported none)
- findings:
  - `[low]` `[reject]` Blind: the Files changed and footprint lines of the earlier Auto Run Result omit `ci/seams.txt` — the fix is a spec edit; this pass's Auto Run Result below names `ci/seams.txt` as a footprint extension.
  - `[low]` `[reject]` Blind: the earlier Auto Run Result and Verification summary predate rework 1 — each pass's Auto Run Result covers only that pass (Rule 14); the `(once)` line already lists `ci/tests/signature.test.sh`.
  - `[low]` `[reject]` Blind: `baseline_revision` and `baseline_commit` differ — intended: `baseline_commit` is the story's first base (Rule 17), `baseline_revision` is this pass's HEAD; the fix is a spec edit.

## Design Notes

**Orchestrator ruling (2026-12-07, (C) with (A), veto item U-120, kept by the owner):** this story is U-111's round-down only (DW-390). U-110's two-fetch withdrawal moved to Story 20.5 and is not planned here.

**Governing ADs:** AD-15 (the server formats every figure through the one formatter; the screen shows `text` as served), AD-4 (a check row's mark compares values, so the check is unchanged), AD-21 (the README check and task check read `expected/` only), AD-20 (readings stored with source and time; their values are untouched).

**Decided in-stage:**
1. The humidity KPI's `/v1/kpis` figure rounds down too. It is the humidity tile's own KPI (the tile body replaces its figure line), the tests assert it equals the tile's reading, and one formatting in `HumidityKpi.Humidity` keeps them equal.
2. Task check 3's highest row rounds down in `Api.Humidity.CheckRows`, from the fact's value, because `Flow/Shape.cls` is contended. The same warning's title in the strip keeps the half-up form. They differ only for a fractional highest; forecast values from the National Weather Service are whole percents (the sample's 80 forecast rows are all whole), so no shipped data shows a difference.
3. `ci/readme.py` keeps its exact comparison. The README row's rounded-down form equals the expected figure while that figure is whole (it is 100); a fractional expected highest would turn the existing step-1 marker test red, so the two cannot drift silently.
4. The rule's threshold keeps `Formatter.Humidity`: settings are whole numbers (spine Settings row), so both forms give the same text.
5. Task check 3's live reading is pinned at `GET /v1/humidity/task-check`, not in a browser: the offline lane has no live reading, and the view shows the served text as is (AD-15; `humidity-check.spec.ts`). The tile is pinned in the browser with the recorded 89.58.

**Rule 2:** `HumidityDown` extends `Formatter.Humidity` and shares `Scaled`; no copy of the parsing.

**Integration ACs:** no new service; `Consumes:` `OcuDocket.Text.Formatter` (Story 1.2), `OcuDocket.Ops.HumidityKpi` and `OcuDocket.Api.Humidity` (Epic 7). `Consumed-by:` none new (the tile, task check 3 and the MCP server read the served text).

**Footprint extensions:** `src/OcuDocket/Text/Formatter.cls`, `src/OcuDocket/Ops/HumidityKpi.cls`, `src/OcuDocket/Api/Humidity.cls`, `src/OcuDocket/Test/Text/FormatterTest.cls`, `src/OcuDocket/Test/Api/HumidityTest.cls`, `src/OcuDocket/Test/Api/HumidityTaskCheckTest.cls`, `src/OcuDocket/Test/Api/HumidityFigureScopeTest.cls` (QA), `python/tests/test_readme_humidity.py`, `web/browser/humidity.spec.ts`, `web/src/app/humidity/humidity-tile.spec.ts`, `web/components/answers.ts`. No public text changes.

## Verification

From the worktree root, `TMPDIR=<tmp>/claude-501/-~-git-contests-contest-50-OcuDocket/8e547d87-0644-45ca-82e0-0fbe550f87b1/scratchpad` exported (call it `$S`); each command its own foreground call with `timeout: 600000`, long output to a log under `$S`; at most one stack at a time; never `rm` a computed path. Tests never run on slot A.

**Commands:**
- (loop) `(cd python && PYTHONDONTWRITEBYTECODE=1 python3 -I -B -m unittest discover -s tests -t . -p test_readme_humidity.py)` -- expected: OK.
- (loop) `python3 -I ci/readme.py check && python3 -I ci/catalogs.py check` -- expected: PASS, no finding.
- (loop) Slot A compile only: `iris_server_info` (`server: "ocudocket-slot-a"`, 2026.1), then `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of the three source classes and three test classes -- expected: clean.
- (loop) `bash ci/stack.sh up --name e204 --env OCUDOCKET_STEPS=1 --env OCUDOCKET_WEATHER_SOURCE= > "$S/e204.log" 2>&1; echo rc=$?` (after edits `bash ci/stack.sh reload --name e204`) -- expected: rc=0, attempt=1.
- (loop) One `bash ci/stack.sh session --name e204 SC` per class, running `##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test", "<class>", "/nodelete")` as Story 20.1 does: `OcuDocket.Test.Text.FormatterTest`, `OcuDocket.Test.Api.HumidityTest`, `OcuDocket.Test.Api.HumidityTaskCheckTest`; then `bash ci/stack.sh restore --name e204` and the last two in reverse order -- expected: all pass, methods run equal the classes' `Test` methods.
- (loop) `bash ci/stack.sh down --name e204`; `docker compose ls -a` -- expected: none of ours.
- (loop) `(cd web && npx ng test --watch=false --include src/app/humidity/humidity-tile.spec.ts --include src/app/humidity/humidity-check.spec.ts)`, then `(cd web && npm run gallery -- components/humidity-tile.spec.ts) > "$S/gallery.log" 2>&1; echo rc=$?` -- expected: pass, rc=0.
- (loop) `T=$(mktemp -d "$S/ocd-e20-204.XXXXXX") && bash ci/release-tree.sh "$T/e20tree" > "$S/tree.log" 2>&1; echo rc=$? T=$T`, then `bash ci/install-tier.sh --tree "$T/e20tree" --offline > "$S/offline.log" 2>&1; echo rc=$?` -- expected: rc=0; `humidity.spec.ts` and `humidity-task.spec.ts` PASS (fresh and after a reset); `docker compose ls -a` shows none of ours.
- (once) `bash ci/static-checks.sh`, `bash ci/tests/python-unit.test.sh`, `bash ci/tests/readme.test.sh`, `bash ci/tests/catalogs.test.sh`, `bash ci/tests/storm-checks.test.sh`, `bash ci/tests/signature.test.sh`, each its own call -- expected: each passes.
- (once) `bash ci/tests/web.test.sh > "$S/web.log" 2>&1; echo rc=$?` -- expected: rc=0.

**Mutations (Rule 19; each restored with `cp` from a scratchpad copy, `git status --short` unchanged):** `HumidityKpi.Humidity` back to `Formatter.Humidity` -> the new `HumidityTest` method red ("90%") and, offline, `humidity.spec.ts` red; `CheckRows` passing the fact's figure through -> `TestTheHighestRowIsRoundedDown` red; `HumidityDown` adding 1 on a dropped 5 -> `FormatterTest` red; `whole_percent_down` using `ROUND_HALF_UP` -> `test_readme_humidity.py` red; `Formatter.Humidity` made to round down -> `TestHumidityIsWholePercent` red (the not-beside path).

**Mutation record (observed at implement time on stack e204, restored with `cp` from a scratchpad copy, `git status --short` unchanged):**
- mutation: `HumidityKpi.Humidity` back to `Formatter.Humidity` -> `HumidityTest.TestAReadingUnderTheThresholdIsRoundedDownOnTheTileAndUnderTheRule` red (and `TestALiveReadingShowsItsFiguresItsPeakAndNoStaleMark`, `TestLiveAndRecordedBothShowAndTheRecordedRowsStayAsTheyAre`, `TestWithOnlyTheRecordedSampleLiveIsNullAndTheRecordedFiguresShow`); offline, `humidity.spec.ts` is red on the release tree of HEAD (the old code: expected "89%", received "90%") and green on the tree of the working changes (built with `release-tree.sh --ref` of a `git stash create` object, since the script builds from a tree-ish, not the working tree).
- mutation: `CheckRows` passing the fact's figure through -> `HumidityTaskCheckTest.TestTheHighestRowIsRoundedDown` red.
- mutation: `HumidityDown` (through `Scaled`) adding 1 on a dropped 5 even with `down` -> `FormatterTest.TestHumidityDownIsWholePercentRoundedDown` red.
- mutation: `whole_percent_down` using `ROUND_HALF_UP` -> `test_readme_humidity.py` `WholePercentDown.test_the_figure_is_rounded_down_to_a_whole_percent` red. The README row itself is pinned by this test only while the expected highest is fractional: the shipped figure is 100, where floor and half up agree, so no mutation of product code turns the README test red today (Design Note 3).
- mutation: `Formatter.Humidity` made to round down -> `FormatterTest.TestHumidityIsWholePercent` red.
- mutation (rework 1, the catalog line): the `Formatter.HumidityDown` line removed from `ci/seams.txt` -> `bash ci/tests/signature.test.sh` red ("FAIL print differs from ci/seams.txt"); restored with `cp` from a scratchpad copy, `git status --short` shows only the intended change; green again with the line (no FAIL line).

**QA tests (QA stage, stack e204qa, torn down; mutations applied to the working tree or, for the screen, to the release tree's copy, each restored with `cp` from a scratchpad copy, `git status --short` unchanged):**
- (QA) `src/OcuDocket/Test/Api/HumidityFigureScopeTest.cls` (new, 1 `Test` method, stack only): AC5, "not beside a rule". A test warning stored with highest 95.6 and shaped by `Flow.Shape` reads 96% in its title and highest fact (value 95.6), while `CheckRows` for the same warning reads 95% in `now` and `expected` (values 95.6) and leaves the warning's own title and fact at 96%. The class loads the test warning kind, writes one record and purges it after the test; run after `restore`, first and last of the four classes, green both ways. Before this class no test served a warning with a fractional highest, so `Formatter.Humidity` was pinned half up only by `FormatterTest`.
- mutation (AC1, tile and KPI figure): `HumidityKpi.Humidity` back to `Formatter.Humidity` -> `HumidityTest.TestAReadingUnderTheThresholdIsRoundedDownOnTheTileAndUnderTheRule` red (tile, live, peak and task check 3's live reading), plus three older methods.
- mutation (AC2, highest row's expected figure, no mutation was recorded for this line at implement time): `CheckRows` `expected` back to `Formatter.Humidity` -> `HumidityTaskCheckTest.TestTheHighestRowIsRoundedDown` ("expected reads 95%") and `HumidityFigureScopeTest` red.
- mutation (AC4, the three rows still match and FR-30): `CheckRows` `now` given the text as its value ("100%" against the README's "100") -> `HumidityTaskCheckTest.TestTheFreshAnswerHasThreeRowsThatMatchTheReadme` red (row 2 no longer matches, the highest now value), also `TestASoftGoodsBlockThroughTheCheckHasNoReadmeAnswerWithoutItsFile` and `TestTheHighestRowIsRoundedDown`.
- mutation (AC5, not beside a rule): `Formatter.Humidity` made to round down (`Scaled` with down) -> `HumidityFigureScopeTest` red (title, fact, and the warning left unchanged) and `FormatterTest.TestHumidityIsWholePercent`.
- mutation (helper `HumidityDown`): `Scaled` adding 1 on a dropped 5 even with `down` -> `FormatterTest.TestHumidityDownIsWholePercentRoundedDown` red.
- mutation (AC3, README): `whole_percent_down` using `ROUND_HALF_UP` -> `test_readme_humidity.py` `WholePercentDown.test_the_figure_is_rounded_down_to_a_whole_percent` red (the README row itself stays pinned only by the exact marker compare while the expected highest is 100, Design Note 3).
- mutation (AC1 at the screen, offline install tier on a release tree of HEAD whose `HumidityKpi.cls` is the half up form): `web/browser/humidity.spec.ts` red (expected "89%", received "90%"); the same tree restored with `cp` passes `humidity.spec.ts` and `humidity-task.spec.ts` (fresh and after a reset).
- Tier 2 totals after `restore`, both orders: `FormatterTest` 14/14, `HumidityTest` 15/15, `HumidityTaskCheckTest` 11/11, `HumidityFigureScopeTest` 1/1.

**Code review (cr-1, after its patches; throwaway stack e204cr, torn down):**
- Slot A compile (`ck`, `SC`) of `IssueKpiFixture`, `CandidateKpiFixture`, `StormKpiFixture`, `HumidityFigureScopeTest`, `HumidityTaskCheckTest`, `HumidityTest`, `FormatterTest`: clean.
- Stack e204cr (`OCUDOCKET_STEPS=1`, empty weather source), one session per class: `HumidityFigureScopeTest` 1/1, `ShapeTest` 20/20 (the default `highest` of `Record`); after `restore`: `HumidityFigureScopeTest` 1/1, `HumidityTaskCheckTest` 11/11, `FormatterTest` 14/14, `HumidityTest` 15/15, `HumidityFigureScopeTest` 1/1 again. Each count equals the class's `Test` methods.
- `test_readme_humidity.py` OK (12); `ci/readme.py check`, `ci/catalogs.py check`, `ci/static-checks.sh`, `ci/tests/readme.test.sh`, `ci/tests/catalogs.test.sh`, `ci/tests/storm-checks.test.sh`, `ci/tests/python-unit.test.sh` pass; `ng test` humidity specs 42/42; gallery `components/humidity-tile.spec.ts` 24/24.
- mutation (the web peak stub, AD-15 at the screen): the peak line of `humidity-reading.component.html` given `peak.humidity.value + '%'` -> `humidity-tile.spec.ts` "shows a live reading ..." red ("Forecast peak: 92.5%" against "92%"); restored with `cp`, `git status --short` unchanged. With the old stub (93, "93%") the same mutation stays green.
- The AC5 mutation line above still holds: `HumidityFigureScopeTest`'s assertions are unchanged and its record is the same (highest 95.6 as a number), now written through `IssueKpiFixture.Record`; the green run reads 96% and 95.6, which a record left at the default 93 cannot give.

**Shared surfaces:** the humidity KPI's figure texts (`GET /v1/kpis` OcuHumidity, `GET /v1/humidity` readings, task check 3's live and highest row), asserted by `HumidityTest`, `HumidityTaskCheckTest` and the offline lane's `humidity.spec.ts`; the web stubs in `humidity-tile.spec.ts` and `web/components/answers.ts`; tier 2 method totals (+3, and +1 for the QA class `HumidityFigureScopeTest`). Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary:** Humidity figures beside a "{n}% or more" rule are rounded down to a whole percent, server side. `Formatter.HumidityDown` shares `Scaled` (new `down` flag); `HumidityKpi.Humidity` uses it (tile, its `/v1/kpis` figure, the readings under task check 3's rule); `Api.Humidity.CheckRows` forms the highest row's `now` and `expected` with it. The recorded 89.58 reads "89%" beside "90%". `Formatter.Humidity` and `Flow/Shape` are unchanged.

**Files changed:** `src/OcuDocket/Text/Formatter.cls`, `src/OcuDocket/Ops/HumidityKpi.cls`, `src/OcuDocket/Api/Humidity.cls` (code); `src/OcuDocket/Test/Text/FormatterTest.cls`, `src/OcuDocket/Test/Api/HumidityTest.cls`, `src/OcuDocket/Test/Api/HumidityTaskCheckTest.cls`, `python/tests/test_readme_humidity.py`, `web/browser/humidity.spec.ts`, `web/src/app/humidity/humidity-tile.spec.ts`, `web/components/answers.ts` (tests and stubs). Footprint extensions: all of these (none contended).

**Review:** 17 findings from four layers; 1 patched (spec and docstring tidy), 0 deferred, 16 rejected with reasons in the Review Triage Log. Follow-up review recommended: false.

**Verification:** slot A compile clean; throwaway stack e204 (torn down): `FormatterTest` 14/14, `HumidityTest` 15/15, `HumidityTaskCheckTest` 11/11, also after `restore`; five mutations observed red and restored; `test_readme_humidity.py`, `ci/readme.py check`, `ci/catalogs.py check`, `ci/static-checks.sh`, python-unit, readme, catalogs, storm-checks, `ng test` (humidity specs), gallery and `ci/tests/web.test.sh` all pass; offline install tier passed on a tree of the working changes (humidity specs fresh and after reset). `docker compose ls -a` shows none of ours.

**Residual risks:** the README answer row is pinned only by the exact marker compare while the expected highest is the whole 100; a fractional expected highest would turn the step-1 marker test red (intended). The warning's title and facts keep half up, so a fractional highest would differ from the check row by 1 point (no shipped data does).

### Rework 1 (this pass only)

**Summary:** `ci/seams.txt` now pins `Formatter.HumidityDown` (one catalog line, in the place `ci/signature.py print` puts it); `ci/tests/signature.test.sh` is green again. Files changed: `ci/seams.txt` (footprint extension, not contended). Review: 3 low findings, all rejected (reasons in the Review Triage Log); 0 patches, 0 deferred. Follow-up review recommended: false (no `high` patched).

**Verification:** `bash ci/tests/signature.test.sh` rc=0 (no FAIL); `bash ci/static-checks.sh` rc=0; mutation recorded in the Mutation record (line removed -> `signature.test.sh` red -> restored byte-identical).

Status: done
Blocking condition: none
